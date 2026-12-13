;;;; boot.lisp - a game's modules: its executable, the modules it ships, linked.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; (orbis-load-game path len): PATH (LEN bytes) is a game's directory, or
;;;; its executable (a name ending in ".bin" or ".elf"). The executable
;;;; (eboot.bin) is module 0; the modules a game ships that the kernel
;;;; loads before the executable runs (its libc and Fios2: sce_module/
;;;; libc.prx and libSceFios2.prx, as libSceSysmodule's preload for
;;;; libkernel does, shadPS4's src/core/libraries/sysmodule [SHADPS4]) come
;;;; next, when the directory has them; then everything is linked
;;;; (link.lisp). Other modules the game ships are loaded when it asks
;;;; (sceSysmoduleLoadModule, sceKernelLoadStartModule). -> FMT-OK or an
;;;; error. *GAME-DIR* / *GAME-DIR-LEN* keep the directory (/app0).

(in-package :os.orbis)

(declaim (type u64 *game-dir*)
         (type u32 *game-dir-len* *game-sfo* *game-sfo-size* *game-param-json* *game-param-json-size*))
(defparameter *game-dir* 0)
(defparameter *game-dir-len* 0)
(defparameter *game-sfo* 0)
(defparameter *game-sfo-size* 0)
(defparameter *game-param-json* 0)
(defparameter *game-param-json-size* 0)

(defun orbis-load-param (dir dir-len)
  "stage sce_sys/param.sfo or sce_sys/param.json under DIR for the window's title"
  (declare (type u64 dir) (type u32 dir-len))
  (setq *game-sfo* 0 *game-sfo-size* 0 *game-param-json* 0 *game-param-json-size* 0)
  (when (and (> dir-len 0) (<= (+ dir-len 24) 1024) (<= (+ *stage-top* 1024) (+ stage-base +stage-limit+)))
    (let* ((mark *stage-top*) (p (stage-alloc 1024)))
      (declare (type u32 mark p))
      (when (/= p 0)
        (guest-move p (wrap 32 dir) dir-len)
        (let* ((n (+ dir-len (put-literal (+ p dir-len) "/sce_sys/param.sfo")))
               (h (host-file-open p n)))
          (if (>= h 0)
              (let ((sz (host-file-size h)))
                (when (and (>= sz 20) (<= sz #x10000) (<= (+ *stage-top* sz) (+ stage-base +stage-limit+)))
                  (let ((f (stage-alloc (wrap 32 sz))))
                    (when (and (/= f 0) (= (host-file-read h 0 f (wrap 32 sz)) sz))
                      (setq *game-sfo* f *game-sfo-size* (wrap 32 sz)))))
                (host-file-close h))
              (let* ((n2 (+ dir-len (put-literal (+ p dir-len) "/sce_sys/param.json")))
                     (h2 (host-file-open p n2)))
                (when (>= h2 0)
                  (let ((sz (host-file-size h2)))
                    (when (and (> sz 0) (<= sz #x10000) (<= (+ *stage-top* sz) (+ stage-base +stage-limit+)))
                      (let ((f (stage-alloc (wrap 32 sz))))
                        (when (and (/= f 0) (= (host-file-read h2 0 f (wrap 32 sz)) sz))
                          (setq *game-param-json* f *game-param-json-size* (wrap 32 sz))))))
                  (host-file-close h2)))))
        (when (and (= *game-sfo* 0) (= *game-param-json* 0))
          (setq *stage-top* mark)))))
  nil)

(defun ends-with-p (ea len c1 c2 c3 c4)
  (declare (type u64 ea) (type u32 len) (type u8 c1 c2 c3 c4))
  (and (>= len 4) (= (mem-read 8 (+ ea (- len 4))) c1) (= (mem-read 8 (+ ea (- len 3))) c2)
       (= (mem-read 8 (+ ea (- len 2))) c3) (= (mem-read 8 (+ ea (- len 1))) c4)))

(defun module-say (m)
  (declare (type u32 m))
  (say 1 "orbis: module " (udec m) " " (text (wrap 32 (aref *mod-name* m)) (aref *mod-namelen* m))
       " at " (hex (aref *mod-base* m) 8) "-" (hex (aref *mod-end* m) 8)
       " entry " (hex (aref *mod-entry* m) 8) " type " (hex (aref *mod-type* m) 4)
       " tls " (hex (aref *mod-tls-memsz* m) 1)))

(defun load-shipped (dir len name-buf name-len)
  "load DIR/sce_module/<the NAME-LEN bytes at NAME-BUF> when it is there"
  (declare (type u64 dir name-buf) (type u32 len name-len))
  (let ((p (stage-alloc 1024)))
    (guest-move p (wrap 32 dir) len)
    (let ((n (+ len (put-literal (+ p len) "/sce_module/"))))
      (guest-move (+ p n) (wrap 32 name-buf) name-len)
      (let ((m (module-load p (+ n name-len))))
        (when (>= m 0) (module-say (wrap 32 m)))
        m))))

(declaim (notinline hle-patch-module))
(defun hle-patch-module (m)
  "let the HLE take over functions of the loaded and linked module M (hle/libc.lisp defines it
   again: libc.prx's functions it has); without the HLE, nothing"
  (declare (type u32 m) (ignorable m))
  nil)

(declaim (notinline hle-boot))
(defun hle-boot ()
  "the HLE's state made fresh for a boot, after the staging area's reset (hle/net.lisp defines it again: the
   network state); without the HLE, nothing"
  nil)

(defun orbis-load-game (path len)
  (declare (type u32 path len))
  (module-reset)
  (hle-boot)
  (let* ((exe (or (ends-with-p path len 46 98 105 110) (ends-with-p path len 46 101 108 102)))
         (dir-len len) (buf (stage-alloc 2048)) (r 0))
    (declare (type u32 dir-len) (type (signed-byte 32) r))
    (when exe
      (setq dir-len 0)
      (dotimes (i len) (when (= (mem-read 8 (+ path i)) 47) (setq dir-len i))))
    ;; the game's directory, kept in the kernel's data
    (setq *game-dir* (+ +kdata-base+ (* +max-modules+ 256)) *game-dir-len* dir-len)
    (guest-move (wrap 32 *game-dir*) path dir-len)
    (guest-move buf path len)
    (let ((n (if exe len (+ len (put-literal (+ buf len) "/eboot.bin")))))
      (setq r (module-load buf n)))
    (if (< r 0)
        r
        (let ((name (stage-alloc 64)))
          (module-say 0)
          (load-shipped *game-dir* dir-len name (put-literal name "libc.prx"))
          (load-shipped *game-dir* dir-len name (put-literal name "libSceFios2.prx"))
          (link-all)
          (dotimes (m *mod-count*) (hle-patch-module m))
          (orbis-load-param *game-dir* dir-len)
          (say 1 "orbis: " (udec *mod-count*) " modules, " (udec *exp-count*) " exports; imports: "
               (udec *link-lle*) " from modules, " (udec *link-hle*) " HLE, " (udec *link-unknown*)
               " unknown (" (udec *unk-count*) " functions)")
          fmt-ok))))

;;; ---- starting the program -----------------------------------------------------------------
;;; The modules loaded with the executable are started (their DT_INIT, or their entry when they have
;;; none, with no arguments, as LoadAndStartModule's Start: shadPS4's src/core/linker.cpp,
;;; module.cpp [SHADPS4]), then the
;;; executable's entry runs with RDI pointing at its parameters (argc, then argv: "eboot.bin")
;;; and RSI at the exit function, those two words also pushed on its stack, as the kernel leaves
;;; them (RunMainEntry, src/core/linker.cpp).

(declaim (notinline orbis-exit-thunk))
(defun orbis-exit-thunk ()
  "the address the executable's entry gets as its exit function: the HLE's (hle/hle.lisp defines it
   again), 0 without one"
  0)

(defun module-start-addr (m)
  "where module M starts: its DT_INIT, or with none its entry (a PRX's e_entry: libSceFios2.prx has
   no DT_INIT, and shadPS4's Module::Start then calls the image's base, where its entry is)"
  (declare (type u32 m))
  (setf (aref *mod-started* m) 1)
  (if (/= (aref *mod-init* m) 0) (+ (aref *mod-base* m) (aref *mod-init* m)) (aref *mod-entry* m)))

(defun module-start (m args argp)
  "start module M with ARGS, ARGP and 0 -> its result"
  (declare (type u32 m) (type u64 args argp))
  (let ((a (module-start-addr m)))
    (say 1 "orbis: start " (text (wrap 32 (aref *mod-name* m)) (aref *mod-namelen* m)) " at " (hex a 8))
    (guest-call a args argp 0 0)))

(defun orbis-start ()
  "start the loaded program: the modules' inits, then the executable's entry (to run)"
  (cpu-reset)
  (loop for m from 1 below *mod-count* do (module-start m 0 0))
  (let ((params (+ +kdata-base+ #x10000)) (name (+ +kdata-base+ #x10100)))
    (put-literal name "/app0/eboot.bin")
    (mem-write 8 (+ name 15) 0)
    (mem-write 64 params 1 :le)
    (mem-write 64 (+ params 8) name :le)
    (mem-write 64 (+ params 16) 0 :le)
    (setf (gpr 4) (wrap 64 (- (logand (gpr 4) (lognot 15)) 8)))
    (cpu-push (mem-read 64 (+ params 8) :le))
    (cpu-push (mem-read 64 params :le))
    (setf (gpr 7) params
          (gpr 6) (orbis-exit-thunk)
          (isa.x86:x86-rip *cpu*) (aref *mod-entry* 0))
    (say 1 "orbis: entry " (hex (aref *mod-entry* 0) 8))))
