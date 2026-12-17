;;;; xtask.lisp - XTaskQueue and XAsync: queued callbacks and asynchronous operations (xgameruntime.dll).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Facts from [BLACKWALL] (xgameruntime_abi.h's XTaskQueue.h, XAsync.h and
;;;; XAsyncProvider.h: the prototypes, the dispatch modes Manual 0,
;;;; ThreadPool 1, SerializedThreadPool 2, Immediate 3, the ports Work 0 and
;;;; Completion 1, XAsyncBlock {queue, context, callback, internal[32]},
;;;; XAsyncProviderData {async, bufferSize, buffer, context}, the operations
;;;; Begin 0, DoWork 1, GetResult 2, Cancel 3, Cleanup 4, the HRESULTs; the
;;;; behaviour as its task queue engine gives it):
;;;; - A queue has two ports, each with its dispatch mode; a composite queue
;;;;   is made of two other queues' ports. A callback submitted to a port
;;;;   runs once, with its context and a "canceled" flag; an Immediate port
;;;;   runs it in the submit; a Manual port when XTaskQueueDispatch is called
;;;;   on it (true when one ran); a thread-pool port by itself. A delayed one
;;;;   becomes ready when its time comes. The errors: a null out pointer
;;;;   E_POINTER, an unknown queue, a port above 1, a null callback or a mode
;;;;   above 3 E_INVALIDARG, a terminated queue E_ABORT.
;;;; - XTaskQueueTerminate(queue, wait, context, callback): no submit is
;;;;   taken any more; the queued callbacks (the delayed ones too) are
;;;;   delivered canceled; then the termination callback; WAIT delivers them
;;;;   in the call. A second terminate is E_ABORT.
;;;; - XTaskQueueCloseHandle: the last handle drops what a Manual port still
;;;;   holds of the queue. The process's queue is made on first use with two
;;;;   ThreadPool ports; XTaskQueueGetCurrentProcessTaskQueue gives a handle
;;;;   the caller closes (false, NULL once it was set to none).
;;;;   XTaskQueueRegisterWaiter is E_NOT_SUPPORTED (80070032h) where there
;;;;   are no Win32 wait handles; a monitor is called (context, queue, port)
;;;;   when a callback is submitted.
;;;; - XAsyncBegin(block, context, identity, name, provider): the block's
;;;;   queue (duplicated), or the process's (none: E_NO_TASK_QUEUE,
;;;;   800701ABh); the provider called with Begin, a failure completing the
;;;;   operation. XAsyncSchedule(block, delay): its DoWork on the work port
;;;;   (a second schedule before it ran: E_UNEXPECTED, 8000FFFFh). DoWork's
;;;;   result completes the operation unless it is E_PENDING (8000000Ah).
;;;;   XAsyncComplete(block, result, size): the first result is kept (a
;;;;   failure has size 0), the block's completion routine queued on the
;;;;   completion port. An operation with no result left is cleaned up
;;;;   (the provider's Cleanup) after its routine; one with a result when
;;;;   XAsyncGetResult copies it (GetResult). XAsyncGetStatus(block, wait):
;;;;   the status, E_PENDING while it runs. XAsyncGetResultSize: E_POINTER
;;;;   for a null pointer, the size (0 after a failure). XAsyncGetResult:
;;;;   a failure's status, another identity E_INVALIDARG, no result
;;;;   E_NOT_SUPPORTED, a small buffer E_NOT_SUFFICIENT_BUFFER (8007007Ah).
;;;;   XAsyncRun(block, work): Begin and Schedule, WORK(block)'s result the
;;;;   operation's. XAsyncCancel: the provider's Cancel while it runs.
;;;;
;;;; Here, deterministic, on the machine's one thread: a callback is guest
;;;; code called with GUEST-CALL. A thread-pool port's callbacks run at the
;;;; end of the HLE call that made them ready, or between two slices of the
;;;; run (HLE-SLICE), in the order they were submitted. Time is the
;;;; instructions run, 1000000 a millisecond; a Dispatch or a wait that has
;;;; only a delayed callback to wait for moves the time on to it. A wait
;;;; (XAsyncGetStatus with WAIT, XTaskQueueTerminate with WAIT) runs the
;;;; callbacks it waits for itself, from a thread-pool or a Manual port. A
;;;; queue handle is an address in the HLE's objects (layout.lisp's
;;;; +HOBJ-BASE+, 64 bytes a queue, its port handles at +32 and +40). The
;;;; block's internal bytes hold the operation's slot (+0), its status
;;;; (+8) and a signature (+12). At most 32 queues, 256 queued callbacks
;;;; and 64 operations at a time (more: E_OUTOFMEMORY, said once).

(in-package :os.xbox)

