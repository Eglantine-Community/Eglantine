;;;; cost-manifest.lisp - declarative universal hardware cost-probe manifest emitter (xspe -> Amberlith).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Walks every live cost and peripheral registry loaded in ctil with zero hardcoded chip, vendor,
;;;; or peripheral name tables:
;;;;   - CORE:*COST-MODELS*    (defcostmodel props, instruction classes, DEFVKCOST command fits)
;;;;   - CORE:*BUFPLAN-HOSTS*  (define-buffer-host :rates, surfacing nil unmeasured entries)
;;;;   - CORE:*PASSPLAN-HOSTS* (define-pass-host engines, transfers, pass-cost, barriers)
;;;;   - ISEL:*HOSTISAS*       (defhostisa :row category and event source latches, when :isel loaded)
;;;;   - CORE:*API-CALLS*      (defapicall / defhostcmd costs, per-codec, per-size, wait/late/after)
;;;;   - CORE:*CONTEND-MODELS* (defcontend shared bus/memory resources, surfacing nil capacities)
;;;;
;;;; Emits deterministic, zero-PII JSON ("xspe-cost-manifest-v1") on demand; no manifest is committed.

(in-package :core)

(eval-when (:compile-toplevel :load-toplevel :execute)

  (defparameter *cost-manifest-schema* "xspe-cost-manifest-v1")

  ;; ---- small helpers ---------------------------------------------------------------------------

  (defun cm-str (x)
    (cond ((stringp x) x)
          ((symbolp x) (string-downcase (symbol-name x)))
          ((integerp x) (format nil "~D" x))
          (t (format nil "~(~A~)" x))))

  (defun cm-kw (x)
    (if (keywordp x) (concatenate 'string ":" (string-downcase (symbol-name x))) (cm-str x)))

  (defun cm-join (sep xs)
    (with-output-to-string (out)
      (let ((first t))
        (dolist (x xs)
          (unless first (write-string sep out))
          (setq first nil)
          (write-string x out)))))

  (defun cm-lisp-str (x)
    (cond ((keywordp x) (cm-kw x))
          ((null x) "nil")
          ((eq x t) "t")
          ((symbolp x) (string-downcase (symbol-name x)))
          ((stringp x) (format nil "~S" x))
          ((consp x) (concatenate 'string "(" (cm-join " " (mapcar #'cm-lisp-str x)) ")"))
          (t (format nil "~A" x))))

  (defun cm-opt-global (pkg sym)
    (let* ((p (find-package pkg)) (s (and p (find-symbol sym p))))
      (and s (boundp s) (symbol-value s))))

  (defun cm-ends-with (s suf)
    (let ((ls (length s)) (lf (length suf)))
      (and (>= ls lf) (string-equal s suf :start1 (- ls lf)))))

  (defun cm-unit-from-key (k)
    "Infer physical unit strictly from standard key suffix."
    (dolist (p '(("-ns" . "ns") ("-us" . "us") ("-fs" . "fs") ("-mbps" . "mbps")
                 ("-gbps" . "gbps") ("-bytes" . "bytes") ("-kib" . "kib")
                 ("-mhz" . "mhz") ("-cycles" . "cycle") ("-permille" . "permille")
                 ("-milli" . "permille"))
               "units")
      (when (cm-ends-with k (car p)) (return (cdr p)))))

  (defun cm-row-domain (row-var)
    "Derive generic category directly from a hostisa :row variable (XSPE_<CAT>_HOST -> cat)."
    (when (and (stringp row-var) (> (length row-var) 0))
      (let ((s (string-downcase row-var)))
        (when (and (>= (length s) 5) (string= s "xspe_" :end1 5)) (setq s (subseq s 5)))
        (when (cm-ends-with s "_host") (setq s (subseq s 0 (- (length s) 5))))
        (and (> (length s) 0) s))))

  ;; ---- compact RFC-8259 JSON emitter -----------------------------------------------------------

  (defun cm-jstr (s out)
    (write-char #\" out)
    (dotimes (i (length s))
      (let* ((ch (char s i)) (c (char-code ch)))
        (cond ((char= ch #\") (write-string "\\\"" out))
              ((char= ch #\\) (write-string "\\\\" out))
              ((= c 8)  (write-string "\\b" out)) ((= c 9)  (write-string "\\t" out))
              ((= c 10) (write-string "\\n" out)) ((= c 12) (write-string "\\f" out))
              ((= c 13) (write-string "\\r" out))
              ((< c 32) (format out "\\u~4,'0X" c))
              (t (write-char ch out)))))
    (write-char #\" out))

  (defun cm-jnum (n out)
    (if (integerp n)
        (format out "~D" n)
        (let* ((d (float n 1d0)) (neg (< d 0.0d0))
               (scaled (round (* (if neg (- d) d) 1000000.0d0)))
               (whole (floor scaled 1000000)) (frac (mod scaled 1000000)))
          (when neg (write-char #\- out))
          (if (= frac 0)
              (format out "~D" whole)
              (let* ((fs (format nil "~6,'0D" frac)) (end (length fs)))
                (loop while (and (> end 1) (char= (char fs (1- end)) #\0)) do (decf end))
                (format out "~D.~A" whole (subseq fs 0 end)))))))

  (defun cm-indent (n out) (dotimes (k n) (write-char #\Space out)))

  (defun cm-write-json (v out &optional (ind 0))
    (cond
      ((or (null v) (eq v :null)) (write-string "null" out))
      ((eq v :true) (write-string "true" out))
      ((eq v :false) (write-string "false" out))
      ((stringp v) (cm-jstr v out))
      ((numberp v) (cm-jnum v out))
      ((and (consp v) (eq (car v) :arr))
       (let* ((xs (cdr v)) (nxt (+ ind 2))
              (flat (every (lambda (e) (or (stringp e) (numberp e) (member e '(:true :false :null)))) xs)))
         (if (null xs) (write-string "[]" out)
             (progn
               (write-char #\[ out)
               (let ((first t))
                 (dolist (e xs)
                   (unless first (write-char #\, out)) (setq first nil)
                   (if flat (write-char #\Space out) (progn (write-char #\Newline out) (cm-indent nxt out)))
                   (cm-write-json e out nxt)))
               (if flat (write-string " ]" out) (progn (write-char #\Newline out) (cm-indent ind out) (write-char #\] out)))))))
      ((and (consp v) (eq (car v) :obj))
       (let ((fs (cdr v)) (nxt (+ ind 2)))
         (if (null fs) (write-string "{}" out)
             (progn
               (write-char #\{ out) (write-char #\Newline out)
               (let ((first t))
                 (dolist (f fs)
                   (unless first (write-char #\, out) (write-char #\Newline out)) (setq first nil)
                   (cm-indent nxt out) (cm-jstr (car f) out) (write-string ": " out)
                   (cm-write-json (cdr f) out nxt)))
               (write-char #\Newline out) (cm-indent ind out) (write-char #\} out)))))
      (t (cm-jstr (cm-str v) out))))

  ;; ---- probe constructor and per-registry collectors -------------------------------------------

  (defun cm-probe (id dom reg kind owner key unit meas val form lown lsec lkey)
    (list :id id
          :obj (list :obj (cons "id" id) (cons "domain" dom) (cons "registry" reg)
                     (cons "target_kind" kind) (cons "owner" owner) (cons "key" key)
                     (cons "unit" (or unit "units")) (cons "measured" (if meas :true :false))
                     (cons "value" (if (numberp val) val :null))
                     (cons "lisp_target" (list :obj (cons "form" form) (cons "owner" lown)
                                               (cons "section" lsec) (cons "key" lkey))))))

  (defun cm-collect-cost-models ()
    (let ((probes nil) (regs nil))
      (dolist (m (sort (copy-list *cost-models*) #'string< :key (lambda (x) (string-downcase (cm-str (costm-name x))))))
        (let* ((mn (string-downcase (cm-str (costm-name m)))) (props (costm-props m))
               (dom (cm-str (or (getf props :domain) (costm-role m))))
               (unit (cm-str (costm-unit m))) (pkeys nil) (ccnt 0))
          (loop for (k v) on props by #'cddr do
            (let ((ks (cm-str k)))
              (push ks pkeys)
              (when (or (numberp v) (null v))
                (push (cm-probe (format nil "cost_model:~A:prop:~A" mn ks) dom "cost-models" "prop"
                                mn ks (cm-unit-from-key ks) (numberp v) v "defcostmodel" mn ":props" (cm-kw k))
                      probes))))
          (maphash (lambda (cls es)
                     (incf ccnt)
                     (let ((cs (cm-str cls)))
                       (dolist (we (sort (copy-list es) #'string< :key (lambda (e) (cm-str (car e)))))
                         (let ((ws (cm-str (car we))) (rtp (and (cdr we) (cost-rtp (cdr we)))))
                           (push (cm-probe (format nil "cost_model:~A:class:~A:~A" mn cs ws) dom "cost-models" "insn-class"
                                           mn (format nil "~A.~A" cs ws) unit (numberp rtp) rtp
                                           "defcostmodel" mn ":rows" (format nil "(~A (~A ...))" (cm-kw cls) (cm-kw (car we))))
                                 probes)))))
                   (costm-classes m))
          (dolist (cmd (sort (copy-list (costm-commands m)) #'string< :key (lambda (e) (format nil "~A|~A" (caar e) (cdar e)))))
            (let* ((cn (caar cmd)) (grp (cdar cmd)))
              (dolist (pair (list (list "gpu" ":gpu" (and (second cmd) (second (assoc :a (getf (second cmd) :terms)))))
                                  (list "cpu" ":cpu" (and (third cmd) (second (assoc :a (getf (third cmd) :terms)))))))
                (push (cm-probe (format nil "vkcost:~A:~A:~A:~A" mn cn grp (first pair)) "gpu" "vkcost" "command-fit"
                                mn (format nil "~A[~A].~A" cn grp (first pair)) "ns" (numberp (third pair)) (third pair)
                                "defvkcost" mn (second pair) (format nil "~S ~S" cn grp))
                      probes))))
          (push (list :obj (cons "name" mn) (cons "isa" (cm-str (costm-isa m))) (cons "role" (cm-str (costm-role m)))
                      (cons "domain" dom) (cons "unit" unit) (cons "prop_keys" (cons :arr (sort pkeys #'string<)))
                      (cons "class_count" ccnt) (cons "command_count" (length (costm-commands m))))
                regs)))
      (values probes (nreverse regs))))

  (defun cm-collect-bufplan-hosts ()
    (let ((probes nil) (regs nil))
      (dolist (bh (sort (copy-list (cm-opt-global "CORE" "*BUFPLAN-HOSTS*")) #'string< :key (lambda (x) (cm-str (car x)))))
        (let* ((hkw (car bh)) (hn (cm-str hkw)) (props (cdr bh)) (rates (getf props :rates)) (unm 0))
          (dolist (r (sort (copy-list rates) #'string< :key (lambda (x) (cm-join "." (mapcar #'cm-str (if (consp (car x)) (car x) (list (car x))))))))
            (let* ((rk (car r)) (raw (second r))
                   (rks (if (consp rk) (cm-join "." (mapcar #'cm-str rk)) (cm-str rk)))
                   (val (cond ((numberp raw) raw)
                              ((and (consp raw) (eq (car raw) :fit) (fboundp 'bufplan-fit-rate)) (apply #'bufplan-fit-rate (cdr raw)))
                              (t nil)))
                   (dom (if (consp rk) (cm-str (car rk)) "bufplan"))
                   (unit (if (and (consp rk) (member (car rk) '(:call :submit :wait :fence :barrier))) "fs-per-call" "fs-per-byte")))
              (unless (numberp val) (incf unm))
              (push (cm-probe (format nil "bufplan:~A:rate:~A" hn rks) dom "bufplan-hosts" "rate"
                              hn rks unit (numberp val) val "define-buffer-host" (cm-kw hkw) ":rates" (cm-lisp-str rk))
                    probes)))
          (push (list :obj (cons "host" hn)
                      (cons "memories" (cons :arr (sort (mapcar (lambda (m) (cm-str (car m))) (getf props :memories)) #'string<)))
                      (cons "engines" (cons :arr (sort (mapcar (lambda (e) (cm-str (car e))) (getf props :engines)) #'string<)))
                      (cons "rate_count" (length rates)) (cons "unmeasured_rate_count" unm))
                regs)))
      (values probes (nreverse regs))))

  (defun cm-collect-passplan-hosts ()
    (let ((probes nil) (regs nil))
      (dolist (ph (sort (copy-list (cm-opt-global "CORE" "*PASSPLAN-HOSTS*")) #'string< :key (lambda (x) (cm-str (car x)))))
        (let* ((hkw (car ph)) (hn (cm-str hkw)) (props (cdr ph))
               (dom (if (eq (getf props :architecture) :cpu) "cpu" "passplan"))
               (engs (getf props :engines)) (trs (getf props :transfers)) (bs (getf props :barriers)))
          (dolist (e (sort (copy-list engs) #'string< :key (lambda (x) (cm-str (car x)))))
            (let ((en (cm-str (car e))) (ep (cdr e)))
              (dolist (ek '(:launch-cost :per-item-cost :switch-cost))
                (when (or (eq ek :launch-cost) (numberp (getf ep ek)))
                  (let ((v (getf ep ek)) (eks (cm-str ek)))
                    (push (cm-probe (format nil "passplan:~A:engine:~A:~A" hn en eks) (if (string= en "cpu") "cpu" dom)
                                    "passplan-hosts" "engine-cost" hn (format nil "~A.~A" en eks) "units" (numberp v) v
                                    "define-pass-host" (cm-kw hkw) ":engines" (format nil "(~A ~A)" (cm-kw (car e)) (cm-kw ek)))
                          probes))))))
          (dolist (tr (sort (copy-list trs) #'string< :key (lambda (x) (format nil "~A->~A" (cm-str (getf x :from)) (cm-str (getf x :to))))))
            (let ((fr (cm-str (getf tr :from))) (to (cm-str (getf tr :to))))
              (dolist (tk '(:launch :per-kib))
                (let ((v (getf tr tk)) (tks (cm-str tk)))
                  (push (cm-probe (format nil "passplan:~A:transfer:~A->~A:~A" hn fr to tks) "transfer" "passplan-hosts"
                                  "transfer" hn (format nil "~A->~A.~A" fr to tks) "units" (numberp v) v
                                  "define-pass-host" (cm-kw hkw) ":transfers"
                                  (format nil "(~A ~A ~A)" (cm-kw (getf tr :from)) (cm-kw (getf tr :to)) (cm-kw tk)))
                        probes)))))
          (loop for (pk pv) on (getf props :pass-cost) by #'cddr do
            (let ((pks (cm-str pk)))
              (push (cm-probe (format nil "passplan:~A:pass-cost:~A" hn pks) dom "passplan-hosts" "pass-cost"
                              hn pks "units" (numberp pv) pv "define-pass-host" (cm-kw hkw) ":pass-cost" (cm-kw pk))
                    probes)))
          (dolist (b (sort (copy-list bs) #'string< :key (lambda (x) (cm-str (getf x :name)))))
            (let ((bn (cm-str (getf b :name))) (bc (getf b :cost)))
              (push (cm-probe (format nil "passplan:~A:barrier:~A" hn bn) dom "passplan-hosts" "barrier"
                              hn bn "units" (numberp bc) bc "define-pass-host" (cm-kw hkw) ":barriers" (cm-kw (getf b :name)))
                    probes)))
          (push (list :obj (cons "host" hn) (cons "architecture" (cm-str (getf props :architecture)))
                      (cons "engines" (cons :arr (sort (mapcar (lambda (e) (cm-str (car e))) engs) #'string<)))
                      (cons "transfer_count" (length trs)) (cons "barrier_count" (length bs)))
                regs)))
      (values probes (nreverse regs))))

  (defun cm-collect-hostisas ()
    (let ((probes nil) (regs nil) (api-dom nil))
      (dolist (h (sort (copy-list (cm-opt-global "ISEL" "*HOSTISAS*")) #'string< :key (lambda (x) (cm-str (car x)))))
        (let* ((name (cm-str (car h))) (props (cdr h)) (row (getf props :row))
               (rvar (and (consp row) (first row))) (rhost (and (consp row) (second row)))
               (api (or (getf props :api) (intern (symbol-name (car h)) :keyword)))
               (dom (or (cm-row-domain rvar) (cm-str api))) (snames nil))
          (push (cons api dom) api-dom)
          (dolist (s (sort (copy-list (getf props :sources)) #'string< :key (lambda (x) (cm-str (car x)))))
            (let* ((sn (cm-str (car s))) (sp (cdr s)) (lv (or (getf sp :latch-real) (getf sp :latch)))
                   (ver (if (member :latch-real-verified sp) (getf sp :latch-real-verified) t)))
              (push sn snames)
              (when (or lv (member :latch-real sp))
                (push (cm-probe (format nil "hostisa:~A:source:~A:latch" name sn) dom "hostisas" "source-latch"
                                name (format nil "~A.latch-real" sn) "ns" (and (numberp lv) (not (null ver))) lv
                                "defhostisa" name ":sources" (format nil "(~A :latch-real)" sn))
                      probes))))
          (push (list :obj (cons "name" name) (cons "api" (cm-str api)) (cons "domain" dom)
                      (cons "row_var" (or rvar :null)) (cons "row_host" (or rhost :null))
                      (cons "sources" (cons :arr (sort snames #'string<))))
                regs)))
      (values probes (nreverse regs) api-dom)))

  (defun cm-collect-api-calls (api-dom)
    (let ((probes nil))
      (dolist (c (sort (copy-list *api-calls*) #'string< :key (lambda (x) (format nil "~A|~A" (cm-str (caar x)) (cdar x)))))
        (let* ((api (caar c)) (apis (cm-str api)) (cmd (cdar c)) (props (cdr c))
               (dom (or (cdr (assoc api api-dom)) apis)) (cost (getf props :cost)) (emitted nil))
          (when cost
            (setq emitted t)
            (push (cm-probe (format nil "apicall:~A:~A:cpu" apis cmd) dom "api-calls" "api-call"
                            apis (format nil "~A.cpu" cmd) "ns" (numberp (getf cost :cpu)) (getf cost :cpu)
                            "defapicall" (cm-kw api) ":cost" (format nil "~S :cpu" cmd))
                  probes)
            (dolist (per (getf cost :per))
              (push (cm-probe (format nil "apicall:~A:~A:per:~A" apis cmd (cm-str (first per))) dom "api-calls" "api-call"
                              apis (format nil "~A.per.~A" cmd (cm-str (first per))) "ns-per-1000" (numberp (second per)) (second per)
                              "defapicall" (cm-kw api) ":cost" (format nil "~S :per ~A" cmd (cm-str (first per))))
                    probes)))
          (dolist (spec '((:cost-by-codec "codec" "codec-cost" ":cost-by-codec") (:cost-by-size "size" "size-cost" ":cost-by-size")))
            (dolist (ent (sort (copy-list (getf props (first spec))) #'string< :key (lambda (x) (cm-str (car x)))))
              (setq emitted t)
              (let ((en (cm-str (car ent))) (v (or (getf (cdr ent) :gpu) (getf (cdr ent) :cpu))))
                (push (cm-probe (format nil "apicall:~A:~A:~A:~A" apis cmd (second spec) en) dom "api-calls" (third spec)
                                apis (format nil "~A.~A.~A" cmd (second spec) en) "ns" (numberp v) v
                                "defapicall" (cm-kw api) (fourth spec) (format nil "~S ~A" cmd en))
                      probes))))
          (dolist (fk '((:late . "late") (:after . "after")))
            (when (or (numberp (getf props (car fk))) (member (car fk) props))
              (setq emitted t)
              (let ((v (getf props (car fk))))
                (push (cm-probe (format nil "apicall:~A:~A:~A" apis cmd (cdr fk)) dom "api-calls" "api-call"
                                apis (format nil "~A.~A" cmd (cdr fk)) "ns" (numberp v) v
                                "defapicall" (cm-kw api) (cm-kw (car fk)) (format nil "~S ~A" cmd (cm-kw (car fk))))
                      probes))))
          (when (and (not emitted) (null (getf props :price)) (not (getf props :splits)))
            (push (cm-probe (format nil "apicall:~A:~A:cpu" apis cmd) dom "api-calls" "api-call"
                            apis (format nil "~A.cpu" cmd) "ns" nil nil "defapicall" (cm-kw api) ":cost" (format nil "~S :cpu" cmd))
                  probes))))
      probes))

  (defun cm-collect-contend-models ()
    (let ((probes nil) (regs nil))
      (dolist (cm (sort (copy-list (cm-opt-global "CORE" "*CONTEND-MODELS*")) #'string< :key (lambda (x) (cm-str (car x)))))
        (let ((cn (cm-str (car cm))) (props (cdr cm)) (rnames nil))
          (dolist (r (sort (copy-list (getf props :resources)) #'string< :key (lambda (x) (cm-str (car x)))))
            (let ((rn (cm-str (car r))) (mbps (getf (cdr r) :mbps)))
              (push rn rnames)
              (push (cm-probe (format nil "contend:~A:resource:~A:mbps" cn rn) "contend" "contend-models" "contend-resource"
                              cn (format nil "~A.mbps" rn) "mbps" (numberp mbps) mbps
                              "defcontend" cn ":resources" (format nil "(~A :mbps)" (cm-kw (car r))))
                    probes)))
          (push (list :obj (cons "name" cn) (cons "algorithm" (cm-str (getf props :algorithm)))
                      (cons "resources" (cons :arr (sort rnames #'string<))))
                regs)))
      (values probes (nreverse regs))))

  ;; ---- top-level manifest assembly & I/O -------------------------------------------------------

  (defun emit-cost-manifest (&optional (out *standard-output*))
    "Emit the deterministic universal hardware cost-probe manifest JSON to OUT."
    (multiple-value-bind (p-cm r-cm) (cm-collect-cost-models)
      (multiple-value-bind (p-bp r-bp) (cm-collect-bufplan-hosts)
        (multiple-value-bind (p-pp r-pp) (cm-collect-passplan-hosts)
          (multiple-value-bind (p-hi r-hi api-dom) (cm-collect-hostisas)
            (multiple-value-bind (p-ct r-ct) (cm-collect-contend-models)
              (let* ((all (sort (nconc p-cm p-bp p-pp p-hi (cm-collect-api-calls api-dom) p-ct)
                                #'string< :key (lambda (p) (getf p :id))))
                     (objs (mapcar (lambda (p) (getf p :obj)) all))
                     (meas 0) (unm 0) (by-dom (make-hash-table :test 'equal)) (dom-keys nil))
                (dolist (po objs)
                  (let ((dom (cdr (assoc "domain" (cdr po) :test #'string=))))
                    (if (eq (cdr (assoc "measured" (cdr po) :test #'string=)) :true) (incf meas) (incf unm))
                    (unless (gethash dom by-dom) (push dom dom-keys))
                    (setf (gethash dom by-dom) (1+ (or (gethash dom by-dom) 0)))))
                (let* ((sdoms (sort dom-keys #'string<))
                       (dfields (mapcar (lambda (d) (cons d (gethash d by-dom))) sdoms))
                       (doc (list :obj
                                  (cons "schema" *cost-manifest-schema*)
                                  (cons "domains" (cons :arr sdoms))
                                  (cons "export_schema"
                                        (list :obj (cons "package" "core")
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
                                        (list :obj (cons "total_probes" (+ meas unm)) (cons "measured_probes" meas)
                                              (cons "unmeasured_probes" unm) (cons "cost_models" (length r-cm))
                                              (cons "bufplan_hosts" (length r-bp)) (cons "passplan_hosts" (length r-pp))
                                              (cons "hostisas" (length r-hi)) (cons "contend_models" (length r-ct))
                                              (cons "by_domain" (cons :obj dfields))))
                                  (cons "registries"
                                        (list :obj (cons "cost_models" (cons :arr r-cm)) (cons "bufplan_hosts" (cons :arr r-bp))
                                              (cons "passplan_hosts" (cons :arr r-pp)) (cons "hostisas" (cons :arr r-hi))
                                              (cons "contend_models" (cons :arr r-ct))))
                                  (cons "probes" (cons :arr objs)))))
                  (cm-write-json doc out 0)
                  (write-char #\Newline out)
                  t))))))))

  (defun write-cost-manifest (path)
    "Write the universal hardware cost-probe manifest JSON to PATH."
    (with-open-file (out path :direction :output :if-exists :supersede)
      (emit-cost-manifest out))
    path))
