;;;; link.lisp - linking Orbis modules: exports by NID, relocations, imports bound to modules or the HLE.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Every loaded module's exported symbols go into one table, keyed by their
;;;; library (the hash of its name, nid.lisp) and NID (module-exports). A
;;;; module's relocations (module-relocate) are the x86-64 psABI's [X8664ABI]
;;;; R_X86_64_64 (S + A), GLOB_DAT and JUMP_SLOT (S), RELATIVE (B + A) and the
;;;; TLS ones, DTPMOD64 (the module's TLS id), DTPOFF64 (S + A within its
;;;; block), TPOFF64 (S + A from the thread pointer, static TLS), with S
;;;; resolved as the console's linker does (shadPS4's src/core/linker.cpp,
;;;; Relocate and Resolve [SHADPS4]): a local symbol is the module's own; a
;;;; global or weak one is its "NID#L#M" name: an export of a loaded module
;;;; (LLE) for that library and NID, else an HLE function (hle.lisp, by NID),
;;;; else an unknown import, bound to a thunk that reports it when called.
;;;; HLE and unknown thunks are addresses in +THUNK-BASE+'s range that no
;;;; code is ever fetched from: the run loop calls the HLE when the pc gets
;;;; there (src/sys/ps4).

(in-package :os.orbis)