(defconstant +e-abort+ #x80004004)
(defconstant +e-fail+ #x80004005)
(defconstant +e-pending+ #x8000000A)
(defconstant +e-unexpected+ #x8000FFFF)
(defconstant +e-outofmemory+ #x8007000E)
(defconstant +e-not-supported+ #x80070032)
(defconstant +e-not-sufficient-buffer+ #x8007007A)
(defconstant +e-no-task-queue+ #x800701AB)

(defconstant +queues+ 32)
(defconstant +items+ 256)
(defconstant +asyncs+ 64)
(defconstant +monitors+ 4)                 ; a queue's
(defconstant +async-data+ (+ +hobj-base+ #x4000))    ; each operation's XAsyncProviderData, 32 bytes
(defconstant +async-signature+ #x41535358)
(defconstant +insns-per-ms+ 1000000)

;; an item's kind: a guest callback, an operation's DoWork, an operation's completion routine
(defconstant +item-callback+ 0)
(defconstant +item-work+ 1)
(defconstant +item-done+ 2)

;; an operation's kind: a provider in guest code, XAsyncRun's work function, the HLE's own (XUserAddAsync, ...)
(defconstant +as-provider+ 0)
(defconstant +as-run+ 1)
(defconstant +as-hle+ 2)

(declaim (type (simple-array u32 (32)) *q-refs* *q-pending*)
         (type (simple-array u8 (32)) *q-state*)
         (type (simple-array u32 (64)) *q-port*)
         (type (simple-array u8 (64)) *q-mode*)
         (type (simple-array u64 (32)) *q-term-cb* *q-term-ctx*)
         (type (simple-array u64 (128)) *q-mon-cb* *q-mon-ctx*)
         (type (simple-array u8 (256)) *it-used* *it-kind* *it-cancel*)
         (type (simple-array u32 (256)) *it-port* *it-owner*)
         (type (simple-array u64 (256)) *it-cb* *it-ctx* *it-due* *it-seq*)
         (type (simple-array u8 (64)) *as-used* *as-kind* *as-sched* *as-cleaned*)
         (type (simple-array u32 (64)) *as-queue* *as-status* *as-op*)
         (type (simple-array u64 (64)) *as-block* *as-provider* *as-ctx* *as-identity* *as-size* *as-result*)
         (type u64 *xgr-seq* *xgr-skip* *xgr-mon-token*) (type u32 *xgr-items* *xgr-full-said*)
         (type u8 *xgr-pumping* *xgr-proc-cleared*) (type (signed-byte 32) *xgr-proc-q*))
(defparameter *q-refs* (make-array 32 :element-type 'u32 :initial-element 0))
(defparameter *q-pending* (make-array 32 :element-type 'u32 :initial-element 0))   ; its queued callbacks
(defparameter *q-state* (make-array 32 :element-type 'u8 :initial-element 0))      ; 0 free, 1 active, 2 terminated
(defparameter *q-port* (make-array 64 :element-type 'u32 :initial-element 0))      ; port I's storage (Q*2+I's own)
(defparameter *q-mode* (make-array 64 :element-type 'u8 :initial-element 0))       ; a storage's dispatch mode
(defparameter *q-term-cb* (make-array 32 :element-type 'u64 :initial-element 0))
(defparameter *q-term-ctx* (make-array 32 :element-type 'u64 :initial-element 0))
(defparameter *q-mon-cb* (make-array 128 :element-type 'u64 :initial-element 0))
(defparameter *q-mon-ctx* (make-array 128 :element-type 'u64 :initial-element 0))
(defparameter *it-used* (make-array 256 :element-type 'u8 :initial-element 0))
(defparameter *it-kind* (make-array 256 :element-type 'u8 :initial-element 0))
(defparameter *it-cancel* (make-array 256 :element-type 'u8 :initial-element 0))
(defparameter *it-port* (make-array 256 :element-type 'u32 :initial-element 0))
(defparameter *it-owner* (make-array 256 :element-type 'u32 :initial-element 0))
(defparameter *it-cb* (make-array 256 :element-type 'u64 :initial-element 0))
(defparameter *it-ctx* (make-array 256 :element-type 'u64 :initial-element 0))
(defparameter *it-due* (make-array 256 :element-type 'u64 :initial-element 0))
(defparameter *it-seq* (make-array 256 :element-type 'u64 :initial-element 0))
(defparameter *as-used* (make-array 64 :element-type 'u8 :initial-element 0))
(defparameter *as-kind* (make-array 64 :element-type 'u8 :initial-element 0))
(defparameter *as-sched* (make-array 64 :element-type 'u8 :initial-element 0))
(defparameter *as-cleaned* (make-array 64 :element-type 'u8 :initial-element 0))
(defparameter *as-queue* (make-array 64 :element-type 'u32 :initial-element 0))
(defparameter *as-status* (make-array 64 :element-type 'u32 :initial-element 0))
(defparameter *as-op* (make-array 64 :element-type 'u32 :initial-element 0))        ; an HLE operation's number
(defparameter *as-block* (make-array 64 :element-type 'u64 :initial-element 0))
(defparameter *as-provider* (make-array 64 :element-type 'u64 :initial-element 0))
(defparameter *as-ctx* (make-array 64 :element-type 'u64 :initial-element 0))
(defparameter *as-identity* (make-array 64 :element-type 'u64 :initial-element 0))
(defparameter *as-size* (make-array 64 :element-type 'u64 :initial-element 0))
(defparameter *as-result* (make-array 64 :element-type 'u64 :initial-element 0))   ; an HLE operation's result
(defparameter *xgr-seq* 0)
(defparameter *xgr-skip* 0)
(defparameter *xgr-mon-token* 0)
(defparameter *xgr-items* 0)
(defparameter *xgr-full-said* 0)
(defparameter *xgr-pumping* 0)
(defparameter *xgr-proc-cleared* 0)
(defparameter *xgr-proc-q* -1)
(declaim (type u32 *xgr-begun*) (type u64 *xgr-result*))
(defparameter *xgr-begun* 0)             ; the slot of the operation ASYNC-BEGIN made
(defparameter *xgr-result* 0)            ; the value of the HLE operation HLE-ASYNC-RESULT ended

(defun xtask-reset ()
  (dotimes (q +queues+)
    (setf (aref *q-refs* q) 0 (aref *q-pending* q) 0 (aref *q-state* q) 0 (aref *q-term-cb* q) 0
          (aref *q-term-ctx* q) 0))
  (dotimes (i 64) (setf (aref *q-port* i) 0 (aref *q-mode* i) 0))
  (dotimes (i 128) (setf (aref *q-mon-cb* i) 0 (aref *q-mon-ctx* i) 0))
  (dotimes (i +items+) (setf (aref *it-used* i) 0))
  (dotimes (s +asyncs+) (setf (aref *as-used* s) 0))
  (setq *xgr-seq* 0 *xgr-skip* 0 *xgr-mon-token* 0 *xgr-items* 0 *xgr-full-said* 0 *xgr-pumping* 0
        *xgr-proc-cleared* 0 *xgr-proc-q* -1)
  nil)

(defun hr-failed-p (hr) (declare (type u64 hr)) (logbitp 31 hr))

(defun xgr-full (what)
  (declare (type u32 what))
  (when (= *xgr-full-said* 0)
    (setq *xgr-full-said* 1)
    (case what
      (0 (say 0 "xgr: no room for another task queue: E_OUTOFMEMORY"))
      (1 (say 0 "xgr: no room for another queued callback: E_OUTOFMEMORY"))
      (otherwise (say 0 "xgr: no room for another async operation: E_OUTOFMEMORY"))))
  +e-outofmemory+)

(defun xgr-now () (+ (floor *cpu-insns* +insns-per-ms+) *xgr-skip*))

;;; ---- queues ---------------------------------------------------------------------------------

(defun q-handle (q) (declare (type u32 q)) (+ +hobj-base+ (* 64 q)))

(defun q-of (h)
  "the queue of handle H, -1 for none"
  (declare (type u64 h))
  (if (and (>= h +hobj-base+) (< h (+ +hobj-base+ (* 64 +queues+))) (= (logand h 63) 0)
           (/= (aref *q-state* (floor (- h +hobj-base+) 64)) 0))
      (floor (- h +hobj-base+) 64)
      -1))

(defun port-of (h)
  "the storage port of port handle H, -1 for none"
  (declare (type u64 h))
  (let ((q (q-of (logand h (lognot 63)))) (o (logand h 63)))
    (if (or (< q 0) (and (/= o 32) (/= o 40)))
        -1
        (aref *q-port* (+ (* 2 q) (if (= o 32) 0 1))))))

(defun q-new (work completion)
  "a queue whose ports are the storages WORK and COMPLETION -> its index, -1 when there is no room"
  (declare (type u32 work completion))
  (let ((r -1))
    (declare (type (signed-byte 32) r))
    (dotimes (q +queues+)
      (when (and (< r 0) (= (aref *q-state* q) 0)) (setq r q)))
    (when (>= r 0)
      (setf (aref *q-state* r) 1 (aref *q-refs* r) 1 (aref *q-pending* r) 0 (aref *q-term-cb* r) 0
            (aref *q-port* (* 2 r)) work (aref *q-port* (+ (* 2 r) 1)) completion)
      (dotimes (k +monitors+) (setf (aref *q-mon-cb* (+ (* r +monitors+) k)) 0))
      (mem-write 32 (q-handle r) #x51545358 :le))
    r))

(defun q-new-modes (work completion)
  (declare (type u32 work completion))
  (let ((q -1))
    (declare (type (signed-byte 32) q))
    (dotimes (k +queues+)
      (when (and (< q 0) (= (aref *q-state* k) 0)) (setq q k)))
    (if (< q 0)
        -1
        (progn (setf (aref *q-mode* (* 2 q)) work (aref *q-mode* (+ (* 2 q) 1)) completion)
               (q-new (* 2 q) (+ (* 2 q) 1))))))

(defun process-queue ()
  "the process's queue, made with two ThreadPool ports at its first use -> its index, -1 when set to none"
  (when (and (< *xgr-proc-q* 0) (= *xgr-proc-cleared* 0))
    (setq *xgr-proc-q* (q-new-modes 1 1)))
  *xgr-proc-q*)

(defun q-finish (q)
  "after a callback of queue Q ran or was dropped: its termination callback once nothing is left, and the slot
   freed once no handle and no callback are left"
  (declare (type u32 q))
  (when (= (aref *q-pending* q) 0)
    (when (and (= (aref *q-state* q) 2) (/= (aref *q-term-cb* q) 0))
      (let ((cb (aref *q-term-cb* q)))
        (setf (aref *q-term-cb* q) 0)
        (guest-call cb (aref *q-term-ctx* q) 0 0 0)))
    (when (= (aref *q-refs* q) 0) (setf (aref *q-state* q) 0)))
  nil)

;;; ---- the queued callbacks --------------------------------------------------------------------

(defun item-new (port owner kind cb ctx delay)
  "a callback queued on storage PORT for queue OWNER -> its slot, -1 when there is no room"
  (declare (type u32 port owner kind) (type u64 cb ctx delay))
  (let ((r -1))
    (declare (type (signed-byte 32) r))
    (dotimes (i +items+)
      (when (and (< r 0) (= (aref *it-used* i) 0)) (setq r i)))
    (when (>= r 0)
      (setq *xgr-seq* (+ *xgr-seq* 1) *xgr-items* (+ *xgr-items* 1))
      (setf (aref *it-used* r) 1 (aref *it-port* r) port (aref *it-owner* r) owner (aref *it-kind* r) kind
            (aref *it-cb* r) cb (aref *it-ctx* r) ctx (aref *it-due* r) (+ (xgr-now) delay)
            (aref *it-seq* r) *xgr-seq* (aref *it-cancel* r) 0)
      (setf (aref *q-pending* owner) (+ (aref *q-pending* owner) 1)))
    r))

(defun item-next (port1 port2 pool horizon)
  "the next callback to run: the earliest submitted that is due by HORIZON (ms) on storage PORT1 or PORT2
   (64: none), or with POOL 1 on any thread-pool port -> its slot, -1 for none"
  (declare (type u32 port1 port2 pool) (type u64 horizon))
  (let ((r -1) (seq 0))
    (declare (type (signed-byte 32) r) (type u64 seq))
    (dotimes (i +items+)
      (when (and (= (aref *it-used* i) 1) (<= (aref *it-due* i) horizon)
                 (or (= (aref *it-port* i) port1) (= (aref *it-port* i) port2)
                     (and (= pool 1) (let ((m (aref *q-mode* (aref *it-port* i)))) (or (= m 1) (= m 2)))))
                 (or (< r 0) (< (aref *it-seq* i) seq)))
        (setq r i seq (aref *it-seq* i))))
    r))

(declaim (notinline async-work async-done))

(defun item-run (i)
  "run the queued callback I (its slot freed first); the time moves on to its due time"
  (declare (type u32 i))
  (let ((kind (aref *it-kind* i)) (cb (aref *it-cb* i)) (ctx (aref *it-ctx* i)) (cancel (aref *it-cancel* i))
        (owner (aref *it-owner* i)))
    (when (> (aref *it-due* i) (xgr-now)) (setq *xgr-skip* (+ *xgr-skip* (- (aref *it-due* i) (xgr-now)))))
    (setf (aref *it-used* i) 0)
    (setq *xgr-items* (- *xgr-items* 1))
    (case kind
      (0 (guest-call cb ctx cancel 0 0))
      (1 (async-work (wrap 32 ctx) cancel))
      (otherwise (async-done (wrap 32 ctx))))
    (setf (aref *q-pending* owner) (- (aref *q-pending* owner) 1))
    (q-finish owner))
  nil)

(defun xgr-pump ()
  "run every thread-pool callback that is due (not inside another pump)"
  (when (and (= *xgr-pumping* 0) (> *xgr-items* 0))
    (setq *xgr-pumping* 1)
    (let ((i (item-next 64 64 1 (xgr-now))))
      (declare (type (signed-byte 32) i))
      (loop while (>= i 0)
            do (item-run i)
               (setq i (item-next 64 64 1 (xgr-now)))))
    (setq *xgr-pumping* 0))
  nil)

(defun hle-after-call ()
  "the end of every HLE call: the thread-pool callbacks it made due run, the call's result kept"
  (when (and (> *xgr-items* 0) (= *xgr-pumping* 0) (= *cpu-rip-set* 0) (= *cpu-stopped* 0))
    (let ((rax (gpr 0)) (x0 (xmm 0)))
      (xgr-pump)
      (setf (gpr 0) rax (xmm 0) x0)))
  nil)

(defun submit (q p delay ctx cb kind)
  "submit to port P of queue Q (valid) a callback of KIND -> an HRESULT"
  (declare (type u32 q p kind) (type u64 delay ctx cb))
  (let ((port (aref *q-port* (+ (* 2 q) p))))
    (cond ((/= (aref *q-state* q) 1) +e-abort+)
          ((and (= delay 0) (= (aref *q-mode* port) 3))
           ;; Immediate: run in the call
           (q-monitors q p)
           (let ((i (item-new port q kind cb ctx 0)))
             (if (< i 0) (xgr-full 1) (progn (item-run (wrap 32 i)) 0))))
          (t (let ((i (item-new port q kind cb ctx delay)))
               (if (< i 0)
                   (xgr-full 1)
                   (progn (when (= delay 0) (q-monitors q p)) 0)))))))

(defun q-monitors (q p)
  (declare (type u32 q p))
  (dotimes (k +monitors+)
    (let ((cb (aref *q-mon-cb* (+ (* q +monitors+) k))))
      (when (/= cb 0) (guest-call cb (aref *q-mon-ctx* (+ (* q +monitors+) k)) (q-handle q) p 0))))
  nil)

;;; ---- XTaskQueue ------------------------------------------------------------------------------

(defxhle "xgameruntime.dll" "XTaskQueueCreate"
  (cond ((= queue 0) +e-pointer+)
        ((or (> work-dispatch-mode 3) (> completion-dispatch-mode 3)) (mem-write 64 queue 0 :le) +e-invalidarg+)
        (t (let ((q (q-new-modes (wrap 32 work-dispatch-mode) (wrap 32 completion-dispatch-mode))))
             (if (< q 0)
                 (progn (mem-write 64 queue 0 :le) (xgr-full 0))
                 (progn (mem-write 64 queue (q-handle (wrap 32 q)) :le) 0))))))

(defxhle "xgameruntime.dll" "XTaskQueueCreateComposite"
  (if (= queue 0)
      +e-pointer+
      (let ((w (port-of work-port)) (c (port-of completion-port)))
        (mem-write 64 queue 0 :le)
        (if (or (< w 0) (< c 0))
            +e-invalidarg+
            (let ((q (q-new (wrap 32 w) (wrap 32 c))))
              (if (< q 0) (xgr-full 0) (progn (mem-write 64 queue (q-handle (wrap 32 q)) :le) 0)))))))

(defxhle "xgameruntime.dll" "XTaskQueueGetPort"
  (if (= port-handle 0)
      +e-pointer+
      (progn (mem-write 64 port-handle 0 :le)
             (if (or (< (q-of queue) 0) (> port 1))
                 +e-invalidarg+
                 (progn (mem-write 64 port-handle (+ queue 32 (* 8 port)) :le) 0)))))

(defxhle "xgameruntime.dll" "XTaskQueueDuplicateHandle"
  (if (= duplicated-handle 0)
      +e-pointer+
      (let ((q (q-of queue-handle)))
        (mem-write 64 duplicated-handle 0 :le)
        (if (< q 0)
            +e-invalidarg+
            (progn (setf (aref *q-refs* q) (+ (aref *q-refs* q) 1))
                   (mem-write 64 duplicated-handle queue-handle :le) 0)))))

(defun q-close (q)
  "a handle of queue Q closed: the last one drops what its Manual ports hold of it"
  (declare (type u32 q))
  (when (> (aref *q-refs* q) 0)
    (setf (aref *q-refs* q) (- (aref *q-refs* q) 1))
    (when (= (aref *q-refs* q) 0)
      (dotimes (k +monitors+) (setf (aref *q-mon-cb* (+ (* q +monitors+) k)) 0))
      (dotimes (i +items+)
        (when (and (= (aref *it-used* i) 1) (= (aref *it-owner* i) q) (= (aref *q-mode* (aref *it-port* i)) 0))
          (setf (aref *it-used* i) 0)
          (setq *xgr-items* (- *xgr-items* 1))
          (setf (aref *q-pending* q) (- (aref *q-pending* q) 1))))
      (when (= *xgr-proc-q* q) (setq *xgr-proc-q* -1))
      (q-finish q)))
  nil)

(defxhle "xgameruntime.dll" "XTaskQueueCloseHandle"
  (let ((q (q-of queue)))
    (when (>= q 0) (q-close (wrap 32 q)))
    0))

(defxhle "xgameruntime.dll" "XTaskQueueSubmitCallback"
  (let ((q (q-of queue)))
    (if (or (< q 0) (> port 1) (= callback 0))
        +e-invalidarg+
        (submit (wrap 32 q) (wrap 32 port) 0 callback-context callback +item-callback+))))

(defxhle "xgameruntime.dll" "XTaskQueueSubmitDelayedCallback"
  (let ((q (q-of queue)))
    (if (or (< q 0) (> port 1) (= callback 0))
        +e-invalidarg+
        (submit (wrap 32 q) (wrap 32 port) delay-ms callback-context callback +item-callback+))))

(defxhle "xgameruntime.dll" "XTaskQueueDispatch"
  (let ((q (q-of queue)))
    (if (or (< q 0) (> port 1))
        0
        (let ((sp (aref *q-port* (+ (* 2 q) port))))
          (if (/= (aref *q-mode* sp) 0)
              0
              (let ((i (item-next sp sp 0 (if (= timeout-in-ms #xFFFFFFFF)
                                              #xFFFFFFFFFFFFFFFF
                                              (+ (xgr-now) timeout-in-ms)))))
                (if (< i 0) 0 (progn (item-run (wrap 32 i)) 1))))))))

(defxhle "xgameruntime.dll" "XTaskQueueIsTerminated"
  (let ((q (q-of queue)))
    (if (or (< q 0) (/= (aref *q-state* q) 1)) 1 0)))

(defxhle "xgameruntime.dll" "XTaskQueueTerminate"
  (let ((q (q-of queue)))
    (cond ((< q 0) +e-invalidarg+)
          ((/= (aref *q-state* q) 1) +e-abort+)
          (t
           (setf (aref *q-state* q) 2 (aref *q-term-cb* q) callback (aref *q-term-ctx* q) callback-context)
           ;; every callback it queued is due now, canceled
           (dotimes (i +items+)
             (when (and (= (aref *it-used* i) 1) (= (aref *it-owner* i) q))
               (setf (aref *it-cancel* i) 1 (aref *it-due* i) 0)))
           (when (/= wait 0)
             (let ((i (item-next (aref *q-port* (* 2 q)) (aref *q-port* (+ (* 2 q) 1)) 0 0)))
               (declare (type (signed-byte 32) i))
               (loop while (>= i 0)
                     do (item-run (wrap 32 i))
                        (setq i (item-next (aref *q-port* (* 2 q)) (aref *q-port* (+ (* 2 q) 1)) 0 0)))))
           (q-finish (wrap 32 q))
           0))))

(defxhle "xgameruntime.dll" "XTaskQueueGetCurrentProcessTaskQueue"
  (if (= queue 0)
      0
      (let ((q (process-queue)))
        (if (< q 0)
            (progn (mem-write 64 queue 0 :le) 0)
            (progn (setf (aref *q-refs* q) (+ (aref *q-refs* q) 1))
                   (mem-write 64 queue (q-handle (wrap 32 q)) :le) 1)))))

(defxhle "xgameruntime.dll" "XTaskQueueSetCurrentProcessTaskQueue"
  (let ((old *xgr-proc-q*) (q (q-of queue)))
    (if (>= q 0)
        (progn (setf (aref *q-refs* q) (+ (aref *q-refs* q) 1))
               (setq *xgr-proc-q* q *xgr-proc-cleared* 0))
        (setq *xgr-proc-q* -1 *xgr-proc-cleared* 1))
    (when (>= old 0) (q-close (wrap 32 old)))
    (when (>= q 0) (setq *xgr-proc-q* q))
    0))

(defxhle "xgameruntime.dll" "XTaskQueueRegisterMonitor"
  (let ((q (q-of queue)) (k -1))
    (declare (type (signed-byte 32) k))
    (cond ((or (< q 0) (= callback 0) (= token 0)) +e-invalidarg+)
          (t (dotimes (j +monitors+)
               (when (and (< k 0) (= (aref *q-mon-cb* (+ (* q +monitors+) j)) 0)) (setq k j)))
             (if (< k 0)
                 +e-outofmemory+
                 (progn (setf (aref *q-mon-cb* (+ (* q +monitors+) k)) callback
                              (aref *q-mon-ctx* (+ (* q +monitors+) k)) callback-context)
                        ;; the token: the queue's slot and the monitor's
                        (mem-write 64 token (+ (* q +monitors+) k 1) :le)
                        0))))))

(defxhle "xgameruntime.dll" "XTaskQueueUnregisterMonitor"
  (let ((q (q-of queue)))
    (when (and (>= q 0) (>= token (+ (* q +monitors+) 1)) (<= token (* (+ q 1) +monitors+)))
      (setf (aref *q-mon-cb* (- token 1)) 0))
    0))

(defxhle "xgameruntime.dll" "XTaskQueueRegisterWaiter"
  +e-not-supported+)

;; no waiter is ever registered (RegisterWaiter is refused above): the token names none, nothing is removed
(defxhle "xgameruntime.dll" "XTaskQueueUnregisterWaiter"
  0)

;;; ---- XAsync ----------------------------------------------------------------------------------

(defun async-of (block)
  "the operation slot block BLOCK is linked to, -1 for none (no operation, or detached)"
  (declare (type u64 block))
  (if (or (= block 0) (/= (mem-read 32 (+ block 36) :le) +async-signature+))
      -1
      (let ((s (mem-read 64 (+ block 24) :le)))
        (if (or (= s 0) (> s +asyncs+) (= (aref *as-used* (- s 1)) 0)) -1 (- s 1)))))

(defun block-status (block)
  "the status a block holds (a detached operation's last), E_INVALIDARG when it holds none"
  (declare (type u64 block))
  (if (or (= block 0) (/= (mem-read 32 (+ block 36) :le) +async-signature+))
      +e-invalidarg+
      (mem-read 32 (+ block 32) :le)))

(defun async-data (s) (declare (type u32 s)) (+ +async-data+ (* 32 s)))

(defun async-new (block kind ctx identity provider q)
  "an operation of BLOCK on queue Q (a handle taken), linked to it -> its slot, -1 when there is no room"
  (declare (type u64 block ctx identity provider) (type u32 kind q))
  (let ((r -1))
    (declare (type (signed-byte 32) r))
    (dotimes (s +asyncs+)
      (when (and (< r 0) (= (aref *as-used* s) 0)) (setq r s)))
    (when (>= r 0)
      (setf (aref *as-used* r) 1 (aref *as-kind* r) kind (aref *as-sched* r) 0 (aref *as-cleaned* r) 0
            (aref *as-queue* r) q (aref *as-status* r) +e-pending+ (aref *as-op* r) 0
            (aref *as-block* r) block (aref *as-provider* r) provider (aref *as-ctx* r) ctx
            (aref *as-identity* r) identity (aref *as-size* r) 0 (aref *as-result* r) 0)
      (let ((d (async-data (wrap 32 r))))
        (mem-write 64 d block :le) (mem-write 64 (+ d 8) 0 :le) (mem-write 64 (+ d 16) 0 :le)
        (mem-write 64 (+ d 24) ctx :le))
      (guest-zero (wrap 32 (+ block 24)) 32)
      (mem-write 64 (+ block 24) (+ r 1) :le)
      (mem-write 32 (+ block 32) +e-pending+ :le)
      (mem-write 32 (+ block 36) +async-signature+ :le))
    r))

(defun async-provider (s op)
  "the provider of operation S called with OP -> its HRESULT (as a u32)"
  (declare (type u32 s op))
  (if (= (aref *as-kind* s) +as-provider+)
      (wrap 32 (guest-call (aref *as-provider* s) op (async-data s) 0 0))
      0))

(defun async-detach (s)
  "operation S unlinked from its block (which keeps its last status)"
  (declare (type u32 s))
  (let ((b (aref *as-block* s)))
    (when (and (= (mem-read 32 (+ b 36) :le) +async-signature+) (= (mem-read 64 (+ b 24) :le) (+ s 1)))
      (mem-write 64 (+ b 24) 0 :le)))
  nil)

(defun async-cleanup (s)
  "operation S ended: its provider's Cleanup, its queue handle given back, its slot freed"
  (declare (type u32 s))
  (when (= (aref *as-cleaned* s) 0)
    (setf (aref *as-cleaned* s) 1)
    (async-detach s)
    (async-provider s 4)
    (xgr-hle-cleanup s)
    (q-close (aref *as-queue* s))
    (setf (aref *as-used* s) 0))
  nil)

(defun async-complete (s result size)
  "operation S's result RESULT (E_PENDING: none yet) with SIZE bytes; its completion routine queued"
  (declare (type u32 s) (type u64 result size))
  (when (and (/= result +e-pending+) (= (aref *as-status* s) +e-pending+))
    (let ((b (aref *as-block* s)))
      (setf (aref *as-status* s) (wrap 32 result) (aref *as-size* s) (if (hr-failed-p result) 0 size))
      (when (= (mem-read 64 (+ b 24) :le) (+ s 1)) (mem-write 32 (+ b 32) (wrap 32 result) :le))
      (let ((cb (mem-read 64 (+ b 16) :le)) (q (aref *as-queue* s)))
        (cond ((and (/= cb 0) (= (submit q 1 0 s 0 +item-done+) 0)) nil)
              ((= (aref *as-size* s) 0) (async-cleanup s))
              (t nil)))))
  nil)

(defun async-done (s)
  "the completion routine of operation S, from its queue's completion port"
  (declare (type u32 s))
  (when (= (aref *as-used* s) 1)
    (let ((b (aref *as-block* s)) (keep (aref *as-size* s)))
      (when (= keep 0) (async-detach s))
      (guest-call (mem-read 64 (+ b 16) :le) b 0 0 0)
      (when (and (= keep 0) (= (aref *as-used* s) 1)) (async-cleanup s))))
  nil)

(declaim (notinline xgr-hle-work xgr-hle-cleanup))

(defun async-work (s cancel)
  "operation S's DoWork, from its queue's work port (CANCEL: it was canceled instead)"
  (declare (type u32 s cancel))
  (when (= (aref *as-used* s) 1)
    (setf (aref *as-sched* s) 0)
    (cond ((= cancel 1) (async-complete s +e-abort+ 0))
          ((/= (aref *as-status* s) +e-pending+) nil)
          (t (case (aref *as-kind* s)
               (0 (async-complete s (async-provider s 1) 0))
               (1 (async-complete s (wrap 32 (guest-call (aref *as-ctx* s) (aref *as-block* s) 0 0 0)) 0))
               (otherwise (xgr-hle-work s))))))
  nil)

(defun async-schedule (s delay)
  "operation S's DoWork queued on its work port after DELAY ms -> an HRESULT"
  (declare (type u32 s) (type u64 delay))
  (if (= (aref *as-sched* s) 1)
      +e-unexpected+
      (let ((hr (submit (aref *as-queue* s) 0 delay s 0 +item-work+)))
        (when (= hr 0) (setf (aref *as-sched* s) 1))
        hr)))

(defun async-wait (s)
  "run what operation S waits for, on its queue's ports, until it is done or nothing is left to run"
  (declare (type u32 s))
  (let ((q (aref *as-queue* s)) (go 1))
    (declare (type u8 go))
    (loop while (and (= go 1) (= (aref *as-used* s) 1) (= (aref *as-status* s) +e-pending+))
          do (let ((i (item-next (aref *q-port* (* 2 q)) (aref *q-port* (+ (* 2 q) 1)) 0 #xFFFFFFFFFFFFFFFF)))
               (if (< i 0) (setq go 0) (item-run (wrap 32 i))))))
  nil)

(defun async-begin (block kind ctx identity provider)
  "XAsyncBegin's work -> an HRESULT; the operation's slot in *XGR-BEGUN*"
  (declare (type u64 block ctx identity provider) (type u32 kind))
  (let* ((qh (mem-read 64 block :le))
         (q (if (= qh 0) (process-queue) (q-of qh))))
    (declare (type (signed-byte 32) q))
    (cond ((and (/= qh 0) (< q 0)) +e-invalidarg+)
          ((< q 0) +e-no-task-queue+)
          (t (setf (aref *q-refs* q) (+ (aref *q-refs* q) 1))
             (let ((s (async-new block kind ctx identity provider (wrap 32 q))))
               (if (< s 0)
                   (progn (q-close (wrap 32 q)) (xgr-full 2))
                   (progn (setq *xgr-begun* (wrap 32 s))
                          (let ((hr (async-provider (wrap 32 s) 0)))
                            (when (hr-failed-p hr) (async-complete (wrap 32 s) hr 0)))
                          0)))))))

(defxhle "xgameruntime.dll" "XAsyncBegin"
  (if (or (= async-block 0) (= provider 0))
      +e-invalidarg+
      (async-begin async-block +as-provider+ context identity provider)))

(defxhle "xgameruntime.dll" "XAsyncSchedule"
  (let ((s (async-of async-block)))
    (if (< s 0) +e-invalidarg+ (async-schedule (wrap 32 s) delay-in-ms))))

(defxhle "xgameruntime.dll" "XAsyncComplete"
  (let ((s (async-of async-block)))
    (when (>= s 0) (async-complete (wrap 32 s) (wrap 32 result) required-buffer-size))
    0))

(defxhle "xgameruntime.dll" "XAsyncGetStatus"
  (let ((s (async-of async-block)))
    (if (< s 0)
        (block-status async-block)
        (progn (when (/= wait 0) (async-wait (wrap 32 s)))
               (if (= (aref *as-used* s) 1) (aref *as-status* s) (block-status async-block))))))

(defxhle "xgameruntime.dll" "XAsyncGetResultSize"
  (if (= buffer-size 0)
      +e-pointer+
      (let* ((s (async-of async-block))
             (st (if (< s 0) (block-status async-block) (aref *as-status* s))))
        (unless (= st +e-pending+)
          (mem-write 64 buffer-size (if (or (< s 0) (hr-failed-p st)) 0 (aref *as-size* s)) :le))
        st)))

(defxhle "xgameruntime.dll" "XAsyncCancel"
  (let ((s (async-of async-block)))
    (when (and (>= s 0) (= (aref *as-status* s) +e-pending+))
      (if (= (aref *as-kind* s) +as-provider+)
          (async-provider (wrap 32 s) 3)
          (async-complete (wrap 32 s) +e-abort+ 0)))
    0))

(defxhle "xgameruntime.dll" "XAsyncGetResult"
  (let ((s (async-of async-block)))
    (if (< s 0)
        (let ((st (block-status async-block))) (if (hr-failed-p st) st +e-not-supported+))
        (let ((st (aref *as-status* s)) (size (aref *as-size* s)))
          (cond ((hr-failed-p st) st)
                ((/= identity (aref *as-identity* s)) +e-invalidarg+)
                ((= size 0) +e-not-supported+)
                ((= buffer 0) +e-invalidarg+)
                ((< buffer-size size) +e-not-sufficient-buffer+)
                (t (let ((d (async-data (wrap 32 s))))
                     (mem-write 64 (+ d 8) buffer-size :le) (mem-write 64 (+ d 16) buffer :le)
                     (let ((hr (async-provider (wrap 32 s) 2)))
                       (mem-write 64 (+ d 8) 0 :le) (mem-write 64 (+ d 16) 0 :le)
                       (when (and (not (hr-failed-p hr)) (/= buffer-used 0)) (mem-write 64 buffer-used size :le))
                       (async-cleanup (wrap 32 s))
                       hr))))))))

(defxhle "xgameruntime.dll" "XAsyncRun"
  (if (or (= async-block 0) (= work 0))
      +e-invalidarg+
      (let ((hr (async-begin async-block +as-run+ work 0 0)))
        (if (hr-failed-p hr)
            hr
            (let ((hs (async-schedule *xgr-begun* 0)))
              (when (hr-failed-p hs) (async-complete *xgr-begun* hs 0))
              hs)))))

;;; ---- the HLE's own operations (XUserAddAsync, ...): begun, their work done in DoWork ----------

(defun hle-async (block op)
  "an HLE operation OP on BLOCK begun and scheduled -> an HRESULT"
  (declare (type u64 block) (type u32 op))
  (if (= block 0)
      +e-invalidarg+
      (let ((hr (async-begin block +as-hle+ 0 0 0)))
        (if (hr-failed-p hr)
            hr
            (progn (setf (aref *as-op* *xgr-begun*) op)
                   (async-schedule *xgr-begun* 0))))))

(defun hle-async-result (block)
  "an HLE operation's result, waited for: its status, and its value in *XGR-RESULT*; the operation ended"
  (declare (type u64 block))
  (let ((s (async-of block)))
    (if (< s 0)
        (block-status block)
        (progn (async-wait (wrap 32 s))
               (let ((st (aref *as-status* s)))
                 (setq *xgr-result* (aref *as-result* s))
                 (unless (= st +e-pending+) (async-cleanup (wrap 32 s)))
                 st)))))
