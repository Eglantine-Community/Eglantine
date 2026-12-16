;;;; aota64.lisp - the C bitcode ahead of time on AArch64: what aot.lisp's blocks write in A64's own forms.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The host's part of the ahead-of-time object (aot.lisp, the cbc guest layer on A64; aotx86.lisp is x86-64's): the jumps
;;;; between blocks, the instructions the object writes itself (hcall by AAPCS64, the atomics as exclusive
;;;; loops, a function's branches), the thunks, and the relocations each of them leaves ([AAELF64]). Every word
;;;; is an encoding of src/isa/a64 with its fields filled (emita64.lisp, A64W).
;;;;
;;;; A block is emita64.lisp's function (state x0, memory x1) -> w0. X16 and X17 are the emitter's own; at a
;;;; block's end, once every alias is stored, X9 and X10 are free too. After a native branch the next pc is in
;;;; X17 (rec-copy-npc-to-pc loads it there to store it as pc), as it is in rax on x86-64.
;;;;
;;;; A noted place (rec-aot-note) is the word before *rec-pos*: a BL (kind 0, 1, 2: CALL26), a B, B.cond, CBZ or
;;;; CBNZ to another block (3, 5: written by aot-jump-write once the blocks have their places), or an ADRP
;;;; whose ADD follows it (4: ADR_PREL_PG_HI21 and ADD_ABS_LO12_NC).

(in-package :rec)

;;; ---- the relocations and the jumps between blocks ----------------------------------------------------

(defun aot-text-align (n)
  "UDF #0 (zero words) to the next multiple of N in .text"
  (declare (type u32 n))
  (loop while (/= (logand elfout:*elf-ntext* (- n 1)) 0) do (elfout:elf-text-byte 0))
  nil)

(defun aot-reloc (place kind sym)
  "the word at PLACE of .text: KIND 0 a BL of symbol SYM (CALL26), 4 an ADRP of its page and the ADD of its
   low 12 bits after it"
  (declare (type u32 place sym) (type u8 kind))
  (if (= kind 4)
      (progn (elfout:elf-reloc elfout:+elf-text+ place sym elfout:+r-aarch64-adr-prel-pg-hi21+ 0)
             (elfout:elf-reloc elfout:+elf-text+ (+ place 4) sym elfout:+r-aarch64-add-abs-lo12-nc+ 0))
      (elfout:elf-reloc elfout:+elf-text+ place sym elfout:+r-aarch64-call26+ 0))
  nil)

(defun aot-text-word (at)
  "the instruction word at AT of .text"
  (declare (type u32 at))
  (logior (mem-read 8 (+ +aot-text+ at)) (ash (mem-read 8 (+ +aot-text+ at 1)) 8)
          (ash (mem-read 8 (+ +aot-text+ at 2)) 16) (ash (mem-read 8 (+ +aot-text+ at 3)) 24)))

(defun aot-jump-write (at target)
  "the branch word at AT of .text goes to TARGET, an offset in .text: a B's imm26 (128 MiB each way), else a
   B.cond's, CBZ's or CBNZ's imm19 (1 MiB); one that does not reach is refused, with both places"
  (declare (type u32 at target))
  (let* ((w (aot-text-word at)) (b (= (ldb (byte 6 26) w) 5))
         (far (if (>= target at) (- target at) (- at target)))
         (room (if b #x8000000 #x100000)) (d (wrap 64 (- target at))))
    (declare (type u64 w far room d))
    (if (or (> far room) (and (= far room) (>= target at)))
        (progn (aot-refuse-start) (host-write-string "the branch at .text+") (host-write-hex at 8)
               (host-write-string " to .text+") (host-write-hex target 8) (host-write-string " is ")
               (host-write-udec far)
               (host-write-string (if b " bytes away, past the 134217728 (128 MiB) a B reaches"
                                      " bytes away, past the 1048576 (1 MiB) a conditional branch reaches"))
               (host-newline))
        (let ((v (if b
                     (logior (logand w #xFC000000) (ldb (byte 26 2) d))
                     (logior (logand w #xFF00001F) (ash (ldb (byte 19 2) d) 5)))))
          (declare (type u64 v))
          (dotimes (i 4) (mem-write 8 (+ +aot-text+ at i) (ldb (byte 8 (* 8 i)) v))))))
  nil)

(defun aot-elf-machine ()
  "the object's and the executable's e_machine"
  elfout:+em-aarch64+)

(defun aot-abs64 ()
  "the relocation of an address in 8 bytes"
  elfout:+r-aarch64-abs64+)

(defun aot-a64-addr (r sym)
  "register R = the address of symbol SYM: ADRP and ADD, noted as kind 4 (the ADRP)"
  (declare (type u8 r) (type u32 sym))
  (rec-a64 (a64w adrp :rd r :immlo 0 :immhi 0))
  (rec-aot-note sym 4)
  (rec-a64 (a64w add-addsub-imm-64 :rd r :rn r :sh 0 :imm12 0))
  nil)

;;; ---- blocks that go on to each other (aot.lisp's comment) ---------------------------------------------

(defun aot-link (pc)
  "the jump to the block at PC: within the function's frame past its prologue, the aliases kept; else to its
   entry, which takes the state in x0 and the memory in x1, the aliases stored and this frame undone"
  (declare (type u64 pc))
  (when (aot-frame-p pc)
    (rec-a64 (a64w b-uncond :imm26 0))
    (rec-aot-note pc 5)
    (return-from aot-link nil))
  (aot-frame-store)
  (rec-mov 0 (rec-reg :context))
  (rec-mov 1 (rec-reg :membase))
  (rec-emit-pops)
  (rec-a64 (a64w b-uncond :imm26 0))
  (rec-aot-note pc 3)
  nil)

(defun aot-link-if (pc)
  "the jump to the block at PC when the stored next pc (X17) is PC"
  (declare (type u64 pc))
  (rec-mov-imm +a64-ip0+ pc)
  (let ((skip (a64-branch-if :eq 64 +a64-ip1+ +a64-ip0+ t)))
    (declare (type u32 skip))
    (aot-link pc)
    (rec-patch-rel32 skip))
  nil)

(defun aot-link-indirect ()
  "the jump to the block cbc_aot_table names at the stored next pc (X17), when one starts there: X16 the word's
   index, W9 its entry (its offset in .text + 1), X10 the block; past the code or 0: on to what follows (the
   return)"
  (aot-frame-store)
  (rec-mov-imm +a64-ip0+ *aot-base*)
  (rec-a64 (a64w sub-addsub-shift-64 :rd +a64-ip0+ :rn +a64-ip1+ :rm +a64-ip0+ :shift 0 :imm6 0))
  (rec-mov-imm 9 (* 8 *aot-ncode*))
  (rec-a64 (a64w subs-addsub-shift-64 :rd +a64-zr+ :rn +a64-ip0+ :rm 9 :shift 0 :imm6 0))
  (let ((past (rec-a64-bcond 2)) (none 0))                     ; b.hs: past the code
    (declare (type u32 past none))
    (rec-a64 (a64w ubfm-64 :rd +a64-ip0+ :rn +a64-ip0+ :n 1 :immr 3 :imms 63))   ; lsr x16, x16, #3
    (aot-a64-addr 9 *aot-table-sym*)
    (rec-a64 (a64w ldr-32-reg :rt 9 :rn 9 :rm +a64-ip0+ :option 3 :s 1))      ; w9 = table[x16]
    (rec-a64 (a64w cbz-32 :rt 9 :imm19 0))
    (setq none *rec-pos*)
    (aot-a64-addr 10 *aot-text-sym*)
    (rec-a64 (a64w add-addsub-shift-64 :rd 10 :rn 10 :rm 9 :shift 0 :imm6 0))
    (rec-a64 (a64w sub-addsub-imm-64 :rd 10 :rn 10 :sh 0 :imm12 1))
    (rec-mov 0 (rec-reg :context))
    (rec-mov 1 (rec-reg :membase))
    (rec-emit-pops)
    (rec-a64 (a64w br :rn 10))
    (rec-patch-rel32 past)
    (rec-patch-rel32 none))
  nil)

(defun rec-aot-end (pc n)
  (declare (type u64 pc) (type u32 n))
  (if (= *rec-npc-set* 0)
      (if (aot-code-p pc)
          (aot-link pc)
          (progn (aot-frame-store) (rec-mov-imm 0 n) (rec-emit-epilogue)))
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
        (rec-mov-imm 0 n)
        (rec-emit-epilogue)))
  nil)

(defun aot-go (pc n)
  "on to the block at PC from the end of a block cbcaot writes itself, N instructions run: a block of the
   code by aot-link; out of the code, back to the runtime with pc and npc in the state, the aliases stored"
  (declare (type u64 pc) (type u32 n))
  (if (aot-code-p pc)
      (aot-link pc)
      (progn (rec-store-pc (rec-pc-off) pc)
             (rec-store-pc (rec-npc-off) pc)
             (aot-frame-store)
             (rec-mov-imm 0 n)
             (rec-emit-epilogue)))
  nil)

;; br, bnz and bz in a function's frame, the block's last instruction: CBNZ or CBZ to the target's block and on
;; to the next word's, within the frame past the prologue with no pc in the state (aot-link)
(defun rec-aot-branch (pc i insn)
  (declare (type u64 pc insn) (type u32 i))
  (let ((op (ldb (byte 8 56) insn)) (target (wrap 64 (+ pc (sext 32 (ldb (byte 32 0) insn)))))
        (fall (wrap 64 (+ pc 8))) (n (+ i 1)))
    (declare (type u8 op) (type u64 target fall) (type u32 n))
    (if (= op #x30)
        (aot-go target n)
        (let ((x (rec-gpr-in (ldb (byte 8 32) insn))))
          (declare (type u8 x))
          (if (aot-frame-p target)
              (progn (rec-a64 (if (= op #x31) (a64w cbnz-64 :rt x :imm19 0) (a64w cbz-64 :rt x :imm19 0)))
                     (rec-aot-note target 5))
              (progn (rec-a64 (if (= op #x31) (a64w cbz-64 :rt x :imm19 0) (a64w cbnz-64 :rt x :imm19 0)))
                     (let ((over *rec-pos*))
                       (declare (type u32 over))
                       (aot-go target n)
                       (rec-patch-rel32 over))))
          (aot-go fall n)))
    (setq *rec-aot-ended* 1))
  nil)

;;; ---- the atomics: exclusive loops ----------------------------------------------------------------------
;;; cas, amoadd, amoand, amoor, amoxor, amoxchg (W bits, wc 0 to 3 for 8 to 64) and fence, sequentially
;;; consistent: an LDAXR and STLXR loop of ARMv8.0 (no LSE: the A53 and A73 have none), the address in X16, rb
;;; in X9, the old W bits in X17 (an exclusive load zero-extends), the status of the store in W12; cas compares
;;; X10, rd's W bits, and clears the monitor where they differ; fence is DMB ISH. The state is exact around it
;;; (every alias stored first, then loaded again), so any of X9 to X12 may be an alias.

(defun aot-a64-ldaxr (wc rt rn)
  (declare (type u8 wc rt rn))
  (rec-a64 (case wc
             (0 (a64w ldaxrb :rt rt :rn rn))
             (1 (a64w ldaxrh :rt rt :rn rn))
             (2 (a64w ldaxr-32 :rt rt :rn rn))
             (t (a64w ldaxr-64 :rt rt :rn rn))))
  nil)

(defun aot-a64-stlxr (wc rs rt rn)
  (declare (type u8 wc rs rt rn))
  (rec-a64 (case wc
             (0 (a64w stlxrb :rs rs :rt rt :rn rn))
             (1 (a64w stlxrh :rs rs :rt rt :rn rn))
             (2 (a64w stlxr-32 :rs rs :rt rt :rn rn))
             (t (a64w stlxr-64 :rs rs :rt rt :rn rn))))
  nil)

(defun aot-a64-again (loop)
  "CBNZ W12 back to LOOP: the exclusive store failed"
  (declare (type u32 loop))
  (rec-a64 (a64w cbnz-32 :rt 12 :imm19 (ash (wrap 21 (- loop *rec-pos*)) -2)))
  nil)

(defun rec-aot-atomic (insn)
  (declare (type u64 insn))
  (let ((op (ldb (byte 8 56) insn)) (wc (ldb (byte 4 52) insn))
        (rd (ldb (byte 8 32) insn)) (ra (ldb (byte 8 16) insn)) (rb (ldb (byte 8 0) insn)))
    (declare (type u8 op wc rd ra rb))
    (rec-flush-dirty)
    (if (= op #x2A)
        (rec-a64 (a64w dmb :crm 11))
        (progn
          (rec-load-gpr +a64-ip0+ ra)
          (rec-a64 (a64w add-addsub-shift-64 :rd +a64-ip0+ :rn (rec-reg :membase) :rm +a64-ip0+ :shift 0 :imm6 0))
          (rec-load-gpr 9 rb)
          (let ((loop 0))
            (declare (type u32 loop))
            (cond ((= op #x24)
                   ;; X10: the value rd expects, at W bits
                   (rec-load-gpr 10 rd)
                   (case wc
                     (0 (rec-a64 (a64w ubfm-32 :rd 10 :rn 10 :n 0 :immr 0 :imms 7)))
                     (1 (rec-a64 (a64w ubfm-32 :rd 10 :rn 10 :n 0 :immr 0 :imms 15)))
                     (2 (rec-a64 (a64w orr-log-shift-32 :rd 10 :rn +a64-zr+ :rm 10 :shift 0 :imm6 0))))
                   (setq loop *rec-pos*)
                   (aot-a64-ldaxr wc +a64-ip1+ +a64-ip0+)
                   (rec-a64 (a64w subs-addsub-shift-64 :rd +a64-zr+ :rn +a64-ip1+ :rm 10 :shift 0 :imm6 0))
                   (let ((differ (rec-a64-bcond 1)) (done 0))                 ; b.ne
                     (declare (type u32 differ done))
                     (aot-a64-stlxr wc 12 9 +a64-ip0+)
                     (aot-a64-again loop)
                     (rec-a64 (a64w b-uncond :imm26 0))
                     (setq done *rec-pos*)
                     (rec-patch-rel32 differ)
                     (rec-a64 (a64w clrex :crm 15))
                     (rec-patch-rel32 done)))
                  ((= op #x29)
                   (setq loop *rec-pos*)
                   (aot-a64-ldaxr wc +a64-ip1+ +a64-ip0+)
                   (aot-a64-stlxr wc 12 9 +a64-ip0+)
                   (aot-a64-again loop))
                  (t
                   (setq loop *rec-pos*)
                   (aot-a64-ldaxr wc +a64-ip1+ +a64-ip0+)
                   (rec-a64 (case op
                              (#x25 (a64w add-addsub-shift-64 :rd 11 :rn +a64-ip1+ :rm 9 :shift 0 :imm6 0))
                              (#x26 (a64w and-log-shift-64 :rd 11 :rn +a64-ip1+ :rm 9 :shift 0 :imm6 0))
                              (#x27 (a64w orr-log-shift-64 :rd 11 :rn +a64-ip1+ :rm 9 :shift 0 :imm6 0))
                              (t (a64w eor-log-shift-64 :rd 11 :rn +a64-ip1+ :rm 9 :shift 0 :imm6 0))))
                   (aot-a64-stlxr wc 12 11 +a64-ip0+)
                   (aot-a64-again loop))))
          (rec-store-gpr rd +a64-ip1+)))
    (rec-load-hot)
    nil))

;;; ---- hcall: a host function by AAPCS64 ------------------------------------------------------------------
;;; hcall K at PC: the arguments from r0 to r7 of the state (exact after the flush) into the registers the
;;; signature says (x0 to x7, d0 to d7 or s0 to s7), the BL (a CALL26 relocation to the name), the result into
;;; r0, extended by its class (AAPCS64 leaves a narrow result's upper bits unset, as SysV does). Context and
;;; membase are callee-saved. hcall ends its block: the translator ends it after this, at the next word

(defun aot-a64-fp-ctx (load double v g)
  "LDR or STR of D<V> (DOUBLE 1) or S<V> at guest register G's slot in the state"
  (declare (type u8 load double v) (type u16 g))
  (let ((off (rec-gpr-off g)) (c (rec-reg :context)))
    (declare (type u32 off) (type u8 c))
    (rec-a64 (if (= load 1)
                 (if (= double 1)
                     (a64w ldr-v-bhsd-uimm :size 3 :rt v :rn c :imm12 (ash off -3))
                     (a64w ldr-v-bhsd-uimm :size 2 :rt v :rn c :imm12 (ash off -2)))
                 (a64w str-v-bhsd-uimm :size 3 :rt v :rn c :imm12 (ash off -3)))))
  nil)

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
      (loop
        (when (>= a nsig) (return))
        (let ((c (mem-read 8 (+ sig a))) (g (- a 2)))
          (declare (type u8 c) (type u16 g))
          (cond ((= c (aot-ch #\i)) (rec-load-gpr ni g) (setq ni (+ ni 1)))
                ((= c (aot-ch #\d)) (aot-a64-fp-ctx 1 1 nf g) (setq nf (+ nf 1)))
                ((= c (aot-ch #\f)) (aot-a64-fp-ctx 1 0 nf g) (setq nf (+ nf 1)))))
        (setq a (+ a 1)))
      (rec-a64 (a64w bl :imm26 0))
      (rec-aot-note (aot-host-symbol k) 2)
      (let ((r (mem-read 8 sig)))
        (declare (type u8 r))
        (cond ((= r (aot-ch #\d)) (aot-a64-fp-ctx 0 1 0 0))
              ((= r (aot-ch #\v)) nil)
              (t
               (cond ((= r (aot-ch #\f)) (rec-a64 (a64w fmov-float-gen-s2w :ftype 0 :rd 0 :rn 0)))
                     ((= r (aot-ch #\b)) (rec-a64 (a64w sbfm-64 :rd 0 :rn 0 :n 1 :immr 0 :imms 7)))
                     ((= r (aot-ch #\B)) (rec-a64 (a64w ubfm-32 :rd 0 :rn 0 :n 0 :immr 0 :imms 7)))
                     ((= r (aot-ch #\h)) (rec-a64 (a64w sbfm-64 :rd 0 :rn 0 :n 1 :immr 0 :imms 15)))
                     ((= r (aot-ch #\H)) (rec-a64 (a64w ubfm-32 :rd 0 :rn 0 :n 0 :immr 0 :imms 15)))
                     ((= r (aot-ch #\w)) (rec-a64 (a64w sbfm-64 :rd 0 :rn 0 :n 1 :immr 0 :imms 31)))
                     ((= r (aot-ch #\W)) (rec-a64 (a64w orr-log-shift-32 :rd 0 :rn +a64-zr+ :rm 0 :shift 0 :imm6 0))))
               (rec-store-gpr 0 0))))
      (rec-load-hot)
      nil)))

;;; ---- the thunks (aot.lisp, "the host's ways into the image's functions") ------------------------------
;;; A thunk, for each function of an image without an entry that the symbol table gives a signature: x0 to x5
;;; and d0 to d7 saved below sp as runtime.c's cbc_aot_call reads them (six integers, then eight doubles, as
;;; SysV's registers), then cbc_aot_call with the function's descriptor and their address, which runs it on
;;; the thread's state; r0 back in x0 and in d0. 60 bytes:
;;;   stp x29, x30, [sp, #-128]!; stp x0, x1 .. x4, x5, [sp, #16 ..]; stp d0, d1 .. d6, d7, [sp, #64 ..];
;;;   adrp x0, desc; add x0, x0, :lo12:desc; add x1, sp, #16; bl cbc_aot_call; fmov d0, x0;
;;;   ldp x29, x30, [sp], #128; ret

(defun aot-text-a64 (w)
  "the word W at the end of .text"
  (declare (type u64 w))
  (dotimes (i 4) (elfout:elf-text-byte (ldb (byte 8 (* 8 i)) w)))
  nil)

(defun aot-thunk (desc name nlen sig nsig data call)
  "the thunk of the function whose descriptor is at DESC of .data (its name at NAME, NLEN bytes, its
   signature at SIG, NSIG bytes), DATA and CALL the symbols of .data and cbc_aot_call; a function whose
   integer arguments are more than the six cbc_aot_call reads has none, which is said"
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
      (host-write-string " integer arguments are more than the six cbc_aot_call reads") (host-newline)
      (return-from aot-thunk nil)))
  (aot-text-align 16)
  (let ((stub elfout:*elf-ntext*))
    (declare (type u32 stub))
    (aot-text-a64 (a64w stp-64-pre :rt 29 :rt2 30 :rn +a64-zr+ :imm7 (wrap 7 -16)))
    (dotimes (k 3) (aot-text-a64 (a64w stp-64-off :rt (* 2 k) :rt2 (+ (* 2 k) 1) :rn +a64-zr+ :imm7 (+ 2 (* 2 k)))))
    (dotimes (k 4)
      (aot-text-a64 (a64w stp-fpsimd-simdfp-offset :opc 1 :rt (* 2 k) :rt2 (+ (* 2 k) 1) :rn +a64-zr+
                          :imm7 (+ 8 (* 2 k)))))
    (aot-text-a64 (a64w adrp :rd 0 :immlo 0 :immhi 0))
    (aot-text-a64 (a64w add-addsub-imm-64 :rd 0 :rn 0 :sh 0 :imm12 0))
    (aot-text-a64 (a64w add-addsub-imm-64 :rd 1 :rn +a64-zr+ :sh 0 :imm12 16))
    (aot-text-a64 (a64w bl :imm26 0))
    (aot-text-a64 (a64w fmov-float-gen-x2d :ftype 1 :rd 0 :rn 0))
    (aot-text-a64 (a64w ldp-64-post :rt 29 :rt2 30 :rn +a64-zr+ :imm7 16))
    (aot-text-a64 (a64w ret :rn 30))
    (elfout:elf-reloc elfout:+elf-text+ (+ stub 32) data elfout:+r-aarch64-adr-prel-pg-hi21+ desc)
    (elfout:elf-reloc elfout:+elf-text+ (+ stub 36) data elfout:+r-aarch64-add-abs-lo12-nc+ desc)
    (elfout:elf-reloc elfout:+elf-text+ (+ stub 44) call elfout:+r-aarch64-call26+ 0)
    (elfout:elf-symbol name nlen elfout:+elf-text+ stub 60 elfout:+elf-func+ 1))
  nil)
