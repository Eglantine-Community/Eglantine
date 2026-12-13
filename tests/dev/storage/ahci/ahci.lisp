;;;; ahci.lisp - tests of the AHCI HBA's description: its configuration space, registers, commands, FISes, errors.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; An HBA of the test's own, an ATAPI drive on port 0 and an ATA disk on
;;;; port 1, its memory at flat 200000h (bus addresses 0-FFFFFh); each
;;;; value from the specifications the files cite, the section in the label:
;;;;  - the configuration space: IDs, class, BAR5's size, MSI ([AHCI131] 2.1);
;;;;  - the HBA's and the ports' registers at reset, the signatures (3.1, 3.3);
;;;;  - IDENTIFY PACKET DEVICE by PIO: the PIO Setup FIS, PxIS.PSS, PRDBC;
;;;;  - a unit attention: a task file error, the port stopped until ST is
;;;;    cleared (6.2.2);
;;;;  - REQUEST SENSE by PIO, READ (10) by DMA (PxIS.DPS) and by PIO in DRQ
;;;;    blocks of the byte count limit, a PRDT too small (PxIS.OFS);
;;;;  - the disk: READ DMA EXT, WRITE DMA and back, IDENTIFY DEVICE;
;;;;  - the software reset by two Device Control FISes (10.4.1), COMRESET
;;;;    (10.4.2), GHC.HR (10.4.3); a command list outside memory (PxIS.HBFS);
;;;;  - interrupts: IS, GHC.IE, INTA#, MSI's message.
;;;; The images (a 64 KiB disk, an ISO of 21480 bytes) hold PAT's bytes;
;;;; evaluated, they are reference host files, and lowered the test's two
;;;; arguments name them (tests.cmake writes them).

(in-package :dev.storage.ahci)

(declaim (type ahci *h*) (type u32 *fails* *p0* *p1* *n0* *n1*))
(defparameter *h* (make-ahci))
(defparameter *fails* 0)
(defparameter *p0* 0)
(defparameter *p1* 0)
(defparameter *n0* 0)
(defparameter *n1* 0)

