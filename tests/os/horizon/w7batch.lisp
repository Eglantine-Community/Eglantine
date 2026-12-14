;;;; w7batch.lisp - Wave 7 Switch 1 Horizon HLE & Loader unit tests:
;;;;   1. Loader: keys.lisp ticket capacity (>32) & deduplication, lz4-decode-flat
;;;;   2. Loader: NCZ (NCZSECTN + NCZBLOCK & NCZ_SOLID) via nca-open-kind
;;;;   3. Loader: NCA compression_info (BKTR ZEROED + LZ4 + NONE) via dump-stage-comp & comp-read
;;;;   4. Services: hid:sys (nn::hid::IHidSystemServer), nim CreateAsyncInterface, usb:pd:c IDs
(in-package :os.horizon.ipc)

(boot)

(defparameter *w7-fails* 0)

(defun w7-check (what got want)
  (let ((ok (equal got want)))
    (format t "~:[FAIL~;ok~]: ~A~:[ (~S, not ~S)~;~2*~]~%" ok what ok got want)
    (unless ok (incf *w7-fails*))))

(defun w7-stage-bytes (bytes)
  (let ((p (os.horizon::stage-alloc (length bytes))))
    (loop for b in bytes for i from 0 do (mem-write 8 (+ p i) b))
    p))

(defun w7-stage-str (s)
  (let ((p (os.horizon::stage-alloc (length s))))
    (dotimes (i (length s)) (mem-write 8 (+ p i) (char-code (char s i))))
    p))

(defun w7-le (n k)
  (loop for i below k collect (ldb (byte 8 (* 8 i)) n)))

(defun w7-vset (v off seq)
  (let ((i 0))
    (dolist (x seq v)
      (setf (aref v (+ off i)) x)
      (incf i))))

(defun w7-vle (v off n k)
  (dotimes (i k v)
    (setf (aref v (+ off i)) (ldb (byte 8 (* 8 i)) n))))

(defun w7-vstr (v off s)
  (dotimes (i (length s) v)
    (setf (aref v (+ off i)) (char-code (char s i)))))

(defun w7-bytes (addr n)
  (loop for i below n collect (mem-read 8 (+ addr i))))

(defun w7-zstd-rle-frame (byte n)
  "Build a valid 10-byte Zstd RLE frame (Single_Segment, FCS=N<256, Last_Block=1, RLE_Block=1) decoding to N copies of BYTE."
  (append '(#x28 #xB5 #x2F #xFD #x20)
          (w7-le n 1)
          (w7-le (logior 3 (ash n 3)) 3)
          (list byte)))

(defun w7-make-lz4-block (literals match-off match-len tail)
  "Build a minimal raw LZ4 block: literals, back-ref copy (offset MATCH-OFF, length >= 4), and tail literals."
  (let* ((ll (length literals))
         (ml (if (>= match-len 4) (- match-len 4) 0))
         (tok (logior (ash (min ll 15) 4) (min ml 15)))
         (out (list tok)))
    (when (>= ll 15) (setq out (append out (list (- ll 15)))))
    (setq out (append out literals))
    (when (> match-len 0)
      (setq out (append out (w7-le match-off 2)))
      (when (>= ml 15) (setq out (append out (list (- ml 15)))))
      (when (> (length tail) 0)
        (setq out (append out (list (ash (length tail) 4)) tail))))
    out))

