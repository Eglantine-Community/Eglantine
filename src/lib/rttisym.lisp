;;;; rttisym.lisp - a program's modules and vtable symbols, checked, and the RTTI reader fed from them.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The RTTI reader (src/core/rtti.lisp, DEFINE-RTTI) reads a program's classes and vtables from the
;;;; ranges and symbols its loader gives. This is the loader's side, the same for every machine:
;;;;
;;;;   (define-rtti-symbols PREFIX :rtti RTTI :abi ABI [:variant V] :byte BYTE [:digits D]
;;;;                        [:modules N :pieces N :symbols N])
;;;;
;;;; makes, as run-time functions and tables named from PREFIX, the program's modules and their vtable
;;;; symbols, the reader RTTI (DEFINE-RTTI's PREFIX, of the same ABI) fed from them. BYTE is the
;;;; machine's: (BYTE ADDRESS), the byte at ADDRESS of a symbol's name; D the hex digits of an address
;;;; in what is said (default 8). The names of the symbols come from the ABI's object model
;;;; (src/core/abi.lisp): the type_info classes' vtables (:typeinfo-vtables) and the classes' (the
;;;; :vtable prefix of :symbols), so nothing here names an ABI. Each N is a table's capacity: an
;;;; integer, or a constant's name, from 1 to 2^20.
;;;;
;;;;   (PREFIX-RESET)                         no module, no symbol
;;;;   (PREFIX-MODULE CODE-LO CODE-HI) -> the module, #xFFFFFFFF when the table is full (said): its
;;;;       code [CODE-LO, CODE-HI), where a slot's function must be
;;;;   (PREFIX-PIECE M LO HI VT) -> 1, 0 when the table is full (said): [LO, HI) is loaded for module
;;;;       M (its image is the union of its pieces), and its vtables are looked for there by their shape
;;;;       when it names none if VT is 1
;;;;   (PREFIX-SYMBOL M NAME VALUE SIZE) -> 0 for a symbol that names no vtable (not kept), else its
;;;;       kind: 1 2 3 the vtable of the type_info class __class, __si, __vmi, 4 another class's; kept
;;;;       for the check, its name at NAME read until then
;;;;   (PREFIX-CHECK) -> how many symbols are refused, each said by name: one whose range [VALUE,
;;;;       VALUE + SIZE) is smaller than a vtable's header (:address-point bytes), one that leaves its
;;;;       module's image (lies in no single piece), and both of two whose ranges overlap. Two
;;;;       symbols of the same range are one vtable (an alias, said at level 2).
;;;;   (PREFIX-FEED) -> the reader's vtables: the reader reset, the type_info classes' vtables of
;;;;       the symbols given (one of each kind for the program: a second is said at the check), then
;;;;       each module: each vtable group its symbols name (the reader's read-only data that group's
;;;;       range, the code every module's since a slot may give an import: its primary vtable from the
;;;;       symbol, its secondary ones by their shape), or, for a
;;;;       module that names none (not even one refused), each of its pieces whose VT is 1 by shape
;;;;       (PREFIX-LEARN, then PREFIX-SCAN, that piece the reader's read-only data); then the classes'
;;;;       bases across modules (the reader's image the modules' hull). What the reader's tables could
;;;;       not hold (its PREFIX-REFUSED) is said.
;;;;
;;;; CHECK runs once, after every module's symbols are given (a symbol given after it is not fed).
;;;; FEED reads no name, so a loader may feed again after adding a module that names no vtable (its
;;;; vtables by shape). The counts: PREFIX-NSYM (symbols kept), PREFIX-ACCEPTED, PREFIX-REFUSED (with
;;;; those past the table), PREFIX-ALIASES.

(in-package :lib)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defun rttisym-rename (form prefix rtti)
    "FORM with each symbol %S-NAME made PREFIX-NAME and %R-NAME RTTI-NAME, in their packages"
    (cond ((and (symbolp form) form (not (keywordp form)) (> (length (symbol-name form)) 3)
                (member (subseq (symbol-name form) 0 3) '("%S-" "%R-") :test #'string=))
           (let ((p (if (char= (char (symbol-name form) 1) #\S) prefix rtti)))
             (intern (format nil "~A-~A" (symbol-name p) (subseq (symbol-name form) 3)) (symbol-package p))))
          ((consp form) (cons (rttisym-rename (car form) prefix rtti) (rttisym-rename (cdr form) prefix rtti)))
          (t form)))

  (defun rttisym-count (key n)
    "N, a table's capacity given as KEY: an integer from 1 to 2^20, or a constant's name that holds one; else refused"
    (let ((v (if (and (symbolp n) n (boundp n)) (symbol-value n) n)))
      (unless (and (integerp v) (<= 1 v (ash 1 20)))
        (error "define-rtti-symbols: ~(~S~) ~S is not a count from 1 to ~D" key n (ash 1 20)))
      v))

  (defun rttisym-name-test (name byte str end)
    "the test that the name at NAME is STR (END :nul: and ends there; :prefix: starts with it)"
    `(and ,@(loop for ch across str for k from 0 collect `(= (,byte (wrap 64 (+ ,name ,k))) ,(char-code ch)))
          ,@(when (eq end :nul) `((= (,byte (wrap 64 (+ ,name ,(length str)))) 0))))))

(defmacro define-rtti-symbols (prefix &key rtti abi variant byte (digits 8) (modules 64) (pieces 256)
                                           (symbols 16384))
  (let* ((modules (rttisym-count :modules modules)) (pieces (rttisym-count :pieces pieces))
         (symbols (rttisym-count :symbols symbols))
         (om (or (abi-object-model abi variant)
                 (error "define-rtti-symbols: the ABI ~(~A~) has no C++ object model (src/core/abi.lisp)" abi)))
         (itanium (eq (getf om :kind) :itanium))
         (vt-prefix (or (getf (getf om :symbols) :vtable)
                        (error "define-rtti-symbols: the ABI ~(~A~) names no vtable symbol (:symbols :vtable)" abi)))
         (tiv (getf om :typeinfo-vtables))
         (header (max 1 (or (getf (getf om :vtable) :address-point) 0))))
    (unless (and rtti byte) (error "define-rtti-symbols ~A: :rtti and :byte are the machine's, both needed" prefix))
    (rttisym-rename
     `(progn
        (declaim (type u32 %s-nmod %s-npiece %s-nsym %s-nsorted %s-accepted %s-refused %s-aliases %s-overflow)
                 (type (simple-array u64 (,modules)) %s-mod-lo %s-mod-hi %s-mod-code-lo %s-mod-code-hi)
                 (type (simple-array u64 (,pieces)) %s-piece-lo %s-piece-hi)
                 (type (simple-array u32 (,pieces)) %s-piece-mod)
                 (type (simple-array u8 (,pieces)) %s-piece-vt)
                 (type (simple-array u64 (,symbols)) %s-sym-lo %s-sym-hi %s-sym-name)
                 (type (simple-array u32 (,symbols)) %s-sym-mod %s-sym-other %s-order)
                 (type (simple-array u8 (,symbols)) %s-sym-kind %s-sym-state)
                 (type (simple-array u32 (4)) %s-tiv))
        (defparameter %s-nmod 0 "modules")
        (defparameter %s-mod-lo (make-array ,modules :element-type '(unsigned-byte 64) :initial-element 0)
          "each module's image: the hull of its pieces")
        (defparameter %s-mod-hi (make-array ,modules :element-type '(unsigned-byte 64) :initial-element 0))
        (defparameter %s-mod-code-lo (make-array ,modules :element-type '(unsigned-byte 64) :initial-element 0))
        (defparameter %s-mod-code-hi (make-array ,modules :element-type '(unsigned-byte 64) :initial-element 0))
        (defparameter %s-npiece 0 "loaded ranges")
        (defparameter %s-piece-lo (make-array ,pieces :element-type '(unsigned-byte 64) :initial-element 0))
        (defparameter %s-piece-hi (make-array ,pieces :element-type '(unsigned-byte 64) :initial-element 0))
        (defparameter %s-piece-mod (make-array ,pieces :element-type '(unsigned-byte 32) :initial-element 0))
        (defparameter %s-piece-vt (make-array ,pieces :element-type '(unsigned-byte 8) :initial-element 0)
          "1: its module's vtables are looked for in it by shape when the module names none")
        (defparameter %s-nsym 0 "vtable symbols kept")
        (defparameter %s-sym-lo (make-array ,symbols :element-type '(unsigned-byte 64) :initial-element 0))
        (defparameter %s-sym-hi (make-array ,symbols :element-type '(unsigned-byte 64) :initial-element 0))
        (defparameter %s-sym-name (make-array ,symbols :element-type '(unsigned-byte 64) :initial-element 0)
          "where its name is, read until the check")
        (defparameter %s-sym-mod (make-array ,symbols :element-type '(unsigned-byte 32) :initial-element 0))
        (defparameter %s-sym-kind (make-array ,symbols :element-type '(unsigned-byte 8) :initial-element 0)
          "1 2 3 a type_info class's vtable (__class, __si, __vmi), 4 another class's")
        (defparameter %s-sym-state (make-array ,symbols :element-type '(unsigned-byte 8) :initial-element 0)
          "0 not checked, 1 accepted, 2 refused: it leaves the image, 3 refused: it overlaps %S-SYM-OTHER's,
           4 an alias of %S-SYM-OTHER, 5 refused: smaller than a vtable's header")
        (defparameter %s-sym-other (make-array ,symbols :element-type '(unsigned-byte 32) :initial-element 0))
        (defparameter %s-order (make-array ,symbols :element-type '(unsigned-byte 32) :initial-element 0)
          "the symbols in the image checked, by address")
        (defparameter %s-nsorted 0)
        (defparameter %s-tiv (make-array 4 :element-type '(unsigned-byte 32) :initial-element #xFFFFFFFF)
          "the symbol of each type_info class's vtable the reader takes, #xFFFFFFFF none")
        (defparameter %s-accepted 0) (defparameter %s-refused 0) (defparameter %s-aliases 0)
        (defparameter %s-overflow 0 "symbols past the table, refused")

        (defun %s-reset ()
          (setq %s-nmod 0 %s-npiece 0 %s-nsym 0 %s-nsorted 0 %s-accepted 0 %s-refused 0 %s-aliases 0 %s-overflow 0)
          (dotimes (k 4) (setf (aref %s-tiv k) #xFFFFFFFF))
          nil)

        (defun %s-say-name (a)
          "write the name at A (BYTE's), 256 bytes at most, staged and then written"
          (declare (type u64 a))
          (let ((top *stage-top*) (n 0))
            (declare (type u32 top n))
            (loop while (and (< n 256) (/= (,byte (wrap 64 (+ a n))) 0)) do (setq n (+ n 1)))
            (let ((buf (stage-alloc (max n 1))))
              (declare (type u32 buf))
              (when (/= buf 0)
                (dotimes (i n) (mem-write 8 (+ buf i) (,byte (wrap 64 (+ a i)))))
                (host-write-bytes buf n)))
            (setq *stage-top* top))
          nil)

        (defun %s-say-range (s)
          "write symbol S's name and range"
          (declare (type u32 s))
          (%s-say-name (aref %s-sym-name s))
          (say-on 1 " [" (hex (aref %s-sym-lo s) ,digits) ", " (hex (aref %s-sym-hi s) ,digits) ")")
          nil)

        (defun %s-module (code-lo code-hi)
          "a module of the program (header) -> its number, #xFFFFFFFF when the table is full"
          (declare (type u64 code-lo code-hi))
          (if (>= %s-nmod ,modules)
              (progn (say 1 "rtti: a module past the " (udec ,modules) " the table holds: its vtables are not read")
                     #xFFFFFFFF)
              (let ((m %s-nmod))
                (declare (type u32 m))
                (setf (aref %s-mod-lo m) #xFFFFFFFFFFFFFFFF (aref %s-mod-hi m) 0
                      (aref %s-mod-code-lo m) code-lo (aref %s-mod-code-hi m) code-hi)
                (setq %s-nmod (+ m 1))
                m)))

        (defun %s-piece (m lo hi vt)
          "[LO, HI) loaded for module M, VT 1 where its vtables are looked for by shape -> 1, 0 when the table is
           full"
          (declare (type u32 m) (type u64 lo hi) (type u8 vt))
          (cond ((>= m %s-nmod) 0)
                ((>= %s-npiece ,pieces)
                 (say 1 "rtti: a loaded range past the " (udec ,pieces) " the table holds: [" (hex lo ,digits) ", "
                      (hex hi ,digits) ") is not the image")
                 0)
                (t (setf (aref %s-piece-lo %s-npiece) lo (aref %s-piece-hi %s-npiece) hi
                         (aref %s-piece-mod %s-npiece) m (aref %s-piece-vt %s-npiece) vt
                         (aref %s-mod-lo m) (min (aref %s-mod-lo m) lo) (aref %s-mod-hi m) (max (aref %s-mod-hi m) hi))
                   (setq %s-npiece (+ %s-npiece 1))
                   1)))

        (defun %s-kind (name)
          "0 when the name at NAME names no vtable, 1 2 3 a type_info class's (__class, __si, __vmi), 4 another
           class's"
          (declare (type u64 name))
          (cond ,@(loop for e in tiv
                        collect `(,(rttisym-name-test 'name byte (second e) :nul)
                                  ,(ecase (first e) (:class 1) (:si 2) (:vmi 3))))
                (,(rttisym-name-test 'name byte vt-prefix :prefix) 4)
                (t 0)))

        (defun %s-symbol (m name value size)
          "the symbol at NAME of module M, VALUE its address and SIZE its size -> its kind (header)"
          (declare (type u32 m) (type u64 name value size))
          (let ((k (%s-kind name)))
            (declare (type u8 k))
            (cond ((or (= k 0) (>= m %s-nmod)) 0)
                  ((>= %s-nsym ,symbols)
                   (say-on 1 "rtti: ") (%s-say-name name)
                   (say 1 " is past the " (udec ,symbols) " vtable symbols the table holds: refused")
                   (setq %s-overflow (+ %s-overflow 1))
                   0)
                  (t (let ((s %s-nsym))
                       (declare (type u32 s))
                       (setf (aref %s-sym-lo s) value (aref %s-sym-hi s) (wrap 64 (+ value size))
                             (aref %s-sym-name s) name (aref %s-sym-mod s) m (aref %s-sym-kind s) k
                             (aref %s-sym-state s) 0 (aref %s-sym-other s) s)
                       (setq %s-nsym (+ s 1))
                       k)))))

        (defun %s-inside (s)
          "1 when symbol S's range lies in one piece of its module"
          (declare (type u32 s))
          (let ((ok 0) (lo (aref %s-sym-lo s)) (hi (aref %s-sym-hi s)))
            (declare (type u8 ok) (type u64 lo hi))
            (when (< lo hi)
              (dotimes (p %s-npiece)
                (when (and (= (aref %s-piece-mod p) (aref %s-sym-mod s))
                           (<= (aref %s-piece-lo p) lo) (<= hi (aref %s-piece-hi p)))
                  (setq ok 1))))
            ok))

        (defun %s-before (a b)
          "1 when symbol A's range sorts before B's: its start, then its end"
          (declare (type u32 a b))
          (if (or (< (aref %s-sym-lo a) (aref %s-sym-lo b))
                  (and (= (aref %s-sym-lo a) (aref %s-sym-lo b)) (< (aref %s-sym-hi a) (aref %s-sym-hi b))))
              1 0))

        (defun %s-sift (start end)
          "the heap %S-ORDER[0, END) with the entry at START moved down to its place"
          (declare (type u32 start end))
          (let ((root start) (done 0))
            (declare (type u32 root) (type u8 done))
            (loop while (and (= done 0) (< (+ (* 2 root) 1) end))
                  do (let ((child (+ (* 2 root) 1)) (big root))
                       (declare (type u32 child big))
                       (when (= (%s-before (aref %s-order big) (aref %s-order child)) 1) (setq big child))
                       (when (and (< (+ child 1) end)
                                  (= (%s-before (aref %s-order big) (aref %s-order (+ child 1))) 1))
                         (setq big (+ child 1)))
                       (if (= big root)
                           (setq done 1)
                           (let ((x (aref %s-order root)))
                             (declare (type u32 x))
                             (setf (aref %s-order root) (aref %s-order big) (aref %s-order big) x)
                             (setq root big))))))
          nil)

        (defun %s-sort ()
          "%S-ORDER[0, %S-NSORTED) by address (a heap sort)"
          (let ((n %s-nsorted))
            (declare (type u32 n))
            (when (> n 1)
              (let ((i (floor n 2)))
                (declare (type u32 i))
                (loop while (> i 0) do (setq i (- i 1)) (%s-sift i n)))
              (let ((e n))
                (declare (type u32 e))
                (loop while (> e 1)
                      do (setq e (- e 1))
                         (let ((x (aref %s-order 0)))
                           (declare (type u32 x))
                           (setf (aref %s-order 0) (aref %s-order e) (aref %s-order e) x))
                         (%s-sift 0 e)))))
          nil)

        (defun %s-refuse (s other)
          "symbol S refused: its range overlaps OTHER's"
          (declare (type u32 s other))
          (unless (= (aref %s-sym-state s) 3)
            (setf (aref %s-sym-state s) 3 (aref %s-sym-other s) other))
          nil)

        (defun %s-check ()
          "every symbol kept checked (header) -> how many refused"
          ;; too small, or outside the image
          (setq %s-nsorted 0 %s-accepted 0 %s-refused %s-overflow %s-aliases 0)
          (dotimes (k 4) (setf (aref %s-tiv k) #xFFFFFFFF))
          (dotimes (s %s-nsym)
            (when (= (aref %s-sym-state s) 0)
              (cond ((< (wrap 64 (- (aref %s-sym-hi s) (aref %s-sym-lo s))) ,header)
                     (setf (aref %s-sym-state s) 5))
                    ((= (%s-inside s) 0) (setf (aref %s-sym-state s) 2))
                    (t (setf (aref %s-order %s-nsorted) s) (setq %s-nsorted (+ %s-nsorted 1))))))
          (%s-sort)
          ;; overlaps: each range against every earlier one that ends past its start (only when the furthest end
          ;; so far does), so each overlapping pair is seen once, from its later range
          (let ((far 0))
            (declare (type u64 far))
            (dotimes (j %s-nsorted)
              (let ((s (aref %s-order j)))
                (declare (type u32 s))
                (when (and (> j 0) (< (aref %s-sym-lo s) far))
                  (let ((k j) (alias #xFFFFFFFF))
                    (declare (type u32 k alias))
                    (loop while (> k 0)
                          do (setq k (- k 1))
                             (let ((o (aref %s-order k)))
                               (declare (type u32 o))
                               (when (> (aref %s-sym-hi o) (aref %s-sym-lo s))
                                 (if (and (= (aref %s-sym-lo o) (aref %s-sym-lo s))
                                          (= (aref %s-sym-hi o) (aref %s-sym-hi s)))
                                     (when (= alias #xFFFFFFFF) (setq alias o))
                                     (progn (%s-refuse o s) (%s-refuse s o))))))
                    ;; the same range as an earlier one and no other: one vtable, two names
                    (when (and (/= (aref %s-sym-state s) 3) (/= alias #xFFFFFFFF))
                      (if (= (aref %s-sym-state alias) 3)
                          (%s-refuse s (aref %s-sym-other alias))
                          (setf (aref %s-sym-state s) 4 (aref %s-sym-other s) alias)))))
                (setq far (max far (aref %s-sym-hi s))))))
          ;; an alias of a range refused since
          (dotimes (j %s-nsorted)
            (let ((s (aref %s-order j)))
              (declare (type u32 s))
              (when (and (= (aref %s-sym-state s) 4) (= (aref %s-sym-state (aref %s-sym-other s)) 3))
                (%s-refuse s (aref %s-sym-other (aref %s-sym-other s))))))
          ;; the rest accepted; the type_info classes' vtables, the first of each kind
          (dotimes (j %s-nsorted)
            (let ((s (aref %s-order j)))
              (declare (type u32 s))
              (when (= (aref %s-sym-state s) 0)
                (setf (aref %s-sym-state s) 1)
                (setq %s-accepted (+ %s-accepted 1))
                (let ((k (aref %s-sym-kind s)))
                  (declare (type u8 k))
                  (when (< k 4)
                    (if (= (aref %s-tiv k) #xFFFFFFFF)
                        (setf (aref %s-tiv k) s)
                        (progn (say-on 1 "rtti: ") (%s-say-range s)
                               (say-on 1 " is a second vtable of a type_info class; the reader takes one, ")
                               (%s-say-range (aref %s-tiv k))
                               (say 1 ": the type_infos whose vptr is the second's are not read"))))))))
          ;; what was refused, by name
          (dotimes (s %s-nsym)
            (let ((st (aref %s-sym-state s)))
              (declare (type u8 st))
              (cond ((= st 4)
                     (setq %s-aliases (+ %s-aliases 1))
                     (when (>= *fmt-verbose* 2)
                       (say-on 2 "rtti: ") (%s-say-range s) (say-on 2 " is an alias of ")
                       (%s-say-name (aref %s-sym-name (aref %s-sym-other s))) (say 2 "")))
                    ((> st 1)
                     (setq %s-refused (+ %s-refused 1))
                     (when (>= *fmt-verbose* 1)
                       (say-on 1 "rtti: ") (%s-say-range s)
                       (cond ((= st 2) (say 1 " leaves the module's image: refused"))
                             ((= st 5) (say 1 " is smaller than a vtable's header (" (udec ,header) " bytes): refused"))
                             (t (say-on 1 " overlaps ") (%s-say-range (aref %s-sym-other s))
                                (say 1 ": refused"))))))))
          %s-refused)

        (defun %s-feed ()
          "the reader fed from the modules and the symbols checked (header) -> its vtables"
          (%r-reset)
          ,@(when itanium
              (loop for k from 1 to 3
                    collect `(unless (= (aref %s-tiv ,k) #xFFFFFFFF)
                               (%r-set-typeinfo-vtable ,k (aref %s-sym-lo (aref %s-tiv ,k))))))
          (let ((all-lo #xFFFFFFFFFFFFFFFF) (all-hi 0) (ro-lo #xFFFFFFFFFFFFFFFF) (ro-hi 0)
                (code-lo #xFFFFFFFFFFFFFFFF) (code-hi 0))
            (declare (type u64 all-lo all-hi ro-lo ro-hi code-lo code-hi))
            ;; the program's image and code: the modules' hulls
            (dotimes (m %s-nmod)
              (when (< (aref %s-mod-lo m) (aref %s-mod-hi m))
                (setq all-lo (min all-lo (aref %s-mod-lo m)) all-hi (max all-hi (aref %s-mod-hi m))))
              (when (< (aref %s-mod-code-lo m) (aref %s-mod-code-hi m))
                (setq code-lo (min code-lo (aref %s-mod-code-lo m)) code-hi (max code-hi (aref %s-mod-code-hi m)))))
            (dotimes (m %s-nmod)
              (let ((named 0) (lo (aref %s-mod-lo m)) (hi (aref %s-mod-hi m))
                    (clo (aref %s-mod-code-lo m)) (chi (aref %s-mod-code-hi m)))
                (declare (type u32 named) (type u64 lo hi clo chi))
                ;; whether it names a vtable, accepted or refused
                (dotimes (s %s-nsym) (when (= (aref %s-sym-mod s) m) (setq named (+ named 1))))
                ;; each group its symbols name: its range the reader's read-only data; a slot there may give
                ;; another module's function (an import), so the code is the program's
                (dotimes (j %s-nsorted)
                  (let ((s (aref %s-order j)))
                    (declare (type u32 s))
                    (when (and (= (aref %s-sym-mod s) m) (= (aref %s-sym-state s) 1))
                      (%r-ranges lo hi (aref %s-sym-lo s) (aref %s-sym-hi s) (min code-lo code-hi) code-hi)
                      (%r-add-vtable-symbol (aref %s-sym-lo s))
                      (%r-scan)
                      (setq ro-lo (min ro-lo (aref %s-sym-lo s)) ro-hi (max ro-hi (aref %s-sym-hi s))))))
                ;; a module that names no vtable (none refused either): its vtables by their shape, in each piece
                ;; where they may be, each slot giving the module's own code
                (when (= named 0)
                  (dotimes (p %s-npiece)
                    (when (and (= (aref %s-piece-mod p) m) (= (aref %s-piece-vt p) 1)
                               (< (aref %s-piece-lo p) (aref %s-piece-hi p)))
                      (%r-ranges lo hi (aref %s-piece-lo p) (aref %s-piece-hi p) clo chi)
                      (%r-learn)
                      (%r-scan)
                      (setq ro-lo (min ro-lo (aref %s-piece-lo p)) ro-hi (max ro-hi (aref %s-piece-hi p))))))))
            ;; the classes' bases, whichever module their type_infos are in
            (when (< all-lo all-hi)
              (%r-ranges all-lo all-hi (min ro-lo ro-hi) ro-hi (min code-lo code-hi) code-hi)
              (%r-finish)))
          ;; what the reader's tables could not hold
          (when (> (+ (aref %r-refused 0) (aref %r-refused 1) (aref %r-refused 2)) 0)
            (say 1 "rtti: the reader's tables are full, additions refused: " (udec (aref %r-refused 0))
                 " vtables (it holds " (udec %r-max-vtables) "), " (udec (aref %r-refused 1)) " classes ("
                 (udec %r-max-classes) "), " (udec (aref %r-refused 2)) " bases (" (udec %r-max-bases) ")"))
          %r-nvt))
     prefix rtti)))
