;; The RTTI reader fed by Horizon's loader (src/os/horizon/loader/rtti.lisp, src/lib/rttisym.lisp) on
;; an ExeFS made from tests/os/horizon's assembly (mkfix.cmake): the test rtld, a main whose vtables
;; are exported with their sizes (rtti_main.s) and an sdk that exports the type_info classes' vtables
;; (rtti_sdk.s). Every pointer of the C++ data is a relocation by symbol, which the program's rtld
;; applies: the loader relocates the modules as rtld will to read them, and puts every word back.
;; Each vtable symbol's range is found or refused by name; the words are the file's until the rtld
;; runs, and then the ones the reader read. Only computed values are printed, no path.
(in-package :os.horizon)

(defvar *fails* 0)

(defun want (what got expected)
  (format t "~48A ~16,'0X~:[  WRONG, want ~16,'0X~;~]~%" what got (= got expected) expected)
  (unless (= got expected) (incf *fails*)))

(defun stage-string (s)
  (let ((p (stage-alloc (length s))))
    (dotimes (i (length s)) (mem-write 8 (+ p i) (char-code (char s i))))
    (values p (length s))))

(defun fix (name)
  (let ((path (concatenate 'string *fix-dir* "/" name)))
    (ref-host-file-slurp path)
    path))

(defun rt-sym (name)
  "the address of the global symbol NAME, as rtld binds it"
  (let ((at #x5000000000))
    (dotimes (i (length name)) (ww8 (+ at i) (char-code (char name i))))
    (ww8 (+ at (length name)) 0)
    (symbol-find at)))

(defun rt-vt (name) "the vtable whose address point is the group NAME's" (nx-rtti-vtable-of (+ 16 (rt-sym name))))
(defun rt-cls (name) (nx-rtti-class-by-hash (rtti-name-hash name)))

;;; ---- loaded: the reader fed, the words put back -------------------------------------------------
(stage-reset)
(fix "exefs_rtti/main.npdm") (fix "exefs_rtti/rtld") (fix "exefs_rtti/main") (fix "exefs_rtti/sdk")
;; at level 2 the counts are said too
(setq *fmt-verbose* 2)
(multiple-value-bind (p n) (stage-string (concatenate 'string *fix-dir* "/exefs_rtti"))
  (want "load the ExeFS" (program-load-exefs p n) fmt-ok))
(setq *fmt-verbose* 1)
(want "modules: rtld, main, sdk" *mod-count* 3)
(want "entry: rtld (the program relocates itself)" *program-entry* +code-base+)
(want "vtable symbols kept" nx-vtsym-nsym 8)
(want "  accepted: 3 of the sdk's, Base, Derived" nx-vtsym-accepted 5)
(want "  refused: Extra, Overlap, Straddle" nx-vtsym-refused 3)
(want "type_info class __class: the sdk's export + 16" (aref nx-rtti-tiv 1)
      (+ 16 (rt-sym "_ZTVN10__cxxabiv117__class_type_infoE")))
(want "type_info class __si" (aref nx-rtti-tiv 2) (+ 16 (rt-sym "_ZTVN10__cxxabiv120__si_class_type_infoE")))
(want "type_info class __vmi" (aref nx-rtti-tiv 3) (+ 16 (rt-sym "_ZTVN10__cxxabiv121__vmi_class_type_infoE")))
(want "vtables" nx-rtti-nvt 5)
(want "classes" nx-rtti-ncls 2)
(want "Base's vtable: its class Base" (aref nx-rtti-vt-class (rt-vt "_ZTV4Base")) (rt-cls "4Base"))
(want "  3 slots, the third the sdk's ext_virtual" (aref nx-rtti-vt-nslots (rt-vt "_ZTV4Base")) 3)
(want "Derived's vtable: its class Derived" (aref nx-rtti-vt-class (rt-vt "_ZTV7Derived")) (rt-cls "7Derived"))
(want "  4 slots" (aref nx-rtti-vt-nslots (rt-vt "_ZTV7Derived")) 4)
(want "Derived's base: Base" (aref nx-rtti-base-cls (aref nx-rtti-cls-base0 (rt-cls "7Derived"))) (rt-cls "4Base"))
(want "Base derived from once" (aref nx-rtti-cls-derived (rt-cls "4Base")) 1)
(want "the sdk's type_info classes' vtables, of no class"
      (count #xFFFFFFFF (mapcar (lambda (s) (aref nx-rtti-vt-class (rt-vt s)))
                                '("_ZTVN10__cxxabiv117__class_type_infoE" "_ZTVN10__cxxabiv120__si_class_type_infoE"
                                  "_ZTVN10__cxxabiv121__vmi_class_type_infoE")))
      3)
(want "Extra's vtable: refused with its overlap, not read" (rt-vt "_ZTV5Extra") #xFFFFFFFF)
;; RELA: the file holds 0 where a relocation by symbol writes; the loader put back what it wrote
(want "Base's type_info word before the run: the file's" (wr64 (+ 8 (rt-sym "_ZTV4Base"))) 0)
(want "Base's third slot before the run: the file's" (wr64 (+ 32 (rt-sym "_ZTV4Base"))) 0)
(want "Base's type_info's vptr before the run: the file's" (wr64 (rt-sym "_ZTI4Base")) 0)

;;; ---- run: the rtld relocates, and the words are the ones the reader read -------------------------
(let ((cpu (make-a64)))
  (setf (a64-pc cpu) *program-entry* (aref (a64-x cpu) 31) #x4000000000)
  (a64-run cpu 0 100000)
  (want "stopped at svc" (a64-exc cpu) +exc-syscall+)
  (want "  svc #0x7" (ldb (byte 16 5) (wr32 (a64-pc cpu))) 7))
(want "Base's type_info word: Base's type_info" (wr64 (+ 8 (rt-sym "_ZTV4Base")))
      (aref nx-rtti-cls-ti (rt-cls "4Base")))
(want "Base's third slot: ext_virtual" (wr64 (+ 32 (rt-sym "_ZTV4Base"))) (rt-sym "ext_virtual"))
(want "Derived's vptr proven, slot 3: direct" (nx-rtti-devirt 1 (+ 16 (rt-sym "_ZTV7Derived")) 24) 1)
(want "  to derived_f3" nx-rtti-target (rt-sym "derived_f3"))
(want "Derived's vptr seen, slot 1: guarded" (nx-rtti-devirt 2 (+ 16 (rt-sym "_ZTV7Derived")) 8) 2)
(want "  to base_f1" nx-rtti-target (rt-sym "base_f1"))
(want "  why: a leaf class" nx-rtti-why 2)

(format t "~:[FAIL~;PASS~]~%" (= *fails* 0))
