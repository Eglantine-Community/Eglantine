;;;; vga.lisp - a standard VGA: its registers, its memory window, the Bochs VBE (DISPI) registers.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The VGA of [QEMU-PC] (hw/display/vga.c, read for facts), its video
;;;; memory in the flat space at an address the machine gives (VGA-SET-VRAM; 16 MiB in QEMU's std VGA):
;;;;
;;;; - The memory is laid out as QEMU lays it out: the four planes of a
;;;;   planar address A are the bytes 4A to 4A + 3 (plane P the byte
;;;;   4A + P), and the linear frame buffer is the same bytes in order.
;;;; - The registers (ports 3B0h-3DFh): Miscellaneous Output, the
;;;;   Sequencer (SR0-SR7, written through QEMU's masks), the Graphics
;;;;   Controller (GR0-GR8), the Attribute Controller (its index and data
;;;;   on one port, the flip-flop the Input Status 1 read clears), the CRTC
;;;;   (CR0-CR7 locked by CR11 bit 7 but CR7 bit 4), the DAC (read and write
;;;;   indexes, three accesses an entry). The monochrome ports (3Bxh) answer
;;;;   only with Miscellaneous Output bit 0 clear, the colour ones (3Dxh)
;;;;   only with it set; others read FFh. Input Status 1 toggles vertical
;;;;   retrace and display enable on every read (QEMU's "dumb" retrace).
;;;; - The window A0000h-BFFFFh by GR6's memory map: chain 4, odd/even
;;;;   and planar accesses, write modes 0-3 with the latches, rotate,
;;;;   set/reset, the logical operation and the bit mask, read modes 0 and
;;;;   1; in map 1 (64 KiB at A0000h) the VBE bank.
;;;; - The Bochs VBE ([QEMU-PC] include/hw/display/bochs-vbe.h): the index
;;;;   at port 1CEh and the data at 1CFh (and 1D0h), 16 bits: ID (B0C0h to
;;;;   B0C5h), XRES, YRES, BPP (4, 8, 15, 16, 24, 32; others 8), ENABLE
;;;;   (bit 0 on, 1 GETCAPS: XRES, YRES and BPP read their maxima 16000,
;;;;   12000, 32; 5 an 8-bit DAC; 6 LFB; 7 no clear), BANK, VIRT_WIDTH,
;;;;   VIRT_HEIGHT (read only: the lines that fit), X_OFFSET, Y_OFFSET,
;;;;   and VIDEO_MEMORY_64K (index 0Ah, read only). Each write is fixed up
;;;;   as QEMU does (vbe_fixup_regs: XRES a multiple of 8, the virtual
;;;;   width at least XRES, YRES within the memory, offsets that fit), and
;;;;   an enabled mode sets the legacy registers that QEMU's
;;;;   vbe_update_vgaregs sets (graphics, map 1, chain 4, the CRTC's
;;;;   width, height and offset), in a sequencer copy that is used while
;;;;   VBE is on.
;;;;
;;;; One difference from [QEMU-PC]: its window read takes the chain-4 byte
;;;; from the sequencer of the legacy registers even while VBE is on; here
;;;; both the test and the read use the sequencer in effect.
;;;;
;;;; The picture (draw.lisp) and the PCI function (pci.lisp) are apart.

(in-package :dev.video.vga)

(defconstant +vga-vram-bytes+ #x1000000)  ; QEMU's std VGA: 16 MiB (vgamem_mb 16)
(defconstant +vga-rom-bytes+ #x10000)     ; the expansion ROM BAR: 64 KiB, vgabios-stdvga.bin (39424 bytes) fits
(defconstant +plane-bytes+ #x40000)       ; the legacy planes' 256 KiB the planar modes address

;;; the register files, in the baseline's words: one word a register
(defconstant +sr+ 0)                      ; SR0-SR7
(defconstant +srv+ 8)                     ; the sequencer while VBE is on (QEMU's sr_vbe)
(defconstant +gr+ 16)                     ; GR0-GR15
(defconstant +ar+ 32)                     ; AR0-AR31
(defconstant +cr+ 64)                     ; CR0-CRFFh
(defconstant +pal+ 512)                   ; the DAC: 256 entries of R, G, B
(defconstant +vbe+ 1280)                  ; the VBE registers 0-9

;;; the VBE indexes
(defconstant +vbe-id+ 0)
(defconstant +vbe-xres+ 1)
(defconstant +vbe-yres+ 2)
(defconstant +vbe-bpp+ 3)
(defconstant +vbe-enable+ 4)
(defconstant +vbe-bank+ 5)
(defconstant +vbe-virt-w+ 6)
(defconstant +vbe-virt-h+ 7)
(defconstant +vbe-x-off+ 8)
(defconstant +vbe-y-off+ 9)
(defconstant +vbe-nb+ 10)                 ; VIDEO_MEMORY_64K
(defconstant +vbe-max-x+ 16000)
(defconstant +vbe-max-y+ 12000)

(defstruct (vga (:include dev) (:conc-name vga-))
  (cfg (make-pci-cfg) :type pci-cfg)      ; the configuration space (pci.lisp)
  (vram 0 :type u32)                      ; the flat address of the video memory
  (vsize +vga-vram-bytes+ :type u32)      ; its bytes, a power of 2
  (rom 0 :type u32)                       ; the flat address of the option ROM's bytes
  (romlen 0 :type u32)                    ; and their number, 0 none
  (misc 0 :type u32)                      ; Miscellaneous Output
  (st01 0 :type u32)                      ; Input Status 1
  (fcr 0 :type u32)                       ; Feature Control
  (sri 0 :type u32)
  (gri 0 :type u32)
  (ari 0 :type u32)                       ; with bit 5, PAS: the display on
  (flip 0 :type u32)                      ; the Attribute Controller's flip-flop: 0 index, 1 data
  (cri 0 :type u32)
  (dri 0 :type u32)                       ; the DAC read index
  (dwi 0 :type u32)                       ; the DAC write index
  (dsub 0 :type u32)                      ; R, G or B next
  (dstate 0 :type u32)                    ; 3 after a read index, 0 after a write index
  (dcache 0 :type u32)                    ; the entry being written, R in bits 7:0
  (latch 0 :type u32)                     ; the four planes' latches, plane P in bits 8P+7:8P
  (bank 0 :type u32)                      ; the VBE bank's offset in the memory
  (vbei 0 :type u32)                      ; the VBE index
  (vline 0 :type u32)                     ; the VBE mode's bytes a line
  (vstart 0 :type u32)                    ; and its first byte / 4
  (dac8 0 :type u32)                      ; 1: the DAC's entries are 8 bits
  (lastsize 0 :type u32)                  ; the picture's size last drawn (shown black while blanked)
  (writes 0 :type u64))                   ; window writes

(defmacro rf (v i) `(aref (dev-regs ,v) ,i))

(defun vga-vbe-p (v)
  "VBE is on: the DISPI ENABLE bit"
  (declare (type vga v))
  (logbitp 0 (rf v (+ +vbe+ +vbe-enable+))))

(defun seq (v i)
  "sequencer register I as the memory and the picture see it: the VBE copy while VBE is on"
  (declare (type vga v) (type u32 i))
  (if (vga-vbe-p v) (rf v (+ +srv+ (logand i 7))) (rf v (+ +sr+ (logand i 7)))))

(defmacro gr (v i) `(rf ,v (+ +gr+ ,i)))
(defmacro ar (v i) `(rf ,v (+ +ar+ ,i)))
(defmacro cr (v i) `(rf ,v (+ +cr+ ,i)))
(defmacro vbe (v i) `(rf ,v (+ +vbe+ ,i)))

(defun vram8 (v a)
  "the video memory's byte A (wrapped to its size)"
  (declare (type vga v) (type u32 a))
  (mem-read 8 (+ (vga-vram v) (logand a (- (vga-vsize v) 1)))))

(defun vram32 (v a)
  "the video memory's little-endian word at byte A, a multiple of 4"
  (declare (type vga v) (type u32 a))
  (mem-read 32 (+ (vga-vram v) (logand a (- (vga-vsize v) 4))) :le))

(defun mask16 (m)
  "the 4 bits M as 4 bytes: plane P's byte FFh where bit P is set"
  (declare (type u32 m))
  (logior (if (logbitp 0 m) #xFF 0) (if (logbitp 1 m) #xFF00 0) (if (logbitp 2 m) #xFF0000 0)
          (if (logbitp 3 m) #xFF000000 0)))

(defun vga-set-vram (v flat size)
  "the video memory: SIZE bytes (a power of 2, 256 KiB at least) at flat FLAT"
  (declare (type vga v) (type u32 flat size))
  (setf (vga-vram v) flat (vga-vsize v) size)
  nil)

(defun vga-set-rom (v flat len)
  "the option ROM: LEN bytes at flat FLAT (vgabios-stdvga.bin, given at run time), 0 none"
  (declare (type vga v) (type u32 flat len))
  (setf (vga-rom v) flat (vga-romlen v) (min len +vga-rom-bytes+))
  nil)

;;; ---- VBE -----------------------------------------------------------------------------------

(defun vbe-bits (v)
  (declare (type vga v))
  (let ((b (vbe v +vbe-bpp+)))
    (declare (type u32 b))
    (if (= b 15) 16 b)))

(defun vbe-fixup (v)
  "the VBE registers made consistent, the mode's line bytes and start ([QEMU-PC] vbe_fixup_regs)"
  (declare (type vga v))
  (when (vga-vbe-p v)
    (case (vbe v +vbe-bpp+) ((4 8 15 16 24 32) nil) (t (setf (vbe v +vbe-bpp+) 8)))
    (let ((bits (vbe-bits v)) (line 0) (maxy 0) (off 0))
      (declare (type u32 bits line maxy off))
      (setf (vbe v +vbe-xres+) (logand (vbe v +vbe-xres+) #xFFF8))
      (when (= (vbe v +vbe-xres+) 0) (setf (vbe v +vbe-xres+) 8))
      (when (> (vbe v +vbe-xres+) +vbe-max-x+) (setf (vbe v +vbe-xres+) +vbe-max-x+))
      (setf (vbe v +vbe-virt-w+) (logand (vbe v +vbe-virt-w+) #xFFF8))
      (when (> (vbe v +vbe-virt-w+) +vbe-max-x+) (setf (vbe v +vbe-virt-w+) +vbe-max-x+))
      (when (< (vbe v +vbe-virt-w+) (vbe v +vbe-xres+)) (setf (vbe v +vbe-virt-w+) (vbe v +vbe-xres+)))
      (setq line (ash (* (vbe v +vbe-virt-w+) bits) -3)
            maxy (floor (vga-vsize v) line))
      (when (= (vbe v +vbe-yres+) 0) (setf (vbe v +vbe-yres+) 1))
      (when (> (vbe v +vbe-yres+) +vbe-max-y+) (setf (vbe v +vbe-yres+) +vbe-max-y+))
      (when (> (vbe v +vbe-yres+) maxy) (setf (vbe v +vbe-yres+) maxy))
      (when (> (vbe v +vbe-x-off+) +vbe-max-x+) (setf (vbe v +vbe-x-off+) +vbe-max-x+))
      (when (> (vbe v +vbe-y-off+) +vbe-max-y+) (setf (vbe v +vbe-y-off+) +vbe-max-y+))
      (setq off (+ (ash (* (vbe v +vbe-x-off+) bits) -3) (* (vbe v +vbe-y-off+) line)))
      (when (> (+ off (* (vbe v +vbe-yres+) line)) (vga-vsize v))
        (setf (vbe v +vbe-y-off+) 0)
        (setq off (ash (* (vbe v +vbe-x-off+) bits) -3))
        (when (> (+ off (* (vbe v +vbe-yres+) line)) (vga-vsize v))
          (setf (vbe v +vbe-x-off+) 0)
          (setq off 0)))
      (setf (vbe v +vbe-virt-h+) (logand maxy #xFFFF)
            (vga-vline v) line
            (vga-vstart v) (ash off -2))))
  nil)

(defun vbe-legacy (v)
  "an enabled VBE mode's legacy registers ([QEMU-PC] vbe_update_vgaregs)"
  (declare (type vga v))
  (when (vga-vbe-p v)
    (let ((h (- (vbe v +vbe-yres+) 1)))
      (declare (type u32 h))
      (setf (gr v 6) (logior (logand (gr v 6) #xF3) #x05)                ; graphics, map 1 (A0000h, 64 KiB)
            (cr v #x17) (logior (cr v #x17) 3)                            ; no CGA addressing
            (cr v #x13) (logand (ash (vga-vline v) -3) #xFF)
            (cr v 1) (logand (- (ash (vbe v +vbe-xres+) -3) 1) #xFF)
            (cr v #x12) (logand h #xFF)
            (cr v 7) (logior (logand (cr v 7) #xBD) (logand (ash h -7) 2) (logand (ash h -3) #x40))
            (cr v #x18) #xFF
            (cr v 7) (logior (cr v 7) #x10)
            (cr v 9) (logior (cr v 9) #x40))
      (if (= (vbe v +vbe-bpp+) 4)
          (progn (setf (rf v (+ +srv+ 1)) (logand (rf v (+ +srv+ 1)) #xF7))
                 (setf (gr v 5) (logand (gr v 5) #x9F)))
          (progn (setf (rf v (+ +srv+ 4)) (logior (rf v (+ +srv+ 4)) 8)
                       (rf v (+ +srv+ 2)) (logior (rf v (+ +srv+ 2)) #xF))
                 (setf (gr v 5) (logior (logand (gr v 5) #x9F) #x40))))
      (setf (cr v 9) (logand (cr v 9) #x60))))
  nil)

(defun vbe-read (v)
  "the VBE data register at the index"
  (declare (type vga v))
  (let ((i (vga-vbei v)))
    (declare (type u32 i))
    (cond ((< i +vbe-nb+)
           (if (logbitp 1 (vbe v +vbe-enable+))
               (case i (1 +vbe-max-x+) (2 +vbe-max-y+) (3 32) (t (vbe v i)))
               (vbe v i)))
          ((= i +vbe-nb+) (ash (vga-vsize v) -16))
          (t 0))))

(defun vbe-write (v val)
  "the VBE data register at the index written VAL (16 bits)"
  (declare (type vga v) (type u32 val))
  (let ((i (vga-vbei v)) (x (logand val #xFFFF)))
    (declare (type u32 i x))
    (case i
      (0 (when (and (>= x #xB0C0) (<= x #xB0C5)) (setf (vbe v 0) x)))
      ((1 2 3 6 8 9) (setf (vbe v i) x) (vbe-fixup v) (vbe-legacy v))
      (5 (setq x (logand x (- (ash (vga-vsize v) -16) 1)))
         (setf (vbe v 5) x (vga-bank v) (ash x 16)))
      (4 (if (and (logbitp 0 x) (not (vga-vbe-p v)))
             (progn
               (setf (vbe v +vbe-virt-w+) 0 (vbe v +vbe-x-off+) 0 (vbe v +vbe-y-off+) 0
                     (vbe v +vbe-enable+) (logior (vbe v +vbe-enable+) 1))
               (vbe-fixup v)
               (vbe-legacy v)
               (unless (logbitp 7 x)                                       ; clear the screen
                 (let ((n (* (vbe v +vbe-yres+) (vga-vline v))))
                   (declare (type u32 n))
                   (dotimes (k (ash n -2)) (mem-write 32 (+ (vga-vram v) (* k 4)) 0 :le)))))
             (setf (vga-bank v) 0))
         (setf (vga-dac8 v) (if (logbitp 5 x) 1 0)
               (vbe v +vbe-enable+) x))))
  nil)

;;; ---- the registers -------------------------------------------------------------------------

(defun port-invalid-p (v port)
  "PORT is the other emulation's: a monochrome port in colour or a colour port in monochrome"
  (declare (type vga v) (type u32 port))
  (if (logbitp 0 (vga-misc v))
      (and (>= port #x3B0) (<= port #x3BF))
      (and (>= port #x3D0) (<= port #x3DF))))

(defun reg-read (v port)
  "the byte of a VGA port"
  (declare (type vga v) (type u32 port))
  (if (port-invalid-p v port)
      #xFF
      (case port
        (#x3C0 (if (= (vga-flip v) 0) (vga-ari v) 0))
        (#x3C1 (let ((i (logand (vga-ari v) #x1F))) (if (< i 21) (ar v i) 0)))
        (#x3C2 0)                                                          ; Input Status 0
        (#x3C4 (vga-sri v))
        (#x3C5 (rf v (+ +sr+ (vga-sri v))))
        (#x3C7 (vga-dstate v))
        (#x3C8 (vga-dwi v))
        (#x3C9 (let ((b (rf v (+ +pal+ (* (vga-dri v) 3) (vga-dsub v)))))
                 (declare (type u32 b))
                 (setf (vga-dsub v) (+ (vga-dsub v) 1))
                 (when (= (vga-dsub v) 3)
                   (setf (vga-dsub v) 0 (vga-dri v) (logand (+ (vga-dri v) 1) #xFF)))
                 b))
        (#x3CA (vga-fcr v))
        (#x3CC (vga-misc v))
        (#x3CE (vga-gri v))
        (#x3CF (gr v (vga-gri v)))
        ((#x3B4 #x3D4) (vga-cri v))
        ((#x3B5 #x3D5) (cr v (vga-cri v)))
        ((#x3BA #x3DA) (setf (vga-st01 v) (logxor (vga-st01 v) 9) (vga-flip v) 0)
         (vga-st01 v))
        (t 0))))

(defun reg-write (v port val)
  "a VGA port written the byte VAL"
  (declare (type vga v) (type u32 port val))
  (let ((x (logand val #xFF)))
    (declare (type u32 x))
    (unless (port-invalid-p v port)
      (case port
        (#x3C0 (if (= (vga-flip v) 0)
                   (setf (vga-ari v) (logand x #x3F))
                   (let ((i (logand (vga-ari v) #x1F)))
                     (declare (type u32 i))
                     (cond ((< i 16) (setf (ar v i) (logand x #x3F)))
                           ((= i #x10) (setf (ar v i) (logand x #xEF)))
                           ((= i #x11) (setf (ar v i) x))
                           ((= i #x12) (setf (ar v i) (logand x #x3F)))
                           ((= i #x13) (setf (ar v i) (logand x #x0F)))
                           ((= i #x14) (setf (ar v i) (logand x #x0F))))))
               (setf (vga-flip v) (logxor (vga-flip v) 1)))
        (#x3C2 (setf (vga-misc v) (logand x #xEF)))
        (#x3C4 (setf (vga-sri v) (logand x 7)))
        (#x3C5 (setf (rf v (+ +sr+ (vga-sri v)))
                     (logand x (case (vga-sri v) (0 3) (1 #x3D) (2 #x0F) (3 #x3F) (4 #x0E) (7 #xFF) (t 0)))))
        (#x3C7 (setf (vga-dri v) x (vga-dsub v) 0 (vga-dstate v) 3))
        (#x3C8 (setf (vga-dwi v) x (vga-dsub v) 0 (vga-dstate v) 0))
        (#x3C9 (setf (vga-dcache v) (logior (vga-dcache v) (ash x (* 8 (vga-dsub v))))
                     (vga-dsub v) (+ (vga-dsub v) 1))
               (when (= (vga-dsub v) 3)
                 (dotimes (k 3)
                   (setf (rf v (+ +pal+ (* (vga-dwi v) 3) k)) (ldb (byte 8 (* 8 k)) (vga-dcache v))))
                 (setf (vga-dsub v) 0 (vga-dcache v) 0 (vga-dwi v) (logand (+ (vga-dwi v) 1) #xFF))))
        (#x3CE (setf (vga-gri v) (logand x #x0F)))
        (#x3CF (setf (gr v (vga-gri v))
                     (logand x (case (vga-gri v) ((0 1 2 6 7) #x0F) (3 #x1F) (4 3) (5 #x7B) (8 #xFF) (t 0))))
               (vbe-legacy v))
        ((#x3B4 #x3D4) (setf (vga-cri v) x))
        ((#x3B5 #x3D5)
         (if (and (logbitp 7 (cr v #x11)) (<= (vga-cri v) 7))
             (when (= (vga-cri v) 7)                                       ; CR0-CR7 locked: CR7 bit 4 written
               (setf (cr v 7) (logior (logand (cr v 7) #xEF) (logand x #x10)))
               (vbe-legacy v))
             (progn (setf (cr v (vga-cri v)) x)
                    (vbe-legacy v))))
        ((#x3BA #x3DA) (setf (vga-fcr v) (logand x #x10))))))
  nil)

(defun vga-port-read (v port size)
  "SIZE bytes (1, 2, 4) at PORT: a VGA port 3B0h-3DFh (a byte each, from the lowest) or the VBE's 1CEh-1D0h"
  (declare (type vga v) (type u32 port size))
  (cond ((= port #x1CE) (vga-vbei v))
        ((or (= port #x1CF) (= port #x1D0)) (vbe-read v))
        (t (let ((r 0))
             (declare (type u32 r))
             (dotimes (k size)
               (setq r (logior r (ash (reg-read v (+ port k)) (* 8 k)))))
             r))))

(defun vga-port-write (v port size val)
  (declare (type vga v) (type u32 port size val))
  (cond ((= port #x1CE) (setf (vga-vbei v) (logand val #xFFFF)))
        ((or (= port #x1CF) (= port #x1D0)) (vbe-write v val))
        (t (dotimes (k size)
             (reg-write v (+ port k) (ldb (byte 8 (* 8 k)) val)))))
  nil)

;;; ---- the window A0000h-BFFFFh --------------------------------------------------------------

(defun window-offset (v off)
  "the window's byte OFF (0-1FFFFh) as an offset in the memory by GR6's map, or #xFFFFFFFF outside it"
  (declare (type vga v) (type u32 off))
  (let ((a (logand off #x1FFFF)))
    (declare (type u32 a))
    (case (logand (ash (gr v 6) -2) 3)
      (0 a)
      (1 (if (>= a #x10000) #xFFFFFFFF (+ a (vga-bank v))))
      (2 (if (or (< a #x10000) (>= a #x18000)) #xFFFFFFFF (- a #x10000)))
      (t (if (< a #x18000) #xFFFFFFFF (- a #x18000))))))

(defun vga-mem-read (v off)
  "the byte at A0000h + OFF ([QEMU-PC] vga_mem_readb)"
  (declare (type vga v) (type u32 off))
  (let ((a (window-offset v off)) (plane 0) (chain4 (logbitp 3 (seq v 4))))
    (declare (type u32 a plane))
    (cond
      ((= a #xFFFFFFFF) #xFF)
      ((and chain4 (= (logand (seq v 2) #xF) #xF)) (vram8 v a))                ; QEMU's chain-4 alias
      (t
          (cond (chain4 (setq plane (logand a 3) a (logand a #xFFFFFFFC)))
                ((logbitp 4 (gr v 5)) (setq plane (logior (logand (gr v 4) 2) (logand a 1))))  ; odd/even
                (t (setq plane (logand (gr v 4) 3))))
          (when (logbitp 1 (gr v 6)) (setq a (logand a #xFFFFFFFE)))
          (cond ((logbitp 6 (cr v #x14)) (setq a (ash a -2)))                ; doubleword
                ((and (logbitp 4 (gr v 5)) (not (logbitp 6 (cr v #x17)))) (setq a (ash a -1))))
          (cond ((>= (* a 4) (vga-vsize v)) #xFF)
                (chain4 (vram8 v (logior (ash a 2) plane)))
                (t (setf (vga-latch v) (vram32 v (* a 4)))
                   (if (not (logbitp 3 (gr v 5)))
                       (ldb (byte 8 (* 8 plane)) (vga-latch v))                ; read mode 0
                       (let ((r (logand (logxor (vga-latch v) (mask16 (gr v 2))) (mask16 (gr v 7)))))
                         (declare (type u32 r))                               ; read mode 1: colour compare
                         (setq r (logior r (ash r -16)))
                         (setq r (logior r (ash r -8)))
                         (logand (lognot r) #xFF)))))))))

(defun rotate8 (x b)
  (declare (type u32 x b))
  (logand (logior (ash x (- b)) (ash x (- 8 b))) #xFF))

(defun vga-mem-write (v off val)
  "the byte at A0000h + OFF written VAL ([QEMU-PC] vga_mem_writeb)"
  (declare (type vga v) (type u32 off val))
  (let ((a (window-offset v off)) (mask (seq v 2)) (plane 0) (x (logand val #xFF)) (bm 0)
        (chain4 (logbitp 3 (seq v 4))))
    (declare (type u32 a mask plane x bm))
    (when (and (/= a #xFFFFFFFF) chain4 (= (logand mask #xF) #xF))           ; QEMU's chain-4 alias
      (setf (vga-writes v) (+ (vga-writes v) 1))
      (mem-write 8 (+ (vga-vram v) (logand a (- (vga-vsize v) 1))) x)
      (setq a #xFFFFFFFF))
    (unless (= a #xFFFFFFFF)
      (setf (vga-writes v) (+ (vga-writes v) 1))
      (if chain4
          (setq plane (logand a 3) mask (logand mask (ash 1 plane)) a (logand a #xFFFFFFFC))
          (progn (unless (logbitp 2 (seq v 4))
                   (setq mask (logand mask (if (logbitp 0 a) #x0A #x05))))
                 (when (logbitp 1 (gr v 6)) (setq a (logand a #xFFFFFFFE)))))
      (cond ((logbitp 6 (cr v #x14)) (setq a (ash a -2)))
            ((and (not (logbitp 2 (seq v 4))) (not (logbitp 6 (cr v #x17)))) (setq a (ash a -1))))
      (when (< (* a 4) (vga-vsize v))
        (if chain4
            (unless (= mask 0)
              (mem-write 8 (+ (vga-vram v) (logior (ash a 2) plane)) x))
            (let ((w 0) (wm (gr v 5)) (direct nil))
              (declare (type u32 w wm))
              (case (logand wm 3)
                (0 (setq w (rotate8 x (logand (gr v 3) 7)))
                   (setq w (* w #x01010101))
                   (let ((sm (mask16 (gr v 1))))
                     (declare (type u32 sm))
                     (setq w (logior (logand w (wrap 32 (lognot sm))) (logand (mask16 (gr v 0)) sm))))
                   (setq bm (gr v 8)))
                (1 (setq w (vga-latch v) direct t))
                (2 (setq w (mask16 (logand x #xF)) bm (gr v 8)))
                (t (setq bm (logand (gr v 8) (rotate8 x (logand (gr v 3) 7)))
                         w (mask16 (gr v 0)))))
              (unless direct
                (case (logand (ash (gr v 3) -3) 3)
                  (1 (setq w (logand w (vga-latch v))))
                  (2 (setq w (logior w (vga-latch v))))
                  (3 (setq w (logxor w (vga-latch v)))))
                (setq bm (* bm #x01010101))
                (setq w (logior (logand w bm) (logand (vga-latch v) (wrap 32 (lognot bm))))))
              (let* ((m (mask16 mask)) (ea (+ (vga-vram v) (* a 4))) (old (mem-read 32 ea :le)))
                (declare (type u32 m ea old))
                (mem-write 32 ea (logior (logand old (wrap 32 (lognot m))) (logand w m)) :le)))))))
  nil)

;;; ---- the linear frame buffer (BAR0) --------------------------------------------------------

(defun vga-lfb-read (v off size)
  "SIZE bytes (1, 2, 4) at byte OFF of the memory, little-endian"
  (declare (type vga v) (type u32 off size))
  (let ((ea (+ (vga-vram v) (logand off (- (vga-vsize v) 1)))))
    (declare (type u32 ea))
    (case size (1 (mem-read 8 ea)) (2 (mem-read 16 ea :le)) (t (mem-read 32 ea :le)))))

(defun vga-lfb-write (v off size val)
  (declare (type vga v) (type u32 off size val))
  (let ((ea (+ (vga-vram v) (logand off (- (vga-vsize v) 1)))))
    (declare (type u32 ea))
    (case size (1 (mem-write 8 ea val)) (2 (mem-write 16 ea val :le)) (t (mem-write 32 ea val :le))))
  nil)

;;; ---- the MMIO BAR (BAR2): [QEMU-PC] vga-pci.c ---------------------------------------------
;;; 000h-3FFh EDID (not described: zeros), 400h-41Fh the ports 3C0h-3DFh, 500h-515h the VBE registers
;;; (16 bits, index = offset / 2), 600h-607h QEMU's extension: its size (8) and the frame buffer's
;;; byte order (1E1E1E1Eh, little-endian; writes ignored).

(defun vga-mmio-read (v off size)
  (declare (type vga v) (type u32 off size))
  (cond ((and (>= off #x400) (< off #x420)) (vga-port-read v (+ #x3C0 (- off #x400)) (min size 2)))
        ((and (>= off #x500) (< off #x516)) (setf (vga-vbei v) (ash (- off #x500) -1)) (vbe-read v))
        ((= off #x600) 8)
        ((= off #x604) #x1E1E1E1E)
        (t 0)))

(defun vga-mmio-write (v off size val)
  (declare (type vga v) (type u32 off size val))
  (cond ((and (>= off #x400) (< off #x420)) (vga-port-write v (+ #x3C0 (- off #x400)) (min size 2) val))
        ((and (>= off #x500) (< off #x516)) (setf (vga-vbei v) (ash (- off #x500) -1)) (vbe-write v val)))
  nil)
