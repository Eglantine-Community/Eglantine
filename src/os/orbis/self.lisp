;;;; self.lisp - SELF files and the Orbis ELF: headers, program headers, where a segment's bytes are.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; An Orbis executable or module is an ELF64 for x86-64 [ELF], either
;;;; plain or wrapped in a SELF: a 32-byte header (the magic, a version,
;;;; the segment count at offset #x18), a table of 32-byte segment entries
;;;; (flags, file offset, file size, memory size), then the ELF header and
;;;; its program headers; a segment entry whose flags have bit 11 ("blocked")
;;;; holds the bytes of the program header numbered by flags bits 20-31.
;;;; Flag bit 1 is "encrypted", bit 3 "compressed": a decrypted dump (a fake
;;;; SELF) has neither, which is all this loader reads; a file that needs
;;;; keys is FMT-E-NOKEY. Layouts as shadPS4's src/core/loader/elf.h and
;;;; elf.cpp read them [SHADPS4].
;;;;
;;;; The file is read whole into lib's staging area. (orbis-image f size)
;;;; checks it and sets *IMG-ELF* (the ELF header's address) and *IMG-SELF*
;;;; (the SELF header's, 0 for a plain ELF); (img-segment-data i) is the
;;;; address of program header I's bytes, 0 when the file has none.

(in-package :os.orbis)

;; ELF types (e_type): the Orbis ones besides ET_EXEC / ET_DYN
(defconstant et-sce-exec #xFE00)
(defconstant et-sce-dynexec #xFE10)
(defconstant et-sce-dynamic #xFE18)
(defconstant em-x86-64 62)

;; program header types
(defconstant pt-dynamic 2)
(defconstant pt-interp 3)
(defconstant pt-sce-rela #x60000000)
(defconstant pt-sce-dynlibdata #x61000000)
(defconstant pt-sce-procparam #x61000001)
(defconstant pt-sce-moduleparam #x61000002)
(defconstant pt-sce-relro #x61000010)
(defconstant pt-gnu-eh-frame #x6474E550)

(define-guest-struct self-header (:order :le)
  (magic u32) (version u8) (mode u8) (endian u8) (attributes u8) (category u8) (program-type u8)
  (pad1 u16) (header-size u16) (meta-size u16) (file-size u32) (pad2 u32) (segment-count u16)
  (unknown u16) (pad3 u32))

(define-guest-struct self-segment (:order :le)
  (flags u64) (file-offset u64) (file-size u64) (memory-size u64))

(define-guest-struct oelf-ehdr (:order :le)
  (ident u8 16) (type u16) (machine u16) (version u32) (entry u64) (phoff u64) (shoff u64)
  (flags u32) (ehsize u16) (phentsize u16) (phnum u16) (shentsize u16) (shnum u16) (shstrndx u16))

(define-guest-struct oelf-phdr (:order :le)
  (type u32) (flags u32) (offset u64) (vaddr u64) (paddr u64) (filesz u64) (memsz u64) (align u64))

;; is X (a SELF's first word, read big-endian) one of the machine's SELF magics
;; (params.lisp's *self-magics*, a build-time list: no run-time dispatch)
(defmacro self-magic-p (x)
  (let ((m (gensym "M")))
    `(let ((,m ,x)) (or ,@(mapcar (lambda (k) `(= ,m ,k)) *self-magics*)))))

(declaim (type u64 *img-elf* *img-self* *img-file* *img-size*))
(defparameter *img-elf* 0)     ; the ELF header
(defparameter *img-self* 0)    ; the SELF header, or 0
(defparameter *img-file* 0)    ; the file's first byte
(defparameter *img-size* 0)    ; its size

(defun orbis-image (f size)
  "check the SIZE bytes at F, a SELF or an ELF for x86-64 -> FMT-OK, with *IMG-...* set"
  (declare (type u64 f size))
  (setq *img-file* f *img-size* size *img-self* 0 *img-elf* f)
  (when (and (>= size #x20) (self-magic-p (mem-read 32 f :be)) (= (mem-read 8 (+ f 4)) +self-version+))
    (setq *img-self* f
          *img-elf* (+ f (guest-sizeof self-header)
                       (* (guest-ref self-header segment-count f) (guest-sizeof self-segment)))))
  (let ((e *img-elf*))
    (cond ((> (+ (- e f) (guest-sizeof oelf-ehdr)) size) fmt-e-format)
          ((/= (mem-read 32 e :be) elf-magic) fmt-e-format)
          ((or (/= (mem-read 8 (+ e 4)) 2) (/= (mem-read 8 (+ e 5)) 1)
               (/= (guest-ref oelf-ehdr machine e) em-x86-64))
           fmt-e-unsupported)
          ((> (+ (- e f) (guest-ref oelf-ehdr phoff e)
                 (* (guest-ref oelf-ehdr phnum e) (guest-sizeof oelf-phdr)))
              size)
           fmt-e-format)
          (t fmt-ok))))

(defun img-phdr (i)
  "program header I of the image"
  (declare (type u32 i))
  (+ *img-elf* (guest-ref oelf-ehdr phoff *img-elf*) (* i (guest-sizeof oelf-phdr))))

(defun img-phnum () (guest-ref oelf-ehdr phnum *img-elf*))

(defun img-offset-data (off size)
  "the address of the SIZE bytes at file offset OFF of the ELF: 0 when the file has none, 1
   when they need keys. In a SELF, the blocked segment of the program header whose bytes hold
   them (a PT_DYNAMIC lies inside PT_SCE_DYNLIBDATA, a PT_SCE_PROCPARAM inside a PT_LOAD)"
  (declare (type u64 off size))
  (if (= *img-self* 0)
      (if (> (+ off size) *img-size*) 0 (+ *img-file* off))
      (let ((found 0))
        (declare (type u64 found))
        (dotimes (k (guest-ref self-header segment-count *img-self*))
          (let* ((s (+ *img-self* (guest-sizeof self-header) (* k (guest-sizeof self-segment))))
                 (flags (guest-ref self-segment flags s))
                 (j (ldb (byte 12 20) flags)))
            (when (and (= found 0) (logbitp 11 flags) (< j (img-phnum)))
              (let* ((ph (img-phdr j)) (start (guest-ref oelf-phdr offset ph)))
                (when (and (>= off start) (<= (+ off size) (+ start (guest-ref oelf-phdr filesz ph))))
                  (setq found (cond ((or (logbitp 1 flags) (logbitp 3 flags)) 1)
                                    ((> (+ (guest-ref self-segment file-offset s) (- off start) size)
                                        *img-size*)
                                     0)
                                    (t (+ *img-file* (guest-ref self-segment file-offset s) (- off start))))))))))
        found)))

(defun img-segment-data (i)
  "the address of program header I's file bytes (img-offset-data)"
  (declare (type u32 i))
  (let ((ph (img-phdr i)))
    (img-offset-data (guest-ref oelf-phdr offset ph) (guest-ref oelf-phdr filesz ph))))
