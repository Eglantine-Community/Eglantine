;;;; aot.lisp - the C bitcode ahead of time: every block of an image translated by the cbcx86 pair into an ELF object.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Liz's C1 to C5 on #214. An image xcc wrote with --native (CBCEXE04, flag
;;;; bit 0: the native memory mode, XSPE_CBC_NATIVE) is read into this
;;;; program's flat memory; its blocks are translated by the JIT's own
;;;; translator with *rec-aot* 1, which hands each one to rec-aot-commit
;;;; instead of the code region; elfout.lisp writes the object. A block starts
;;;; at every place control may reach: the entry, each function the symbol
;;;; table names, each direct branch's and call's target, the word after a
;;;; call (its return), and each address constant of the code (li) or word of
;;;; the data that falls on a code word (function pointers, switch tables).
;;;; The object holds:
;;;;
;;;;   cbc_aot_text   the blocks (.text), each a function (cpu, membase)
;;;;   cbc_aot_table  a 32-bit word per code word: its block's offset in .text
;;;;                  + 1, 0 where no block starts (Liz's C5 (a): dense)
;;;;   cbc_aot_image  the image's words, which the runtime puts at their base
;;;;   cbc_aot_desc   the image's base, entry, words, code words, zeroed bytes,
;;;;                  TLS block size, its initial values' address and size
;;;;   cbc_aot_fns    the functions a host may be given the address of, and
;;;;                  the exported ones' thunks (aot-fns)
;;;;
;;;; and calls aot_rec_step (the interpreter's step at pc, for what has no
;;;; plan) and each host function an hcall names, by the SysV convention from
;;;; its signature (rec-aot-hcall). The runtime that runs the blocks is
;;;; another file's (tools/cbcaot).

(in-package :rec)

;;; where things sit in this program's flat memory, its 4 GiB: each place's room is up to the next, and elfout
;;; says once, with what it needed, the room the object's .text, .data, string table or whole outgrew (the nx
;;; kit's .text is past 2^28 bytes)
(defconstant +aot-stage+ #x1000)        ; the image's path, then its header
(defconstant +aot-names+ #x100000)      ; names this program writes for elf-symbol
(defconstant +aot-syms+ #x1000000)      ; the image's symbol table (the file's trailer), up to the words
(defconstant +aot-load+ #x10000000)     ; the image's words, up to .text
(defconstant +aot-text+ #x40000000)     ; the object's .text, .data and string table (elfout)
(defconstant +aot-data+ #x80000000)
(defconstant +aot-strtab+ #xA0000000)
(defconstant +aot-mark+ #xB0000000)     ; a byte per code word: bit 0 where a block starts, bit 1 where the code
                                        ; or the data holds its address (aot-mark-taken), bit 2 where a function
                                        ; of the symbol table starts (its frame: aot-frame-begin), bit 3 a word
                                        ; aotopt emptied
(defconstant +aot-live+ #xB8000000)     ; the live-in registers of each code word of one function (aot-live-fn),
                                        ; 32 bytes a word: past the marks of the most code words an image holds
(defconstant +aot-out+ #xC0000000)      ; the object, up to the top of the 4 GiB
(defconstant +aot-top+ #x100000000)
(defconstant +aot-uses+ #x2000)         ; a function's register counts, 256 of 32 bits (aot-frame-begin)
(defconstant +aot-magic+ #x3430455845434243) ; "CBCEXE04"
(defconstant +aot-head+ 112)

(declaim (type u64 *aot-base* *aot-words* *aot-ncode* *aot-entry* *aot-hosts* *aot-nhosts* *aot-bss*
               *aot-tls-size* *aot-tls-init* *aot-tls-init-size* *aot-nsyms* *aot-table-off*)
         (type u32 *aot-step-sym* *aot-blocks*) (type u8 *aot-bad*))
(defparameter *aot-base* 0)
(defparameter *aot-words* 0)
(defparameter *aot-ncode* 0)
(defparameter *aot-entry* 0)
(defparameter *aot-hosts* 0)
(defparameter *aot-nhosts* 0)
(defparameter *aot-bss* 0)
(defparameter *aot-tls-size* 0)
(defparameter *aot-tls-init* 0)
(defparameter *aot-tls-init-size* 0)
(defparameter *aot-nsyms* 0)
(declaim (type u64 *aot-flags*))
(defparameter *aot-flags* 0 "the image's flags: bit 0 the native memory mode, bit 1 its data from the page after the code")
(defparameter *aot-table-off* 0 "cbc_aot_table's place in .data")
(defparameter *aot-step-sym* 0 "aot_rec_step's symbol")
(declaim (type u32 *aot-table-sym* *aot-text-sym*))
(defparameter *aot-table-sym* 0 "cbc_aot_table's symbol")
(defparameter *aot-text-sym* 0 "cbc_aot_text's symbol")
(defparameter *aot-blocks* 0)
(defparameter *aot-bad* 0 "1 once something was refused (said then): no object is written")

(defun aot-word (a)
  "the 64-bit little-endian word at A of this program's flat memory"
  (declare (type u64 a))
  (let ((w 0))
    (declare (type u64 w))
    (dotimes (i 8) (setq w (logior w (ash (mem-read 8 (+ a i)) (* 8 i)))))
    w))

(defun aot-put-word (a w)
  (declare (type u64 a w))
  (dotimes (i 8) (mem-write 8 (+ a i) (ldb (byte 8 (* 8 i)) w)))
  nil)

(defun aot-image-at (addr)
  "where the image's address ADDR sits in this program's flat memory"
  (declare (type u64 addr))
  (+ +aot-load+ (- addr *aot-base*)))

(defun aot-code-p (addr)
  (declare (type u64 addr))
  (and (>= addr *aot-base*) (< addr (+ *aot-base* (* 8 *aot-ncode*))) (= (logand (- addr *aot-base*) 7) 0)))

;; the instruction word the translator reads: the image's, from where it was loaded (cbcx86.lisp's reads
;; the guest's memory, which in the native memory mode is this program's own at the raw address)
(defun rec-fetch (addr)
  (declare (type u64 addr))
  (if (and (>= addr *aot-base*) (< addr (+ *aot-base* (* 8 *aot-words*))))
      (aot-word (aot-image-at addr))
      0))

(defun aot-refuse-start ()
  (setq *aot-bad* 1)
  (host-write-string "cbcaot: "))

(defun aot-strlen (a)
  (declare (type u64 a))
  (let ((n 0))
    (declare (type u32 n))
    (loop (when (or (= (mem-read 8 (+ a n)) 0) (>= n 4096)) (return n)) (setq n (+ n 1)))))

;; (aot-symbol "name" ...): the name's bytes at +aot-names+, then elfout's symbol of them -> its index
(defmacro aot-symbol (name section value size kind global)
  `(progn ,@(loop for c across name for i from 0 collect `(mem-write 8 (+ +aot-names+ ,i) ,(char-code c)))
          (elfout:elf-symbol +aot-names+ ,(length name) ,section ,value ,size ,kind ,global)))

;; the runtime's step entry (tools/cbcaot/runtime.lisp's rec-step), whose C takes the runtime's own prefix,
;; aot, apart from a kit's (tools/cbcaot/CMakeLists.txt)
(defmacro aot-step-symbol ()
  `(aot-symbol "aot_rec_step" elfout:+elf-undef+ 0 0 elfout:+elf-func+ 1))

;; a character's code, as a constant
(defmacro aot-ch (c) (char-code c))

;; A call effect of the bitcode (a DEFCALL of its state: sys's cbc-sys, src/isa/cbc/sys.lisp) is a plan's
;; call of the call's entry (gen.lisp, rec-emit-call), which the runtime defines under its prefix, aot, as it
;; defines the step: the object names it so (aot_cbc_sys), one symbol for each entry it calls
(declaim (type (simple-array u32 (16)) *aot-call-sym*))
(defparameter *aot-call-sym* (make-array 16 :element-type '(unsigned-byte 32) :initial-element 0)
  "each call effect's symbol, 0 before its first call")

(defmacro aot-call-symbol (addr)
  "the symbol of the call effect whose entry is at ADDR in this program -> its index, 0 for no call of the bitcode's"
  (let ((calls (loop for c in (core::all-calls)
                     when (eq (core::call-state-type c) 'isa.cbc::cbc) collect c)))
    (when (> (length calls) 16)
      (error "aot-call-symbol: the bitcode has ~D call effects, past the 16 of *aot-call-sym*" (length calls)))
    `(cond ,@(loop for c in calls for i from 0
                   collect `((= ,addr (entry-address ,(core::call-name c)))
                             (when (= (aref *aot-call-sym* ,i) 0)
                               (setf (aref *aot-call-sym* ,i)
                                     (aot-symbol ,(concatenate 'string "aot_" (core::call-c-name c))
                                                 elfout:+elf-undef+ 0 0 elfout:+elf-func+ 1)))
                             (aref *aot-call-sym* ,i)))
           (t 0))))

;;; ---- the image ---------------------------------------------------------------------------------

(defun aot-load (arg)
  "the image named by command-line argument ARG into the flat memory -> 1, or 0 after saying why"
  (declare (type u32 arg))
  (let ((n (lib::host-arg arg +aot-stage+ 4000)))
    (when (<= n 0)
      (aot-refuse-start) (host-write-string "usage: cbcaot IMAGE > OBJECT, IMAGE made by xcc --native --exe")
      (host-newline)
      (return-from aot-load 0))
    (let ((h (lib::host-file-open +aot-stage+ (wrap 32 n))))
      (when (< h 0)
        (aot-refuse-start) (host-write-string "the image does not open") (host-newline)
        (return-from aot-load 0))
      (let ((size (lib::host-file-size h)))
        (when (or (< size +aot-head+) (/= (lib::host-file-read h 0 +aot-stage+ +aot-head+) +aot-head+))
          (aot-refuse-start) (host-write-string "the image is shorter than its header of fourteen words")
          (host-newline) (lib::host-file-close h)
          (return-from aot-load 0))
        (let ((magic (aot-word +aot-stage+)) (flags (aot-word (+ +aot-stage+ 32))))
          (setq *aot-base* (aot-word (+ +aot-stage+ 8)) *aot-entry* (aot-word (+ +aot-stage+ 16))
                *aot-words* (aot-word (+ +aot-stage+ 24)) *aot-tls-size* (aot-word (+ +aot-stage+ 40))
                *aot-tls-init* (aot-word (+ +aot-stage+ 48)) *aot-tls-init-size* (aot-word (+ +aot-stage+ 56))
                *aot-bss* (aot-word (+ +aot-stage+ 64)) *aot-hosts* (aot-word (+ +aot-stage+ 72))
                *aot-nhosts* (aot-word (+ +aot-stage+ 80)) *aot-ncode* (aot-word (+ +aot-stage+ 88))
                *aot-nsyms* (aot-word (+ +aot-stage+ 104)) *aot-flags* flags)
          (cond ((/= magic +aot-magic+)
                 (aot-refuse-start) (host-write-string "the image starts with ") (host-write-hex magic 16)
                 (host-write-string ", not xcc --exe's magic CBCEXE04") (host-newline))
                ((/= (logand flags 1) 1)
                 (aot-refuse-start)
                 (host-write-string "the image is in the bitcode's own memory (flags 0): an object takes one made with xcc --native")
                 (host-newline))
                ((or (< size (+ +aot-head+ (* 8 *aot-words*))) (> *aot-ncode* *aot-words*)
                     (> (* 8 *aot-words*) (- +aot-text+ +aot-load+))
                     (> (- size (+ +aot-head+ (* 8 *aot-words*))) (- +aot-load+ +aot-syms+))
                     (< *aot-base* #x10000) (/= (logand *aot-base* #xFFF) 0)
                     (>= (+ *aot-base* (* 8 *aot-words*) *aot-bss*) #x80000000))
                 (aot-refuse-start) (host-write-string "the image's words (") (host-write-udec *aot-words*)
                 (host-write-string ", ") (host-write-udec *aot-ncode*)
                 (host-write-string " of code) and its symbols do not fit its file of ") (host-write-udec size)
                 (host-write-string " bytes, this tool's room or the addresses from 2^16 to 2^31 from its base, on a page, ")
                 (host-write-hex *aot-base* 8) (host-newline))
                ((/= (lib::host-file-read h +aot-head+ +aot-load+ (wrap 32 (* 8 *aot-words*))) (* 8 *aot-words*))
                 (aot-refuse-start) (host-write-string "the image's words do not read") (host-newline))
                (t
                 (let ((rest (- size (+ +aot-head+ (* 8 *aot-words*)))))
                   (when (> rest 0)
                     (lib::host-file-read h (+ +aot-head+ (* 8 *aot-words*)) +aot-syms+ (wrap 32 rest))))))
          (lib::host-file-close h)
          (if (= *aot-bad* 0) 1 0))))))

;;; ---- where blocks start ----------------------------------------------------------------------------

(defun aot-mark (addr)
  (declare (type u64 addr))
  (when (aot-code-p addr)
    (let ((m (+ +aot-mark+ (floor (- addr *aot-base*) 8))))
      (declare (type u64 m))
      (mem-write 8 m (logior (mem-read 8 m) 1))))
  nil)

(defun aot-mark-taken (addr)
  "a block starts at ADDR, an address the code or the data holds: a host may be given it (aot-fns)"
  (declare (type u64 addr))
  (when (aot-code-p addr)
    (let ((m (+ +aot-mark+ (floor (- addr *aot-base*) 8))))
      (declare (type u64 m))
      (mem-write 8 m (logior (mem-read 8 m) 3))))
  nil)

(defun aot-taken-p (addr)
  (declare (type u64 addr))
  (and (aot-code-p addr) (/= (logand (mem-read 8 (+ +aot-mark+ (floor (- addr *aot-base*) 8))) 2) 0)))

(defun aot-sym-next (at)
  "the symbol table's entry after the one at AT: its value, flags, name length, signature length, then the
   name and the signature, each to a multiple of 8 (tools/xcc/main.c)"
  (declare (type u64 at))
  (+ at 32 (* 8 (ceiling (aot-word (+ at 16)) 8)) (* 8 (ceiling (aot-word (+ at 24)) 8))))

(defun aot-mark-all ()
  "every code word a block starts at (the comment at the top)"
  (dotimes (i *aot-ncode*) (mem-write 8 (+ +aot-mark+ i) 0))
  (aot-mark *aot-entry*)
  (let ((at +aot-syms+))
    (declare (type u64 at))
    (dotimes (k *aot-nsyms*)
      (when (= (logand (aot-word (+ at 8)) 1) 1)
        (aot-mark (aot-word at))
        (when (aot-code-p (aot-word at))
          (let ((m (+ +aot-mark+ (floor (- (aot-word at) *aot-base*) 8))))
            (declare (type u64 m))
            (mem-write 8 m (logior (mem-read 8 m) 4)))))
      (setq at (aot-sym-next at))))
  (dotimes (i *aot-words*)
    (let* ((pc (+ *aot-base* (* 8 i))) (w (aot-word (+ +aot-load+ (* 8 i)))) (op (ldb (byte 8 56) w))
           (imm (wrap 64 (sext 32 (ldb (byte 32 0) w)))))
      (declare (type u64 pc w imm) (type u8 op))
      (if (< i *aot-ncode*)
          (cond ((and (>= op #x30) (<= op #x33))  ; br bnz bz call
                 (aot-mark (wrap 64 (+ pc imm)))
                 (when (= op #x33) (aot-mark (+ pc 8))))
                ((= op #x34) (aot-mark (+ pc 8)))  ; callr: its return
                ((= op #x37) (aot-mark (+ pc 8)))  ; hcall ends its block
                ((= op #x1A) (aot-mark-taken imm)) ; li of an address in the code
                ((and (= op #x36) (= *aot-entry* 0))
                 ;; the host's resolute answers sys in the bitcode's own memory, a host program's flat one
                 (aot-refuse-start) (host-write-string "the image has no entry and calls the bitcode's sys at ")
                 (host-write-hex pc 8)
                 (host-write-string ": an image the host enters calls the host's functions instead") (host-newline)))
          (aot-mark-taken w))))
  nil)

;;; ---- the blocks --------------------------------------------------------------------------------

(defun aot-table-set (addr at)
  (declare (type u64 addr) (type u32 at))
  (let ((p (+ +aot-data+ *aot-table-off* (* 4 (floor (- addr *aot-base*) 8)))))
    (dotimes (i 4) (mem-write 8 (+ p i) (ldb (byte 8 (* 8 i)) (+ at 1))))))

;; the block just written (*rec-code*, *rec-pos* bytes, ENTRY its entry) for KEY, its address: its bytes
;; at the end of .text, its noted entries the object's relocations, its place in cbc_aot_table
(defun rec-aot-commit (key n entry mask)
  (declare (type u64 key mask) (type u32 n entry) (ignore mask))
  (when (> *rec-aot-nrel* 256)
    (aot-refuse-start) (host-write-string "the block at ") (host-write-hex key 8)
    (host-write-string " calls more than 256 runtime entries") (host-newline)
    (return-from rec-aot-commit 0))
  ;; the blocks of a function's frame share one prologue's length, which a jump within it passes
  (when (= *rec-aot-frame* 1)
    (let ((k (- *rec-aot-inner* entry)))
      (declare (type u32 k))
      (cond ((= *aot-fn-k* 0) (setq *aot-fn-k* k))
            ((/= *aot-fn-k* k)
             (aot-refuse-start) (host-write-string "the block at ") (host-write-hex key 8)
             (host-write-string " has a prologue of ") (host-write-udec k)
             (host-write-string " bytes, its function's others ") (host-write-udec *aot-fn-k*) (host-newline)
             (return-from rec-aot-commit 0)))
      (when (> k 255)
        (aot-refuse-start) (host-write-string "the block at ") (host-write-hex key 8)
        (host-write-string " has a prologue of ") (host-write-udec k)
        (host-write-string " bytes, past the 255 a jump within its frame passes") (host-newline)
        (return-from rec-aot-commit 0))))
  (aot-text-align 16)
  (let ((at elfout:*elf-ntext*))
    (declare (type u32 at))
    (dotimes (i *rec-pos*) (elfout:elf-text-byte (aref *rec-code* i)))
    ;; each noted place (the host's: aotx86.lisp, aota64.lisp, aot-reloc): a call of the step (kind 0), of a
    ;; call effect's entry (1, its address noted: the runtime's aot_ name of it) or of a host function (2, its
    ;; symbol noted), a relocation; a jump to another block (3, its pc noted; 5 within the function's frame),
    ;; written once every block has its place (aot-link-all); the address of cbc_aot_table or cbc_aot_text
    ;; (4, its symbol noted), a relocation
    (dotimes (k *rec-aot-nrel*)
      (let ((kind (aref *rec-aot-rel-kind* k)) (place (+ at (aref *rec-aot-rel-pos* k))))
        (declare (type u32 place))
        (cond ((and (= kind 1) (= (aot-call-symbol (aref *rec-aot-rel-addr* k)) 0))
               (aot-refuse-start) (host-write-string "the block at ") (host-write-hex key 8)
               (host-write-string " calls the entry at ") (host-write-hex (aref *rec-aot-rel-addr* k) 16)
               (host-write-string ", no call effect of the bitcode's") (host-newline))
              ((= kind 1) (aot-reloc place 0 (aot-call-symbol (aref *rec-aot-rel-addr* k))))
              ((= kind 3) (aot-fix place (aref *rec-aot-rel-addr* k)))
              ((= kind 5) (aot-fix place (aref *rec-aot-rel-addr* k) *aot-fn-k*))
              ((= kind 4) (aot-reloc place 4 (wrap 32 (aref *rec-aot-rel-addr* k))))
              (t (aot-reloc place 0 (if (= kind 0) *aot-step-sym* (wrap 32 (aref *rec-aot-rel-addr* k))))))))
    (aot-table-set key (+ at entry))
    ;; the word after it starts a block too: a conditional branch's fallthrough, a block cut at its length,
    ;; the return of an hcall (aot-run goes on to it, a later address)
    (aot-mark (+ key (* 8 n)))
    (setq *aot-blocks* (+ *aot-blocks* 1))
    1))

;;; ---- hcall: a host function by the SysV convention --------------------------------------------------

(declaim (type (simple-array u32 (65536)) *aot-host-sym*))
(defparameter *aot-host-sym* (make-array 65536 :element-type '(unsigned-byte 32) :initial-element 0)
  "each host table entry's symbol, 0 before its first call")

(defun aot-host-symbol (k)
  "the symbol of host function K (its name from the image's table)"
  (declare (type u32 k))
  (when (= (aref *aot-host-sym* k) 0)
    (let* ((e (aot-image-at (+ *aot-hosts* (* 24 k)))) (name (aot-image-at (aot-word e))))
      (setf (aref *aot-host-sym* k)
            (elfout:elf-symbol name (aot-strlen name) elfout:+elf-undef+ 0 0 elfout:+elf-func+ 1))))
  (aref *aot-host-sym* k))

;;; ---- blocks that go on to each other ------------------------------------------------------------
;;; A block's end goes straight on to the block its next pc names where that pc is known here: the word
;;; after it, or a branch's target and fallthrough, against the pc the branch stored (rax); else (a jump or
;;; a call through a register: a return) the block cbc_aot_table names at that pc, looked up inline. The jump is
;;; the JIT's link (emit.lisp, rec-emit-link): the next block's entry takes the state and memory where a
;;; call passes them, this block's frame undone first, so a run of blocks keeps one frame. A pc where no
;;; block starts (out of the code: a thunk's halt) returns to the runtime's loop.

(defconstant +aot-max-fixes+ (ash 1 21))
(declaim (type u32 *aot-nfix*)
         (type (simple-array u32 (2097152)) *aot-fix-at*) (type (simple-array u64 (2097152)) *aot-fix-pc*))
(defparameter *aot-nfix* 0)
(defparameter *aot-fix-at* (make-array 2097152 :element-type '(unsigned-byte 32) :initial-element 0)
  "each jump's rel32, its place in .text")
(defparameter *aot-fix-pc* (make-array 2097152 :element-type '(unsigned-byte 64) :initial-element 0)
  "the pc of the block it goes to")
(declaim (type (simple-array u8 (2097152)) *aot-fix-add*))
(defparameter *aot-fix-add* (make-array 2097152 :element-type '(unsigned-byte 8) :initial-element 0)
  "the bytes past that block's entry it goes to: its prologue, for a jump within a function's frame")

(defun aot-fix (at pc &optional (add 0))
  "the rel32 at AT of .text goes to the block at PC (aot-link-all), ADD bytes past its entry"
  (declare (type u32 at add) (type u64 pc))
  (if (>= *aot-nfix* +aot-max-fixes+)
      (progn (when (= *aot-nfix* +aot-max-fixes+)
               (aot-refuse-start) (host-write-string "more than ") (host-write-udec +aot-max-fixes+)
               (host-write-string " jumps between blocks") (host-newline))
             (setq *aot-nfix* (+ +aot-max-fixes+ 1)))
      (setf (aref *aot-fix-at* *aot-nfix*) at
            (aref *aot-fix-pc* *aot-nfix*) pc
            (aref *aot-fix-add* *aot-nfix*) add
            *aot-nfix* (+ *aot-nfix* 1)))
  nil)

(defun aot-frame-p (pc)
  "true when PC is a word of the function whose frame the block is in"
  (declare (type u64 pc))
  (and (= *rec-aot-frame* 1) (>= pc *aot-fn-lo*) (< pc *aot-fn-hi*)))

(defun aot-frame-store ()
  "before an exit from a function's frame: each alias stored (another block of the frame may have written it)
   that the exit leaves live: at a call or a return of the convention (the block's last word, aot-lv-exit) those
   it names (aot-lv-abi-bits), else every one"
  (when (= *rec-aot-frame* 1)
    (let* ((w *rec-insn-word*) (k (aot-lv-insn w)) (x (if (= k 0) 0 (aot-lv-exit k w))) (m 0))
      (declare (type u64 w m) (type u32 k x))
      (if (= x 0)
          (setq m (1- (ash 1 *rec-nalias*)))
          (progn
            (aot-lv-abi-bits x)
            (dotimes (j *rec-nalias*)
              (let ((g (aref *rec-aot-plan* j)))
                (declare (type u32 g))
                (when (and (< g 256) (logbitp (logand g 63) (aref *aot-lv-bits* (ash g -6))))
                  (setq m (logior m (ash 1 j))))))))
      (setq *rec-dirty* m)
      (rec-flush-dirty)))
  nil)

(defun aot-link-all ()
  "each jump between blocks to its block's entry, once every block has its place in .text"
  (dotimes (k (min *aot-nfix* +aot-max-fixes+))
    (let* ((at (aref *aot-fix-at* k)) (pc (aref *aot-fix-pc* k))
           (p (+ +aot-data+ *aot-table-off* (* 4 (floor (- pc *aot-base*) 8))))
           (e (logior (mem-read 8 p) (ash (mem-read 8 (+ p 1)) 8) (ash (mem-read 8 (+ p 2)) 16)
                      (ash (mem-read 8 (+ p 3)) 24))))
      (declare (type u32 at e) (type u64 pc p))
      (if (= e 0)
          (progn (aot-refuse-start) (host-write-string "a jump at .text+") (host-write-hex at 8)
                 (host-write-string " to pc ") (host-write-hex pc 8)
                 (host-write-string ", where no block starts") (host-newline))
          (aot-jump-write at (+ (- e 1) (aref *aot-fix-add* k))))))
  nil)

;;; ---- the instructions the object writes itself ----------------------------------------------------
;;; hcall, and the atomics: their plans are the one-thread values (src/isa/cbc/atomic.lisp), and the
;;; threads of a host program share an image, so each is a locked instruction here

(defun aot-emptied-p (pc)
  "true when aotopt emptied the word at PC"
  (declare (type u64 pc))
  (and (aot-code-p pc) (/= (logand (mem-read 8 (+ +aot-mark+ (floor (- pc *aot-base*) 8))) 8) 0)))

(defun rec-aot-own-p (insn)
  (declare (type u64 insn))
  (let ((op (ldb (byte 8 56) insn)))
    (or (= op #x37) (and (>= op #x24) (<= op #x2A)) (aot-emptied-p *rec-insn-pc*)
        (and (= *rec-aot-frame* 1) (>= op #x30) (<= op #x32)))))

(defun rec-aot-own (pc i insn)
  (declare (type u64 pc insn) (type u32 i))
  (let ((op (ldb (byte 8 56) insn)))
    (declare (type u8 op))
    (cond ((aot-emptied-p pc) nil)                       ; aotopt dropped it: nothing
          ((= op #x37) (rec-aot-hcall pc i insn))
          ((and (>= op #x30) (<= op #x32)) (rec-aot-branch pc i insn))
          (t (rec-aot-atomic insn)))))

(defun rec-aot-frame-pc-p (pc)
  (declare (type u64 pc))
  (aot-frame-p pc))

;;; ---- the host's objects and the thunks -------------------------------------------------------------

(defun aot-host-objects (image)
  "each host object's word in the image's copy in .data (IMAGE its place there): an absolute relocation to
   its name, which the link fills with the object's address (tools/xcc/README.md, Calls of the host)"
  (declare (type u32 image))
  (dotimes (k *aot-nhosts*)
    (let* ((e (aot-image-at (+ *aot-hosts* (* 24 k)))) (name (aot-image-at (aot-word e)))
           (sig (aot-image-at (aot-word (+ e 8)))))
      (when (= (mem-read 8 sig) (aot-ch #\*))
        (elfout:elf-reloc elfout:+elf-data+ (+ image (- (+ *aot-hosts* (* 24 k) 16) *aot-base*))
                          (elfout:elf-symbol name (aot-strlen name) elfout:+elf-undef+ 0 0 elfout:+elf-object+ 1)
                          (aot-abs64) 0))))
  nil)

;;; ---- the host's ways into the image's functions ---------------------------------------------------
;;; A host calls an image's function by a thunk's name (an image without an entry exports its functions) or
;;; by the address the bitcode gave it (a kit hands its recompiler the steps its blocks call), the function's
;;; own: the runtime writes `call [rip+slot]` over the function's first word in the image's memory, the slot
;;; naming cbc_aot_enter and the function's descriptor (runtime.c). cbc_aot_fns holds their number, then
;;; each descriptor: the function's address, its signature (the host table's letters) and its name, each
;;; ended by a zero, the whole to a multiple of 8; a thunk's is one of them.

(defun aot-thunk-p (at)
  "true when the symbol table's function at AT gets a thunk: an image without an entry's, not static, with
   a signature"
  (declare (type u64 at))
  (and (= *aot-entry* 0) (= (logand (aot-word (+ at 8)) 2) 0) (> (aot-word (+ at 24)) 0)))

(defun aot-listed-p (at)
  "true when cbc_aot_fns lists the symbol table's entry at AT: a function whose address the code or the
   data holds, or one with a thunk"
  (declare (type u64 at))
  (and (= (logand (aot-word (+ at 8)) 1) 1) (or (aot-taken-p (aot-word at)) (aot-thunk-p at))))

(defun aot-fns ()
  "cbc_aot_fns and the thunks (the comment above)"
  (let ((data (aot-symbol "cbc_aot_data" elfout:+elf-data+ 0 0 elfout:+elf-object+ 0))
        (call (aot-symbol "cbc_aot_call" elfout:+elf-undef+ 0 0 elfout:+elf-func+ 1))
        (n 0) (start 0) (at +aot-syms+))
    (declare (type u32 data call start) (type u64 n at))
    (dotimes (k *aot-nsyms*)
      (when (aot-listed-p at) (setq n (+ n 1)))
      (setq at (aot-sym-next at)))
    ;; the runtime makes the code's pages executable, apart from the data's
    (when (and (> n 0) (= (logand *aot-flags* 2) 0))
      (aot-refuse-start) (host-write-string "the image's flags are ") (host-write-hex *aot-flags* 2)
      (host-write-string ": its data may share the page of its code's end at ")
      (host-write-hex (+ *aot-base* (* 8 *aot-ncode*)) 8)
      (host-write-string ", and a host may be given the address of ") (host-write-udec n)
      (host-write-string " of its functions: an image of xcc --native starts the data on the next page (bit 1)")
      (host-newline)
      (return-from aot-fns nil))
    (loop while (/= (logand elfout:*elf-ndata* 7) 0) do (elfout:elf-data-byte 0))
    (setq start elfout:*elf-ndata*)
    (aot-data-word n)
    (setq at +aot-syms+)
    (dotimes (k *aot-nsyms*)
      (when (aot-listed-p at)
        (let* ((nlen (wrap 32 (aot-word (+ at 16)))) (nsig (wrap 32 (aot-word (+ at 24))))
               (name (+ at 32)) (sig (+ at 32 (* 8 (ceiling nlen 8)))) (desc elfout:*elf-ndata*))
          (declare (type u32 nlen nsig desc) (type u64 name sig))
          (aot-data-word (aot-word at))
          (dotimes (j nsig) (elfout:elf-data-byte (mem-read 8 (+ sig j))))
          (elfout:elf-data-byte 0)
          (dotimes (j nlen) (elfout:elf-data-byte (mem-read 8 (+ name j))))
          (elfout:elf-data-byte 0)
          (loop while (/= (logand elfout:*elf-ndata* 7) 0) do (elfout:elf-data-byte 0))
          (when (aot-thunk-p at)
            (aot-thunk desc name nlen sig nsig data call))))
      (setq at (aot-sym-next at)))
    (aot-symbol "cbc_aot_fns" elfout:+elf-data+ start (- elfout:*elf-ndata* start) elfout:+elf-object+ 1))
  nil)

;;; ---- names for a profile and a debugger ------------------------------------------------------------
;;; Each function of the symbol table (xcc writes the static ones too) is a local symbol of .text at the
;;; block of its entry, NAME.cbc, apart from an exported function's thunk (NAME): perf and gdb name the C
;;; function a sample or a frame of the blocks is in. Its size is 0, so a reader takes it to the next symbol:
;;; the blocks are in the order of their addresses, a function's own after its entry's.

(defun aot-block-at (pc)
  "the offset in .text of the block that starts at PC, + 1; 0 where none does (cbc_aot_table)"
  (declare (type u64 pc))
  (let ((v 0))
    (declare (type u64 v))
    (when (aot-code-p pc)
      (let ((p (+ +aot-data+ *aot-table-off* (* 4 (floor (- pc *aot-base*) 8)))))
        (declare (type u64 p))
        (dotimes (i 4) (setq v (logior v (ash (mem-read 8 (+ p i)) (* 8 i)))))))
    v))

(defun aot-names ()
  "the local symbols of the functions' blocks (the comment above)"
  (let ((at +aot-syms+))
    (declare (type u64 at))
    (dotimes (k *aot-nsyms*)
      (let ((nlen (wrap 32 (aot-word (+ at 16)))) (off (aot-block-at (aot-word at))))
        (declare (type u32 nlen) (type u64 off))
        (when (and (= (logand (aot-word (+ at 8)) 1) 1) (> off 0))
          (dotimes (j nlen) (mem-write 8 (+ +aot-names+ j) (mem-read 8 (+ at 32 j))))
          (mem-write 8 (+ +aot-names+ nlen) (aot-ch #\.))
          (mem-write 8 (+ +aot-names+ nlen 1) (aot-ch #\c))
          (mem-write 8 (+ +aot-names+ nlen 2) (aot-ch #\b))
          (mem-write 8 (+ +aot-names+ nlen 3) (aot-ch #\c))
          (elfout:elf-symbol +aot-names+ (+ nlen 4) elfout:+elf-text+ (- off 1) 0 elfout:+elf-func+ 0)))
      (setq at (aot-sym-next at))))
  nil)

;;; ---- the image's objects, for the host ----------------------------------------------------------
;;; The image's words and zeroed bytes live at its base, where its code reads them (the native memory mode);
;;; the runtime maps the same pages over cbc_aot_home, a page-aligned block of the object's .bss
;;; (runtime.c), so each object the image exports is a symbol of .bss at its place there: the host reads and
;;; writes the bytes the bitcode does, through any relocation.

(defun aot-home-size ()
  "the image's words and zeroed bytes, in whole pages"
  (wrap 32 (* 4096 (ceiling (+ (* 8 *aot-words*) *aot-bss*) 4096))))

(defun aot-data-symbols (home)
  "each object the symbol table names (flags bit 0 clear) as a symbol of .bss at its place in the home at HOME"
  (declare (type u32 home))
  (let ((at +aot-syms+) (top (+ *aot-base* (* 8 *aot-words*) *aot-bss*)))
    (declare (type u64 at top))
    (dotimes (k *aot-nsyms*)
      (let ((v (aot-word at)) (nlen (wrap 32 (aot-word (+ at 16)))))
        (declare (type u64 v) (type u32 nlen))
        (when (= (logand (aot-word (+ at 8)) 1) 0)
          (if (and (>= v *aot-base*) (< v top))
              (elfout:elf-symbol (+ at 32) nlen elfout:+elf-bss+ (+ home (- v *aot-base*)) 0 elfout:+elf-object+ 1)
              (progn (aot-refuse-start) (host-write-string "the object ")
                     (dotimes (j nlen) (run:host-write-char (mem-read 8 (+ at 32 j))))
                     (host-write-string " at ") (host-write-hex v 8)
                     (host-write-string " is outside the image's words and zeroed bytes") (host-newline)))))
      (setq at (aot-sym-next at))))
  nil)

;;; ---- the object --------------------------------------------------------------------------------

(defun aot-data-word (w)
  "the 64-bit little-endian word W at the end of .data"
  (declare (type u64 w))
  (dotimes (i 8) (elfout:elf-data-byte (ldb (byte 8 (* 8 i)) w))))

;;; ---- a block's words simplified (aotopt) -----------------------------------------------------------
;;; Liz's E1 on #214 (notas DESENHO-EGRAPH.md): before the blocks are translated, each segment of the code (the
;;; words between two places a block may start, cut before an instruction the pass does not model) goes
;;; through the e-graph's store (src/isel/egcore.lisp): each value it computes a class, its operands the
;;; classes of its registers, memory a version that each store moves on (a load of what the last store wrote,
;;; at the version it left, is that value); equal terms share a class (CSE). Then:
;;;   - an operand reads the first register that held its class, while that one still does (copy propagation);
;;;   - an instruction whose class a register already holds becomes a copy from it;
;;;   - a write that no kept instruction reads before the register is written again is dropped, a register being
;;;     live at the segment's end where its function's liveness says so (E3, below), every one outside a function.
;;; The words are rewritten where cbcaot reads them (+aot-load+; the object's copy of the image, which the
;;; runtime runs and interprets, was written before); a dropped one is emptied (+aot-mark+ bit 3) and its
;;; block writes nothing for it (rec-aot-own). Without axioms the store only shares equal terms: proved
;;; identities come with the next step.
;;;
;;; What the pass knows of an instruction is its description's (#1300: src/isa/cbc read by the symexec of its
;;; semantics, isel's GUEST-WRITES), not a list of opcode numbers. An instruction is
;;;   - a value: its one write is a register field's, of an expression of register fields, at most one other field
;;;     (an immediate) and at most one memory read at an address of those (a load): no effect, no raise, no other
;;;     state (the pc);
;;;   - a store: its one write is memory's, of one register field's bits at an address of register fields and at
;;;     most one immediate;
;;;   - neither, which ends a segment: a raise (a division by zero), a branch, a call, another effect, and an
;;;     atomic access, whose memory order the description declares (+CBC-ORDERS+): another thread orders it.
;;; A value's operation is its meaning: its expression simplified (isel's SIMP, a register as wide as its file)
;;; with its register fields and its immediate made place-holders, one number for each distinct one, so that two
;;; instructions of one meaning make one node. One whose meaning is a source register is a copy of it (zext64,
;;; sext64); one whose meaning is a source register where its immediate is 0, a copy there (addi). A load at the
;;; address form and width of the last store reads its own expression with the store's bits in place of its
;;; memory read, simplified (the byte orders cancel): an operation on the stored register, or a copy of it.
;;; DEFINE-AOT-VN writes the pass's view of each word (AOT-VN-INSN, then the AOT-VN- readers of what it is) from
;;; the description at build time; AOT-VN-DESCRIBE says it, an instruction a line (tests/rec/aotvn.lisp).

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defparameter *aot-vn-isa* 'isa.cbc::cbc "the ISA whose words aotopt reads")
  (defparameter *aot-vn-abi* 'core::xcc "the convention its code keeps at a call and a return (src/core/abi.lisp)")
  (defparameter *aot-vn-max-srcs* 4 "the most register fields one instruction the pass models reads (*aot-opt-cls*)")

  (defun aot-vn-named-p (x name)
    "is X a symbol named NAME (core's MEM-READ, MEM-WRITE and RAISE, as the symexec writes them)?"
    (and (symbolp x) x (string= (symbol-name x) name)))

  (defun aot-vn-fields (insn) (mapcar #'first (insn-fields insn)))

  (defun aot-vn-simp (insn x)
    "X, an expression of INSN's fields, simplified: a sign extension and a wrap of an integer folded, then isel's
     SIMP with INSN's field widths and a register (:reg F) as wide as its file"
    (let* ((isa (insn-isa insn))
           (file (find :gpr (core::find-regs isa) :key #'core::rf-role))
           (w (and file (core::rf-width file)))
           (isel::*pure-fns* (isel::guest-readers isa))
           (isel::*field-widths* (isel::guest-field-widths isa insn))
           (isel::*uwidth-leaf* (lambda (y) (and w (consp y) (eq (car y) :reg) w))))
      (labels ((fold (y)
                 (if (or (atom y) (eq (car y) 'quote))
                     y
                     (let ((y (cons (car y) (mapcar #'fold (cdr y)))))
                       (if (and (member (car y) '(wrap sext)) (= (length y) 3) (integerp (second y))
                                (> (second y) 0) (integerp (third y)))
                           (let ((v (ldb (byte (second y) 0) (third y))))
                             (if (and (eq (car y) 'sext) (logbitp (1- (second y)) v)) (- v (ash 1 (second y))) v))
                           y)))))
        (isel::simp (fold x)))))

  (defun aot-vn-scan (x fields)
    "what X reads -> (values REGS IMMS MEMS ODD): the fields of FIELDS it reads as registers ((:reg F)) and as
     values (an immediate), each in FIELDS' order; its memory reads (MEM-READ n a); true when it reads anything
     else (state such as the pc, a register no field names, a value the symexec does not know)"
    (let ((regs nil) (imms nil) (mems nil) (odd nil))
      (labels ((walk (y)
                 (cond ((member y '(t nil)) nil)
                       ((keywordp y) (when (eq y :unknown) (setq odd t)))
                       ((symbolp y) (cond ((member y fields) (pushnew y imms))
                                          ((and (constantp y) (integerp (symbol-value y))) nil)
                                          (t (setq odd t))))
                       ((atom y) nil)
                       ((eq (car y) 'quote) nil)
                       ((eq (car y) :reg)
                        (if (and (= (length y) 2) (member (second y) fields)) (pushnew (second y) regs) (setq odd t)))
                       ((aot-vn-named-p (car y) "MEM-READ") (pushnew y mems :test #'equal) (mapc #'walk (cddr y)))
                       (t (mapc #'walk (cdr y))))))
        (walk x))
      (values (remove-if-not (lambda (f) (member f regs)) fields)
              (remove-if-not (lambda (f) (member f imms)) fields)
              mems odd)))

  (defun aot-vn-place (x regs imms)
    "X with each register field of REGS a place-holder (:src K), K its place in REGS, and each field of IMMS :imm"
    (sublis (append (loop for f in regs for k from 0 collect (cons (list :reg f) (list :src k)))
                    (mapcar (lambda (f) (cons f :imm)) imms))
            x :test #'equal))

  (defun aot-vn-ordered (insn)
    "the memory order the description declares for INSN (+CBC-ORDERS+, by its name without the width), or nil"
    (cdr (assoc (string-right-trim "0123456789" (symbol-name (insn-name insn))) isa.cbc::+cbc-orders+
                :key #'symbol-name :test #'string=)))

  (defun aot-vn-reading (insn)
    "INSN as aotopt reads it (the section's header): (:value DST SRCS IMM X LOAD), X its expression simplified and
     LOAD its memory read (MEM-READ n a) or nil; (:store BITS SRCS IMM ADDR VALUE), SRCS the address's register
     fields then the value's one; or (:none WHY)"
    (let* ((fields (aot-vn-fields insn))
           (order (aot-vn-ordered insn))
           (npc (list :place (getf (find-control (insn-isa insn) nil) :npc)))
           (w (and (not order) (ignore-errors (isel::guest-writes insn (isel::guest-assumptions insn)))))
           (key (car (first w))) (x (cdr (first w)))
           ;; its effects' names: a raise, a memory write, a call
           (effects (loop for q in w when (and (consp (car q)) (eq (car (car q)) :effect)) collect (second (car q))))
           (call (find-if-not (lambda (f) (or (aot-vn-named-p f "RAISE") (aot-vn-named-p f "MEM-WRITE"))) effects)))
      (cond
        (order (list :none (format nil "an atomic access, ~(~A~)" order)))
        ((assoc :unsupported w) (list :none "its body is not read"))
        ((null w) (list :none "it writes nothing"))
        ((find-if (lambda (f) (aot-vn-named-p f "RAISE")) effects) (list :none "it raises"))
        ((assoc npc w :test #'equal) (list :none "it branches"))
        (call (list :none (format nil "it calls ~(~A~)" call)))
        ((cdr w) (list :none (format nil "it writes ~D places" (length w))))
        ;; a value: one register field written
        ((and (consp key) (eq (car key) :reg) (= (length key) 2) (member (second key) fields))
         (let ((s (aot-vn-simp insn x)))
           (multiple-value-bind (regs imms mems odd) (aot-vn-scan s fields)
             (cond (odd (list :none "its value reads more than its fields"))
                   ((cdr imms) (list :none "its value reads two immediates"))
                   ((cdr mems) (list :none "its value reads memory twice"))
                   ((and mems (or (not (integerp (second (first mems))))
                                  (nth-value 2 (aot-vn-scan (third (first mems)) fields))))
                    (list :none "its load's width or address is more than its fields"))
                   ((> (length regs) *aot-vn-max-srcs*)
                    (list :none (format nil "it reads ~D registers, past ~D" (length regs) *aot-vn-max-srcs*)))
                   (t (list :value (second key) regs (first imms) s (first mems)))))))
        ;; a store: one memory write
        ((and (consp key) (eq (car key) :effect) (aot-vn-named-p (second key) "MEM-WRITE")
              (consp x) (= (length x) 4) (integerp (second x)))
         (multiple-value-bind (aregs aimms amems aodd) (aot-vn-scan (third x) fields)
           (multiple-value-bind (vregs vimms vmems vodd) (aot-vn-scan (fourth x) fields)
             (cond ((or aodd vodd amems vmems) (list :none "its store reads more than its fields"))
                   ((or vimms (/= (length vregs) 1)) (list :none "it stores more than one register's value"))
                   ((cdr aimms) (list :none "its address reads two immediates"))
                   ((> (1+ (length aregs)) *aot-vn-max-srcs*)
                    (list :none (format nil "it reads ~D registers, past ~D" (1+ (length aregs)) *aot-vn-max-srcs*)))
                   (t (list :store (second x) (append aregs vregs) (first aimms)
                            (aot-vn-simp insn (third x)) (aot-vn-simp insn (fourth x))))))))
        ((and (consp key) (eq (car key) :effect)) (list :none "its store's width is not a number"))
        (t (list :none "it writes state other than a register field and memory")))))

  (defun aot-vn-check-fields (insn names)
    "each register field of INSN in NAMES within the 8 bits of the pass's 256 registers, else an error naming it"
    (dolist (f (insn-fields insn))
      (when (and (member (first f) names) (> (third f) 8))
        (error "aotopt: ~A's register field ~A is ~D bits, past the 8 of the pass's 256 registers"
               (insn-name insn) (first f) (third f)))))

  (defun aot-vn-forward (l lr s sr op-of)
    "what a load L (its reading LR) reads right after a store S (SR): 1 a copy of the stored register, the code of
     an operation on it (its OP-OF + 1), or nil where the width or the address form differ, or the load's value
     reads more than its memory read"
    (let* ((m (sixth lr)) (lf (aot-vn-fields l)) (sf (aot-vn-fields s)) (vreg (car (last (third sr)))))
      (multiple-value-bind (lregs limms) (aot-vn-scan (third m) lf)
        (multiple-value-bind (sregs simms) (aot-vn-scan (fifth sr) sf)
          (when (and (eql (second m) (second sr)) (= (length lregs) 1) (= (length sregs) 1)
                     (equal (aot-vn-place (third m) lregs limms) (aot-vn-place (fifth sr) sregs simms))
                     (multiple-value-bind (r i ms o) (aot-vn-scan (subst 0 m (fifth lr) :test #'equal) lf)
                       (not (or r i ms o))))
            (let ((y (aot-vn-simp s (subst (sixth sr) m (fifth lr) :test #'equal))))
              (multiple-value-bind (r i ms o) (aot-vn-scan y sf)
                (when (and (equal r (list vreg)) (not (or i ms o)))
                  (let ((form (aot-vn-place y r nil)))
                    (if (equal form '(:src 0)) 1 (1+ (funcall op-of form))))))))))))

  (defvar *aot-vn-table* nil "AOT-VN-TABLE's answer, once made")

  (defun aot-vn-table ()
    "the pass's view of *AOT-VN-ISA* -> (ENTRIES FORMS FWD): ENTRIES each instruction that is a value or a store,
     (insn reading op copy copy-src), its number K its place + 1: OP a value's operation (its form's place in
     FORMS + 1; 0 for a copy), COPY 1 for a copy of source COPY-SRC, 2 for one where its immediate is 0; FWD
     ((kl ks . code) ...) what load kl reads right after store ks (AOT-VN-FORWARD)"
    (or *aot-vn-table*
        (let ((forms nil) (entries nil) (fwd nil))
          (labels ((op-of (form)
                     (1+ (or (position form forms :test #'equal)
                             (progn (setq forms (append forms (list form))) (1- (length forms)))))))
            (dolist (i (isa-insn-list *aot-vn-isa*))
              (let ((r (aot-vn-reading i)))
                (case (first r)
                  (:value
                   (destructuring-bind (dst srcs imm x load) (rest r)
                     (declare (ignore load))
                     (aot-vn-check-fields i (cons dst srcs))
                     (let* ((form (aot-vn-place x srcs (and imm (list imm))))
                            (x0 (and imm (aot-vn-simp i (subst 0 imm x))))
                            (always (and (consp form) (eq (car form) :src) (second form)))
                            (at0 (and (consp x0) (eq (car x0) :reg) (position (second x0) srcs))))
                       (push (list i r (if always 0 (op-of form)) (cond (always 1) (at0 2) (t 0)) (or always at0 0))
                             entries))))
                  (:store (aot-vn-check-fields i (third r)) (push (list i r 0 0 0) entries)))))
            (setq entries (nreverse entries))
            (loop for l in entries for kl from 1
                  when (and (eq (first (second l)) :value) (sixth (second l)))
                    do (loop for s in entries for ks from 1
                             when (eq (first (second s)) :store)
                               do (let ((code (aot-vn-forward (first l) (second l) (first s) (second s) #'op-of)))
                                    (when code (push (list* kl ks code) fwd))))))
          (setq *aot-vn-table* (list entries forms (nreverse fwd))))))

  (defun aot-vn-copy-entry ()
    "the entry of the instruction aotopt writes a copy as: one whose meaning is its one source register, with no
     field but that and its destination"
    (or (find-if (lambda (e) (and (= (fourth e) 1) (= (length (insn-fields (first e))) 2)
                                  (not (eq (second (second e)) (first (third (second e)))))))
                 (first (aot-vn-table)))
        (error "aotopt: ~A has no instruction whose meaning is its one source register, to write a copy as"
               *aot-vn-isa*)))

  (defun aot-vn-describe ()
    "the pass's view of each instruction (the section's header), a line each, then what a load reads right after
     a store, then the count of operations"
    (destructuring-bind (entries forms fwd) (aot-vn-table)
      (flet ((nm (x) (string-downcase (symbol-name x))))
        (dolist (i (isa-insn-list *aot-vn-isa*))
          (let* ((e (find i entries :key #'first)) (r (if e (second e) (aot-vn-reading i))))
            (format t "~A: " (nm (insn-name i)))
            (case (first r)
              (:none (format t "neither: ~A" (second r)))
              (:store (format t "store of ~D bits, from~{ ~A~}~@[ ~A~]" (second r) (mapcar #'nm (third r))
                              (and (fourth r) (nm (fourth r)))))
              (t (if (= (fourth e) 1)
                     (format t "~A = copy of ~A" (nm (second r)) (nm (nth (fifth e) (third r))))
                     (format t "~A = operation ~D of~{ ~A~}~@[ ~A~]~@[, a load of ~D bits~]~@[; a copy of ~A where the immediate is 0~]"
                             (nm (second r)) (third e) (mapcar #'nm (third r)) (and (fourth r) (nm (fourth r)))
                             (and (sixth r) (second (sixth r)))
                             (and (= (fourth e) 2) (nm (nth (fifth e) (third r))))))))
            (terpri)))
        (dolist (f fwd)
          (let ((l (first (nth (1- (first f)) entries))) (s (first (nth (1- (second f)) entries)))
                (sharer (find (1- (cddr f)) entries :key #'third)))
            (format t "~A after ~A: ~A~%" (nm (insn-name l)) (nm (insn-name s))
                    (if (= (cddr f) 1)
                        "a copy of the stored register"
                        (format nil "operation ~D of the stored register~@[, ~A's~]" (1- (cddr f))
                                (and sharer (nm (insn-name (first sharer)))))))))
        (format t "~D operations; ~D instructions a value or a store, ~D neither~%" (length forms) (length entries)
                (- (length (isa-insn-list *aot-vn-isa*)) (length entries)))))))

;; the pass's view of a word, as functions of its number K (AOT-VN-INSN's: 0 neither a value nor a store, else the
;; place + 1 of its entry in AOT-VN-TABLE), J a source's place in its fields (AOT-VN-READING's SRCS), W the word
(defmacro define-aot-vn ()
  (destructuring-bind (entries forms fwd) (aot-vn-table)
    (declare (ignore forms))
    (labels ((field (i name) (find name (insn-fields i) :key #'first))
             (by-k (fn &optional (default 0))
               `(case k ,@(loop for e in entries for k from 1 for v = (funcall fn e)
                                unless (eql v default) collect `(,k ,v))
                  (t ,default)))
             (by-k-j (fn &optional (default 0))
               `(case k ,@(loop for e in entries for k from 1
                                collect `(,k (case j ,@(loop for f in (third (second e)) for j from 0
                                                             collect `(,j ,(funcall fn e f)))
                                               (t ,default))))
                  (t ,default)))
             (get (i name) (let ((f (field i name))) `(ldb (byte ,(third f) ,(second f)) w)))
             (put (i name) (let ((f (field i name))) `(dpb v (byte ,(third f) ,(second f)) w))))
      (let* ((copy (aot-vn-copy-entry)) (ci (first copy))
             (cd (field ci (second (second copy)))) (cs (field ci (nth (fifth copy) (third (second copy))))))
        `(progn
           (defun aot-vn-insn (insn)
             "the pass's number of the instruction word INSN (the comment above): 0 neither a value nor a store"
             (declare (type u64 insn))
             ,(core::decode-tree (isa-insn-list *aot-vn-isa*) 0
                                 (lambda (i) (let ((k (position i entries :key #'first))) (if k (1+ k) 0)))
                                 0))
           (defun aot-vn-kind (k) "1 a value, 2 a store" (declare (type u32 k))
             ,(by-k (lambda (e) (if (eq (first (second e)) :value) 1 2))))
           (defun aot-vn-op (k) "a value's operation, the op of its node (0 a copy's)" (declare (type u32 k))
             ,(by-k #'third))
           (defun aot-vn-copy (k) "1 a copy of source AOT-VN-COPY-SRC, 2 one where its immediate is 0"
             (declare (type u32 k))
             ,(by-k #'fourth))
           (defun aot-vn-copy-src (k) (declare (type u32 k)) ,(by-k #'fifth))
           (defun aot-vn-nsrc (k) "the register fields it reads: a store's address's, then its value's"
             (declare (type u32 k))
             ,(by-k (lambda (e) (length (third (second e))))))
           (defun aot-vn-load (k) "1 a value that reads memory" (declare (type u32 k))
             ,(by-k (lambda (e) (if (and (eq (first (second e)) :value) (sixth (second e))) 1 0))))
           (defun aot-vn-imm-p (k) "1 when it reads an immediate" (declare (type u32 k))
             ,(by-k (lambda (e) (if (fourth (second e)) 1 0))))
           (defun aot-vn-src-is-dst (k j) "1 when source J's field is the value's destination too (it stays)"
             (declare (type u32 k j))
             ,(by-k-j (lambda (e f) (if (eq f (second (second e))) 1 0))))
           (defun aot-vn-src (k j w) "the register source J of word W names" (declare (type u32 k j) (type u64 w))
             ,(by-k-j (lambda (e f) (get (first e) f))))
           (defun aot-vn-set-src (k j w v) "word W with source J's field set to register V"
             (declare (type u32 k j) (type u64 w v))
             ,(by-k-j (lambda (e f) (put (first e) f)) 'w))
           (defun aot-vn-dst (k w) "the register a value of word W writes" (declare (type u32 k) (type u64 w))
             ,(by-k (lambda (e) (if (eq (first (second e)) :value) (get (first e) (second (second e))) 0))))
           (defun aot-vn-imm (k w) "the bits of word W's immediate" (declare (type u32 k) (type u64 w))
             ,(by-k (lambda (e) (if (fourth (second e)) (get (first e) (fourth (second e))) 0))))
           (defun aot-vn-fwd (kl ks) "what load KL reads right after store KS (AOT-VN-FORWARD): 0 nothing known"
             (declare (type u32 kl ks))
             (case kl
               ,@(loop for kl in (remove-duplicates (mapcar #'first fwd))
                       collect `(,kl (case ks ,@(loop for f in fwd when (= (first f) kl) collect `(,(second f) ,(cddr f)))
                                       (t 0))))
               (t 0)))
           (defun aot-vn-copy-word (d s)
             ,(format nil "the word of a copy of register S into register D: ~(~A~)" (insn-name ci))
             (declare (type u64 d s))
             (logior ,(insn-match ci) (ash (ldb (byte ,(third cd) 0) d) ,(second cd))
                     (ash (ldb (byte ,(third cs) 0) s) ,(second cs)))))))))

(define-aot-vn)

;;; ---- a function's liveness, from the description (E3) ----------------------------------------------------
;;; Liz's E3 on #214 (#963, #965): which registers a function of the symbol table reads before it writes them
;;; again, word by word, so that aotopt drops a write no path of the function reads, not only one its segment
;;; overwrites (a copy whose register both arms of a branch write first, a 0 or 1 that only the branch after
;;; it reads). Each instruction is read from its description, as aotopt's are (GUEST-WRITES, the state's
;;; readers pure): the registers it reads (its register fields and the fixed numbers it names, in a value, an
;;; address, a condition, the next pc), those it writes, and where it goes on: the next word; its pc-relative
;;; target alone (br); one of them (bnz, bz); or out of what the analysis sees, where every register is live:
;;; a call (a jump that writes a register too, the link), a jump through a register, an effect (sys and hcall
;;; declare they read every register), a raise, a word of no instruction, a target outside the function. A
;;; word's live-in is (its live-out but what it writes) and what it reads, its live-out its successors'
;;; live-ins, worked out backward over the function until none changes. A block entered from outside (a
;;; return, the runtime, a thunk) changes nothing here: a word's live-in holds for every path to it.

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defun aot-lv-number (r)
    "the register number R names, a number or a constant's name (+REG-LR+), or nil"
    (cond ((integerp r) r)
          ((and (symbolp r) r (not (keywordp r)) (constantp r) (integerp (symbol-value r))) (symbol-value r))
          (t nil)))

  (defun aot-lv-regs (x fields)
    "the registers X reads -> (values FIELDS NUMBERS ODD): the register fields of FIELDS, the fixed numbers, and
     true where it reads one it cannot name or a value the symexec does not know"
    (let ((fs nil) (ns nil) (odd nil))
      (labels ((walk (y)
                 (cond ((eq y :unknown) (setq odd t))
                       ((atom y) nil)
                       ((eq (car y) 'quote) nil)
                       ((eq (car y) :reg)
                        (cond ((/= (length y) 2) (setq odd t))
                              ((member (second y) fields) (pushnew (second y) fs))
                              ((aot-lv-number (second y)) (pushnew (aot-lv-number (second y)) ns))
                              (t (setq odd t))))
                       (t (mapc #'walk (cdr y))))))
        (walk x))
      (values fs ns odd)))

  (defun aot-lv-target-form (x pc fields)
    "X, a next pc, as a pc-relative target: true when it reads the pc place PC and fields, and no register"
    (and (consp x) (not (equal x pc))
         (multiple-value-bind (fs ns odd) (aot-lv-regs x fields) (not (or fs ns odd)))
         (labels ((has (y) (or (equal y pc) (and (consp y) (some #'has (cdr y)))))) (has x))))

  (defun aot-lv-link ()
    "the register number of the convention's link (*AOT-VN-ABI*: where a call leaves the return address)"
    (core::abi-reg-number *aot-vn-abi* (core::abi *aot-vn-abi* :link)))

  (defun aot-lv-abi-numbers (which)
    "the registers a function may read past an exit of the convention (*AOT-VN-ABI*), sorted: WHICH :call, those
     the callee may read at its entry (the arguments, the struct result's and the stack arguments' addresses, the
     link, the stack pointer, what the callee keeps and the reserved registers that hold a value: not
     :assembler's, :veneer's); :return, those the caller may read after it (the results, the stack pointer, what
     the callee keeps, the reserved ones that hold a value)"
    (let* ((a *aot-vn-abi*)
           (names (append (if (eq which :call)
                              (append (core::abi-args a :int)
                                      (remove nil (list (core::abi a :struct-result) (core::abi a :stack-args)
                                                        (core::abi a :link))))
                              (core::abi-results a :int))
                          (remove nil (list (core::abi a :sp)))
                          (core::abi a :callee-saved)
                          (loop for (role reg) in (core::abi a :reserved)
                                unless (member role '(:assembler :veneer)) collect reg))))
      (sort (remove-duplicates (mapcar (lambda (r) (core::abi-reg-number a r)) names)) #'<)))

  (defun aot-lv-reading (insn)
    "INSN as the liveness reads it (the section's header): (FLOW TARGET READS NREADS WRITES NWRITES WHY EXIT),
     FLOW :next :jump :branch or :exit (WHY then says why), TARGET the jump's next pc (an expression of the pc
     place and the fields), READS and WRITES register fields, NREADS and NWRITES fixed register numbers, EXIT
     :call (a jump that writes the convention's link), a register field (a jump to its value: a return where it
     names the link), or nil"
    (let* ((isa (insn-isa insn)) (fields (aot-vn-fields insn))
           (ctrl (find-control isa nil)) (pc (getf ctrl :pc)) (npc-place (list :place (getf ctrl :npc)))
           (readers (isel::guest-readers isa))
           (w (let ((isel::*pure-fns* readers))
                (ignore-errors (isel::guest-writes insn (isel::guest-assumptions insn)))))
           (npc (find npc-place w :key #'car :test #'equal))
           (reads nil) (nreads nil) (writes nil) (nwrites nil) (why nil))
      (flet ((exit (text) (unless why (setq why text)))
             (reads-of (x) (multiple-value-bind (fs ns odd) (aot-lv-regs x fields)
                             (setq reads (union reads fs) nreads (union nreads ns))
                             odd)))
        (when (assoc :unsupported w) (exit "its body is not read"))
        (dolist (p w)
          (let ((key (car p)) (v (cdr p)))
            (cond ((eq p npc) (reads-of v))
                  ((and (consp key) (eq (car key) :reg) (= (length key) 2))
                   (cond ((member (second key) fields) (pushnew (second key) writes))
                         ((aot-lv-number (second key)) (pushnew (aot-lv-number (second key)) nwrites))
                         (t (exit "it writes a register no field names")))
                   (when (reads-of v) (exit "it reads a value not known")))
                  ((and (consp key) (eq (car key) :effect) (aot-vn-named-p (second key) "MEM-WRITE"))
                   (when (reads-of v) (exit "it reads a value not known")))
                  ((and (consp key) (eq (car key) :effect) (aot-vn-named-p (second key) "RAISE")) (exit "it raises"))
                  ((and (consp key) (eq (car key) :effect) (member (second key) readers)) nil)
                  ((and (consp key) (eq (car key) :effect)) (exit (format nil "it calls ~(~A~)" (second key))))
                  (t (exit "it writes state other than registers and memory")))))
        (let* ((v (cdr npc))
               (flow (cond (why :exit)
                           ((null npc) :next)
                           ((or writes nwrites) (exit "it jumps and writes a register (a call)") :exit)
                           ((aot-lv-target-form v pc fields) :jump)
                           ((and (consp v) (eq (car v) 'if) (= (length v) 4) (equal (fourth v) (getf ctrl :npc))
                                 (aot-lv-target-form (third v) pc fields))
                            (if (reads-of (second v)) (progn (exit "it reads a value not known") :exit) :branch))
                           (t (exit "it jumps to a register's value or a place not known") :exit))))
          (list flow (case flow (:jump v) (:branch (third v)))
                (remove-if-not (lambda (f) (member f reads)) fields) (sort (copy-list nreads) #'<)
                (remove-if-not (lambda (f) (member f writes)) fields) (sort (copy-list nwrites) #'<) why
                ;; a call: a jump that writes the convention's link; a jump to a register field's value, a return
                ;; where the field names the link (the word decides)
                (cond ((and npc (member (aot-lv-link) nwrites)) :call)
                      ((and npc (null writes) (null nwrites)
                            (let ((x (if (and (consp v) (eq (car v) 'wrap) (eql (second v) 64)) (third v) v)))
                              (and (consp x) (eq (car x) :reg) (member (second x) fields) (second x)))))))))))

  (defvar *aot-lv-table* nil "AOT-LV-TABLE's answer, once made")

  (defun aot-lv-table ()
    "each instruction of *AOT-VN-ISA* with its liveness reading: ((insn . reading) ...), its number K its place + 1"
    (or *aot-lv-table*
        (setq *aot-lv-table*
              (mapcar (lambda (i)
                        (let ((r (aot-lv-reading i)))
                          (aot-vn-check-fields i (append (third r) (fifth r)))
                          (cons i r)))
                      (isa-insn-list *aot-vn-isa*)))))

  (defun aot-lv-describe ()
    "the liveness's view of each instruction (the section's header), a line each"
    (flet ((nm (x) (string-downcase (symbol-name x))))
      (dolist (e (aot-lv-table))
        (destructuring-bind (flow target reads nreads writes nwrites why exit) (cdr e)
          (declare (ignore target))
          (format t "~A: ~(~A~)~@[ (~A)~]; reads~:[ nothing~;~:*~{ ~A~}~]; writes~:[ nothing~;~:*~{ ~A~}~]~A~%"
                  (nm (insn-name (car e))) flow why
                  (append (mapcar #'nm reads) (mapcar (lambda (n) (format nil "r~D" n)) nreads))
                  (append (mapcar #'nm writes) (mapcar (lambda (n) (format nil "r~D" n)) nwrites))
                  (cond ((eq exit :call) "; a call")
                        (exit (format nil "; a return where ~A is r~D" (nm exit) (aot-lv-link)))
                        (t "")))))
      (format t "~(~A~): live at a call~{ r~D~}; after a return~{ r~D~}~%" *aot-vn-abi*
              (aot-lv-abi-numbers :call) (aot-lv-abi-numbers :return)))))

;; the liveness's view of a word (AOT-LV-TABLE), as functions of its number K (AOT-LV-INSN's: 0 a word of no
;; instruction, else its instruction's place + 1), PC its address, W the word
(defmacro define-aot-lv ()
  (let ((tab (aot-lv-table)) (pc-place (getf (find-control *aot-vn-isa* nil) :pc)))
    (labels ((field (i name) (find name (insn-fields i) :key #'first))
             (get (i name) (let ((f (field i name))) `(ldb (byte ,(third f) ,(second f)) w)))
             (by-k (fn)
               `(case k ,@(loop for e in tab for k from 1 for v = (funcall fn e) unless (eql v 0) collect `(,k ,v))
                  (t 0)))
             (bits (i fs ns)
               `(progn ,@(mapcar (lambda (f) `(aot-lv-bit ,(get i f))) fs)
                       ,@(mapcar (lambda (n) `(aot-lv-bit ,n)) ns))))
      `(progn
         (defun aot-lv-insn (insn)
           "the liveness's number of the instruction word INSN (the comment above): 0 a word of no instruction"
           (declare (type u64 insn))
           ,(core::decode-tree (isa-insn-list *aot-vn-isa*) 0
                               (lambda (i) (1+ (position i tab :key #'car)))
                               0))
         (defun aot-lv-flow (k) "0 on to the next word, 1 to its target, 2 to either, 3 out (every register live)"
           (declare (type u32 k))
           ,(by-k (lambda (e) (ecase (second e) (:next 0) (:jump 1) (:branch 2) (:exit 3)))))
         (defun aot-lv-target (k pc w) "where a jump of word W at PC goes" (declare (type u32 k) (type u64 pc w))
           ,(by-k (lambda (e) (if (third e)
                                  `(wrap 64 ,(sublis (cons (cons pc-place 'pc)
                                                           (mapcar (lambda (f) (cons (first f) (get (car e) (first f))))
                                                                   (insn-fields (car e))))
                                                     (third e) :test #'equal))
                                  0))))
         (defun aot-lv-uses (k w) "the registers word W reads, into *aot-lv-bits* (cleared first)"
           (declare (type u32 k) (type u64 w))
           (dotimes (j 4) (setf (aref *aot-lv-bits* j) 0))
           (case k ,@(loop for e in tab for k from 1
                           when (or (fourth e) (fifth e)) collect `(,k ,(bits (car e) (fourth e) (fifth e)))))
           nil)
         (defun aot-lv-defs (k w) "the registers word W writes, into *aot-lv-bits* (cleared first)"
           (declare (type u32 k) (type u64 w))
           (dotimes (j 4) (setf (aref *aot-lv-bits* j) 0))
           (case k ,@(loop for e in tab for k from 1
                           when (or (sixth e) (seventh e)) collect `(,k ,(bits (car e) (sixth e) (seventh e)))))
           nil)
         (defun aot-lv-exit (k w) "1 a call of the convention (*aot-vn-abi*), 2 a return of it, 0 another exit"
           (declare (type u32 k) (type u64 w))
           ,(by-k (lambda (e) (let ((x (ninth e)))
                                (cond ((eq x :call) 1)
                                      (x `(if (= ,(get (car e) x) ,(aot-lv-link)) 2 0))
                                      (t 0))))))
         (defun aot-lv-abi-bits (x)
           ,(format nil "the registers live past exit X (aot-lv-exit) by the convention, ~(~A~), into *aot-lv-bits*"
                    *aot-vn-abi*)
           (declare (type u32 x))
           ,@(loop for j below 4
                   collect `(setf (aref *aot-lv-bits* ,j)
                                  (if (= x 1)
                                      ,(reduce #'logior (mapcar (lambda (r) (if (= (ash r -6) j) (ash 1 (logand r 63)) 0))
                                                                (aot-lv-abi-numbers :call)))
                                      ,(reduce #'logior (mapcar (lambda (r) (if (= (ash r -6) j) (ash 1 (logand r 63)) 0))
                                                                (aot-lv-abi-numbers :return))))))
           nil)))))

(declaim (type (simple-array u64 (4)) *aot-lv-bits* *aot-lv-out*))
(defparameter *aot-lv-bits* (make-array 4 :element-type '(unsigned-byte 64) :initial-element 0)
  "a set of registers, a bit each: a word's reads or writes (aot-lv-uses, aot-lv-defs)")
(defparameter *aot-lv-out* (make-array 4 :element-type '(unsigned-byte 64) :initial-element 0)
  "the live-out of the word being read")

(defun aot-lv-bit (r)
  "register R into *aot-lv-bits*"
  (declare (type u64 r))
  (let ((k (ash (logand r 255) -6)))
    (declare (type u32 k))
    (setf (aref *aot-lv-bits* k) (logior (aref *aot-lv-bits* k) (ash 1 (logand r 63)))))
  nil)

(define-aot-lv)

(defconstant +aot-live-max+ #x400000 "the most words of a function its liveness holds: (+aot-out+ - +aot-live+) / 32")
(declaim (type u64 *aot-live-lo* *aot-live-hi*))
(defparameter *aot-live-lo* 0 "the code words whose live-ins +aot-live+ holds: from this one")
(defparameter *aot-live-hi* 0 "to this one, past the last; 0 none")

(defun aot-live-in (i k)
  "the K-th 64 registers of code word I's live-in"
  (declare (type u64 i) (type u32 k))
  (aot-word (+ +aot-live+ (* 32 (- i *aot-live-lo*)) (* 8 k))))

(defun aot-live-or (i)
  "code word I's live-in into *aot-lv-out*: every register where I is outside the function"
  (declare (type u64 i))
  (dotimes (k 4)
    (setf (aref *aot-lv-out* k)
          (if (and (>= i *aot-live-lo*) (< i *aot-live-hi*))
              (logior (aref *aot-lv-out* k) (aot-live-in i k))
              (ldb (byte 64 0) -1))))
  nil)

(defun aot-live-fn (lo hi)
  "the live-in registers of each code word from LO to HI, a function's (the comment above), worked out backward
   until none changes"
  (declare (type u64 lo hi))
  (setq *aot-live-lo* lo *aot-live-hi* 0)
  (when (> (- hi lo) +aot-live-max+)
    (host-write-string "cbcaot: the function at ") (host-write-hex (+ *aot-base* (* 8 lo)) 8)
    (host-write-string " has ") (host-write-udec (- hi lo))
    (host-write-string " words, past the ") (host-write-udec +aot-live-max+)
    (host-write-string " its liveness holds: aotopt takes every register live at its segments' ends")
    (host-newline)
    (return-from aot-live-fn nil))
  (dotimes (q (* 4 (- hi lo))) (aot-put-word (+ +aot-live+ (* 8 q)) 0))
  ;; the words of the function are its own while it is worked out: a successor outside it is every register
  (setq *aot-live-hi* hi)
  (let ((changed 1))
    (declare (type u8 changed))
    (loop while (= changed 1)
          do (setq changed 0)
             (dotimes (q (- hi lo))
               (let* ((i (- hi 1 q)) (pc (+ *aot-base* (* 8 i))) (w (aot-word (+ +aot-load+ (* 8 i))))
                      (k (aot-lv-insn w)) (flow (if (= k 0) 3 (aot-lv-flow k))) (x (if (= k 0) 0 (aot-lv-exit k w))))
                 (declare (type u64 i pc w) (type u32 k flow x))
                 (dotimes (j 4) (setf (aref *aot-lv-out* j) 0))
                 ;; a call or a return of the convention: what it leaves live past it
                 (when (and (= flow 3) (/= x 0))
                   (aot-lv-abi-bits x)
                   (dotimes (j 4) (setf (aref *aot-lv-out* j) (aref *aot-lv-bits* j))))
                 (when (or (= flow 0) (= flow 2))
                   (aot-live-or (+ i 1)))
                 (when (or (= flow 1) (= flow 2))
                   (let ((to (aot-lv-target k pc w)))
                     (declare (type u64 to))
                     (if (aot-code-p to)
                         (aot-live-or (floor (- to *aot-base*) 8))
                         (dotimes (j 4) (setf (aref *aot-lv-out* j) (ldb (byte 64 0) -1))))))
                 ;; live-in: the live-out but what it writes, and what it reads; out of the analysis, every register
                 ;; (a call declares it reads them all, and writes some after: none is dropped before it)
                 (aot-lv-defs k w)
                 (dotimes (j 4) (setf (aref *aot-lv-out* j) (logandc2 (aref *aot-lv-out* j) (aref *aot-lv-bits* j))))
                 (aot-lv-uses k w)
                 (when (and (= flow 3) (= x 0))
                   (dotimes (j 4) (setf (aref *aot-lv-bits* j) (ldb (byte 64 0) -1))))
                 (dotimes (j 4)
                   (let ((v (logior (aref *aot-lv-out* j) (aref *aot-lv-bits* j))) (at (+ +aot-live+ (* 32 (- i lo)) (* 8 j))))
                     (declare (type u64 v at))
                     (when (/= v (aot-word at))
                       (aot-put-word at v)
                       (setq changed 1))))))))
  nil)

(defun aot-fn-end (i)
  "past the last word of the function whose first word is code word I: the next function's first word"
  (declare (type u64 i))
  (let ((j (+ i 1)))
    (declare (type u64 j))
    (loop while (and (< j *aot-ncode*) (= (logand (mem-read 8 (+ +aot-mark+ j)) 4) 0)) do (setq j (+ j 1)))
    j))

(defconstant +aot-opt-max+ 64 "a segment's most words: a block's (block.lisp, +rec-max-insns+)")
(declaim (type (simple-array u32 (256)) *aot-opt-reg*)
         (type (simple-array u16 (16384)) *aot-opt-holder*)
         (type (simple-array u8 (64)) *aot-opt-kind* *aot-opt-dst*)
         (type (simple-array u32 (64)) *aot-opt-src* *aot-opt-ins*)
         (type (simple-array u32 (4)) *aot-opt-cls*)
         (type (simple-array u64 (64)) *aot-opt-imm*)
         (type u32 *aot-opt-mem* *aot-opt-nimm* *aot-opt-dropped* *aot-opt-copied*)
         (type u8 *aot-opt-failed*) (type (simple-array u64 (4)) *aot-opt-live*)
         (type u32 *aot-opt-fwd-k* *aot-opt-fwd-a* *aot-opt-fwd-v* *aot-opt-fwd-mem*) (type u64 *aot-opt-fwd-off*))
(defparameter *aot-opt-fwd-k* 0 "the last store's number (AOT-VN-INSN), 0 none: a load it names (AOT-VN-FWD) at
   the same address and the memory version it left reads its value")
(defparameter *aot-opt-fwd-a* 0 "its address register's class")
(defparameter *aot-opt-fwd-off* 0 "its immediate")
(defparameter *aot-opt-fwd-v* 0 "the class of the register it stored")
(defparameter *aot-opt-fwd-mem* 0 "the memory version it left")
(defparameter *aot-opt-failed* 0 "1: the store failed in this segment: its operands rewritten so far stand, nothing dropped")
(defparameter *aot-opt-live* (make-array 4 :element-type '(unsigned-byte 64) :initial-element 0)
  "a bit per register, read before its next write (the backward pass)")
(defparameter *aot-opt-reg* (make-array 256 :element-type '(unsigned-byte 32) :initial-element 0)
  "each register's class + 1 at the segment's word being read, 0 not read yet")
(defparameter *aot-opt-holder* (make-array 16384 :element-type '(unsigned-byte 16) :initial-element 256)
  "each class's first register that still holds it, 256 none")
(defparameter *aot-opt-kind* (make-array 64 :element-type '(unsigned-byte 8) :initial-element 0)
  "each word's: 0 kept as it is, 1 a copy of the source *aot-opt-src*, 2 a store, 3 its register holds its value")
(defparameter *aot-opt-dst* (make-array 64 :element-type '(unsigned-byte 8) :initial-element 0) "the register it writes")
(defparameter *aot-opt-src* (make-array 64 :element-type '(unsigned-byte 32) :initial-element 0))
(defparameter *aot-opt-ins* (make-array 64 :element-type '(unsigned-byte 32) :initial-element 0)
  "each word's number (AOT-VN-INSN)")
(defparameter *aot-opt-cls* (make-array 4 :element-type '(unsigned-byte 32) :initial-element 0)
  "the classes of the word's sources, in AOT-VN-SRC's order (*aot-vn-max-srcs*)")
(defparameter *aot-opt-imm* (make-array 64 :element-type '(unsigned-byte 64) :initial-element 0)
  "the segment's immediates, each a leaf once (+aot-opt-imm-leaf+ + its place)")
(defparameter *aot-opt-mem* 0 "the memory's version in the segment: a store moves it on")
(defparameter *aot-opt-nimm* 0)
(defparameter *aot-opt-dropped* 0 "words emptied, the whole image")
(defparameter *aot-opt-copied* 0 "words made a copy, the whole image")
(defconstant +aot-opt-mem-leaf+ 256 "the leaf of memory version v: 256 + v")
(defconstant +aot-opt-imm-leaf+ 65536 "the leaf of an immediate: 65536 + its place in *aot-opt-imm*")

(defun aot-opt-answer (status)
  "the store's question on a leaf answered until it is done -> the term's class, or 65535 when the store failed"
  (declare (type u32 status))
  (let ((st status))
    (declare (type u32 st))
    (loop
      (cond ((= st isel::+eg-done+) (return (isel::egc-result)))
            ((= st isel::+eg-ask-leaf+)
             (let ((x (isel::egc-ask-x)))
               (declare (type u32 x))
               ;; an immediate is static, a register or a memory version not; none folds
               (isel::egc-tell-leaf (if (>= x +aot-opt-imm-leaf+) 1 0) 0 0 0 0))
             (setq st (isel::egc-run)))
            (t (return 65535))))))

(defun aot-opt-reg-class (r)
  "the class of register R's value at the word being read: its leaf the first time"
  (declare (type u32 r))
  (when (= (aref *aot-opt-reg* r) 0)
    (let ((from (isel::egc-program)))
      (declare (type u32 from))
      (isel::egc-instruction isel::+ins-leaf+ r 0)
      (let ((c (aot-opt-answer (isel::egc-add from))))
        (declare (type u32 c))
        (setf (aref *aot-opt-reg* r) (+ c 1))
        (when (and (< c 16384) (= (aref *aot-opt-holder* c) 256)) (setf (aref *aot-opt-holder* c) r)))))
  (- (aref *aot-opt-reg* r) 1))

(defun aot-opt-imm-leaf (v)
  "the leaf of immediate V in the segment"
  (declare (type u64 v))
  (let ((k 0))
    (declare (type u32 k))
    (loop while (and (< k *aot-opt-nimm*) (/= (aref *aot-opt-imm* k) v)) do (setq k (+ k 1)))
    (when (= k *aot-opt-nimm*)
      (setf (aref *aot-opt-imm* k) v)
      (setq *aot-opt-nimm* (+ k 1)))
    (+ +aot-opt-imm-leaf+ k)))

(defun aot-opt-term (op n imm nimm mem)
  "the class of operation OP (AOT-VN-OP) on the classes *aot-opt-cls* 0 to N - 1, then the leaf of the immediate
   IMM when NIMM is 1 and the memory's version's when MEM is 1"
  (declare (type u32 op n mem) (type u64 imm) (type u8 nimm))
  (let ((from (isel::egc-program)) (m n))
    (declare (type u32 from m))
    (dotimes (j n) (isel::egc-instruction isel::+ins-class+ (aref *aot-opt-cls* j) 0))
    (when (= nimm 1) (isel::egc-instruction isel::+ins-leaf+ (aot-opt-imm-leaf imm) 0) (setq m (+ m 1)))
    (when (= mem 1) (isel::egc-instruction isel::+ins-leaf+ (+ +aot-opt-mem-leaf+ *aot-opt-mem*) 0) (setq m (+ m 1)))
    (isel::egc-op op 0 0)
    (isel::egc-instruction isel::+ins-node+ op m)
    (aot-opt-answer (isel::egc-add from))))

(defun aot-opt-live (r v)
  "register R read before its next write (V 1) or not (0)"
  (declare (type u64 r) (type u8 v))
  (let ((k (ash (logand r 255) -6)) (m (ash 1 (logand r 63))))
    (declare (type u32 k) (type u64 m))
    (setf (aref *aot-opt-live* k) (if (= v 1) (logior (aref *aot-opt-live* k) m) (logandc2 (aref *aot-opt-live* k) m))))
  nil)

(defun aot-opt-live-p (r)
  (declare (type u64 r))
  (logbitp (logand r 63) (aref *aot-opt-live* (ash (logand r 255) -6))))

(defun aot-opt-value (k w)
  "the class of the value word W (number K) computes, its sources' classes in *aot-opt-cls*: the last store's
   value where it reads it back (AOT-VN-FWD), its source's where it is a copy, else its term"
  (declare (type u32 k) (type u64 w))
  (let ((f (if (and (/= *aot-opt-fwd-k* 0) (= (aot-vn-load k) 1) (= *aot-opt-fwd-mem* *aot-opt-mem*)
                    (= (aref *aot-opt-cls* 0) *aot-opt-fwd-a*) (= (aot-vn-imm k w) *aot-opt-fwd-off*)
                    (< *aot-opt-fwd-v* 16384))
               (aot-vn-fwd k *aot-opt-fwd-k*)
               0))
        (copy (aot-vn-copy k)))
    (declare (type u32 f copy))
    (cond ((= f 1) *aot-opt-fwd-v*)
          ((> f 1) (setf (aref *aot-opt-cls* 0) *aot-opt-fwd-v*) (aot-opt-term (- f 1) 1 0 0 0))
          ((or (= copy 1) (and (= copy 2) (= (aot-vn-imm k w) 0))) (aref *aot-opt-cls* (aot-vn-copy-src k)))
          (t (aot-opt-term (aot-vn-op k) (aot-vn-nsrc k) (aot-vn-imm k w) (aot-vn-imm-p k) (aot-vn-load k))))))

(defun aot-opt-segment (lo n)
  "the N words from code word LO (the comment above)"
  (declare (type u32 lo n))
  ;; the last segment's classes, which this e-graph numbers again from 0, hold nothing here
  (dotimes (c (min (isel::egc-classes) 16384)) (setf (aref *aot-opt-holder* c) 256))
  (isel::egc-reset)
  (dotimes (r 256) (setf (aref *aot-opt-reg* r) 0))
  (setq *aot-opt-mem* 0 *aot-opt-nimm* 0 *aot-opt-failed* 0 *aot-opt-fwd-k* 0)
  ;; forward: classes, operands to their first holder, repeats made copies
  (dotimes (i n)
    (when (= *aot-opt-failed* 0)
    (let* ((at (+ +aot-load+ (* 8 (+ lo i)))) (w (aot-word at)) (k (aot-vn-insn w)) (kind (aot-vn-kind k))
           (ns (aot-vn-nsrc k)) (d (if (= kind 1) (aot-vn-dst k w) 0)) (nw w) (c 65535))
      (declare (type u64 at w d nw) (type u32 k ns c) (type u8 kind))
      (setf (aref *aot-opt-kind* i) 0 (aref *aot-opt-dst* i) d (aref *aot-opt-ins* i) k)
      (when (= k 0)
        (setq *aot-opt-failed* 1))
      ;; the sources: each its class, read as its class's first holder (a field that names the destination too stays)
      (dotimes (j ns)
        (let* ((r (aot-vn-src k j w)) (cl (aot-opt-reg-class r)))
          (declare (type u64 r) (type u32 cl))
          (setf (aref *aot-opt-cls* j) cl)
          (if (>= cl 16384)
              (setq *aot-opt-failed* 1)
              (let ((h (aref *aot-opt-holder* cl)))
                (declare (type u16 h))
                (when (and (< h 256) (/= h r) (= (aot-vn-src-is-dst k j) 0))
                  (setq nw (aot-vn-set-src k j nw h)))))))
      (when (/= nw w) (aot-put-word at nw))
      (when (= *aot-opt-failed* 0)
        (if (= kind 2)
            ;; a store: memory's next version; the address's class and immediate and the stored value's class kept
            (progn (setf (aref *aot-opt-kind* i) 2)
                   (setq *aot-opt-mem* (+ *aot-opt-mem* 1))
                   (setq *aot-opt-fwd-k* k *aot-opt-fwd-a* (aref *aot-opt-cls* 0) *aot-opt-fwd-off* (aot-vn-imm k w)
                         *aot-opt-fwd-v* (aref *aot-opt-cls* (- ns 1)) *aot-opt-fwd-mem* *aot-opt-mem*))
            (progn
              (setq c (aot-opt-value k w))
              (if (>= c 16384)
                  ;; the store failed (full): what was rewritten stands, each a register that held the value
                  (setq *aot-opt-failed* 1)
                  (let ((h (aref *aot-opt-holder* c)) (old (aref *aot-opt-reg* d)))
                    (declare (type u16 h) (type u32 old))
                    ;; a value a register already holds: a copy from it (or nothing to do, d holding it)
                    (when (and (< h 256) (/= h d))
                      (setf (aref *aot-opt-kind* i) 1 (aref *aot-opt-src* i) h))
                    (when (and (< h 256) (= h d))
                      (setf (aref *aot-opt-kind* i) 3))
                    ;; d's old value: d no longer holds it
                    (when (and (/= old 0) (< (- old 1) 16384) (= (aref *aot-opt-holder* (- old 1)) d))
                      (setf (aref *aot-opt-holder* (- old 1)) 256))
                    (setf (aref *aot-opt-reg* d) (+ c 1))
                    (when (= (aref *aot-opt-holder* c) 256) (setf (aref *aot-opt-holder* c) d))))))))))
  (when (= *aot-opt-failed* 1)
    (return-from aot-opt-segment nil))
  ;; backward: the registers live past the segment (its function's liveness; every one outside a function); a
  ;; write no kept word reads before the next one is dropped
  (let ((e (+ lo n)))
    (declare (type u64 e))
    (dotimes (k 4)
      (setf (aref *aot-opt-live* k)
            (if (and (>= e *aot-live-lo*) (< e *aot-live-hi*)) (aot-live-in e k) (ldb (byte 64 0) -1)))))
  (dotimes (q0 n)
    (let* ((q (- n 1 q0)) (at (+ +aot-load+ (* 8 (+ lo q)))) (w (aot-word at)) (k (aref *aot-opt-ins* q))
           (ns (aot-vn-nsrc k)) (kind (aref *aot-opt-kind* q)) (d (aref *aot-opt-dst* q)))
      (declare (type u32 q k ns) (type u64 at w d) (type u8 kind))
      (cond ((= kind 2)                                                ; a store: kept
             (dotimes (j ns) (aot-opt-live (aot-vn-src k j w) 1)))
            ((or (= kind 3) (not (aot-opt-live-p d)))                   ; d holds it already, or nobody reads it
             (mem-write 8 (+ +aot-mark+ (+ lo q)) (logior (mem-read 8 (+ +aot-mark+ (+ lo q))) 8))
             (setq *aot-opt-dropped* (+ *aot-opt-dropped* 1)))
            ((= kind 1)                                                ; a copy from its holder
             (let ((src (aref *aot-opt-src* q)))
               (declare (type u32 src))
               (aot-put-word at (aot-vn-copy-word d src))
               (setq *aot-opt-copied* (+ *aot-opt-copied* 1))
               (aot-opt-live d 0) (aot-opt-live src 1)))
            (t
             (aot-opt-live d 0)
             (dotimes (j ns) (aot-opt-live (aot-vn-src k j w) 1))))))
  nil)

(defun aot-opt-all ()
  "every segment of the code simplified (the comment above): a segment runs from a word to the next place a
   block may start (+aot-mark+ bit 0) or an instruction it does not model, which ends it; each function's
   liveness worked out at its first word (+aot-mark+ bit 2)"
  (setq *aot-live-lo* 0 *aot-live-hi* 0)
  (let ((lo 0) (n 0))
    (declare (type u32 lo n))
    (dotimes (i *aot-ncode*)
      (let* ((k (aot-vn-insn (aot-word (+ +aot-load+ (* 8 i))))) (m (mem-read 8 (+ +aot-mark+ i))))
        (declare (type u32 k) (type u8 m))
        (when (and (> n 0) (or (/= (logand m 1) 0) (= k 0) (>= n +aot-opt-max+)))
          (when (> n 1) (aot-opt-segment lo n))
          (setq n 0))
        (when (/= (logand m 4) 0)
          (aot-live-fn i (aot-fn-end i)))
        (if (/= k 0)
            (progn (when (= n 0) (setq lo i)) (setq n (+ n 1)))
            (setq n 0))))
    (when (> n 1) (aot-opt-segment lo n)))
  nil)

;;; ---- a function's frame ------------------------------------------------------------------------------
;;; The blocks of one function of the symbol table share a frame: the same callee-saved registers pushed and
;;; the same guest registers in the alias registers (the function's most used, *rec-aot-plan*), so that a jump
;;; between them goes past the target's prologue with the aliases as they are; an exit from the frame (a call,
;;; a return, the runtime, another function) stores every alias first. A block is still entered from outside
;;; (the runtime, a thunk, the table of jr and callr) at its entry, whose prologue loads them.

(declaim (type u64 *aot-fn-lo* *aot-fn-hi*) (type u32 *aot-fn-k*))
(defparameter *aot-fn-lo* 0 "the frame's function: its first word's address")
(defparameter *aot-fn-hi* 0 "past its last word")
(defparameter *aot-fn-k* 0 "its blocks' prologue length, 0 before its first block")

(defun aot-reg-use (r)
  "a use of guest register R in the frame's count (at +aot-uses+)"
  (declare (type u64 r))
  (let ((p (+ +aot-uses+ (* 4 (logand r 255)))))
    (declare (type u64 p))
    (mem-write 32 p (+ (mem-read 32 p) 1)))
  nil)

(defun aot-frame-begin (i)
  "the frame of the function whose first word is code word I: its extent, up to the next function's first
   word, and its plan: each of its registers counted by the fields its instructions read and write (xcc's
   shapes, tools/xcc/lower.c), the most used to the alias registers"
  (declare (type u32 i))
  (let ((j (aot-fn-end i)))
    (declare (type u64 j))
    (setq *aot-fn-lo* (+ *aot-base* (* 8 i)) *aot-fn-hi* (+ *aot-base* (* 8 j)) *aot-fn-k* 0 *rec-aot-frame* 1)
    (dotimes (r 256) (mem-write 32 (+ +aot-uses+ (* 4 r)) 0))
    (dotimes (q (- j i))
      (let* ((w (aot-word (+ +aot-load+ (* 8 (+ i q))))) (op (ldb (byte 8 56) w))
             (d (ldb (byte 8 32) w)) (a (ldb (byte 8 16) w)) (b (ldb (byte 8 0) w)))
        (declare (type u64 w d a b) (type u8 op))
        (cond ((or (and (>= op #x01) (<= op #x0D)) (and (>= op #x10) (<= op #x15)) (and (>= op #x24) (<= op #x29))
                   (and (>= op #x40) (<= op #x43)) (and (>= op #x48) (<= op #x4B)))
               (aot-reg-use d) (aot-reg-use a) (aot-reg-use b))            ; d, a, b
              ((or (= op #x18) (= op #x19) (= op #x22) (= op #x44) (and (>= op #x4C) (<= op #x50))
                   (= op #x1C) (= op #x20))
               (aot-reg-use d) (aot-reg-use a))                            ; d, a (addi, ld: an immediate)
              ((= op #x21) (aot-reg-use a) (aot-reg-use b))                ; st: base, value
              ((= op #x23) (aot-reg-use a) (aot-reg-use b))                ; stl
              ((or (= op #x1A) (= op #x1B) (= op #x31) (= op #x32)) (aot-reg-use d)) ; li lih bnz bz
              ((or (= op #x34) (= op #x35)) (aot-reg-use a)))))            ; callr jr
    (dotimes (k 16) (setf (aref *rec-aot-plan* k) 65535))
    (dotimes (k *rec-nalias*)
      (let ((best 256) (most 1))
        (declare (type u32 best most))
        (dotimes (r 256)
          (let ((c (mem-read 32 (+ +aot-uses+ (* 4 r)))))
            (declare (type u32 c))
            (when (> c most) (setq best r most c))))
        (when (< best 256)
          (setf (aref *rec-aot-plan* k) best)
          (mem-write 32 (+ +aot-uses+ (* 4 best)) 0)))))
  nil)

(defun aot-run (arg exec)
  "the object of the image named by command-line argument ARG to stdout; with EXEC (an argument's index, not
   #xFFFFFFFF), the executable into the file it names (elfexe.lisp) -> the process's status"
  (declare (type u32 arg exec))
  (when (= (aot-load arg) 0)
    (return-from aot-run 2))
  (elfout:elf-reset +aot-text+ +aot-data+ +aot-strtab+ (- +aot-data+ +aot-text+) (- +aot-strtab+ +aot-data+)
                    (- +aot-mark+ +aot-strtab+) (aot-elf-machine))
  (setq *aot-step-sym* (aot-step-symbol))
  ;; .data: the table, the image's words, the descriptor
  (setq *aot-table-off* 0)
  (dotimes (i (* 4 *aot-ncode*)) (elfout:elf-data-byte 0))
  (let ((image elfout:*elf-ndata*))
    (dotimes (i (* 8 *aot-words*)) (elfout:elf-data-byte (mem-read 8 (+ +aot-load+ i))))
    (loop while (/= (logand elfout:*elf-ndata* 7) 0) do (elfout:elf-data-byte 0))
    (let ((desc elfout:*elf-ndata*))
      (aot-data-word *aot-base*) (aot-data-word *aot-entry*) (aot-data-word *aot-words*)
      (aot-data-word *aot-ncode*) (aot-data-word *aot-bss*) (aot-data-word *aot-tls-size*)
      (aot-data-word *aot-tls-init*) (aot-data-word *aot-tls-init-size*)
      (setq *aot-table-sym* (aot-symbol "cbc_aot_table" elfout:+elf-data+ 0 (* 4 *aot-ncode*) elfout:+elf-object+ 1))
      (aot-symbol "cbc_aot_image" elfout:+elf-data+ image (* 8 *aot-words*) elfout:+elf-object+ 1)
      (aot-symbol "cbc_aot_desc" elfout:+elf-data+ desc 64 elfout:+elf-object+ 1)
      (setq *aot-text-sym* (aot-symbol "cbc_aot_text" elfout:+elf-text+ 0 0 elfout:+elf-func+ 1))
      (aot-host-objects image)))
  ;; the image's home: pages of .bss the runtime maps the image's own over (runtime.c), so that its objects
  ;; have names the host links to (an image without an entry: aot-data-symbols)
  (let ((home (elfout:elf-bss (aot-home-size) 4096)))
    (declare (type u32 home))
    (aot-symbol "cbc_aot_home" elfout:+elf-bss+ home (aot-home-size) elfout:+elf-object+ 1)
    (when (= *aot-entry* 0)
      (aot-data-symbols home)))
  (aot-mark-all)
  (aot-opt-all)
  (setq *rec-aot* 1 *rec-chain* 0 *rec-aot-frame* 0)
  (dotimes (i *aot-ncode*)
    (let ((m (mem-read 8 (+ +aot-mark+ i))))
      (declare (type u8 m))
      (when (/= (logand m 4) 0)
        (aot-frame-begin i))
      (when (/= (logand m 1) 0)
        (rec-translate (+ *aot-base* (* 8 i))))))
  (setq *rec-aot* 0 *rec-aot-frame* 0)
  (aot-link-all)
  (aot-names)
  (aot-fns)
  (if (= *aot-bad* 1)
      2
      (if (/= exec #xFFFFFFFF)
          (aot-exec exec)
          (let ((size (elfout:elf-write +aot-out+ (- +aot-top+ +aot-out+))))
            (if (= size 0)
                2
                (progn (lib::host-write-bytes +aot-out+ size) 0))))))
