;;;; loader.lisp - TRS-80 MC-10 binary ("MC10") and 8 KiB System ROM loader.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.mc10)

(defun mc10-install-default-rom ()
  "install default MC6803 vector table & RTI stubs in 8 KiB ROM (E000h-FFFFh)"
  (dotimes (i #x2000) (mem-write 8 (+ +rom+ i) 0))
  (mem-write 8 (+ +rom+ #x0000) #x3B) ; E000h: default RTI
  (dotimes (i 8)
    (let ((off (+ #x1FF0 (* i 2))))
      (declare (type u16 off))
      (mem-write 8 (+ +rom+ off) #xE0)
      (mem-write 8 (+ +rom+ (+ off 1)) #x00)))
  ;; OCF (FFF4h) -> 4200h RAM hook; RESET (FFFEh) -> *entry-addr*
  (mem-write 8 (+ +rom+ #x1FF4) #x42)
  (mem-write 8 (+ +rom+ #x1FF5) #x00)
  (mem-write 8 (+ +rom+ #x1FFE) (logand (ash *entry-addr* -8) #xFF))
  (mem-write 8 (+ +rom+ #x1FFF) (logand *entry-addr* #xFF))
  nil)

(defun mc10-load-bytes (buf sz)
  "load an MC10 binary (magic MC10 + u16 BE load addr + u16 BE entry addr) or raw 8 KiB ROM"
  (declare (type u32 buf sz))
  (when (= sz 0) (return-from mc10-load-bytes 1))
  (dotimes (i #x5000) (mem-write 8 (+ +ram+ i) 0))
  (if (and (>= sz 8)
           (= (mem-read 8 buf) #x4D)        ; 'M'
           (= (mem-read 8 (+ buf 1)) #x43)  ; 'C'
           (= (mem-read 8 (+ buf 2)) #x31)  ; '1'
           (= (mem-read 8 (+ buf 3)) #x30)) ; '0'
      (let* ((load-addr (logior (ash (mem-read 8 (+ buf 4)) 8) (mem-read 8 (+ buf 5))))
             (entry-addr (logior (ash (mem-read 8 (+ buf 6)) 8) (mem-read 8 (+ buf 7))))
             (plen (- sz 8)))
        (declare (type u16 load-addr entry-addr) (type u32 plen))
        (setq *entry-addr* entry-addr *rom-size* 0)
        (mc10-install-default-rom)
        (mem-write 8 (+ +ram+ #x0200) #x3B) ; default OCF RTI
        (dotimes (i plen)
          (let ((a (wrap 16 (+ load-addr i))))
            (declare (type u16 a))
            (when (and (>= a #x4000) (< a #x9000))
              (mem-write 8 (+ +ram+ (- a #x4000)) (mem-read 8 (+ buf 8 i))))))
        (say 1 "mc10: loaded MC10 program at $" (hex load-addr 4)
             " entry $" (hex entry-addr 4) " (" (udec plen) " bytes)"))
      (let ((rlen (min sz #x2000)))
        (declare (type u32 rlen))
        (dotimes (i rlen) (mem-write 8 (+ +rom+ i) (mem-read 8 (+ buf i))))
        (setq *rom-size* rlen)
        (say 1 "mc10: loaded raw ROM (" (udec rlen) " bytes)")))
  0)

(defun mc10-load (arg)
  (declare (type u32 arg))
  (let ((buf (stage-alloc #x8000)))
    (declare (type u32 buf))
    (arg-file-load (size arg buf 1 #x8000) "run" "TRS-80 MC-10 binary / ROM image"
      (mc10-load-bytes buf size))))
