;; The SPU pool's writes into a slot's local store (spu.lisp): each says its
;; slot and range once through spu-ls-changed, as a recompiler that keeps
;; blocks of LS code needs; a slice runs through spu-exec-slice with its slot.

(in-package :sys.ps3.lv2)

(hle-reset)
(defvar *changed* nil)
(defun spu-ls-changed (slot addr nbytes)
  (push (list slot addr nbytes) *changed*)
  nil)
(defun show-changed (what)
  (format t "~A:~{ ~{slot ~D ~5,'0X+~X~}~}~%" what (reverse *changed*))
  (setq *changed* nil))

(spu-reset)
(let ((a (spu-alloc spu-owner-none 0)) (b (spu-alloc spu-owner-none 0)))
  (show-changed "alloc two")
  (spu-ls-put16 b #x1E8 #x544B)
  (spu-ls-put32 b #x1C8 7)
  (spu-ls-put64 a #x1C0 #x0123456789ABCDEF)
  (show-changed "puts")
  (let ((w (isa.spu:spu-assemble '((isa.spu::il 3 1) (isa.spu::stop 0)))))
    (mem-write 32 #x00300000 (first w))
    (mem-write 32 #x00300004 (second w)))
  (spu-ls-from-mem a #x4C00 #x00300000 8)
  (show-changed "a job's code")
  (format t "words ~8,'0X ~8,'0X ~8,'0X~%" (spu-ls-u32 a #x4C00) (spu-ls-u32 b #x1C8) (spu-ls-u32 b #x1E8))
  (spu-go a #x4C00)
  (format t "slice ran ~D, r3 ~D, status ~X~%" (spu-exec-slice a (spu-cpu a) 100) (spu-reg-word a 3)
          (isa.spu:spu-status (spu-cpu a)))
  (show-changed "the slice"))

;; A reservation store is observable even when it writes back the
;; value already there. Only the line containing the store loses its
;; reservation [CBEPH].
(spu-reset)
(let* ((slot (spu-alloc spu-owner-thread 0)) (cpu (spu-cpu slot)) (line #x400000))
  (setf (aref *spu-state* slot) spu-running
        (isa.spu:spu-status cpu) isa.spu:+spu-waiting+
        (isa.spu:spu-wait-ch cpu) 0
        (isa.spu:spu-event-mask cpu) isa.spu:+spu-event-lr+)
  (isa.spu::mfc-execute cpu #xD0 0 128 #x1000 line 0)
  (spu-line-watch slot)
  (line-stored (+ line 128))
  (when (spu-runnable-p slot) (error "store in a different line woke the SPU"))
  (line-stored line)
  (spu-line-woken slot (+ line 128))
  (unless (and (= *spu-line-watching* 1) (not (spu-runnable-p slot)))
    (error "an unchanged HLE read or a stale wake removed the watch"))
  (core::line-committed (+ line 124))
  (line-stored (+ line 124))
  (unless (and (spu-runnable-p slot) (= (isa.spu:spu-llr-valid cpu) 0)
               (logtest (isa.spu:spu-event-stat cpu) isa.spu:+spu-event-lr+)
               (= *spu-line-watching* 0))
    (error "same-value store did not raise SPU_EVENT_LR")))

;; A store between GETLLAR and the first wait must survive even if
;; the 128 bytes at the wait are identical to the snapshot [CBEPH].
(spu-reset)
(let* ((slot (spu-alloc spu-owner-thread 0)) (cpu (spu-cpu slot)) (line #x400000))
  (setf (aref *spu-state* slot) spu-running
        (isa.spu:spu-status cpu) isa.spu:+spu-waiting+
        (isa.spu:spu-wait-ch cpu) 0
        (isa.spu:spu-event-mask cpu) isa.spu:+spu-event-lr+)
  (mem-write 32 line 7)
  (isa.spu::mfc-execute cpu #xD0 0 128 #x1000 line 0)
  (when (csync-cas line 8 7) (error "a failed CAS succeeded"))
  (unless (csync-cas (+ line 128) 0 0) (error "neighbour CAS failed"))
  (when (spu-line-watch slot) (error "a failed or unrelated store ended the reservation"))
  (spu-line-unwatch slot)
  (unless (csync-cas line 7 7) (error "equal CAS failed"))
  (unless (and (spu-line-watch slot) (spu-runnable-p slot)
               (logtest (isa.spu:spu-event-stat cpu) isa.spu:+spu-event-lr+)
               (= *spu-line-watching* 0))
    (error "lost a store before sleep")))

;; A late wake for an old reservation cannot break a new GETLLAR
;; of the same line. A later PUTLLUC must break the other reservation.
(spu-reset)
(let* ((a (spu-alloc spu-owner-thread 0)) (b (spu-alloc spu-owner-thread 1))
       (cpu (spu-cpu a)) (other (spu-cpu b)) (line #x400000))
  (setf (aref *spu-state* a) spu-running
        (isa.spu:spu-status cpu) isa.spu:+spu-waiting+
        (isa.spu:spu-wait-ch cpu) 0
        (isa.spu:spu-event-mask cpu) isa.spu:+spu-event-lr+)
  (isa.spu::mfc-execute cpu #xD0 0 128 #x1000 line 0)
  (core::line-committed line)
  (isa.spu::mfc-execute cpu #xD0 0 128 #x1000 line 0)
  (spu-line-watch a)
  (line-stored line)
  (when (spu-runnable-p a) (error "late wake broke a new reservation"))
  (spu-line-unwatch a)
  (isa.spu::mfc-execute other #xD0 0 128 #x1000 line 0)
  (isa.spu::mfc-execute other #xB0 0 128 #x1000 line 0)
  (isa.spu::mfc-execute cpu #xB4 0 128 #x1000 line 0)
  (unless (= (isa.spu::spu-mfc-atomic-stat cpu) isa.spu::+mfc-putllc-failure+)
    (error "PUTLLC succeeded after a conflicting PUTLLUC")))
