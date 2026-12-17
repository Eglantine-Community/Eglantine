;;;; spuchan.lisp - SPU channel call effects (rdch, wrch, rchcnt) and bisled's read of the pending
;;;; events in isel: declared side effects, SAT proofs, sample verification, x86 model runs, and mutant
;;;; refutations.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :isel)

(defparameter *chan-names* '(isa.spu::rdch isa.spu::wrch isa.spu::rchcnt isa.spu::bisled))
(defparameter *chan-tilings* (auto-pair-search 'isa.spu::spu :x86 :names *chan-names*))

(let ((*print-pretty* nil))
  (print-auto-pair-tilings 'isa.spu::spu :x86 :samples 32 :names *chan-names*)
  (print-auto-pair-proofs "spu -> x86-64" 'isa.spu::spu :x86 :names *chan-names*))

;; 1. Verify every side-effect declaration of the SPU channel call effects
(dolist (spec `((isa.spu:spu-chan-count nil nil nil nil nil t 1 32)
                (isa.spu:spu-chan-read nil t t nil nil t 1 32)
                (isa.spu:spu-chan-write t t t t nil t 2 nil)
                (isa.spu:spu-event-pending nil nil nil nil nil t 0 32)))
  (destructuring-bind (fn rw-mem blocks stalls halts flags end-blk nargs rbits) spec
    (let ((c (core:find-call fn t)))
      (unless (and (eq (core:call-writes-memory-p c) rw-mem)
                   (eq (core:call-reads-memory-p c) rw-mem)
                   (eq (core:call-space-hook-p c) rw-mem)
                   (eq (core:call-blocks-p c) blocks)
                   (eq (core:call-stalls-p c) stalls)
                   (eq (core:call-halts-p c) halts)
                   (eq (not (null (core:call-writes-flags c))) flags)
                   (eq (core:call-end-block-p c) end-blk)
                   (= (length (core:call-params c)) nargs)
                   (eql (core:call-result-bits c) rbits)
                   (null (core:call-writes-regs c)))
        (error "side-effect declaration mismatch on ~S: ~S" fn (core:call-side-effects-summary c)))
      (format t "side effects ~(~A~): mem=~A hook=~A block=~A(stall=~A,halt=~A) regs=~A flags=~A end=~A args=~D ret=~S~%"
              fn (core:call-writes-memory-p c) (core:call-space-hook-p c)
              (core:call-blocks-p c) (core:call-stalls-p c) (core:call-halts-p c)
              (core:call-writes-regs c) (core:call-writes-flags c)
              (core:call-end-block-p c) (length (core:call-params c)) (core:call-result-bits c)))))

;; 2. Cross-instruction mutant refutations
(dolist (m '((isa.spu::rdch . isa.spu::wrch)
             (isa.spu::rdch . isa.spu::rchcnt)
             (isa.spu::wrch . isa.spu::rdch)
             (isa.spu::wrch . isa.spu::rchcnt)
             (isa.spu::rchcnt . isa.spu::rdch)
             (isa.spu::rchcnt . isa.spu::wrch)
             (isa.spu::rdch . isa.spu::a)
             (isa.spu::wrch . isa.spu::stqd)
             ;; bisled against the branch that never asks, and against the count of the events' channel
             (isa.spu::bisled . isa.spu::bisl)
             (isa.spu::bisled . isa.spu::rchcnt)))
  (let ((v (second (assoc (car m) *chan-tilings*))))
    (format t "~(~A~)'s plan as ~(~A~): ~(~A~)~%"
            (car m) (cdr m) (car (prove-guest-variant 'isa.spu::spu (isel-host :x86) (cdr m) v)))))

;; 3. Semantic SAT refutations for wrong bit placement, wrong call metadata, and wrong lane extraction
(let* ((rdch-v (second (assoc 'isa.spu::rdch *chan-tilings*)))
       (wrch-v (second (assoc 'isa.spu::wrch *chan-tilings*)))
       (rdch-rt-plan (cdr (assoc '(:gpr isa.spu::rt) (third rdch-v) :test #'equal)))
       (wrch-val-plan (cdr (find :call-arg (third wrch-v)
                                 :key (lambda (w) (and (consp (car w)) (eql (third (car w)) 1) (caar w))))))
       (host (isel-host :x86))
       (fields '((isa.spu::rt . 7) (isa.spu::ra . 7))))
  (format t "rdch pref32 plan vs lane-1 shifted: ~(~A~)~%"
          (car (prove-write '(:gpr isa.spu::rt)
                            '(ash (wrap 32 (:call-result isa.spu:spu-chan-read 32)) 64)
                            rdch-rt-plan :host host :fields fields :isa 'isa.spu::spu)))
  (format t "wrch slot32 plan vs lane-1 (bits 64..95): ~(~A~)~%"
          (car (prove-write '(:call-arg isa.spu:spu-chan-write 1 32)
                            '(wrap 32 (bit-field (:reg isa.spu::rt) 64 32))
                            wrch-val-plan :host host :fields fields :isa 'isa.spu::spu)))
  (let* ((real-call (cdr (assoc '(:call isa.spu:spu-chan-write) (third wrch-v) :test #'equal)))
         (tampered (list :call 'isa.spu:spu-chan-write "spu_chan_write" nil
                         (append '(:memory nil) (cddr (fifth real-call))))))
    (format t "tampered memory nil on spu-chan-write: ~(~A~)~%"
            (car (prove-write '(:call isa.spu:spu-chan-write) real-call tampered
                              :host host :fields fields :isa 'isa.spu::spu)))))

;; 4. Execute x86 model on rdch/rchcnt pref32 plan and wrch slot32 plan on edge bit patterns
(let* ((rdch-v (second (assoc 'isa.spu::rdch *chan-tilings*)))
       (wrch-v (second (assoc 'isa.spu::wrch *chan-tilings*)))
       (rdch-rt-plan (cdr (assoc '(:gpr isa.spu::rt) (third rdch-v) :test #'equal)))
       (wrch-val-plan (cdr (find :call-arg (third wrch-v)
                                 :key (lambda (w) (and (consp (car w)) (eql (third (car w)) 1) (caar w))))))
       (cpu (isa.x86::make-x86))
       (pref-ok 0) (pref-n 0)
       (slot-ok 0) (slot-n 0))
  (dolist (val '(0 1 #x80000000 #xFFFFFFFF #x12345678 #xCAFEBABE))
    (incf pref-n)
    (let ((got (x86-model-run rdch-rt-plan
                              (list (cons '(:call-result isa.spu:spu-chan-read 32) val))
                              cpu))
          (want (ash val 96)))
      (if (= got want) (incf pref-ok) (format t "pref32 mismatch ~X: got ~32,'0X want ~32,'0X~%" val got want))))
  (dolist (q (list 0 #x0102030405060708090A0B0C0D0E0F10 #xDEADBEEF112233445566778899AABBCC (1- (ash 1 128))))
    (incf slot-n)
    (let ((got (ldb (byte 32 0) (x86-model-run wrch-val-plan (list (cons '(:reg isa.spu::rt) q)) cpu)))
          (want (ldb (byte 32 96) q)))
      (if (= got want) (incf slot-ok) (format t "slot32 mismatch ~32,'0X: got ~8,'0X want ~8,'0X~%" q got want))))
  (format t "x86 model pref32: ~D/~D, slot32: ~D/~D~%" pref-ok pref-n slot-ok slot-n))
;; 5. bisled: the slots its call reads and writes are the declaration's, and a plan that takes the branch
;;    on no event, or that keeps the old target's low bits, is refuted
(let* ((c (core:find-call 'isa.spu:spu-event-pending t))
       (v (second (assoc 'isa.spu::bisled *chan-tilings*)))
       (npc-plan (cdr (find-if (lambda (w) (and (eq (car (car w)) :slot) (string= (symbol-name (second (car w))) "NPC")))
                               (third v))))
       (host (isel-host :x86))
       ;; pc is the instruction's address, known when it is translated: a field of the question
       (fields '((isa.spu::rt . 7) (isa.spu::ra . 7) (pc . 32))))
  (format t "spu-event-pending reads ~(~{~A~^ ~}~), writes ~(~{~A~^ ~}~)~%"
          (core:call-reads-slots c) (core:call-writes-slots c))
  (format t "bisled's guards: ~(~S~)~%" (second v))
  (dolist (m (list (list "the branch taken on no event"
                         '(if (= (:call-result isa.spu:spu-event-pending 32) 0)
                              (wrap 18 (logandc2 (ash (:reg isa.spu::ra) -96) 3))
                              (wrap 18 (+ pc 4))))
                   (list "the target not masked to a word address"
                         '(if (/= (:call-result isa.spu:spu-event-pending 32) 0)
                              (wrap 18 (ash (:reg isa.spu::ra) -96))
                              (wrap 18 (+ pc 4))))
                   (list "its own (the control)"
                         '(if (/= (:call-result isa.spu:spu-event-pending 32) 0)
                              (wrap 18 (logandc2 (ash (:reg isa.spu::ra) -96) 3))
                              (wrap 18 (+ pc 4))))))
    (format t "bisled's npc plan as ~A: ~(~A~)~%" (first m)
            (car (prove-write '(:slot npc 32) (second m) npc-plan :host host :fields fields :isa 'isa.spu::spu)))))
