;;;; raster.lisp - a two-frame PS-X EXE for the kit's VRAM comparison.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :isa.psxgpu)

;; r8 holds the I/O base. Load each command or parameter into r9 and
;; write it to the GP0 FIFO or GP1 control port.
(defun raster-stores (port &rest words)
  (loop for w in words append
    `((lui 9 ,(ldb (byte 16 16) w)) (ori 9 9 ,(ldb (byte 16 0) w)) (sw 9 ,port 8))))

(defun raster-xy (x y) (logior x (ash y 16)))

(defun raster-program ()
  (append
   '((lui 8 #x1F80) (sw 0 #x1074 8) (sw 0 #x1070 8)) ; poll I_STAT with IRQs masked
   (raster-stores #x1814 (isa-encode 'gp1 'reset) (isa-encode 'gp1 'display-enable :dmsk 0))
   (raster-stores #x1810
     (isa-encode 'gp0 'area-top-left :x 0 :y 0)
     (isa-encode 'gp0 'area-bottom-right :x 255 :y 239)
     (isa-encode 'gp0 'offset :x 4 :y 6)
     (isa-encode 'gp0 'fill :color #x302010) 0 (raster-xy 256 240)
     ;; Flat triangle and a Gouraud quad.
     (isa-encode 'gp0 'polygon :color #x2080F0)
     (raster-xy 12 14) (raster-xy 126 24) (raster-xy 64 148)
     (isa-encode 'gp0 'polygon :iip 1 :vtx 1 :color #x0000FF)
     (raster-xy 106 40) #x00FF00 (raster-xy 220 32)
     #xFF0000 (raster-xy 96 180) #xFFFFFF (raster-xy 232 160))
   ;; Wait for VBlank, allowing for the load and branch delay slots.
   '(vblank (lw 10 #x1070 8) (sll 0 0 0) (andi 10 10 1)
     (beq 10 0 vblank) (sll 0 0 0) (sw 0 #x1070 8))
   (raster-stores #x1810
     ;; Blend over both polygons, then sample a 16-bit page outside the display.
     (isa-encode 'gp0 'rectangle :abe 1 :color #xC08040)
     (raster-xy 48 68) (raster-xy 144 40)
     (isa-encode 'gp0 'fill :color #x40C0F0) (raster-xy 512 0) (raster-xy 64 32)
     (isa-encode 'gp0 'draw-mode :tbx 8 :tpf 2)
     (isa-encode 'gp0 'rectangle :tme 1 :tge 1)
     (raster-xy 128 172) 0 (raster-xy 64 32))
   ;; The kit stops at the second VBlank.
   '(done (beq 0 0 done) (sll 0 0 0))))

(let* ((entry #x80010000)
       (words (isa.mips:mips-assemble :r3000a (raster-program) entry)))
  (when (> (length words) 512) (error "raster text exceeds one sector"))
  (with-open-file (s "raster.exe" :direction :output :element-type '(unsigned-byte 8) :if-exists :supersede)
    (loop for c across "PS-X EXE" do (write-byte (char-code c) s))
    (loop for i from 8 below #x800 by 4
          for w = (case i ((#x10 #x18) entry) (#x1C #x800) (t 0))
          do (dotimes (b 4) (write-byte (ldb (byte 8 (* 8 b)) w) s)))
    (dolist (w words)
      (dotimes (b 4) (write-byte (ldb (byte 8 (* 8 b)) w) s)))
    (dotimes (i (- #x800 (* 4 (length words)))) (write-byte 0 s))))
