;;;; elfexe.lisp - a static ELF executable for x86-64 Linux: a runtime's executable with the object's sections added.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The writer of an executable (L1, tools/xcc/README.md "The executable"):
;;;; cbcaot --exec writes it with no linker. The runtime (tools/cbcaot,
;;;; cbcaot_exe) is a static executable, linked once when cbcaot is built,
;;;; with no program in it. This file copies it, adds the sections that
;;;; elfout.lisp holds (.text, .data, .bss) as two more loadable segments
;;;; after the runtime's, writes each relocation's value itself (the object's
;;;; symbols, and the runtime's step aot_rec_step, which its symbol table
;;;; gives), and writes the sections' addresses into the runtime's link table
;;;; (cbc_aot_link, runtime.c). The file starts with a new header and new
;;;; program headers, in a loadable segment of their own below the runtime's
;;;; first: the kernel gives the program headers' address from it (AT_PHDR),
;;;; and the runtime's C library finds its TLS segment there ([ELF] the gABI,
;;;; "Program Header"; [X86PSABI] for the relocations). The runtime's own
;;;; segments keep their addresses: only their place in the file moves.
;;;;
;;;;   (elf-exec-write tpl tsize ea room) the executable at guest address EA, in
;;;;                                      ROOM bytes, from the runtime's TSIZE
;;;;                                      bytes at TPL -> its size, 0 after
;;;;                                      saying why
;;;;
;;;; This is one format's writer. Another format (PE for Windows, COFF for
;;;; DJGPP) is another file beside it, with the same input: elfout's tables.

(in-package :elfout)

(defconstant +exe-page+ #x1000)
(defconstant +pt-load+ 1)
(defconstant +pt-dynamic+ 2)
(defconstant +pt-interp+ 3)
(defconstant +pt-phdr+ 6)
(defconstant +exe-link-magic+ #x314B4E494C434243 "runtime.c's cbc_aot_link: \"CBCLINK1\"")
(defconstant +exe-max-phdrs+ 48)

(defun exe-get (n ea)
  "the N-byte little-endian value at guest address EA"
  (declare (type u64 ea) (type u32 n))
  (let ((v 0))
    (declare (type u64 v))
    (dotimes (i n) (setq v (logior v (ash (mem-read 8 (+ ea i)) (* 8 i)))))
    v))

(defun exe-say (what)
  (declare (type string what))
  (host-write-string "cbcaot: the executable: ")
  (host-write-string what))

;; is the string at guest address S, ended by a zero, NAME (a literal)?
(defmacro exe-name-is (s name)
  `(and ,@(loop for c across name for i from 0 collect `(= (mem-read 8 (+ ,s ,i)) ,(char-code c)))
        (= (mem-read 8 (+ ,s ,(length name))) 0)))

;; the runtime's symbol named NAME (a literal) -> its address, 0 when the runtime has none. SYM and STR the symbol
;; table's and its strings' guest addresses, N its symbols
(defmacro exe-template-symbol (name sym str n)
  `(let ((found 0))
     (declare (type u64 found))
     (dotimes (k ,n)
       (let* ((at (+ ,sym (* 24 k))) (s (+ ,str (exe-get 4 at))))
         (declare (type u64 at s))
         (when (exe-name-is s ,name)
           (setq found (exe-get 8 (+ at 8))))))
     found))

;; the object's symbol named NAME (a literal) -> its index, 0 when it has none
(defmacro exe-object-symbol (name)
  `(let ((found 0))
     (declare (type u32 found))
     (loop for k from 1 below *elf-nsyms*
           do (let ((s (+ *elf-strtab* (aref *elf-sym-name* k))))
                (declare (type u64 s))
                (when (exe-name-is s ,name)
                  (setq found k))))
     found))