(format t "~%---- 1. Loader: ticket capacity & dedup, lz4-decode-flat~%")
(let ((top os.horizon::*stage-top*))
  (os.horizon::keys-reset)
  ;; RSA-2048 SHA256 ticket (#x10004): body=#x140, titlekey at body+#x40=#x180, titlekey_type at +#x281, rights_id at +#x2A0
  (let ((tik (os.horizon::stage-alloc #x2C0)))
    (dotimes (j #x2C0) (mem-write 8 (+ tik j) 0))
    (mem-write 32 tik #x10004 :le)
    (dotimes (i 40)
      (dotimes (j 16)
        (mem-write 8 (+ tik #x2A0 j) (logand (+ i (* 3 j)) #xFF))
        (mem-write 8 (+ tik #x180 j) (logand (+ #xA0 i j) #xFF)))
      (os.horizon::ticket-add tik #x2C0))
    (w7-check "keys: >32 tickets stored" os.horizon::*tik-count* 40)
    ;; Re-adding ticket 0 deduplicates without growing count
    (dotimes (j 16)
      (mem-write 8 (+ tik #x2A0 j) (logand (* 3 j) #xFF))
      (mem-write 8 (+ tik #x180 j) (logand (+ #xB0 j) #xFF)))
    (w7-check "keys: duplicate rights_id returns 1 and deduplicates"
              (list (os.horizon::ticket-add tik #x2C0) os.horizon::*tik-count*)
              '(1 40))
    (w7-check "keys: slot 39 preserved in *tik-key*"
              (aref os.horizon::*tik-key* (* 39 16))
              (logand (+ #xA0 39) #xFF)))

  ;; lz4-decode-flat: "ABCD" + overlap RLE repeat of 'D' 6 times -> "ABCDDDDDDD"
  (let* ((lz (w7-make-lz4-block (list 65 66 67 68) 1 6 nil))
         (src (w7-stage-bytes lz))
         (dst (os.horizon::stage-alloc 32))
         (n (os.horizon::lz4-decode-flat src (length lz) dst 32)))
    (w7-check "lz4-decode-flat: literals + RLE match"
              (list n (w7-bytes dst 10))
              '(10 (65 66 67 68 68 68 68 68 68 68))))
  (os.horizon::keys-reset)
  (setq os.horizon::*stage-top* top))

(format t "~%---- 2. Loader: NCZ (NCZSECTN + NCZBLOCK / NCZ_SOLID) via nca-open-kind~%")
(let ((top os.horizon::*stage-top*))
  (os.horizon::nca-reset)
  (let* ((sec-plain (make-list 64 :initial-element #x5A))
         (zframe (w7-zstd-rle-frame #x5A 64))
         (sectn-sz 80) ; 16B header + 1*64B section
         (blk-hdr-sz 28) ; 24B header + 1*4B block size
         (hdr-sz os.horizon::ncz-hdr-bytes)
         (blk-v (make-array (+ hdr-sz sectn-sz blk-hdr-sz (length zframe))
                            :element-type '(unsigned-byte 8) :initial-element 0)))
    ;; DNCA plain NCA header, section 0 units [#x20..#x21] (#x4000..#x4200)
    (w7-vstr blk-v #x200 "DNCA")
    (w7-vle blk-v #x240 #x20 4)
    (w7-vle blk-v #x244 #x21 4)
    ;; NCZSECTN: magic + count 1 + 1 section (offset #x4000, size 64, crypto_type 1 NONE)
    (w7-vstr blk-v hdr-sz "NCZSECTN")
    (w7-vle blk-v (+ hdr-sz 8) 1 8)
    (w7-vle blk-v (+ hdr-sz 16) #x4000 8)
    (w7-vle blk-v (+ hdr-sz 24) 64 8)
    (w7-vle blk-v (+ hdr-sz 32) 1 8)
    ;; NCZBLOCK: magic + ver 2 + type 1 (Zstd) + unused 0 + block_size_exp 14 + block_count 1 (+12) + decomp 64 (+16) + csize (+24)
    (let ((b (+ hdr-sz sectn-sz)))
      (w7-vstr blk-v b "NCZBLOCK")
      (setf (aref blk-v (+ b 8)) 2 (aref blk-v (+ b 9)) 1 (aref blk-v (+ b 10)) 0 (aref blk-v (+ b 11)) 14)
      (w7-vle blk-v (+ b 12) 1 4)
      (w7-vle blk-v (+ b 16) 64 8)
      (w7-vle blk-v (+ b 24) (length zframe) 4)
      (w7-vset blk-v (+ b blk-hdr-sz) zframe))
    (os.horizon::ref-host-file-put "/w7/blk.ncz" blk-v)

    ;; Build solid NCZ sharing header + NCZSECTN prefix
    (let ((sol-v (make-array (+ hdr-sz sectn-sz (length zframe))
                             :element-type '(unsigned-byte 8) :initial-element 0)))
      (dotimes (i (+ hdr-sz sectn-sz)) (setf (aref sol-v i) (aref blk-v i)))
      (w7-vset sol-v (+ hdr-sz sectn-sz) zframe)
      (os.horizon::ref-host-file-put "/w7/sol.ncz" sol-v)

      (let* ((np (w7-stage-str "/w7/blk.ncz"))
             (hf (os.horizon::host-file-open np (length "/w7/blk.ncz")))
             (dst (os.horizon::stage-alloc 64)))
        (w7-check "nca-open-kind accepts NCZBLOCK .ncz"
                  (os.horizon::nca-open-kind 0 hf 0 (length blk-v) np (length "/w7/blk.ncz") 1)
                  os.horizon::fmt-ok)
        (w7-check "ncz-raw-read decodes NCZBLOCK zstd frame"
                  (list (os.horizon::ncz-raw-read 0 #x4000 dst 64) (equal (w7-bytes dst 64) sec-plain))
                  '(0 t)))
      (let* ((np (w7-stage-str "/w7/sol.ncz"))
             (hf (os.horizon::host-file-open np (length "/w7/sol.ncz")))
             (dst (os.horizon::stage-alloc 64)))
        (w7-check "nca-open-kind accepts NCZ_SOLID .ncz"
                  (os.horizon::nca-open-kind 1 hf 0 (length sol-v) np (length "/w7/sol.ncz") 1)
                  os.horizon::fmt-ok)
        (w7-check "ncz-raw-read decodes NCZ_SOLID zstd stream"
                  (list (os.horizon::ncz-raw-read 1 #x4000 dst 64) (equal (w7-bytes dst 64) sec-plain))
                  '(0 t)))))
  (os.horizon::nca-reset)
  (setq os.horizon::*stage-top* top))

(format t "~%---- 3. Loader: NCA compression_info (BKTR ZEROED + LZ4 + NONE) via dump-stage-comp~%")
(let ((top os.horizon::*stage-top*))
  (os.horizon::nca-reset)
  (let* ((lz (w7-make-lz4-block (list 87 88 89 90) 1 12 nil))
         (raw-tail '(#xAA #xAB #xAC #xAD #xAE #xAF #xB0 #xB1))
         (want (append (make-list 16 :initial-element 0)
                       '(87 88 89 90 90 90 90 90 90 90 90 90 90 90 90 90)
                       raw-tail))
         (hdr-sz os.horizon::nca-header-bytes)
         (v (make-array (+ hdr-sz #x8400) :element-type '(unsigned-byte 8) :initial-element 0)))
    ;; DNCA plain NCA, section 0 units [6..72] (#xC00 .. #x9000, size #x8400)
    (w7-vstr v #x200 "DNCA")
    (w7-vle v #x240 6 4)
    (w7-vle v #x244 72 4)
    ;; fsh0 + #x178 = #x578: compression_info (offset #x100, size #x8000, "BKTR", ver 1, cnt 3, res 0)
    (w7-vle v #x578 #x100 8)
    (w7-vle v #x580 #x8000 8)
    (w7-vstr v #x588 "BKTR")
    (w7-vle v #x58C 1 4)
    (w7-vle v #x590 3 4)
    ;; Section 0 (#x4000 = hdr-sz)
    (w7-vset v hdr-sz lz)
    (w7-vset v (+ hdr-sz #x20) raw-tail)
    ;; Root node at +0x100
    (let ((r (+ hdr-sz #x100)))
      (w7-vle v r 0 4) (w7-vle v (+ r 4) 1 4) (w7-vle v (+ r 8) 40 8) (w7-vle v (+ r 16) 0 8))
    ;; Leaf node 0 at +0x4100
    (let ((l (+ hdr-sz #x4100)))
      (w7-vle v l 0 4) (w7-vle v (+ l 4) 3 4) (w7-vle v (+ l 8) 40 8)
      ;; Entry 0: virt 0, phys 0, type 1 ZEROED, psize 0
      (w7-vle v (+ l 16) 0 8) (w7-vle v (+ l 24) 0 8) (w7-vle v (+ l 32) 1 4) (w7-vle v (+ l 36) 0 4)
      ;; Entry 1: virt 16, phys 0, type 3 LZ4, psize (length lz)
      (w7-vle v (+ l 40) 16 8) (w7-vle v (+ l 48) 0 8) (w7-vle v (+ l 56) 3 4) (w7-vle v (+ l 60) (length lz) 4)
      ;; Entry 2: virt 32, phys #x20, type 0 NONE, psize 0
      (w7-vle v (+ l 64) 32 8) (w7-vle v (+ l 72) #x20 8) (w7-vle v (+ l 80) 0 4) (w7-vle v (+ l 84) 0 4))
    (os.horizon::ref-host-file-put "/w7/comp.nca" v)
    (let* ((np (w7-stage-str "/w7/comp.nca"))
           (hf (os.horizon::host-file-open np (length "/w7/comp.nca")))
           (dst (os.horizon::stage-alloc 64)))
      (w7-check "nca-open-kind accepts BKTR compressed section"
                (list (os.horizon::nca-open-kind 0 hf 0 (length v) np (length "/w7/comp.nca") 0)
                      (os.horizon::nca-sec-compressed-p 0 0))
                (list os.horizon::fmt-ok t))
      (w7-check "dump-stage-comp stages 3 BKTR entries (total 40 bytes)"
                (os.horizon::dump-stage-comp 0 0 0 0)
                os.horizon::fmt-ok)
      (w7-check "comp-read decodes ZEROED + LZ4 + NONE run accurately"
                (list (os.horizon::comp-read 0 0 0 os.horizon::*romfs-comp* os.horizon::*romfs-comp-n*
                                             os.horizon::*romfs-comp-end* 0 dst 40)
                      (equal (w7-bytes dst 40) want))
                '(0 t))))
  (os.horizon::nca-reset)
  (setq os.horizon::*stage-top* top))

(format t "~%---- 4. Services: hid:sys, nim CreateAsyncInterface, usb:pd:c BM92T36 IDs~%")
(let ((hidsys (open-service "hid:sys")))
  (w7-check "hid:sys GetNpadFullKeyGripColor"
            (progn (request 4 309 '(0))
                   (list (ask hidsys "hid:sys GripColor" 2) (reply32 0) (reply32 1)))
            (list 0 os.horizon.service::hid-body-color os.horizon.service::hid-button-color))
  (w7-check "hid:sys Set/GetVibrationMasterVolume"
            (progn (request 4 510 '(#x3F000000))
                   (let ((rc1 (ask hidsys "hid:sys SetVibVol" 0)))
                     (request 4 511 '())
                     (list rc1 (ask hidsys "hid:sys GetVibVol" 1) (reply32 0))))
            '(0 0 #x3F000000))
  (w7-check "hid:sys Set/IsJoyConRailEnabled"
            (progn (request 4 522 '(0))
                   (let ((rc1 (ask hidsys "hid:sys RailOff" 0)))
                     (request 4 523 '())
                     (list rc1 (ask hidsys "hid:sys IsRailOff" 1) (logand (reply32 0) #xFF))))
            '(0 0 0))
  (w7-check "hid:sys AcquireHomeButtonEventHandle"
            (progn (request 4 101 '(0 0) :pid t)
                   (list (ask hidsys "hid:sys HomeBtn" 0) (/= (or (first *handles*) 0) 0)))
            '(0 t))
  (w7-check "hid:sys GetHidbusSystemServiceObject"
            (/= (ask-h hidsys 1100 '() "hid:sys GetHidbus") 0)
            t)
  (os.horizon.kernel:handle-close hidsys))

(let* ((nim-eca (open-service "nim:eca"))
       (srv (ask-h nim-eca 0 '(0 0 0 0) "nim CreateServerInterface" :pid t :copy '(0)))
       (acc (ask-h srv 0 '(0) "nim CreateAccessorInterface")))
  (request 4 0 '(0 0 0 0 0 0 0 0))
  (w7-check "nim CreateAsyncInterface returns event + IShopServiceAsync"
            (list (ask acc "nim CreateAsyncInterface" 0)
                  (/= (or (first *handles*) 0) 0)
                  (/= (or (second *handles*) 0) 0))
            '(0 t t))
  (os.horizon.kernel:handle-close acc)
  (os.horizon.kernel:handle-close srv)
  (os.horizon.kernel:handle-close nim-eca))

(let* ((pdc (open-service "usb:pd:c"))
       (sess (ask-h pdc 0 '() "usb:pd:c OpenCradleSession")))
  (request 4 3 '())
  (let ((rc3 (ask sess "usb:pd:c FwType" 1))
        (fw (logand (reply32 0) #xFFFF)))
    (request 4 5 '())
    (let ((rc5 (ask sess "usb:pd:c MfgId" 1))
          (mfg (logand (reply32 0) #xFFFF)))
      (request 4 6 '())
      (let ((rc6 (ask sess "usb:pd:c DevId" 1))
            (dev (logand (reply32 0) #xFFFF)))
        (w7-check "usb:pd:c BM92T36 identity (fw/mfg/dev)"
                  (list rc3 fw rc5 mfg rc6 dev)
                  '(0 #x0603 0 #x04B5 0 #x03B0)))))
  (os.horizon.kernel:handle-close sess)
  (os.horizon.kernel:handle-close pdc))

(when (/= *w7-fails* 0)
  (error "w7batch failed: ~D checks failed" *w7-fails*))
