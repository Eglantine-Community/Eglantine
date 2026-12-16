;; the RTTI reader fed by the loader (src/sys/ps3/loader/rtti.lisp, src/lib/rttisym.lisp): a plain
;; executable whose static symbol table names its vtables, each declared range found or refused by name
;; (one too small, two that leave the image, two that overlap, an alias), then the same executable with
;; no symbol table (its vtables by shape) and with one that lies outside the file
(in-package :sys.ps3.loader)

;;; ---- the executable --------------------------------------------------------------------------
;;; file 0x000 ehdr, 0x040 two program headers, 0x100 text (vaddr 0x10000, 0x100 bytes: 16 functions
;;; of 16 bytes), 0x200 data (vaddr 0x20000, 0x300 bytes in the file, 0x1000 in memory),
;;; 0x800 .symtab, 0xC00 .strtab, 0xE00 three section headers. The data, as ppc64-elf lays it
;;; ([ITANIUMCXX] 2.5.2, 2.9.4; 4-byte pointers, a slot the address of an OPD):
;;;   0x20000 the OPDs of the 16 functions {entry, TOC 0x28000}
;;;   0x20080 the type_infos: Base (__class), Derived : Base (__si), Other (__class),
;;;           Mix : Base, Other (__vmi), Extra (__class)
;;;   0x20100 their names
;;;   0x20180 the vtables of the type_info classes __class, __si, __vmi (no RTTI of their own)
;;;   0x20200 the vtable groups of Base, Derived, Other, Mix (a secondary vtable for Other in Mix,
;;;           offset to top -4) and Extra

