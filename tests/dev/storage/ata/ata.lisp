;;;; ata.lisp - tests of the ATA channel's description: the task file, the disk, the ATAPI drive, the bus master.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Channels of the test's own, its memory at flat 200000h (bus addresses
;;;; 0-FFFFh), each value from the specifications the files cite, the
;;;; section in the label:
;;;;  - the signatures and Status after a reset, SRST and EXECUTE DEVICE
;;;;    DIAGNOSTIC ([ATA6] 9.10, 9.12);
;;;;  - IDENTIFY DEVICE and IDENTIFY PACKET DEVICE: their words and their
;;;;    integrity word (8.15, 8.16);
;;;;  - reads and writes by PIO: READ/WRITE SECTOR(S), MULTIPLE, the EXT
;;;;    forms and the 48-bit FIFO with HOB, the interrupt of each DRQ block
;;;;    (6.3, 6.20, 9.5, 9.6);
;;;;  - reads and writes by DMA through the bus master: the descriptor table
;;;;    of the transfer's size, larger, smaller, the wrong direction, a
;;;;    master abort ([BMIDE] 2.1, 2.2, 3.1, 4.0);
;;;;  - the error and status bits of a bad command, an address past the
;;;;    disk, a command or a write with DRQ set, nIEN, the power modes;
;;;;  - CHS translation ([ATA5] 6.2, 8.16): the default and current
;;;;    translations in IDENTIFY DEVICE, INITIALIZE DEVICE PARAMETERS, reads
;;;;    by a CHS address, an address outside the translation, a translation
;;;;    the disk cannot give, SRST and a hardware reset; RECALIBRATE ([ATA3]
;;;;    7.20);
;;;;  - the drive: PACKET by PIO (DRQ blocks of the byte count limit, an
;;;;    odd last one) and by DMA, its sense data and unit attentions, READ
;;;;    (10), READ (12), READ CAPACITY, READ TOC, GET CONFIGURATION, GET EVENT
;;;;    STATUS NOTIFICATION, READ DISC INFORMATION, the tray, DEVICE RESET
;;;;    ([ATA6] 8.23, 9.8, [MMC5]);
;;;;  - Device 0 answering for an absent Device 1, a channel with no device
;;;;    (9.16.1).
;;;; The images (a 64 KiB disk, an ISO of 21480 bytes: 10 blocks and 1000
;;;; bytes) hold PAT's bytes; evaluated, they are reference host files, and
;;;; lowered the test's two arguments name them (tests.cmake writes them).

(in-package :dev.storage.ata)

(declaim (type ata *c* *c2* *c3*) (type u32 *fails* *p0* *p1* *n0* *n1*))
(defparameter *c* (make-ata))             ; Device 0 a disk, Device 1 a drive
(defparameter *c2* (make-ata))            ; Device 0 a disk alone
(defparameter *c3* (make-ata))            ; no device
(defparameter *fails* 0)
(defparameter *p0* 0)
(defparameter *p1* 0)
(defparameter *n0* 0)
(defparameter *n1* 0)

