;;;; loader.lisp - Odyssey 2 / Videopac G7000 cartridge & BIOS loader.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.odyssey2)

(defun o2-install-stub-bios ()
  "install a minimal 8048 reset/IRQ trampoline at 000h-00Fh jumping to cartridge at 0400h/0404h/0408h"
  (dotimes (i #x400) (mem-write 8 (+ +bios-rom+ i) 0))
  ;; 000h: JMP 400h (84 00), NOP
  (mem-write 8 (+ +bios-rom+ 0) #x84) (mem-write 8 (+ +bios-rom+ 1) #x00)
  ;; 003h: JMP 404h (84 04), NOP, NOP
  (mem-write 8 (+ +bios-rom+ 3) #x84) (mem-write 8 (+ +bios-rom+ 4) #x04)
  ;; 007h: JMP 408h (84 08)
  (mem-write 8 (+ +bios-rom+ 7) #x84) (mem-write 8 (+ +bios-rom+ 8) #x08)
  nil)

(defun rom-load-bytes (buf n)
  "load a 2/4/8 KiB Odyssey 2 cart (or O2RM BIOS+cart image) from staging buffer BUF of length N"
  (declare (type u32 buf n))
  (when (= n 0)
    (return-from rom-load-bytes 1))
  (dotimes (i #x2000) (mem-write 8 (+ +cart-rom+ i) 0))
  (if (and (>= n 1028)
           (= (mem-read 8 buf) #x4F)       ; O
           (= (mem-read 8 (+ buf 1)) #x32) ; 2
           (= (mem-read 8 (+ buf 2)) #x52) ; R
           (= (mem-read 8 (+ buf 3)) #x4D)) ; M
      (let ((csz (min #x2000 (the u32 (- n 1028)))))
        (declare (type u32 csz))
        (dotimes (i #x400) (mem-write 8 (+ +bios-rom+ i) (mem-read 8 (+ buf 4 i))))
        (dotimes (i csz)   (mem-write 8 (+ +cart-rom+ i) (mem-read 8 (+ buf 1028 i))))
        (setq *rom-size* csz))
      (let ((csz (min #x2000 (the u32 n))))
        (declare (type u32 csz))
        (o2-install-stub-bios)
        (dotimes (i csz) (mem-write 8 (+ +cart-rom+ i) (mem-read 8 (+ buf i))))
        (setq *rom-size* csz)))
  0)

(defun rom-load (arg)
  (declare (type u32 arg))
  (let ((buf (stage-alloc #x4000)))
    (declare (type u32 buf))
    (arg-file-load (size arg buf 1 #x4000) "run" "Odyssey 2 cartridge image"
      (rom-load-bytes buf size))))
