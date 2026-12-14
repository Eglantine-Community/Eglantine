;;;; w8_tegra.lisp - Wave 8 Tegra LLE register sequence tests (APBDMA, GPIO, SPI).
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :dev.soc.tegra)

(defparameter *w8-tegra-fails* 0)

(defun check (label got want)
  (let ((ok (equal got want)))
    (format t "~:[FAIL~;ok~] ~A~:[ (got ~S, want ~S)~;~2*~]~%" ok label ok got want)
    (unless ok (incf *w8-tegra-fails*))))

(defconstant +all+ #xFFFFFFFF)

;;; ---- 1. APBDMA: IRQ_STA_COP routing & WORD_TRANSFER completion ----
(let ((d (make-tegra-apbdma)))
  (tapb-reset d)
  (check "apbdma reset AHB_SEQ and APB_SEQ"
         (list (tapb-read d #x1014) (tapb-read d #x101C))
         '(#x26000000 #x20010000))

  ;; Enable global controller and IRQ mask bits 0 & 1
  (tapb-write d #x00 #x80000000 +all+)
  (tapb-write d #x20 #x03 +all+)

  ;; Channel 0: INTR_ENB=1 (CPU), IE_EOC=1, ONCE=1, 16 bytes (WCOUNT=12)
  (tapb-write d #x1014 #xA6000000 +all+)
  (tapb-write d #x1020 12 +all+)
  (tapb-write d #x1000 #xC8000000 +all+)
  (check "apbdma ch0 WORD_TRANSFER at start (12)" (tapb-read d #x1024) 12)
  (tapb-moved d 0 4)
  (check "apbdma ch0 WORD_TRANSFER after 4 bytes (8)" (tapb-read d #x1024) 8)
  (tapb-moved d 0 8)
  (check "apbdma ch0 WORD_TRANSFER after 12 bytes (0)" (tapb-read d #x1024) 0)
  (tapb-moved d 0 4)
  (check "apbdma ch0 complete: WORD_TRANSFER stays 0 (no underflow), CPU IRQ bit 0 set, COP IRQ 0"
         (list (tapb-read d #x1024) (tapb-read d #x14) (dev-irq d) (tapb-read d #x18) (tapb-read d #x04))
         '(0 1 1 0 0))

  ;; Channel 1: INTR_ENB=0 (COP), IE_EOC=1, ONCE=1, 8 bytes (WCOUNT=4)
  (tapb-write d #x1054 #x26000000 +all+)
  (tapb-write d #x1060 4 +all+)
  (tapb-write d #x1040 #xC8000000 +all+)
  (tapb-moved d 1 8)
  (check "apbdma ch1 COP IRQ bit 1 set while CPU IRQ remains bit 0 only"
         (list (tapb-read d #x14) (dev-irq d) (tapb-read d #x18))
         '(1 1 2))

  ;; W1C ISE_EOC clears both CPU and COP IRQs
  (tapb-write d #x1004 #x40000000 +all+)
  (tapb-write d #x1044 #x40000000 +all+)
  (check "apbdma W1C clears CPU and COP IRQ status"
         (list (tapb-read d #x14) (dev-irq d) (tapb-read d #x18))
         '(0 0 0)))

;;; ---- 2. GPIO: masked register writes respect byte-lane mask ----
(let ((g (make-tegra-gpio)))
  (tgpio-reset g)
  ;; Write CNF (0x80) with mask 0x000000FF (only low byte valid): upper byte (select mask 15:8) is masked out -> no change
  (tgpio-write g #x80 #xFF55 #x000000FF)
  (check "gpio masked CNF ignores unmasked select lane" (tgpio-read g #x00) 0)
  ;; Write CNF (0x80) with halfword mask 0x0000FFFF: bits 15:8 = 0x0F selects pins 0..3 -> value 0x05 applied
  (tgpio-write g #x80 #x0F55 #x0000FFFF)
  (check "gpio masked CNF applies masked select lane" (tgpio-read g #x00) #x05)
  ;; Write OUT (0xA0) with halfword mask: select pins 0..1 -> 0x02
  (tgpio-write g #xA0 #x0302 #x0000FFFF)
  (check "gpio masked OUT applies masked select lane" (tgpio-read g #x20) #x02))

;;; ---- 3. SPI: RX_FIFO_FLUSH resumes a paused transfer ----
(let ((s (make-tegra-spi)))
  (tspi-reset s)
  ;; Master, Tx_EN=0 (idle TX), Rx_EN=1, 32-bit unpacked, 66 packets (BLOCK_SIZE=65 -> pauses at 64 in RX FIFO)
  (tspi-write s #x24 65 +all+)
  (tspi-write s #x00 #xC000101F +all+)
  (check "spi paused on full RX FIFO (64 words, running=1, PIO=1)"
         (list (tspi-running s) (ldb (byte 7 23) (tspi-read s #x14)) (logbitp 31 (tspi-read s #x00)))
         '(1 64 t))
  ;; Flush RX FIFO via FIFO_STATUS bit 15 -> resumes and finishes remaining 2 packets
  (tspi-write s #x14 #x8000 +all+)
  (check "spi RX_FIFO_FLUSH resumes and finishes transfer (running=0, RDY=1, rxn=2, BLOCK_COUNT=66)"
         (list (tspi-running s) (logbitp 31 (tspi-read s #x00))
               (logbitp 30 (tspi-read s #x10)) (ldb (byte 16 0) (tspi-read s #x10))
               (ldb (byte 7 23) (tspi-read s #x14)))
         '(0 nil t 66 2)))

(when (/= *w8-tegra-fails* 0)
  (error "w8_tegra failed: ~D checks failed" *w8-tegra-fails*))