(defconstant +mem+ #x200000)              ; the test's memory: bus address 0 here
(defconstant +iso-bytes+ 21480)
;; bus addresses: each port's command list, received FISes, command table; the data
(defconstant +clb0+ #x1000)
(defconstant +fb0+ #x1400)
(defconstant +ct0+ #x2000)
(defconstant +clb1+ #x3000)
(defconstant +fb1+ #x3400)
(defconstant +ct1+ #x4000)
(defconstant +buf+ #x10000)

(defun pat (o)
  "the images' byte at offset O: A-Z, a-z, 0-9, again and again"
  (declare (type u64 o))
  (let ((k (mod o 62)))
    (declare (type u64 k))
    (cond ((< k 26) (+ 65 k)) ((< k 52) (+ 97 (- k 26))) (t (+ 48 (- k 52))))))

(defun chk (what got want)
  (declare (type u64 got want))
  (host-write-string (if (= got want) "ok " "FAIL ")) (host-write-string what) (host-write-string ": ")
  (host-write-hex got 2)
  (unless (= got want)
    (host-write-string " want ") (host-write-hex want 2)
    (setq *fails* (+ *fails* 1)))
  (host-newline))

;;; ---- helpers ----------------------------------------------------------------------------------

(defun m32 (a) (declare (type u32 a)) (mem-read 32 (+ +mem+ a) :le))
(defun m8 (a) (declare (type u32 a)) (mem-read 8 (+ +mem+ a)))
(defun put32 (a v) (declare (type u32 a v)) (mem-write 32 (+ +mem+ a) v :le))
(defun mput8 (a v) (declare (type u32 a v)) (mem-write 8 (+ +mem+ a) v))
(defun rg (off) (declare (type u32 off)) (ahci-read *h* off))
(defun wg (off v) (declare (type u32 off v)) (ahci-write *h* off v #xFFFFFFFF))
(defun pr (p r) (declare (type u32 p r)) (ahci-read *h* (+ #x100 (* p #x80) r)))
(defun pw (p r v) (declare (type u32 p r v)) (ahci-write *h* (+ #x100 (* p #x80) r) v #xFFFFFFFF))

(defun header (clb slot flags prdtl ctba)
  "command header SLOT of the list at CLB: DW0's FLAGS (CFL, A, W, R, C) and PRDTL, PRDBC 0, CTBA"
  (declare (type u32 clb slot flags prdtl ctba))
  (let ((a (+ clb (* 32 slot))))
    (declare (type u32 a))
    (put32 a (logior flags (ash prdtl 16))) (put32 (+ a 4) #xDEAD) (put32 (+ a 8) ctba) (put32 (+ a 12) 0)))

(defun h2d (ct cmd feat lba count dev)
  "an H2D Register FIS with C set at the table CT: the command, Features, a 48-bit LBA, Count, Device"
  (declare (type u32 ct cmd feat count dev) (type u64 lba))
  (put32 ct (logior #x8027 (ash cmd 16) (ash (logand feat #xFF) 24)))
  (put32 (+ ct 4) (logior (logand lba #xFFFFFF) (ash dev 24)))
  (put32 (+ ct 8) (logior (logand (ash lba -24) #xFFFFFF) (ash (ash feat -8) 24)))
  (put32 (+ ct 12) (logand count #xFFFF)))

(defun control (ct ctl)
  "a Device Control FIS (C clear) at the table CT with Control CTL"
  (declare (type u32 ct ctl))
  (put32 ct #x27) (put32 (+ ct 4) 0) (put32 (+ ct 8) 0) (put32 (+ ct 12) (ash ctl 24)))

(defun acmd (ct b0 b1 b2 b3 b4 b5 b6 b7 b8 b9)
  "ACMD at the table CT: the packet B0-B9, two 0 bytes"
  (declare (type u32 ct b0 b1 b2 b3 b4 b5 b6 b7 b8 b9))
  (put32 (+ ct #x40) (logior b0 (ash b1 8) (ash b2 16) (ash b3 24)))
  (put32 (+ ct #x44) (logior b4 (ash b5 8) (ash b6 16) (ash b7 24)))
  (put32 (+ ct #x48) (logior b8 (ash b9 8))))

(defun prd (ct i dba n ibit)
  "PRD I of the table CT: N bytes at DBA, its I bit IBIT"
  (declare (type u32 ct i dba n ibit))
  (let ((e (+ ct #x80 (* 16 i))))
    (declare (type u32 e))
    (put32 e dba) (put32 (+ e 4) 0) (put32 (+ e 8) 0) (put32 (+ e 12) (logior (- n 1) (ash ibit 31)))))

(defun bad-iso (a off n)
  (declare (type u32 a n) (type u64 off))
  (let ((bad 0))
    (declare (type u32 bad))
    (dotimes (i n) (unless (= (m8 (+ a i)) (if (< (+ off i) +iso-bytes+) (pat (+ off i)) 0)) (setq bad (+ bad 1))))
    bad))

(defun bad-disk (a off n)
  (declare (type u32 a n) (type u64 off))
  (let ((bad 0))
    (declare (type u32 bad))
    (dotimes (i n) (unless (= (m8 (+ a i)) (pat (+ off i))) (setq bad (+ bad 1))))
    bad))

(defun ack (p)
  "PxIS and IS cleared"
  (declare (type u32 p))
  (pw p #x10 #xFFFFFFFF) (wg 8 #xFFFFFFFF))

(defun run (p slot)
  "PxCI's bit SLOT set -> PxIS, PxCI's bit as bit 32"
  (declare (type u32 p slot))
  (pw p #x38 (ash 1 slot))
  (logior (pr p #x10) (ash (logand (ash (pr p #x38) (- slot)) 1) 32)))

(defun packet (slot bcl dma b0 b1 b2 b3 b4 b5 b6 b7 b8 b9)
  "a PACKET command on port 0, slot SLOT: the byte count limit BCL, by DMA with DMA 1, the packet B0-B9"
  (declare (type u32 slot bcl dma b0 b1 b2 b3 b4 b5 b6 b7 b8 b9))
  (header +clb0+ slot #x25 1 +ct0+)
  (h2d +ct0+ #xA0 dma (ash bcl 8) 0 0)
  (acmd +ct0+ b0 b1 b2 b3 b4 b5 b6 b7 b8 b9))

;;; ---- the tests ----------------------------------------------------------------------------------

(defun test-config ()
  (chk "2.1.1 the IDs: 8086h, 2922h" (ahci-cfg-read *h* 0) #x29228086)
  (chk "2.1.6 revision 02h, class 01 06 01" (ahci-cfg-read *h* 8) #x01060102)
  (chk "STS: Capabilities List; CMD 0" (ahci-cfg-read *h* 4) #x00100000)
  (chk "34h: the capabilities at 80h; 3Ch: INTA#" (logior (ash (ahci-cfg-read *h* #x34) 16) (ahci-cfg-read *h* #x3C))
       #x800100)
  (ahci-cfg-write *h* #x24 #xFFFFFFFF #xFFFFFFFF)
  (chk "2.1.11 ABAR: 4 KiB of memory" (ahci-cfg-read *h* #x24) #xFFFFF000)
  (ahci-cfg-write *h* #x20 #xFFFFFFFF #xFFFFFFFF)
  (chk "BAR4 (the Index-Data Pair) not described: 0" (ahci-cfg-read *h* #x20) 0)
  (ahci-cfg-write *h* #x24 #xFEBF1000 #xFFFFFFFF)
  (chk "ABAR, memory space off: 0" (ahci-abar *h*) 0)
  (chk "the ABAR with memory space off reads FFFFFFFFh" (rg 0) #xFFFFFFFF)
  (ahci-cfg-write *h* 4 6 #xFFFF)
  (chk "ABAR, memory space on" (ahci-abar *h*) #xFEBF1000)
  (chk "MSI at 80h: one vector, 64-bit, per-vector masking, the last" (ahci-cfg-read *h* #x80) #x01800005))

(defun test-regs ()
  (chk "3.1.1 CAP: S64A, Gen 1, SAM, PMD, 32 slots, 6 ports" (rg 0) #x8004DF05)
  (chk "3.1.2 GHC: AE (SAM)" (rg 4) #x80000000)
  (wg 4 0)
  (chk "3.1.2 AE stays set" (rg 4) #x80000000)
  (chk "3.1.4 PI: 6 ports" (rg #xC) #x3F)
  (chk "3.1.5.6 VS 1.3.1" (rg #x10) #x00010301)
  (chk "3.3.9 port 0: the PACKET signature" (pr 0 #x24) #xEB140101)
  (chk "3.3.9 port 1: the disk's" (pr 1 #x24) #x00000101)
  (chk "3.3.10 port 0: a Gen 1 link, active" (pr 0 #x28) #x113)
  (chk "3.3.8 port 0's TFD: the drive's Error 01h, Status 00h" (pr 0 #x20) #x100)
  (chk "3.3.8 port 1's TFD: Error 01h, Status 50h" (pr 1 #x20) #x150)
  (chk "port 2: no device: SIG FFFFFFFFh, SSTS 0, TFD 7Fh"
       (logior (ash (pr 2 #x24) 32) (ash (pr 2 #x28) 16) (pr 2 #x20)) #xFFFFFFFF0000007F)
  (chk "3.3.7 PxCMD: SUD and POD" (pr 0 #x18) 6)
  (pw 0 #x30 #xFFFFFFFF)
  (chk "3.3.12 PxSERR cleared, PxIS 0" (logior (pr 0 #x30) (pr 0 #x10)) 0)
  (pw 0 0 (+ +clb0+ #x3FF)) (pw 0 8 (+ +fb0+ #xFF))
  (chk "3.3.1 PxCLB 1 KiB aligned, 3.3.3 PxFB 256 bytes" (logior (ash (pr 0 0) 16) (pr 0 8)) (logior (ash +clb0+ 16) +fb0+))
  (pw 0 #x14 #xFFFFFFFF)
  (chk "3.3.6 PxIE's writable bits" (pr 0 #x14) #xFDC000FF)
  (pw 0 #x18 #x11)
  (chk "3.3.7 FRE and ST set: FR, CR" (pr 0 #x18) #xC017)
  (pw 1 0 +clb1+) (pw 1 8 +fb1+) (pw 1 #x14 #xFFFFFFFF) (pw 1 #x30 #xFFFFFFFF) (pw 1 #x18 #x11)
  (wg 8 #xFFFFFFFF)
  (wg 4 2))

(defun test-identify ()
  (header +clb0+ 0 #x05 1 +ct0+)
  (h2d +ct0+ #xA1 0 0 0 0)
  (prd +ct0+ 0 +buf+ 512 0)
  (chk "5.3.6 IDENTIFY PACKET DEVICE by PIO: PxIS.PSS and DHRS (QEMU's end FIS), PxCI clear" (run 0 0) 3)
  (chk "the data's word 0: ATAPI, CD-ROM, removable, 12-byte packets" (logand (m32 +buf+) #xFFFF) #x85C0)
  (chk "4.2.2 PRDBC: 512" (m32 (+ +clb0+ 4)) 512)
  (chk "the PIO Setup FIS: 5Fh, I and D, Status 48h (DRQ)" (m32 (+ +fb0+ #x20)) #x0048605F)
  (chk "its E_Status 40h, its transfer count 512" (logior (ash (m8 (+ +fb0+ #x2F)) 16) (m32 (+ +fb0+ #x30))) #x400200)
  (chk "3.3.8 PxTFD from E_Status: 40h" (pr 0 #x20) #x40)
  (chk "3.1.3 IS: port 0" (rg 8) 1)
  (chk "10.7 INTA#: up" (ahci-line *h*) 1)
  (chk "STS.IS" (ash (ahci-cfg-read *h* 4) -16) #x18)
  (ack 0)
  (chk "PxIS and IS cleared: INTA# down" (logior (rg 8) (ahci-line *h*)) 0))

(defun test-packets ()
  ;; the power-on unit attention
  (packet 3 0 0 0 0 0 0 0 0 0 0 0 0)
  (chk "6.2.2 TEST UNIT READY: CHECK CONDITION, a task file error, PxCI's bit kept" (run 0 3) #x140000001)
  (chk "the D2H FIS: 34h, I, Status 41h, Error 60h (UNIT ATTENTION)" (m32 (+ +fb0+ #x40)) #x60414034)
  (chk "PxTFD 6041h; CR clear, FR, CCS 3" (logior (ash (pr 0 #x20) 16) (pr 0 #x18)) #x60414317)
  (packet 4 0 0 0 0 0 0 0 0 0 0 0 0)
  (pw 0 #x38 #x10)
  (chk "6.2.2 the port stopped: slot 4 waits" (pr 0 #x38) #x18)
  (pw 0 #x18 #x10)
  (chk "3.3.14 ST cleared: PxCI 0, CCS 0" (logior (ash (pr 0 #x38) 16) (pr 0 #x18)) #x4016)
  (pw 0 #x18 #x11)
  (ack 0)
  (chk "the TEST UNIT READY again: GOOD" (run 0 4) 1)
  ;; REQUEST SENSE by PIO
  (packet 0 18 0 3 0 0 0 18 0 0 0 0 0)
  (prd +ct0+ 0 +buf+ 18 0)
  (ack 0)
  (chk "REQUEST SENSE by PIO: PSS and DHRS" (run 0 0) 3)
  (chk "the sense: 70h, NO SENSE" (logior (ash (m8 +buf+) 8) (m8 (+ +buf+ 2))) #x7000)
  (chk "PRDBC 18" (m32 (+ +clb0+ 4)) 18)
  ;; READ (10) by DMA: two PRDs, the second with I
  (packet 1 0 1 #x28 0 0 0 0 3 0 0 2 0)
  (header +clb0+ 1 #x25 2 +ct0+)
  (prd +ct0+ 0 +buf+ 2048 0)
  (prd +ct0+ 1 (+ +buf+ #x1000) 2048 1)
  (ack 0)
  (chk "READ (10) 2 blocks by DMA: DPS and DHRS" (run 0 1) #x21)
  (chk "the first region: block 3" (bad-iso +buf+ (* 3 2048) 2048) 0)
  (chk "the second: block 4" (bad-iso (+ +buf+ #x1000) (* 4 2048) 2048) 0)
  (chk "PRDBC 4096" (m32 (+ +clb0+ 36)) 4096)
  (chk "the D2H FIS: Status 40h, Count 03h (I/O, C/D)"
       (logior (ash (m32 (+ +fb0+ #x40)) 8) (m8 (+ +fb0+ #x4C))) #x0040403403)
  ;; READ (10) by PIO in DRQ blocks of 2048, the last block partial
  (packet 2 2048 0 #x28 0 0 0 0 9 0 0 2 0)
  (header +clb0+ 2 #x25 1 +ct0+)
  (prd +ct0+ 0 +buf+ 4096 0)
  (ack 0)
  (chk "READ (10) blocks 9 and 10 by PIO (10 is past the image's 1000 bytes): PSS, DHRS" (run 0 2) 3)
  (chk "the data: the image's, zeros past its end" (bad-iso +buf+ (* 9 2048) 4096) 0)
  (chk "the last PIO Setup FIS: 2048 bytes" (logand (m32 (+ +fb0+ #x30)) #xFFFF) 2048)
  ;; a PRDT too small
  (packet 2 0 1 #x28 0 0 0 0 0 0 0 1 0)
  (prd +ct0+ 0 +buf+ 1024 0)
  (ack 0)
  (chk "3.3.5 a PRDT of 1024 bytes for 2048: OFS, DHRS, done" (run 0 2) #x1000001)
  (chk "PRDBC 1024" (m32 (+ +clb0+ 68)) 1024)
  (chk "READ CAPACITY after it: the device is ready again"
       (progn (packet 2 0 1 #x25 0 0 0 0 0 0 0 0 0) (prd +ct0+ 0 +buf+ 8 0) (ack 0) (run 0 2)) 1)
  (chk "its last block: 10" (logior (ash (m8 (+ +buf+ 2)) 8) (m8 (+ +buf+ 3))) 10))

(defun test-disk ()
  (header +clb1+ 0 #x05 2 +ct1+)
  (h2d +ct1+ #x25 0 5 2 #x40)
  (prd +ct1+ 0 +buf+ 512 0)
  (prd +ct1+ 1 (+ +buf+ #x800) 512 0)
  (ack 1)
  (chk "READ DMA EXT LBA 5, 2 sectors: DHRS" (run 1 0) 1)
  (chk "the sectors" (+ (bad-disk +buf+ (* 5 512) 512) (bad-disk (+ +buf+ #x800) (* 6 512) 512)) 0)
  (chk "PxTFD 50h" (pr 1 #x20) #x50)
  (dotimes (i 512) (mput8 (+ +buf+ #x2000 i) (logand (* i 7) #xFF)))
  (header +clb1+ 1 #x45 1 +ct1+)
  (h2d +ct1+ #xCA 0 9 1 #x40)
  (prd +ct1+ 0 (+ +buf+ #x2000) 512 0)
  (ack 1)
  (chk "WRITE DMA LBA 9 (W): DHRS" (run 1 1) 1)
  (header +clb1+ 1 #x05 1 +ct1+)
  (h2d +ct1+ #xC8 0 9 1 #x40)
  (prd +ct1+ 0 (+ +buf+ #x3000) 512 0)
  (ack 1)
  (run 1 1)
  (let ((bad 0))
    (declare (type u32 bad))
    (dotimes (i 512) (unless (= (m8 (+ +buf+ #x3000 i)) (logand (* i 7) #xFF)) (setq bad (+ bad 1))))
    (chk "READ DMA LBA 9: what was written" bad 0))
  (header +clb1+ 2 #x05 1 +ct1+)
  (h2d +ct1+ #xEC 0 0 0 0)
  (prd +ct1+ 0 +buf+ 512 0)
  (ack 1)
  (chk "IDENTIFY DEVICE by PIO: PSS and DHRS" (run 1 2) 3)
  (chk "its E_Status 50h" (m8 (+ +fb1+ #x2F)) #x50)
  (chk "its words 61:60: 128 sectors" (m32 (+ +buf+ 120)) 128))

(defun test-resets ()
  ;; the software reset
  (header +clb0+ 5 #x505 0 +ct0+)
  (control +ct0+ 4)
  (ack 0)
  (chk "10.4.1 SRST set, the header's R and C: done at once, no interrupt" (run 0 5) 0)
  (chk "PxTFD: BSY cleared by C" (logand (pr 0 #x20) #x80) 0)
  (header +clb0+ 5 #x05 0 +ct0+)
  (control +ct0+ 0)
  (put32 (+ +fb0+ #x40) 0)
  (chk "SRST cleared: the D2H FIS, no I bit" (run 0 5) 0)
  (chk "its signature: Count, LBA Low 01h, Mid 14h, High EBh"
       (logior (ash (m32 (+ +fb0+ #x44)) 8) (m8 (+ +fb0+ #x4C))) #xEB140101)
  (chk "PxSIG" (pr 0 #x24) #xEB140101)
  ;; COMRESET
  (pw 0 #x18 #x10)
  (pw 0 #x2C 1)
  (chk "10.4.2 DET 1: PxTFD 7Fh, PxSSTS 0" (logior (ash (pr 0 #x20) 16) (pr 0 #x28)) #x7F0000)
  (pw 0 #x2C 0)
  (chk "DET 0: PxSSTS 113h, PxSERR's DIAG.X and DIAG.N, PxIS.PCS and PRCS"
       (logior (ash (pr 0 #x28) 32) (pr 0 #x30) (pr 0 #x10)) #x11304410040)
  (pw 0 #x30 #xFFFFFFFF)
  (chk "PxSERR cleared: PCS and PRCS clear" (pr 0 #x10) 0)
  (pw 0 #x18 #x11)
  ;; GHC.HR
  (wg 4 1)
  (chk "10.4.3 GHC.HR: HR reads 0, IE cleared" (rg 4) #x80000000)
  (chk "PxCMD at reset, PxCLB kept" (logior (ash (pr 0 0) 16) (pr 0 #x18)) (logior (ash +clb0+ 16) 6))
  ;; a command list outside memory
  (pw 0 #x30 #xFFFFFFFF)
  (pw 0 0 #x7FFFFC00) (pw 0 #x14 #xFFFFFFFF) (pw 0 #x18 #x11)
  (ack 0)
  (chk "6.1 a command list outside memory: HBFS, PxCI kept" (run 0 0) #x120000000)
  (chk "STS: Received Master-Abort" (logand (ash (ahci-cfg-read *h* 4) -16) #x2000) #x2000)
  (ahci-cfg-write *h* 4 #x20000000 #xFFFF0000)
  (pw 0 #x18 #x10) (pw 0 0 +clb0+) (pw 0 #x18 #x11))

(defun test-msi ()
  (ahci-cfg-write *h* #x84 #xFEE00000 #xFFFFFFFF)
  (ahci-cfg-write *h* #x8C #x41 #xFFFFFFFF)
  (ahci-cfg-write *h* #x80 #x10000 #x10000)
  (wg 4 2)
  (pci-msg-reset)
  (packet 0 0 0 0 0 0 0 0 0 0 0 0 0)
  (ack 0)
  (run 0 0)
  (chk "10.7 MSI: one message" (pci-msg-count) 1)
  (chk "its address FEE00000h, data 41h, from 00:1F.2"
       (logior (ash (pci-msg-address 0) 24) (ash (pci-msg-data 0) 16) (pci-msg-source 0)) #xFEE000004100FA)
  (chk "INTA# stays down" (ahci-line *h*) 0))

(define-entry main "main" ()
  (host-wmem-reserve 40)
  (setq *p0* (stage-alloc 4096) *p1* (stage-alloc 4096))
  (let ((n0 (host-arg 0 *p0* 4096)) (n1 (host-arg 1 *p1* 4096)))
    (if (or (< n0 0) (< n1 0))
        (host-write-string "FAIL the test needs two arguments: the disk image and the ISO")
        (progn
          (setq *n0* (logand n0 #xFFFFFFFF) *n1* (logand n1 #xFFFFFFFF))
          (ahci-set-memory *h* +mem+ #xFFFFF #x100000)
          (ahci-set-source *h* #xFA)
          (chk "the drive's disc opens" (ahci-set-drive *h* 0 *p1* *n1*) 1)
          (chk "the disk's image opens" (ahci-set-disk *h* 1 *p0* *n0*) 1)
          (ahci-set-overlay *h* 1 #x4000000000)
          (ahci-reset *h*)
          (test-config)
          (test-regs)
          (test-identify)
          (test-packets)
          (test-disk)
          (test-resets)
          (test-msi)
          (host-write-string "commands: ") (host-write-udec (ahci-commands *h*)) (host-newline)
          (host-write-string "failures: ") (host-write-udec *fails*))))
  (host-newline))

;; evaluated (ctil --eval, ECL): the images as reference host files, named by the test's arguments
(defun ref-setup ()
  (let ((disk (make-array 65536 :element-type '(unsigned-byte 8)))
        (iso (make-array +iso-bytes+ :element-type '(unsigned-byte 8))))
    (dotimes (i 65536) (setf (aref disk i) (pat i)))
    (dotimes (i +iso-bytes+) (setf (aref iso i) (pat i)))
    (ref-host-file-put "ahci-disk.img" disk)
    (ref-host-file-put "ahci-dvd.iso" iso)
    (setq *ref-host-args* (list "ahci-disk.img" "ahci-dvd.iso"))))

#-ctil (progn (ref-setup) (main))
