;;;; json.lisp - libSceJson2 (src/os/orbis/hle/json.lisp) as a game's code calls it.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; A text parsed (every kind of value, escapes, a surrogate pair, the integers at the edges of
;;;; int64 and uint64 and one past), serialized (keys in order, reals as the library writes them),
;;;; parsed again and serialized again (the same text); values read by key and by index, their
;;;; types and the shared defaults of a missing one; an object and an array built with operator[],
;;;; push_back, referArray and assignment, a value assigned one of its own members; texts the
;;;; parser refuses, nesting at its limit and past it. Each line: what was done, then what came.

(in-package :os.orbis)

(defconstant +t-mem+ #x00100000)

(defmacro t-call (f a0 a1 a2)
  "run the HLE function F with the arguments in RDI, RSI and RDX -> RAX"
  `(let ((c *cpu*) (x0 ,a0) (x1 ,a1) (x2 ,a2))
     (declare (type u64 x0 x1 x2))
     (setf (gpr 7) x0 (gpr 6) x1 (gpr 2) x2 (gpr 0) #xDEAD)
     (,f c)
     (gpr 0)))

(defmacro t-text (at s)
  "the C string S at AT -> AT"
  `(progn (mem-write 8 (+ ,at (put-literal ,at ,s)) 0) ,at))

(defun t-say-string (str)
  "the text of the String at STR"
  (declare (type u64 str))
  (let ((p (t-call hle/_znk3sce4json6string5c_strev str 0 0))
        (n (t-call hle/_znk3sce4json6string6lengthev str 0 0)))
    (say 0 "  text (" (udec n) "): " (text (wrap 32 p) (wrap 32 n)))))

(defmacro t-serialize (label v str)
  "Value V serialized into a fresh String at STR, said"
  `(progn
     (t-call hle/_zn3sce4json6stringc1ev ,str 0 0)
     (say 0 ,label " -> " (hex (t-call hle/_zn3sce4json5value9serializeerns0_6stringe ,v ,str 0) 1))
     (t-say-string ,str)))

(defmacro t-parse (label v text)
  "the C string at TEXT parsed into Value V, said with the result and V's type"
  `(let ((r (t-call hle/_zn3sce4json6parser5parseerns0_5valueepkcm ,v ,text (cstr-len (wrap 32 ,text) 100000))))
     (say 0 ,label " -> " (hex r 1) ", type " (udec (t-call hle/_znk3sce4json5value7gettypeev ,v 0 0)))))

(defun t-key (v key)
  "Value V's member KEY (a C string at +t-mem+ + #x7000) -> its Value"
  (declare (type u64 v key))
  (t-call hle/_znk3sce4json5valueixepkc v key 0))

(define-entry main "main" ()
  (stage-reset)
  (let ((v (+ +t-mem+ #x100)) (w (+ +t-mem+ #x140)) (x (+ +t-mem+ #x180)) (o (+ +t-mem+ #x1C0))
        (s1 (+ +t-mem+ #x200)) (s2 (+ +t-mem+ #x208)) (s3 (+ +t-mem+ #x210)) (ks (+ +t-mem+ #x218))
        (txt (+ +t-mem+ #x1000)) (k (+ +t-mem+ #x7000)))
    (t-call hle/_zn3sce4json5valuec1ev v 0 0)
    (t-call hle/_zn3sce4json5valuec1ev w 0 0)
    ;; every kind of value
    (t-text txt " { \"s\" : \"tab\\there \\\"q\\\" a/b\\\\\", \"b\":true, \"f\":false, \"n\":null,
 \"a\":[1,-2,3.5,1.5e2,-0.25,1e-1,[],{}], \"big\":18446744073709551615, \"neg\":-9223372036854775808,
 \"over\":18446744073709551616, \"under\":-9223372036854775809, \"u\":\"\\u00e9\\ud83d\\ude00\\u0001\" } ")
    (t-parse "parse" v txt)
    (t-serialize "serialize" v s1)
    ;; the text parsed again gives the same text
    (t-parse "parse the text" w (t-call hle/_znk3sce4json6string5c_strev s1 0 0))
    (t-serialize "serialize again" w s2)
    (let ((a (t-call hle/_znk3sce4json6string5c_strev s1 0 0)) (b (t-call hle/_znk3sce4json6string5c_strev s2 0 0))
          (n (t-call hle/_znk3sce4json6string6lengthev s1 0 0)) (same 1))
      (declare (type u32 same))
      (unless (= n (t-call hle/_znk3sce4json6string6lengthev s2 0 0)) (setq same 0))
      (dotimes (i n) (unless (= (mem-read 8 (+ a i)) (mem-read 8 (+ b i))) (setq same 0)))
      (say 0 "  the same text " (udec same)))
    ;; by key and by index
    (let ((u (t-key v (t-text k "u"))))
      (let* ((str (t-call hle/_znk3sce4json5value9getstringev u 0 0))
             (p (t-call hle/_znk3sce4json6string5c_strev str 0 0))
             (n (t-call hle/_znk3sce4json6string6lengthev str 0 0)))
        (say 0 "\"u\": type " (udec (t-call hle/_znk3sce4json5value7gettypeev u 0 0)) ", " (udec n) " bytes")
        (dotimes (i n) (say 0 "  " (hex (mem-read 8 (+ p i)) 2)))))
    (let ((big (t-key v (t-text k "big"))) (neg (t-key v (t-text k "neg"))) (b (t-key v (t-text k "b"))))
      (say 0 "\"big\": type " (udec (t-call hle/_znk3sce4json5value7gettypeev big 0 0)) " getInteger "
           (hex (mem-read 64 (t-call hle/_znk3sce4json5value10getintegerev big 0 0) :le) 1))
      (say 0 "\"neg\": type " (udec (t-call hle/_znk3sce4json5value7gettypeev neg 0 0)) " getInteger "
           (hex (mem-read 64 (t-call hle/_znk3sce4json5value10getintegerev neg 0 0) :le) 1))
      (say 0 "\"b\": getBoolean " (udec (mem-read 8 (t-call hle/_znk3sce4json5value10getbooleanev b 0 0)))
           " getReal (a default) " (hex (mem-read 64 (t-call hle/_znk3sce4json5value7getrealev b 0 0) :le) 1)))
    (let* ((a (t-key v (t-text k "a"))) (arr (t-call hle/_znk3sce4json5value8getarrayev a 0 0)))
      (say 0 "\"a\": size " (udec (t-call hle/_znk3sce4json5array4sizeev arr 0 0))
           ", [2] getReal " (hex (mem-read 64 (t-call hle/_znk3sce4json5value7getrealev
                                                       (t-call hle/_znk3sce4json5valueixem a 2 0) 0 0) :le) 1)
           ", back's type " (udec (t-call hle/_znk3sce4json5value7gettypeev
                                          (t-call hle/_znk3sce4json5array4backev arr 0 0) 0 0))
           ", [8] type " (udec (t-call hle/_znk3sce4json5value7gettypeev (t-call hle/_znk3sce4json5valueixem a 8 0) 0 0))))
    (say 0 "[0] of the object (its first key's): type "
         (udec (t-call hle/_znk3sce4json5value7gettypeev (t-call hle/_znk3sce4json5valueixem v 0 0) 0 0)))
;; the object's members in key order through its iterator
    (let* ((obj (t-call hle/_znk3sce4json5value9getobjectev v 0 0)) (it (+ +t-mem+ #x300)) (en (+ +t-mem+ #x308)))
      (say 0 "object size " (udec (t-call hle/_znk3sce4json6object4sizeev obj 0 0)))
      (t-call hle/_znk3sce4json6object5beginev it obj 0)
      (t-call hle/_znk3sce4json6object3endev en obj 0)
      (loop while (= (t-call hle/_znk3sce4json6object8iteratorneerks2_ it en 0) 1)
            do (let* ((pr (t-call hle/_znk3sce4json6object8iteratordeev it 0 0))
                      (kp (t-call hle/_znk3sce4json6string5c_strev pr 0 0)))
                 (say 0 "  " (text (wrap 32 kp) (cstr-len (wrap 32 kp) 64)) ": type "
                      (udec (t-call hle/_znk3sce4json5value7gettypeev (+ pr 16) 0 0))))
               (t-call hle/_zn3sce4json6object8iteratorppev it 0 0))
      (say 0 "  the end's Pair: type " (udec (t-call hle/_znk3sce4json5value7gettypeev
                                                    (+ (t-call hle/_znk3sce4json6object8iteratordeev en 0 0) 16) 0 0)))
      (t-call hle/_zn3sce4json6object8iteratord1ev it 0 0)
      (t-call hle/_zn3sce4json6object8iteratord1ev en 0 0))
    ;; initialization with an allocator (not called), once
    (let ((ip (+ +t-mem+ #x340)) (in (+ +t-mem+ #x370)))
      (t-call hle/_zn3sce4json14initparameter2c1ev ip 0 0)
      (t-call hle/_zn3sce4json14initparameter212setallocatorepns0_12memallocatorepv ip (+ +t-mem+ #x3A0) 0)
      (t-call hle/_zn3sce4json14initparameter217setfilebuffersizeem ip 4096 0)
      (t-call hle/_zn3sce4json11initializerc1ev in 0 0)
      (let* ((r1 (t-call hle/_zn3sce4json11initializer10initializeepkns0_14initparameter2e in ip 0))
             (r2 (t-call hle/_zn3sce4json11initializer10initializeepkns0_14initparameter2e in ip 0)))
        (say 0 "initialize -> " (hex r1 1) ", again -> " (hex r2 1)))
      (t-call hle/_zn3sce4json11initializerd1ev in 0 0))
    (let ((m (t-key v (t-text k "missing"))))
      (say 0 "\"missing\": type " (udec (t-call hle/_znk3sce4json5value7gettypeev m 0 0)) ", getString's length "
           (udec (t-call hle/_znk3sce4json6string6lengthev (t-call hle/_znk3sce4json5value9getstringev m 0 0) 0 0))
           ", getObject's [\"x\"] type "
           (udec (t-call hle/_znk3sce4json5value7gettypeev (t-key m (t-text k "x")) 0 0))))
    ;; built: an object with operator[], assigned values, then a Value of it
    (t-call hle/_zn3sce4json6objectc1ev o 0 0)
    (t-call hle/_zn3sce4json6stringc1epkc ks (t-text k "zeta") 0)
    (t-call hle/_zn3sce4json5valuec1el x 5 0)
    (t-call hle/_zn3sce4json5valueaserks1_ (t-call hle/_zn3sce4json6objectixerkns0_6stringe o ks 0) x 0)
    (t-call hle/_zn3sce4json6stringd1ev ks 0 0)
    (t-call hle/_zn3sce4json6stringc1epkc ks (t-text k "alpha") 0)
    (t-call hle/_zn3sce4json5valued1ev x 0 0)
    (t-call hle/_zn3sce4json5valuec1epkc x (t-text k "line
end") 0)
    (t-call hle/_zn3sce4json5valueaserks1_ (t-call hle/_zn3sce4json6objectixerkns0_6stringe o ks 0) x 0)
    (t-call hle/_zn3sce4json5valued1ev x 0 0)
    (t-call hle/_zn3sce4json5valuec1erkns0_6objecte x o 0)
    (t-call hle/_zn3sce4json6objectd1ev o 0 0)
    (t-serialize "Value(Object)" x s3)
    ;; an array: referArray of a null value, push_back, set(ValueType)
    (let ((y (+ +t-mem+ #x240)) (e (+ +t-mem+ #x280)))
      (t-call hle/_zn3sce4json5valuec1ev y 0 0)
      (let ((arr (t-call hle/_zn3sce4json5value10referarrayev y 0 0)))
        (t-call hle/_zn3sce4json5valuec1eb e 1 0)
        (t-call hle/_zn3sce4json5array9push_backerkns0_5valuee arr e 0)
        (t-call hle/_zn3sce4json5valued1ev e 0 0)
        (setf (aref (isa.x86:x86-xmm *cpu*) 0) #x3FF8000000000000)          ; 1.5
        (t-call hle/_zn3sce4json5valuec1ed e 0 0)
        (t-call hle/_zn3sce4json5array9push_backerkns0_5valuee arr e 0)
        (t-call hle/_zn3sce4json5array9push_backerkns0_5valuee arr x 0)
        (t-call hle/_zn3sce4json5value3setens0_9valuetypee e 7 0)
        (t-call hle/_zn3sce4json5array9push_backerkns0_5valuee arr e 0)
        (t-call hle/_zn3sce4json5valued1ev e 0 0)
        (let ((r (t-call hle/_zn3sce4json5value11referobjectev y 0 0)))
          (say 0 "array: size " (udec (t-call hle/_znk3sce4json5array4sizeev arr 0 0))
               ", referObject of it refused, the empty one given "
               (udec (if (= r (t-call hle/_znk3sce4json5value9getobjectev y 0 0)) 1 0)))))
      (t-serialize "array" y s3)
      ;; a value assigned its own member
      (t-call hle/_zn3sce4json5valueaserks1_ y (t-call hle/_znk3sce4json5valueixem y 2 0) 0)
      (t-serialize "the array assigned its [2]" y s3)
      (t-call hle/_zn3sce4json5valued1ev y 0 0))
    ;; texts refused
    (t-parse "parse [1,]" v (t-text txt "[1,]"))
    (t-parse "parse {\"a\" 1}" v (t-text txt "{\"a\" 1}"))
    (t-parse "parse \"\\ud800x\"" v (t-text txt "\"\\ud800x\""))
    (t-parse "parse tru" v (t-text txt "tru"))
    (t-parse "parse -" v (t-text txt "-"))
    (t-parse "parse 1." v (t-text txt "1."))
    (t-parse "parse \"a<TAB>b\"" v (t-text txt "\"a	b\""))
    (say 0 "parse of 0 bytes -> "
         (hex (t-call hle/_zn3sce4json6parser5parseerns0_5valueepkcm v txt 0) 1))
    ;; nesting: 512 arrays, then 513
    (dotimes (i 512) (mem-write 8 (+ txt i) 91) (mem-write 8 (+ txt 512 i) 93))
    (mem-write 8 (+ txt 1024) 0)
    (t-parse "parse 512 nested arrays" v txt)
    (dotimes (i 513) (mem-write 8 (+ txt i) 91) (mem-write 8 (+ txt 513 i) 93))
    (mem-write 8 (+ txt 1026) 0)
    (t-parse "parse 513 nested arrays" v txt)
    (t-call hle/_zn3sce4json5valued1ev v 0 0)
    (t-call hle/_zn3sce4json5valued1ev w 0 0))
  nil)
#-ctil (main)
