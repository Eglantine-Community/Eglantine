;;;; loader.lisp - ISA-parametric Android ELF64 (ET_EXEC, PIE/ET_DYN) and flat binary loader.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Loads:
;;;;   1. Little-endian 64-bit ELF64 matching *android-elf-machine* (default EM_AARCH64=183):
;;;;      - Supports ET_EXEC (bias 0) and ET_DYN PIE executables / shared libraries (bias +image-base+).
;;;;      - Maps PT_LOAD segments into 39-bit wide memory and zeroes BSS.
;;;;      - Parses PT_DYNAMIC (DT_STRTAB, DT_SYMTAB, DT_RELA/DT_RELASZ, DT_JMPREL/DT_PLTRELSZ,
;;;;        DT_INIT) and applies architecture-parameterized DT_RELA relocations (*android-reloc-*).
;;;;        Undefined external symbols bind to bionic HLE thunk stubs (svc.lisp).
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
(defconstant +dt-pltrelsz+          2)
(defconstant +dt-strtab+            5)
(defconstant +dt-symtab+            6)
(defconstant +dt-rela+              7)
(defconstant +dt-relasz+            8)
(defconstant +dt-relaent+           9)
(defconstant +dt-syment+            11)
(defconstant +dt-init+              12)
(defconstant +dt-jmprel+            23)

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

(declaim (type u64 *android-entry* *android-load-bias*)
         (type u32 *android-image-kind* *android-relocs-applied* *android-imports-bound*))
(defparameter *android-entry* +image-base+)
(defparameter *android-load-bias* 0)
(defparameter *android-image-kind* 0)      ; 1: raw, 2: ELF64 ET_EXEC, 3: ELF64 ET_DYN
(defparameter *android-relocs-applied* 0)
(defparameter *android-imports-bound* 0)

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
                   (let* ((hook-id (if (/= strtab-va 0)
                                       (bionic-lookup-name (+ strtab-va st-name))
                                       +hook-unknown+))
                          (thunk (bionic-thunk-addr hook-id)))
                     (declare (type u32 hook-id) (type u64 thunk))
                     (wmem-write 64 target thunk)
                     (setq *android-relocs-applied* (+ *android-relocs-applied* 1)
                           *android-imports-bound* (+ *android-imports-bound* 1)))))))))))
  nil)

(defun load-elf64 (base size)
  "Load a little-endian AArch64 ELF64 executable (ET_EXEC) or shared/PIE object (ET_DYN)."
  (declare (type u32 base size))
  (when (< size 64) (return-from load-elf64 fmt-e-format))
  (let* ((etype (stg-r16 base 16))
         (entry (stg-r64 base 24))
         (phoff (wrap 32 (stg-r64 base 32)))
         (phent (stg-r16 base 54))
         (phnum (stg-r16 base 56))
         (bias (if (= etype +et-dyn+) +image-base+ 0))
         (dyn-va 0)
         (dyn-sz 0))
    (declare (type u16 etype phent phnum)
             (type u32 phoff)
             (type u64 entry bias dyn-va dyn-sz))
    (when (or (< phent 56) (> (+ phoff (* phnum phent)) size))
      (return-from load-elf64 fmt-e-format))
    ;; Pass 1: map PT_LOAD segments and note PT_DYNAMIC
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
             (return-from load-elf64 fmt-e-format))
           (let ((dst (wrap 64 (+ bias vaddr))))
             (declare (type u64 dst))
             (dotimes (k filesz)
               (wmem-write 8 (+ dst k) (stg-r8 base (+ poff k))))
             (when (> memsz filesz)
               (dotimes (k (- memsz filesz))
                 (wmem-write 8 (+ dst filesz k) 0)))))
          ((= ptype +pt-dynamic+)
           (setq dyn-va (wrap 64 (+ bias vaddr))
                 dyn-sz memsz)))))
    ;; Pass 2: parse PT_DYNAMIC and apply DT_RELA + DT_JMPREL relocations
    (let ((dt-strtab 0) (dt-symtab 0) (dt-rela 0) (dt-relasz 0) (dt-relaent 24)
          (dt-syment 24) (dt-jmprel 0) (dt-pltrelsz 0) (dt-init 0))
      (declare (type u64 dt-strtab dt-symtab dt-rela dt-relasz dt-relaent
                         dt-syment dt-jmprel dt-pltrelsz dt-init))
      (when (and (/= dyn-va 0) (>= dyn-sz 16))
        (let ((n (floor dyn-sz 16)))
          (declare (type u64 n))
          (dotimes (i (wrap 32 (min n 256)))
            (let ((tag (wmem-read 64 (+ dyn-va (* i 16))))
                  (val (wmem-read 64 (+ dyn-va (* i 16) 8))))
              (declare (type u64 tag val))
              (when (= tag +dt-null+) (return))
              (cond ((= tag +dt-strtab+) (setq dt-strtab (wrap 64 (+ bias val))))
                    ((= tag +dt-symtab+) (setq dt-symtab (wrap 64 (+ bias val))))
                    ((= tag +dt-rela+) (setq dt-rela (wrap 64 (+ bias val))))
                    ((= tag +dt-relasz+) (setq dt-relasz val))
                    ((= tag +dt-relaent+) (setq dt-relaent val))
                    ((= tag +dt-syment+) (setq dt-syment val))
                    ((= tag +dt-jmprel+) (setq dt-jmprel (wrap 64 (+ bias val))))
                    ((= tag +dt-pltrelsz+) (setq dt-pltrelsz val))
                    ((= tag +dt-init+) (setq dt-init (wrap 64 (+ bias val)))))))))
      (apply-rela-table bias dt-rela dt-relasz dt-relaent dt-symtab dt-strtab dt-syment)
      (apply-rela-table bias dt-jmprel dt-pltrelsz dt-relaent dt-symtab dt-strtab dt-syment)
      (setq *android-load-bias* bias
            *android-entry* (if (/= entry 0) (wrap 64 (+ bias entry)) dt-init)
            *android-image-kind* (if (= etype +et-dyn+) 3 2)))
    fmt-ok))

(defun android-load-bytes (base size)
  "Load a little-endian ELF64 (ET_EXEC/ET_DYN) matching *android-elf-machine*, or a flat binary."
  (declare (type u32 base size))
  (setq *android-relocs-applied* 0
        *android-imports-bound* 0)
  (cond ((< size 4) fmt-e-format)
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
  (arg-file-load (size path-arg +stage-base+ 4 #x04000000) "android" "the ELF64 binary"
    (android-load-bytes +stage-base+ size)))
