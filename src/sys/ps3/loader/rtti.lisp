;;;; rtti.lisp - the PS3's RTTI reader, fed by the loader from the executable's segments and symbols.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The PPU's programs follow ppc64-elf's C++ object model (src/core/abi.lisp: Itanium with 4-byte
;;;; pointers, a slot the address of an OPD). PS3-RTTI is its reader (src/core/rtti.lisp) and
;;;; PS3-VTSYM the executable's module and vtable symbols that feed it (src/lib/rttisym.lisp).
;;;; LDR-RTTI-ELF, which LDR-LOAD-ELF calls once the segments are loaded, gives them:
;;;;
;;;;   the image        each PT_LOAD segment, [p_vaddr, p_vaddr + p_memsz)
;;;;   the code         the executable segments (PF_X), their hull when there are several (said)
;;;;   the vtables      each symbol of the static symbol table (.symtab, a plain ELF that keeps it)
;;;;                    defined in a section of the file whose name is a vtable's, its range
;;;;                    [st_value, st_value + st_size) checked: one that is too small, leaves the
;;;;                    image or overlaps another is refused by name
;;;;   by shape         with no vtable symbol (a SELF's ELF carries no .symtab), each segment that
;;;;                    is not executable, one at a time: GCC puts data with relocations, vtables
;;;;                    and type_infos among it, in .data.rel.ro (from memory: its PowerPC64 ELFv1
;;;;                    target, rs6000_elf_reloc_rw_mask), which PSL1GHT's ppu/crt/lv2.ld puts in its
;;;;                    writable segment hdr_data; where SNC puts them is not known
;;;;
;;;; The PRX modules (prx.lisp) are not given yet: they load and unload while the program runs.

(in-package :sys.ps3.loader)

(defmacro ps3-rtti-read (n a) `(mem-read ,(* 8 n) ,a))
(defmacro ps3-rtti-byte (a) `(mem-read 8 ,a))

(define-rtti ps3-rtti :abi ppc64-elf :read ps3-rtti-read)
(define-rtti-symbols ps3-vtsym :rtti ps3-rtti :abi ppc64-elf :byte ps3-rtti-byte)

(defconstant pf-x 1)

(defun elf-rtti-module (elf)
  "the executable as PS3-VTSYM's module: its segments, its code, where its vtables are looked for by shape -> the
   module"
  (declare (type u32 elf))
  (let ((code-lo #xFFFFFFFF) (code-hi 0) (ncode 0))
    (declare (type u64 code-lo code-hi) (type u32 ncode))
    (dotimes (i (guest-ref elf64-ehdr phnum elf))
      (let* ((ph (elf-phdr elf i))
             (lo (guest-ref elf64-phdr vaddr ph))
             (hi (+ lo (guest-ref elf64-phdr memsz ph))))
        (declare (type u64 lo hi))
        (when (and (= (guest-ref elf64-phdr type ph) pt-load) (< lo hi) (logtest (guest-ref elf64-phdr flags ph) pf-x))
          (setq code-lo (min code-lo lo) code-hi (max code-hi hi) ncode (+ ncode 1)))))
    (cond ((= ncode 0) (say 1 "rtti: the executable has no executable segment: no slot gives code"))
          ((> ncode 1) (say 1 "rtti: " (udec ncode) " executable segments: the code is their hull ["
                            (hex code-lo 8) ", " (hex code-hi 8) ")")))
    (let ((m (ps3-vtsym-module (min code-lo code-hi) code-hi)))
      (declare (type u32 m))
      (dotimes (i (guest-ref elf64-ehdr phnum elf))
        (let* ((ph (elf-phdr elf i))
               (lo (guest-ref elf64-phdr vaddr ph))
               (hi (+ lo (guest-ref elf64-phdr memsz ph))))
          (declare (type u64 lo hi))
          (when (and (= (guest-ref elf64-phdr type ph) pt-load) (< lo hi))
            (ps3-vtsym-piece m lo hi (if (logtest (guest-ref elf64-phdr flags ph) pf-x) 0 1)))))
      m)))

(defun elf-rtti-symbols (elf size m)
  "each symbol of the executable's static symbol table defined in one of its sections, given to PS3-VTSYM as
   module M's -> how many name a vtable"
  (declare (type u32 elf size m))
  (let ((r (elf-symtab elf size)) (n 0))
    (declare (type s32 r) (type u32 n))
    (if (/= r fmt-ok)
        (say 1 "rtti: the static symbol table lies outside the file: its symbols are not read")
        (dotimes (i *elf-symbol-count*)
          (let* ((s (+ *elf-symbols* (* i elf64-sym-size)))
                 (shndx (guest-ref elf64-sym shndx s))
                 (name (guest-ref elf64-sym name s)))
            (declare (type u32 s shndx name))
            (when (and (/= shndx 0) (< shndx shn-loreserve) (< name *elf-names-size*)
                       (/= (ps3-vtsym-symbol m (+ *elf-names* name) (guest-ref elf64-sym value s)
                                             (guest-ref elf64-sym size s))
                           0))
              (setq n (+ n 1))))))
    n))

(defun ldr-rtti-elf (elf size)
  "PS3-RTTI fed from the executable of SIZE bytes at ELF, its segments loaded (header) -> the vtables it read"
  (declare (type u32 elf size))
  (ps3-vtsym-reset)
  (let* ((m (elf-rtti-module elf))
         (named (elf-rtti-symbols elf size m)))
    (declare (type u32 m named))
    (ps3-vtsym-check)
    (ps3-vtsym-feed)
    ;; the counts (each refusal is said by name at level 1, by the check)
    (if (= named 0)
        (say 2 "rtti: no vtable symbol: " (udec ps3-rtti-nvt) " vtables found by shape, "
             (udec ps3-rtti-ncls) " classes")
        (say 2 "rtti: " (udec named) " vtable symbols, " (udec ps3-vtsym-accepted) " accepted, "
             (udec ps3-vtsym-refused) " refused, " (udec ps3-vtsym-aliases) " aliased; " (udec ps3-rtti-nvt)
             " vtables, " (udec ps3-rtti-ncls) " classes"))
    ps3-rtti-nvt))
