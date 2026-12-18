;;;; xseh.lisp - SEH and C++ throw: the .pdata lookup, the x64 unwind, RaiseException, RtlUnwindEx, _CxxThrowException.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Facts from [MSX64UNW]: RUNTIME_FUNCTION (three ULONGs, sorted by BeginAddress, image-relative); UNWIND_INFO
;;;; (Version 3 bits, Flags 5 bits, SizeOfProlog, CountOfCodes, FrameRegister 4 bits, FrameOffset 4 bits scaled by
;;;; 16; the codes array has an even slot count; the language data follows it); UNWIND_CODE (CodeOffset, UnwindOp
;;;; 4 bits, OpInfo 4 bits, the array in descending CodeOffset; the slot count of each operation; a long offset
;;;; in the next two slots); UNW_FLAG_EHANDLER 1, UNW_FLAG_UHANDLER 2, UNW_FLAG_CHAININFO 4; the unwind
;;;; procedure (no entry: [RSP] is the return address; a RIP in the prolog undoes the codes from the first one
;;;; with CodeOffset <= the prolog offset; an epilog is simulated; a RIP in the body calls the language
;;;; handler; the chained info's codes are undone whole); the handler prototype and DISPATCHER_CONTEXT.
;;;; CONTEXT: the field order and widths of [MSXCTX] (the page gives no offsets: the offsets here are the sums).
;;;; EXCEPTION_RECORD: the 64-bit form of [MSXREC].
;;;; From [BLACKWALL-MEM] (hle_api.cpp at 04b83c3): the MSVC throw code E06D7363 with flags 81h and the four
;;;; words (19930520h, the object, the ThrowInfo, the image base of the throw site); the image base comes from
;;;; the loaded module. Blackwall does not decode UNWIND_INFO: it asks the host (thread_dump.cpp), so the decode
;;;; here is from [MSX64UNW] alone.
;;;; Unverified from memory: EXCEPTION_NONCONTINUABLE 1 and EXCEPTION_UNWINDING 2, the CONTEXT_* flag values
;;;; (100003h here), and the fifth and sixth parameters of RtlUnwindEx (ContextRecord, HistoryTable).
;;;;
;;;; The tables are the loader's (sys.x64 pe.lisp keeps .pdata per module: *mod-exc*, *mod-exc-size*).
;;;; RaiseException: the first pass walks the frames from the caller. A frame with UNW_FLAG_EHANDLER has its
;;;; language handler called (guest-call, four arguments); ExceptionContinueExecution (0) resumes the CPU at
;;;; the context, ExceptionContinueSearch (1) unwinds the frame. RtlUnwindEx: the second pass walks from the frame
;;;; the dispatch is handling to the frame of TargetFrame, calling the handlers with EXCEPTION_UNWINDING, and
;;;; resumes at TargetIp with ReturnValue in RAX. A C++ catch is run from inside a handler, so the RtlUnwindEx is
;;;; nested in a guest-call: it ends that run at the return thunk, and the dispatch resumes the CPU after
;;;; guest-call returns (*xseh-pending*).
;;;; Refused and counted (say once per kind, xseh-refuse): an unwind info version other than 1; a RIP that is
;;;; a ret (an epilog, the only one recognised); an unknown unwind operation; a SAVE in a prolog with a frame
;;;; register; an unhandled exception (the title stops); a handler disposition other than 0 or 1; the walk
;;;; reaching RIP 0 without the target; a dispatch nested deeper than 4; an XMM save (counted, not restored: the
;;;; register file has no XMM); a RtlUnwindEx with a ContextRecord.

(in-package :os.xbox)

(defconstant +xseh-msvc+ #xE06D7363)
(defconstant +xseh-magic+ #x19930520)
(defconstant +xseh-ctx-size+ #x4D0)
(defconstant +xseh-block-size+ #x640)     ; the record at 0, the CONTEXT at 100h, the DISPATCHER_CONTEXT at 600h
(defconstant +xseh-levels-max+ 4)
(defconstant +xseh-steps+ 4096)
(defconstant +xseh-chain-max+ 32)

;; the states: 17 words each (0-15 the general registers in the encoding's order, RAX=0 .. R15=15; 16 the RIP).
;; W is the scratch of a frame's decode, WALK the second pass's walk, PEND the state a nested unwind resumes at,
;; level L (1-4) the frame its dispatch is handling.
(defconstant +xs-w+ 0)
(defconstant +xs-walk+ 17)
(defconstant +xs-pend+ 34)
(defparameter *xseh-states* (make-array 119 :element-type 'u64 :initial-element 0))
(defparameter *xseh-blocks* (make-array 5 :element-type 'u64 :initial-element 0))
(defparameter *xseh-said* (make-array 10 :element-type 'u8 :initial-element 0))
(defparameter *xseh-depth* 0)
(defparameter *xseh-pending* 0)
(defparameter *xseh-handler* 0)
(defparameter *xseh-hdata* 0)
(defparameter *xseh-frame* 0)
(declaim (type (simple-array u64 (119)) *xseh-states*)
         (type (simple-array u64 (5)) *xseh-blocks*)
         (type (simple-array u8 (10)) *xseh-said*)
         (type u32 *xseh-depth* *xseh-pending*)
         (type u64 *xseh-handler* *xseh-hdata* *xseh-frame*))

(defmacro xsr (o i)
  "word I of the state at offset O of *xseh-states*"
  `(aref *xseh-states* (+ ,o ,i)))

(defun xseh-lvl (l)
  "the offset of level L's state (1 to 4)"
  (declare (type u32 l))
  (* 17 (+ l 2)))

(defun xseh-refuse (kind)
  "a case this unwinder does not do: said once per KIND (0 to 9) -> 0"
  (declare (type u32 kind))
  (when (= (aref *xseh-said* kind) 0)
    (setf (aref *xseh-said* kind) 1)
    (cond ((= kind 0) (say 0 "xseh: an unwind info of a version other than 1: not unwound"))
          ((= kind 1) (say 0 "xseh: a RIP at a ret (an epilog): not unwound"))
          ((= kind 2) (say 0 "xseh: an unwind code of an unknown operation: not unwound"))
          ((= kind 3) (say 0 "xseh: a save in a prolog with a frame register: not unwound"))
          ((= kind 4) (say 0 "xseh: an unhandled exception: the title stops"))
          ((= kind 5) (say 0 "xseh: a handler's disposition is neither continue nor search: the title stops"))
          ((= kind 6) (say 0 "xseh: the unwind reached RIP 0 without the target frame: the title stops"))
          ((= kind 7) (say 0 "xseh: an exception nested deeper than 4: the title stops"))
          ((= kind 8) (say 0 "xseh: an XMM register's save is counted, not restored (no XMM in the state)"))
          (t (say 0 "xseh: RtlUnwindEx with a ContextRecord: not done: the title stops"))))
  0)

;;; ---- the tables ------------------------------------------------------------------------------

(defun xseh-module (pc)
  "the loaded module plus 1 whose image holds PC, 0 when none"
  (declare (type u64 pc))
  (let ((r 0))
    (declare (type u32 r))
    (dotimes (m *mod-count*)
      (let ((b (aref *mod-base* m)))
        (when (and (= r 0) (>= pc b) (< pc (+ b (aref *mod-size* m))))
          (setq r (+ m 1)))))
    r))

(defun xseh-base (pc)
  "the image base of the module that holds PC, 0 when none"
  (declare (type u64 pc))
  (let ((mi (xseh-module pc)))
    (declare (type u32 mi))
    (if (= mi 0) 0 (aref *mod-base* (- mi 1)))))

(defun xseh-lookup (pc)
  "the RUNTIME_FUNCTION (its address) of the function that covers PC, 0 when none: a binary search of its module's table"
  (declare (type u64 pc))
  (let ((mi (xseh-module pc)) (r 0))
    (declare (type u32 mi) (type u64 r))
    (when (/= mi 0)
      (let* ((m (- mi 1)) (rva (- pc (aref *mod-base* m))) (tab (aref *mod-exc* m))
             (lo 0) (hi (floor (aref *mod-exc-size* m) 12)))
        (declare (type u64 rva tab) (type u32 m lo hi))
        (loop while (and (< lo hi) (= r 0))
              do (let* ((mid (ash (+ lo hi) -1)) (e (+ tab (* 12 mid)))
                        (b (mem-read 32 e :le)) (en (mem-read 32 (+ e 4) :le)))
                   (declare (type u32 mid) (type u64 e b en))
                   (cond ((< rva b) (setq hi mid))
                         ((>= rva en) (setq lo (+ mid 1)))
                         (t (setq r e)))))))
    r))

;;; ---- the states --------------------------------------------------------------------------------

(defun xseh-copy (dst src)
  "the state at SRC to the state at DST"
  (declare (type u32 dst src))
  (dotimes (i 17) (setf (xsr dst i) (xsr src i)))
  nil)

(defun xseh-cpu-caller (o)
  "the state of the caller of the thunk now running (its return address at [RSP]) into the state at O"
  (declare (type u32 o))
  (dotimes (i 16) (setf (xsr o i) (gpr i)))
  (setf (xsr o 16) (mem-read 64 (gpr 4) :le))
  (setf (xsr o 4) (+ (gpr 4) 8))
  nil)

(defun xseh-ctx-get (ctx o)
  "the integer registers and RIP of the CONTEXT at CTX into the state at O"
  (declare (type u64 ctx) (type u32 o))
  (dotimes (i 16) (setf (xsr o i) (mem-read 64 (+ ctx (+ #x78 (* 8 i))) :le)))
  (setf (xsr o 16) (mem-read 64 (+ ctx #xF8) :le))
  nil)

(defun xseh-ctx-put (ctx o)
  "the state at O into the CONTEXT at CTX: zeroed, the flags (100003h), the integer registers and RIP"
  (declare (type u64 ctx) (type u32 o))
  (guest-zero (wrap 32 ctx) +xseh-ctx-size+)
  (mem-write 32 (+ ctx #x30) #x100003 :le)
  (dotimes (i 16) (mem-write 64 (+ ctx (+ #x78 (* 8 i))) (xsr o i) :le))
  (mem-write 64 (+ ctx #xF8) (xsr o 16) :le)
  nil)

(defun xseh-resume (o)
  "the CPU takes the state at O: its registers and RIP; the thunk that is running does not return"
  (declare (type u32 o))
  (dotimes (i 16) (setf (gpr i) (xsr o i)))
  (setf (isa.x86:x86-rip *cpu*) (xsr o 16))
  (setq *cpu-rip-set* 1)
  nil)

(defun xseh-leave-nested ()
  "the nested run of a handler ends: the CPU is at the return thunk, so guest-call returns to the dispatch"
  (setf (isa.x86:x86-rip *cpu*) +return-thunk+)
  (setq *cpu-rip-set* 1)
  nil)

;;; ---- the unwind ---------------------------------------------------------------------------------

(defun xseh-ret-p (pc)
  "RIP at a ret (C3h, C2h): an epilog, not unwound here"
  (declare (type u64 pc))
  (let ((b (mem-read 8 pc :le)))
    (or (= b #xC3) (= b #xC2))))

(defun xseh-unwind-frame (o e pc)
  "undo the frame of the function at E (its RUNTIME_FUNCTION) that holds PC, in the state at O, its
   prolog and its body and its chained infos -> 0, or 1 when refused (the state is then not whole)"
  (declare (type u32 o) (type u64 e pc))
  (let* ((mi (xseh-module pc)) (base (aref *mod-base* (- mi 1)))
         (off (- (- pc base) (mem-read 32 e :le)))
         (cur (+ base (mem-read 32 (+ e 8) :le)))
         (chain 1) (r 0) (mach 0) (more 1))
    (declare (type u32 mi chain r mach more) (type u64 base off cur))
    (loop while (and (= more 1) (= r 0))
          do (let* ((vf (mem-read 8 cur :le)) (fl (ash vf -3))
                    (prolog (mem-read 8 (+ cur 1) :le)) (count (mem-read 8 (+ cur 2) :le))
                    (fb (mem-read 8 (+ cur 3) :le))
                    (fr (logand fb 15)) (fo (ash fb -4))
                    (slots (logand (+ count 1) (lognot 1)))
                    (lsd (+ cur 4 (* 2 slots)))
                    (inprolog (and (= chain 1) (<= off prolog)))
                    (bad 0) (i 0))
               (declare (type u64 vf fl prolog count fb fr fo slots lsd) (type u32 bad i))
               (cond
                 ((> chain +xseh-chain-max+) (xseh-refuse 0) (setq r 1))
                 ((/= (logand vf 7) 1) (xseh-refuse 0) (setq r 1))
                 ((and (= chain 1) (not inprolog) (xseh-ret-p pc)) (xseh-refuse 1) (setq r 1))
                 (t
                  (when (and (= chain 1) (not inprolog) (/= fr 0))
                    (setf (xsr o 4) (- (xsr o fr) (* 16 fo))))
                  (when (= chain 1)
                    (setq *xseh-frame* (xsr o 4)))
                  (when inprolog
                    (loop while (and (< i count) (> (mem-read 8 (+ cur 4 (* 2 i)) :le) off))
                          do (setq i (+ i 1))))
                  (loop while (and (< i count) (= bad 0))
                        do (let* ((c (+ cur 4 (* 2 i))) (b1 (mem-read 8 (+ c 1) :le))
                                  (op (logand b1 15)) (info (ash b1 -4)) (sp (xsr o 4)))
                             (declare (type u64 c b1 op info sp))
                             (cond
                               ((and inprolog (/= fr 0) (or (= op 4) (= op 5) (= op 8) (= op 9)))
                                (setq bad 3))
                               ((= op 0)
                                (setf (xsr o info) (mem-read 64 sp :le))
                                (setf (xsr o 4) (+ sp 8))
                                (setq i (+ i 1)))
                               ((= op 1)
                                (cond ((= info 0)
                                       (setf (xsr o 4) (+ sp (* 8 (mem-read 16 (+ c 2) :le))))
                                       (setq i (+ i 2)))
                                      ((= info 1)
                                       (setf (xsr o 4) (+ sp (mem-read 32 (+ c 2) :le)))
                                       (setq i (+ i 3)))
                                      (t (setq bad 1))))
                               ((= op 2)
                                (setf (xsr o 4) (+ sp (+ 8 (* 8 info))))
                                (setq i (+ i 1)))
                               ((= op 3) (setq i (+ i 1)))
                               ((= op 4)
                                (setf (xsr o info) (mem-read 64 (+ sp (* 8 (mem-read 16 (+ c 2) :le))) :le))
                                (setq i (+ i 2)))
                               ((= op 5)
                                (setf (xsr o info) (mem-read 64 (+ sp (mem-read 32 (+ c 2) :le)) :le))
                                (setq i (+ i 3)))
                               ((= op 8) (xseh-refuse 8) (setq i (+ i 2)))
                               ((= op 9) (xseh-refuse 8) (setq i (+ i 3)))
                               ((= op 10)
                                (cond ((= info 0)
                                       (setf (xsr o 16) (mem-read 64 sp :le))
                                       (setf (xsr o 4) (mem-read 64 (+ sp 24) :le)))
                                      (t
                                       (setf (xsr o 16) (mem-read 64 (+ sp 8) :le))
                                       (setf (xsr o 4) (mem-read 64 (+ sp 32) :le))))
                                (setq mach 1)
                                (setq i (+ i 1)))
                               (t (setq bad 1)))))
                  (cond ((= bad 1) (xseh-refuse 2) (setq r 1))
                        ((= bad 3) (xseh-refuse 3) (setq r 1))
                        ((/= (logand fl 4) 0)
                         ;; the chained RUNTIME_FUNCTION after the codes names the next unwind info
                         (setq cur (+ base (mem-read 32 (+ lsd 8) :le)))
                         (setq chain (+ chain 1)))
                        (t
                         (setq more 0)
                         (when (and (not inprolog) (/= (logand fl 3) 0))
                           (setq *xseh-handler* (+ base (mem-read 32 lsd :le)))
                           (setq *xseh-hdata* (+ lsd 4)))))))))
    (when (= r 0)
      (when (= mach 0)
        (setf (xsr o 16) (mem-read 64 (xsr o 4) :le))
        (setf (xsr o 4) (+ (xsr o 4) 8))))
    r))

(defun xseh-unwind-one (o)
  "undo the frame that the state at O is in (a leaf: the return address at [RSP]) -> 0 done, 1 refused, 2 RIP 0.
   Sets *xseh-handler*, *xseh-hdata* (0 when none) and *xseh-frame* (the establisher)."
  (declare (type u32 o))
  (let ((pc (xsr o 16)) (r 0))
    (declare (type u64 pc) (type u32 r))
    (setq *xseh-handler* 0 *xseh-hdata* 0 *xseh-frame* (xsr o 4))
    (let ((e (xseh-lookup pc)))
      (declare (type u64 e))
      (cond ((/= e 0) (setq r (xseh-unwind-frame o e pc)))
            ((= pc 0) (setq r 2))
            (t (setf (xsr o 16) (mem-read 64 (xsr o 4) :le))
               (setf (xsr o 4) (+ (xsr o 4) 8)))))
    r))

;;; ---- the dispatch ----------------------------------------------------------------------------------

(defun xseh-block (l)
  "level L's block in the HLE heap (1 to 4): the record at 0, the CONTEXT at 100h, the DISPATCHER_CONTEXT at 600h;
   0 when the heap is full"
  (declare (type u32 l))
  (when (= (aref *xseh-blocks* l) 0)
    (setf (aref *xseh-blocks* l) (heap-alloc +xseh-block-size+)))
  (aref *xseh-blocks* l))

(defun xseh-record (rec code flags addr n args)
  "EXCEPTION_RECORD at REC: the code, flags, no nested record, ADDR, N information words copied from ARGS (0 for none)"
  (declare (type u64 rec code flags addr n args))
  (let ((k (if (> n 15) 15 n)))
    (declare (type u64 k))
    (mem-write 32 rec code :le)
    (mem-write 32 (+ rec 4) flags :le)
    (mem-write 64 (+ rec 8) 0 :le)
    (mem-write 64 (+ rec 16) addr :le)
    (mem-write 32 (+ rec 24) k :le)
    (dotimes (i 15)
      (mem-write 64 (+ rec (+ 32 (* 8 i)))
                 (if (and (< i k) (/= args 0)) (mem-read 64 (+ args (* 8 i)) :le) 0) :le))
    nil))

(defun xseh-dctx (d pc frame tip ctx handler hdata)
  "DISPATCHER_CONTEXT at D for the function at PC (its entry and image base found from PC)"
  (declare (type u64 d pc frame tip ctx handler hdata))
  (let ((e (xseh-lookup pc)))
    (declare (type u64 e))
    (mem-write 64 d pc :le)
    (mem-write 64 (+ d 8) (xseh-base pc) :le)
    (mem-write 64 (+ d 16) e :le)
    (mem-write 64 (+ d 24) frame :le)
    (mem-write 64 (+ d 32) tip :le)
    (mem-write 64 (+ d 40) ctx :le)
    (mem-write 64 (+ d 48) handler :le)
    (mem-write 64 (+ d 56) hdata :le)
    nil))

(defun xseh-stop (code)
  "the title stops with CODE (no handler took the exception)"
  (declare (type u64 code))
  (xseh-refuse 4)
  (setq *cpu-stopped* 1)
  (setq *exit-code* (wrap 32 code))
  nil)

(defun xseh-dispatch (rec code)
  "the first pass for the record REC (level depth+1's block): a handler continues the execution (the CPU resumes),
   or none does (the title stops)"
  (declare (type u64 rec code))
  (let* ((l (+ *xseh-depth* 1)) (o (xseh-lvl l)) (blk (xseh-block l)) (done 0))
    (declare (type u32 l o) (type u64 blk) (type u32 done))
    (setq *xseh-depth* l)
    (xseh-cpu-caller o)
    (loop while (= done 0)
          do (let ((pc (xsr o 16)))
               (declare (type u64 pc))
               (cond
                 ((= pc 0) (setq done 2))
                 (t
                  (xseh-copy +xs-w+ o)
                  (let ((st (xseh-unwind-one +xs-w+)) (h *xseh-handler*)
                        (hd *xseh-hdata*) (fr *xseh-frame*))
                    (declare (type u32 st) (type u64 h hd fr))
                    (cond
                      ((= st 1) (setq done 3))
                      ((= st 2) (setq done 2))
                      (t
                       (when (/= h 0)
                         (let ((ctx (+ blk #x100)) (dctx (+ blk #x600)) (disp 0))
                           (declare (type u64 ctx dctx disp))
                           (xseh-ctx-put ctx o)
                           (xseh-dctx dctx pc fr 0 ctx h hd)
                           (setq disp (guest-call h rec fr ctx dctx))
                           (cond ((/= *xseh-pending* 0) (setq done 4))
                                 ((= disp 0) (xseh-ctx-get ctx o) (setq done 4))
                                 ((= disp 1) nil)
                                 (t (xseh-refuse 5) (setq done 3)))))
                       (when (= done 0)
                         (when (= (xseh-unwind-one o) 1)
                           (setq done 3))))))))))
    (cond ((= done 4)
           (when (/= *xseh-pending* 0)
             (xseh-copy o +xs-pend+)
             (setq *xseh-pending* 0))
           (xseh-resume o))
          ((= done 2) (xseh-stop code))
          (t (setq *cpu-stopped* 1)))
    (setq *xseh-depth* (- *xseh-depth* 1))
    nil))

(defun xseh-unwind-to (target tip rec retval)
  "RtlUnwindEx: the walk from the frame the dispatch handles (or from the caller, outside one) to the frame of
   TARGET, the handlers of the frames below it called with EXCEPTION_UNWINDING, then resume at TIP with RETVAL"
  (declare (type u64 target tip rec retval))
  (let* ((d *xseh-depth*) (done 0) (k 0))
    (declare (type u32 d done) (type u64 k))
    (if (= d 0)
        (xseh-cpu-caller +xs-walk+)
        (xseh-copy +xs-walk+ (xseh-lvl d)))
    (when (/= rec 0)
      (mem-write 32 (+ rec 4) (logior (mem-read 32 (+ rec 4) :le) 2) :le))
    (loop while (and (= done 0) (< k +xseh-steps+))
          do (setq k (+ k 1))
             (let ((pc (xsr +xs-walk+ 16)))
               (declare (type u64 pc))
               (cond
                 ((= pc 0) (xseh-refuse 6) (setq done 3))
                 (t
                  (xseh-copy +xs-w+ +xs-walk+)
                  (let ((st (xseh-unwind-one +xs-w+)) (h *xseh-handler*)
                        (hd *xseh-hdata*) (fr *xseh-frame*))
                    (declare (type u32 st) (type u64 h hd fr))
                    (cond
                      ((/= st 0) (setq done 3))
                      ((= fr target)
                       (setf (xsr +xs-walk+ 16) tip)
                       (setf (xsr +xs-walk+ 0) retval)
                       (setq done 1))
                      (t
                       (let ((blk (if (> d (- +xseh-levels-max+ 1)) 0 (xseh-block (+ d 1)))))
                         (declare (type u64 blk))
                         (when (and (/= h 0) (/= rec 0) (/= blk 0))
                           (let ((ctx (+ blk #x100)) (dctx (+ blk #x600)))
                             (declare (type u64 ctx dctx))
                             (xseh-ctx-put ctx +xs-walk+)
                             (xseh-dctx dctx pc fr tip ctx h hd)
                             (guest-call h rec fr ctx dctx))))
                       (when (= (xseh-unwind-one +xs-walk+) 1)
                         (setq done 3)))))))))
    (when (= done 0) (xseh-refuse 6) (setq done 3))
    (cond ((= done 1)
           (if (= d 0)
               (xseh-resume +xs-walk+)
               (progn (xseh-copy +xs-pend+ +xs-walk+)
                      (setq *xseh-pending* 1)
                      (xseh-leave-nested))))
          (t (setq *cpu-stopped* 1)))
    nil))

;;; ---- the HLE functions ---------------------------------------------------------------------------

;; kernel32 exports these and forwards them to ntdll (src/os/win32/dll/kernel32.lisp); the api-set
;; ms-win-core-rtlsupport maps to ntdll.dll (src/sys/xsx/params.lisp). Both names are bound.
(defxhle ("kernel32.dll" "ntdll.dll") "RtlLookupFunctionEntry"
  :ret :addr :args ((control-pc :u64) (p-image-base :addr) (p-history :addr))
  (let ((e (xseh-lookup control-pc)))
    (declare (type u64 e))
    (when (and (/= e 0) (/= p-image-base 0))
      (mem-write 64 p-image-base (xseh-base control-pc) :le))
    e))

(defxhle ("kernel32.dll" "ntdll.dll") "RtlVirtualUnwind"
  :ret :addr :args ((handler-type :u32) (image-base :u64) (control-pc :u64) (function-entry :addr)
                    (context-record :addr) (p-handler-data :addr) (p-establisher :addr) (context-pointers :addr))
  (let ((h 0) (st 0))
    (declare (type u64 h) (type u32 st))
    (xseh-ctx-get context-record +xs-w+)
    (setf (xsr +xs-w+ 16) control-pc)
    (setq *xseh-handler* 0 *xseh-hdata* 0 *xseh-frame* (xsr +xs-w+ 4))
    (if (= function-entry 0)
        (progn (xseh-refuse 6) (setq st 1))
        (setq st (xseh-unwind-frame +xs-w+ function-entry control-pc)))
    (when (= st 0)
      (dotimes (i 16) (mem-write 64 (+ context-record (+ #x78 (* 8 i))) (xsr +xs-w+ i) :le))
      (mem-write 64 (+ context-record #xF8) (xsr +xs-w+ 16) :le)
      (when (/= p-handler-data 0) (mem-write 64 p-handler-data *xseh-hdata* :le))
      (when (/= p-establisher 0) (mem-write 64 p-establisher *xseh-frame* :le))
      (setq h (if (= (logand handler-type 3) 0) 0 *xseh-handler*)))
    h))

;; RaiseException: kernel32 and kernelbase (src/os/win32/dll/kernelbase.lisp declares it there too)
(defxhle ("kernel32.dll" "kernelbase.dll") "RaiseException"
  :ret :void :args ((dw-exception-code :u32) (dw-exception-flags :u32)
                    (n-number-of-arguments :u32) (lp-arguments :addr))
  (let* ((l (+ *xseh-depth* 1)) (rec (if (> l +xseh-levels-max+) 0 (xseh-block l))))
    (declare (type u32 l) (type u64 rec))
    (if (= rec 0)
        (progn (xseh-refuse 7) (setq *cpu-stopped* 1))
        (progn
          (xseh-record rec dw-exception-code dw-exception-flags (mem-read 64 (gpr 4) :le)
                       n-number-of-arguments lp-arguments)
          (xseh-dispatch rec dw-exception-code)))))

(defxhle ("kernel32.dll" "ntdll.dll") "RtlUnwindEx"
  :ret :void :args ((target-frame :addr) (target-ip :addr) (p-record :addr) (return-value :addr)
                    (context-record :addr) (history :addr))
  (if (/= context-record 0)
      (progn (xseh-refuse 9) (setq *cpu-stopped* 1))
      (xseh-unwind-to target-frame target-ip p-record return-value)))

(defxhle "vcruntime140.dll" "_CxxThrowException"
  :ret :void :args ((p-thrown :addr) (p-throw-info :addr))
  (let* ((ra (mem-read 64 (gpr 4) :le)) (l (+ *xseh-depth* 1))
         (rec (if (> l +xseh-levels-max+) 0 (xseh-block l))))
    (declare (type u64 ra rec) (type u32 l))
    (if (= rec 0)
        (progn (xseh-refuse 7) (setq *cpu-stopped* 1))
        (progn
          (xseh-record rec +xseh-msvc+ #x81 ra 4 0)
          (mem-write 64 (+ rec 32) +xseh-magic+ :le)
          (mem-write 64 (+ rec 40) p-thrown :le)
          (mem-write 64 (+ rec 48) p-throw-info :le)
          (mem-write 64 (+ rec 56) (xseh-base ra) :le)
          (xseh-dispatch rec +xseh-msvc+)))))
