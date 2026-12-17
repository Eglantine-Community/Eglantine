;;;; main.lisp - xcc's command line (main.c)
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; main.c's main step for step: the arguments (@FILE expanded), every option and its checks in main.c's order,
;;;; the CPU (cpu.lisp), the -D, -U and -include text, each unit preprocessed, and -E's and -c's text
;;;; (cc_pp_text) with -MD's dependencies. A string of main.c is a string of str.lisp. The parts of xcc that are
;;;; not in Lisp yet (the parser, the lowering, the link and its archives) are named where main.c would call
;;;; them, and xcc stops there with 2.

(in-package :xcc)

(defconstant +args-cap+ 65536 "the command line's arguments, @FILE's expanded")
(defconstant +arg-max+ 65536 "bytes of one argument")
(defconstant +list-cap+ 4096 "the files, directories and libraries of each kind")
(defconstant +host-linux+ (cap "host-linux" 0)
  "1 where xcc runs on Linux (main.c's XCC_HOST_LINUX): the build's --set xcc-host-linux=1")
(defconstant +host-target+ (if (= (cap "host-aarch64" 0) 1) 1 0)
  "the host's target, as a C compiler's default is: aarch64-aapcs for an xcc built for AArch64 (the build's
   --set xcc-host-aarch64=1, the dist of tools/cbcaot, xcc-a64/), else the first")

(defstore ag *ag*
  (n) (h +args-cap+)
  ;; the lists of main.c: the files, -I, -isystem, -L, -l and the archives (strings)
  (npath) (path +list-cap+) (nincdir) (incdir +list-cap+) (nsysdir) (sysdir +list-cap+)
  (nlibdir) (libdir +list-cap+) (nlib) (lib +list-cap+) (narchive) (archive +list-cap+))
(defaccess ag *ag*)

(defstore mn *mn*
  (tg) (to) (want-tree) (want-code) (dry-run) (want-q) (want-help-target) (base nil (unsigned-byte 64))
  (frame-only) (keep-going) (image-file) (exe-file) (native-memory) (link-mode) (link-out)
  (want-c) (want-e) (want-deps) (dep-file) (to-given) (std-value) (no-libc)
  (march-given) (mtune-given) (mcpu-given) (has-cpu) (debug-info) (tune-model))
(defaccess mn *mn*)

;;; ---- byte buffers: main.c's sbufs of text ---------------------------------------------------------------

(defconstant +buf-cap+ (* 256 1024))

(defstore bf *bf*
  ;; -D and -U (defs), -include (includes), -MT (dep-targets), the whole (all)
  (ndefs) (defs +buf-cap+ (unsigned-byte 8)) (nincl) (incl +buf-cap+ (unsigned-byte 8))
  (ndt) (dt +buf-cap+ (unsigned-byte 8)) (nall) (all +buf-cap+ (unsigned-byte 8)))
(defaccess bf *bf*)

(defmacro defbuf (name n arr)
  `(defun ,name (c)
     (declare (type (unsigned-byte 32) c))
     (cond ((>= (bf ,n) +buf-cap+) (xcc-full +full-text+))
           (t (setf (bf ,arr (bf ,n)) (logand c 255) (bf ,n) (+ (bf ,n) 1))))))
(defbuf defs-byte ndefs defs)
(defbuf incl-byte nincl incl)
(defbuf dt-byte ndt dt)
(defbuf all-byte nall all)

(defmacro bytes-lit (fn text) `(progn ,@(loop for c across text collect `(,fn ,(char-code c)))))

(defun defs-st (h from)
  (declare (type (unsigned-byte 32) h from))
  (loop for k from from below (st-length h) do (defs-byte (st-at h k))))

(defun define (h from)
  "-D NAME[=VALUE] (string H from byte FROM) as a #define line, VALUE 1 where it is not given (main.c's define)"
  (declare (type (unsigned-byte 32) h from))
  (let ((eq #xFFFFFFFF))
    (declare (type (unsigned-byte 32) eq))
    (loop for k from from below (st-length h)
          do (when (and (= eq #xFFFFFFFF) (= (st-at h k) 61)) (setq eq k)))
    (bytes-lit defs-byte "#define ")
    (if (= eq #xFFFFFFFF)
        (progn (defs-st h from) (bytes-lit defs-byte " 1"))
        (progn (loop for k from from below eq do (defs-byte (st-at h k)))
               (defs-byte 32)
               (loop for k from (+ eq 1) below (st-length h) do (defs-byte (st-at h k)))))
    (defs-byte 10)))

;;; ---- messages -------------------------------------------------------------------------------------------

(defmacro msg-doc () `(msg-lit "(tools/xcc/README.md, \"The cc command line\")"))

(defmacro say (&rest parts)
  "a message of PARTS (a literal, (:st h), (:udec n), (:tg t), :doc) then a newline, to stderr"
  `(progn
     ,@(loop for p in parts
             collect (cond ((stringp p) `(msg-lit ,p))
                           ((eq p :doc) `(msg-doc))
                           ((eq (first p) :st) `(msg-st ,(second p)))
                           ((eq (first p) :udec) `(msg-udec ,(second p)))
                           ((eq (first p) :tg) `(msg-target-name ,(second p)))
                           (t (error "say: ~S" p))))
     (msg-byte 10)
     (write-msg)))

