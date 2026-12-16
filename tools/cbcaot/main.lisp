;;;; main.lisp - cbcaot's command line: an image xcc --native --exe made, ahead of time (src/rec/aot.lisp).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;;   cbcaot IMAGE > OBJECT                 the object, which a system linker links with libcbcaot_rt.a
;;;;   cbcaot [--march=NAME --features=LIST --mtune=CORE] [--runtime FILE] --exec OUT IMAGE
;;;;                                         the executable OUT, with no linker (src/rec/elfexe.lisp): the
;;;;                                         runtime FILE (else cbcaot_exe of cbcaot's build, exepath.lisp)
;;;;                                         with the object's sections. xcc's link (xcc -o) runs this
;;;;
;;;; The CPU (xcc's -march, tools/xcc/README.md "The CPU of the link"): cbcaot lowers for the CPU of its own
;;;; build (gen/hostcpu.lisp), and its runtime is built for it too (C7). Where the features that xcc gives do not
;;;; hold each of that CPU's, cbcaot says once which ones the executable may use past them.

(in-package :rec)

(defconstant +aot-tpl+ #xF0000000 "the runtime's file, read for --exec, up to the top of the 4 GiB")

;; is argument I's text, which aot-cli read to +aot-names+, the literal TEXT (PREFIX 1: does it start with it)?
(defmacro aot-arg-is (n text &optional (prefix 0))
  `(and ,(if (= prefix 1) `(>= ,n ,(length text)) `(= ,n ,(length text)))
        ,@(loop for c across text for i from 0 collect `(= (mem-read 8 (+ +aot-names+ ,i)) ,(char-code c)))))

;; the runtime's path of cbcaot's build (exepath.lisp's +cbcaot-exe-path+) at EA -> its length
(defmacro aot-put-exe-path (ea)
  `(progn ,@(loop for c across +cbcaot-exe-path+ for i from 0 collect `(mem-write 8 (+ ,ea ,i) ,(char-code c)))
          ,(length +cbcaot-exe-path+)))

;; does the list of names at EA (N bytes, each ended by a comma or the end) hold the literal NAME?
(defmacro aot-list-has (ea n name)
  (let ((len (length name)))
    `(let ((found 0) (start 0))
       (declare (type u32 found start))
       (dotimes (i (+ ,n 1))
         (when (or (= i ,n) (= (mem-read 8 (+ ,ea i)) ,(char-code #\,)))
           (when (and (= (- i start) ,len)
                      ,@(loop for c across name for j from 0
                              collect `(= (mem-read 8 (+ ,ea start ,j)) ,(char-code c))))
             (setq found 1))
           (setq start (+ i 1))))
       (= found 1))))

