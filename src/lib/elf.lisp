;;;; elf.lisp - ELF64 executables: the header, program headers, loadable segments.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; An ELF64 image in guest memory, in the guest's byte order. (elf-check
;;;; elf size machine) -> FMT-OK when the SIZE bytes at ELF are a 64-bit
;;;; ELF for MACHINE (its e_machine) whose program headers lie inside it;
;;;; (elf-phdr elf i) is program header I; (elf-load-segments elf size)
;;;; copies every PT_LOAD segment to its address and zeroes the rest of its
;;;; memory size, keeping the lowest and highest address loaded in
;;;; *ELF-LOW* and *ELF-HIGH*; (elf-symtab elf size) finds its static
;;;; symbol table (SHT_SYMTAB) and the string table it links, each inside
;;;; the file. What a machine's executables carry besides (process
;;;; parameters, imports) is its loader's (src/sys/<machine>/loader).

(in-package :lib)

(defconstant elf-magic #x7F454C46)            ; "\177ELF"
(defconstant pt-load 1)
(defconstant pt-tls 7)
(defconstant et-exec 2)
(defconstant em-ppc64 21)
(defconstant elf64-shdr-size #x40)
(defconstant elf64-sym-size 24)
(defconstant sht-symtab 2)
(defconstant sht-strtab 3)
(defconstant shn-loreserve #xFF00)    ; st_shndx from here up: no section of the file (ABS, COMMON, ...)

(define-guest-struct elf64-ehdr
  (ident u8 16) (type u16) (machine u16) (version u32) (entry u64) (phoff u64) (shoff u64)
  (flags u32) (ehsize u16) (phentsize u16) (phnum u16) (shentsize u16) (shnum u16) (shstrndx u16))

(define-guest-struct elf64-phdr
  (type u32) (flags u32) (offset u64) (vaddr u64) (paddr u64) (filesz u64) (memsz u64) (align u64))

(define-guest-struct elf64-shdr
  (name u32) (type u32) (flags u64) (addr u64) (offset u64) (size u64) (link u32) (info u32) (addralign u64)
  (entsize u64))

(define-guest-struct elf64-sym
  (name u32) (info u8) (other u8) (shndx u16) (value u64) (size u64))

(declaim (type u32 *elf-low* *elf-high*))
(defparameter *elf-low* 0)            ; the lowest and highest loaded address
(defparameter *elf-high* 0)

(declaim (type u32 *elf-symbols* *elf-symbol-count* *elf-names* *elf-names-size*))
(defparameter *elf-symbols* 0)        ; the static symbol table: its first symbol, how many
(defparameter *elf-symbol-count* 0)
(defparameter *elf-names* 0)          ; its names
(defparameter *elf-names-size* 0)

(defun elf-check (elf size machine)
  "FMT-OK when the SIZE bytes at ELF are a 64-bit big-endian ELF for
   MACHINE whose program headers lie inside it"
  (declare (type u32 elf size) (type u16 machine))
  (cond ((or (< size (guest-sizeof elf64-ehdr)) (/= (mem-read 32 elf) elf-magic)) fmt-e-format)
        ((or (/= (mem-read 8 (+ elf 4)) 2) (/= (mem-read 8 (+ elf 5)) 2)
             (/= (guest-ref elf64-ehdr machine elf) machine))
         fmt-e-unsupported)
        ((> (+ (guest-ref elf64-ehdr phoff elf)
               (* (guest-ref elf64-ehdr phnum elf) (guest-sizeof elf64-phdr)))
            size)
         fmt-e-format)
        (t fmt-ok)))

(defun elf-phdr (elf i)
  (declare (type u32 elf i))
  (+ elf (guest-ref elf64-ehdr phoff elf) (* i (guest-sizeof elf64-phdr))))

(defun elf-load-segments (elf size)
  (declare (type u32 elf size))
  (dotimes (i (guest-ref elf64-ehdr phnum elf) fmt-ok)
    (let* ((ph (elf-phdr elf i))
           (off (guest-ref elf64-phdr offset ph))
           (vaddr (guest-ref elf64-phdr vaddr ph))
           (filesz (guest-ref elf64-phdr filesz ph))
           (memsz (guest-ref elf64-phdr memsz ph)))
      (when (and (= (guest-ref elf64-phdr type ph) pt-load) (/= memsz 0))
        (when (or (> (+ off filesz) size) (> filesz memsz) (> (+ vaddr memsz) #x100000000))
          (return fmt-e-format))
        (guest-move vaddr (+ elf off) filesz)
        (guest-zero (+ vaddr filesz) (- memsz filesz))
        (setq *elf-low* (min *elf-low* vaddr)
              *elf-high* (max *elf-high* (wrap 32 (+ vaddr memsz -1))))
        (say 1 "elf: load " (hex vaddr 8) " size " (hex memsz 8) " flags " (hex (guest-ref elf64-phdr flags ph) 8))))))

(defun elf-symtab (elf size)
  "the static symbol table of the SIZE bytes at ELF (its first SHT_SYMTAB section) in *ELF-SYMBOLS* and
   *ELF-SYMBOL-COUNT*, the names it links in *ELF-NAMES* and *ELF-NAMES-SIZE* (none: *ELF-SYMBOL-COUNT* 0) ->
   FMT-OK, or FMT-E-FORMAT when the section headers, the table or its names lie outside the file or the table's
   entries are not Elf64_Sym's"
  (declare (type u32 elf size))
  (setq *elf-symbols* 0 *elf-symbol-count* 0 *elf-names* 0 *elf-names-size* 0)
  (let ((shoff (guest-ref elf64-ehdr shoff elf)) (shnum (guest-ref elf64-ehdr shnum elf)) (sym 0))
    (declare (type u64 shoff) (type u32 shnum sym))
    (cond ((= shnum 0) fmt-ok)
          ((or (> shoff size) (> (* shnum elf64-shdr-size) (- size shoff))) fmt-e-format)
          (t
           (dotimes (i shnum)
             (when (and (= sym 0) (= (guest-ref elf64-shdr type (+ elf shoff (* i elf64-shdr-size))) sht-symtab))
               (setq sym (wrap 32 (+ elf shoff (* i elf64-shdr-size))))))
           (if (= sym 0)
               fmt-ok
               (let* ((off (guest-ref elf64-shdr offset sym)) (n (guest-ref elf64-shdr size sym))
                      (link (guest-ref elf64-shdr link sym))
                      (str (wrap 32 (+ elf shoff (* (min link shnum) elf64-shdr-size)))))
                 (declare (type u64 off n) (type u32 link str))
                 (if (or (/= (guest-ref elf64-shdr entsize sym) elf64-sym-size) (>= link shnum)
                         (/= (guest-ref elf64-shdr type str) sht-strtab)
                         (> off size) (> n (- size off))
                         (> (guest-ref elf64-shdr offset str) size)
                         (> (guest-ref elf64-shdr size str) (- size (guest-ref elf64-shdr offset str))))
                     fmt-e-format
                     (progn
                       (setq *elf-symbols* (wrap 32 (+ elf off))
                             *elf-symbol-count* (wrap 32 (floor n elf64-sym-size))
                             *elf-names* (wrap 32 (+ elf (guest-ref elf64-shdr offset str)))
                             *elf-names-size* (wrap 32 (guest-ref elf64-shdr size str)))
                       fmt-ok))))))))