(defun usage ()
  "main.c's usage -> 2"
  (msg-lit "usage: xcc [-t TARGET] [-D NAME[=VALUE]] [-I DIR] --tree FILE.c
       xcc [-t TARGET] [-D NAME[=VALUE]] [-I DIR] [--base ADDRESS] [--frame] [-k]
           --bitcode|--lisp [-o OUT] [--image BIN] FILE.c...
       xcc [-t TARGET] [-D NAME[=VALUE]] [-I DIR] [--native] --exe OUT FILE.c...
       xcc [-t TARGET] [-D NAME[=VALUE]] [-U NAME] [-I DIR] [-std=VERSION] [--native]
           -c|-E [-o OUT] [-MD|-MMD] [-MF FILE] [-MT TARGET] FILE.c...
       xcc [-t TARGET] [-D NAME[=VALUE]] [-U NAME] [-I DIR] [-nostdlib] [-o OUT] FILE.c|FILE.o...
           (the link: the program and xcc's library, then cbcaot --exec)
       xcc --targets | --version
")
  (write-msg)
  2)

(defmacro not-yet (what)
  "the part of xcc WHAT (a literal) is not in Lisp yet -> 2"
  `(progn (say "xcc: " ,what ": not yet in xcc in Lisp (tools/xcc/src, README.md \"xcc in Lisp\")") 2))

(defun say-full ()
  (msg-lit "xcc: a capacity is full (")
  (msg-udec (tx full))
  (when (= (tx full) +full-tokens+)
    (case (tk full-region)
      (0 (msg-lit ", xcc-tok-a")) (1 (msg-lit ", xcc-tok-b")) (2 (msg-lit ", xcc-tok-m")) (t (msg-lit ", xcc-tok-t"))))
  (say "): build xcc with a greater xcc-* setting (tools/xcc/src/text.lisp)")
  1)

;;; ---- files -----------------------------------------------------------------------------------------------

(defun st-read-file (h)
  "the file named by string H into the text pool, a 0 after it (main.c's slurp, as a C string) -> its start,
   or #xFFFFFFFF"
  (declare (type (unsigned-byte 32) h))
  (let ((s (tx nscr)))
    (declare (type (unsigned-byte 32) s))
    (scr-st h)
    (prog1 (text-read-file s (- (tx nscr) s)) (setf (tx nscr) s))))

(defun text-len (start)
  "the length of the C string at START of the text pool"
  (declare (type (unsigned-byte 32) start))
  (let ((n 0))
    (declare (type (unsigned-byte 32) n))
    (loop while (/= (tx text (+ start n)) 0) do (setq n (+ n 1)))
    n))

(defun last-slash (h)
  "the place of string H's last '/', or #xFFFFFFFF"
  (declare (type (unsigned-byte 32) h))
  (let ((r #xFFFFFFFF))
    (declare (type (unsigned-byte 32) r))
    (dotimes (k (st-length h)) (when (= (st-at h k) 47) (setq r k)))
    r))

(defun last-dot (h)
  (declare (type (unsigned-byte 32) h))
  (let ((r #xFFFFFFFF))
    (declare (type (unsigned-byte 32) r))
    (dotimes (k (st-length h)) (when (= (st-at h k) 46) (setq r k)))
    r))

(defun cc-ext (h)
  "the extension of the path's last part, from its '.' -> its place in H, or H's length for none (main.c's
   cc_ext)"
  (declare (type (unsigned-byte 32) h))
  (let ((dot (last-dot h)) (sl (last-slash h)))
    (declare (type (unsigned-byte 32) dot sl))
    (if (and (/= dot #xFFFFFFFF) (or (= sl #xFFFFFFFF) (> dot (+ sl 1))) (/= dot 0)) dot (st-length h))))

(defmacro ext-is (h text)
  "is the extension of path H the literal TEXT (with its '.')"
  (let ((v (gensym)) (e (gensym)))
    `(let* ((,v ,h) (,e (cc-ext ,v)))
       (declare (type (unsigned-byte 32) ,v ,e))
       (and (= (- (st-length ,v) ,e) ,(length text))
            ,@(loop for c across text for k from 0 collect `(= (st-at ,v (+ ,e ,k)) ,(char-code c)))))))

(defun cc-base (h)
  "the end of a path after its last '/' (main.c's cc_base) -> a string"
  (declare (type (unsigned-byte 32) h))
  (let ((sl (last-slash h)))
    (declare (type (unsigned-byte 32) sl))
    (if (= sl #xFFFFFFFF) h (st-sub h (+ sl 1) (st-length h)))))

(defmacro cc-with-ext (h ext)
  "the path without the extension of its last part, then the literal EXT (main.c's cc_with_ext)"
  (let ((v (gensym)))
    `(let* ((,v ,h) (dot (last-dot ,v)) (sl (last-slash ,v))
            (n (if (and (/= dot #xFFFFFFFF) (or (= sl #xFFFFFFFF) (> dot sl))) dot (st-length ,v)))
            (b (st-begin)))
       (declare (type (unsigned-byte 32) ,v dot sl n b))
       (dotimes (k n) (st-byte (st-at ,v k)))
       ,@(loop for c across ext collect `(st-byte ,(char-code c)))
       (st-end b))))

;;; ---- the arguments ---------------------------------------------------------------------------------------

(defun arg-push (h)
  (declare (type (unsigned-byte 32) h))
  (cond ((>= (ag n) +args-cap+) (xcc-full +full-strs+))
        (t (setf (ag h (ag n)) h (ag n) (+ (ag n) 1)))))

(defun rsp-space-p (c)
  (declare (type (unsigned-byte 32) c))
  (or (= c 32) (= c 9) (= c 13) (= c 10) (= c 11) (= c 12)))

(defun expand-rsp (h depth)
  "argument H, or the arguments of the file of @FILE, 8 deep at most (main.c's expand_rsp) -> 1, or 0 after
   its message"
  (declare (type (unsigned-byte 32) h depth))
  (if (or (/= (st-at h 0) 64) (= (st-length h) 1))
      (progn (arg-push h) 1)
      (let ((name (st-sub h 1 (st-length h))))
        (declare (type (unsigned-byte 32) name))
        (block rsp
          (when (>= depth 8)
            (say "xcc: response files nested past 8: " (:st name))
            (return-from rsp 0))
          (let ((start (st-read-file name)))
            (declare (type (unsigned-byte 32) start))
            (when (= start #xFFFFFFFF)
              (say "xcc: cannot read the response file " (:st name))
              (return-from rsp 0))
            (let ((p start))
              (declare (type (unsigned-byte 32) p))
              (loop
                (loop while (rsp-space-p (tx text p)) do (setq p (+ p 1)))
                (when (= (tx text p) 0) (return-from rsp 1))
                (let ((b (st-begin)) (q 0) (more 1))
                  (declare (type (unsigned-byte 32) b q) (type (unsigned-byte 8) more))
                  (loop while (and (= more 1) (/= (tx text p) 0))
                        do (let ((c (tx text p)))
                             (declare (type (unsigned-byte 32) c))
                             (cond ((and (= q 0) (rsp-space-p c)) (setq p (+ p 1) more 0))
                                   ((and (= q 0) (or (= c 34) (= c 39))) (setq q c p (+ p 1)))
                                   ((and (/= q 0) (= c q)) (setq q 0 p (+ p 1)))
                                   (t (st-byte c) (setq p (+ p 1))))))
                  (when (/= q 0)
                    (say "xcc: a quote with no end in the response file " (:st name))
                    (return-from rsp 0))
                  (when (= (expand-rsp (st-end b) (+ depth 1)) 0) (return-from rsp 0))))))))))

(defun args-read ()
  "the command line, @FILE expanded -> 1, or 0 after a message"
  (let ((i 0) (ok 1))
    (declare (type (unsigned-byte 32) i) (type (unsigned-byte 8) ok))
    (setf (ag n) 0)
    (loop
      (let ((n (lib::host-arg i +io+ +arg-max+)))
        (declare (type (signed-byte 32) n))
        (when (< n 0) (return))
        (let ((b (st-begin)))
          (declare (type (unsigned-byte 32) b))
          (dotimes (k n) (st-byte (mem-read 8 (+ +io+ k))))
          (when (and (= ok 1) (= (expand-rsp (st-end b) 0) 0)) (setq ok 0)))
        (setq i (+ i 1))))
    ok))

(defun list-add (which h)
  "string H at the end of list WHICH (0 path, 1 -I, 2 -isystem, 3 -L, 4 -l, 5 archives)"
  (declare (type (unsigned-byte 32) which h))
  (macrolet ((add (n arr)
               `(if (>= (ag ,n) +list-cap+)
                    (xcc-full +full-strs+)
                    (setf (ag ,arr (ag ,n)) h (ag ,n) (+ (ag ,n) 1)))))
    (case which
      (0 (add npath path)) (1 (add nincdir incdir)) (2 (add nsysdir sysdir)) (3 (add nlibdir libdir))
      (4 (add nlib lib)) (t (add narchive archive)))))

;;; ---- the options --------------------------------------------------------------------------------------

(eval-when (:compile-toplevel :load-toplevel :execute)
  ;; main.c's cc_std
  (defparameter *stds*
    '(("c99" "199901L") ("gnu99" "199901L") ("c9x" "199901L") ("gnu9x" "199901L")
      ("c11" "201112L") ("gnu11" "201112L") ("c1x" "201112L") ("gnu1x" "201112L")
      ("c17" "201710L") ("gnu17" "201710L") ("c18" "201710L") ("gnu18" "201710L")
      ("c23" "202311L") ("gnu23" "202311L") ("c2x" "202311L") ("gnu2x" "202311L")))
  ;; main.c's cc_warn_names
  (defparameter *warn-names*
    '(("all" 109) ("extra" 2) ("unused" 15) ("unused-variable" 1) ("unused-parameter" 2) ("unused-function" 4)
      ("unused-but-set-variable" 8) ("conversion" 16) ("overflow" 32) ("return-type" 64)))
  ;; main.c's cc_taken
  (defparameter *taken*
    '("-O" "-O0" "-O1" "-O2" "-O3" "-Os" "-ffp-contract=off" "-fPIC" "-fpic" "-fPIE" "-fpie" "-fno-PIC"
      "-fno-pic" "-fno-PIE" "-fno-pie" "-fno-strict-aliasing" "-fno-common" "-static" "-no-pie" "-pipe"
      "-fwrapv" "-fno-strict-overflow"))
  ;; main.c's cc_refused: flag, prefix, why
  (defparameter *refused*
    '(("-S" 0 "assembly text: xcc makes C bitcode, and writes no assembly")
      ("-M" 0 "the dependencies alone: xcc has -MD and -MMD, with -c or -E")
      ("-MM" 0 "the dependencies alone: xcc has -MD and -MMD, with -c or -E")
      ("-MP" 0 "a phony target for each header: not there yet")
      ("-MQ" 0 "a quoted target: not there yet (-MT is there)")
      ("-Wl," 1 "an option of the linker: xspe has no linker yet")
      ("-Wa," 1 "an option of the assembler: xspe has no assembler yet")
      ("-Wp," 1 "an option of the preprocessor by this path: not there yet (-D, -U and -I are)")
      ("-Werror=" 1 "warnings: xcc does not know this warning name")
      ("-Wno-error=" 1 "warnings: xcc does not know this warning name")
      ("-W" 1 "warnings: xcc does not know this warning flag")
      ("-pedantic" 1 "warnings: xcc does not take -pedantic")
      ("-m" 1 "a machine option: xcc takes -m32, -m64, -march=, -mtune= and -mcpu=")
      ("-f" 1 "an option of the code: xcc takes only those that change nothing it makes (README.md, \"What is there\")")
      ("-shared" 0 "a shared library: cbcaot writes a static executable only")
      ("-rdynamic" 0 "the names of the executable for a dynamic loader: cbcaot writes a static executable only")
      ("-pie" 0 "an executable at any address: cbcaot's executable is at the image's base")
      ("-nostdlib" 1 "an option of the link: xcc has -nostdlib alone")
      ("-framework" 0 "an Apple framework of the link: xcc links its own objects and archives only")
      ("-x" 1 "a language by name: xcc compiles C only (-x c, -x none)")
      ("-imacros" 0 "a file read before the main file for its macros: not there yet (-include is)")
      ("-iquote" 1 "a directory of quoted headers: not there yet (-I is there)")
      ("-idirafter" 1 "a directory of headers: not there yet (-I is there)")
      ("--sysroot" 1 "a system root: xcc has its own headers, and no linker yet")
      ("-B" 1 "a directory of the compiler's parts: not there yet")
      ("-std=" 1 "this version of C: xcc takes -std=c99, c11, c17, c18 and c23, and their gnu forms")
      ("-O" 1 "this level of optimisation: xcc takes -O, -O0, -O1, -O2, -O3 and -Os")))
  ;; main.c's cc_refused_ext
  (defparameter *refused-ext*
    '((".s" "assembly: xspe has no assembler yet") (".S" "assembly: xspe has no assembler yet")
      (".asm" "assembly: xspe has no assembler yet") (".so" "a shared library: xspe has no linker yet")
      (".dylib" "a shared library: xspe has no linker yet") (".dll" "a shared library: xspe has no linker yet")
      (".lib" "a library: xspe has no linker yet") (".m" "Objective-C: xcc compiles C")
      (".mm" "Objective-C++: xcc compiles C") (".cc" "C++: xcc compiles C") (".cpp" "C++: xcc compiles C")
      (".cxx" "C++: xcc compiles C"))))

(defmacro st-word-at (h from text)
  "are the bytes of H from FROM to its end the literal TEXT"
  `(and (= (st-length ,h) (+ ,from ,(length text)))
        ,@(loop for c across text for k from 0 collect `(= (st-at ,h (+ ,from ,k)) ,(char-code c)))))

(defun std-version (h from)
  "the -std= version named by string H from byte FROM -> 1 + its place in *stds*, 0 for one xcc does not take"
  (declare (type (unsigned-byte 32) h from))
  (macrolet ((each ()
               `(cond ,@(loop for (name) in *stds* for i from 1 collect `((st-word-at h from ,name) ,i)) (t 0))))
    (each)))

