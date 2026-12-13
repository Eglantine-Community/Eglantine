;; program D of casprg.lisp in the deterministic scheduler: four threads,
;; 500 atomic increments each, slices of 100 instructions so that slices end
;; between a lwarx and its stwcx.
(in-package :sys.ps3.lv2)

(defvar *cpu* (make-ppu))
(setq *sched-quantum* 100)
(let ((n (run-program-d *cpu* 500 10000000)))
  (format t "count ~D, stop ~D, threads ~D~%" n *sched-stop* *thr-created*))
(setq *sched-quantum* 10000)

;; with an SPU (spucas.lisp): 500 increments a PPU thread, 500 by the SPU
(setq *sched-quantum* 100)
(let ((n (run-program-e *cpu* 500 500 10000000)))
  (format t "count with the SPU ~D, stop ~D~%" n *sched-stop*))
(setq *sched-quantum* 10000)

;; with three SPUs and their marks (spuhost.lisp, F): 4 x 500 + 3 x 500
(setq *sched-quantum* 100)
(let ((n (run-program-f *cpu* 500 500 10000000)))
  (format t "count with three SPUs ~D, stop ~D~%" n *sched-stop*)
  (dotimes (k 3) (format t "mark ~8,'0X~%" (mem-read 32 (+ prog-data #x200 (* 16 k))))))
(setq *sched-quantum* 10000)

;; a thread and a SPURS task in turn (spuhost.lisp, H): 20 signals, 20 counts
(let ((n (run-program-h *cpu* 20 10000000)))
  (format t "the task's count ~D, stop ~D~%" n *sched-stop*))

;; F with a watch (spuhost.lisp, W): on SPU 0's mark, then on one word for
;; SPUs 1 and 2 (in the order the turns run here)
(setq *sched-quantum* 100)
(let ((n (run-program-fw *cpu* 100 100 10000000 #x200 #x210 #x220 #x200)))
  (format t "watched count ~D, stop ~D~%" n *sched-stop*))
(let ((n (run-program-fw *cpu* 100 100 10000000 #x200 #x230 #x230 #x230)))
  (format t "watched count, one word for two SPUs ~D, stop ~D~%" n *sched-stop*))
(setq *sched-quantum* 10000)

;; the three SPUs on a job guard's count against a thread's notifies
;; (spuhost.lisp, G): 501 - 500 + 3 x 500
(setq *sched-quantum* 100)
(let ((n (run-program-g *cpu* 500 500 10000000)))
  (format t "the guard's count with three SPUs ~D, stop ~D~%" n *sched-stop*)
  (dotimes (k 3) (format t "mark ~8,'0X~%" (mem-read 32 (+ prog-data #x200 (* 16 k))))))
(setq *sched-quantum* 10000)
;; three SPUs blocked on a channel take the decrementer's interrupt
;; (spuhost.lisp, I): 8000 ticks of the time base, about 100 us
(let ((n (run-program-i *cpu* 8000 10000000)))
  (format t "SPUs through the decrementer's interrupt ~D, stop ~D~%" n *sched-stop*)
  (dotimes (k 3) (format t "mark ~8,'0X~%" (mem-read 32 (+ prog-data #x200 (* 16 k))))))
;; an SPU waiting for its reservation to be lost, a thread storing to the
;; line (spuhost.lisp, L): 20 stores, each ends the wait
(let ((n (run-program-l *cpu* 20 10000000)))
  (format t "the waiting SPU's count ~D, stop ~D~%" n *sched-stop*))
;; a PPU thread and an SPU on distinct words of one 128-byte reservation line
;; (spuhost.lisp, N): small slices split lwarx and stwcx. around SPU putllc
(setq *sched-quantum* 3)
(let ((n (run-program-n *cpu* 40 10000000)))
  (format t "shared-line reservation rounds ~D, stop ~D~%" n *sched-stop*))
(setq *sched-quantum* 10000)
;; an SPU thread group of two threads sending events to a PPU thread
;; (sputhrprg.lisp, S): 2 x 50 events, 50 x 1000 + 50 x 2000 + 2 x 1225
(let ((n (run-program-s *cpu* 50 10000000)))
  (format t "the group's events ~D, stop ~D~%" n *sched-stop*)
  (show-program-s))
;; what a PPU thread sends an SPU thread (sputhrprg.lisp, M): sent back signal 1 0x222, signal 2 0x30
;; (OR), the words 1, 2, 3 and 5 (the fifth sent before the start takes the fourth's place, as on a
;; console), 6 to 9, then signal 1 0x333; the exit status their sum, 0x29
(let ((n (run-program-m *cpu* 10000000)))
  (format t "the events sent back ~D, stop ~D~%" n *sched-stop*)
  (show-program-m))
;; a kernel image (sputhrprg.lisp, K): S's ELF imported with PROTECT and cleared, one thread of LV2's copy
;; sends 500, 501, 502 and exits with 0x33
(let ((n (run-program-k *cpu* 10000000)))
  (format t "the events' sum ~D, stop ~D~%" n *sched-stop*)
  (show-program-k))
;; an SPU thread that stops on an exception (sputhrprg.lisp, X), as a console answered Amberlith's probe (HEN 4.92,
;; 2026-12-06 and 07): each of SPU ISA 1.2's five optional double instructions, which a PS3's SPU does not have,
;; and a word that is no instruction, cause 4; a halt whose condition holds, 0x400; stop 0x3FFF and stopd, 0x200;
;; a stop with a code LV2 gives no meaning, 0x800 with the code in data3. Each sends the group's EXCEPTION event,
;; source 0xFFFFFFFF53505503, data1 the group's id and the thread's, data2 the next pc (0x14) and the cause; the
;; thread stays until terminate(0x99), the join's cause 4 and status 0x99, the thread's exit status ESTAT
;; (0x8001000F) with nothing written
(dolist (x '(("dfceq" #x78614203) ("dfcgt" #x58614203) ("dfcmeq" #x79614203) ("dfcmgt" #x59614203)
             ("dftsv 0x40" #x77F00203) ("dftsv 0x7f" #x77FFC203) ("a word that is no instruction" #x00800000)
             ("heq of a register and itself" #x7B00C180) ("stop 0x3fff" #x00003FFF) ("stopd" #x28000000)
             ("stop 0x0" #x00000000) ("stop 0x50" #x00000050) ("stop 0x103" #x00000103) ("stop 0x3ffe" #x00003FFE)))
  (let ((r (run-program-x *cpu* (second x) 10000000)))
    (format t "~A: the receive ~8,'0X, stop ~D~%" (first x) r *sched-stop*)
    (show-program-x)))
;; the PPU on the local store of a thread stopped by stop 0x3fff: read, written, and each refusal
(let ((r (run-program-x *cpu* #x00003FFF 10000000)))
  (format t "the local store of a stopped thread: the receive ~8,'0X, stop ~D~%" r *sched-stop*)
  (show-program-x-ls))
;; a thread of a running group that holds no SPU (it ended, or it waits for one) has no local store here: ESTAT, said
(setf (aref *spug-state* 1) spug-running (aref *spug-num* 1) 2
      (aref *spt-state* 6) spt-ended (aref *spt-slot* 6) spu-max
      (aref *spt-state* 7) spt-ready (aref *spt-slot* 7) spu-max)
(format t "read from a thread that ended ~8,'0X, write ~8,'0X; from one waiting for an SPU ~8,'0X, write ~8,'0X~%"
        (call-lv2 "sys_spu_thread_read_ls" *cpu* (spt-id 6) #x40 (+ spus-data #x1D0) 4)
        (call-lv2 "sys_spu_thread_write_ls" *cpu* (spt-id 6) #x40 0 4)
        (call-lv2 "sys_spu_thread_read_ls" *cpu* (spt-id 7) #x40 (+ spus-data #x1D0) 4)
        (call-lv2 "sys_spu_thread_write_ls" *cpu* (spt-id 7) #x40 0 4))
(setf (aref *spug-state* 1) spug-free (aref *spug-num* 1) 0 (aref *spt-state* 6) spt-none (aref *spt-state* 7) spt-none)

;; A cooperative group shares one of its SPUs with the system. [RPCS3] lv2/sys_spu.cpp.
(hle-reset)
(let ((out #x200000) (attr #x200010))
  (guest-fill attr 16 0)
  (mem-write 32 (+ attr 8) #x20)
  (flet ((create (n) (call-lv2 "sys_spu_thread_group_create" *cpu* out n 0 attr))
         (share (id mask) (call-lv2 "sys_spu_thread_group_set_cooperative_victims" *cpu* id mask)))
    (unless (and (= (create 1) cell_einval) (= (create 6) cell_ok))
      (error "wrong cooperative SPU group size or priority check"))
    (let ((id (mem-read 32 out)) (q (obj-id (obj-new obj-equeue 1))))
      (unless (and (= (call-lv2 "sys_spu_thread_group_connect_event" *cpu* id q 4) cell_ok)
                   (= (call-lv2 "sys_spu_thread_group_connect_event" *cpu* id q 4) cell_ebusy)
                   (= (call-lv2 "sys_spu_thread_group_disconnect_event" *cpu* id 4) cell_ok)
                   (= (call-lv2 "sys_spu_thread_group_disconnect_event" *cpu* id 4) cell_enotconn))
        (error "wrong cooperative SPU event binding"))
      (unless (and (= (create 2) cell_ebusy) (= (share id #x40) cell_einval)
                   (= (share id #x21) cell_ok) (= (aref *spug-victims* (spug-find id)) #x21)
                   (= (call-lv2 "sys_spu_thread_group_destroy" *cpu* id) cell_ok)
                   (= (share id 1) cell_esrch) (= (create 2) cell_ok))
        (error "wrong cooperative SPU group lifetime or mask")))
    (mem-write 32 (+ attr 8) 0)
    (unless (and (= (create 2) cell_einval)
                 (= (call-lv2 "sys_spu_thread_group_create" *cpu* out 2 100 attr) cell_ok)
                 (= (share (mem-read 32 out) 1) cell_einval))
      (error "ordinary SPU group accepted cooperative settings"))))
