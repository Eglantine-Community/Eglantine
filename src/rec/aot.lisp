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
  (loop while (/= (logand elfout:*elf-ntext* 15) 0) do (elfout:elf-text-byte #xCC))
  (let ((at elfout:*elf-ntext*))
    (declare (type u32 at))
    (dotimes (i *rec-pos*) (elfout:elf-text-byte (aref *rec-code* i)))
    ;; each a rel32: a call of the step (kind 0), a call effect's entry (1, its address noted: the runtime's
    ;; aot_ name of it) or a host function (2, its symbol noted), a relocation; a jump to another block (3,
    ;; its pc noted), patched once every block has its place (aot-link-all); the address of cbc_aot_table or
    ;; cbc_aot_text (4, its symbol noted), a PC32 relocation
    (dotimes (k *rec-aot-nrel*)
      (let ((kind (aref *rec-aot-rel-kind* k)))
        (cond ((and (= kind 1) (= (aot-call-symbol (aref *rec-aot-rel-addr* k)) 0))
               (aot-refuse-start) (host-write-string "the block at ") (host-write-hex key 8)
               (host-write-string " calls the entry at ") (host-write-hex (aref *rec-aot-rel-addr* k) 16)
               (host-write-string ", no call effect of the bitcode's") (host-newline))
              ((= kind 1)
               (elfout:elf-reloc elfout:+elf-text+ (+ at (aref *rec-aot-rel-pos* k))
                                 (aot-call-symbol (aref *rec-aot-rel-addr* k))
                                 elfout:+r-x86-64-plt32+ (ldb (byte 64 0) -4)))
              ((= kind 3)
               (aot-fix (+ at (aref *rec-aot-rel-pos* k)) (aref *rec-aot-rel-addr* k)))
              ((= kind 5)
               (aot-fix (+ at (aref *rec-aot-rel-pos* k)) (aref *rec-aot-rel-addr* k) *aot-fn-k*))
              ((= kind 4)
               (elfout:elf-reloc elfout:+elf-text+ (+ at (aref *rec-aot-rel-pos* k)) (wrap 32 (aref *rec-aot-rel-addr* k))
                                 elfout:+r-x86-64-pc32+ (ldb (byte 64 0) -4)))
              (t
               (elfout:elf-reloc elfout:+elf-text+ (+ at (aref *rec-aot-rel-pos* k))
                                 (if (= kind 0) *aot-step-sym* (wrap 32 (aref *rec-aot-rel-addr* k)))
                                 elfout:+r-x86-64-plt32+ (ldb (byte 64 0) -4))))))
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

(defun aot-int-reg (k)
  "SysV's integer argument K: rdi rsi rdx rcx r8 r9"
  (declare (type u8 k))
  (case k (0 7) (1 6) (2 2) (3 1) (4 8) (t 9)))

(defun aot-extend-rax (r)
  "rax's low bits extended to 64 by the result class R (tools/xcc/README.md, Calls of the host)"
  (declare (type u8 r))
  (cond ((= r (aot-ch #\b)) (rec-x86 (rec-form movsx.r64.r/m8) 0 0 0 0))
        ((= r (aot-ch #\B)) (rec-x86 (rec-form movzx.r32.r/m8) 0 0 0 0))
        ((= r (aot-ch #\h)) (rec-x86 (rec-form movsx.r64.r/m16) 0 0 0 0))
        ((= r (aot-ch #\H)) (rec-x86 (rec-form movzx.r32.r/m16) 0 0 0 0))
        ((= r (aot-ch #\w)) (rec-x86 (rec-form movsxd.r64.r/m32) 0 0 0 0))
        ((= r (aot-ch #\W)) (rec-x86 (rec-form mov.r32.r/m32) 0 0 0 0)))
  nil)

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
  "before an exit from a function's frame: every alias stored (another block of the frame may have written it)"
  (when (= *rec-aot-frame* 1)
    (setq *rec-dirty* (1- (ash 1 *rec-nalias*)))
    (rec-flush-dirty))
  nil)

(defun aot-link (pc)
  "the jump to the block at PC: within the function's frame past its prologue, the aliases kept; else to its
   entry, which takes the state in rdi and the memory in rsi, the aliases stored and this frame undone"
  (declare (type u64 pc))
  (when (aot-frame-p pc)
    (rec-x86 (rec-form jmp.rel32) 0 0 0 0)
    (rec-aot-note pc 5)
    (return-from aot-link nil))
  (aot-frame-store)
  (rec-mov 7 (rec-reg :context))
  (rec-mov 6 (rec-reg :membase))
  (rec-emit-pops)
  (rec-x86 (rec-form jmp.rel32) 0 0 0 0)
  (rec-aot-note pc 3)
  nil)

(defun aot-link-if (pc)
  "the jump to the block at PC when the stored next pc (rax) is PC"
  (declare (type u64 pc))
  (rec-x86 (rec-form cmp.r/m64.imm32) 0 0 0 pc)
  (rec-x86 (rec-form jne.rel8) 0 0 0 0)
  (let ((skip *rec-pos*))
    (declare (type u32 skip))
    (aot-link pc)
    (setf (aref *rec-code* (- skip 1)) (- *rec-pos* skip)))
  nil)

(defun aot-link-indirect ()
  "the jump to the block cbc_aot_table names at the stored next pc (rax), when one starts there: rcx the
   word's index, ecx its entry (its offset in .text + 1), rdx the block; past the code or 0: on to what
   follows (the return)"
  (aot-frame-store)
  (rec-x86 (rec-form mov.r64.r/m64) 1 0 0 0)
  (rec-x86 (rec-form sub.r/m64.imm32) 0 1 0 *aot-base*)
  (rec-x86 (rec-form cmp.r/m64.imm32) 0 1 0 (* 8 *aot-ncode*))
  (rec-x86 (rec-form jae.rel32) 0 0 0 0)
  (let ((past *rec-pos*) (none 0))
    (declare (type u32 past none))
    (rec-x86 (rec-form shr.r/m64.imm8) 0 1 0 3)
    (rec-emit-m (rec-form lea.r64.m) 2 16 (rec-no-index) 1 0 0 0)
    (rec-aot-note *aot-table-sym* 4)
    (rec-emit-m (rec-form mov.r32.r/m32) 1 2 1 4 0 0 0)
    (rec-x86 (rec-form test.r/m32.r32) 1 1 0 0)
    (rec-x86 (rec-form je.rel32) 0 0 0 0)
    (setq none *rec-pos*)
    (rec-emit-m (rec-form lea.r64.m) 2 16 (rec-no-index) 1 0 0 0)
    (rec-aot-note *aot-text-sym* 4)
    (rec-emit-m (rec-form lea.r64.m) 2 2 1 1 -1 0 0)
    (rec-mov 7 (rec-reg :context))
    (rec-mov 6 (rec-reg :membase))
    (rec-emit-pops)
    (rec-x86 (rec-form jmp.r/m64) 0 2 0 0)
    (rec-patch-rel32 past)
    (rec-patch-rel32 none))
  nil)

(defun rec-aot-end (pc n)
  (declare (type u64 pc) (type u32 n))
  (if (= *rec-npc-set* 0)
      (if (aot-code-p pc)
          (aot-link pc)
          (progn (aot-frame-store) (rec-x86 (rec-form mov.r32.imm32) 0 0 0 n) (rec-emit-epilogue)))
      (let* ((w *rec-insn-word*) (at *rec-insn-pc*) (op (ldb (byte 8 56) w))
             (target (wrap 64 (+ at (sext 32 (ldb (byte 32 0) w))))))
        (declare (type u64 w at target) (type u8 op))
        ;; br bnz bz call: the target; bnz bz: the fallthrough too
        (when (and (>= op #x30) (<= op #x33) (aot-code-p target))
          (aot-link-if target))
        (when (and (or (= op #x31) (= op #x32)) (aot-code-p (+ at 8)))
          (aot-link-if (+ at 8)))
        (when (or (= op #x34) (= op #x35))
          (aot-link-indirect))
        (aot-frame-store)
        (rec-x86 (rec-form mov.r32.imm32) 0 0 0 n)
        (rec-emit-epilogue)))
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
          (let ((rel (wrap 32 (- (+ (- e 1) (aref *aot-fix-add* k)) (+ at 4)))))
            (declare (type u32 rel))
            (dotimes (i 4) (mem-write 8 (+ +aot-text+ at i) (ldb (byte 8 (* 8 i)) rel)))))))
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

(defun aot-go (pc n)
  "on to the block at PC from the end of a block cbcaot writes itself, N instructions run: a block of the
   code by aot-link; out of the code, back to the runtime with pc and npc in the state, the aliases stored"
  (declare (type u64 pc) (type u32 n))
  (if (aot-code-p pc)
      (aot-link pc)
      (progn (rec-store-pc (rec-pc-off) pc)
             (rec-store-pc (rec-npc-off) pc)
             (aot-frame-store)
             (rec-x86 (rec-form mov.r32.imm32) 0 0 0 n)
             (rec-emit-epilogue)))
  nil)

;; br, bnz and bz in a function's frame, the block's last instruction: the jumps themselves, to the target's
;; block and (bnz, bz) on to the next word's, within the frame past the prologue with no pc in the state
;; (aot-link), instead of the plan's next pc stored and compared
(defun rec-aot-branch (pc i insn)
  (declare (type u64 pc insn) (type u32 i))
  (let ((op (ldb (byte 8 56) insn)) (target (wrap 64 (+ pc (sext 32 (ldb (byte 32 0) insn)))))
        (fall (wrap 64 (+ pc 8))) (n (+ i 1)))
    (declare (type u8 op) (type u64 target fall) (type u32 n))
    (if (= op #x30)
        (aot-go target n)
        (let ((x (rec-gpr-in (ldb (byte 8 32) insn))))
          (declare (type u8 x))
          (rec-x86 (rec-form test.r/m64.r64) x x 0 0)
          (if (aot-frame-p target)
              (progn (rec-x86 (if (= op #x31) (rec-form jne.rel32) (rec-form je.rel32)) 0 0 0 0)
                     (rec-aot-note target 5))
              (progn (rec-x86 (if (= op #x31) (rec-form je.rel32) (rec-form jne.rel32)) 0 0 0 0)
                     (let ((over *rec-pos*))
                       (declare (type u32 over))
                       (aot-go target n)
                       (rec-patch-rel32 over))))
          (aot-go fall n)))
    (setq *rec-aot-ended* 1))
  nil)

(defun aot-atomic-m (form reg)
  "FORM with REG and the memory operand [membase + rdx]"
  (declare (type u32 form) (type u8 reg))
  (rec-emit-m form reg (rec-reg :membase) 2 1 0 0 0)
  nil)

;; cas, amoadd, amoand, amoor, amoxor, amoxchg (W bits, wc 0 to 3 for 8 to 64) and fence, seq_cst: the
;; address in rdx, then lock cmpxchg (rax the value rd expects, rcx rb), lock xadd, xchg (locked by
;; itself), a lock cmpxchg loop for AND, OR and XOR (rsi rb), or mfence; rd the old W bits, zero-extended.
;; The state is exact around it (the flush, the aliases loaded again)
(defun rec-aot-atomic (insn)
  (declare (type u64 insn))
  (let ((op (ldb (byte 8 56) insn)) (wc (ldb (byte 4 52) insn))
        (rd (ldb (byte 8 32) insn)) (ra (ldb (byte 8 16) insn)) (rb (ldb (byte 8 0) insn)))
    (declare (type u8 op wc rd ra rb))
    (rec-flush-dirty)
    (if (= op #x2A)
        (rec-x86 (rec-form mfence) 0 0 0 0)
        (progn
          (rec-load-gpr 2 ra)
          (cond ((= op #x24)
                 (rec-load-gpr 0 rd) (rec-load-gpr 1 rb)
                 (rec-x86 (rec-form lock) 0 0 0 0)
                 (aot-atomic-m (case wc (0 (rec-form cmpxchg.r/m8.r8)) (1 (rec-form cmpxchg.r/m16.r16))
                                 (2 (rec-form cmpxchg.r/m32.r32)) (t (rec-form cmpxchg.r/m64.r64))) 1))
                ((= op #x25)
                 (rec-load-gpr 0 rb)
                 (rec-x86 (rec-form lock) 0 0 0 0)
                 (aot-atomic-m (case wc (0 (rec-form xadd.r/m8.r8)) (1 (rec-form xadd.r/m16.r16))
                                 (2 (rec-form xadd.r/m32.r32)) (t (rec-form xadd.r/m64.r64))) 0))
                ((= op #x29)
                 (rec-load-gpr 0 rb)
                 (aot-atomic-m (case wc (0 (rec-form xchg.r/m8.r8)) (1 (rec-form xchg.r/m16.r16))
                                 (2 (rec-form xchg.r/m32.r32)) (t (rec-form xchg.r/m64.r64))) 0))
                (t
                 (rec-load-gpr 6 rb)
                 (aot-atomic-m (case wc (0 (rec-form movzx.r32.r/m8)) (1 (rec-form movzx.r32.r/m16))
                                 (2 (rec-form mov.r32.r/m32)) (t (rec-form mov.r64.r/m64))) 0)
                 (let ((again *rec-pos*))
                   (declare (type u32 again))
                   (rec-x86 (rec-form mov.r64.r/m64) 1 0 0 0)
                   (rec-x86 (case op (#x26 (rec-form and.r/m64.r64)) (#x27 (rec-form or.r/m64.r64))
                              (t (rec-form xor.r/m64.r64)))
                            6 1 0 0)
                   (rec-x86 (rec-form lock) 0 0 0 0)
                   (aot-atomic-m (case wc (0 (rec-form cmpxchg.r/m8.r8)) (1 (rec-form cmpxchg.r/m16.r16))
                                   (2 (rec-form cmpxchg.r/m32.r32)) (t (rec-form cmpxchg.r/m64.r64))) 1)
                   (rec-x86 (rec-form jne.rel8) 0 0 0 0)
                   (setf (aref *rec-code* (- *rec-pos* 1)) (ldb (byte 8 0) (- again *rec-pos*))))))
          (case wc
            (0 (rec-x86 (rec-form movzx.r32.r/m8) 0 0 0 0))
            (1 (rec-x86 (rec-form movzx.r32.r/m16) 0 0 0 0))
            (2 (rec-x86 (rec-form mov.r32.r/m32) 0 0 0 0)))
          (rec-store-gpr rd 0)))
    (rec-load-hot)
    nil))

;; hcall K at PC: the arguments from r0 to r7 of the state (exact after the flush; the host registers that
;; hold aliases are not read, as an argument register may be one) into the SysV registers the signature
;; says, the call (a PLT32 relocation to the name), the result into r0, extended by its class. Context
;; (r10) is no argument register; membase (r9) is pushed with it, which keeps rsp aligned. hcall ends its
;; block: the translator ends it after this, at the next word
(defun rec-aot-hcall (pc i insn)
  (declare (type u64 pc insn) (type u32 i) (ignore i))
  (let ((k (ldb (byte 32 0) insn)))
    (when (>= k *aot-nhosts*)
      (aot-refuse-start) (host-write-string "hcall ") (host-write-udec k) (host-write-string " at ")
      (host-write-hex pc 8) (host-write-string ": the host table has ") (host-write-udec *aot-nhosts*)
      (host-write-string " entries") (host-newline)
      (return-from rec-aot-hcall nil))
    (let* ((e (aot-image-at (+ *aot-hosts* (* 24 k)))) (sig (aot-image-at (aot-word (+ e 8))))
           (nsig (aot-strlen sig)) (ni 0) (nf 0) (a 2))
      (declare (type u8 ni nf) (type u32 a))
      (when (= (mem-read 8 sig) (aot-ch #\*))
        (aot-refuse-start) (host-write-string "hcall ") (host-write-udec k) (host-write-string " at ")
        (host-write-hex pc 8) (host-write-string ": entry ") (host-write-udec k)
        (host-write-string " of the host table is an object") (host-newline)
        (return-from rec-aot-hcall nil))
      (rec-flush-dirty)
      (rec-x86 (rec-form push.r64) 0 (rec-reg :membase) 0 0)
      (rec-x86 (rec-form push.r64) 0 (rec-reg :context) 0 0)
      (loop
        (when (>= a nsig) (return))
        (let ((c (mem-read 8 (+ sig a))) (g (- a 2)))
          (declare (type u8 c) (type u16 g))
          (cond ((= c (aot-ch #\i))
                 (rec-load-gpr (aot-int-reg ni) g) (setq ni (+ ni 1)))
                ((= c (aot-ch #\d))
                 (rec-x86-ctx (rec-form movq.xmm.xmm/m64) nf (rec-gpr-off g)) (setq nf (+ nf 1)))
                ((= c (aot-ch #\f))
                 (rec-x86-ctx (rec-form movd.xmm.r/m32) nf (rec-gpr-off g)) (setq nf (+ nf 1)))))
        (setq a (+ a 1)))
      (rec-x86 (rec-form call.rel32) 0 0 0 0)
      (rec-aot-note (aot-host-symbol k) 2)
      (rec-x86 (rec-form pop.r64) 0 (rec-reg :context) 0 0)
      (rec-x86 (rec-form pop.r64) 0 (rec-reg :membase) 0 0)
      (let ((r (mem-read 8 sig)))
        (declare (type u8 r))
        (cond ((= r (aot-ch #\i)) (rec-store-gpr 0 0))
              ((= r (aot-ch #\d)) (rec-x86-ctx (rec-form movq.xmm/m64.xmm) 0 (rec-gpr-off 0)))
              ((= r (aot-ch #\f))
               (rec-x86 (rec-form movd.r/m32.xmm) 0 0 0 0)   ; movd eax, xmm0: the high half cleared
               (rec-store-gpr 0 0))
              ((= r (aot-ch #\v)) nil)
              (t (aot-extend-rax r) (rec-store-gpr 0 0))))
      (rec-load-hot)
      nil)))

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
                          elfout:+r-x86-64-64+ 0))))
  nil)

(defmacro aot-text (&rest bs)
  `(progn ,@(mapcar (lambda (b) `(elfout:elf-text-byte ,b)) bs) nil))

;;; ---- the host's ways into the image's functions ---------------------------------------------------
;;; A host calls an image's function by a thunk's name (an image without an entry exports its functions) or
;;; by the address the bitcode gave it (a kit hands its recompiler the steps its blocks call), the function's
;;; own: the runtime writes `call [rip+slot]` over the function's first word in the image's memory, the slot
;;; naming cbc_aot_enter and the function's descriptor (runtime.c). cbc_aot_fns holds their number, then
;;; each descriptor: the function's address, its signature (the host table's letters) and its name, each
;;; ended by a zero, the whole to a multiple of 8; a thunk's is one of them.

;; A thunk, for each function of an image without an entry that the symbol table gives a signature: the
;; SysV registers saved below rsp (rdi to r9, then xmm0 to xmm7), then cbc_aot_call (runtime.c) with the
;; function's descriptor and their address, which runs it on the thread's state; r0 back in rax and in
;; xmm0. 106 bytes:
;;   sub rsp, 120; mov [rsp+8k], rdi .. r9; movsd [rsp+48+8k], xmm0 .. xmm7; lea rdi, [rip+desc];
;;   mov rsi, rsp; call cbc_aot_call; movq xmm0, rax; add rsp, 120; ret
(defun aot-thunk (desc name nlen sig nsig data call)
  "the thunk of the function whose descriptor is at DESC of .data (its name at NAME, NLEN bytes, its
   signature at SIG, NSIG bytes), DATA and CALL the symbols of .data and cbc_aot_call; a function whose
   arguments SysV passes on the stack has none, which is said"
  (declare (type u64 name sig) (type u32 desc nlen nsig data call))
  (let ((ni 0))
    (declare (type u32 ni))
    (dotimes (j nsig) (when (= (mem-read 8 (+ sig j)) (aot-ch #\i)) (setq ni (+ ni 1))))
    ;; the result's class counts if it is i: one fewer argument
    (when (= (mem-read 8 sig) (aot-ch #\i)) (setq ni (- ni 1)))
    (when (> ni 6)
      (host-write-string "cbcaot: no thunk for ")
      (dotimes (j nlen) (run:host-write-char (mem-read 8 (+ name j))))
      (host-write-string ": its ") (host-write-udec ni)
      (host-write-string " integer arguments pass the seventh on the stack") (host-newline)
      (return-from aot-thunk nil)))
  (loop while (/= (logand elfout:*elf-ntext* 15) 0) do (elfout:elf-text-byte #xCC))
  (let ((stub elfout:*elf-ntext*))
    (declare (type u32 stub))
    (aot-text #x48 #x83 #xEC #x78
              #x48 #x89 #x3C #x24  #x48 #x89 #x74 #x24 #x08  #x48 #x89 #x54 #x24 #x10
              #x48 #x89 #x4C #x24 #x18  #x4C #x89 #x44 #x24 #x20  #x4C #x89 #x4C #x24 #x28
              #xF2 #x0F #x11 #x44 #x24 #x30  #xF2 #x0F #x11 #x4C #x24 #x38  #xF2 #x0F #x11 #x54 #x24 #x40
              #xF2 #x0F #x11 #x5C #x24 #x48  #xF2 #x0F #x11 #x64 #x24 #x50  #xF2 #x0F #x11 #x6C #x24 #x58
              #xF2 #x0F #x11 #x74 #x24 #x60  #xF2 #x0F #x11 #x7C #x24 #x68
              #x48 #x8D #x3D 0 0 0 0
              #x48 #x89 #xE6
              #xE8 0 0 0 0
              #x66 #x48 #x0F #x6E #xC0
              #x48 #x83 #xC4 #x78
              #xC3)
    (elfout:elf-reloc elfout:+elf-text+ (+ stub 84) data elfout:+r-x86-64-pc32+ (ldb (byte 64 0) (- desc 4)))
    (elfout:elf-reloc elfout:+elf-text+ (+ stub 92) call elfout:+r-x86-64-plt32+ (ldb (byte 64 0) -4))
    (elfout:elf-symbol name nlen elfout:+elf-text+ stub 106 elfout:+elf-func+ 1))
  nil)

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
;;;   - a write that no kept instruction reads before the register is written again is dropped, every register
;;;     being live at the segment's end (the words after it, and a block that starts there, see them all).
;;; The words are rewritten where cbcaot reads them (+aot-load+; the object's copy of the image, which the
;;; runtime runs and interprets, was written before); a dropped one is emptied (+aot-mark+ bit 3) and its
;;; block writes nothing for it (rec-aot-own). Without axioms the store only shares equal terms: proved
;;; identities come with the next step.

(defconstant +aot-opt-max+ 64 "a segment's most words: a block's (block.lisp, +rec-max-insns+)")
(declaim (type (simple-array u32 (256)) *aot-opt-reg*)
         (type (simple-array u16 (16384)) *aot-opt-holder*)
         (type (simple-array u8 (64)) *aot-opt-kind* *aot-opt-dst*)
         (type (simple-array u32 (64)) *aot-opt-src*)
         (type (simple-array u64 (64)) *aot-opt-imm*)
         (type u32 *aot-opt-mem* *aot-opt-nimm* *aot-opt-dropped* *aot-opt-copied*)
         (type u8 *aot-opt-failed*) (type (simple-array u64 (4)) *aot-opt-live*)
         (type u32 *aot-opt-fwd-a* *aot-opt-fwd-v* *aot-opt-fwd-mem*) (type u64 *aot-opt-fwd-off*) (type u8 *aot-opt-fwd-w*))
(defparameter *aot-opt-fwd-a* 65535 "the last store's address class, 65535 none: a load of the same address,
   offset and width at the memory version it left reads its value")
(defparameter *aot-opt-fwd-off* 0)
(defparameter *aot-opt-fwd-w* 0)
(defparameter *aot-opt-fwd-v* 0 "the value class it stored")
(defparameter *aot-opt-fwd-mem* 0 "the memory version it left")
(defparameter *aot-opt-failed* 0 "1: the store failed in this segment: its operands rewritten so far stand, nothing dropped")
(defparameter *aot-opt-live* (make-array 4 :element-type '(unsigned-byte 64) :initial-element 0)
  "a bit per register, read before its next write (the backward pass)")
(defparameter *aot-opt-reg* (make-array 256 :element-type '(unsigned-byte 32) :initial-element 0)
  "each register's class + 1 at the segment's word being read, 0 not read yet")
(defparameter *aot-opt-holder* (make-array 16384 :element-type '(unsigned-byte 16) :initial-element 256)
  "each class's first register that still holds it, 256 none")
(defparameter *aot-opt-kind* (make-array 64 :element-type '(unsigned-byte 8) :initial-element 0)
  "each word's: 0 kept as it is, 1 a copy (zext64) of the source *aot-opt-src*, 2 a store")
(defparameter *aot-opt-dst* (make-array 64 :element-type '(unsigned-byte 8) :initial-element 0) "the register it writes")
(defparameter *aot-opt-src* (make-array 64 :element-type '(unsigned-byte 32) :initial-element 0))
(defparameter *aot-opt-imm* (make-array 64 :element-type '(unsigned-byte 64) :initial-element 0)
  "the segment's immediates, each a leaf once (+aot-opt-imm-leaf+ + its place)")
(defparameter *aot-opt-mem* 0 "the memory's version in the segment: a store moves it on")
(defparameter *aot-opt-nimm* 0)
(defparameter *aot-opt-dropped* 0 "words emptied, the whole image")
(defparameter *aot-opt-copied* 0 "words made a copy, the whole image")
(defconstant +aot-opt-mem-leaf+ 256 "the leaf of memory version v: 256 + v")
(defconstant +aot-opt-imm-leaf+ 65536 "the leaf of an immediate: 65536 + its place in *aot-opt-imm*")

(defun aot-opt-pure-p (op w)
  "an instruction the pass models as a value of its operands: ALU and compares (but division and remainder,
   which the interpreter's step runs and may raise), the extensions, li, lih, addi, ld"
  (declare (type u8 op w) (ignore w))
  (or (and (>= op #x01) (<= op #x03)) (and (>= op #x08) (<= op #x0D)) (and (>= op #x10) (<= op #x15))
      (= op #x18) (= op #x19) (= op #x1A) (= op #x1B) (= op #x1C) (= op #x20)))

(defun aot-opt-modelled-p (op w)
  "an instruction a segment holds: a modelled value, or a store"
  (declare (type u8 op w))
  (or (aot-opt-pure-p op w) (= op #x21)))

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

(defun aot-opt-term (op w a b imm nimm)
  "the class of op OP (width W) on classes A and B (65535: none), the immediate IMM when NIMM is 1, and the
   memory's version for a load"
  (declare (type u8 op w nimm) (type u32 a b) (type u64 imm))
  (let ((from (isel::egc-program)) (n 0) (code (+ (* 4 op) w)))
    (declare (type u32 from n code))
    (when (/= a 65535) (isel::egc-instruction isel::+ins-class+ a 0) (setq n (+ n 1)))
    (when (/= b 65535) (isel::egc-instruction isel::+ins-class+ b 0) (setq n (+ n 1)))
    (when (= nimm 1) (isel::egc-instruction isel::+ins-leaf+ (aot-opt-imm-leaf imm) 0) (setq n (+ n 1)))
    (when (= op #x20) (isel::egc-instruction isel::+ins-leaf+ (+ +aot-opt-mem-leaf+ *aot-opt-mem*) 0) (setq n (+ n 1)))
    (isel::egc-op code 0 0)
    (isel::egc-instruction isel::+ins-node+ code n)
    (aot-opt-answer (isel::egc-add from))))

(defun aot-opt-set-field (k shift r)
  "word K of the segment at LO (+aot-load+), its register field at bit SHIFT, to R"
  (declare (type u64 k) (type u8 shift) (type u32 r))
  (mem-write 8 (+ k (floor shift 8)) r)
  nil)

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

(defun aot-opt-segment (lo n)
  "the N words from code word LO (the comment above)"
  (declare (type u32 lo n))
  ;; the last segment's classes, which this e-graph numbers again from 0, hold nothing here
  (dotimes (c (min (isel::egc-classes) 16384)) (setf (aref *aot-opt-holder* c) 256))
  (isel::egc-reset)
  (dotimes (r 256) (setf (aref *aot-opt-reg* r) 0))
  (setq *aot-opt-mem* 0 *aot-opt-nimm* 0 *aot-opt-failed* 0 *aot-opt-fwd-a* 65535)
  ;; forward: classes, operands to their first holder, repeats made copies
  (dotimes (i n)
    (when (= *aot-opt-failed* 0)
    (let* ((at (+ +aot-load+ (* 8 (+ lo i)))) (w (aot-word at)) (op (ldb (byte 8 56) w)) (wc (ldb (byte 4 52) w))
           (d (ldb (byte 8 32) w)) (a (ldb (byte 8 16) w)) (b (ldb (byte 8 0) w)) (imm16 (ldb (byte 16 0) w))
           (imm32 (ldb (byte 32 0) w)) (c 65535) (ca 65535) (cb 65535))
      (declare (type u64 at w d a b imm16 imm32) (type u8 op wc) (type u32 c ca cb))
      (setf (aref *aot-opt-kind* i) 0 (aref *aot-opt-dst* i) d)
      ;; the sources: each read as its class's first holder
      (cond ((or (and (>= op #x01) (<= op #x15)))                        ; d = a op b
             (setq ca (aot-opt-reg-class a) cb (aot-opt-reg-class b)))
            ((or (= op #x18) (= op #x19) (= op #x1C) (= op #x20))           ; d = f(a), addi and ld an immediate
             (setq ca (aot-opt-reg-class a)))
            ((= op #x1B) (setq ca (aot-opt-reg-class d)))                    ; lih reads d
            ((= op #x21) (setq ca (aot-opt-reg-class a) cb (aot-opt-reg-class b))))  ; st: base a, value b
      ;; lih reads and writes d: its field stays
      (when (and (/= ca 65535) (< ca 16384) (/= op #x1B))
        (let ((h (aref *aot-opt-holder* ca)))
          (declare (type u16 h))
          (when (and (< h 256) (/= h a))
            (aot-opt-set-field at 16 h))))
      (when (and (/= cb 65535) (< cb 16384) (/= op #x1C) (/= op #x20))
        (let ((h (aref *aot-opt-holder* cb)))
          (declare (type u16 h))
          (when (and (< h 256) (/= h b)) (aot-opt-set-field at 0 h))))
      ;; the value
      (cond ((= op #x21)
             (setf (aref *aot-opt-kind* i) 2)
             (setq *aot-opt-mem* (+ *aot-opt-mem* 1))
             ;; st's offset is its d field's 16 bits (xcc's word: off, base, value)
             (setq *aot-opt-fwd-a* ca *aot-opt-fwd-off* (ldb (byte 16 32) w) *aot-opt-fwd-w* wc *aot-opt-fwd-v* cb
                   *aot-opt-fwd-mem* *aot-opt-mem*))
            ((and (= op #x20) (/= *aot-opt-fwd-a* 65535) (= *aot-opt-fwd-mem* *aot-opt-mem*) (= ca *aot-opt-fwd-a*)
                  (= imm16 *aot-opt-fwd-off*) (= wc *aot-opt-fwd-w*) (< *aot-opt-fwd-v* 16384))
             ;; the value just stored there: itself at 64 bits, else its low bits zero-extended
             (setq c (if (= wc 3) *aot-opt-fwd-v* (aot-opt-term #x18 wc *aot-opt-fwd-v* 65535 0 0))))
            ((or (and (= op #x18) (= wc 3)) (and (= op #x1C) (= imm16 0)))  ; zext64, addi 0: a copy
             (setq c ca))
            ((or (and (>= op #x01) (<= op #x15)))
             (setq c (aot-opt-term op wc ca cb 0 0)))
            ((or (= op #x18) (= op #x19)) (setq c (aot-opt-term op wc ca 65535 0 0)))
            ((or (= op #x1C) (= op #x20)) (setq c (aot-opt-term op wc ca 65535 imm16 1)))
            ((= op #x1A) (setq c (aot-opt-term op 0 65535 65535 imm32 1)))
            ((= op #x1B) (setq c (aot-opt-term op 0 ca 65535 imm32 1))))
      (when (and (/= op #x21) (< c 16384))
        (let ((h (aref *aot-opt-holder* c)) (old (aref *aot-opt-reg* d)))
          (declare (type u16 h) (type u32 old))
          ;; a value a register already holds: a copy from it (or nothing to do, d holding it)
          (when (and (< h 256) (/= h d))
            (setf (aref *aot-opt-kind* i) 1 (aref *aot-opt-src* i) h))
          (when (and (< h 256) (= h d) (/= op #x1B))
            (setf (aref *aot-opt-kind* i) 3))
          ;; d's old value: d no longer holds it
          (when (and (/= old 0) (< (- old 1) 16384) (= (aref *aot-opt-holder* (- old 1)) d))
            (setf (aref *aot-opt-holder* (- old 1)) 256))
          (setf (aref *aot-opt-reg* d) (+ c 1))
          (when (= (aref *aot-opt-holder* c) 256) (setf (aref *aot-opt-holder* c) d))))
      (when (and (/= op #x21) (>= c 16384))
        ;; the store failed (full): what was rewritten stands, each a register that held the value
        (setq *aot-opt-failed* 1)))))
  (when (= *aot-opt-failed* 1)
    (return-from aot-opt-segment nil))
  ;; backward: every register live at the end; a write no kept word reads before the next one is dropped
  (dotimes (k 4) (setf (aref *aot-opt-live* k) (ldb (byte 64 0) -1)))
  (dotimes (k n)
    (let* ((q (- n 1 k)) (at (+ +aot-load+ (* 8 (+ lo q)))) (w (aot-word at)) (op (ldb (byte 8 56) w))
           (d (ldb (byte 8 32) w)) (a (ldb (byte 8 16) w)) (b (ldb (byte 8 0) w)) (kind (aref *aot-opt-kind* q)))
      (declare (type u32 q) (type u64 at w d a b) (type u8 op kind))
      (cond ((= kind 2)                                                ; a store: kept
             (aot-opt-live a 1) (aot-opt-live b 1))
            ((or (= kind 3) (not (aot-opt-live-p d)))                   ; d holds it already, or nobody reads it
             (mem-write 8 (+ +aot-mark+ (+ lo q)) (logior (mem-read 8 (+ +aot-mark+ (+ lo q))) 8))
             (setq *aot-opt-dropped* (+ *aot-opt-dropped* 1)))
            ((= kind 1)                                                ; a copy from its holder
             (let ((src (aref *aot-opt-src* q)))
               (declare (type u32 src))
               (dotimes (j 8)
                 (mem-write 8 (+ at j) (ldb (byte 8 (* 8 j)) (logior (ash #x18 56) (ash 3 52) (ash d 32) (ash src 16)))))
               (setq *aot-opt-copied* (+ *aot-opt-copied* 1))
               (aot-opt-live d 0) (aot-opt-live src 1)))
            (t
             (aot-opt-live d 0)
             (cond ((and (>= op #x01) (<= op #x15)) (aot-opt-live a 1) (aot-opt-live b 1))
                   ((or (= op #x18) (= op #x19) (= op #x1C) (= op #x20)) (aot-opt-live a 1))
                   ((= op #x1B) (aot-opt-live d 1)))))))
  nil)

(defun aot-opt-all ()
  "every segment of the code simplified (the comment above): a segment runs from a word to the next place a
   block may start (+aot-mark+ bit 0) or an instruction it does not model, which ends it"
  (let ((lo 0) (n 0))
    (declare (type u32 lo n))
    (dotimes (i *aot-ncode*)
      (let* ((w (aot-word (+ +aot-load+ (* 8 i)))) (op (ldb (byte 8 56) w)) (wc (ldb (byte 4 52) w))
             (m (mem-read 8 (+ +aot-mark+ i))))
        (declare (type u64 w) (type u8 op wc m))
        (when (and (> n 0) (or (/= (logand m 1) 0) (not (aot-opt-modelled-p op wc)) (>= n +aot-opt-max+)))
          (when (> n 1) (aot-opt-segment lo n))
          (setq n 0))
        (if (aot-opt-modelled-p op wc)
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
  (let ((j (+ i 1)))
    (declare (type u32 j))
    (loop while (and (< j *aot-ncode*) (= (logand (mem-read 8 (+ +aot-mark+ j)) 4) 0)) do (setq j (+ j 1)))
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
                    (- +aot-mark+ +aot-strtab+))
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