(defun all-std (k)
  (declare (type (unsigned-byte 32) k))
  (macrolet ((each () `(case k ,@(loop for (nil v) in *stds* for i from 1 collect `((,i) (bytes-lit all-byte ,v))))))
    (each)))

(defun warn-lookup (h from)
  "the bits of the warning named by H from byte FROM, 0 for one xcc does not know (main.c's cc_warn_lookup)"
  (declare (type (unsigned-byte 32) h from))
  (macrolet ((each ()
               `(cond ,@(loop for (name bits) in *warn-names* collect `((st-word-at h from ,name) ,bits)) (t 0))))
    (each)))

(defun warn-flag (a)
  "a warning flag (-w, -W..., -Wno-..., -Werror[=...], -Wno-error[=...]) -> 1 when taken (main.c's
   cc_warn_flag)"
  (declare (type (unsigned-byte 32) a))
  (let ((b 0))
    (declare (type (unsigned-byte 32) b))
    (cond ((st-is a "-w") (setf (cw inhibit) 1) 1)
          ((st-is a "-Werror") (setf (cw werror) 1 (cw noerr) 0) 1)
          ((st-is a "-Wno-error") (setf (cw werror) 0 (cw err) 0 (cw noerr) #xFFFFFFFF) 1)
          ((and (st-starts a "-Werror=") (> (st-length a) 8))
           (setq b (warn-lookup a 8))
           (if (= b 0) 0
               (progn (setf (cw on) (logior (cw on) b) (cw err) (logior (cw err) b)
                            (cw noerr) (logand (cw noerr) (logxor b #xFFFFFFFF)))
                      1)))
          ((and (st-starts a "-Wno-error=") (> (st-length a) 11))
           (setq b (warn-lookup a 11))
           (if (= b 0) 0
               (progn (setf (cw err) (logand (cw err) (logxor b #xFFFFFFFF)) (cw noerr) (logior (cw noerr) b))
                      1)))
          ((and (st-starts a "-Wno-") (> (st-length a) 5))
           (setq b (warn-lookup a 5))
           ;; an unknown -Wno-NAME stays taken, and does nothing
           (when (/= b 0) (setf (cw on) (logand (cw on) (logxor b #xFFFFFFFF))))
           1)
          ((and (st-starts a "-W") (> (st-length a) 2))
           (setq b (warn-lookup a 2))
           (if (= b 0) 0 (progn (setf (cw on) (logior (cw on) b)) 1)))
          (t 0))))

(defun taken-p (a)
  "a flag of a C compiler that changes nothing xcc makes (main.c's cc_taken)"
  (declare (type (unsigned-byte 32) a))
  (macrolet ((each () `(or ,@(loop for f in *taken* collect `(st-is a ,f)))))
    (each)))

(defmacro def-whys (fn table field)
  "FN K: the message of entry K (from 1) of the table TABLE (a symbol), its element FIELD; one function each,
   so that no one form is large"
  (let ((names (loop for e in (symbol-value table) for i from 1
                     collect (intern (format nil "~A-~D" (symbol-name fn) i)))))
    `(progn
       ,@(loop for e in (symbol-value table) for name in names
               collect `(defun ,name () (msg-lit ,(nth field e))))
       (defun ,fn (k)
         (declare (type (unsigned-byte 32) k))
         (case k ,@(loop for name in names for i from 1 collect `((,i) (,name))))))))

(def-whys refused-why *refused* 2)
(def-whys refused-ext-why *refused-ext* 1)

(defun say-refused (h)
  "string H is not taken: \"... is not taken: \" then what the caller adds"
  (declare (type (unsigned-byte 32) h))
  (msg-lit "xcc: ") (msg-st h) (msg-lit " is not taken: "))

(defun refuse (a)
  "a flag of main.c's cc_refused: its message -> 1; 0 for another"
  (declare (type (unsigned-byte 32) a))
  (let ((k (macrolet ((each ()
                        `(cond ,@(loop for (flag prefix) in *refused* for i from 1
                                       collect `(,(if (= prefix 1) `(st-starts a ,flag) `(st-is a ,flag)) ,i))
                               (t 0))))
             (each))))
    (declare (type (unsigned-byte 32) k))
    (if (= k 0) 0 (progn (say-refused a) (refused-why k) (say " " :doc) 1))))

(defun refuse-file (h)
  "an input that is not C: its message -> 1 (main.c's cc_refuse_file)"
  (declare (type (unsigned-byte 32) h))
  (let ((dot (last-dot h)) (sl (last-slash h)))
    (declare (type (unsigned-byte 32) dot sl))
    (if (or (= dot #xFFFFFFFF) (and (/= sl #xFFFFFFFF) (< dot sl)))
        0
        (let ((k (macrolet ((each ()
                              `(cond ,@(loop for (ext) in *refused-ext* for i from 1
                                             collect `((st-word-at h dot ,ext) ,i))
                                     (t 0))))
                   (each))))
          (declare (type (unsigned-byte 32) k))
          (if (= k 0) 0 (progn (say-refused h) (refused-ext-why k) (say " " :doc) 1))))))

(defun strtoull0 (h)
  "strtoull (H, NULL, 0)"
  (declare (type (unsigned-byte 32) h))
  (let ((k 0) (base 10) (v 0) (neg 0) (over 0))
    (declare (type (unsigned-byte 32) k base) (type (unsigned-byte 64) v) (type (unsigned-byte 8) neg over))
    (loop while (rsp-space-p (st-at h k)) do (setq k (+ k 1)))
    (cond ((= (st-at h k) 45) (setq neg 1 k (+ k 1))) ((= (st-at h k) 43) (setq k (+ k 1))))
    (cond ((and (= (st-at h k) 48) (or (= (st-at h (+ k 1)) 120) (= (st-at h (+ k 1)) 88))
                (c-xdigit-p (st-at h (+ k 2))))
           (setq base 16 k (+ k 2)))
          ((= (st-at h k) 48) (setq base 8)))
    (loop while (< (digit-value (st-at h k)) base)
          do (let ((x (+ (* v base) (digit-value (st-at h k)))))
               (if (> x +u64-max+) (setq over 1) (setq v x)))
             (setq k (+ k 1)))
    (cond ((= over 1) +u64-max+) ((= neg 1) (ldb (byte 64 0) (- 0 v))) (t v))))

;;; ---- an object of xcc -c ----------------------------------------------------------------------------------

(defstore oh *oh*
  ;; main.c's struct objhead: the target, march and mtune (strings, 0 for none), native, debug
  (tg) (march) (mtune) (native) (debug))
(defaccess oh *oh*)

(defun text-st (s from n)
  "N bytes at S + FROM of the text pool as a new string"
  (declare (type (unsigned-byte 32) s from n))
  (let ((b (st-begin)))
    (declare (type (unsigned-byte 32) b))
    (loop for k from from below n do (st-byte (tx text (+ s k))))
    (st-end b)))

(defun head-word (s n)
  "the head's word of N bytes at S of the text pool into *oh* -> 1, 0 for a word xcc does not know (main.c's
   head_word)"
  (declare (type (unsigned-byte 32) s n))
  (macrolet ((at (k) `(tx text (+ s ,k)))
             (is (text) `(and (= n ,(length text)) ,@(loop for c across text for k from 0 collect `(= (at ,k) ,(char-code c)))))
             (starts (text) `(and ,@(loop for c across text for k from 0 collect `(= (at ,k) ,(char-code c))))))
    (cond ((is "native") (setf (oh native) 1) 1)
          ((and (= n 1) (= (at 0) 103)) (setf (oh debug) 1) 1)
          ((and (> n 6) (< (- n 6) 64) (starts "march=")) (setf (oh march) (text-st s 6 n)) 1)
          ((and (> n 6) (< (- n 6) 64) (starts "mtune=")) (setf (oh mtune) (text-st s 6 n)) 1)
          (t 0))))

(defun cc-object (start)
  "the text at START of the pool is an object of xcc -c: 1, its head in *oh*; 0 for C; #xFFFFFFFF for the head
   of an object that xcc cannot read (main.c's cc_object)"
  (declare (type (unsigned-byte 32) start))
  (setf (oh tg) 0 (oh march) 0 (oh mtune) 0 (oh native) 0 (oh debug) 0)
  (macrolet ((starts (text) `(and ,@(loop for c across text for k from 0 collect `(= (tx text (+ start ,k)) ,(char-code c))))))
    (cond ((not (starts "#pragma xcc object ")) 0)
          ((not (starts "#pragma xcc object 1 ")) #xFFFFFFFF)
          (t (let ((s (+ start 21)) (k 0) (b (st-begin)))
               (declare (type (unsigned-byte 32) s k b))
               (loop while (and (/= (tx text (+ s k)) 0) (/= (tx text (+ s k)) 32) (/= (tx text (+ s k)) 10) (< (+ k 1) 64))
                     do (st-byte (tx text (+ s k))) (setq k (+ k 1)))
               (setf (oh tg) (st-end b))
               (setq s (+ s k))
               (block words
                 (loop while (= (tx text s) 32)
                       do (setq s (+ s 1))
                          (let ((e s))
                            (declare (type (unsigned-byte 32) e))
                            (loop while (and (/= (tx text e) 0) (/= (tx text e) 32) (/= (tx text e) 10)) do (setq e (+ e 1)))
                            (when (= (head-word s (- e s)) 0) (return-from words #xFFFFFFFF))
                            (setq s e)))
                 (if (= (tx text s) 10) 1 #xFFFFFFFF)))))))

;;; ---- the unit's text (main.c's cc_pp_text) ---------------------------------------------------------------

(defmacro file-name-is (f text)
  `(let ((ff ,f))
     (declare (type (unsigned-byte 32) ff))
     (and (= (file-nlen ff) ,(length text))
          ,@(loop for c across text for k from 0 collect `(= (file-nbyte ff ,k) ,(char-code c))))))

(defun out-quoted (f)
  "file F's name in a line marker: '\"' and '\\' escaped (main.c's cc_quoted)"
  (declare (type (unsigned-byte 32) f))
  (out-byte 34)
  (dotimes (k (file-nlen f))
    (let ((c (file-nbyte f k)))
      (declare (type (unsigned-byte 32) c))
      (when (= c 0) (return))
      (when (or (= c 34) (= c 92)) (out-byte 92))
      (out-byte c)))
  (out-byte 34))

(defun pp-text (ntok)
  "the unit's NTOK tokens (from (PP TBASE)) as C text, which xcc reads again to the same tokens, after the
   output's -> 1, or 0 with a message where a '#' would start a line (main.c's cc_pp_text)"
  (declare (type (unsigned-byte 32) ntok))
  (let ((prev 0) (line 0) (file #xFFFFFFFF) (col 0) (mark 0) (resync 1) (i 1) (ok 1) (tb0 (pp tbase)))
    (declare (type (unsigned-byte 32) prev line file col mark resync i tb0) (type (unsigned-byte 8) ok))
    (out-lit "#pragma xcc object 1 ")
    (out-target-name (mn tg))
    (when (= (mn native-memory) 1) (out-lit " native"))
    (when (= (mn has-cpu) 1)
      (out-lit " march=")
      (if (/= (mn march-given) 0) (out-st (mn march-given)) (out-lit "x86-64")))
    (when (/= (mn mtune-given) 0) (out-lit " mtune=") (out-st (mn mtune-given)))
    (if (= (mn debug-info) 1) (out-lit " g") nil)
    (out-byte 10)
    (loop while (and (= ok 1) (< i ntok) (/= (tk kind (+ tb0 i)) +ck-eof+))
          do (let* ((ti (+ tb0 i)) (f (tk file ti)) (len (tk len ti))
                    (built (if (/= (logand (tk fl ti) +ctf-builtin+) 0) 1 0)))
               (declare (type (unsigned-byte 32) ti f len built))
               (unless (or (and (= built 1) (or (file-name-is f "<builtins>") (file-name-is f "<target>")
                                                (file-name-is f "<command line>")))
                           (= len 0))
                 (when (/= built mark)
                   (when (/= col 0) (out-byte 10))
                   (if (= built 1) (out-lit "#pragma xcc builtin on") (out-lit "#pragma xcc builtin off"))
                   (out-byte 10)
                   (setq mark built col 0 resync 1))
                 (let ((hash (or (and (= len 1) (= (tb ti 0) 35))
                                 (and (= len 2) (= (tb ti 0) 37) (= (tb ti 1) 58)))))
                   ;; a token of the text keeps its line; one out of a macro stays on the line it is in
                   (when (and (= (logand (tk fl ti) +ctf-macro+) 0) (/= f (pp synfile)) (not (and hash (/= col 0))))
                     (when (or (= resync 1) (/= f file) (< (tk line ti) line) (> (tk line ti) (+ line 8)))
                       (when (/= col 0) (out-byte 10))
                       (out-lit "# ") (out-udec (tk line ti)) (out-byte 32)
                       (out-quoted f)
                       (out-byte 10)
                       (setq file f line (tk line ti) col 0 resync 0))
                     (loop while (< line (tk line ti)) do (out-byte 10) (setq line (+ line 1) col 0)))
                   (cond
                     ((and hash (= col 0))
                      (msg-lit "xcc: ")
                      (dotimes (k (file-nlen f)) (msg-byte (file-nbyte f k)))
                      (msg-byte 58) (msg-udec (tk line ti))
                      (msg-lit ": a '#' token at the start of a line of the preprocessed text, which would be read as a directive ")
                      (msg-doc)
                      (msg-byte 10)
                      (setq ok 0))
                     (t
                      ;; a space between two tokens, but where the text had them side by side
                      (let ((tp (+ tb0 prev)))
                        (declare (type (unsigned-byte 32) tp))
                        (when (and (/= col 0)
                                   (or (/= (logand (tk fl ti) (logior +ctf-space+ +ctf-macro+)) 0)
                                       (/= (logand (tk fl tp) +ctf-macro+) 0)
                                       (/= f (tk file tp))
                                       (/= (+ (tk off tp) (tk len tp)) (tk off ti))))
                          (out-byte 32)
                          (setq col (+ col 1))))
                      ;; "%.*s": up to a 0 byte
                      (let ((k 0))
                        (declare (type (unsigned-byte 32) k))
                        (loop while (and (< k len) (/= (tb ti k) 0)) do (out-byte (tb ti k)) (setq k (+ k 1))))
                      (setq col (+ col len) prev i))))))
             (setq i (+ i 1)))
    (when (= ok 1)
      (when (/= col 0) (out-byte 10))
      (when (= mark 1) (out-lit "#pragma xcc builtin off") (out-byte 10)))
    ok))

(defun write-out-to (to)
  "the output to the file named by string TO -> 1, or 0"
  (declare (type (unsigned-byte 32) to))
  (let ((s (tx nscr)))
    (declare (type (unsigned-byte 32) s))
    (scr-st to)
    (prog1 (write-out-file s (- (tx nscr) s)) (setf (tx nscr) s))))

(defun dep-name-byte (c)
  "a byte of a name in a dependency file: a space and '#' after '\\', '$' as \"$$\" (main.c's cc_dep_name)"
  (declare (type (unsigned-byte 32) c))
  (cond ((or (= c 32) (= c 35)) (out-byte 92)) ((= c 36) (out-byte 36)))
  (out-byte c))

(defun dep-same (j k)
  "are the unit's dependencies J and K one name"
  (declare (type (unsigned-byte 32) j k))
  (and (= (pp dep-nlen j) (pp dep-nlen k))
       (let ((same 1))
         (declare (type (unsigned-byte 8) same))
         (dotimes (q (pp dep-nlen j))
           (when (/= (tx fnb (+ (pp dep-nstart j) q)) (tx fnb (+ (pp dep-nstart k) q))) (setq same 0)))
         (= same 1))))

(defun write-deps (in out)
  "-MD: the targets, then each file the unit read from the disk, once (main.c's cc_write_deps) -> 1, or 0"
  (declare (type (unsigned-byte 32) in out))
  (let* ((path (if (/= (mn dep-file) 0) 0
                   (cc-with-ext (if (/= (mn to-given) 0) (mn to-given) (cc-base in)) ".d")))
         (p (if (/= (mn dep-file) 0) (mn dep-file) path)))
    (declare (type (unsigned-byte 32) path p))
    (setf (tx nout) 0)
    (cond ((> (bf ndt) 0) (dotimes (k (bf ndt)) (out-byte (bf dt k))))
          ((= (mn want-c) 1) (dotimes (k (st-length out)) (dep-name-byte (st-at out k))))
          (t (let ((o (cc-with-ext (cc-base in) ".o")))
               (declare (type (unsigned-byte 32) o))
               (dotimes (k (st-length o)) (dep-name-byte (st-at o k))))))
    (out-byte 58)
    (dotimes (k (pp ndep))
      (let ((j 0))
        (declare (type (unsigned-byte 32) j))
        (loop while (and (< j k) (not (dep-same j k))) do (setq j (+ j 1)))
        (when (= j k)
          (out-byte 32)
          (dotimes (q (pp dep-nlen k)) (dep-name-byte (tx fnb (+ (pp dep-nstart k) q)))))))
    (out-byte 10)
    (if (= (write-out-to p) 1)
        1
        (progn (say "xcc: cannot write " (:st p)) 0))))

(defun cc-unit (ntok in out)
  "-c or -E of one unit: its text to the file OUT (0: stdout), its dependencies for -MD (main.c's cc_unit)
   -> 1, or 0"
  (declare (type (unsigned-byte 32) ntok in out))
  (setf (tx nout) 0)
  (if (= (pp-text ntok) 0)
      (progn (write-msg) 0)
      (let ((ok (if (= out 0) (write-out-stdout) (write-out-to out))))
        (declare (type (unsigned-byte 32) ok))
        (cond ((= ok 0)
               (if (= out 0) (say "xcc: cannot write the standard output") (say "xcc: cannot write " (:st out)))
               0)
              ((= (mn want-deps) 0) 1)
              (t (write-deps in out))))))

;;; ---- --tree (main.c's tree) ------------------------------------------------------------------------------

(defun out-dec (v)
  (declare (type (signed-byte 64) v))
  (let ((s (tx nscr)))
    (declare (type (unsigned-byte 32) s))
    (scr-dec v)
    (loop for k from s below (tx nscr) do (out-byte (tx scr k)))
    (setf (tx nscr) s)))

(defun out-hexfloat (v)
  "the double V as C's printf %a gives it (glibc: 0x1.8p+1, 0x0p+0, a subnormal 0x0.xp-1022, inf, nan)"
  (declare (type double-float v))
  (let* ((u (f64-bits v)) (neg (logbitp 63 u)) (e (ldb (byte 11 52) u)) (m (ldb (byte 52 0) u)) (nd 13))
    (declare (type (unsigned-byte 64) u m) (type (unsigned-byte 32) e nd))
    (when neg (out-byte 45))
    (cond
      ((and (= e 2047) (= m 0)) (out-lit "inf"))
      ((= e 2047) (out-lit "nan"))
      (t
       (out-lit "0x")
       (out-byte (if (= e 0) 48 49))
       ;; the fraction's hex digits, trailing zeros left out
       (loop while (and (> nd 0) (= (ldb (byte 4 (* 4 (- 13 nd))) m) 0)) do (setq nd (- nd 1)))
       (when (> nd 0)
         (out-byte 46)
         (dotimes (k nd)
           (let ((d (ldb (byte 4 (* 4 (- 12 k))) m)))
             (declare (type (unsigned-byte 32) d))
             (out-byte (if (< d 10) (+ 48 d) (+ 87 d))))))
       (out-byte 112)
       (let ((x (cond ((and (= e 0) (= m 0)) 0) ((= e 0) -1022) (t (- e 1023)))))
         (declare (type (signed-byte 32) x))
         (when (>= x 0) (out-byte 43))
         (out-dec x))))))

(defun ca-children (k)
  "which of a, b, c, d are nodes: one bit each; lists apart (main.c's children)"
  (declare (type (unsigned-byte 32) k))
  (cond ((or (= k +ca-index+) (= k +ca-bin+) (= k +ca-land+) (= k +ca-lor+) (= k +ca-assign+) (= k +ca-comma+)
             (= k +ca-while+) (= k +ca-do+) (= k +ca-switch+))
         3)
        ((or (= k +ca-cond+) (= k +ca-if+)) 7)
        ((= k +ca-for+) 15)
        ((or (= k +ca-num+) (= k +ca-fnum+) (= k +ca-charlit+) (= k +ca-str+) (= k +ca-id+) (= k +ca-sizeof-t+)
             (= k +ca-break+) (= k +ca-continue+) (= k +ca-goto+) (= k +ca-empty+) (= k +ca-typedef+) (= k +ca-init+)
             (= k +ca-block+))
         0)
        (t 1)))

(defmacro out-kind-name (k)
  `(case ,k ,@(loop for name in *ca-kinds* for i from 0 collect `((,i) (out-lit ,name)))))

(defun out-op (op)
  (declare (type (signed-byte 64) op))
  (cond ((and (>= op +co-shl+) (<= op +co-ne+))
         (out-byte 32)
         (case op
           (256 (out-lit "<<")) (257 (out-lit ">>")) (258 (out-lit "<=")) (259 (out-lit ">=")) (260 (out-lit "=="))
           (t (out-lit "!="))))
        ((and (> op 32) (< op 127)) (out-byte 32) (out-byte op))
        ((/= op 0) (out-lit " op") (out-dec op))))

(defun tree (n depth)
  "node N and its children, one line each, indented by DEPTH (main.c's tree)"
  (declare (type (unsigned-byte 32) n depth))
  (let ((k (ca kind n)))
    (declare (type (unsigned-byte 32) k))
    (dotimes (j (* 2 depth)) (out-byte 32))
    (out-kind-name k)
    (cond ((or (= k +ca-num+) (= k +ca-charlit+) (= k +ca-case+)) (out-byte 32) (out-dec (ca iv n)))
          ((= k +ca-fnum+) (out-byte 32) (out-hexfloat (ca fv n)))
          ((or (= k +ca-id+) (= k +ca-decl+) (= k +ca-gdecl+) (= k +ca-func+) (= k +ca-typedef+))
           (out-byte 32) (out-name (sy name (ca iv n))))
          ((or (= k +ca-goto+) (= k +ca-label+)) (out-byte 32) (out-name (ca iv n)))
          ((or (= k +ca-member+) (= k +ca-arrow+)) (out-byte 32) (out-name (ct fname (ca iv n))))
          ((or (= k +ca-bin+) (= k +ca-assign+)) (out-op (ca iv n)))
          ((= k +ca-cast+) (when (/= (ca iv n) 0) (out-lit " implicit"))))
    (when (or (< k +ca-block+) (= k +ca-func+) (= k +ca-decl+) (= k +ca-gdecl+) (= k +ca-typedef+))
      (let ((ty (if (or (< k +ca-block+) (= k +ca-func+)) (ca ty n) (sy ty (ca iv n)))))
        (declare (type (unsigned-byte 32) ty))
        (when (/= ty 0) (out-lit " : ") (out-ct ty))))
    (out-byte 10)
    ;; main.c writes the whole tree at its end: the same bytes, written as they come
    (when (> (tx nout) (floor +out-cap+ 2)) (write-out-stdout) (setf (tx nout) 0))
    (let ((ch (ca-children k)))
      (declare (type (unsigned-byte 32) ch))
      (dotimes (i 4)
        (when (logbitp i ch)
          (let ((c (case i (0 (ca a n)) (1 (ca b n)) (2 (ca c n)) (t (ca d n)))))
            (declare (type (unsigned-byte 32) c))
            (cond ((/= c 0) (tree c (+ depth 1)))
                  ((/= (ash ch (- (+ i 1))) 0)
                   (dotimes (j (+ (* 2 depth) 2)) (out-byte 32))
                   (out-byte 45) (out-byte 10)))))))
    (when (= k +ca-call+) (dotimes (i (ca c n)) (tree (ca lst (+ (ca b n) i)) (+ depth 1))))
    (when (or (= k +ca-init+) (= k +ca-block+)) (dotimes (i (ca b n)) (tree (ca lst (+ (ca a n) i)) (+ depth 1))))))

(defun write-warn (k)
  "unit K's warnings to stderr"
  (declare (type (unsigned-byte 32) k))
  (loop for j from (un wstart k) below (+ (un wstart k) (un wlen k))
        do (msg-byte (un warn j))
           (when (>= (tx nmsg) +msg-cap+) (write-msg)))
  (write-msg))

;;; ---- -Q --help=target -------------------------------------------------------------------------------

(defun help-target ()
  "the CPU as GCC's form gives it ([GCC16]), which cmake/hostcpu.cmake reads (main.c's cc_help_target)"
  (let ((tg (mn tg)))
    (declare (type (unsigned-byte 32) tg))
    (setf (tx nout) 0)
    (out-lit "The following options are target specific:")
    (out-byte 10)
    (cond ((/= (tg-x86 tg) 0)
           (out-lit "  -m32                        ") (out-byte 9) (out-byte 9) (out-byte 91)
           (if (= (tg-x86 tg) 32) (out-lit "enabled") (out-lit "disabled"))
           (out-byte 93) (out-byte 10)
           (out-lit "  -m64                        ") (out-byte 9) (out-byte 9) (out-byte 91)
           (if (= (tg-x86 tg) 64) (out-lit "enabled") (out-lit "disabled"))
           (out-byte 93) (out-byte 10)
           (out-lit "  -march=                     ") (out-byte 9) (out-byte 9) (out-st (cpu name)) (out-byte 10)
           (out-lit "  -mtune=                     ") (out-byte 9) (out-byte 9)
           (out-st (tune-resolve (mn mtune-given))) (out-byte 10))
          ((/= (mn mtune-given) 0)
           (out-lit "  -mtune=                     ") (out-byte 9) (out-byte 9) (out-st (mn mtune-given)) (out-byte 10)))
    ;; not GCC's: the tree's cost model of -mtune (#1895)
    (when (/= (mn tune-model) 0)
      (out-lit "  cost model                  ") (out-byte 9) (out-byte 9)
      (out-st (st-model-name (- (mn tune-model) 1))) (out-byte 10))
    (write-out-stdout)))

;;; ---- main ----------------------------------------------------------------------------------------------

(defun find-lib (name)
  "-lNAME: libNAME.a in the first -L directory that has it -> its path (a string), or 0 for none (main.c's
   cc_find_lib)"
  (declare (type (unsigned-byte 32) name))
  (let ((r 0))
    (declare (type (unsigned-byte 32) r))
    (dotimes (k (ag nlibdir))
      (when (= r 0)
        (let ((b (st-begin)) (d (ag libdir k)))
          (declare (type (unsigned-byte 32) b d))
          (dotimes (q (st-length d)) (st-byte (st-at d q)))
          (st-byte 47) (st-byte 108) (st-byte 105) (st-byte 98)
          (dotimes (q (st-length name)) (st-byte (st-at name q)))
          (st-byte 46) (st-byte 97)
          (let* ((p (st-end b)) (s (tx nscr)) (h -1))
            (declare (type (unsigned-byte 32) p s) (type (signed-byte 32) h))
            (scr-st p)
            (when (= (scr-to-stage s (- (tx nscr) s)) 1)
              (setq h (lib::host-file-open +stage+ (- (tx nscr) s))))
            (setf (tx nscr) s)
            (when (>= h 0) (lib::host-file-close h) (setq r p))))))
    r))

(defun libc-part-p (h)
  "-lNAME of a part of the C library, which xcc's own library stands for (the names that POSIX's c17 gives
   the C library's parts, [POSIX], but l and y: lex's and yacc's) (main.c's cc_libc_part)"
  (declare (type (unsigned-byte 32) h))
  (or (st-is h "c") (st-is h "m") (st-is h "pthread") (st-is h "rt") (st-is h "xnet")))

(defun link-cpu ()
  "the link's -march and -mtune: as given, else the objects' (each the same), and -g of any (main.c) -> 0, or
   the exit status after a message"
  (let ((om 0) (ot 0) (omp 0) (otp 0))
    (declare (type (unsigned-byte 32) om ot omp otp))
    (block objs
      (dotimes (k (+ (ag npath) (mb n)))
        (let* ((member (>= k (ag npath)))
               (pn (if member (mb name (- k (ag npath))) (ag path k)))
               (start (if member (mb start (- k (ag npath))) (st-read-file pn))))
          (declare (type (unsigned-byte 32) pn start))
          (when (and member (or (= start #xFFFFFFFF) (/= (cc-object start) 1)))
            (say "xcc: " (:st pn) " is not taken: a member that xcc -c did not write: xcc links archives of its own objects only "
                 :doc)
            (return-from objs 2))
          (when (and (/= start #xFFFFFFFF) (= (cc-object start) 1))
            (when (= (oh debug) 1) (setf (mn debug-info) 1))
            (cond ((and (/= (oh march) 0) (= om 0)) (setq om (oh march) omp pn))
                  ((and (/= (oh march) 0) (not (st-eq om (oh march))) (= (mn march-given) 0))
                   (msg-lit "xcc: ") (msg-st omp) (msg-lit " is for -march=") (msg-st om) (msg-lit " and ")
                   (msg-st pn) (msg-lit " for -march=") (msg-st (oh march))
                   (say ": give the link one -march " :doc)
                   (return-from objs 2)))
            (cond ((and (/= (oh mtune) 0) (= ot 0)) (setq ot (oh mtune) otp pn))
                  ((and (/= (oh mtune) 0) (not (st-eq ot (oh mtune))) (= (mn mtune-given) 0))
                   (msg-lit "xcc: ") (msg-st otp) (msg-lit " is for -mtune=") (msg-st ot) (msg-lit " and ")
                   (msg-st pn) (msg-lit " for -mtune=") (msg-st (oh mtune))
                   (say ": give the link one -mtune " :doc)
                   (return-from objs 2))))))
      (when (= (mn march-given) 0) (setf (mn march-given) om))
      (when (= (mn mtune-given) 0) (setf (mn mtune-given) ot))
      ;; gcc's rule ([GCC16]): one output, one input
      (when (and (/= (mn to) 0) (> (ag npath) 1))
        (msg-lit "xcc: -o ") (msg-st (mn to)) (msg-lit " with ")
        (if (= (mn want-e) 1) (msg-lit "-E") (msg-lit "-c"))
        (say " and " (:udec (ag npath)) " files: give each file its own run")
        (return-from objs 2))
      0)))

(defun print-steps ()
  "-###: the steps, each as a command that does it, quoted; none runs (main.c's cc_print_steps)"
  (let ((n (lib::host-program +io+ +arg-max+)))
    (declare (type (signed-byte 32) n))
    (msg-lit " \"")
    (dotimes (k (if (< n 0) 0 n)) (msg-byte (mem-read 8 (+ +io+ k))))
    (msg-byte 34))
  (dotimes (a (ag n))
    (unless (st-is (ag h a) "-###")
      (msg-lit " \"") (msg-st (ag h a)) (msg-byte 34)))
  (msg-byte 10)
  (write-msg))

(defun link-target-p (tg)
  "is TG a target whose executables the link writes (main.c's cc_link_target): x86-64 or aarch64-aapcs"
  (declare (type (unsigned-byte 32) tg))
  (or (= (tg-x86 tg) 64) (= tg 1)))

(defun incdir-add (h)
  "string H as a directory of #include \"...\" (pp.lisp)"
  (declare (type (unsigned-byte 32) h))
  (let ((s (tx nscr)))
    (declare (type (unsigned-byte 32) s))
    (scr-st h)
    (when (< (pp nincdirs) +incdirs-cap+)
      (setf (pp incdir-nstart (pp nincdirs)) (fname-from-scr s (- (tx nscr) s))
            (pp incdir-nlen (pp nincdirs)) (- (tx nscr) s)
            (pp nincdirs) (+ (pp nincdirs) 1)))
    (setf (tx nscr) s)))

(defun msg-mode ()
  "main.c's name of the output asked for: --tree, --exe, --lisp, --bitcode or --image"
  (cond ((= (mn want-tree) 1) (msg-lit "--tree"))
        ((/= (mn exe-file) 0) (msg-lit "--exe"))
        ((= (mn want-code) 2) (msg-lit "--lisp"))
        ((/= (mn want-code) 0) (msg-lit "--bitcode"))
        (t (msg-lit "--image"))))

(defun options ()
  "main.c's loop over the arguments -> #xFFFFFFFF to go on, or the exit status"
  (let ((a 0) (n (ag n)))
    (declare (type (unsigned-byte 32) a n))
    (block opts
      (loop while (< a n)
            do (let ((h (ag h a)) (more (< (+ a 1) n)))
                 (declare (type (unsigned-byte 32) h))
                 (macrolet ((next () `(progn (setq a (+ a 1)) (ag h a)))
                            (rest (k) `(st-sub h ,k (st-length h))))
                   (cond
                     ((st-is h "--targets")
                      (setf (tx nout) 0)
                      (dotimes (k +ntargets+) (out-target-name k) (out-byte 10))
                      (write-out-stdout)
                      (return-from opts 0))
                     ((and (st-is h "-t") more)
                      (let* ((v (next)) (s (tx nscr)) (tg 0))
                        (declare (type (unsigned-byte 32) v s tg))
                        (scr-st v)
                        (setq tg (target-find-scr s (- (tx nscr) s)))
                        (setf (tx nscr) s)
                        (when (= tg #xFFFFFFFF) (say "xcc: no target " (:st v)) (return-from opts 2))
                        (setf (mn tg) tg)))
                     ((st-is h "--tree") (setf (mn want-tree) 1))
                     ((st-is h "--bitcode") (setf (mn want-code) 1))
                     ((st-is h "--frame") (setf (mn frame-only) 1))
                     ((st-is h "-k") (setf (mn keep-going) 1))
                     ((st-is h "--lisp") (setf (mn want-code) 2))
                     ((and (st-is h "--image") more) (setf (mn image-file) (next)))
                     ((and (st-is h "--exe") more)
                      (setf (mn exe-file) (next))
                      (when (= (mn want-code) 0) (setf (mn want-code) 1)))
                     ((st-is h "--native") (setf (mn native-memory) 1))
                     ((and (st-is h "-o") more) (setf (mn to) (next)))
                     ((and (st-is h "--base") more) (setf (mn base) (strtoull0 (next))))
                     ((and (st-is h "-D") more) (define (next) 0))
                     ((and (st-starts h "-D") (> (st-length h) 2)) (define h 2))
                     ((and (st-is h "-I") more) (list-add 1 (next)))
                     ((and (st-starts h "-I") (> (st-length h) 2)) (list-add 1 (rest 2)))
                     ((st-is h "--host-cpu")
                      ;; cmake/hostcpu.cmake's probe where the C compiler is xcc (hostcpu.c needs <cpuid.h>)
                      (setf (tx nout) 0)
                      (when (= (cpu-host) 0)
                        (say "xcc: --host-cpu: this xcc cannot read CPUID (the C compiler that built it has no <cpuid.h>) " :doc)
                        (return-from opts 2))
                      (write-out-stdout)
                      (return-from opts 0))
                     ((st-is h "--version")
                      (setf (tx nout) 0)
                      (out-lit "xcc (xspe): C to the C bitcode of src/isa/cbc, tools/xcc/README.md")
                      (out-byte 10)
                      (write-out-stdout)
                      (return-from opts 0))
                     ((st-is h "-c") (setf (mn want-c) 1))
                     ((st-is h "-E") (setf (mn want-e) 1))
                     ((and (st-starts h "-o") (> (st-length h) 2)) (setf (mn to) (rest 2)))
                     ((and (st-is h "-U") more)
                      (bytes-lit defs-byte "#undef ") (defs-st (next) 0) (defs-byte 10))
                     ((and (st-starts h "-U") (> (st-length h) 2))
                      (bytes-lit defs-byte "#undef ") (defs-st h 2) (defs-byte 10))
                     ((or (st-is h "-MD") (st-is h "-MMD"))
                      ;; -MMD leaves out the system headers: xcc's are built in, none on the disk
                      (setf (mn want-deps) 1))
                     ((and (st-is h "-MF") more) (setf (mn dep-file) (next)))
                     ((and (st-is h "-MT") more)
                      (when (> (bf ndt) 0) (dt-byte 32))
                      (let ((v (next))) (declare (type (unsigned-byte 32) v)) (dotimes (k (st-length v)) (dt-byte (st-at v k)))))
                     ((and (st-starts h "-std=") (/= (std-version h 5) 0)) (setf (mn std-value) (std-version h 5)))
                     ((st-is h "-nostdlib") (setf (mn no-libc) 1))
                     ((or (= (warn-flag h) 1) (taken-p h)))
                     ((and (st-starts h "-march=") (> (st-length h) 7)) (setf (mn march-given) (rest 7)))
                     ((and (st-starts h "-mcpu=") (> (st-length h) 6)) (setf (mn mcpu-given) (rest 6)))
                     ((and (st-starts h "-mtune=") (> (st-length h) 7)) (setf (mn mtune-given) (rest 7)))
                     ((or (st-is h "-m32") (st-is h "-m64"))
                      ;; the target of that width: an x86 one (README.md, "Targets")
                      (setf (mn tg) (if (= (st-at h 2) 51) 4 0)))
                     ((st-is h "-###") (setf (mn dry-run) 1))
                     ((st-is h "-Q") (setf (mn want-q) 1))
                     ((st-is h "--help=target") (setf (mn want-help-target) 1))
                     ((and (st-is h "-x") more (or (st-is (ag h (+ a 1)) "c") (st-is (ag h (+ a 1)) "none")))
                      ;; the files after it are C (or by their names)
                      (setq a (+ a 1)))
                     ((or (st-is h "-xc") (st-is h "-xnone")))
                     ((and (st-is h "-x") more)
                      (say "xcc: -x " (:st (ag h (+ a 1)))
                           " is not taken: a language by name: xcc compiles C only (-x c, -x none) " :doc)
                      (return-from opts 2))
                     ((st-starts h "-g")
                      ;; debug information, which the link says once that it does not write (C4); -g0 asks for none
                      (setf (mn debug-info) (if (st-is h "-g0") 0 1)))
                     ;; GCC's macro ([GCC16]); the link takes xcc's C library, which stands for libpthread
                     ((st-is h "-pthread") (define (st-lit "_REENTRANT") 0))
                     ((and (st-is h "-include") more)
                      ;; read before the main file, after -D and -U, as from #include "FILE"
                      (bytes-lit incl-byte "#include \"")
                      (let ((v (next))) (declare (type (unsigned-byte 32) v)) (dotimes (k (st-length v)) (incl-byte (st-at v k))))
                      (incl-byte 34) (incl-byte 10))
                     ((and (st-is h "-isystem") more) (list-add 2 (next)))
                     ((and (st-starts h "-isystem") (> (st-length h) 8)) (list-add 2 (rest 8)))
                     ((and (st-is h "-L") more) (list-add 3 (next)))
                     ((and (st-starts h "-L") (> (st-length h) 2)) (list-add 3 (rest 2)))
                     ((and (st-is h "-l") more) (list-add 4 (next)))
                     ((and (st-starts h "-l") (> (st-length h) 2)) (list-add 4 (rest 2)))
                     ((and (/= (st-at h 0) 45) (ext-is h ".a")) (list-add 5 h))
                     ((/= (st-at h 0) 45)
                      (when (= (refuse-file h) 1) (return-from opts 2))
                      (list-add 0 h))
                     ((= (refuse h) 1) (return-from opts 2))
                     (t (say "xcc: no option " (:st h)) (return-from opts (usage))))))
               (setq a (+ a 1)))
      #xFFFFFFFF)))
(defun main-args ()
  "main.c's main to the link's archives -> #xFFFFFFFF to go on, or the exit status"
  (block run
    (when (= (args-read) 0) (return-from run 2))
    (let ((r (options)))
      (declare (type (unsigned-byte 32) r))
      (when (/= r #xFFFFFFFF) (return-from run r)))
    (when (/= (tx full) 0) (return-from run (say-full)))
    (setf (mn to-given) (mn to))
    ;; -isystem's directories after -I's, as GCC searches them ([GCC16])
    (dotimes (k (ag nsysdir)) (list-add 1 (ag sysdir k)))
    (when (/= (mn want-q) (mn want-help-target))
      (say "xcc: -Q goes with --help=target, the CPU's answer to a configure " :doc)
      (return-from run 2))
    (cond ((or (= (mn want-c) 1) (= (mn want-e) 1) (= (mn want-help-target) 1) (= (mn dry-run) 1))
           (when (or (> (ag narchive) 0) (> (ag nlib) 0))
             (msg-lit "xcc: ")
             (cond ((= (mn want-help-target) 1) (msg-lit "--help=target")) ((= (mn dry-run) 1) (msg-lit "-###"))
                   ((= (mn want-c) 1) (msg-lit "-c")) (t (msg-lit "-E")))
             (say ": no link, so the archives and -l are not read")))
          ((and (or (> (ag npath) 0) (> (ag narchive) 0) (> (ag nlib) 0)) (= (mn want-tree) 0) (= (mn want-code) 0)
                (= (mn image-file) 0))
           (setf (mn link-mode) 1))
          ((or (> (ag narchive) 0) (> (ag nlib) 0))
           (msg-lit "xcc: an archive and -l go with the link, not with ")
           (cond ((= (mn want-tree) 1) (msg-lit "--tree")) ((/= (mn exe-file) 0) (msg-lit "--exe"))
                 ((= (mn want-code) 2) (msg-lit "--lisp")) (t (msg-lit "--bitcode")))
           (say " " :doc)
           (return-from run 2)))
    ;; the link: -lNAME of the C library is xcc's own; another is libNAME.a of xcc's objects in a -L
    ;; directory, and each archive's members are objects of xcc (ar.c)
    (setf (mb n) 0)
    (when (= (mn link-mode) 1)
      (dotimes (k (ag nlib))
        (let ((l (ag lib k)))
          (declare (type (unsigned-byte 32) l))
          (unless (libc-part-p l)
            (let ((p (find-lib l)))
              (declare (type (unsigned-byte 32) p))
              (when (= p 0)
                (say "xcc: -l" (:st l) ": no lib" (:st l) ".a in the -L directories (" (:udec (ag nlibdir))
                     "): xcc links its own C library (-lc, -lm, -lpthread, -lrt) and archives of its own objects only "
                     :doc)
                (return-from run 2))
              (list-add 5 p)))))
      (dotimes (k (ag narchive))
        (when (= (ar-read (ag archive k)) 0) (say "") (return-from run 1)))
      (when (/= (tx full) 0) (return-from run (say-full))))
    #xFFFFFFFF))

(defun main-cpu ()
  "main.c's main: the CPU, -Q --help=target and -### -> #xFFFFFFFF to go on, or the exit status"
  (block run
    ;; -mcpu=: on x86 -march= (README.md, "The CPU of the link"); elsewhere the core, whose cost model -mtune
    ;; names unless it is given too, as GCC's AArch64 -mcpu ([GCC16])
    (cond ((and (/= (mn mcpu-given) 0) (/= (tg-x86 (mn tg)) 0))
           (when (= (mn march-given) 0) (setf (mn march-given) (mn mcpu-given))))
          ((and (/= (mn mcpu-given) 0) (= (mn mtune-given) 0))
           (setf (mn mtune-given) (mn mcpu-given))))
    ;; the link's CPU: -march and -mtune as given, else the objects' (all the same), and -g of any
    (when (= (mn link-mode) 1)
      (let ((r (link-cpu)))
        (declare (type (unsigned-byte 32) r))
        (when (/= r 0) (return-from run r))))
    ;; the CPU of an x86 target, or of -march (refused for another target)
    (setf (mn has-cpu) (if (/= (tg-x86 (mn tg)) 0) 1 0) (cpu ndefs) 0)
    (cpu-clear)
    (when (or (= (mn has-cpu) 1) (/= (mn march-given) 0))
      (msg-lit "xcc: ")
      (when (= (cpu-resolve (if (/= (mn march-given) 0) (mn march-given) (st-lit "x86-64")) (mn tg)) 0)
        (say " " :doc)
        (return-from run 2))
      (setf (tx nmsg) 0)
      (cpu-defines (mn tg)))
    ;; a C compiler's command line on Linux (C3): the link writes a Linux executable, whose system the program
    ;; may ask for by GCC's macros ([GCC16]); not __gnu_linux__, as xcc's library is not glibc
    (when (and (= +host-linux+ 1)
               (or (= (mn link-mode) 1) (= (mn want-c) 1) (= (mn want-e) 1))
               (or (/= (tg-x86 (mn tg)) 0) (link-target-p (mn tg))))
      (cd-lit "#define __linux__ 1
#define __linux 1
#define __unix__ 1
#define __unix 1
#define __ELF__ 1
"))
    (when (or (= (mn has-cpu) 1) (/= (mn mtune-given) 0))
      (msg-lit "xcc: ")
      (let ((m (tune-model (mn mtune-given) (model-isa (mn tg)))))
        (declare (type (unsigned-byte 32) m))
        (when (= m 0)
          (msg-lit ", and the target is ") (msg-target-name (mn tg)) (say " " :doc)
          (return-from run 2))
        (setf (mn tune-model) m (tx nmsg) 0)))
    (when (= (mn want-help-target) 1) (help-target) (return-from run 0))
    (when (= (mn dry-run) 1) (print-steps) (return-from run 0))
    #xFFFFFFFF))

(defun main-modes ()
  "main.c's main: the checks of the outputs, and the text before each unit -> #xFFFFFFFF to go on, or the exit status"
  (block run
    (cond ((or (= (mn want-c) 1) (= (mn want-e) 1))
           (when (or (= (mn want-tree) 1) (/= (mn want-code) 0) (/= (mn image-file) 0))
             (msg-lit "xcc: ") (if (= (mn want-e) 1) (msg-lit "-E") (msg-lit "-c"))
             (msg-lit " writes a unit's preprocessed C, and was given with ")
             (msg-mode)
             (say "")
             (return-from run (usage)))
           ;; gcc's rule ([GCC16]): one output, one input
           (when (and (/= (mn to) 0) (> (ag npath) 1))
             (msg-lit "xcc: -o ") (msg-st (mn to)) (msg-lit " with ")
             (if (= (mn want-e) 1) (msg-lit "-E") (msg-lit "-c"))
             (say " and " (:udec (ag npath)) " files: give each file its own run")
             (return-from run 2)))
          ((or (= (mn want-deps) 1) (/= (mn dep-file) 0) (> (bf ndt) 0))
           (say "xcc: -MD, -MF and -MT go with -c or -E")
           (return-from run (usage)))
          ((= (mn link-mode) 1)
           ;; a cc's link: the files and xcc's library, one program, to the image OUT.img in the native
           ;; memory mode with no call of the host, then cbcaot makes the executable OUT of it (README.md, "The
           ;; link")
           (when (= (mn native-memory) 1)
             (say "xcc: the link takes xcc's own C library, not the host's: --native is for --exe and --bitcode " :doc)
             (return-from run 2))
           ;; cbcaot writes an executable for x86-64, cbcaot_a64 one for AArch64 (N2)
           (unless (link-target-p (mn tg))
             (say "xcc: the link of a program for " (:tg (mn tg))
                  ": cbcaot writes executables for x86-64 and AArch64 only (N2) " :doc)
             (return-from run 2))
           (return-from run (not-yet "the link (the C library's directory, the parse, cbcaot)")))
          ((= (mn no-libc) 1)
           (say "xcc: -nostdlib goes with the link")
           (return-from run (usage))))
    (when (or (and (= (ag npath) 0) (= (mn link-mode) 0))
              (and (= (mn want-tree) 0) (= (mn want-code) 0) (= (mn want-c) 0) (= (mn want-e) 0))
              (and (= (mn want-tree) 1) (> (ag npath) 1)))
      (return-from run (usage)))
    ;; --native marks an --exe program or a --bitcode listing; -c and -E write it in the object's head
    (when (and (= (mn native-memory) 1) (= (mn exe-file) 0)
               (not (and (= (mn want-code) 1) (= (mn image-file) 0))) (= (mn want-c) 0) (= (mn want-e) 0))
      (say "xcc: --native marks an --exe program or a --bitcode listing, and was given with neither")
      (return-from run (usage)))
    (when (and (/= (mn exe-file) 0)
               (or (= (mn want-tree) 1) (= (mn want-code) 2) (/= (mn image-file) 0) (/= (mn to) 0)))
      (msg-lit "xcc: --exe ") (msg-st (mn exe-file)) (msg-lit " is the program, and was given with ")
      (cond ((= (mn want-tree) 1) (msg-lit "--tree")) ((= (mn want-code) 2) (msg-lit "--lisp"))
            ((/= (mn image-file) 0) (msg-lit "--image")) (t (msg-lit "-o")))
      (say "")
      (return-from run (usage)))
    ;; <errno.h> names the host's errno there (tools/xcc/README.md, "Calls of the host")
    (when (= (mn native-memory) 1) (define (st-lit "__xspe_cc_native__") 0))
    ;; the compiler's own macros first (-std=, the CPU's): a -D or -U after them changes them; -include last
    (setf (bf nall) 0)
    (when (/= (mn std-value) 0)
      (bytes-lit all-byte "#undef __STDC_VERSION__
#define __STDC_VERSION__ ")
      (all-std (mn std-value))
      (all-byte 10))
    (dotimes (k (cpu ndefs)) (all-byte (cpu defs k)))
    (dotimes (k (bf ndefs)) (all-byte (bf defs k)))
    (dotimes (k (bf nincl)) (all-byte (bf incl k)))
    (dotimes (k (ag nincdir)) (incdir-add (ag incdir k)))
    (when (/= (tx full) 0) (return-from run (say-full)))
    #xFFFFFFFF))

(defun main-units ()
  "main.c's main: each unit -> the exit status"
  (block run
    (dotimes (i (ag npath))
      (let* ((pn (ag path i)) (start (st-read-file pn)))
        (declare (type (unsigned-byte 32) pn start))
        (when (= start #xFFFFFFFF) (say "xcc: cannot read " (:st pn)) (return-from run 1))
        (let ((obj (cc-object start)) (tlen (text-len start)))
          (declare (type (unsigned-byte 32) obj tlen))
          ;; an object of xcc -c: its target and --native as this run's; its C has no macros left, so no -D
          ;; or -U of this run applies to it
          (when (= obj #xFFFFFFFF)
            (say "xcc: " (:st pn) ": the head of an object of another version of xcc")
            (return-from run 1))
          (when (and (= obj 0) (or (ext-is pn ".o") (ext-is pn ".obj")))
            (say "xcc: " (:st pn) " is not taken: an object that xcc -c did not write: xcc links its own objects only " :doc)
            (return-from run 2))
          (when (and (= obj 1) (= (mn want-c) 1))
            (say "xcc: -c of " (:st pn) ", an object of xcc: there is nothing to compile")
            (return-from run 2))
          (when (= obj 1)
            (let ((s (tx nscr)) (t2 0))
              (declare (type (unsigned-byte 32) s t2))
              (scr-st (oh tg))
              (setq t2 (target-find-scr s (- (tx nscr) s)))
              (setf (tx nscr) s)
              (when (/= t2 (mn tg))
                (msg-lit "xcc: ") (msg-st pn) (msg-lit " is an object for the target ") (msg-st (oh tg))
                (say ", and this run's target is " (:tg (mn tg)) " (-t)")
                (return-from run 1)))
            (when (/= (oh native) (mn native-memory))
              (msg-lit "xcc: ") (msg-st pn) (msg-lit " is an object of xcc -c ")
              (if (= (oh native) 1) (msg-lit "with") (msg-lit "without"))
              (msg-lit " --native, and this run is ")
              (if (= (mn native-memory) 1) (msg-lit "with") (msg-lit "without"))
              (say " it")
              (return-from run 1)))
          (setf (pp object) obj (pp defs-len) 0)
          (when (and (= obj 0) (> (bf nall) 0))
            (let ((at (tx ntext)))
              (declare (type (unsigned-byte 32) at))
              (cond ((> (+ at (bf nall) 1) +text-cap+) (xcc-full +full-text+))
                    (t (dotimes (k (bf nall)) (setf (tx text (+ at k)) (bf all k)))
                       (setf (tx text (+ at (bf nall))) 0 (tx ntext) (+ at (bf nall) 1)
                             (pp defs-start) at (pp defs-len) (bf nall))))))
          (let ((s (tx nscr)) (ns 0) (nl 0) (ntok 0))
            (declare (type (unsigned-byte 32) s ns nl ntok))
            (scr-st pn)
            (setq nl (- (tx nscr) s) ns (fname-from-scr s nl))
            (setf (tx nscr) s)
            (setq ntok (cf-preprocess ns nl start tlen (mn tg)))
            (when (/= (tx full) 0) (return-from run (say-full)))
            (when (= ntok 0)
              (dotimes (k (pp nperr)) (msg-byte (pp perr k)))
              (say "")
              (return-from run 1))
            ;; -E: no parse; -c: the parse finds the errors before the object is written (it changes no token)
            (when (= (mn want-e) 0)
              (let ((ok (cf-parse ntok (mn tg))) (k (un cur)))
                (declare (type (unsigned-byte 32) ok k))
                (when (/= (tx full) 0) (return-from run (say-full)))
                (setf (un path k) pn)
                (when (= ok 0)
                  (dotimes (j (ps nerr)) (msg-byte (ps err j)))
                  (say "")
                  (return-from run 1))
                (when (> (un wlen k) 0)
                  (write-warn k)
                  (when (= (un warn-err k) 1) (return-from run 1)))))
            (when (or (= (mn want-e) 1) (= (mn want-c) 1))
              (when (= (cc-unit ntok pn (cond ((= (mn want-e) 1) (mn to))
                                               ((/= (mn to) 0) (mn to))
                                               (t (cc-with-ext (cc-base pn) ".o"))))
                       0)
                (return-from run 1))
              (when (/= (tx full) 0) (return-from run (say-full))))))))
    (when (or (= (mn want-c) 1) (= (mn want-e) 1)) (return-from run 0))
    (when (/= (mn want-code) 0)
      (setf (lw tg) (mn tg) (lw base) (mn base))
      (return-from run (code)))
    ;; not what the built-in headers declare: the first unit's
    (let ((k 0))
      (declare (type (unsigned-byte 32) k))
      (unit-use k)
      (setf (tx nout) 0)
      (dotimes (i (un ntop k))
        (let ((n (ca lst (+ (un top k) i))))
          (declare (type (unsigned-byte 32) n))
          (when (= (logand (tk fl (+ (un tbase k) (ca t0 n))) +ctf-builtin+) 0) (tree n 0))))
      (when (/= (tx full) 0) (return-from run (say-full)))
      (write-out-stdout))
    0))


(defun xcc-main ()
  "main.c's main -> the exit status"
  (setf (mn tg) +host-target+ (mn base) #x10000 (cw on) +cw-default+ (cw err) 0 (cw noerr) 0 (cw werror) 0
        (cw inhibit) 0)
  (setf (ag npath) 0 (ag nincdir) 0 (ag nsysdir) 0 (ag nlibdir) 0 (ag nlib) 0 (ag narchive) 0 (pp nincdirs) 0)
  (let ((r (main-args)))
    (declare (type (unsigned-byte 32) r))
    (when (= r #xFFFFFFFF) (setq r (main-cpu)))
    (when (= r #xFFFFFFFF) (setq r (main-modes)))
    (when (= r #xFFFFFFFF) (setq r (main-units)))
    r))


(define-entry main "main" ()
  (run:host-exit-status (xcc-main)))
