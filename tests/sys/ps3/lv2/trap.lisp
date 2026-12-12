;; the PPU runs an HLE thunk: opcode 1 traps into the HLE function it names
(in-package :sys.ps3.lv2)

(let ((cpu (make-ppu)))
  (loop for c across "hello" for i from 0 do (mem-write 8 (+ #x30000 i) (char-code c)))
  (mem-write 8 #x30005 0)
  (mem-write 32 #x10000 (hle-trap-word (hle-index "sysPrxForUser" "_sys_strlen")))
  (setf (aref (ppu-gpr cpu) 3) #x30000
        (ppu-lr cpu) #x20000
        (ppu-pc cpu) #x10000)
  (ppu-step cpu)
  (format t "strlen ~D pc ~X~%" (aref (ppu-gpr cpu) 3) (ppu-pc cpu)))

;; A VMX exponential estimate must advance the PPU without an illegal instruction trap.
;; llvm-mc -triple=powerpc64 encodes vexptefp 7,5 as 10 E0 29 8A. [AVPEM] Table 6-5.
(let ((cpu (make-ppu)))
  (mem-write 32 #x10000 #x10E0298A)
  (flet ((estimate (input vscr expected)
           (setf (ppu-pc cpu) #x10000 (ppu-vscr cpu) vscr (aref (ppu-vr cpu) 5) input)
           (ppu-step cpu)
           (unless (and (= (ppu-exc cpu) 0) (= (ppu-pc cpu) #x10004)
                        (= (aref (ppu-vr cpu) 7) expected) (= (ppu-vscr cpu) vscr))
             (error "wrong VMX exponential estimate or trap"))))
    ;; -1, 0, 1, 3. Then the infinities, a signalling NaN and -127 with NJ clear and set.
    (estimate #xBF800000000000003F80000040400000 1 #x3F0000003F8000004000000041000000)
    (estimate #xFF8000007F8000007F800001C2FE0000 0 #x000000007F8000007FC0000100400000)
    (estimate #xFF8000007F8000007F800001C2FE0000 #x10000 #x000000007F8000007FC0000100000000)))
