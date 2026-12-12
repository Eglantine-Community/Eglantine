;;;; loader.lisp - Amstrad CPC .sna (MV - SNA) snapshot, raw binary and ROM loader.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.cpc)

(defun cpc-sna-magic-p (src n)
  (declare (type u32 src n))
  (if (and (>= n (+ 256 #x10000))
           (= (mem-read 8 (+ src 0)) #x4D)  ; M
           (= (mem-read 8 (+ src 1)) #x56)  ; V
           (= (mem-read 8 (+ src 2)) #x20)  ; ' '
           (= (mem-read 8 (+ src 3)) #x2D)  ; -
           (= (mem-read 8 (+ src 4)) #x20)  ; ' '
           (= (mem-read 8 (+ src 5)) #x53)  ; S
           (= (mem-read 8 (+ src 6)) #x4E)  ; N
           (= (mem-read 8 (+ src 7)) #x41)) ; A
      1
      0))

(defun cpc-load-bytes (src n)
  "load CPCEMU .sna snapshot or raw Z80 binary (mapped at 4000h) from guest buffer SRC"
  (declare (type u32 src n))
  (if (= n 0)
      (progn (say 0 "cpc: empty image") 1)
      (if (= (cpc-sna-magic-p src n) 1)
          (progn
            (cpc-power-on 1)
            (let* ((cpu *cpu*)
                   (mem-kb (logior (mem-read 8 (+ src #x6B))
                                   (ash (mem-read 8 (+ src #x6C)) 8)))
                   (ram-bytes (min #x20000 (min (- n 256) (* (if (= mem-kb 0) 64 mem-kb) 1024)))))
              (declare (type z80 cpu) (type u32 mem-kb ram-bytes))
              ;; Restore RAM dump starting at offset 256
              (dotimes (i ram-bytes)
                (mem-write 8 (+ +ram+ i) (mem-read 8 (+ src 256 i))))
              ;; Restore Z80 registers from CPCEMU SNA header (11h..2Ah)
              (setf (z80-f cpu) (mem-read 8 (+ src #x11))
                    (z80-a cpu) (mem-read 8 (+ src #x12))
                    (z80-c cpu) (mem-read 8 (+ src #x13))
                    (z80-b cpu) (mem-read 8 (+ src #x14))
                    (z80-e cpu) (mem-read 8 (+ src #x15))
                    (z80-d cpu) (mem-read 8 (+ src #x16))
                    (z80-l cpu) (mem-read 8 (+ src #x17))
                    (z80-h cpu) (mem-read 8 (+ src #x18))
                    (z80-r cpu) (mem-read 8 (+ src #x19))
                    (z80-i cpu) (mem-read 8 (+ src #x1A))
                    (z80-iff1 cpu) (logand (mem-read 8 (+ src #x1B)) 1)
                    (z80-iff2 cpu) (logand (mem-read 8 (+ src #x1C)) 1)
                    (z80-ix cpu) (logior (mem-read 8 (+ src #x1D)) (ash (mem-read 8 (+ src #x1E)) 8))
                    (z80-iy cpu) (logior (mem-read 8 (+ src #x1F)) (ash (mem-read 8 (+ src #x20)) 8))
                    (z80-sp cpu) (logior (mem-read 8 (+ src #x21)) (ash (mem-read 8 (+ src #x22)) 8))
                    (z80-pc cpu) (logior (mem-read 8 (+ src #x23)) (ash (mem-read 8 (+ src #x24)) 8))
                    (z80-im cpu) (logand (mem-read 8 (+ src #x25)) 3))
              ;; Gate Array pen, 17 inks (2Fh..3Fh), multi-config (40h), RAM config (41h)
              (setq *ga-pen* (min 16 (logand (mem-read 8 (+ src #x2E)) #x1F)))
              (dotimes (i 17)
                (setf (aref *ga-ink* i) (logand (mem-read 8 (+ src #x2F i)) #x1F)))
              (setq *ga-rmr* (logand (mem-read 8 (+ src #x40)) #x0F)
                    *ga-mmr* (logand (mem-read 8 (+ src #x41)) #x3F))
              ;; MC6845 CRTC registers (43h..54h) & selected index (42h)
              (dotimes (r 18)
                (crtc-write-addr r)
                (crtc-write-data (mem-read 8 (+ src #x43 r))))
              (crtc-write-addr (mem-read 8 (+ src #x42)))
              (setq *crtc-ma* (crtc-start-addr))
              ;; Upper ROM select (55h) & AY-3-8912 registers (5Bh..6Ah)
              (setq *cpc-urom-sel* (mem-read 8 (+ src #x55)))
              (dotimes (r 16)
                (ay-write-addr r)
                (ay-write-data (mem-read 8 (+ src #x5B r))))
              (ay-write-addr (mem-read 8 (+ src #x5A)))
              (setq *sna-loaded* 1))
            0)
          ;; Raw Z80 binary: load into RAM at 4000h with default IM1 vector at 0038h
          (let ((len (min #x8000 n)))
            (declare (type u32 len))
            (cpc-power-on 1)
            (dotimes (i len)
              (mem-write 8 (+ +ram+ #x4000 i) (mem-read 8 (+ src i))))
            ;; Default IM1 handler at 0038h: EI; RET
            (mem-write 8 (+ +ram+ #x0038) #xFB)
            (mem-write 8 (+ +ram+ #x0039) #xC9)
            (setq *ga-rmr* #x0D ; Mode 1, Lower & Upper ROMs disabled (pure RAM)
                  *bin-entry* #x4000
                  *sna-loaded* 0)
            (setf (z80-pc *cpu*) #x4000
                  (z80-sp *cpu*) #xBFF0
                  (z80-im *cpu*) 1)
            0))))

(defun cpc-load (arg)
  (declare (type u32 arg))
  (let ((buf (stage-alloc (+ 256 #x20000))))
    (declare (type u32 buf))
    (arg-file-load (size arg buf 1 (+ 256 #x20000)) "run" "Amstrad CPC image (.sna or binary)"
      (cpc-load-bytes buf size))))

(defun lrom-load (arg)
  (declare (type u32 arg))
  (arg-file-load (size arg +lrom+ 1 #x4000) "run" "Amstrad CPC lower ROM"
    (setq *lrom-size* size)
    0))

(defun urom-load (arg)
  (declare (type u32 arg))
  (arg-file-load (size arg +urom+ 1 #x4000) "run" "Amstrad CPC upper ROM"
    (setq *urom-size* size)
    0))
