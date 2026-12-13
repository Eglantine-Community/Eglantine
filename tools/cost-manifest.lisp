;;;; cost-manifest.lisp - declarative universal hardware cost-probe manifest emitter (xspe -> Amberlith).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Reads every live cost and peripheral registry loaded into the current image:
;;;;   - CORE:*COST-MODELS*    (defcostmodel: CPU, GPU, NPU/DSP, coprocessor props, classes, DEFVKCOST fits)
;;;;   - CORE:*COST-KINDS*     (defcostkinds: ISA-to-core-vocabulary lane mappings)
;;;;   - CORE:*BUFPLAN-HOSTS*  (define-buffer-host: memories, copy/upload/readback/display rates, nil gaps)
;;;;   - CORE:*PASSPLAN-HOSTS* (define-pass-host: engines, transfers, pass-cost, surgical barriers)
;;;;   - CORE:*API-CALLS*      (defapicall / defhostcmd: GPU, NPU/DSP FastRPC, media codecs, storage/io_uring,
;;;;                            window/scanout, input, timers/waits, network, bus/DMA, or any future peripheral)
;;;;   - ISEL:*HOSTISAS*       (defhostisa, when :isel is loaded: peripheral rows, sources, scanout latches)
;;;;   - CORE:*CONTEND-MODELS* (defcontend: shared bus, DRAM, XDR, EIB, GDDR, PCIe, DMA contention resources)
;;;;
;;;; Emits a deterministic, versioned, zero-PII JSON manifest ("xspe-cost-manifest-v1") so external
;;;; calibrators such as Amberlith automatically discover every cost key, instruction class, rate,
;;;; latency, and peripheral offload that xspe needs measured, and emit a single drop-in
;;;; xspe-cost-<hardware-slug>.lisp overlay. No pre-generated manifest is committed to xspe.

(in-package :core)