;; the features of cbcaot's CPU that the list at EA (N bytes) does not hold, said on one line -> 1 when any
(defmacro aot-cpu-missing (ea n)
  ;; the x86 CPU of cbcaot's build (gen/hostcpu.lisp); cbcaot_a64 lowers for AArch64's base and takes no x86
  ;; features: it says nothing
  (let* ((host (and (find-package :isa.x86) (find-symbol "HOST" :isa.x86)))
         (fs (and host (core::find-model host nil) (core::model-features host))))
    (if (eq fs :all)
        `(progn (host-write-string "cbcaot: the executable may use any x86 form (cbcaot's build has XSPE_X86_FEATURES=all), past --features (C7)")
                (host-newline) 1)
        `(let ((any 0))
           (declare (type u8 any))
           ,@(loop for f in fs
                   collect `(unless (aot-list-has ,ea ,n ,(string-downcase (symbol-name f)))
                              (if (= any 0)
                                  (host-write-string "cbcaot: the executable may use the forms of ")
                                  (host-write-string ", "))
                              (host-write-string ,(string-downcase (symbol-name f)))
                              (setq any 1)))
           (when (= any 1)
             (host-write-string ": cbcaot lowers for the CPU of its build, past --features (C7)")
             (host-newline))
           any))))

(declaim (type u32 *aot-runtime-arg*))
(defparameter *aot-runtime-arg* #xFFFFFFFF "--runtime's argument, #xFFFFFFFF: cbcaot_exe of the build")

(defun aot-exec (out)
  "the executable into the file named by argument OUT -> the process's status"
  (declare (type u32 out))
  (let* ((n (if (= *aot-runtime-arg* #xFFFFFFFF)
                (aot-put-exe-path +aot-stage+)
                (lib::host-arg *aot-runtime-arg* +aot-stage+ 4000)))
         (h (lib::host-file-open +aot-stage+ (wrap 32 n))))
    (declare (type s32 n h))
    (when (< h 0)
      (host-write-string "cbcaot: the runtime ")
      (dotimes (i n) (host-write-char (mem-read 8 (+ +aot-stage+ i))))
      (host-write-string " does not open") (host-newline)
      (return-from aot-exec 2))
    (let ((tsize (lib::host-file-size h)))
      (declare (type s64 tsize))
      (when (or (<= tsize 0) (> tsize (- +aot-top+ +aot-tpl+))
                (/= (lib::host-file-read h 0 +aot-tpl+ (wrap 32 tsize)) tsize))
        (host-write-string "cbcaot: the runtime's bytes do not read, or are more than ")
        (host-write-udec (- +aot-top+ +aot-tpl+)) (host-newline)
        (lib::host-file-close h)
        (return-from aot-exec 2))
      (lib::host-file-close h)
      ;; the image's memory, then the ways in that runtime.c maps after it (16 bytes a function on x86-64, 32 on
      ;; AArch64; at most a function a code word)
      (let* ((page #x1000)
             (limit (+ (* page (ceiling (+ *aot-base* (* 8 *aot-words*) *aot-bss*) page))
                       (* page (ceiling (* 32 *aot-ncode*) page))))
             (size (elfout:elf-exec-write +aot-tpl+ tsize +aot-out+ (- +aot-tpl+ +aot-out+) limit)))
        (declare (type u64 page limit size))
        (when (= size 0)
          (return-from aot-exec 2))
        (let* ((pn (lib::host-arg out +aot-stage+ 4000)) (w (lib::host-file-create +aot-stage+ (wrap 32 pn))))
          (declare (type s32 pn w))
          (when (or (<= pn 0) (< w 0))
            (host-write-string "cbcaot: the executable's file does not open for writing") (host-newline)
            (return-from aot-exec 2))
          (let ((done (lib::host-file-write w 0 +aot-out+ (wrap 32 size))))
            (declare (type s64 done))
            (lib::host-file-close w)
            (if (= done size)
                0
                (progn (host-write-string "cbcaot: the executable's bytes do not write") (host-newline) 2))))))))

(defun aot-cli ()
  "the command line, then the object or the executable -> the process's status"
  (let ((image #xFFFFFFFF) (exec #xFFFFFFFF) (i 0) (bad 0))
    (declare (type u32 image exec i) (type u8 bad))
    (loop
      (let ((n (lib::host-arg i +aot-names+ 8000)))
        (declare (type s32 n))
        (when (< n 0) (return))
        (cond ((aot-arg-is n "--exec")
               (setq i (+ i 1) exec i))
              ((aot-arg-is n "--runtime")
               (setq i (+ i 1) *aot-runtime-arg* i))
              ((aot-arg-is n "--features=" 1)
               (aot-cpu-missing (+ +aot-names+ 11) (wrap 32 (- n 11))))
              ((or (aot-arg-is n "--march=" 1) (aot-arg-is n "--mtune=" 1)))
              ((and (> n 0) (= (mem-read 8 +aot-names+) (aot-ch #\-)))
               (host-write-string "cbcaot: the option ")
               (dotimes (k (min n 200)) (host-write-char (mem-read 8 (+ +aot-names+ k))))
               (host-write-string " is not one of --exec, --runtime, --march=, --features= and --mtune=")
               (host-newline) (setq bad 1))
              ((= image #xFFFFFFFF) (setq image i))
              (t (host-write-string "cbcaot: one image only") (host-newline) (setq bad 1)))
        (setq i (+ i 1))))
    (cond ((= bad 1) 2)
          ((or (= image #xFFFFFFFF) (and (/= exec #xFFFFFFFF) (< (lib::host-arg exec +aot-names+ 8000) 0)))
           (host-write-string "usage: cbcaot IMAGE > OBJECT, or cbcaot [--runtime FILE] --exec OUT IMAGE; IMAGE made by xcc --native --exe")
           (host-newline)
           2)
          (t (aot-run image exec)))))

(define-entry main "main" ()
  ;; what the tool says goes to stderr: stdout is the object's
  (run:host-console-error 1)
  (run:host-exit-status (aot-cli)))