(defparameter *exe-sec-base* (make-array 4 :element-type '(unsigned-byte 64) :initial-element 0)
  "each section's address in the executable: 1 .text, 2 .data, 3 .bss")
(defparameter *exe-sec-file* (make-array 4 :element-type '(unsigned-byte 64) :initial-element 0)
  "where each section's bytes are in the file written at EA (guest address)")
(declaim (type (simple-array u64 (4)) *exe-sec-base* *exe-sec-file*) (type u64 *exe-step*))
(defparameter *exe-step* 0 "the runtime's aot_rec_step")

(defparameter *exe-host* (make-array +elf-max-syms+ :element-type '(unsigned-byte 64) :initial-element 0)
  "each undefined symbol's address in the runtime, which exe-resolve finds")
(declaim (type (simple-array u64 (131072)) *exe-host*)) ; +elf-max-syms+

(defun exe-same-name (a b)
  "are the strings at guest addresses A and B, each ended by a zero, the same?"
  (declare (type u64 a b))
  (let ((i 0) (r 0))
    (declare (type u32 i) (type u8 r))
    (loop (let ((x (mem-read 8 (+ a i))))
            (declare (type u8 x))
            (when (/= x (mem-read 8 (+ b i))) (return))
            (when (= x 0) (setq r 1) (return))
            (setq i (+ i 1))))
    r))

(defun exe-resolve (sym str nsym)
  "each undefined symbol of the object to the runtime's global one of its name (SYM, STR and NSYM the runtime's
   symbol table) -> 1, or 0 after saying, once for each, the names that the runtime does not define"
  (declare (type u64 sym str) (type u32 nsym))
  (let ((ok 1))
    (declare (type u8 ok))
    (loop for k from 1 below *elf-nsyms*
          when (= (aref *elf-sym-sec* k) +elf-undef+)
            do (let ((s (+ *elf-strtab* (aref *elf-sym-name* k))) (found 0))
                 (declare (type u64 s found))
                 (dotimes (j nsym)
                   (let ((at (+ sym (* 24 j))))
                     (declare (type u64 at))
                     ;; a global or weak symbol that a section defines
                     (when (and (= found 0) (>= (ash (mem-read 8 (+ at 4)) -4) 1) (/= (exe-get 2 (+ at 6)) 0)
                                (= (exe-same-name s (+ str (exe-get 4 at))) 1))
                       (setq found (exe-get 8 (+ at 8))))))
                 (setf (aref *exe-host* k) found)
                 (when (= found 0)
                   (exe-say "the program calls ")
                   (let ((i 0))
                     (declare (type u32 i))
                     (loop (let ((c (mem-read 8 (+ s i))))
                             (declare (type u8 c))
                             (when (or (= c 0) (>= i 200)) (return))
                             (host-write-char c)
                             (setq i (+ i 1)))))
                   (host-write-string ", which neither a file of the program nor the runtime defines")
                   (host-newline)
                   (setq ok 0))))
    ok))

(defun exe-symbol-address (k)
  "the address of the object's symbol K in the executable"
  (declare (type u32 k))
  (let ((sec (aref *elf-sym-sec* k)))
    (declare (type u8 sec))
    (if (= sec +elf-undef+)
        (aref *exe-host* k)
        (+ (aref *exe-sec-base* sec) (aref *elf-sym-value* k)))))

(defun exe-relocate ()
  "every relocation's value into the sections' bytes -> 1, or 0 after saying why"
  (let ((ok 1))
    (declare (type u8 ok))
    (dotimes (k *elf-nrel*)
      (let* ((sec (aref *elf-rel-sec* k)) (off (aref *elf-rel-offset* k))
             (place (+ (aref *exe-sec-base* sec) off)) (file (+ (aref *exe-sec-file* sec) off))
             (s (exe-symbol-address (aref *elf-rel-sym* k))) (a (aref *elf-rel-addend* k))
             (type (aref *elf-rel-type* k)))
        (declare (type u8 sec type) (type u64 off place file s a))
        (cond ((= type +r-x86-64-64+) (elf-put 8 file (wrap 64 (+ s a))))
              (t
               (let ((v (wrap 64 (- (+ s a) place))))
                 (declare (type u64 v))
                 ;; a 32-bit field holds a signed distance of less than 2 GiB
                 (if (and (>= v #x80000000) (< v #xFFFFFFFF80000000))
                     (progn (exe-say "a relocation's distance does not fit 32 bits at ")
                            (host-write-hex place 8) (host-newline) (setq ok 0))
                     (elf-put 4 file (ldb (byte 32 0) v))))))))
    ok))

(defun exe-phdr (ea type flags off vaddr filesz memsz align)
  (declare (type u64 ea type flags off vaddr filesz memsz align))
  (elf-put 4 ea type) (elf-put 4 (+ ea 4) flags) (elf-put 8 (+ ea 8) off) (elf-put 8 (+ ea 16) vaddr)
  (elf-put 8 (+ ea 24) vaddr) (elf-put 8 (+ ea 32) filesz) (elf-put 8 (+ ea 40) memsz) (elf-put 8 (+ ea 48) align)
  nil)

(defun exe-file-of (tpl phoff phnum vaddr)
  "the offset in the runtime's file of its address VADDR, 0 when no loadable segment has it in its file"
  (declare (type u64 tpl phoff vaddr) (type u32 phnum))
  (let ((r 0))
    (declare (type u64 r))
    (dotimes (i phnum)
      (let* ((ph (+ tpl phoff (* 56 i))) (v (exe-get 8 (+ ph 16))) (fsz (exe-get 8 (+ ph 32))))
        (declare (type u64 ph v fsz))
        (when (and (= (exe-get 4 ph) +pt-load+) (>= vaddr v) (< vaddr (+ v fsz)))
          (setq r (+ (exe-get 8 (+ ph 8)) (- vaddr v))))))
    r))

(defun elf-exec-write (tpl tsize ea room limit)
  "the executable at guest address EA, in ROOM bytes, from the runtime's TSIZE bytes at TPL; LIMIT the first
   address the executable may not take below the runtime (the image's memory ends there) -> its size, 0 after
   saying why"
  (declare (type u64 tpl tsize ea room limit))
  (when (= *elf-failed* 1)
    (elf-full ".text's bytes" *elf-ntext* *elf-text-room*)
    (elf-full ".data's bytes" *elf-ndata* *elf-data-room*)
    (elf-full "the string table's bytes" *elf-nstrtab* *elf-strtab-room*)
    (elf-full "the symbols" *elf-nsyms* +elf-max-syms+)
    (elf-full "the relocations" *elf-nrel* +elf-max-relocs+)
    (return-from elf-exec-write 0))
  (when (or (< tsize 64) (/= (exe-get 4 tpl) #x464C457F) (/= (mem-read 8 (+ tpl 4)) 2) (/= (mem-read 8 (+ tpl 5)) 1)
            (/= (exe-get 2 (+ tpl 16)) 2) (/= (exe-get 2 (+ tpl 18)) 62) (/= (exe-get 2 (+ tpl 54)) 56))
    (exe-say "the runtime is no ELF64 executable (ET_EXEC) for x86-64") (host-newline)
    (return-from elf-exec-write 0))
  (let* ((phoff (exe-get 8 (+ tpl 32))) (phnum (exe-get 2 (+ tpl 56))) (shoff (exe-get 8 (+ tpl 40)))
         (shnum (exe-get 2 (+ tpl 60))) (lo #xFFFFFFFFFFFFFFFF) (hi 0) (align +exe-page+) (bad 0))
    (declare (type u64 phoff shoff lo hi align) (type u32 phnum shnum) (type u8 bad))
    (when (or (> (+ phoff (* 56 phnum)) tsize) (> (+ shoff (* 64 shnum)) tsize) (> phnum (- +exe-max-phdrs+ 4)))
      (exe-say "the runtime's headers are past its file, or it has more than ")
      (host-write-udec (- +exe-max-phdrs+ 4)) (host-write-string " program headers") (host-newline)
      (return-from elf-exec-write 0))
    (dotimes (i phnum)
      (let* ((ph (+ tpl phoff (* 56 i))) (type (exe-get 4 ph)))
        (declare (type u64 ph) (type u32 type))
        (cond ((= type +pt-load+)
               (setq lo (min lo (exe-get 8 (+ ph 16)))
                     hi (max hi (+ (exe-get 8 (+ ph 16)) (exe-get 8 (+ ph 40))))
                     align (max align (exe-get 8 (+ ph 48)))))
              ((or (= type +pt-interp+) (= type +pt-dynamic+) (= type +pt-phdr+))
               (setq bad 1)))))
    (when (or (= bad 1) (= hi 0))
      (exe-say "the runtime is not static (it has an interpreter, a dynamic section or its own PT_PHDR)")
      (host-newline)
      (return-from elf-exec-write 0))
    ;; the runtime's symbols: its step, and its link table
    (let ((sym 0) (str 0) (nsym 0) (link 0))
      (declare (type u64 sym str link) (type u32 nsym))
      (dotimes (i shnum)
        (let ((sh (+ tpl shoff (* 64 i))))
          (declare (type u64 sh))
          (when (= (exe-get 4 (+ sh 4)) 2)
            (let ((strsh (+ tpl shoff (* 64 (exe-get 4 (+ sh 40))))))
              (declare (type u64 strsh))
              (setq sym (+ tpl (exe-get 8 (+ sh 24))) nsym (wrap 32 (floor (exe-get 8 (+ sh 32)) 24))
                    str (+ tpl (exe-get 8 (+ strsh 24))))))))
      (when (/= nsym 0)
        (setq *exe-step* (exe-template-symbol "aot_rec_step" sym str nsym)
              link (exe-template-symbol "cbc_aot_link" sym str nsym)))
      (let ((lfile (exe-file-of tpl phoff phnum link)))
        (declare (type u64 lfile))
        (when (or (= *exe-step* 0) (= link 0) (= lfile 0) (/= (exe-get 8 (+ tpl lfile)) +exe-link-magic+))
          (exe-say "the runtime has no aot_rec_step or no cbc_aot_link with its magic in its symbol table: it is not ")
          (host-write-string "tools/cbcaot's cbcaot_exe") (host-newline)
          (return-from elf-exec-write 0))
        ;; the places: the headers' page below the runtime, the object's .text and then its .data and .bss after it
        (let* ((delta (elf-align (+ 64 (* 56 (+ phnum 4))) align)) (head (- lo delta))
               (text (elf-align hi +exe-page+)) (data (elf-align (+ text *elf-ntext*) +exe-page+))
               (bss (elf-align (+ data *elf-ndata*) *elf-bss-align*)) (end (+ bss *elf-nbss*))
               (ftext (elf-align (+ delta tsize) +exe-page+)) (fdata (elf-align (+ ftext *elf-ntext*) +exe-page+))
               (size (+ fdata *elf-ndata*)) (nph (+ phnum 4)))
          (declare (type u64 delta head text data bss end ftext fdata size) (type u32 nph))
          (when (or (< lo delta) (< head limit))
            (exe-say "the runtime starts at ") (host-write-hex lo 8)
            (host-write-string ", and its headers' page would be below the image's memory, which ends at ")
            (host-write-hex limit 8) (host-newline)
            (return-from elf-exec-write 0))
          (when (or (> size room) (>= end #x100000000000))
            (elf-full "the executable's bytes" size room)
            (return-from elf-exec-write 0))
          (dotimes (i size) (mem-write 8 (+ ea i) 0))
          (dotimes (i tsize) (mem-write 8 (+ ea delta i) (mem-read 8 (+ tpl i))))
          (dotimes (i *elf-ntext*) (mem-write 8 (+ ea ftext i) (mem-read 8 (+ *elf-text* i))))
          (dotimes (i *elf-ndata*) (mem-write 8 (+ ea fdata i) (mem-read 8 (+ *elf-data* i))))
          (setf (aref *exe-sec-base* 1) text (aref *exe-sec-base* 2) data (aref *exe-sec-base* 3) bss
                (aref *exe-sec-file* 1) (+ ea ftext) (aref *exe-sec-file* 2) (+ ea fdata) (aref *exe-sec-file* 3) 0)
          (when (or (= (exe-resolve sym str nsym) 0) (= (exe-relocate) 0))
            (return-from elf-exec-write 0))
          ;; the link table: the object's sections that runtime.c names
          (let ((at (+ ea delta lfile)) (k-image (exe-object-symbol "cbc_aot_image"))
                (k-desc (exe-object-symbol "cbc_aot_desc")) (k-table (exe-object-symbol "cbc_aot_table"))
                (k-text (exe-object-symbol "cbc_aot_text")) (k-home (exe-object-symbol "cbc_aot_home"))
                (k-fns (exe-object-symbol "cbc_aot_fns")))
            (declare (type u64 at) (type u32 k-image k-desc k-table k-text k-home k-fns))
            (when (or (= k-image 0) (= k-desc 0) (= k-table 0) (= k-text 0) (= k-home 0) (= k-fns 0))
              (exe-say "the object lacks one of cbc_aot_image, _desc, _table, _text, _home and _fns") (host-newline)
              (return-from elf-exec-write 0))
            (elf-put 8 (+ at 8) (exe-symbol-address k-image)) (elf-put 8 (+ at 16) (exe-symbol-address k-desc))
            (elf-put 8 (+ at 24) (exe-symbol-address k-table)) (elf-put 8 (+ at 32) (exe-symbol-address k-text))
            (elf-put 8 (+ at 40) (exe-symbol-address k-home)) (elf-put 8 (+ at 48) (exe-symbol-address k-fns)))
          ;; the header: the runtime's identification and entry, the new program headers, no sections
          (dotimes (i 16) (mem-write 8 (+ ea i) (mem-read 8 (+ tpl i))))
          (elf-put 2 (+ ea 16) 2) (elf-put 2 (+ ea 18) 62) (elf-put 4 (+ ea 20) 1)
          (elf-put 8 (+ ea 24) (exe-get 8 (+ tpl 24))) (elf-put 8 (+ ea 32) 64) (elf-put 8 (+ ea 40) 0)
          (elf-put 4 (+ ea 48) 0) (elf-put 2 (+ ea 52) 64) (elf-put 2 (+ ea 54) 56) (elf-put 2 (+ ea 56) nph)
          (elf-put 2 (+ ea 58) 64) (elf-put 2 (+ ea 60) 0) (elf-put 2 (+ ea 62) 0)
          (let ((ph (+ ea 64)))
            (declare (type u64 ph))
            (exe-phdr ph +pt-phdr+ 4 64 (+ head 64) (* 56 nph) (* 56 nph) 8)
            (exe-phdr (+ ph 56) +pt-load+ 4 0 head (+ 64 (* 56 nph)) (+ 64 (* 56 nph)) +exe-page+)
            (dotimes (i phnum)
              (let ((from (+ tpl phoff (* 56 i))) (to (+ ph (* 56 (+ i 2)))))
                (declare (type u64 from to))
                (dotimes (j 56) (mem-write 8 (+ to j) (mem-read 8 (+ from j))))
                (when (/= (exe-get 8 (+ from 32)) 0)
                  (elf-put 8 (+ to 8) (+ (exe-get 8 (+ from 8)) delta)))))
            (exe-phdr (+ ph (* 56 (+ phnum 2))) +pt-load+ 5 ftext text *elf-ntext* *elf-ntext* +exe-page+)
            (exe-phdr (+ ph (* 56 (+ phnum 3))) +pt-load+ 6 fdata data *elf-ndata* (- end data) +exe-page+))
          size)))))