(eval-when (:compile-toplevel :load-toplevel :execute)

  (defparameter *cost-manifest-schema* "xspe-cost-manifest-v1")

  (defparameter *cost-manifest-domains*
    '("cpu" "gpu" "npu_dsp" "coproc" "memory_bus" "storage_io"
      "media" "network" "window_display" "input" "timer_wait" "peripheral"))

  ;; ---- small string/symbol helpers -------------------------------------------------------------

  (defun cm-str (x)
    (cond ((stringp x) x)
          ((symbolp x) (string-downcase (symbol-name x)))
          ((integerp x) (format nil "~D" x))
          (t (format nil "~(~A~)" x))))

  (defun cm-kw-str (x)
    (cond ((keywordp x) (concatenate 'string ":" (string-downcase (symbol-name x))))
          ((symbolp x) (string-downcase (symbol-name x)))
          ((stringp x) x)
          (t (format nil "~(~S~)" x))))

  (defun cm-has-sub (haystack needle)
    (and (stringp haystack) (stringp needle)
         (not (null (search needle haystack :test #'char-equal)))))

  (defun cm-any-sub (s needles)
    (dolist (n needles nil)
      (when (cm-has-sub s n) (return t))))

  (defun cm-join (sep items)
    (with-output-to-string (out)
      (let ((first t))
        (dolist (it items)
          (unless first (write-string sep out))
          (setq first nil)
          (write-string it out)))))

  (defun cm-rate-key-str (key)
    (if (consp key)
        (cm-join "." (mapcar #'cm-str key))
        (cm-str key)))

  (defun cm-lisp-form-str (x)
    (cond ((keywordp x) (concatenate 'string ":" (string-downcase (symbol-name x))))
          ((null x) "nil")
          ((eq x t) "t")
          ((symbolp x) (string-downcase (symbol-name x)))
          ((stringp x) (format nil "~S" x))
          ((consp x) (concatenate 'string "(" (cm-join " " (mapcar #'cm-lisp-form-str x)) ")"))
          (t (format nil "~A" x))))

  (defun cm-opt-global (pkg-name sym-name)
    (let ((pkg (find-package pkg-name)))
      (when pkg
        (let ((sym (find-symbol sym-name pkg)))
          (when (and sym (boundp sym))
            (symbol-value sym))))))

  ;; ---- peripheral-generic domain classification ------------------------------------------------

  (defun cm-domain-from-row-var (row-var row-host)
    (cond ((and row-var (cm-has-sub row-var "MEDIA")) "media")
          ((and row-var (cm-has-sub row-var "AUDIO")) "media")
          ((and row-var (cm-has-sub row-var "INPUT")) "input")
          ((and row-var (cm-has-sub row-var "WINDOW")) "window_display")
          ((and row-var (cm-has-sub row-var "GPU")) "gpu")
          ((and row-var (cm-has-sub row-var "NPU")) "npu_dsp")
          ((and row-var (cm-has-sub row-var "DSP")) "npu_dsp")
          ((and row-var (cm-has-sub row-var "NET")) "network")
          ((and row-var (cm-has-sub row-var "FILE")) "storage_io")
          ((and row-var (cm-has-sub row-var "STORAGE")) "storage_io")
          ((and row-var (cm-has-sub row-var "WAIT"))
           (if (and row-host (cm-any-sub row-host '("io_uring" "uring" "aio" "nvme" "blk")))
               "storage_io"
               "timer_wait"))
          ((and row-var (cm-has-sub row-var "PLATFORM")) "timer_wait")
          (t nil)))

  (defun cm-classify-name (name &optional fallback)
    (let ((s (cm-str name)))
      (cond
        ((cm-any-sub s '("hexagon" "fastrpc" "cdsp" "adsp" "npu" "dsp" "hvx" "hmx" "tpu" "ane"))
         "npu_dsp")
        ((cm-any-sub s '("spu" "spe" "coproc" "coprocessor" "mfc"))
         "coproc")
        ((cm-any-sub s '("ffmpeg" "media" "codec" "vcn" "nvdec" "nvenc" "vic" "audio" "alsa" "pulse" "pipewire"))
         "media")
        ((cm-any-sub s '("io_uring" "uring" "nvme" "storage" "sdmmc" "emmc" "blk" "disk" "fs-io" "ufs"))
         "storage_io")
        ((cm-any-sub s '("net" "socket" "udp" "tcp" "nic" "eth" "wlan" "wifi" "loopback"))
         "network")
        ((cm-any-sub s '("wayland" "x11" "xcb" "sdl" "android-sc" "android_sc" "display" "scanout" "window" "drm-kms" "surface"))
         "window_display")
        ((cm-any-sub s '("input" "evdev" "rawinput" "ainput" "hid" "pad" "kbd" "mouse"))
         "input")
        ((cm-any-sub s '("wait" "epoll" "kevent" "poll" "select" "timer" "clock" "unix" "android" "dos" "thread" "futex"))
         "timer_wait")
        ((cm-any-sub s '("pcie" "bus" "dram" "xdr" "gddr" "eib" "flexio" "dma" "mem" "cache" "interconnect" "link"))
         "memory_bus")
        ((cm-any-sub s '("vk" "spirv" "rdna" "adreno" "mali" "i915" "amdgpu" "rsx" "mtl" "metal" "air"
                         "dx12" "dxil" "dxbc" "cuda" "sm75" "sm86" "sm89" "sm100" "usse" "voodoo" "pica"
                         "d3dkmt" "gpu" "navi" "ga104" "ad102" "gp10" "raven" "renoir" "raphael" "vangogh"
                         "lavapipe" "g715" "applegpu"))
         "gpu")
        ((cm-any-sub s '("x86" "a64" "a32" "ppc" "rv64" "i386" "cpu" "znver" "skl" "skx" "glc" "rpl"
                         "generic-cpu" "cortex" "kryo" "cell-ppu" "ppu"))
         "cpu")
        (t (or fallback "peripheral")))))

  (defun cm-costm-domain (m)
    (let* ((props (costm-props m))
           (explicit (or (getf props :peripheral-class) (getf props :domain)))
           (isa (costm-isa m))
           (role (costm-role m)))
      (cond
        ((and explicit (member (cm-str explicit) *cost-manifest-domains* :test #'string=))
         (cm-str explicit))
        (explicit (cm-classify-name explicit (if (eq role :gpu) "gpu" "cpu")))
        (t (cm-classify-name isa
                             (cm-classify-name (costm-name m)
                                               (if (eq role :gpu) "gpu" "cpu")))))))

  (defun cm-prop-domain (base-domain key-str)
    (cond
      ((cm-any-sub key-str '("mbps" "xdr" "gddr" "eib" "flexio" "dram" "pcie" "dma" "mfc" "bus" "cache" "l1" "l2" "l3" "sram" "vtcm" "local-store" "memory"))
       "memory_bus")
      ((cm-any-sub key-str '("fastrpc" "hvx" "hmx" "npu" "dsp")) "npu_dsp")
      ((cm-any-sub key-str '("rsx" "gpu" "vram" "gmem" "ubwc" "tile")) "gpu")
      ((cm-any-sub key-str '("timer" "clock" "tick")) "timer_wait")
      (t base-domain)))

  (defun cm-prop-unit (key-str)
    (cond ((cm-has-sub key-str "-ns") "ns")
          ((cm-has-sub key-str "-us") "us")
          ((cm-has-sub key-str "-fs") "fs")
          ((cm-has-sub key-str "-mbps") "mbps")
          ((cm-has-sub key-str "-gbps") "gbps")
          ((cm-has-sub key-str "-bytes") "bytes")
          ((cm-has-sub key-str "-kib") "kib")
          ((cm-has-sub key-str "-mhz") "mhz")
          ((cm-has-sub key-str "-cycles") "cycle")
          ((cm-has-sub key-str "-milli") "permille")
          ((cm-has-sub key-str "-permille") "permille")
          (t "units")))

  (defun cm-rate-domain (host-domain rate-key)
    (let ((s (cm-rate-key-str rate-key)))
      (cond ((cm-any-sub s '("display" "scanout" "vblank")) "window_display")
            ((cm-any-sub s '("read" "write" "copy" "upload" "readback" "host-wb" "host-wc" "vram" "gtt" "system" "useraddr" "pcie" "dma"))
             "memory_bus")
            ((cm-any-sub s '("gpu" "submit" "barrier" "fence" "draw" "dispatch")) "gpu")
            ((cm-any-sub s '("cpu" "decode" "hash" "ffi")) "cpu")
            (t host-domain))))

  (defun cm-rate-unit (rate-key)
    (if (and (consp rate-key) (member (car rate-key) '(:call :submit :wait :fence :barrier)))
        "fs-per-call"
        "fs-per-byte"))

  (defun cm-api-domain (api hostisa-map)
    (let* ((hinfo (cdr (assoc api hostisa-map)))
           (from-row (and hinfo (cm-domain-from-row-var (getf hinfo :row-var) (getf hinfo :row-host)))))
      (or from-row (cm-classify-name api "peripheral"))))

  ;; ---- JSON writer (RFC 8259, deterministic, ctil-safe) ----------------------------------------

  (defun cm-write-json-string (s out)
    (write-char #\" out)
    (dotimes (i (length s))
      (let* ((ch (char s i))
             (code (char-code ch)))
        (cond ((char= ch #\") (write-string "\\\"" out))
              ((char= ch #\\) (write-string "\\\\" out))
              ((= code 8)  (write-string "\\b" out))
              ((= code 9)  (write-string "\\t" out))
              ((= code 10) (write-string "\\n" out))
              ((= code 12) (write-string "\\f" out))
              ((= code 13) (write-string "\\r" out))
              ((< code 32) (format out "\\u~4,'0X" code))
              (t (write-char ch out)))))
    (write-char #\" out))

  (defun cm-write-json-number (n out)
    (cond
      ((integerp n) (format out "~D" n))
      ((numberp n)
       ;; Normalize floats/ratios without Lisp exponent markers (d/s/f/l) or missing leading zero.
       (let* ((d (float n 1d0))
              (neg (< d 0.0d0))
              (ad (if neg (- d) d))
              (scaled (round (* ad 1000000.0d0)))
              (whole (floor scaled 1000000))
              (frac (mod scaled 1000000)))
         (when neg (write-char #\- out))
         (if (= frac 0)
             (format out "~D" whole)
             (let ((fs (format nil "~6,'0D" frac)))
               (let ((end (length fs)))
                 (loop while (and (> end 1) (char= (char fs (1- end)) #\0))
                       do (setq end (1- end)))
                 (format out "~D.~A" whole (subseq fs 0 end)))))))
      (t (write-string "null" out))))

  (defun cm-write-json (val out &optional (indent 0))
    "Write tagged JSON value VAL to OUT:
       nil or :null   -> null
       :true          -> true
       :false         -> false
       string         -> JSON string
       number         -> JSON number
       (:arr ...)     -> JSON array
       (:obj (k . v) ...) -> JSON object"
    (cond
      ((or (null val) (eq val :null)) (write-string "null" out))
      ((eq val :true) (write-string "true" out))
      ((eq val :false) (write-string "false" out))
      ((stringp val) (cm-write-json-string val out))
      ((numberp val) (cm-write-json-number val out))
      ((and (consp val) (eq (car val) :arr))
       (let ((elems (cdr val)))
         (if (null elems)
             (write-string "[]" out)
             (let ((next (+ indent 2))
                   (simple (every (lambda (e) (or (stringp e) (numberp e) (eq e :true) (eq e :false) (eq e :null))) elems)))
               (write-char #\[ out)
               (let ((first t))
                 (dolist (e elems)
                   (unless first (write-char #\, out))
                   (setq first nil)
                   (if simple
                       (write-char #\Space out)
                       (progn (write-char #\Newline out)
                              (dotimes (k next) (write-char #\Space out))))
                   (cm-write-json e out next)))
               (if simple
                   (write-string " ]" out)
                   (progn (write-char #\Newline out)
                          (dotimes (k indent) (write-char #\Space out))
                          (write-char #\] out)))))))
      ((and (consp val) (eq (car val) :obj))
       (let ((fields (cdr val)))
         (if (null fields)
             (write-string "{}" out)
             (let ((next (+ indent 2)))
               (write-char #\{ out)
               (write-char #\Newline out)
               (let ((first t))
                 (dolist (f fields)
                   (unless first
                     (write-char #\, out)
                     (write-char #\Newline out))
                   (setq first nil)
                   (dotimes (k next) (write-char #\Space out))
                   (cm-write-json-string (car f) out)
                   (write-string ": " out)
                   (cm-write-json (cdr f) out next)))
               (write-char #\Newline out)
               (dotimes (k indent) (write-char #\Space out))
               (write-char #\} out)))))
      (t (cm-write-json-string (cm-str val) out))))

  ;; ---- probe builders across all live xspe registries ------------------------------------------

  (defun cm-make-probe (&key id domain peripheral-class source-registry target-kind owner key unit measured value
                             lisp-form lisp-owner lisp-section lisp-key)
    (let ((dom (or domain "peripheral")))
      (list :id id
            :obj (list :obj
                       (cons "id" id)
                       (cons "domain" dom)
                       (cons "peripheral_class" (or peripheral-class dom))
                       (cons "source_registry" source-registry)
                       (cons "target_kind" target-kind)
                       (cons "owner" owner)
                       (cons "key" key)
                       (cons "unit" (or unit "units"))
                       (cons "measured" (if measured :true :false))
                       (cons "value" (if (numberp value) value :null))
                       (cons "lisp_target"
                             (list :obj
                                   (cons "form" lisp-form)
                                   (cons "owner" lisp-owner)
                                   (cons "section" lisp-section)
                                   (cons "key" lisp-key)))))))

  (defun cm-collect-hostisa-meta ()
    "Return ((api-keyword :name N :row-var V :row-host H :domain D :sources S) ...) from ISEL:*HOSTISAS*."
    (let ((hostisas (cm-opt-global "ISEL" "*HOSTISAS*"))
          (out nil))
      (dolist (h hostisas)
        (let* ((name (car h))
               (props (cdr h))
               (row (getf props :row))
               (row-var (and (consp row) (first row)))
               (row-host (and (consp row) (second row)))
               (api (or (getf props :api) (intern (symbol-name name) :keyword)))
               (dom (or (cm-domain-from-row-var row-var row-host)
                        (cm-classify-name name "peripheral")))
               (sources (getf props :sources)))
          (push (cons api (list :name (cm-str name)
                                :api (cm-str api)
                                :row-var row-var
                                :row-host row-host
                                :domain dom
                                :sources sources))
                out)))
      out))

  (defun cm-collect-manifest-data ()
    "Inspect every live xspe registry and return a structured manifest plist."
    (let ((probes nil)
          (reg-cost-models nil)
          (reg-bufplan-hosts nil)
          (reg-passplan-hosts nil)
          (reg-hostisas nil)
          (reg-contend-models nil)
          (hostisa-meta (cm-collect-hostisa-meta)))

      ;; 1. CORE:*COST-MODELS* (CPU, GPU, NPU/DSP, Coprocessor models + :props + classes + DEFVKCOST)
      (dolist (m (sort (copy-list *cost-models*) #'string< :key (lambda (x) (string-downcase (cm-str (costm-name x))))))
        (let* ((mname (string-downcase (cm-str (costm-name m))))
               (isa (cm-str (costm-isa m)))
               (role (cm-str (costm-role m)))
               (unit (cm-str (costm-unit m)))
               (dom (cm-costm-domain m))
               (props (costm-props m))
               (prop-keys nil)
               (class-names nil)
               (cmd-count (length (costm-commands m))))
          ;; Walk scalar / unmeasured :props keys
          (loop for (k v) on props by #'cddr do
            (let ((ks (cm-str k)))
              (push ks prop-keys)
              (when (or (numberp v) (null v))
                (let ((pdom (cm-prop-domain dom ks)))
                  (push (cm-make-probe
                         :id (format nil "cost_model:~A:prop:~A" mname ks)
                         :domain pdom
                         :peripheral-class pdom
                         :source-registry "cost-models"
                         :target-kind "prop"
                         :owner mname
                         :key ks
                         :unit (cm-prop-unit ks)
                         :measured (numberp v)
                         :value v
                         :lisp-form "defcostmodel"
                         :lisp-owner mname
                         :lisp-section ":props"
                         :lisp-key (cm-kw-str k))
                        probes)))))
          ;; Walk instruction classes & widths
          (maphash (lambda (cls entries)
                     (let ((cs (cm-str cls)))
                       (push cs class-names)
                       (dolist (we (sort (copy-list entries) #'string< :key (lambda (e) (cm-str (car e)))))
                         (let* ((ws (cm-str (car we)))
                                (entry (cdr we))
                                (rtp (and entry (cost-rtp entry))))
                           (push (cm-make-probe
                                  :id (format nil "cost_model:~A:class:~A:~A" mname cs ws)
                                  :domain dom
                                  :peripheral-class dom
                                  :source-registry "cost-models"
                                  :target-kind "insn-class"
                                  :owner mname
                                  :key (format nil "~A.~A" cs ws)
                                  :unit unit
                                  :measured (numberp rtp)
                                  :value rtp
                                  :lisp-form "defcostmodel"
                                  :lisp-owner mname
                                  :lisp-section ":rows"
                                  :lisp-key (format nil "(~A (~A ...))" (cm-kw-str cls) (cm-kw-str (car we))))
                                 probes)))))
                   (costm-classes m))
          ;; Walk DEFVKCOST measured GPU/CPU command fits
          (dolist (cmd (sort (copy-list (costm-commands m)) #'string<
                             :key (lambda (e) (format nil "~A|~A" (caar e) (cdar e)))))
            (let* ((cname (caar cmd))
                   (grp (cdar cmd))
                   (gfit (second cmd))
                   (cfit (third cmd))
                   (ga (and gfit (second (assoc :a (getf gfit :terms)))))
                   (ca (and cfit (second (assoc :a (getf cfit :terms))))))
              (push (cm-make-probe
                     :id (format nil "vkcost:~A:~A:~A:gpu" mname cname grp)
                     :domain "gpu"
                     :peripheral-class "gpu"
                     :source-registry "vkcost"
                     :target-kind "command-fit"
                     :owner mname
                     :key (format nil "~A[~A].gpu" cname grp)
                     :unit "ns"
                     :measured (numberp ga)
                     :value ga
                     :lisp-form "defvkcost"
                     :lisp-owner mname
                     :lisp-section ":gpu"
                     :lisp-key (format nil "~S ~S" cname grp))
                    probes)
              (push (cm-make-probe
                     :id (format nil "vkcost:~A:~A:~A:cpu" mname cname grp)
                     :domain "gpu"
                     :peripheral-class "gpu"
                     :source-registry "vkcost"
                     :target-kind "command-fit"
                     :owner mname
                     :key (format nil "~A[~A].cpu" cname grp)
                     :unit "ns"
                     :measured (numberp ca)
                     :value ca
                     :lisp-form "defvkcost"
                     :lisp-owner mname
                     :lisp-section ":cpu"
                     :lisp-key (format nil "~S ~S" cname grp))
                    probes)))
          (push (list :obj
                      (cons "name" mname)
                      (cons "isa" isa)
                      (cons "role" role)
                      (cons "domain" dom)
                      (cons "peripheral_class" dom)
                      (cons "unit" unit)
                      (cons "prop_keys" (cons :arr (sort prop-keys #'string<)))
                      (cons "class_count" (length class-names))
                      (cons "command_count" cmd-count))
                reg-cost-models)))

      ;; 2. CORE:*BUFPLAN-HOSTS* (memory/copy/upload/readback/display rates, flagging nil gaps)
      (dolist (bh (sort (copy-list (cm-opt-global "CORE" "*BUFPLAN-HOSTS*"))
                        #'string< :key (lambda (x) (cm-str (car x)))))
        (let* ((hkw (car bh))
               (hname (cm-str hkw))
               (props (cdr bh))
               (hdom (cm-classify-name hkw "gpu"))
               (mems (sort (mapcar (lambda (m) (cm-str (car m))) (getf props :memories)) #'string<))
               (engs (sort (mapcar (lambda (e) (cm-str (car e))) (getf props :engines)) #'string<))
               (rates (getf props :rates))
               (unmeas 0))
          (dolist (r (sort (copy-list rates) #'string< :key (lambda (x) (cm-rate-key-str (car x)))))
            (let* ((rkey (car r))
                   (raw (second r))
                   (val (cond ((numberp raw) raw)
                              ((and (consp raw) (eq (car raw) :fit) (fboundp 'bufplan-fit-rate))
                               (apply #'bufplan-fit-rate (cdr raw)))
                              (t nil)))
                   (rks (cm-rate-key-str rkey))
                   (rdom (cm-rate-domain hdom rkey)))
              (unless (numberp val) (setq unmeas (1+ unmeas)))
              (push (cm-make-probe
                     :id (format nil "bufplan:~A:rate:~A" hname rks)
                     :domain rdom
                     :peripheral-class rdom
                     :source-registry "bufplan-hosts"
                     :target-kind "rate"
                     :owner hname
                     :key rks
                     :unit (cm-rate-unit rkey)
                     :measured (numberp val)
                     :value val
                     :lisp-form "define-buffer-host"
                     :lisp-owner (cm-kw-str hkw)
                     :lisp-section ":rates"
                     :lisp-key (cm-lisp-form-str rkey))
                    probes)))
          (push (list :obj
                      (cons "host" hname)
                      (cons "domain" hdom)
                      (cons "peripheral_class" hdom)
                      (cons "memories" (cons :arr mems))
                      (cons "engines" (cons :arr engs))
                      (cons "rate_count" (length rates))
                      (cons "unmeasured_rate_count" unmeas))
                reg-bufplan-hosts)))

      ;; 3. CORE:*PASSPLAN-HOSTS* (engines, transfers, pass-cost, barriers across CPU/GPU/NPU/DSP/RSX)
      (dolist (ph (sort (copy-list (cm-opt-global "CORE" "*PASSPLAN-HOSTS*"))
                        #'string< :key (lambda (x) (cm-str (car x)))))
        (let* ((hkw (car ph))
               (hname (cm-str hkw))
               (props (cdr ph))
               (arch (cm-str (getf props :architecture)))
               (hdom (cm-classify-name hkw (if (eq (getf props :architecture) :cpu) "cpu" "gpu")))
               (engines (getf props :engines))
               (transfers (getf props :transfers))
               (pcost (getf props :pass-cost))
               (barriers (getf props :barriers))
               (eng-names nil))
          ;; Engine launch/per-item/switch costs
          (dolist (e (sort (copy-list engines) #'string< :key (lambda (x) (cm-str (car x)))))
            (let* ((ename (cm-str (car e)))
                   (ep (cdr e))
                   (edom (if (string= ename "cpu") "cpu" hdom))
                   (launch (getf ep :launch-cost))
                   (per-item (getf ep :per-item-cost))
                   (sw (getf ep :switch-cost)))
              (push ename eng-names)
              (push (cm-make-probe
                     :id (format nil "passplan:~A:engine:~A:launch-cost" hname ename)
                     :domain edom
                     :peripheral-class edom
                     :source-registry "passplan-hosts"
                     :target-kind "engine-cost"
                     :owner hname
                     :key (format nil "~A.launch-cost" ename)
                     :unit "units"
                     :measured (numberp launch)
                     :value launch
                     :lisp-form "define-pass-host"
                     :lisp-owner (cm-kw-str hkw)
                     :lisp-section ":engines"
                     :lisp-key (format nil "(~A :launch-cost)" (cm-kw-str (car e))))
                    probes)
              (when (numberp per-item)
                (push (cm-make-probe
                       :id (format nil "passplan:~A:engine:~A:per-item-cost" hname ename)
                       :domain edom
                       :peripheral-class edom
                       :source-registry "passplan-hosts"
                       :target-kind "engine-cost"
                       :owner hname
                       :key (format nil "~A.per-item-cost" ename)
                       :unit "units"
                       :measured t
                       :value per-item
                       :lisp-form "define-pass-host"
                       :lisp-owner (cm-kw-str hkw)
                       :lisp-section ":engines"
                       :lisp-key (format nil "(~A :per-item-cost)" (cm-kw-str (car e))))
                      probes))
              (when (numberp sw)
                (push (cm-make-probe
                       :id (format nil "passplan:~A:engine:~A:switch-cost" hname ename)
                       :domain edom
                       :peripheral-class edom
                       :source-registry "passplan-hosts"
                       :target-kind "engine-cost"
                       :owner hname
                       :key (format nil "~A.switch-cost" ename)
                       :unit "units"
                       :measured t
                       :value sw
                       :lisp-form "define-pass-host"
                       :lisp-owner (cm-kw-str hkw)
                       :lisp-section ":engines"
                       :lisp-key (format nil "(~A :switch-cost)" (cm-kw-str (car e))))
                      probes))))
          ;; Memory-to-memory transfer edges
          (dolist (tr (sort (copy-list transfers) #'string<
                            :key (lambda (x) (format nil "~A->~A" (cm-str (getf x :from)) (cm-str (getf x :to))))))
            (let* ((from (cm-str (getf tr :from)))
                   (to (cm-str (getf tr :to)))
                   (launch (getf tr :launch))
                   (perkib (getf tr :per-kib)))
              (push (cm-make-probe
                     :id (format nil "passplan:~A:transfer:~A->~A:launch" hname from to)
                     :domain "memory_bus"
                     :peripheral-class "memory_bus"
                     :source-registry "passplan-hosts"
                     :target-kind "transfer"
                     :owner hname
                     :key (format nil "~A->~A.launch" from to)
                     :unit "units"
                     :measured (numberp launch)
                     :value launch
                     :lisp-form "define-pass-host"
                     :lisp-owner (cm-kw-str hkw)
                     :lisp-section ":transfers"
                     :lisp-key (format nil "(~A ~A :launch)" (cm-kw-str (getf tr :from)) (cm-kw-str (getf tr :to))))
                    probes)
              (push (cm-make-probe
                     :id (format nil "passplan:~A:transfer:~A->~A:per-kib" hname from to)
                     :domain "memory_bus"
                     :peripheral-class "memory_bus"
                     :source-registry "passplan-hosts"
                     :target-kind "transfer"
                     :owner hname
                     :key (format nil "~A->~A.per-kib" from to)
                     :unit "units"
                     :measured (numberp perkib)
                     :value perkib
                     :lisp-form "define-pass-host"
                     :lisp-owner (cm-kw-str hkw)
                     :lisp-section ":transfers"
                     :lisp-key (format nil "(~A ~A :per-kib)" (cm-kw-str (getf tr :from)) (cm-kw-str (getf tr :to))))
                    probes)))
          ;; Render/compute pass costs
          (loop for (pk pv) on pcost by #'cddr do
            (let ((pks (cm-str pk)))
              (push (cm-make-probe
                     :id (format nil "passplan:~A:pass-cost:~A" hname pks)
                     :domain hdom
                     :peripheral-class hdom
                     :source-registry "passplan-hosts"
                     :target-kind "pass-cost"
                     :owner hname
                     :key pks
                     :unit "units"
                     :measured (numberp pv)
                     :value pv
                     :lisp-form "define-pass-host"
                     :lisp-owner (cm-kw-str hkw)
                     :lisp-section ":pass-cost"
                     :lisp-key (cm-kw-str pk))
                    probes)))
          ;; Surgical barriers
          (dolist (b (sort (copy-list barriers) #'string< :key (lambda (x) (cm-str (getf x :name)))))
            (let* ((bkw (getf b :name))
                   (bname (cm-str bkw))
                   (bcost (getf b :cost)))
              (push (cm-make-probe
                     :id (format nil "passplan:~A:barrier:~A" hname bname)
                     :domain hdom
                     :peripheral-class hdom
                     :source-registry "passplan-hosts"
                     :target-kind "barrier"
                     :owner hname
                     :key bname
                     :unit "units"
                     :measured (numberp bcost)
                     :value bcost
                     :lisp-form "define-pass-host"
                     :lisp-owner (cm-kw-str hkw)
                     :lisp-section ":barriers"
                     :lisp-key (cm-kw-str bkw))
                    probes)))
          (push (list :obj
                      (cons "host" hname)
                      (cons "architecture" arch)
                      (cons "domain" hdom)
                      (cons "peripheral_class" hdom)
                      (cons "engines" (cons :arr (sort eng-names #'string<)))
                      (cons "transfer_count" (length transfers))
                      (cons "barrier_count" (length barriers)))
                reg-passplan-hosts)))

      ;; 4. ISEL:*HOSTISAS* (peripheral host back ends: scanout latches & event sources)
      (dolist (hm (sort (copy-list hostisa-meta) #'string< :key (lambda (x) (getf (cdr x) :name))))
        (let* ((info (cdr hm))
               (hname (getf info :name))
               (api (getf info :api))
               (dom (getf info :domain))
               (row-var (getf info :row-var))
               (row-host (getf info :row-host))
               (sources (getf info :sources))
               (src-names nil))
          (dolist (s (sort (copy-list sources) #'string< :key (lambda (x) (cm-str (car x)))))
            (let* ((sname (cm-str (car s)))
                   (sp (cdr s))
                   (latch-real (getf sp :latch-real))
                   (latch (getf sp :latch))
                   (has-ver (member :latch-real-verified sp))
                   (ver (if has-ver (getf sp :latch-real-verified) t)))
              (push sname src-names)
              (when (or latch-real latch (member :latch-real sp))
                (let ((lv (or latch-real latch)))
                  (push (cm-make-probe
                         :id (format nil "hostisa:~A:source:~A:latch" hname sname)
                         :domain dom
                         :peripheral-class dom
                         :source-registry "hostisas"
                         :target-kind "source-latch"
                         :owner hname
                         :key (format nil "~A.latch-real" sname)
                         :unit "ns"
                         :measured (and (numberp lv) (not (null ver)))
                         :value lv
                         :lisp-form "defhostisa"
                         :lisp-owner hname
                         :lisp-section ":sources"
                         :lisp-key (format nil "(~A :latch-real)" sname))
                        probes)))))
          (push (list :obj
                      (cons "name" hname)
                      (cons "api" api)
                      (cons "domain" dom)
                      (cons "peripheral_class" dom)
                      (cons "row_var" (or row-var :null))
                      (cons "row_host" (or row-host :null))
                      (cons "sources" (cons :arr (sort src-names #'string<))))
                reg-hostisas)))

      ;; 5. CORE:*API-CALLS* (ALL peripheral APIs: FastRPC, media codecs, io_uring, evdev, wayland, vk, net, storage, etc.)
      (dolist (c (sort (copy-list *api-calls*) #'string<
                       :key (lambda (x) (format nil "~A|~A" (cm-str (caar x)) (cdar x)))))
        (let* ((api (caar c))
               (apis (cm-str api))
               (cmd (cdar c))
               (props (cdr c))
               (dom (cm-api-domain api hostisa-meta))
               (cost (getf props :cost))
               (by-codec (getf props :cost-by-codec))
               (by-size (getf props :cost-by-size))
               (late (getf props :late))
               (after (getf props :after))
               (price (getf props :price))
               (emitted nil))
          (when cost
            (let ((cpu (getf cost :cpu)))
              (setq emitted t)
              (push (cm-make-probe
                     :id (format nil "apicall:~A:~A:cpu" apis cmd)
                     :domain dom
                     :peripheral-class dom
                     :source-registry "api-calls"
                     :target-kind "api-call"
                     :owner apis
                     :key (format nil "~A.cpu" cmd)
                     :unit "ns"
                     :measured (numberp cpu)
                     :value cpu
                     :lisp-form "defapicall"
                     :lisp-owner (cm-kw-str api)
                     :lisp-section ":cost"
                     :lisp-key (format nil "~S :cpu" cmd))
                    probes))
            (dolist (per (getf cost :per))
              (let ((unit-name (cm-str (first per)))
                    (val (second per)))
                (push (cm-make-probe
                       :id (format nil "apicall:~A:~A:per:~A" apis cmd unit-name)
                       :domain dom
                       :peripheral-class dom
                       :source-registry "api-calls"
                       :target-kind "api-call"
                       :owner apis
                       :key (format nil "~A.per.~A" cmd unit-name)
                       :unit "ns-per-1000"
                       :measured (numberp val)
                       :value val
                       :lisp-form "defapicall"
                       :lisp-owner (cm-kw-str api)
                       :lisp-section ":cost"
                       :lisp-key (format nil "~S :per ~A" cmd unit-name))
                      probes))))
          (dolist (cc (sort (copy-list by-codec) #'string< :key (lambda (x) (cm-str (car x)))))
            (let* ((cname (cm-str (car cc)))
                   (cpu (getf (cdr cc) :cpu)))
              (setq emitted t)
              (push (cm-make-probe
                     :id (format nil "apicall:~A:~A:codec:~A" apis cmd cname)
                     :domain dom
                     :peripheral-class dom
                     :source-registry "api-calls"
                     :target-kind "codec-cost"
                     :owner apis
                     :key (format nil "~A.codec.~A" cmd cname)
                     :unit "ns"
                     :measured (numberp cpu)
                     :value cpu
                     :lisp-form "defapicall"
                     :lisp-owner (cm-kw-str api)
                     :lisp-section ":cost-by-codec"
                     :lisp-key (format nil "~S ~A" cmd cname))
                    probes)))
          (dolist (sc (sort (copy-list by-size) #'string< :key (lambda (x) (cm-str (car x)))))
            (let* ((sname (cm-str (car sc)))
                   (cpu (getf (cdr sc) :cpu))
                   (gpu (getf (cdr sc) :gpu))
                   (val (or gpu cpu)))
              (setq emitted t)
              (push (cm-make-probe
                     :id (format nil "apicall:~A:~A:size:~A" apis cmd sname)
                     :domain dom
                     :peripheral-class dom
                     :source-registry "api-calls"
                     :target-kind "size-cost"
                     :owner apis
                     :key (format nil "~A.size.~A" cmd sname)
                     :unit "ns"
                     :measured (numberp val)
                     :value val
                     :lisp-form "defapicall"
                     :lisp-owner (cm-kw-str api)
                     :lisp-section ":cost-by-size"
                     :lisp-key (format nil "~S ~A" cmd sname))
                    probes)))
          (when (or (numberp late) (member :late props))
            (setq emitted t)
            (push (cm-make-probe
                   :id (format nil "apicall:~A:~A:late" apis cmd)
                   :domain dom
                   :peripheral-class dom
                   :source-registry "api-calls"
                   :target-kind "api-call"
                   :owner apis
                   :key (format nil "~A.late" cmd)
                   :unit "ns"
                   :measured (numberp late)
                   :value late
                   :lisp-form "defapicall"
                   :lisp-owner (cm-kw-str api)
                   :lisp-section ":late"
                   :lisp-key (format nil "~S :late" cmd))
                  probes))
          (when (or (numberp after) (member :after props))
            (setq emitted t)
            (push (cm-make-probe
                   :id (format nil "apicall:~A:~A:after" apis cmd)
                   :domain dom
                   :peripheral-class dom
                   :source-registry "api-calls"
                   :target-kind "api-call"
                   :owner apis
                   :key (format nil "~A.after" cmd)
                   :unit "ns"
                   :measured (numberp after)
                   :value after
                   :lisp-form "defapicall"
                   :lisp-owner (cm-kw-str api)
                   :lisp-section ":after"
                   :lisp-key (format nil "~S :after" cmd))
                  probes))
          (when (and (not emitted) (null price) (not (getf props :splits)))
            ;; Unmeasured API call with neither :cost nor :price nor :splits -> surface it!
            (push (cm-make-probe
                   :id (format nil "apicall:~A:~A:cpu" apis cmd)
                   :domain dom
                   :peripheral-class dom
                   :source-registry "api-calls"
                   :target-kind "api-call"
                   :owner apis
                   :key (format nil "~A.cpu" cmd)
                   :unit "ns"
                   :measured nil
                   :value nil
                   :lisp-form "defapicall"
                   :lisp-owner (cm-kw-str api)
                   :lisp-section ":cost"
                   :lisp-key (format nil "~S :cpu" cmd))
                  probes))))

      ;; 6. CORE:*CONTEND-MODELS* (shared bus / interconnect / DRAM / PCIe / DMA contention)
      (dolist (cm (sort (copy-list (cm-opt-global "CORE" "*CONTEND-MODELS*"))
                        #'string< :key (lambda (x) (cm-str (car x)))))
        (let* ((cname (cm-str (car cm)))
               (props (cdr cm))
               (alg (cm-str (getf props :algorithm)))
               (resources (getf props :resources))
               (res-names nil))
          (dolist (r (sort (copy-list resources) #'string< :key (lambda (x) (cm-str (car x)))))
            (let* ((rkw (car r))
                   (rname (cm-str rkw))
                   (mbps (getf (cdr r) :mbps)))
              (push rname res-names)
              (push (cm-make-probe
                     :id (format nil "contend:~A:resource:~A:mbps" cname rname)
                     :domain "memory_bus"
                     :peripheral-class "memory_bus"
                     :source-registry "contend-models"
                     :target-kind "contend-resource"
                     :owner cname
                     :key (format nil "~A.mbps" rname)
                     :unit "mbps"
                     :measured (numberp mbps)
                     :value mbps
                     :lisp-form "defcontend"
                     :lisp-owner cname
                     :lisp-section ":resources"
                     :lisp-key (format nil "(~A :mbps)" (cm-kw-str rkw)))
                    probes)))
          (push (list :obj
                      (cons "name" cname)
                      (cons "algorithm" alg)
                      (cons "domain" "memory_bus")
                      (cons "peripheral_class" "memory_bus")
                      (cons "resources" (cons :arr (sort res-names #'string<))))
                reg-contend-models)))

      ;; Sort probes deterministically by id and compute summary counts
      (let* ((sorted-probes (sort probes #'string< :key (lambda (p) (getf p :id))))
             (probe-objs (mapcar (lambda (p) (getf p :obj)) sorted-probes))
             (total 0)
             (measured 0)
             (unmeasured 0)
             (by-domain (make-hash-table :test 'equal)))
        (dolist (po probe-objs)
          (setq total (1+ total))
          (let ((dom (cdr (assoc "domain" (cdr po) :test #'string=)))
                (meas (eq (cdr (assoc "measured" (cdr po) :test #'string=)) :true)))
            (if meas (setq measured (1+ measured)) (setq unmeasured (1+ unmeasured)))
            (setf (gethash dom by-domain) (1+ (or (gethash dom by-domain) 0)))))
        (let ((dom-fields nil))
          (dolist (d *cost-manifest-domains*)
            (let ((cnt (or (gethash d by-domain) 0)))
              (when (> cnt 0)
                (push (cons d cnt) dom-fields))))
          (list :total total
                :measured measured
                :unmeasured unmeasured
                :domains-used (length dom-fields)
                :by-domain (nreverse dom-fields)
                :cost-models (nreverse reg-cost-models)
                :bufplan-hosts (nreverse reg-bufplan-hosts)
                :passplan-hosts (nreverse reg-passplan-hosts)
                :hostisas (nreverse reg-hostisas)
                :contend-models (nreverse reg-contend-models)
                :probes probe-objs)))))

  (defun cost-manifest-summary ()
    "Return a summary plist of the live cost manifest without writing JSON."
    (let ((d (cm-collect-manifest-data)))
      (list :schema *cost-manifest-schema*
            :total-probes (getf d :total)
            :measured-probes (getf d :measured)
            :unmeasured-probes (getf d :unmeasured)
            :domains-used (getf d :domains-used)
            :by-domain (getf d :by-domain)
            :cost-models (length (getf d :cost-models))
            :bufplan-hosts (length (getf d :bufplan-hosts))
            :passplan-hosts (length (getf d :passplan-hosts))
            :hostisas (length (getf d :hostisas))
            :contend-models (length (getf d :contend-models)))))

  (defun emit-cost-manifest (&optional (out *standard-output*))
    "Emit the deterministic universal peripheral-generic cost-probe manifest JSON to OUT."
    (let* ((d (cm-collect-manifest-data))
           (doc
            (list :obj
                  (cons "schema" *cost-manifest-schema*)
                  (cons "domains" (cons :arr *cost-manifest-domains*))
                  (cons "export_schema"
                        (list :obj
                              (cons "package" "core")
                              (cons "filename_pattern" "xspe-cost-<hardware-slug>.lisp")
                              (cons "sections"
                                    (list :obj
                                          (cons "cost_model" "(defcostmodel <name> :isa <isa> :role <role> :unit <unit> :doc <doc> :props (...) :rows (...))")
                                          (cons "vk_command" "(defvkcost <model> \"<command>\" \"<group>\" :gpu (...) :cpu (...))")
                                          (cons "bufplan_rates" "(define-buffer-host <host> :rates ((<key> <rate>) ...))")
                                          (cons "passplan_host" "(define-pass-host <host> :architecture <arch> :engines (...) :transfers (...) :pass-cost (...) :barriers (...))")
                                          (cons "api_call" "(defapicall <api> \"<command>\" :kind <kind> :cost (...) ...)")
                                          (cons "contend" "(defcontend <name> :algorithm <alg> :resources ((<res> :mbps <n> :efficiency-permille <n>) ...))")))))
                  (cons "summary"
                        (list :obj
                              (cons "total_probes" (getf d :total))
                              (cons "measured_probes" (getf d :measured))
                              (cons "unmeasured_probes" (getf d :unmeasured))
                              (cons "cost_models" (length (getf d :cost-models)))
                              (cons "bufplan_hosts" (length (getf d :bufplan-hosts)))
                              (cons "passplan_hosts" (length (getf d :passplan-hosts)))
                              (cons "hostisas" (length (getf d :hostisas)))
                              (cons "contend_models" (length (getf d :contend-models)))
                              (cons "by_domain" (cons :obj (getf d :by-domain)))))
                  (cons "registries"
                        (list :obj
                              (cons "cost_models" (cons :arr (getf d :cost-models)))
                              (cons "bufplan_hosts" (cons :arr (getf d :bufplan-hosts)))
                              (cons "passplan_hosts" (cons :arr (getf d :passplan-hosts)))
                              (cons "hostisas" (cons :arr (getf d :hostisas)))
                              (cons "contend_models" (cons :arr (getf d :contend-models)))))
                  (cons "probes" (cons :arr (getf d :probes))))))
      (cm-write-json doc out 0)
      (write-char #\Newline out)
      t))

  (defun write-cost-manifest (path)
    "Write the universal hardware cost-probe manifest JSON to PATH."
    (with-open-file (out path :direction :output :if-exists :supersede)
      (emit-cost-manifest out))
    path))
