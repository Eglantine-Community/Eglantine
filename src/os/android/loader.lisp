;;;; loader.lisp - ISA-parametric Android ELF64 (ET_EXEC, PIE/ET_DYN) multi-library loader.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Loads:
;;;;   1. Little-endian 64-bit ELF64 matching *android-elf-machine* (default EM_AARCH64=183):
;;;;      - Supports ET_EXEC (bias 0) and ET_DYN PIE executables / shared libraries (bias +image-base+).
;;;;      - Maps PT_LOAD segments into 39-bit wide memory and zeroes BSS.
;;;;      - Parses PT_DYNAMIC (DT_NEEDED, DT_HASH, DT_STRTAB, DT_STRSZ, DT_SYMTAB, DT_SYMENT,
;;;;        DT_RELA/DT_RELASZ/DT_RELAENT, DT_JMPREL/DT_PLTRELSZ, DT_INIT, DT_INIT_ARRAY/SZ).
;;;;      - Resolves DT_NEEDED shared libraries via VFS (vfs-open-lib) into +lib-base+..+lib-end+
;;;;        with cycle/duplicate detection, skipping bionic HLE-provided system libraries.
;;;;      - Indexes exported symbols (STB_GLOBAL/STB_WEAK) across all loaded modules and resolves
;;;;        cross-library RELA/JMPREL relocations before falling back to bionic HLE thunks.
;;;;      - Collects DT_INIT and DT_INIT_ARRAY constructors in dependency-first order (*init-fns*).
;;;;   2. Raw flat binary at +image-base+ (#x00400000).

(in-package :os.android)

(defconstant +elf-magic-le+         #x464C457F) ; "\x7FELF" little-endian
(defconstant +et-exec+              2)
(defconstant +et-dyn+               3)
(defconstant +em-aarch64+           183)
(defconstant +pt-load+              1)
(defconstant +pt-dynamic+           2)

;; Dynamic tags
(defconstant +dt-null+              0)
(defconstant +dt-needed+            1)
(defconstant +dt-pltrelsz+          2)
(defconstant +dt-hash+              4)
(defconstant +dt-strtab+            5)
(defconstant +dt-symtab+            6)
(defconstant +dt-rela+              7)
(defconstant +dt-relasz+            8)
(defconstant +dt-relaent+           9)
(defconstant +dt-strsz+             10)
(defconstant +dt-syment+            11)
(defconstant +dt-init+              12)
(defconstant +dt-jmprel+            23)
(defconstant +dt-init-array+        25)
(defconstant +dt-init-arraysz+      27)

;; Module / export / constructor table upper bounds
(defconstant +max-modules+          32)
(defconstant +max-needed-per-mod+   16)
(defconstant +max-exports+          2048)
(defconstant +max-inits+            128)
(defconstant +lib-stage-max+        #x02000000) ; 32 MiB max single dependent .so

;; Guest ELF64 e_machine and relocation type parameters (default AArch64 [AAELF64];
;; boards for x86-64 / MIPS64 / RISC-V override these in their ABI setup).
(declaim (type u16 *android-elf-machine*)
         (type u32 *android-reloc-relative* *android-reloc-abs64*
                   *android-reloc-glob-dat* *android-reloc-jump-slot*))
(defparameter *android-elf-machine*     183)  ; EM_AARCH64
(defparameter *android-reloc-abs64*     257)  ; R_AARCH64_ABS64
(defparameter *android-reloc-glob-dat*  1025) ; R_AARCH64_GLOB_DAT
(defparameter *android-reloc-jump-slot* 1026) ; R_AARCH64_JUMP_SLOT
(defparameter *android-reloc-relative*  1027) ; R_AARCH64_RELATIVE

(declaim (type u64 *android-entry* *android-load-bias* *android-jni-onload* *mod-load-cursor*)
         (type u32 *android-image-kind* *android-relocs-applied* *android-imports-bound*
                   *android-sym-resolved* *android-libs-loaded* *android-libs-hle*
                   *mod-count* *exp-count* *init-fn-count*)
         (type (simple-array (unsigned-byte 64) (32))
               *mod-bias* *mod-entry* *mod-strtab* *mod-strsz* *mod-symtab* *mod-syment*
               *mod-hash* *mod-rela* *mod-relasz* *mod-relaent* *mod-jmprel* *mod-pltrelsz*
               *mod-init* *mod-init-array* *mod-init-arraysz* *mod-seg-end*)
         (type (simple-array (unsigned-byte 32) (32)) *mod-name-hash* *mod-needed-count*)
         (type (simple-array (unsigned-byte 64) (512)) *mod-needed*)
         (type (simple-array (unsigned-byte 32) (2048)) *exp-hash*)
         (type (simple-array (unsigned-byte 64) (2048)) *exp-name-va* *exp-addr*)
         (type (simple-array (unsigned-byte 8) (2048)) *exp-weak*)
         (type (simple-array (unsigned-byte 64) (128)) *init-fns*))

(defparameter *android-entry* +image-base+)
(defparameter *android-load-bias* 0)
(defparameter *android-jni-onload* 0)
(defparameter *android-image-kind* 0)      ; 1: raw, 2: ELF64 ET_EXEC, 3: ELF64 ET_DYN
(defparameter *android-relocs-applied* 0)
(defparameter *android-imports-bound* 0)
(defparameter *android-sym-resolved* 0)
(defparameter *android-libs-loaded* 0)
(defparameter *android-libs-hle* 0)
(defparameter *mod-load-cursor* +lib-base+)
(defparameter *mod-count* 0)
(defparameter *exp-count* 0)
(defparameter *init-fn-count* 0)

(defparameter *mod-bias* (make-array 32 :element-type '(unsigned-byte 64) :initial-element 0))
(defparameter *mod-entry* (make-array 32 :element-type '(unsigned-byte 64) :initial-element 0))
(defparameter *mod-strtab* (make-array 32 :element-type '(unsigned-byte 64) :initial-element 0))
(defparameter *mod-strsz* (make-array 32 :element-type '(unsigned-byte 64) :initial-element 0))
(defparameter *mod-symtab* (make-array 32 :element-type '(unsigned-byte 64) :initial-element 0))
(defparameter *mod-syment* (make-array 32 :element-type '(unsigned-byte 64) :initial-element 24))
(defparameter *mod-hash* (make-array 32 :element-type '(unsigned-byte 64) :initial-element 0))
(defparameter *mod-rela* (make-array 32 :element-type '(unsigned-byte 64) :initial-element 0))
(defparameter *mod-relasz* (make-array 32 :element-type '(unsigned-byte 64) :initial-element 0))
(defparameter *mod-relaent* (make-array 32 :element-type '(unsigned-byte 64) :initial-element 24))
(defparameter *mod-jmprel* (make-array 32 :element-type '(unsigned-byte 64) :initial-element 0))
(defparameter *mod-pltrelsz* (make-array 32 :element-type '(unsigned-byte 64) :initial-element 0))
(defparameter *mod-init* (make-array 32 :element-type '(unsigned-byte 64) :initial-element 0))
(defparameter *mod-init-array* (make-array 32 :element-type '(unsigned-byte 64) :initial-element 0))
(defparameter *mod-init-arraysz* (make-array 32 :element-type '(unsigned-byte 64) :initial-element 0))
(defparameter *mod-seg-end* (make-array 32 :element-type '(unsigned-byte 64) :initial-element 0))
(defparameter *mod-name-hash* (make-array 32 :element-type '(unsigned-byte 32) :initial-element 0))
(defparameter *mod-needed-count* (make-array 32 :element-type '(unsigned-byte 32) :initial-element 0))
(defparameter *mod-needed* (make-array 512 :element-type '(unsigned-byte 64) :initial-element 0))

(defparameter *exp-hash* (make-array 2048 :element-type '(unsigned-byte 32) :initial-element 0))
(defparameter *exp-name-va* (make-array 2048 :element-type '(unsigned-byte 64) :initial-element 0))
(defparameter *exp-addr* (make-array 2048 :element-type '(unsigned-byte 64) :initial-element 0))
(defparameter *exp-weak* (make-array 2048 :element-type '(unsigned-byte 8) :initial-element 0))
(defparameter *init-fns* (make-array 128 :element-type '(unsigned-byte 64) :initial-element 0))

(defun loader-reset ()
  "Reset loaded module, cross-library export, and constructor tables."
  (setq *android-relocs-applied* 0
        *android-imports-bound* 0
        *android-sym-resolved* 0
        *android-libs-loaded* 0
        *android-libs-hle* 0
        *android-jni-onload* 0
        *mod-load-cursor* +lib-base+
        *mod-count* 0
        *exp-count* 0
        *init-fn-count* 0)
  (dotimes (i +max-modules+)
    (setf (aref *mod-bias* i) 0
          (aref *mod-entry* i) 0
          (aref *mod-strtab* i) 0
          (aref *mod-strsz* i) 0
          (aref *mod-symtab* i) 0
          (aref *mod-syment* i) 24
          (aref *mod-hash* i) 0
          (aref *mod-rela* i) 0
          (aref *mod-relasz* i) 0
          (aref *mod-relaent* i) 24
          (aref *mod-jmprel* i) 0
          (aref *mod-pltrelsz* i) 0
          (aref *mod-init* i) 0
          (aref *mod-init-array* i) 0
          (aref *mod-init-arraysz* i) 0
          (aref *mod-seg-end* i) 0
          (aref *mod-name-hash* i) 0
          (aref *mod-needed-count* i) 0))
  (dotimes (i 512) (setf (aref *mod-needed* i) 0))
  (dotimes (i +max-exports+)
    (setf (aref *exp-hash* i) 0 (aref *exp-name-va* i) 0 (aref *exp-addr* i) 0 (aref *exp-weak* i) 0))
  (dotimes (i +max-inits+) (setf (aref *init-fns* i) 0))
  nil)

(defun stg-r8 (base off)
  (declare (type u32 base off))
  (mem-read 8 (wrap 32 (+ base off))))

(defun stg-r16 (base off)
  (declare (type u32 base off))
  (mem-read 16 (wrap 32 (+ base off)) :le))

(defun stg-r32 (base off)
  (declare (type u32 base off))
  (mem-read 32 (wrap 32 (+ base off)) :le))

(defun stg-r64 (base off)
  (declare (type u32 base off))
  (mem-read 64 (wrap 32 (+ base off)) :le))

(defun wmem-cstr-equal-p (va1 va2)
  "Return 1 if NUL-terminated ASCII strings in wide guest memory at VA1 and VA2 are equal."
  (declare (type u64 va1 va2))
  (when (or (= va1 0) (= va2 0)) (return-from wmem-cstr-equal-p 0))
  (let ((i 0))
    (declare (type u32 i))
    (loop
      (when (>= i 256) (return 1))
      (let ((a (wmem-read 8 (+ va1 i)))
            (b (wmem-read 8 (+ va2 i))))
        (declare (type u8 a b))
        (when (/= a b) (return 0))
        (when (= a 0) (return 1))
        (setq i (+ i 1))))))

(defmacro define-bionic-hle-lib-p ()
  `(defun bionic-hle-lib-p (soname-va)
     "Return 1 if SONAME-VA names a standard bionic/system library provided by HLE thunks."
     (declare (type u64 soname-va))
     (case (wmem-fnv32-cstr soname-va)
       (,(bionic-fnv32-string "libc.so") 1)
       (,(bionic-fnv32-string "libm.so") 1)
       (,(bionic-fnv32-string "libdl.so") 1)
       (,(bionic-fnv32-string "liblog.so") 1)
       (,(bionic-fnv32-string "libstdc++.so") 1)
       (,(bionic-fnv32-string "libc++.so") 1)
       (,(bionic-fnv32-string "libandroid.so") 1)
       (,(bionic-fnv32-string "libvulkan.so") 1)
       (,(bionic-fnv32-string "libvulkan.so.1") 1)
       (,(bionic-fnv32-string "libEGL.so") 1)
       (,(bionic-fnv32-string "libGLESv2.so") 1)
       (,(bionic-fnv32-string "libGLESv3.so") 1)
       (,(bionic-fnv32-string "libGLESv1_CM.so") 1)
       (t 0))))
(define-bionic-hle-lib-p)

(defun register-export-symbol (name-va addr weak)
  "Register an exported symbol NAME-VA -> ADDR (WEAK=1 for STB_WEAK, 0 for STB_GLOBAL)."
  (declare (type u64 name-va addr) (type u8 weak))
  (when (or (= name-va 0) (= (wmem-read 8 name-va) 0))
    (return-from register-export-symbol nil))
  (let ((h (wmem-fnv32-cstr name-va)))
    (declare (type u32 h))
    (dotimes (i *exp-count*)
      (when (and (= (aref *exp-hash* i) h)
                 (= (wmem-cstr-equal-p (aref *exp-name-va* i) name-va) 1))
        ;; Strong definition overrides an existing weak definition; otherwise keep first.
        (when (and (= (aref *exp-weak* i) 1) (= weak 0))
          (setf (aref *exp-addr* i) addr
                (aref *exp-weak* i) 0))
        (return-from register-export-symbol nil)))
    (when (< *exp-count* +max-exports+)
      (let ((idx *exp-count*))
        (declare (type u32 idx))
        (setf (aref *exp-hash* idx) h
              (aref *exp-name-va* idx) name-va
              (aref *exp-addr* idx) addr
              (aref *exp-weak* idx) weak)
        (setq *exp-count* (+ idx 1)))))
  nil)

(defun lookup-export-symbol (name-va)
  "Look up NAME-VA in the cross-library export table -> resolved runtime VA or 0."
  (declare (type u64 name-va))
  (when (or (= name-va 0) (= *exp-count* 0) (= (wmem-read 8 name-va) 0))
    (return-from lookup-export-symbol 0))
  (let ((h (wmem-fnv32-cstr name-va)))
    (declare (type u32 h))
    (dotimes (i *exp-count*)
      (when (and (= (aref *exp-hash* i) h)
                 (= (wmem-cstr-equal-p (aref *exp-name-va* i) name-va) 1))
        (return-from lookup-export-symbol (aref *exp-addr* i)))))
  0)

(defun module-sym-count (m)
  "Infer number of entries in module M's DT_SYMTAB (via DT_HASH nchain or bounded section gap)."
  (declare (type u32 m))
  (let ((symtab (aref *mod-symtab* m))
        (sent (aref *mod-syment* m))
        (hash-va (aref *mod-hash* m)))
    (declare (type u64 symtab sent hash-va))
    (when (or (= symtab 0) (< sent 24)) (return-from module-sym-count 0))
    (when (/= hash-va 0)
      (return-from module-sym-count (min (wmem-read 32 (+ hash-va 4)) 4096)))
    ;; Fallback when DT_HASH is absent: use nearest following table or segment end.
    (let ((end (aref *mod-seg-end* m)))
      (declare (type u64 end))
      (let ((cand (aref *mod-strtab* m)))
        (declare (type u64 cand))
        (when (and (> cand symtab) (< cand end)) (setq end cand)))
      (let ((cand (aref *mod-rela* m)))
        (declare (type u64 cand))
        (when (and (> cand symtab) (< cand end)) (setq end cand)))
      (let ((cand (aref *mod-jmprel* m)))
        (declare (type u64 cand))
        (when (and (> cand symtab) (< cand end)) (setq end cand)))
      (let ((cand (aref *mod-init-array* m)))
        (declare (type u64 cand))
        (when (and (> cand symtab) (< cand end)) (setq end cand)))
      (if (> end symtab)
          (wrap 32 (min (floor (- end symtab) sent) 512))
          0))))

(defun index-module-exports (m)
  "Register defined STB_GLOBAL/STB_WEAK function/object symbols from module M."
  (declare (type u32 m))
  (let ((symtab (aref *mod-symtab* m))
        (strtab (aref *mod-strtab* m))
        (strsz (aref *mod-strsz* m))
        (sent (aref *mod-syment* m))
        (bias (aref *mod-bias* m))
        (nsym (module-sym-count m)))
    (declare (type u64 symtab strtab strsz sent bias) (type u32 nsym))
    (when (or (= symtab 0) (= strtab 0) (= nsym 0))
      (return-from index-module-exports nil))
    (dotimes (i nsym)
      (when (> i 0)
        (let* ((sym (+ symtab (* i sent)))
               (st-name (wmem-read 32 sym))
               (st-info (wmem-read 8 (+ sym 4)))
               (st-shndx (wmem-read 16 (+ sym 6)))
               (st-val (wmem-read 64 (+ sym 8)))
               (bind (ash st-info -4))
               (stype (logand st-info #xF)))
          (declare (type u64 sym st-val) (type u32 st-name) (type u16 st-shndx) (type u8 st-info bind stype))
          (when (and (/= st-shndx 0)
                     (/= st-name 0)
                     (or (= strsz 0) (< st-name strsz))
                     (or (= bind 1) (= bind 2))       ; STB_GLOBAL / STB_WEAK
                     (<= stype 2))                    ; STT_NOTYPE / STT_OBJECT / STT_FUNC
            (register-export-symbol (+ strtab st-name)
                                    (wrap 64 (+ bias st-val))
                                    (if (= bind 2) 1 0)))))))
  nil)

(defun apply-rela-table (bias rela-va rela-sz rela-ent symtab-va strtab-va syment)
  "Apply an Elf64_Rela table at RELA-VA (RELA-SZ bytes) in wide memory."
  (declare (type u64 bias rela-va rela-sz rela-ent symtab-va strtab-va syment))
  (when (or (= rela-va 0) (= rela-sz 0) (< rela-ent 24))
    (return-from apply-rela-table nil))
  (let ((count (floor rela-sz rela-ent))
        (sent (if (< syment 24) 24 syment)))
    (declare (type u64 count sent))
    (dotimes (i (wrap 32 (min count 4096)))
      (let* ((ent (+ rela-va (* i rela-ent)))
             (r-off (wmem-read 64 ent))
             (r-info (wmem-read 64 (+ ent 8)))
             (r-add (wmem-read 64 (+ ent 16)))
             (rtype (ldb (byte 32 0) r-info))
             (sym-idx (ldb (byte 32 32) r-info))
             (target (wrap 64 (+ bias r-off))))
        (declare (type u64 ent r-off r-info r-add target) (type u32 rtype sym-idx))
        (cond
          ((= rtype *android-reloc-relative*)
           (wmem-write 64 target (wrap 64 (+ bias r-add)))
           (setq *android-relocs-applied* (+ *android-relocs-applied* 1)))
          ((or (= rtype *android-reloc-abs64*)
               (= rtype *android-reloc-glob-dat*)
               (= rtype *android-reloc-jump-slot*))
           (when (/= symtab-va 0)
             (let* ((sym (+ symtab-va (* sym-idx sent)))
                    (st-name (wmem-read 32 sym))
                    (st-shndx (wmem-read 16 (+ sym 6)))
                    (st-val (wmem-read 64 (+ sym 8))))
               (declare (type u64 sym st-val) (type u32 st-name) (type u16 st-shndx))
               (if (/= st-shndx 0)
                   (progn
                     (wmem-write 64 target (wrap 64 (+ bias st-val r-add)))
                     (setq *android-relocs-applied* (+ *android-relocs-applied* 1)))
                   (let* ((name-va (if (/= strtab-va 0) (+ strtab-va st-name) 0))
                          (resolved (lookup-export-symbol name-va)))
                     (declare (type u64 name-va resolved))
                     (if (/= resolved 0)
                         (progn
                           (wmem-write 64 target (wrap 64 (+ resolved r-add)))
                           (setq *android-relocs-applied* (+ *android-relocs-applied* 1)
                                 *android-sym-resolved* (+ *android-sym-resolved* 1)))
                         (let ((vk-id (if (/= name-va 0) (vk-lookup-name name-va) 0))
                               (gl-id (if (/= name-va 0) (gles-lookup-name name-va) 0)))
                           (declare (type u32 vk-id gl-id))
                           (cond
                             ((/= vk-id 0)
                              (wmem-write 64 target (vk-thunk-addr vk-id))
                              (setq *android-relocs-applied* (+ *android-relocs-applied* 1)
                                    *android-imports-bound* (+ *android-imports-bound* 1)))
                             ((/= gl-id 0)
                              (wmem-write 64 target (gles-thunk-addr gl-id))
                              (setq *android-relocs-applied* (+ *android-relocs-applied* 1)
                                    *android-imports-bound* (+ *android-imports-bound* 1)))
                             (t
                              (let* ((hook-id (if (/= name-va 0)
                                                  (bionic-lookup-name name-va)
                                                  +hook-unknown+))
                                     (thunk (bionic-thunk-addr hook-id)))
                                (declare (type u32 hook-id) (type u64 thunk))
                                (wmem-write 64 target thunk)
                                (setq *android-relocs-applied* (+ *android-relocs-applied* 1)
                                      *android-imports-bound* (+ *android-imports-bound* 1))))))))))))))))
  nil)

;; Override svc.lisp's ANDROID-DLSYM-RESOLVE to check loaded ELF exports, Vulkan 1.3, EGL/GLES 3.2, and bionic HLE.
(defun android-dlsym-resolve (name-va)
  (declare (type u64 name-va))
  (let ((exp (lookup-export-symbol name-va)))
    (declare (type u64 exp))
    (when (/= exp 0) (return-from android-dlsym-resolve exp)))
  (let ((vk-id (vk-lookup-name name-va)))
    (declare (type u32 vk-id))
    (when (/= vk-id 0) (return-from android-dlsym-resolve (vk-thunk-addr vk-id))))
  (let ((gl-id (gles-lookup-name name-va)))
    (declare (type u32 gl-id))
    (when (/= gl-id 0) (return-from android-dlsym-resolve (gles-thunk-addr gl-id))))
  (let ((hid (bionic-lookup-name name-va)))
    (declare (type u32 hid))
    (if (= hid +hook-unknown+) 0 (bionic-thunk-addr hid))))

(defun map-elf64-module (base size forced-bias name-hash)
  "Map a single ELF64 image at staging BASE (SIZE bytes) into module slot *mod-count*.
   Returns module index >= 0 on success, or -1 on format/capacity error."
  (declare (type u32 base size name-hash) (type u64 forced-bias))
  (when (or (< size 64) (>= *mod-count* +max-modules+))
    (return-from map-elf64-module -1))
  (when (or (/= (stg-r32 base 0) +elf-magic-le+)
            (/= (stg-r8 base 4) 2)
            (/= (stg-r8 base 5) 1)
            (/= (stg-r16 base 18) *android-elf-machine*))
    (return-from map-elf64-module -1))
  (let* ((etype (stg-r16 base 16))
         (entry (stg-r64 base 24))
         (phoff (wrap 32 (stg-r64 base 32)))
         (phent (stg-r16 base 54))
         (phnum (stg-r16 base 56))
         (bias (if (= etype +et-dyn+) forced-bias 0))
         (dyn-va 0)
         (dyn-sz 0)
         (max-end bias))
    (declare (type u16 etype phent phnum)
             (type u32 phoff)
             (type u64 entry bias dyn-va dyn-sz max-end))
    (when (or (< phent 56) (> (+ phoff (* phnum phent)) size))
      (return-from map-elf64-module -1))
    ;; Map PT_LOAD segments and note PT_DYNAMIC
    (dotimes (i phnum)
      (let* ((ph (+ phoff (* i phent)))
             (ptype (stg-r32 base ph))
             (poff (wrap 32 (stg-r64 base (+ ph 8))))
             (vaddr (stg-r64 base (+ ph 16)))
             (filesz (wrap 32 (stg-r64 base (+ ph 32))))
             (memsz (wrap 32 (stg-r64 base (+ ph 40)))))
        (declare (type u32 ph ptype poff filesz memsz) (type u64 vaddr))
        (cond
          ((and (= ptype +pt-load+) (> memsz 0))
           (when (or (> (+ poff filesz) size) (> filesz memsz))
             (return-from map-elf64-module -1))
           (let ((dst (wrap 64 (+ bias vaddr)))
                 (seg-end (wrap 64 (+ bias vaddr memsz))))
             (declare (type u64 dst seg-end))
             (when (> seg-end max-end) (setq max-end seg-end))
             (dotimes (k filesz)
               (wmem-write 8 (+ dst k) (stg-r8 base (+ poff k))))
             (when (> memsz filesz)
               (dotimes (k (- memsz filesz))
                 (wmem-write 8 (+ dst filesz k) 0)))))
          ((= ptype +pt-dynamic+)
           (setq dyn-va (wrap 64 (+ bias vaddr))
                 dyn-sz memsz)))))
    ;; Parse PT_DYNAMIC (two passes so DT_STRTAB is known before recording DT_NEEDED VAs)
    (let ((m *mod-count*)
          (dt-strtab 0) (dt-strsz 0) (dt-symtab 0) (dt-syment 24) (dt-hash 0)
          (dt-rela 0) (dt-relasz 0) (dt-relaent 24)
          (dt-jmprel 0) (dt-pltrelsz 0) (dt-init 0)
          (dt-init-array 0) (dt-init-arraysz 0))
      (declare (type u32 m)
               (type u64 dt-strtab dt-strsz dt-symtab dt-syment dt-hash
                         dt-rela dt-relasz dt-relaent dt-jmprel dt-pltrelsz
                         dt-init dt-init-array dt-init-arraysz))
      (when (and (/= dyn-va 0) (>= dyn-sz 16))
        (let ((n (wrap 32 (min (floor dyn-sz 16) 256))))
          (declare (type u32 n))
          (dotimes (i n)
            (let ((tag (wmem-read 64 (+ dyn-va (* i 16))))
                  (val (wmem-read 64 (+ dyn-va (* i 16) 8))))
              (declare (type u64 tag val))
              (when (= tag +dt-null+) (return))
              (cond ((= tag +dt-hash+) (setq dt-hash (wrap 64 (+ bias val))))
                    ((= tag +dt-strtab+) (setq dt-strtab (wrap 64 (+ bias val))))
                    ((= tag +dt-strsz+) (setq dt-strsz val))
                    ((= tag +dt-symtab+) (setq dt-symtab (wrap 64 (+ bias val))))
                    ((= tag +dt-rela+) (setq dt-rela (wrap 64 (+ bias val))))
                    ((= tag +dt-relasz+) (setq dt-relasz val))
                    ((= tag +dt-relaent+) (setq dt-relaent val))
                    ((= tag +dt-syment+) (setq dt-syment val))
                    ((= tag +dt-jmprel+) (setq dt-jmprel (wrap 64 (+ bias val))))
                    ((= tag +dt-pltrelsz+) (setq dt-pltrelsz val))
                    ((= tag +dt-init+) (setq dt-init (wrap 64 (+ bias val))))
                    ((= tag +dt-init-array+) (setq dt-init-array (wrap 64 (+ bias val))))
                    ((= tag +dt-init-arraysz+) (setq dt-init-arraysz val)))))
          ;; Record DT_NEEDED soname VAs in declaration order
          (when (/= dt-strtab 0)
            (let ((nc 0))
              (declare (type u32 nc))
              (dotimes (i n)
                (let ((tag (wmem-read 64 (+ dyn-va (* i 16))))
                      (val (wmem-read 64 (+ dyn-va (* i 16) 8))))
                  (declare (type u64 tag val))
                  (when (= tag +dt-null+) (return))
                  (when (and (= tag +dt-needed+) (< nc +max-needed-per-mod+))
                    (setf (aref *mod-needed* (+ (* m +max-needed-per-mod+) nc))
                          (wrap 64 (+ dt-strtab val)))
                    (setq nc (+ nc 1)))))
              (setf (aref *mod-needed-count* m) nc)))))
      (setf (aref *mod-bias* m) bias
            (aref *mod-entry* m) (if (/= entry 0) (wrap 64 (+ bias entry)) dt-init)
            (aref *mod-strtab* m) dt-strtab
            (aref *mod-strsz* m) dt-strsz
            (aref *mod-symtab* m) dt-symtab
            (aref *mod-syment* m) dt-syment
            (aref *mod-hash* m) dt-hash
            (aref *mod-rela* m) dt-rela
            (aref *mod-relasz* m) dt-relasz
            (aref *mod-relaent* m) dt-relaent
            (aref *mod-jmprel* m) dt-jmprel
            (aref *mod-pltrelsz* m) dt-pltrelsz
            (aref *mod-init* m) dt-init
            (aref *mod-init-array* m) dt-init-array
            (aref *mod-init-arraysz* m) dt-init-arraysz
            (aref *mod-seg-end* m) max-end
            (aref *mod-name-hash* m) name-hash)
      (setq *mod-count* (+ m 1))
      (index-module-exports m)
      m)))

(defun module-loaded-p (name-hash)
  "Return 1 if a module with soname hash NAME-HASH is already loaded."
  (declare (type u32 name-hash))
  (dotimes (i *mod-count*)
    (when (= (aref *mod-name-hash* i) name-hash)
      (return-from module-loaded-p 1)))
  0)

(defun load-needed-dependencies ()
  "Resolve and map all transitive DT_NEEDED libraries starting from module 0."
  (let ((cur 0))
    (declare (type u32 cur))
    (loop while (< cur *mod-count*) do
      (let ((nc (aref *mod-needed-count* cur)))
        (declare (type u32 nc))
        (dotimes (j nc)
          (let* ((soname-va (aref *mod-needed* (+ (* cur +max-needed-per-mod+) j)))
                 (nh (wmem-fnv32-cstr soname-va)))
            (declare (type u64 soname-va) (type u32 nh))
            (when (and (/= soname-va 0) (= (module-loaded-p nh) 0))
              (let ((aidx (if (= *apk-mounted* 1) (apk-find-lib-wmem soname-va) -1)))
                (declare (type s32 aidx))
                (if (>= aidx 0)
                    (let ((bias (align-up64 *mod-load-cursor* #x10000)))
                      (declare (type u64 bias))
                      (when (< bias +lib-end+)
                        (let ((m (map-elf64-module (aref *apk-data-ea* (wrap 32 aidx))
                                                   (aref *apk-data-size* (wrap 32 aidx))
                                                   bias nh)))
                          (declare (type s32 m))
                          (when (>= m 0)
                            (setq *mod-load-cursor* (align-up64 (aref *mod-seg-end* m) #x10000)
                                  *android-libs-loaded* (+ *android-libs-loaded* 1))))))
                    (let ((h (vfs-open-lib soname-va)))
                      (declare (type s32 h))
                      (cond
                        ((>= h 0)
                         (let ((sz (host-file-size (wrap 32 h))))
                           (declare (type s64 sz))
                           (if (and (>= sz 64) (<= sz +lib-stage-max+)
                                    (= (host-file-read (wrap 32 h) 0 +lib-stage-base+ (wrap 32 sz)) sz))
                               (progn
                                 (host-file-close (wrap 32 h))
                                 (let ((bias (align-up64 *mod-load-cursor* #x10000)))
                                   (declare (type u64 bias))
                                   (when (< bias +lib-end+)
                                     (let ((m (map-elf64-module +lib-stage-base+ (wrap 32 sz) bias nh)))
                                       (declare (type s32 m))
                                       (when (>= m 0)
                                         (setq *mod-load-cursor* (align-up64 (aref *mod-seg-end* m) #x10000)
                                               *android-libs-loaded* (+ *android-libs-loaded* 1)))))))
                               (host-file-close (wrap 32 h)))))
                        ((= (bionic-hle-lib-p soname-va) 1)
                         (setq *android-libs-hle* (+ *android-libs-hle* 1)))
                        (t nil)))))))))
      (setq cur (+ cur 1))))
  nil)

(defun append-init-fn (fn entry)
  "Append constructor FN to *init-fns* if non-zero, not sentinel -1, and not equal to ENTRY."
  (declare (type u64 fn entry))
  (when (and (/= fn 0) (/= fn #xFFFFFFFFFFFFFFFF) (/= fn entry) (< *init-fn-count* +max-inits+))
    (setf (aref *init-fns* *init-fn-count*) fn)
    (setq *init-fn-count* (+ *init-fn-count* 1)))
  nil)

(defun collect-init-functions (entry)
  "Collect DT_INIT and DT_INIT_ARRAY constructors across loaded modules in dependency-first order."
  (declare (type u64 entry))
  (setq *init-fn-count* 0)
  (let ((i *mod-count*))
    (declare (type u32 i))
    (loop while (> i 0) do
      (setq i (- i 1))
      (append-init-fn (aref *mod-init* i) entry)
      (let ((arr (aref *mod-init-array* i))
            (asz (aref *mod-init-arraysz* i)))
        (declare (type u64 arr asz))
        (when (and (/= arr 0) (>= asz 8))
          (let ((cnt (wrap 32 (min (floor asz 8) 64))))
            (declare (type u32 cnt))
            (dotimes (k cnt)
              (append-init-fn (wmem-read 64 (+ arr (* k 8))) entry)))))))
  nil)

(defmacro define-lookup-jni-onload ()
  `(defun lookup-jni-onload ()
     "Return the resolved guest VA of exported 'JNI_OnLoad' across loaded modules, or 0."
     (let ((want ,(bionic-fnv32-string "JNI_OnLoad")))
       (declare (type u32 want))
       (dotimes (i *exp-count* 0)
         (when (= (aref *exp-hash* i) want)
           (return-from lookup-jni-onload (aref *exp-addr* i)))))))
(define-lookup-jni-onload)

(defun load-elf64 (base size)
  "Load a little-endian ELF64 executable (ET_EXEC) or shared/PIE object (ET_DYN)
   and all transitive DT_NEEDED shared libraries."
  (declare (type u32 base size))
  (when (< size 64) (return-from load-elf64 fmt-e-format))
  (let* ((etype (stg-r16 base 16))
         (m0 (map-elf64-module base size +image-base+ 1)))
    (declare (type u16 etype) (type s32 m0))
    (when (< m0 0) (return-from load-elf64 fmt-e-format))
    ;; Resolve and map all DT_NEEDED dependencies before applying relocations
    (load-needed-dependencies)
    ;; Apply DT_RELA and DT_JMPREL across all loaded modules (dependencies first)
    (let ((i *mod-count*))
      (declare (type u32 i))
      (loop while (> i 0) do
        (setq i (- i 1))
        (apply-rela-table (aref *mod-bias* i) (aref *mod-rela* i) (aref *mod-relasz* i)
                          (aref *mod-relaent* i) (aref *mod-symtab* i) (aref *mod-strtab* i)
                          (aref *mod-syment* i))
        (apply-rela-table (aref *mod-bias* i) (aref *mod-jmprel* i) (aref *mod-pltrelsz* i)
                          (aref *mod-relaent* i) (aref *mod-symtab* i) (aref *mod-strtab* i)
                          (aref *mod-syment* i))))
    (let ((entry (aref *mod-entry* 0)))
      (declare (type u64 entry))
      (collect-init-functions entry)
      (setq *android-load-bias* (aref *mod-bias* 0)
            *android-entry* entry
            *android-jni-onload* (lookup-jni-onload)
            *android-image-kind* (if (= etype +et-dyn+) 3 2)))
    fmt-ok))

(defmacro apk-find-lit (lit)
  `(progn
     ,@(loop for k from 0 below (length lit)
             collect `(mem-write 8 (wrap 32 (+ +vfs-path-stage+ ,k)) ,(char-code (char lit k))))
     (apk-find-entry-stage +vfs-path-stage+ ,(length lit))))

(defun load-apk (base size)
  "Mount an APK/ZIP archive at BASE (SIZE bytes), load classes.dex if present,
   and load its main lib/arm64-v8a/*.so ELF64."
  (declare (type u32 base size))
  (when (> size +apk-raw-max+) (return-from load-apk fmt-e-space))
  (when (/= base +apk-raw-base+)
    (dotimes (i size)
      (mem-write 8 (wrap 32 (+ +apk-raw-base+ i)) (mem-read 8 (wrap 32 (+ base i))))))
  (let ((r (apk-mount-bytes +apk-raw-base+ size)))
    (declare (type s32 r))
    (when (/= r fmt-ok) (return-from load-apk r))
    (let ((dex-idx (apk-find-lit "classes.dex")))
      (declare (type s32 dex-idx))
      (when (>= dex-idx 0)
        (dex-load-bytes (aref *apk-data-ea* (wrap 32 dex-idx))
                        (aref *apk-data-size* (wrap 32 dex-idx)))))
    (let ((main-idx (apk-find-main-lib *android-elf-machine*)))
      (declare (type s32 main-idx))
      (when (< main-idx 0)
        (apk-reset)
        (return-from load-apk fmt-e-format))
      (load-elf64 (aref *apk-data-ea* (wrap 32 main-idx))
                  (aref *apk-data-size* (wrap 32 main-idx))))))

(defun android-load-bytes (base size)
  "Load a little-endian ELF64 (ET_EXEC/ET_DYN), APK/ZIP archive, or flat binary."
  (declare (type u32 base size))
  (loader-reset)
  (cond ((< size 4) fmt-e-format)
        ((and (>= size 22) (= (stg-r32 base 0) +zip-sig-local+))
         (load-apk base size))
        ((and (>= size 64)
              (= (stg-r32 base 0) +elf-magic-le+)
              (= (stg-r8 base 4) 2)
              (= (stg-r8 base 5) 1)
              (= (stg-r16 base 18) *android-elf-machine*))
         (load-elf64 base size))
        (t
         (dotimes (i size)
           (wmem-write 8 (+ +image-base+ i) (stg-r8 base i)))
         (setq *android-load-bias* +image-base+
               *android-entry* +image-base+
               *android-image-kind* 1)
         fmt-ok)))

(defun android-load-file (path-arg)
  (declare (type u32 path-arg))
  (let ((plen (host-arg path-arg +vfs-path-stage+ (- +vfs-path-cap+ 1))))
    (declare (type s32 plen))
    (when (> plen 0)
      (vfs-set-elf-dir-from-stage +vfs-path-stage+ (wrap 32 plen))))
  (arg-file-load (size path-arg +stage-base+ 4 #x04000000) "android" "the ELF64 binary"
    (android-load-bytes +stage-base+ size)))