(defconstant +mem+ #x200000)              ; the test's memory: bus address 0 here
(defconstant +scratch+ #x210000)          ; flat, past the bus master's reach
(defconstant +iso-bytes+ 21480)

(defun pat (o)
  "the images' byte at offset O: A-Z, a-z, 0-9, again and again"
  (declare (type u64 o))
  (let ((k (mod o 62)))
    (declare (type u64 k))
    (cond ((< k 26) (+ 65 k)) ((< k 52) (+ 97 (- k 26))) (t (+ 48 (- k 52))))))

(defun iso-byte (o)
  (declare (type u64 o))
  (if (< o +iso-bytes+) (pat o) 0))

(defun chk (what got want)
  (declare (type u64 got want))
  (host-write-string (if (= got want) "ok " "FAIL ")) (host-write-string what) (host-write-string ": ")
  (host-write-hex got 2)
  (unless (= got want)
    (host-write-string " want ") (host-write-hex want 2)
    (setq *fails* (+ *fails* 1)))
  (host-newline))

;;; ---- access helpers ---------------------------------------------------------------------------

(defun r (c reg) (declare (type ata c) (type u32 reg)) (ata-read c reg 1))
(defun w (c reg v) (declare (type ata c) (type u32 reg v)) (ata-write c reg 1 v))
(defun bm (c) "the bus master's status lane" (declare (type ata c)) (logand (ash (ata-bm-read c 0) -16) #xFF))
(defun bm-cmd (c v) (declare (type ata c) (type u32 v)) (ata-bm-write c 0 v #xFF))
(defun bm-clear (c) "Interrupt and Error cleared" (declare (type ata c)) (ata-bm-write c 0 #x060000 #xFF0000))
(defun put32 (a v) (declare (type u32 a v)) (mem-write 32 (+ +mem+ a) v :le))

(defun regs4 (c)
  "Sector Count, LBA Low, Mid, High as one number"
  (declare (type ata c))
  (logior (ash (r c 2) 24) (ash (r c 3) 16) (ash (r c 4) 8) (r c 5)))

(defun issue (c dev lba count cmd)
  "LBA, COUNT and the Device register DEV (28-bit), then the command"
  (declare (type ata c) (type u32 dev lba count cmd))
  (w c 2 count) (w c 3 (logand lba #xFF)) (w c 4 (logand (ash lba -8) #xFF)) (w c 5 (logand (ash lba -16) #xFF))
  (w c 6 (logior dev (logand (ash lba -24) 15)))
  (w c 7 cmd))

(defun issue48 (c lba count cmd)
  "LBA and COUNT through the 48-bit FIFO, the Device register's LBA bit, then the command"
  (declare (type ata c) (type u64 lba) (type u32 count cmd))
  (w c 2 (ash count -8)) (w c 2 (logand count #xFF))
  (w c 3 (logand (ash lba -24) #xFF)) (w c 3 (logand lba #xFF))
  (w c 4 (logand (ash lba -32) #xFF)) (w c 4 (logand (ash lba -8) #xFF))
  (w c 5 (logand (ash lba -40) #xFF)) (w c 5 (logand (ash lba -16) #xFF))
  (w c 6 #x40)
  (w c 7 cmd))

(defun st (c)
  "INTRQ, then a Status read (which clears the interrupt pending), as one number"
  (declare (type ata c))
  (let ((line (ata-line c)))
    (declare (type u32 line))
    (logior (ash line 8) (r c 7))))

(defun idw (n)
  "word N of the identify data read to the scratch"
  (declare (type u32 n))
  (mem-read 16 (+ +scratch+ (* 2 n)) :le))

(defun pio-in (c ea nwords)
  "NWORDS reads of the Data register to flat EA"
  (declare (type ata c) (type u32 ea nwords))
  (dotimes (i nwords) (mem-write 16 (+ ea (* 2 i)) (ata-read c 0 2) :le))
  nil)

(defun bad-disk (ea off n)
  "the bytes of the N at flat EA that are not the disk image's from offset OFF"
  (declare (type u32 ea n) (type u64 off))
  (let ((bad 0))
    (declare (type u32 bad))
    (dotimes (i n) (unless (= (mem-read 8 (+ ea i)) (pat (+ off i))) (setq bad (+ bad 1))))
    bad))

(defun bad-iso (ea off n)
  (declare (type u32 ea n) (type u64 off))
  (let ((bad 0))
    (declare (type u32 bad))
    (dotimes (i n) (unless (= (mem-read 8 (+ ea i)) (iso-byte (+ off i))) (setq bad (+ bad 1))))
    bad))

(defun wpat (i) (declare (type u32 i)) (logand (+ (* i 3) 1) #xFFFF))

(defun be (ea n)
  "the N bytes (8 at most) at flat EA as a big-endian number"
  (declare (type u32 ea n))
  (let ((v 0))
    (declare (type u64 v))
    (dotimes (i n) (setq v (logior (ash v 8) (mem-read 8 (+ ea i)))))
    v))

(defun id-word (c cmd n)
  "IDENTIFY (CMD) of the selected device, read whole -> word N"
  (declare (type ata c) (type u32 cmd n))
  (w c 7 cmd)
  (r c 7)
  (pio-in c +scratch+ 256)
  (mem-read 16 (+ +scratch+ (* 2 n)) :le))

(defun id-sum ()
  "the 512 identify bytes' sum, modulo 256"
  (let ((s 0))
    (declare (type u32 s))
    (dotimes (i 512) (setq s (logand (+ s (mem-read 8 (+ +scratch+ i))) #xFF)))
    s))

(defun pkt (c feat bcl b0 b1 b2 b3 b4 b5 b6 b7 b8 b9)
  "a PACKET command to the drive: Features FEAT, the byte count limit BCL, the packet B0-B9 then two 0 bytes"
  (declare (type ata c) (type u32 feat bcl b0 b1 b2 b3 b4 b5 b6 b7 b8 b9))
  (w c 1 feat) (w c 4 (logand bcl #xFF)) (w c 5 (ash bcl -8))
  (w c 7 #xA0)
  (ata-write c 0 2 (logior b0 (ash b1 8))) (ata-write c 0 2 (logior b2 (ash b3 8)))
  (ata-write c 0 2 (logior b4 (ash b5 8))) (ata-write c 0 2 (logior b6 (ash b7 8)))
  (ata-write c 0 2 (logior b8 (ash b9 8))) (ata-write c 0 2 0))

(defun ending (c)
  "a packet's ending as one number: Status, Error, the interrupt reason, INTRQ; Status read last"
  (declare (type ata c))
  (let ((e (logior (ash (r c 8) 24) (ash (r c 1) 16) (ash (r c 2) 8) (ata-line c))))
    (declare (type u32 e))
    (r c 7)
    e))

(defun drq-block (c)
  "a PIO DRQ block of the drive's: Status, the interrupt reason, the byte count, INTRQ; the Status read"
  (declare (type ata c))
  (let ((e (logior (ash (r c 8) 32) (ash (r c 2) 24) (ash (logior (r c 4) (ash (r c 5) 8)) 8) (ata-line c))))
    (declare (type u64 e))
    (r c 7)
    e))

;;; ---- the disk ---------------------------------------------------------------------------------

(defun test-reset (c)
  (declare (type ata c))
  (chk "9.12 reset: Device 0's signature 01 01 00 00, Device 00h" (logior (ash (regs4 c) 8) (r c 6)) #x0101000000)
  (chk "9.12 reset: Device 0's Error the diagnostic code 01h, Status 50h, INTRQ down"
       (logior (ash (r c 1) 16) (ash (r c 8) 8) (ata-line c)) #x015000)
  (w c 6 #x10)
  (chk "9.12 reset: Device 1 (the drive): the PACKET signature 01 01 14 EB" (regs4 c) #x010114EB)
  (chk "9.2 reset: the drive's Error 01h, Status 00h (DRDY clear)" (logior (ash (r c 1) 8) (r c 8)) #x0100)
  (w c 6 0))

(defun chs-issue (c cyl head sec count cmd)
  "a CHS address (the Device register's LBA bit clear) and COUNT, then the command"
  (declare (type ata c) (type u32 cyl head sec count cmd))
  (w c 2 count) (w c 3 sec) (w c 4 (logand cyl #xFF)) (w c 5 (ash cyl -8)) (w c 6 (logior #xA0 head))
  (w c 7 cmd))

(defun t-init (c spt heads)
  "INITIALIZE DEVICE PARAMETERS: SPT sectors a track, HEADS heads -> Error and Status"
  (declare (type ata c) (type u32 spt heads))
  (w c 2 spt) (w c 6 (logior #xA0 (- heads 1))) (w c 7 #x91)
  (logior (ash (r c 1) 8) (r c 7)))

(defun test-chs (c)
  "[ATA5] 6.2, 6.2.2, 8.16 on the disk of 128 sectors"
  (declare (type ata c))
  (chs-issue c 0 1 1 1 #x20)
  (r c 7) (pio-in c +scratch+ 256)
  (chk "[ATA5] 6.2 READ SECTOR(S) at C 0 H 1 S 1 of the default translation: LBA 63"
       (bad-disk +scratch+ (* 63 512) 512) 0)
  (chs-issue c 0 1 64 1 #x20)
  (chk "[ATA5] 6.2.2 sector 64 past the track's 63: IDNF" (logior (ash (r c 1) 8) (r c 7)) #x1051)
  (chs-issue c 0 2 1 1 #x20)
  (chk "[ATA5] 6.2.2 head 2 past the 2 heads: IDNF" (logior (ash (r c 1) 8) (r c 7)) #x1051)
  (chs-issue c 0 0 0 1 #x20)
  (chk "[ATA5] 6.2.2 sector 0: IDNF" (logior (ash (r c 1) 8) (r c 7)) #x1051)
  (chk "[ATA5] 8.16 INITIALIZE DEVICE PARAMETERS, 16 sectors, 4 heads: done" (t-init c 16 4) #x0050)
  (chs-issue c 1 3 16 1 #x20)
  (r c 7) (pio-in c +scratch+ 256)
  (chk "[ATA5] 6.2 C 1 H 3 S 16 of 16 sectors and 4 heads: LBA 127" (bad-disk +scratch+ (* 127 512) 512) 0)
  (chk "[ATA5] 6.2.1 word 54: 2 cylinders" (id-word c #xEC 54) 2)
  (chk "[ATA5] 6.2.1 words 55, 56: 4 heads, 16 sectors" (logior (ash (id-word c #xEC 55) 16) (id-word c #xEC 56))
       #x00040010)
  (chk "[ATA5] 6.2.1 word 1 stays the default's" (id-word c #xEC 1) 1)
  (chs-issue c 2 0 1 1 #x20)
  (chk "[ATA5] 6.2.2 cylinder 2 past the 2 cylinders: IDNF" (logior (ash (r c 1) 8) (r c 7)) #x1051)
  (w c 8 4) (w c 8 0)
  (chk "[ATA5] 6.2.1 SRST keeps the current translation: word 56 16" (id-word c #xEC 56) 16)
  (chk "[ATA5] 8.16.8 255 sectors and 16 heads: no whole cylinder, aborted" (t-init c 255 16) #x0451)
  (chk "[ATA5] 8.16.8 word 53 bit 0 cleared" (logand (id-word c #xEC 53) 1) 0)
  (issue c #xE0 0 1 #x20)
  (chk "[ATA5] 8.16.8 a media access by LBA then: IDNF" (logior (ash (r c 1) 8) (r c 7)) #x1051)
  (chk "[ATA5] 8.16.8 0 sectors a track: aborted" (t-init c 0 1) #x0451)
  (chk "[ATA5] 8.16 63 sectors, 2 heads again: done" (t-init c 63 2) #x0050)
  (issue c #xE0 3 1 #x20)
  (r c 7) (pio-in c +scratch+ 256)
  (chk "the reads by LBA again" (bad-disk +scratch+ (* 3 512) 512) 0)
  (chs-issue c 0 0 1 1 #x24)
  (chk "a 48-bit command with the LBA bit clear: aborted" (logior (ash (r c 1) 8) (r c 7)) #x0451)
  (chs-issue c 5 1 7 1 #x10)
  (chk "[ATA3] 7.20 RECALIBRATE in CHS: done; cylinder 0, head 0, sector 1"
       (logior (ash (r c 7) 40) (ash (regs4 c) 8) (r c 6)) #x5001010000A0)
  (issue c #xE0 #x123456 1 #x10)
  (chk "[ATA3] 7.20 RECALIBRATE in LBA: done; the LBA 0"
       (logior (ash (r c 7) 40) (ash (regs4 c) 8) (r c 6)) #x5001000000E0))

(defun test-identify (c)
  (declare (type ata c))
  (w c 6 #xE0)
  (w c 7 #xEC)
  (chk "8.15 IDENTIFY DEVICE: DRQ (58h), INTRQ up" (logior (ash (r c 8) 8) (ata-line c)) #x5801)
  (chk "[BMIDE] 2.2: INTRQ's rising edge sets the bus master's Interrupt, not Active" (bm c) 4)
  (chk "7.15.4 a Status read: 58h, the interrupt pending cleared" (logior (ash (r c 7) 8) (ata-line c)) #x5800)
  (pio-in c +scratch+ 256)
  (chk "9.5 the last word read: Status 50h, no interrupt at a PIO data-in command's end"
       (logior (ash (r c 8) 8) (ata-line c)) #x5000)
  (chk "8.15 word 0: an ATA device, fixed" (idw 0) 0)
  (chk "[ATA5] 6.2.1 words 1, 3, 6: the default translation of 128 sectors: 1 cylinder, 2 heads, 63 sectors"
       (logior (ash (idw 1) 32) (ash (idw 3) 16) (idw 6)) #x10002003F)
  (chk "[ATA5] 6.2.1 words 54-56: the current translation, the default after a reset"
       (logior (ash (idw 54) 32) (ash (idw 55) 16) (idw 56)) #x10002003F)
  (chk "[ATA5] 6.2.1 words 58:57: its 126 sectors" (logior (ash (idw 58) 16) (idw 57)) 126)
  (chk "8.15 word 10: the serial number's first characters, 'X' in bits 15:8" (idw 10) #x5853)
  (chk "8.15 word 27: the model's first characters, 'x' 's'" (idw 27) #x7873)
  (chk "8.15 word 47: 80h, 16 sectors a DRQ block at most" (idw 47) #x8010)
  (chk "8.15 words 49, 50: IORDY, LBA, DMA; bit 14" (logior (ash (idw 49) 16) (idw 50)) #x0B004000)
  (chk "8.15 word 53: words 54-58, 64-70 and 88 valid; 59: multiple off" (logior (ash (idw 53) 16) (idw 59)) #x00070000)
  (chk "6.2.1 words 61:60: 128 sectors" (logior (ash (idw 61) 16) (idw 60)) 128)
  (chk "8.15 words 63, 64: Multiword DMA 0-2, PIO 3-4, none selected" (logior (ash (idw 63) 16) (idw 64)) #x00070003)
  (chk "8.15 words 80, 81: ATA-3 to ATA/ATAPI-6, T13 1410D revision 3a" (logior (ash (idw 80) 16) (idw 81)) #x00780019)
  (chk "8.15 words 82-84: NOP, Power Management; FLUSH CACHE (EXT), 48-bit"
       (logior (ash (idw 82) 32) (ash (idw 83) 16) (idw 84)) #x400874004000)
  (chk "8.15 word 88: Ultra DMA 0-5 supported, none selected" (idw 88) #x003F)
  (chk "8.15.49 word 93: 80-conductor cable, Device 0 passed, Device 1's PDIAG- and DASP- seen" (idw 93) #x603B)
  (chk "6.20 words 103:100: 128 sectors"
       (logior (ash (idw 103) 48) (ash (idw 102) 32) (ash (idw 101) 16) (idw 100)) 128)
  (chk "8.15.61 word 255: signature A5h" (logand (idw 255) #xFF) #xA5)
  (chk "8.15.61 the 512 bytes sum to 0" (id-sum) 0)
  (bm-clear c))

(defun test-pio (c)
  (declare (type ata c))
  ;; READ SECTOR(S), two sectors: an interrupt for each DRQ block, none at the end
  (issue c #xE0 5 2 #x20)
  (chk "8.34 READ SECTOR(S) LBA 5, 2 sectors: INTRQ, DRQ (58h)" (st c) #x158)
  (pio-in c +scratch+ 256)
  (chk "9.5 the second DRQ block: its interrupt" (st c) #x158)
  (pio-in c (+ +scratch+ 512) 256)
  (chk "9.5 the end: Status 50h, no interrupt" (logior (ash (r c 8) 8) (ata-line c)) #x5000)
  (chk "the 1024 bytes are the image's from 2800h" (bad-disk +scratch+ (* 5 512) 1024) 0)
  ;; the 48-bit FIFO and HOB
  (w c 3 #x11) (w c 3 #x22)
  (w c 8 #x80)
  (chk "6.20 HOB set: LBA Low's previous content" (r c 3) #x11)
  (w c 4 0)
  (chk "7.8.6 a command block write clears HOB: LBA Low's last content" (r c 3) #x22)
  (issue48 c 100 1 #x24)
  (r c 7)
  (w c 8 #x80)
  (chk "6.20 READ SECTOR(S) EXT: the previous contents, Sector Count 00h then LBA (31:24), (39:32), (47:40)"
       (regs4 c) 0)
  (w c 8 0)
  (pio-in c +scratch+ 256)
  (chk "8.35 READ SECTOR(S) EXT LBA 100: the image's sector" (bad-disk +scratch+ (* 100 512) 512) 0)
  ;; READ MULTIPLE
  (issue c #xE0 0 1 #xC4)
  (chk "8.30.8 READ MULTIPLE with the multiple count off: ABRT, ERR" (logior (ash (r c 1) 8) (r c 7)) #x0451)
  (w c 2 3) (w c 7 #xC6)
  (chk "8.49.6 SET MULTIPLE MODE 3: a block size not supported, aborted" (logior (ash (r c 1) 8) (r c 7)) #x0451)
  (w c 2 4) (w c 7 #xC6)
  (chk "8.49 SET MULTIPLE MODE 4: done" (r c 7) #x50)
  (chk "8.15 word 59: the multiple setting valid, 4" (id-word c #xEC 59) #x0104)
  (issue c #xE0 10 6 #xC4)
  (chk "8.30 READ MULTIPLE 6 sectors: the first block's interrupt" (st c) #x158)
  (pio-in c +scratch+ 1024)
  (chk "8.30.8 the partial last block (2 sectors): its interrupt" (st c) #x158)
  (pio-in c (+ +scratch+ 2048) 512)
  (chk "8.30 the end: 50h, no interrupt" (logior (ash (r c 8) 8) (ata-line c)) #x5000)
  (chk "the 3072 bytes are the image's from 1400h" (bad-disk +scratch+ (* 10 512) 3072) 0)
  ;; WRITE SECTOR(S): no interrupt for the first block, one for the next and the end
  (issue c #xE0 7 2 #x30)
  (chk "9.6 WRITE SECTOR(S) LBA 7, 2 sectors: DRQ, no interrupt for the first block"
       (logior (ash (r c 8) 8) (ata-line c)) #x5800)
  (dotimes (i 256) (ata-write c 0 2 (wpat i)))
  (chk "9.6 the second block: its interrupt" (st c) #x158)
  (dotimes (i 256) (ata-write c 0 2 (wpat (+ i 256))))
  (chk "9.6 the end: 50h with the interrupt" (logior (ash (r c 8) 8) (ata-line c)) #x5001)
  (r c 7)
  (chk "the overlay holds 2 written sectors" (ata-written c 0) 2)
  (issue c #xE0 7 3 #x20)
  (r c 7) (pio-in c +scratch+ 256) (r c 7) (pio-in c (+ +scratch+ 512) 256) (r c 7) (pio-in c (+ +scratch+ 1024) 256)
  (let ((bad 0))
    (declare (type u32 bad))
    (dotimes (i 512) (unless (= (mem-read 16 (+ +scratch+ (* 2 i)) :le) (wpat i)) (setq bad (+ bad 1))))
    (chk "sectors 7 and 8 read back as written" bad 0))
  (chk "sector 9, not written, is still the image's" (bad-disk (+ +scratch+ 1024) (* 9 512) 512) 0))

(defun test-errors (c)
  (declare (type ata c))
  (issue c #xE0 127 1 #x20)
  (r c 7) (pio-in c +scratch+ 256)
  (chk "6.2.2 READ SECTOR(S) of the last sector (127): read" (bad-disk +scratch+ (* 127 512) 512) 0)
  (issue c #xE0 127 2 #x20)
  (chk "6.2.2 READ SECTOR(S) LBA 127, 2 sectors: past the disk, IDNF, ERR, the interrupt"
       (logior (ash (r c 1) 16) (ash (r c 8) 8) (ata-line c)) #x105101)
  (chk "7.15.4 a Status read clears it" (logior (ash (r c 7) 8) (ata-line c)) #x5100)
  (issue48 c 128 1 #x24)
  (chk "6.2.2 READ SECTOR(S) EXT LBA 128: IDNF" (logior (ash (r c 1) 8) (r c 7)) #x1051)
  (w c 7 #x2F)
  (chk "7.9 a command not described (2Fh): ABRT, ERR" (logior (ash (r c 1) 8) (r c 7)) #x0451)
  (w c 7 #x51)
  (chk "7.9 another (51h): ABRT, ERR, not said again" (logior (ash (r c 1) 8) (r c 7)) #x0451)
  (w c 7 0)
  (chk "8.22 NOP: always aborted" (logior (ash (r c 1) 8) (r c 7)) #x0451)
  (w c 7 #xA1)
  (chk "8.16.6 IDENTIFY PACKET DEVICE to the disk: aborted, as a device with no PACKET set answers"
       (logior (ash (r c 1) 8) (r c 7)) #x0451)
  (w c 7 #xEC) (r c 7) (pio-in c +scratch+ 256)
  (chk "7.15.6.7 the next command clears ERR" (r c 7) #x50)
  (test-chs c)
  ;; a command and a register written with DRQ set
  (issue c #xE0 3 1 #x20)
  (r c 7)
  (w c 7 #xEC)
  (w c 3 #x77)
  (chk "7.4.3, table 16: a command and LBA Low written with DRQ set are dropped"
       (logior (ash (r c 8) 8) (r c 3)) #x5803)
  (pio-in c +scratch+ 256)
  (chk "the sector still the one asked for (3)" (bad-disk +scratch+ (* 3 512) 512) 0)
  (chk "a read of the Data register with DRQ clear reads 0" (ata-read c 0 2) 0)
  (chk "an 8-bit read of the Data register is refused, 0" (ata-read c 0 1) 0)
  (chk "a 16-bit read of Sector Count is refused, 0" (ata-read c 2 2) 0)
  ;; SET FEATURES
  (w c 1 3) (w c 2 #x45) (w c 7 #xEF)
  (chk "8.46.11 Ultra DMA mode 5 selected" (r c 7) #x50)
  (chk "8.15 word 88: Ultra DMA 5 selected" (id-word c #xEC 88) #x203F)
  (w c 1 3) (w c 2 #x22) (w c 7 #xEF) (r c 7)
  (chk "8.15 word 63: Multiword DMA 2 selected" (id-word c #xEC 63) #x0407)
  (chk "8.46.11 and word 88's selection cleared" (id-word c #xEC 88) #x003F)
  (w c 1 3) (w c 2 #x46) (w c 7 #xEF)
  (chk "8.46.6 Ultra DMA mode 6: not supported, aborted" (logior (ash (r c 1) 8) (r c 7)) #x0451)
  (w c 1 2) (w c 7 #xEF)
  (chk "8.46.6 enable write cache (02h): not implemented, aborted" (logior (ash (r c 1) 8) (r c 7)) #x0451)
  ;; power
  (w c 7 #xE0) (r c 7) (w c 7 #xE5)
  (chk "8.7 STANDBY IMMEDIATE then CHECK POWER MODE: 00h, Standby" (r c 2) 0)
  (w c 7 #xE1) (r c 7) (w c 7 #xE5)
  (chk "8.7 IDLE IMMEDIATE: 80h, Idle" (r c 2) #x80)
  (issue c #xE0 0 1 #x40)
  (chk "8.36 READ VERIFY SECTOR(S): done with the interrupt" (st c) #x150)
  (w c 7 #xE5)
  (chk "8.7 after a read: FFh, Active" (r c 2) #xFF)
  (w c 2 5) (w c 7 #xE3)
  (chk "8.17 IDLE with the Standby timer 5: done, the timer said to never expire" (r c 7) #x50)
  ;; nIEN
  (w c 8 2)
  (w c 7 #xE5)
  (chk "7.8.6 nIEN set: the interrupt pending, INTRQ released" (ata-line c) 0)
  (w c 8 0)
  (chk "7.8.6 nIEN cleared: INTRQ asserted" (ata-line c) 1)
  (r c 7)
  (bm-clear c))

(defun test-dma (c)
  (declare (type ata c))
  ;; a table of the transfer's size: two regions
  (put32 #x1000 #x2000) (put32 #x1004 512) (put32 #x1008 #x3000) (put32 #x100C #x80000200)
  (ata-bm-write c 4 #x1000 #xFFFFFFFF)
  (issue c #xE0 20 2 #xC8)
  (chk "9.7 READ DMA LBA 20, 2 sectors: DRQ, no interrupt, 1024 bytes for the engine"
       (logior (ash (r c 8) 24) (ash (ata-line c) 16) (ash (ata-dma-dir c) 12) (ata-dma-left c)) #x58001400)
  (bm-cmd c 9)
  (chk "[BMIDE] 3.1 the table of the transfer's size: Interrupt, not Active; INTRQ, Status 50h"
       (logior (ash (bm c) 16) (st c)) #x40150)
  (chk "the regions hold sectors 20 and 21" (+ (bad-disk (+ +mem+ #x2000) (* 20 512) 512)
                                               (bad-disk (+ +mem+ #x3000) (* 21 512) 512)) 0)
  (bm-cmd c 8) (bm-clear c)
  (issue c #xE0 0 1 #x40)
  (bm-clear c)
  (w c 8 0)
  (chk "2.2 Interrupt cleared while INTRQ stays asserted: no rising edge, it stays clear"
       (logior (ash (ata-line c) 8) (bm c)) #x100)
  (r c 7)
  ;; Start before the command
  (bm-cmd c 9)
  (chk "2.2 Start: Active" (bm c) 1)
  (issue48 c 22 2 #x25)
  (chk "8.26 READ DMA EXT LBA 22 then: moved, Interrupt, not Active" (logior (ash (bm c) 8) (r c 7)) #x450)
  (chk "the regions hold sectors 22 and 23" (+ (bad-disk (+ +mem+ #x2000) (* 22 512) 512)
                                               (bad-disk (+ +mem+ #x3000) (* 23 512) 512)) 0)
  (bm-cmd c 8) (bm-clear c)
  ;; a larger table: one region of 64 KiB (count 0)
  (put32 #x1000 #x2000) (put32 #x1004 #x80000000)
  (bm-cmd c 9)
  (issue c #xE0 24 1 #xC8)
  ;; one region of 64 KiB from 2000h crosses a 64 KiB boundary: said, and moved as one region
  (chk "3.1 a table larger than the transfer: Interrupt and Active" (bm c) 5)
  (r c 7) (bm-cmd c 8) (bm-clear c)
  ;; a smaller table: the device keeps the rest
  (put32 #x1000 #x2000) (put32 #x1004 #x80000100)
  (bm-cmd c 9)
  (issue c #xE0 25 1 #xC8)
  (chk "3.1 a smaller table: neither Interrupt nor Active; the device keeps DRQ and 256 bytes"
       (logior (ash (bm c) 24) (ash (r c 8) 16) (ata-dma-left c)) #x580100)
  (bm-cmd c 8)
  (put32 #x1000 #x3000)
  (bm-cmd c 9)
  (chk "a Start again with a new table: the rest moved, Interrupt" (logior (ash (bm c) 8) (r c 7)) #x450)
  (chk "the two regions hold sector 25's halves" (+ (bad-disk (+ +mem+ #x2000) (* 25 512) 256)
                                                    (bad-disk (+ +mem+ #x3000) (+ (* 25 512) 256) 256)) 0)
  (bm-cmd c 8) (bm-clear c)
  ;; another DMA engine through the device's data phase (a machine's own, as the PS2's SPEED)
  (issue c #xE0 27 1 #xC8)
  (chk "ATA-DMA-IN asked for 600 bytes of a 512-byte phase: 512 moved, the command complete"
       (logior (ash (ata-dma-in c (+ +mem+ #x6000) 600) 16) (st c)) #x2000150)
  (chk "the bytes are sector 27's" (bad-disk (+ +mem+ #x6000) (* 27 512) 512) 0)
  (chk "ATA-DMA-IN with no DMA phase: 0 moved" (ata-dma-in c (+ +mem+ #x6000) 16) 0)
  (bm-clear c)
  ;; a write from memory
  (dotimes (i 512) (mem-write 8 (+ +mem+ #x4000 i) (logand (+ (* i 5) 7) #xFF)))
  (put32 #x1000 #x4000) (put32 #x1004 #x80000200)
  (bm-cmd c 1)
  (issue c #xE0 40 1 #xCA)
  (chk "8.55 WRITE DMA LBA 40: Interrupt, not Active; Status 50h" (logior (ash (bm c) 8) (r c 7)) #x450)
  (bm-cmd c 0) (bm-clear c)
  (issue c #xE0 40 1 #x20)
  (r c 7) (pio-in c +scratch+ 256)
  (let ((bad 0))
    (declare (type u32 bad))
    (dotimes (i 512) (unless (= (mem-read 8 (+ +scratch+ i)) (logand (+ (* i 5) 7) #xFF)) (setq bad (+ bad 1))))
    (chk "sector 40 reads back as written" bad 0))
  ;; the wrong direction
  (bm-clear c)
  (bm-cmd c 9)
  (issue c #xE0 41 1 #xCA)
  (chk "2.1 Read or Write Control the device's opposite: nothing moves, Active kept"
       (logior (ash (bm c) 16) (ata-dma-left c)) #x10200)
  (bm-cmd c 8) (bm-cmd c 1)
  (chk "Start again the right way: moved" (logior (ash (bm c) 8) (r c 7)) #x450)
  (bm-cmd c 0) (bm-clear c)
  ;; a master abort: a region that runs past the memory
  (put32 #x1000 #xFF00) (put32 #x1004 #x80000200)
  (bm-cmd c 9)
  (issue c #xE0 26 1 #xC8)
  (chk "4.0 a region past the memory: Error, not Active, no Interrupt; 256 bytes moved, the device keeps DRQ"
       (logior (ash (bm c) 24) (ash (r c 8) 16) (ata-dma-left c)) #x2580100)
  (chk "the bytes before the end of memory moved" (bad-disk (+ +mem+ #xFF00) (* 26 512) 256) 0)
  (bm-cmd c 8) (bm-clear c))

(defun test-resets (c)
  (declare (type ata c))
  (w c 8 4)
  (chk "9.2 SRST set: BSY; a register read gives Status" (logior (ash (r c 8) 8) (r c 3)) #x8080)
  (w c 6 #x10)
  (chk "table 16: while busy the Device register reads Status; a write of it is dropped" (r c 6) #x80)
  (w c 8 0)
  (chk "9.2 SRST cleared: Device 0's signature, Status 50h, Device 0 selected"
       (logior (ash (regs4 c) 16) (ash (r c 8) 8) (r c 6)) #x010100005000)
  (w c 6 #x10)
  (chk "9.2 the drive: its signature, Status 00h" (logior (ash (regs4 c) 8) (r c 8)) #x010114EB00)
  (issue c #xF0 0 1 #xEC)
  (chk "8.15.5.2 IDENTIFY DEVICE to the drive: aborted, its signature"
       (logior (ash (r c 1) 40) (ash (r c 8) 32) (regs4 c)) #x0441010114EB)
  (r c 7)
  (w c 7 #x90)
  (chk "8.11 EXECUTE DEVICE DIAGNOSTIC: Device 0 selected, its interrupt, Error 01h, Status 50h"
       (logior (ash (r c 6) 24) (ash (ata-line c) 16) (ash (r c 1) 8) (r c 7)) #x00010150)
  (w c 6 #x10)
  (chk "8.11 the drive: Error 01h, Status 00h" (logior (ash (r c 1) 8) (r c 8)) #x0100))

;;; ---- the drive --------------------------------------------------------------------------------

(defun test-drive (c)
  (declare (type ata c))
  (w c 6 #x10)
  (chk "8.16 IDENTIFY PACKET DEVICE word 0: ATAPI, CD-ROM type, removable, DRQ in 50 us, 12 bytes"
       (id-word c #xA1 0) #x85C0)
  (chk "9.5 its end: Status 40h" (r c 8) #x40)
  (chk "8.16 words 49, 82: IORDY, bit 9, DMA; NOP, DEVICE RESET, PACKET, Power Management"
       (logior (ash (idw 49) 16) (idw 82)) #x0B004218)
  (chk "8.16 word 93: Device 1's result" (idw 93) #x6B00)
  (chk "8.16 word 125: 0" (idw 125) 0)
  (chk "8.16.53 the 512 bytes sum to 0" (id-sum) 0)
  ;; the unit attention of the reset
  (pkt c 0 #x100 0 0 0 0 0 0 0 0 0 0)
  (chk "[MMC5] 4.1.6.1 TEST UNIT READY after a reset: CHECK CONDITION, UNIT ATTENTION; 41h, 60h, reason 03h"
       (ending c) #x41600301)
  (pkt c 0 #x100 3 0 0 0 18 0 0 0 0 0)
  (chk "8.23 REQUEST SENSE: DRQ, data to the host (02h), 18 bytes, INTRQ" (drq-block c) #x4802001201)
  (pio-in c +scratch+ 9)
  (chk "REQUEST SENSE: 70h, the key 06h, 10 more bytes, ASC 29h"
       (logior (ash (be +scratch+ 3) 16) (ash (mem-read 8 (+ +scratch+ 7)) 8) (mem-read 8 (+ +scratch+ 12)))
       #x7000060A29)
  (chk "9.8 the end: 40h, reason 03h, INTRQ" (ending c) #x40000301)
  (pkt c 0 #x100 0 0 0 0 0 0 0 0 0 0)
  (chk "TEST UNIT READY: GOOD" (ending c) #x40000301)
  ;; INQUIRY: whole, then in DRQ blocks of 16 bytes with an odd last one
  (pkt c 0 #x100 #x12 0 0 0 36 0 0 0 0 0)
  (r c 7)
  (pio-in c +scratch+ 18)
  (chk "[MMC5] table 320 INQUIRY: 05h, removable, version 05h, format 2, 31 more bytes" (be +scratch+ 5) #x058005021F)
  (chk "INQUIRY: the vendor 'xspe'" (be (+ +scratch+ 8) 4) #x78737065)
  (r c 7)
  (pkt c 0 16 #x12 0 0 0 35 0 0 0 0 0)
  (chk "8.23.5.2 a limit of 16: a block of 16 bytes" (drq-block c) #x4802001001)
  (pio-in c +scratch+ 8)
  (chk "the next block of 16" (drq-block c) #x4802001001)
  (pio-in c +scratch+ 8)
  (chk "the last block: 3 bytes, odd" (drq-block c) #x4802000301)
  (chk "its first word: bytes 32 and 33 ('1' '.')" (ata-read c 0 2) #x2E31)
  (chk "its last word: byte 34 ('0') and a pad of 0" (ata-read c 0 2) #x0030)
  (chk "the end" (ending c) #x40000301)
  (pkt c 0 17 #x12 0 0 0 36 0 0 0 0 0)
  (chk "8.23.5.2 an odd limit (17) with more data: blocks of 16, an even count" (drq-block c) #x4802001001)
  (pio-in c +scratch+ 8)
  (chk "the next block of 16" (drq-block c) #x4802001001)
  (pio-in c +scratch+ 8)
  (chk "the last block: the 4 bytes left" (drq-block c) #x4802000401)
  (pio-in c +scratch+ 2)
  (chk "the end" (ending c) #x40000301)
  ;; READ CAPACITY, READ (10), READ (12)
  (pkt c 0 #x100 #x25 0 0 0 0 0 0 0 0 0)
  (r c 7) (pio-in c +scratch+ 4)
  (chk "6.19 READ CAPACITY: the last block 10, 2048 bytes" (be +scratch+ 8) #x0000000A00000800)
  (r c 7)
  (pkt c 0 #x800 #x28 0 0 0 0 2 0 0 2 0)
  (chk "6.15 READ (10) LBA 2, 2 blocks, a limit of 2048: a block of 2048" (drq-block c) #x4802080001)
  (pio-in c +scratch+ 1024)
  (chk "the second block" (drq-block c) #x4802080001)
  (pio-in c (+ +scratch+ 2048) 1024)
  (chk "the end" (ending c) #x40000301)
  (chk "blocks 2 and 3 of the ISO" (bad-iso +scratch+ (* 2 2048) 4096) 0)
  (pkt c 0 #xFFFF #xA8 0 0 0 0 10 0 0 0 1)
  (chk "8.23.4 READ (12) with the limit FFFFh: taken as FFFEh, the block's 2048 bytes" (drq-block c) #x4802080001)
  (pio-in c +scratch+ 1024)
  (r c 7)
  (chk "the ISO's last block: 1000 bytes, then zeros" (bad-iso +scratch+ (* 10 2048) 2048) 0)
  (pkt c 0 #x800 #x28 0 0 0 0 10 0 0 2 0)
  (chk "6.15.2.4 READ (10) past the disc: CHECK CONDITION, ILLEGAL REQUEST with ABRT (54h)" (ending c) #x41540301)
  (pkt c 0 #x100 3 0 0 0 18 0 0 0 0 0)
  (r c 7) (pio-in c +scratch+ 9) (r c 7)
  (chk "its sense: 05h, LOGICAL BLOCK ADDRESS OUT OF RANGE (21h)" (logior (ash (mem-read 8 (+ +scratch+ 2)) 8)
                                                                        (mem-read 8 (+ +scratch+ 12))) #x0521)
  (pkt c 0 0 #x25 0 0 0 0 0 0 0 0 0)
  (chk "8.16.46 a limit of 0 with data: aborted at the ATA level (04h)" (ending c) #x41040301)
  (pkt c 0 #x100 #x5A 0 #x2A 0 0 0 0 0 8 0)
  (chk "MODE SENSE (10), not described: ILLEGAL REQUEST (54h)" (ending c) #x41540301)
  (pkt c 0 #x100 3 0 0 0 18 0 0 0 0 0)
  (r c 7) (pio-in c +scratch+ 9) (r c 7)
  (chk "its sense: INVALID COMMAND OPERATION CODE (20h)" (mem-read 8 (+ +scratch+ 12)) #x20)
  ;; READ TOC
  (pkt c 0 #x100 #x43 0 0 0 0 0 0 0 #xFF 0)
  (r c 7) (pio-in c +scratch+ 10) (r c 7)
  (chk "[MMC5] table 482 TOC format 0: 0012h, tracks 1 to 1, track 1 at LBA 0" (be +scratch+ 8) #x0012010100140100)
  (chk "table 482: the lead-out (AAh) at LBA 11" (be (+ +scratch+ 8) 8) #x000000000014AA00)
  (chk "the lead-out's address" (be (+ +scratch+ 16) 4) 11)
  (pkt c 0 #x100 #x43 2 0 0 0 0 0 0 #xFF 0)
  (r c 7) (pio-in c +scratch+ 10) (r c 7)
  (chk "table 641 MSF: track 1 at 00:00:02:00, the lead-out at 00:00:02:0B"
       (logior (ash (be (+ +scratch+ 8) 4) 32) (be (+ +scratch+ 16) 4)) #x000002000000020B)
  (pkt c 0 #x100 #x43 0 0 0 0 0 #xAA 0 #xFF 0)
  (r c 7) (pio-in c +scratch+ 6) (r c 7)
  (chk "track AAh: the lead-out alone, 000Ah" (be +scratch+ 8) #x000A01010014AA00)
  (pkt c 0 #x100 #x43 0 1 0 0 0 0 0 #xFF 0)
  (r c 7) (pio-in c +scratch+ 6) (r c 7)
  (chk "table 487 format 1: 000Ah, sessions 1 to 1, track 1" (be +scratch+ 8) #x000A010100140100)
  (chk "table 487: track 1 at LBA 0" (be (+ +scratch+ 8) 4) 0)
  (pkt c 0 #x100 #x43 0 0 0 0 0 2 0 #xFF 0)
  (chk "table 477 track 2 (past the last): ILLEGAL REQUEST" (ending c) #x41540301)
  ;; GET CONFIGURATION, GET EVENT STATUS NOTIFICATION, READ DISC INFORMATION
  (pkt c 0 #x100 #x46 0 0 0 0 0 0 0 #xFF 0)
  (r c 7) (pio-in c +scratch+ 34) (r c 7)
  (chk "[MMC5] 6.6 GET CONFIGURATION: Data Length 64, the current profile DVD-ROM (0010h)" (be +scratch+ 8)
       #x0000004000000010)
  (chk "5.3.1 Profile List: persistent, current, 8 bytes; DVD-ROM, current" (be (+ +scratch+ 8) 8) #x0000030800100100)
  (chk "table 88 CD-ROM, not current; 5.3.2 Core: version 2, persistent, current, 8 bytes" (be (+ +scratch+ 16) 8)
       #x0008000000010B08)
  (chk "table 89 Core: ATAPI (2), DBE" (be (+ +scratch+ 24) 8) #x0000000201000000)
  (chk "table 92 Morphing: version 1, OCEvent; table 94 Removable Medium" (be (+ +scratch+ 32) 8) #x0002070402000000)
  (chk "table 94: a tray, Eject, no prevent jumper, Lock" (be (+ +scratch+ 40) 8) #x000303042D000000)
  (chk "table 99 Random Readable: current, 2048-byte blocks" (be (+ +scratch+ 48) 8) #x0010010800000800)
  (chk "table 99: blocking 16; table 106 DVD Read: version 1, current" (be (+ +scratch+ 56) 8) #x00100000001F0504)
  (pkt c 0 #x100 #x46 2 0 #x1F 0 0 0 0 #xFF 0)
  (r c 7) (pio-in c +scratch+ 8) (r c 7)
  (chk "table 268 RT 10b, feature 001Fh: the header and its descriptor alone" (be +scratch+ 8) #x0000000C00000010)
  (pkt c 0 #x100 #x46 1 0 #x11 0 0 0 0 #xFF 0)
  (r c 7) (pio-in c +scratch+ 8) (r c 7)
  (chk "RT 01b from 0011h: DVD Read alone" (be (+ +scratch+ 8) 4) #x001F0504)
  (pkt c 0 #x100 #x4A 1 0 0 #x10 0 0 0 8 0)
  (r c 7) (pio-in c +scratch+ 4) (r c 7)
  (chk "6.7 GET EVENT STATUS NOTIFICATION, the media class: NoChg, media present" (be +scratch+ 8) #x0006041000020000)
  (pkt c 0 #x100 #x4A 1 0 0 #x02 0 0 0 8 0)
  (r c 7) (pio-in c +scratch+ 2) (r c 7)
  (chk "table 276 the operational change class only: NEA, the media class supported" (be +scratch+ 4) #x00028010)
  (pkt c 0 #x100 #x4A 0 0 0 #x10 0 0 0 8 0)
  (chk "table 92 Polled 0 (ASYNC 0): ILLEGAL REQUEST" (ending c) #x41540301)
  (pkt c 0 #x100 #x51 0 0 0 0 0 0 0 34 0)
  (r c 7) (pio-in c +scratch+ 17) (r c 7)
  (chk "6.22 READ DISC INFORMATION: 32 bytes, complete, one session of track 1" (be +scratch+ 8) #x00200E0101010100)
  (chk "table 376: no lead-in or lead-out address" (be (+ +scratch+ 16) 8) 0)
  ;; the tray
  (pkt c 0 #x100 #x1E 0 0 0 1 0 0 0 0 0)
  (chk "6.14 PREVENT: GOOD" (ending c) #x40000301)
  (pkt c 0 #x100 #x1B 0 0 0 2 0 0 0 0 0)
  (chk "6.40 an eject while prevented: ILLEGAL REQUEST (MEDIUM REMOVAL PREVENTED)" (ending c) #x41540301)
  (pkt c 0 #x100 #x1E 0 0 0 0 0 0 0 0 0) (r c 7)
  (pkt c 0 #x100 #x1B 0 0 0 2 0 0 0 0 0)
  (chk "6.40 allowed, the eject: GOOD" (ending c) #x40000301)
  (pkt c 0 #x100 #x4A 1 0 0 #x10 0 0 0 8 0)
  (r c 7) (pio-in c +scratch+ 4) (r c 7)
  (chk "table 291 the tray open: Media Present, Door or Tray Open" (be +scratch+ 8) #x0006041000030000)
  (pkt c 0 #x100 #x51 0 0 0 0 0 0 0 34 0)
  (chk "READ DISC INFORMATION with the tray open: NOT READY" (ending c) #x41200301)
  (pkt c 0 #x100 0 0 0 0 0 0 0 0 0 0)
  (chk "TEST UNIT READY, the tray open: NOT READY (20h)" (ending c) #x41200301)
  (pkt c 0 #x100 3 0 0 0 18 0 0 0 0 0)
  (r c 7) (pio-in c +scratch+ 9) (r c 7)
  (chk "its sense: MEDIUM NOT PRESENT (3Ah), tray open (02h)" (logior (ash (mem-read 8 (+ +scratch+ 12)) 8)
                                                                     (mem-read 8 (+ +scratch+ 13))) #x3A02)
  (pkt c 0 #x100 #x12 0 0 0 36 0 0 0 0 0)
  (chk "INQUIRY with the tray open: data" (drq-block c) #x4802002401)
  (pio-in c +scratch+ 18) (r c 7)
  (pkt c 0 #x100 #x1B 0 0 0 3 0 0 0 0 0)
  (chk "6.40 the load: GOOD" (ending c) #x40000301)
  (pkt c 0 #x100 #x4A 1 0 0 #x10 0 0 0 8 0)
  (r c 7) (pio-in c +scratch+ 4) (r c 7)
  (chk "table 290 after the load: NewMedia" (be +scratch+ 8) #x0006041002020000)
  (pkt c 0 #x100 #x4A 1 0 0 #x10 0 0 0 8 0)
  (r c 7) (pio-in c +scratch+ 4) (r c 7)
  (chk "reported once: NoChg" (be +scratch+ 8) #x0006041000020000)
  (pkt c 0 #x100 0 0 0 0 0 0 0 0 0 0)
  (chk "TEST UNIT READY: GOOD" (ending c) #x40000301)
  (pkt c 0 #x100 #x1B 0 0 0 #x20 0 0 0 0 0)
  (chk "START STOP UNIT with a power condition: refused, INVALID FIELD IN CDB" (ending c) #x41540301)
  ;; DMA
  (put32 #x1000 #x5000) (put32 #x1004 #x80000800)
  (ata-bm-write c 4 #x1000 #xFFFFFFFF)
  (bm-cmd c 9)
  (pkt c 1 0 #x28 0 0 0 0 3 0 0 1 0)
  (chk "8.23 READ (10) by DMA: moved, the end (40h, 03h), Interrupt, not Active"
       (logior (ash (bm c) 32) (ending c)) #x440000301)
  (chk "the region holds block 3" (bad-iso (+ +mem+ #x5000) (* 3 2048) 2048) 0)
  (bm-cmd c 8) (bm-clear c)
  ;; a new disc
  (ata-set-drive c 1 *p1* *n1*)
  (pkt c 0 #x100 0 0 0 0 0 0 0 0 0 0)
  (chk "F.1 a new disc: UNIT ATTENTION" (ending c) #x41600301)
  (pkt c 0 #x100 0 0 0 0 0 0 0 0 0 0)
  (chk "4.1.6.1 the unit attention fails one packet only: TEST UNIT READY again, GOOD" (ending c) #x40000301)
  (pkt c 0 #x100 3 0 0 0 18 0 0 0 0 0)
  (r c 7) (pio-in c +scratch+ 9) (r c 7)
  (chk "REQUEST SENSE after a GOOD packet: NO SENSE"
       (logior (mem-read 8 (+ +scratch+ 2)) (mem-read 8 (+ +scratch+ 12))) 0)
  (ata-set-drive c 1 *p1* *n1*)
  (pkt c 0 #x100 0 0 0 0 0 0 0 0 0 0)
  (r c 7)
  (pkt c 0 #x100 3 0 0 0 18 0 0 0 0 0)
  (r c 7) (pio-in c +scratch+ 9) (r c 7)
  (chk "its sense: 28h (NOT READY TO READY CHANGE)" (mem-read 8 (+ +scratch+ 12)) #x28)
  ;; ATA commands of the drive
  (w c 1 2) (w c 7 #xA0)
  (chk "8.23.4 OVL: overlap not described, aborted" (logior (ash (r c 1) 8) (r c 7)) #x0441)
  (w c 7 #xC8)
  (chk "6.4.2 READ DMA, prohibited for the drive: aborted" (logior (ash (r c 1) 8) (r c 7)) #x0441)
  (w c 7 #x2F)
  (chk "a drive's command not described (2Fh): aborted" (logior (ash (r c 1) 8) (r c 7)) #x0441)
  (w c 7 #xE5)
  (chk "8.7 CHECK POWER MODE: FFh" (logior (ash (r c 7) 8) (r c 2)) #x40FF)
  (w c 1 0) (w c 7 #xA0)
  (chk "8.23.5.1 PACKET: DRQ, the packet expected (reason 01h), no interrupt"
       (logior (ash (r c 8) 16) (ash (r c 2) 8) (ata-line c)) #x480100)
  (w c 7 8)
  (chk "8.9 DEVICE RESET with DRQ set: the signature, DEV kept, Error 01h, Status 00h, no interrupt"
       (logior (ash (regs4 c) 32) (ash (r c 6) 24) (ash (r c 1) 16) (ash (r c 8) 8) (ata-line c)) #x010114EB10010000)
  (w c 7 #xE6)
  (r c 7)
  (w c 7 #xE5)
  (chk "6.11.1 SLEEP: the next command dropped" (r c 8) #x40)
  (w c 7 8)
  (chk "DEVICE RESET wakes the drive" (r c 8) 0))

(defun test-single ()
  (ata-set-disk *c2* 0 *p0* *n0*)
  (ata-reset *c2*)
  (t-init *c2* 16 4)
  (ata-reset *c2*)
  (chk "[ATA5] 6.2.1 a hardware reset restores the default translation: words 55, 56"
       (logior (ash (id-word *c2* #xEC 55) 16) (id-word *c2* #xEC 56)) #x0002003F)
  (w *c2* 2 #x33) (w *c2* 6 #xF0)
  (chk "9.16.1 Device 1 absent: Device 0 answers, Status 00h, Sector Count its, Device with DEV set"
       (logior (ash (r *c2* 7) 16) (ash (r *c2* 2) 8) (r *c2* 6)) #x0033F0)
  (w *c2* 7 #xEC)
  (chk "9.16.1 a command to Device 1 is dropped" (logior (ash (r *c2* 8) 8) (ata-line *c2*)) 0)
  (w *c2* 7 #x90)
  (chk "9.16.1 but EXECUTE DEVICE DIAGNOSTIC: Device 0 selected, its interrupt, Status 50h"
       (logior (ash (r *c2* 6) 16) (ash (ata-line *c2*) 8) (r *c2* 7)) #x000150)
  (ata-reset *c3*)
  (w *c3* 3 #x44)
  (chk "no device: every register reads 0, INTRQ down"
       (logior (r *c3* 1) (r *c3* 3) (r *c3* 7) (r *c3* 8) (ata-read *c3* 0 2) (ata-line *c3*)) 0))

(define-entry main "main" ()
  (host-wmem-reserve 40)
  (setq *p0* (stage-alloc 4096) *p1* (stage-alloc 4096))
  (let ((n0 (host-arg 0 *p0* 4096)) (n1 (host-arg 1 *p1* 4096)))
    (if (or (< n0 0) (< n1 0))
        (host-write-string "FAIL the test needs two arguments: the disk image and the ISO")
        (progn
          (setq *n0* (logand n0 #xFFFFFFFF) *n1* (logand n1 #xFFFFFFFF))
          (ata-set-memory *c* +mem+ #xFFFF #x10000)
          (chk "the disk's image opens" (ata-set-disk *c* 0 *p0* *n0*) 1)
          (chk "the drive's disc opens" (ata-set-drive *c* 1 *p1* *n1*) 1)
          (ata-set-overlay *c* 0 #x4000000000)
          (ata-reset *c*)
          (test-reset *c*)
          (test-identify *c*)
          (test-pio *c*)
          (test-errors *c*)
          (test-dma *c*)
          (test-resets *c*)
          (test-drive *c*)
          (test-single)
          (chk "commands refused as not described" (ata-unknown *c*) 4)
          (host-write-string "failures: ") (host-write-udec *fails*))))
  (host-newline))

;; evaluated (ctil --eval, ECL): the images as reference host files, named by the test's arguments
(defun ref-setup ()
  (let ((disk (make-array 65536 :element-type '(unsigned-byte 8)))
        (iso (make-array +iso-bytes+ :element-type '(unsigned-byte 8))))
    (dotimes (i 65536) (setf (aref disk i) (pat i)))
    (dotimes (i +iso-bytes+) (setf (aref iso i) (pat i)))
    (ref-host-file-put "ata-disk.img" disk)
    (ref-host-file-put "ata-dvd.iso" iso)
    (setq *ref-host-args* (list "ata-disk.img" "ata-dvd.iso"))))

#-ctil (progn (ref-setup) (main))
