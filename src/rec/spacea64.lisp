;;;; spacea64.lisp - a guest's declared memory space in A64 recompiled code.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; AArch64 counterpart of space.lisp: handles (:smem :load w) and (:smem :store w) accesses to a guest's
;;;; declared secondary space (such as the SPU's 256 KiB Local Store inside its state struct) and invokes the
;;;; space's write hook when a native store touches a tracked code page.

(in-package :rec)

(declaim (type u8 *rec-store-reg* *rec-store-bytes* *rec-store-pending*)
         (type (simple-array u32 (64)) *rec-scold-jmp* *rec-scold-ret* *rec-scold-idx* *rec-scold-vdirty*)
         (type (simple-array u8 (64)) *rec-scold-reg* *rec-scold-bytes*)
         (type (simple-array u64 (64)) *rec-scold-next* *rec-scold-dirty*))
(defparameter *rec-store-reg* 0 "the host GPR holding the address of the instruction's store into the space")
(defparameter *rec-store-bytes* 0 "the store's byte width")
(defparameter *rec-store-pending* 0 "1: the instruction stored into the space, the write hook has not checked yet")
(defparameter *rec-scold-jmp* (make-array 64 :element-type '(unsigned-byte 32) :initial-element 0))
(defparameter *rec-scold-ret* (make-array 64 :element-type '(unsigned-byte 32) :initial-element 0))
(defparameter *rec-scold-idx* (make-array 64 :element-type '(unsigned-byte 32) :initial-element 0))
(defparameter *rec-scold-vdirty* (make-array 64 :element-type '(unsigned-byte 32) :initial-element 0))
(defparameter *rec-scold-reg* (make-array 64 :element-type '(unsigned-byte 8) :initial-element 0))
(defparameter *rec-scold-bytes* (make-array 64 :element-type '(unsigned-byte 8) :initial-element 0))
(defparameter *rec-scold-next* (make-array 64 :element-type '(unsigned-byte 64) :initial-element 0))
(defparameter *rec-scold-dirty* (make-array 64 :element-type '(unsigned-byte 64) :initial-element 0))

(defun rec-vec-begin ()
  "reset per-instruction V-register free mask and pending space-store state"
  (setq *rec-vfree* (logand (- (ash 1 +rec-nvscratch+) 1) (lognot *rec-valias-slots*))
        *rec-kfree* #xFE
        *rec-kpinned* 0
        *rec-store-pending* 0)
  nil)

(defun rec-space-stored (addr nbytes)
  "record that the instruction stored NBYTES at the space address in GPR ADDR"
  (declare (type u8 addr nbytes))
  (setq *rec-store-reg* addr *rec-store-bytes* nbytes *rec-store-pending* 1)
  nil)

(defmacro define-rec-space (state)
  "STATE's declared secondary space for A64 recompiled code (DEFMEM :space :slot)"
  (let* ((m (core::find-mem state))
         (acc (getf m :slot))
         (hook (getf m :write-hook))
         (c (find-control state))
         (prefix (concatenate 'string (symbol-name state) "-"))
         (slot (and acc (intern (subseq (symbol-name acc) (length prefix)) (symbol-package state))))
         (filter (getf m :write-filter))
         (wanted-f (and filter
                        (find (getf filter :wanted) (gethash state core::*regs*)
                              :key #'core::rf-name :test #'core::same-name-p)))
         (wanted (and filter
                      (progn (unless wanted-f
                               (error "define-rec-space: ~S's :write-filter names ~S, no register file of it (DEFREGS)"
                                      state (getf filter :wanted)))
                             (intern (subseq (symbol-name (core::rf-slot wanted-f)) (length prefix))
                                     (symbol-package state)))))
         (next `(wrap ,(getf c :addr-width) (+ *rec-insn-pc* ,(getf c :insn-bytes)))))
    (unless (and (getf m :space) acc hook)
      (error "define-rec-space: ~S declares no space held in its state (DEFMEM :space :slot)" state))
    `(progn
       (defun rec-a64-space (load width r addr)
         "load (LOAD 1) or store WIDTH bits (8, 16, 32, 64, 128) of register R at [context + space + ADDR]"
         (declare (type u8 load width r addr))
         (let ((off (slot-offset ,state ,slot)))
           (declare (type u32 off))
           (if (< off 4096)
               (rec-a64 (a64-add-word 64 +a64-ip0+ (rec-reg :context) off))
               (progn
                 (rec-mov-imm +a64-ip0+ off)
                 (rec-a64 (a64w add-addsub-shift-64 :rd +a64-ip0+ :rn (rec-reg :context) :rm +a64-ip0+ :shift 0 :imm6 0))))
           (if (= width 128)
               (rec-a64 (if (= load 1)
                            (a64w ldr-v-q-reg :size 0 :rt r :rn +a64-ip0+ :rm addr :option 3 :s 0)
                            (a64w str-v-q-reg :size 0 :rt r :rn +a64-ip0+ :rm addr :option 3 :s 0)))
               (a64-access (ash width -3) load r +a64-ip0+ addr :context)))
         nil)
       ;; the space's write hook entry called from A64 recompiled code: returns C bool (true -> leave block)
       (define-entry rec-space-wrote "rec_space_wrote" (cpu addr nbytes)
         (declare (type ,state cpu) (type u32 addr nbytes))
         (if (,hook cpu addr nbytes) t nil))
       (defun rec-space-flush-cold ()
         "emit deferred A64 space-store write-hook stubs out-of-line after the block's exit"
         ,@(if wanted
               `((when (> *rec-scold-n* 0)
                   (let ((n *rec-scold-n*))
                     (declare (type u32 n))
                     (setq *rec-scold-n* 0)
                     (dotimes (k n)
                       (rec-patch-rel32 (aref *rec-scold-jmp* k))
                       (setq *rec-dirty* (aref *rec-scold-dirty* k)
                             *rec-vdirty* (aref *rec-scold-vdirty* k))
                       (rec-flush-dirty)
                       (rec-mov 1 (aref *rec-scold-reg* k))
                       (rec-mov 0 (rec-reg :context))
                       (rec-mov-imm 2 (aref *rec-scold-bytes* k))
                       (rec-emit-entry-call (entry-address rec-space-wrote) 0)
                       (let ((cont (rec-a64-step-continues)))
                         (declare (type u32 cont))
                         (rec-store-pc (rec-pc-off) (aref *rec-scold-next* k))
                         (rec-store-pc (rec-npc-off) (aref *rec-scold-next* k))
                         (rec-exit-with (+ (aref *rec-scold-idx* k) 1))
                         (rec-patch-rel32 cont))
                       (rec-load-hot)
                       (rec-emit-jmp (aref *rec-scold-ret* k)))
                     (setq *rec-dirty* 0 *rec-vdirty* 0))))
               `((setq *rec-scold-n* 0)))
         nil)
       (defun rec-space-store-check ()
         "call the space's write hook after a native store (filtered by :wanted when declared)"
         (when (= *rec-store-pending* 1)
           (setq *rec-store-pending* 0)
           (let ((skip 0) (saved-dirty *rec-dirty*) (saved-vdirty *rec-vdirty*))
             (declare (type u32 skip) (type u64 saved-dirty) (type u32 saved-vdirty))
             ,@(when wanted
                 `((when (and (= *rec-space-cold-on* 1) (< *rec-scold-n* 64))
                     (rec-a64-ctx 8 1 +a64-ip0+ (slot-offset ,state ,wanted))
                     (rec-a64 (a64w cbnz-64 :rt +a64-ip0+ :imm19 0))
                     (let ((k *rec-scold-n*))
                       (declare (type u32 k))
                       (setf (aref *rec-scold-jmp* k) *rec-pos*
                             (aref *rec-scold-ret* k) *rec-pos*
                             (aref *rec-scold-reg* k) *rec-store-reg*
                             (aref *rec-scold-bytes* k) *rec-store-bytes*
                             (aref *rec-scold-idx* k) *rec-insn-index*
                             (aref *rec-scold-next* k) ,next
                             (aref *rec-scold-dirty* k) saved-dirty
                             (aref *rec-scold-vdirty* k) saved-vdirty
                             *rec-scold-n* (+ k 1)))
                     (return-from rec-space-store-check nil))
                   (rec-a64-ctx 8 1 +a64-ip0+ (slot-offset ,state ,wanted))
                   (rec-a64 (a64w cbz-64 :rt +a64-ip0+ :imm19 0))
                   (setq skip *rec-pos*)))
             (rec-flush-dirty)
             ;; AAPCS64: x0 = cpu (context is callee-saved x19), w1 = addr, w2 = nbytes
             (rec-mov 1 *rec-store-reg*)
             (rec-mov 0 (rec-reg :context))
             (rec-mov-imm 2 *rec-store-bytes*)
             (rec-emit-entry-call (entry-address rec-space-wrote) 0)
             ;; result is C bool in w0's low byte: TST W0, #0xFF; B.EQ cont
             (let ((cont (rec-a64-step-continues)))
               (declare (type u32 cont))
               (rec-store-pc (rec-pc-off) ,next)
               (rec-store-pc (rec-npc-off) ,next)
               (rec-exit-with (+ *rec-insn-index* 1))
               (rec-patch-rel32 cont))
             (rec-load-hot)
             (unless (= skip 0)
               (setq *rec-dirty* saved-dirty *rec-vdirty* saved-vdirty)
               (rec-patch-rel32 skip))))
         nil))))

(defmacro define-rec-wide-space (state)
  "STATE's memory, the wide space, for A64 recompiled code (DEFMEM :space with no :slot)"
  (let ((m (core::find-mem state)))
    (unless (and (getf m :space) (null (getf m :slot)))
      (error "define-rec-wide-space: ~S's memory is not the wide space (DEFMEM :space with no :slot): ~S"
             state m))
    `(progn
       (defun rec-a64-space (load width r addr)
         "load (LOAD 1) or store WIDTH bits of register R at [membase + ADDR]"
         (declare (type u8 load width r addr))
         (if (= width 128)
             (rec-a64 (if (= load 1)
                          (a64w ldr-v-q-reg :size 0 :rt r :rn (rec-reg :membase) :rm addr :option 3 :s 0)
                          (a64w str-v-q-reg :size 0 :rt r :rn (rec-reg :membase) :rm addr :option 3 :s 0)))
             (a64-access (ash width -3) load r (rec-reg :membase) addr :context))
         nil)
       (defun rec-space-store-check ()
         (setq *rec-store-pending* 0)
         nil))))