(defconstant +exp-slots+ 65536)
(defconstant +unk-max+ 4096)
(defconstant +unk-thunks+ #x80000)          ; unknown imports' thunks: +thunk-base+ + this + 16 j

(declaim (type (simple-array u64 (65536)) *exp-nid* *exp-lib* *exp-addr*)
         (type (simple-array u64 (4096)) *unk-nid* *unk-lib* *unk-name* *unk-calls*)
         (type (simple-array u32 (4096)) *unk-module*)
         (type u32 *exp-count* *unk-count* *link-lle* *link-hle* *link-unknown*)
         (type u64 *tls-static-size* *tls-static-align*))
(defparameter *exp-nid* (make-array 65536 :element-type 'u64 :initial-element 0))
(defparameter *exp-lib* (make-array 65536 :element-type 'u64 :initial-element 0))
(defparameter *exp-addr* (make-array 65536 :element-type 'u64 :initial-element 0))
(defparameter *exp-count* 0)
(defparameter *unk-nid* (make-array 4096 :element-type 'u64 :initial-element 0))
(defparameter *unk-lib* (make-array 4096 :element-type 'u64 :initial-element 0))
(defparameter *unk-name* (make-array 4096 :element-type 'u64 :initial-element 0))
(defparameter *unk-calls* (make-array 4096 :element-type 'u64 :initial-element 0))
(defparameter *unk-module* (make-array 4096 :element-type 'u32 :initial-element 0))
(defparameter *unk-count* 0)
(defparameter *link-lle* 0)       ; imports bound to a loaded module, to the HLE, to nothing
(defparameter *link-hle* 0)
(defparameter *link-unknown* 0)
(defparameter *tls-static-size* 0)
(defparameter *tls-static-align* 16)

;; the HLE's side (hle.lisp's DEFINE-ORBIS-DISPATCH defines them again)
(declaim (notinline hle-resolve hle-todo-p))
(defun hle-resolve (lib nid)
  "the index of the HLE function of library LIB (a name hash) with NID, or -1"
  (declare (type u64 lib nid) (ignorable lib nid))
  (let ((r -1)) (declare (type (signed-byte 32) r)) r))
(defun hle-todo-p (index)
  "is HLE function INDEX one known to have no body (defhle-todo)"
  (declare (type u32 index) (ignorable index))
  nil)
(declaim (notinline hle-object-addr hle-objects-reset))
(defun hle-object-addr (index)
  "the address of HLE data object INDEX (defhle-object), made on first use; 0 when INDEX is a function"
  (declare (type u32 index) (ignorable index))
  0)
(defun hle-objects-reset () "forget the HLE data objects' addresses (a new boot)" nil)

(defun link-reset ()
  (dotimes (i +exp-slots+) (setf (aref *exp-nid* i) 0 (aref *exp-lib* i) 0 (aref *exp-addr* i) 0))
  (setq *exp-count* 0 *unk-count* 0 *link-lle* 0 *link-hle* 0 *link-unknown* 0
        *tls-static-size* 0 *tls-static-align* 16)
  (hle-objects-reset))

(defun exp-slot (lib nid)
  (declare (type u64 lib nid))
  (wrap 16 (logxor nid (ash nid -16) (ash lib -7))))

(defun export-add (lib nid addr)
  (declare (type u64 lib nid addr))
  (let ((i (exp-slot lib nid)))
    (declare (type u32 i))
    (loop while (and (/= (aref *exp-addr* i) 0)
                     (not (and (= (aref *exp-nid* i) nid) (= (aref *exp-lib* i) lib))))
          do (setq i (wrap 16 (+ i 1))))
    (when (and (= (aref *exp-addr* i) 0) (< *exp-count* (- +exp-slots+ 1)))
      (setf (aref *exp-nid* i) nid (aref *exp-lib* i) lib (aref *exp-addr* i) addr)
      (setq *exp-count* (+ *exp-count* 1)))))

(defun export-find (lib nid)
  "the address a loaded module exports for library LIB's NID, or 0"
  (declare (type u64 lib nid))
  (let ((i (exp-slot lib nid)) (r 0))
    (declare (type u32 i) (type u64 r))
    (loop while (and (/= (aref *exp-addr* i) 0) (= r 0))
          do (when (and (= (aref *exp-nid* i) nid) (= (aref *exp-lib* i) lib))
               (setq r (aref *exp-addr* i)))
             (setq i (wrap 16 (+ i 1))))
    r))

;;; ---- symbols ------------------------------------------------------------------------------

(define-guest-struct oelf-sym (:order :le)
  (name u32) (info u8) (other u8) (shndx u16) (value u64) (size u64))

(define-guest-struct oelf-rela (:order :le)
  (offset u64) (info u64) (addend u64))

(declaim (type u64 *sym-nid*) (type (signed-byte 32) *sym-lib*))
(defparameter *sym-nid* 0)     ; what sym-parse read
(defparameter *sym-lib* -1)    ; the library's row in module.lisp's table, -1 when none

(defun sym-parse (m ea)
  "read the symbol name \"NID#L#M\" at EA of module M -> T when it has that form"
  (declare (type u32 m) (type u64 ea))
  (if (or (/= (cstr-len (wrap 32 ea) 11) 11) (/= (mem-read 8 (+ ea 11)) 35))
      nil
      (let ((n 0))
        (declare (type u32 n))
        (loop while (and (< n 4) (/= (mem-read 8 (+ ea 12 n)) 35) (/= (mem-read 8 (+ ea 12 n)) 0))
              do (setq n (+ n 1)))
        (setq *sym-nid* (nid-decode ea)
              *sym-lib* (if (or (= n 0) (> n 3)) -1 (lib-find m (id-decode (+ ea 12) n) lib-import)))
        (>= *sym-lib* 0))))

(defun module-sym (m i) (+ (aref *mod-symtab* m) (* i (guest-sizeof oelf-sym))))

(defun module-exports (m)
  "enter module M's defined global symbols in the export table"
  (declare (type u32 m))
  (dotimes (i (floor (aref *mod-symsz* m) (guest-sizeof oelf-sym)))
    (let* ((s (module-sym m i)) (info (guest-ref oelf-sym info s))
           (bind (ash info -4)) (type (logand info 15)))
      (when (and (/= (guest-ref oelf-sym value s) 0) (or (= bind 1) (= bind 2)) (or (= type 1) (= type 2))
                 (sym-parse m (+ (aref *mod-strtab* m) (guest-ref oelf-sym name s))))
        (export-add (aref *lib-hash* *sym-lib*) *sym-nid* (+ (aref *mod-base* m) (guest-ref oelf-sym value s)))))))

(defun bind-unknown (m lib nid name)
  "the thunk of an import nothing provides (logged when called)"
  (declare (type u32 m) (type u64 lib nid name))
  (let ((found -1))
    (declare (type (signed-byte 32) found))
    (dotimes (j *unk-count*)
      (when (and (< found 0) (= (aref *unk-nid* j) nid) (= (aref *unk-lib* j) lib)) (setq found j)))
    (when (and (< found 0) (< *unk-count* +unk-max+))
      (setq found *unk-count*)
      (setf (aref *unk-nid* found) nid (aref *unk-lib* found) lib (aref *unk-name* found) name
            (aref *unk-module* found) m (aref *unk-calls* found) 0)
      (setq *unk-count* (+ *unk-count* 1))
      (say 2 "orbis: unknown import " (text (wrap 32 name) 11) " of "
           (text (wrap 32 (aref *lib-name* *sym-lib*)) (aref *lib-namelen* *sym-lib*))
           " in " (text (wrap 32 (aref *mod-name* m)) (aref *mod-namelen* m))))
    (if (< found 0) 0 (+ +thunk-base+ +unk-thunks+ (* 16 found)))))

(defun bind-symbol (m i)
  "the address symbol I of module M stands for (S), 0 when it has none"
  (declare (type u32 m i))
  (let* ((s (module-sym m i)) (bind (ash (guest-ref oelf-sym info s) -4))
         (name (+ (aref *mod-strtab* m) (guest-ref oelf-sym name s))))
    (cond ((= bind 0) (+ (aref *mod-base* m) (guest-ref oelf-sym value s)))
          ((not (sym-parse m name))
           (when (= (guest-ref oelf-sym value s) 0)
             (say 2 "orbis: unbound symbol " (text (wrap 32 name) (cstr-len (wrap 32 name) 64)) " in "
                  (text (wrap 32 (aref *mod-name* m)) (aref *mod-namelen* m))))
           (if (= (guest-ref oelf-sym value s) 0) 0 (+ (aref *mod-base* m) (guest-ref oelf-sym value s))))
          (t (let* ((lib (aref *lib-hash* *sym-lib*))
                    (a (export-find lib *sym-nid*))
                    (h (if (= a 0) (hle-resolve lib *sym-nid*) -1))
                    (body (if (and (>= h 0) (not (hle-todo-p (wrap 32 h)))) 1 0))
                    ;; libSceLibcInternal is the system's C library, which no game ships; libc.prx's
                    ;; library libc is the same C library under another name (system modules import
                    ;; fflush, _Stdout, gmtime from it): its export, when the HLE has no function of
                    ;; the NID (or only a TODO). The HLE first, as an import of the system's library:
                    ;; a PS5 game's libc.prx can be stubs that all share one address (each returns 0)
                    (b (if (and (= a 0) (= body 0) (= lib (lib-hash "libSceLibcInternal")))
                           (export-find (lib-hash "libc") *sym-nid*)
                           a)))
               (cond ((/= b 0) (setq *link-lle* (+ *link-lle* 1)) b)
                     ;; an HLE data object (a variable the library exports) is its address, a function its thunk
                     ((>= h 0) (setq *link-hle* (+ *link-hle* 1))
                      (let ((o (hle-object-addr (wrap 32 h))))
                        (declare (type u64 o))
                        (if (/= o 0) o (+ +thunk-base+ (* 16 h)))))
                     (t (setq *link-unknown* (+ *link-unknown* 1))
                        (bind-unknown m lib *sym-nid* name))))))))

(defun module-tls-static (m)
  "give module M (loaded at start-up) its TLS id and place in the static TLS block (variant II:
   below the thread pointer)"
  (declare (type u32 m))
  (when (/= (aref *mod-tls-memsz* m) 0)
    (let ((align (max 1 (aref *mod-tls-align* m))))
      (setq *tls-static-size* (page-up (+ *tls-static-size* (aref *mod-tls-memsz* m)) align)
            *tls-static-align* (max *tls-static-align* align))
      (setf (aref *mod-tls-modid* m) (+ m 1) (aref *mod-tls-offset* m) *tls-static-size*))))

(defun relocate-table (m tab size)
  (declare (type u32 m) (type u64 tab size))
  (let ((base (aref *mod-base* m)))
    (dotimes (k (floor size (guest-sizeof oelf-rela)))
      (let* ((r (+ tab (* k (guest-sizeof oelf-rela))))
             (where (+ base (guest-ref oelf-rela offset r)))
             (info (guest-ref oelf-rela info r))
             (type (ldb (byte 32 0) info)) (sym (ldb (byte 32 32) info))
             (addend (guest-ref oelf-rela addend r)))
        (case type
          (8 (mem-write 64 where (wrap 64 (+ base addend)) :le))                         ; RELATIVE
          ((1 6 7) (let ((s (bind-symbol m sym)))                                           ; 64, GLOB_DAT, JUMP_SLOT
                     (mem-write 64 where (if (or (= s 0) (/= type 1)) s (wrap 64 (+ s addend))) :le)))
          (16 (mem-write 64 where (aref *mod-tls-modid* m) :le))                          ; DTPMOD64
          (17 (mem-write 64 where (wrap 64 (+ (guest-ref oelf-sym value (module-sym m sym)) addend)) :le))
          (18 (mem-write 64 where (wrap 64 (+ (- (guest-ref oelf-sym value (module-sym m sym))
                                                 (aref *mod-tls-offset* m))
                                              addend))
                         :le))
          (0 nil)
          (otherwise (say 1 "orbis: relocation type " (udec type) " at " (hex where 8) " not done")))))))

(defun unknown-thunk-p (a)
  (declare (type u64 a))
  (and (>= a (+ +thunk-base+ +unk-thunks+)) (< a (+ +thunk-base+ +thunk-size+))))

(defun rebind-table (m tab size)
  "bind again module M's symbol relocations still bound to an unknown import's thunk"
  (declare (type u32 m) (type u64 tab size))
  (dotimes (k (floor size (guest-sizeof oelf-rela)))
    (let* ((r (+ tab (* k (guest-sizeof oelf-rela))))
           (where (+ (aref *mod-base* m) (guest-ref oelf-rela offset r)))
           (info (guest-ref oelf-rela info r)) (type (ldb (byte 32 0) info))
           (addend (if (= type 1) (guest-ref oelf-rela addend r) 0)))
      (when (and (or (= type 1) (= type 6) (= type 7))
                 (unknown-thunk-p (wrap 64 (- (mem-read 64 where :le) addend))))
        (let ((s (bind-symbol m (ldb (byte 32 32) info))))
          (unless (unknown-thunk-p s)
            (mem-write 64 where (wrap 64 (+ s addend)) :le)))))))

(defun module-relocate (m)
  (declare (type u32 m))
  (relocate-table m (aref *mod-rela* m) (aref *mod-relasz* m))
  (relocate-table m (aref *mod-jmprel* m) (aref *mod-jmprelsz* m)))

(defun link-module (m)
  "link module M, loaded after start-up: its exports, its relocations, and the imports of the
   other modules that it now provides (as shadPS4's RelocateAnyImports [SHADPS4])"
  (declare (type u32 m))
  (module-tls-static m)
  (module-exports m)
  (module-relocate m)
  (dotimes (k *mod-count*)
    (unless (= k m)
      (rebind-table k (aref *mod-rela* k) (aref *mod-relasz* k))
      (rebind-table k (aref *mod-jmprel* k) (aref *mod-jmprelsz* k)))))

(defun link-all ()
  "the export table of every loaded module, then every module relocated"
  (link-reset)
  (dotimes (m *mod-count*) (module-tls-static m))
  (dotimes (m *mod-count*) (module-exports m))
  (dotimes (m *mod-count*) (module-relocate m)))