(defconstant +rt-elf+ #x52000000)
(defparameter *rt-ti* '(("4Base" #x20080 1) ("7Derived" #x20088 2) ("5Other" #x20094 1) ("3Mix" #x2009C 3)
                        ("5Extra" #x200C0 1)))
(defparameter *rt-names* '(("4Base" . #x20100) ("7Derived" . #x20110) ("5Other" . #x20120) ("3Mix" . #x20130)
                           ("5Extra" . #x20140)))
(defun rt-ti (name) (second (assoc name *rt-ti* :test #'string=)))
(defun rt-opd (k) (+ #x20000 (* 8 k)))
(defun rt-fn (k) (+ #x10000 (* 16 k)))
(defun rt-tiv (kind) (+ #x20180 (* 16 (1- kind))))

;; each group: (symbol address (offset-to-top type_info slot...) ...)
(defparameter *rt-groups*
  `(("_ZTV4Base" #x20200 (0 ,(rt-ti "4Base") 0 1 2))
    ("_ZTV7Derived" #x20220 (0 ,(rt-ti "7Derived") 3 1 4))
    ("_ZTV5Other" #x20240 (0 ,(rt-ti "5Other") 5))
    ("_ZTV3Mix" #x20260 (0 ,(rt-ti "3Mix") 6 1 2 7) (,(- #x100000000 4) ,(rt-ti "3Mix") 8))
    ("_ZTV5Extra" #x202A0 (0 ,(rt-ti "5Extra") 9 10))))

(defun rt-group-size (g) (loop for v in (cddr g) sum (* 4 (length v))))

;; the symbols: (name value size shndx info); shndx 2 the data's section in this file
(defparameter *rt-syms*
  (append
   (list (list "_ZTVN10__cxxabiv117__class_type_infoE" (rt-tiv 1) 16 2 #x11)
         (list "_ZTVN10__cxxabiv120__si_class_type_infoE" (rt-tiv 2) 16 2 #x11)
         (list "_ZTVN10__cxxabiv121__vmi_class_type_infoE" (rt-tiv 3) 16 2 #x11))
   (loop for g in *rt-groups* collect (list (first g) (second g) (rt-group-size g) 2 #x11))
   '(("_ZTV7Overlap" #x202A8 16 2 #x11)       ; into Extra's group: both refused
     ("_ZTV5Alias" #x20240 12 2 #x11)         ; Other's range: one vtable, two names
     ("_ZTV5Outer" #x30000 16 2 #x11)         ; past the image
     ("_ZTV8Straddle" #x20FF8 16 2 #x11)      ; across the data segment's end
     ("_ZTV4Tiny" #x202C0 4 2 #x11)           ; smaller than offset to top and type_info
     ("_ZTI4Base" #x20080 8 2 #x11)           ; a type_info: no vtable
     ("main" #x10000 16 1 #x12)               ; a function
     ("_ZTV7Import" 0 0 0 #x11)               ; undefined: another module's
     ("_ZTV9Absolute" #x20200 20 #xFFF1 #x11)))) ; SHN_ABS: in no section of the file

(defun make-rtti-elf (ea &key (symtab t))
  "the test executable at EA -> its size; SYMTAB nil: no section header"
  (loop for i below #xEC0 do (w8 (+ ea i) 0))
  (w32 ea #x7F454C46) (w8 (+ ea 4) 2) (w8 (+ ea 5) 2) (w8 (+ ea 6) 1) (w8 (+ ea 7) #x66)
  (w16 (+ ea 16) 2) (w16 (+ ea 18) 21) (w32 (+ ea 20) 1) (w64 (+ ea 24) #x20000)
  (w64 (+ ea 32) #x40) (w64 (+ ea 40) (if symtab #xE00 0)) (w16 (+ ea 52) #x40) (w16 (+ ea 54) #x38)
  (w16 (+ ea 56) 2) (w16 (+ ea 58) #x40) (w16 (+ ea 60) (if symtab 3 0)) (w16 (+ ea 62) 0)
  (put-phdr (+ ea #x40) 1 5 #x100 #x10000 #x100 #x100)
  (put-phdr (+ ea #x78) 1 6 #x200 #x20000 #x300 #x1000)
  ;; text: each function a blr
  (dotimes (k 64) (w32 (+ ea #x100 (* 4 k)) #x4E800020))
  (flet ((d (va) (+ ea #x200 (- va #x20000))))
    (dotimes (k 16) (w32 (d (rt-opd k)) (rt-fn k)) (w32 (+ (d (rt-opd k)) 4) #x28000))
    (dolist (n *rt-names*) (poke-string (d (cdr n)) (car n)))
    ;; type_infos [ITANIUMCXX] 2.9.4: vptr (a type_info class's vtable's address point), name, then __si's base,
    ;; __vmi's flags, count and (base, offset flags) pairs
    (dolist (ti *rt-ti*)
      (let ((a (d (second ti))))
        (w32 a (+ 8 (rt-tiv (third ti)))) (w32 (+ a 4) (cdr (assoc (first ti) *rt-names* :test #'string=)))))
    (w32 (+ (d (rt-ti "7Derived")) 8) (rt-ti "4Base"))
    (let ((m (d (rt-ti "3Mix"))))
      (w32 (+ m 8) 0) (w32 (+ m 12) 2)
      (w32 (+ m 16) (rt-ti "4Base")) (w32 (+ m 20) 2)
      (w32 (+ m 24) (rt-ti "5Other")) (w32 (+ m 28) (logior (ash 4 8) 2)))
    ;; the type_info classes' vtables: no type_info of their own, two slots
    (loop for kind from 1 to 3 for a = (d (rt-tiv kind))
          do (w32 a 0) (w32 (+ a 4) 0) (w32 (+ a 8) (rt-opd 13)) (w32 (+ a 12) (rt-opd 14)))
    ;; the classes' vtable groups: offset to top, type_info, the slots' OPDs
    (dolist (g *rt-groups*)
      (let ((a (d (second g))))
        (dolist (v (cddr g))
          (w32 a (first v)) (w32 (+ a 4) (second v))
          (loop for k in (cddr v) for at from (+ a 8) by 4 do (w32 at (rt-opd k)))
          (setq a (+ a 8 (* 4 (length (cddr v)))))))))
  ;; .strtab and .symtab
  (let ((str (+ ea #xC00)) (at 1))
    (loop for s in *rt-syms* for i from 1
          for e = (+ ea #x800 (* 24 i))
          do (poke-string (+ str at) (first s))
             (w32 e at) (w8 (+ e 4) (fifth s)) (w16 (+ e 6) (fourth s)) (w64 (+ e 8) (second s))
             (w64 (+ e 16) (third s))
             (setq at (+ at (length (first s)) 1)))
    ;; section headers: null, .symtab (linking .strtab), .strtab
    (let ((sh (+ ea #xE00)))
      (w32 (+ sh #x40 4) 2) (w64 (+ sh #x40 24) #x800) (w64 (+ sh #x40 32) (* 24 (1+ (length *rt-syms*))))
      (w32 (+ sh #x40 40) 2) (w32 (+ sh #x40 44) 1) (w64 (+ sh #x40 56) 24)
      (w32 (+ sh #x80 4) 3) (w64 (+ sh #x80 24) #xC00) (w64 (+ sh #x80 32) at)))
  #xEC0)

(defun rt-name (hash)
  "the test's class name whose RTTI-NAME-HASH is HASH"
  (car (find hash *rt-names* :key (lambda (n) (rtti-name-hash (car n))))))

(defun rt-vtables ()
  "the reader's vtables: (address point, class's name or nil, offset to top, slot count)"
  (loop for v below ps3-rtti-nvt
        for c = (aref ps3-rtti-vt-class v)
        collect (list (aref ps3-rtti-vt-ap v)
                      (and (/= c #xFFFFFFFF) (rt-name (aref ps3-rtti-cls-hash c)))
                      (let ((x (aref ps3-rtti-vt-top v))) (if (logbitp 63 x) (- x (ash 1 64)) x))
                      (aref ps3-rtti-vt-nslots v))))

(defun rt-found (lo hi)
  "the address points of the reader's vtables in [LO, HI)"
  (sort (loop for v in (rt-vtables) when (and (>= (first v) lo) (< (first v) hi)) collect (first v)) #'<))

(defun rt-class (name) (ps3-rtti-class-by-hash (rtti-name-hash name)))
(defun rt-bases (name)
  (let ((c (rt-class name)))
    (sort (loop for j below (aref ps3-rtti-cls-nbase c)
                collect (let ((b (aref ps3-rtti-base-cls (+ (aref ps3-rtti-cls-base0 c) j))))
                          (rt-name (aref ps3-rtti-cls-hash b))))
          #'string<)))

;;; ---- with the symbols ------------------------------------------------------------------------
;; at level 2 the alias and the counts are said too
(setq *fmt-verbose* 2)
(let ((n (make-rtti-elf +rt-elf+)))
  (check "loaded" (ldr-load-elf +rt-elf+ n) ldr-ok))
(setq *fmt-verbose* 1)
(check "the static symbol table" (list *elf-symbol-count* *elf-names-size*)
       (list (1+ (length *rt-syms*)) (1+ (loop for s in *rt-syms* sum (1+ (length (first s)))))))
(check "vtable symbols kept: the defined ones whose names are vtables'" ps3-vtsym-nsym 13)
(check "accepted, refused, aliases" (list ps3-vtsym-accepted ps3-vtsym-refused ps3-vtsym-aliases) '(7 5 1))
(check "the type_info classes' vtables from their symbols"
       (list (aref ps3-rtti-tiv 1) (aref ps3-rtti-tiv 2) (aref ps3-rtti-tiv 3))
       (list (+ 8 (rt-tiv 1)) (+ 8 (rt-tiv 2)) (+ 8 (rt-tiv 3))))
;; each accepted symbol's range: its vtables (the primary at the symbol's address point, a secondary by shape)
(dolist (g *rt-groups*)
  (let ((lo (second g)) (hi (+ (second g) (rt-group-size g))))
    (check (format nil "~A [~X, ~X): its vtables" (first g) lo hi) (rt-found lo hi)
           (if (string= (first g) "_ZTV5Extra")
               nil
               (let ((a (+ lo 8)) (aps nil))
                 (dolist (v (cddr g) (nreverse aps))
                   (push a aps)
                   (setq a (+ a 8 (* 4 (length (cddr v)))))))))))
(check "Mix's secondary vtable: offset to top -4, one slot"
       (cddr (find #x20280 (rt-vtables) :key #'first)) '(-4 1))
(check "the type_info classes' vtables, of no class: two slots each"
       (loop for k from 1 to 3 collect (cdr (find (+ 8 (rt-tiv k)) (rt-vtables) :key #'first)))
       '((nil 0 2) (nil 0 2) (nil 0 2)))
(check "vtables and classes" (list ps3-rtti-nvt ps3-rtti-ncls) '(8 4))
(check "Extra refused with its overlap: no class" (rt-class "5Extra") #xFFFFFFFF)
(check "the bases" (mapcar #'rt-bases '("4Base" "7Derived" "5Other" "3Mix"))
       '(nil ("4Base") nil ("4Base" "5Other")))
(check "the derived counts"
       (mapcar (lambda (n) (aref ps3-rtti-cls-derived (rt-class n))) '("4Base" "7Derived" "5Other" "3Mix")) '(2 0 1 0))
(check "Derived's vptr proven, slot 1: direct to the entry of Base's function, its TOC"
       (list (ps3-rtti-devirt 1 #x20228 4) ps3-rtti-target ps3-rtti-toc ps3-rtti-why)
       (list 1 (rt-fn 1) #x28000 1))
(check "Derived's vptr seen, slot 2: guarded, a leaf class"
       (list (ps3-rtti-devirt 2 #x20228 8) ps3-rtti-target ps3-rtti-why) (list 2 (rt-fn 4) 2))

;;; ---- with no symbol table: the vtables by shape, in the segment that is not executable ---------
(let ((n (make-rtti-elf +rt-elf+ :symtab nil)))
  (check "loaded, no symbol table" (ldr-load-elf +rt-elf+ n) ldr-ok))
(check "no vtable symbol" (list ps3-vtsym-nsym ps3-vtsym-refused) '(0 0))
(check "the type_info classes' vtables learnt from the type_infos' shape"
       (list (aref ps3-rtti-tiv 1) (aref ps3-rtti-tiv 2) (aref ps3-rtti-tiv 3))
       (list (+ 8 (rt-tiv 1)) (+ 8 (rt-tiv 2)) (+ 8 (rt-tiv 3))))
(check "every vtable found by shape, Extra's too" (list ps3-rtti-nvt ps3-rtti-ncls) '(9 5))
(check "Extra's" (rt-found #x202A0 #x202B0) '(#x202A8))

;;; ---- a symbol table that lies outside the file: said, and the vtables by shape -------------------
(let ((n (make-rtti-elf +rt-elf+)))
  ;; the table's offset past the file's end
  (w64 (+ +rt-elf+ #xE00 #x40 24) #x10000)
  (check "loaded, the symbol table outside the file" (ldr-load-elf +rt-elf+ n) ldr-ok))
(check "no symbol read, the vtables by shape" (list ps3-vtsym-nsym ps3-rtti-nvt) '(0 9))

;;; ---- a reader and a symbol table too small: what they cannot hold is said --------------------
(define-rtti rt-small :abi ppc64-elf :read ps3-rtti-read :classes 2 :vtables 3 :bases 4 :sites 1)
(define-rtti-symbols rt-small-sym :rtti rt-small :abi ppc64-elf :byte ps3-rtti-byte :symbols 9)
(let ((n (make-rtti-elf +rt-elf+)))
  (check "loaded again, with its symbols" (ldr-load-elf +rt-elf+ n) ldr-ok)
  (check "its static symbol table" (elf-symtab +rt-elf+ n) fmt-ok))
(rt-small-sym-reset)
(let ((m (rt-small-sym-module #x10000 #x10100)))
  (rt-small-sym-piece m #x10000 #x10100 0)
  (rt-small-sym-piece m #x20000 #x21000 1)
  (dotimes (i *elf-symbol-count*)
    (let ((s (+ *elf-symbols* (* i elf64-sym-size))))
      (when (and (/= (mem-read 16 (+ s 6)) 0) (< (mem-read 16 (+ s 6)) #xFF00))
        (rt-small-sym-symbol m (+ *elf-names* (mem-read 32 s)) (mem-read 64 (+ s 8)) (mem-read 64 (+ s 16)))))))
(check "the symbols past the table's 9, refused" (list rt-small-sym-nsym rt-small-sym-overflow) '(9 4))
(check "refused: those 4, Extra and its overlap" (rt-small-sym-check) 6)
(rt-small-sym-feed)
(check "the reader holds its capacities" (list rt-small-nvt rt-small-ncls) '(3 2))
(check "and counts what it refused" (list (> (aref rt-small-refused 0) 0) (> (aref rt-small-refused 1) 0)) '(t t))
