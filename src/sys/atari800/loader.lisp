;;;; loader.lisp - Atari 800 .XEX segmented executable, cartridge ROM, and optional OS ROM loader.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.atari800)

(defun xex-load-bytes (buf len)
  "load Atari DOS .XEX (FF FF start end data...) or 8/16 KiB cartridge ROM into RAM/cart"
  (declare (type u32 buf len))
  (when (< len 4) (return-from xex-load-bytes 1))
  (setq *cart-size* 0 *entry-addr* #x2000)
  (if (and (= (mem-read 8 buf) #xFF) (= (mem-read 8 (+ buf 1)) #xFF))
      ;; Atari DOS .XEX binary segments
      (let ((pos 2) (first-start #x2000) (have-first 0))
        (declare (type u32 pos) (type u16 first-start) (type u8 have-first))
        (loop while (<= (+ pos 4) len) do
          ;; Optional repeated FF FF segment header
          (when (and (= (mem-read 8 (+ buf pos)) #xFF)
                     (= (mem-read 8 (+ buf pos 1)) #xFF))
            (setq pos (+ pos 2)))
          (when (> (+ pos 4) len) (return))
          (let* ((s (logior (mem-read 8 (+ buf pos)) (ash (mem-read 8 (+ buf pos 1)) 8)))
                 (e (logior (mem-read 8 (+ buf pos 2)) (ash (mem-read 8 (+ buf pos 3)) 8))))
            (declare (type u16 s e))
            (setq pos (+ pos 4))
            (when (< e s) (return))
            (when (= have-first 0) (setq first-start s have-first 1))
            (let ((cnt (+ (- (the u32 e) (the u32 s)) 1)))
              (declare (type u32 cnt))
              (dotimes (i cnt)
                (when (< pos len)
                  (mem-write 8 (+ +ram+ (wrap 16 (+ s i))) (mem-read 8 (+ buf pos)))
                  (setq pos (+ pos 1)))))))
        ;; Check RUNAD at 02E0h..02E1h
        (let ((runad (logior (mem-read 8 (+ +ram+ #x02E0))
                             (ash (mem-read 8 (+ +ram+ #x02E1)) 8))))
          (declare (type u16 runad))
          (setq *entry-addr* (if (/= runad 0) runad first-start))))
      ;; Flat 8 KiB / 16 KiB cartridge ROM at A000h / 8000h
      (let ((n (min len #x4000)))
        (declare (type u32 n))
        (dotimes (i n) (mem-write 8 (+ +cart-rom+ i) (mem-read 8 (+ buf i))))
        (setq *cart-size* n
              *entry-addr* (logior (mem-read 8 (+ +cart-rom+ (- n 6)))
                                   (ash (mem-read 8 (+ +cart-rom+ (- n 5))) 8)))
        (when (= *entry-addr* 0)
          (setq *entry-addr* (wrap 16 (- #xC000 n))))))
  0)

(defun xex-load (arg)
  (declare (type u32 arg))
  (let ((buf (stage-alloc #x10000)))
    (declare (type u32 buf))
    (arg-file-load (size arg buf 1 #x10000) "run" "Atari 800 .XEX / ROM image"
      (xex-load-bytes buf size))))

(defun os-load-bytes (buf len)
  (declare (type u32 buf len))
  (when (= len 0) (return-from os-load-bytes 1))
  (let ((n (min len #x2800)))
    (declare (type u32 n))
    (dotimes (i n) (mem-write 8 (+ +os-rom+ i) (mem-read 8 (+ buf i))))
    (setq *os-size* n))
  0)

(defun os-load (arg)
  (declare (type u32 arg))
  (arg-file-load (size arg +os-rom+ 1 #x2800) "run" "Atari 800 OS ROM"
    (setq *os-size* size)
    0))
