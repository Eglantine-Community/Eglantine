;;;; dev.lisp - 3DO hardware unit tests: DRAM/VRAM/NVRAM, MADAM SPORT, CLIO timers/IRQ/FIQ, VDL/CLUT/LRFORM, Opera/AIF.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.threedo)

(defun test-threedo-dev ()
  (setq *rom-size* 0)
  (td-power-on 1)

  ;; A guest SWI still enters the SVC vector and returns via the default stub.
  (td-write32 #x1000 (isa-encode 'isa.a32::a32 'isa.a32::svc-a1 :cond 14 :imm24 1))
  (setf (arm-pc *cpu*) #x1000)
  (td-step *cpu*)
  (unless (= (arm-pc *cpu*) 8) (error "SWI missed SVC vector"))
  (td-step *cpu*)
  (unless (= (arm-pc *cpu*) #x1004) (error "SVC return missed next instruction"))

  ;; 1. DRAM, VRAM and word-strided NVRAM R/W
  (td-write32 #x00001000 #xCAFEBABE)
  (td-write32 #x00200000 #x03E07C00)
  (td-write32 #x03140000 #x5A)
  (td-write32 #x03140004 #xA5)
  (say 0 "mem dram " (hex (td-read32 #x00001000) 8)
       " vram " (hex (td-read32 #x00200000) 8)
       " nvram " (hex (td-read8 #x03140000) 2) " " (hex (td-read8 #x03140004) 2))

  ;; 2. MADAM revision & SPORT 2 KiB fill + masked page copy
  (let ((rev (td-read32 #x03300000)))
    (declare (type u32 rev))
    (td-write32 #x03300044 #x12345678)  ; SPORT_COLOR
    (td-write32 #x03300048 #xFFFFFFFF)  ; SPORT_MASK
    (td-write32 #x03300050 #x00000800)  ; SPORT_DST = page 1 (2 KiB)
    (td-write32 #x0330004C 1)           ; SPORT fill
    (td-write32 #x03300040 #x00000800)  ; SPORT_SRC = page 1
    (td-write32 #x03300050 #x00001000)  ; SPORT_DST = page 2
    (td-write32 #x03300048 #xFFFF0000)  ; upper halfword mask only
    (td-write32 #x0330004C 2)           ; SPORT copy
    (say 0 "madam rev " (hex rev 8)
         " fill " (hex (td-read32 #x00200800) 8)
         " copy " (hex (td-read32 #x00201000) 8)))

  ;; 3. CLIO Timer 1 underflow -> INT0 bit 3 -> IRQ, and FIQ routing
  (td-write32 #x03400108 10)            ; T1 counter = 10
  (td-write32 #x0340010C 10)            ; T1 reload = 10
  (td-write32 #x03400208 2)             ; T1 auto-reload
  (td-write32 #x03400200 2)             ; T1 enable
  (td-write32 #x03400048 8)             ; INT0 enable bit 3 (T1)
  (clio-tick 160)                       ; 160 / 16 = 10 ticks -> underflow!
  (let ((i0 (td-read32 #x03400040))
        (irq (arm-irq-line *cpu*))
        (fiq0 (arm-fiq-line *cpu*)))
    (declare (type u32 i0) (type u8 irq fiq0))
    (td-write32 #x03400080 8)           ; route bit 3 to FIQ
    (let ((irq1 (arm-irq-line *cpu*))
          (fiq1 (arm-fiq-line *cpu*)))
      (declare (type u8 irq1 fiq1))
      (td-write32 #x03400044 8)         ; clear INT0 bit 3
      (say 0 "clio i0 " (hex i0 2) " irq " (udec irq) " fiq0 " (udec fiq0)
           " reroute " (udec irq1) "/" (udec fiq1) " clr " (udec (arm-fiq-line *cpu*)))))

  ;; 4. VDL CLUT override + LRFORM two-row interleaved RGB555
  (vdl-reset-clut)
  (say 0 "rgb555 red " (hex (vdl-rgb555 #x7C00) 6)
       " grn " (hex (vdl-rgb555 #x03E0) 6)
       " blu " (hex (vdl-rgb555 #x001F) 6))
  ;; LRFORM pixel pair at VRAM $00202000: row 0 = #x7C00 (red), row 1 = #x03E0 (green)
  (td-write32 #x00202000 #x03E07C00)
  ;; VDL node at DRAM $00002000: 2 lines, 1 extra CLUT cmd (map R=31 -> $AA), use_fb=1, lrform=1
  (td-write32 #x00002000 (logior 2 (ash 1 9) (ash 1 17) (ash 1 23)))
  (td-write32 #x00002004 #x00202000)
  (td-write32 #x00002008 #x00202000)
  (td-write32 #x0000200C 0)
  (td-write32 #x00002010 (logior (ash 31 24) #xAA0000)) ; CLUT[31] -> R=$AA, G=$00, B=$00
  (td-write32 #x03400030 #x00002000)
  (td-write32 #x03400034 3)             ; enable + VDL mode
  (vdl-render-frame)
  (say 0 "lrform y0 " (hex (screen-pixel 0 0) 6) " y1 " (hex (screen-pixel 0 1) 6))

  ;; 5. Opera volume header detection
  (let ((buf (stage-alloc 132)))
    (dotimes (i 132) (mem-write 8 (+ buf i) 0))
    (mem-write 8 (+ buf 0) #x01)
    (dotimes (i 5) (mem-write 8 (+ buf 1 i) #x5A))
    (mem-write 8 (+ buf 78) #x08)       ; block size = 2048 (big-endian at +76)
    (mem-write 8 (+ buf 83) #x10)       ; block count = 16
    (mem-write 8 (+ buf 99) #x02)       ; root block = 2
    (let ((rc (image-load-bytes buf 132)))
      (declare (type s32 rc))
      (say 0 "opera rc " (udec rc) " detected " (udec *opera-detected*)))))

#+ctil (test-threedo-dev)
