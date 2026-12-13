;; PS3UPDAT.PUP archive parsing, HMAC-SHA1 verification, SCE PKG decryption + zlib inflate,
;; plain tar fallback, GNU longnames, SHA-256 cache hit/miss, and error/security rejection
(in-package :sys.ps3.loader)

(defconstant test-work-at #x50000000)
(defconstant test-work-2  #x51000000)

;;; ---- test builders (compile/test time only) -------------------------------------------------

(defun test-be64 (v)
  (loop for i from 7 downto 0 collect (ldb (byte 8 (* 8 i)) v)))

(defun test-be32 (v)
  (loop for i from 3 downto 0 collect (ldb (byte 8 (* 8 i)) v)))

(defun test-be16 (v)
  (list (ldb (byte 8 8) v) (ldb (byte 8 0) v)))

(defun test-str-bytes (s)
  (loop for c across s collect (char-code c)))

(defun test-pad-to (lst align)
  (let ((rem (mod (length lst) align)))
    (if (= rem 0) lst (append lst (make-list (- align rem) :initial-element 0)))))

(defun test-tar-entry (name data &key (type #\0) (prefix ""))
  "build a 512-byte USTAR TAR header + 512-byte padded DATA"
  (let ((hdr (make-array 512 :element-type '(unsigned-byte 8) :initial-element 0))
        (sz (length data)))
    (dotimes (i (min (length name) 100))
      (setf (aref hdr i) (char-code (char name i))))
    ;; mode 0000644
    (loop for c across "0000644" for i from 100 do (setf (aref hdr i) (char-code c)))
    ;; size in 11 octal digits + NUL
    (let ((s (format nil "~11,'0O" sz)))
      (dotimes (i 11) (setf (aref hdr (+ 124 i)) (char-code (char s i)))))
    ;; spaces in chksum field while computing checksum
    (dotimes (i 8) (setf (aref hdr (+ 148 i)) 32))
    (setf (aref hdr 156) (char-code type))
    (loop for c across "ustar" for i from 257 do (setf (aref hdr i) (char-code c)))
    (setf (aref hdr 263) (char-code #\0) (aref hdr 264) (char-code #\0))
    (dotimes (i (min (length prefix) 155))
      (setf (aref hdr (+ 345 i)) (char-code (char prefix i))))
    (let ((sum 0))
      (dotimes (i 512) (incf sum (aref hdr i)))
      (let ((cs (format nil "~6,'0O" sum)))
        (dotimes (i 6) (setf (aref hdr (+ 148 i)) (char-code (char cs i))))
        (setf (aref hdr 154) 0 (aref hdr 155) 32)))
    (append (coerce hdr 'list) (test-pad-to data 512))))

(defun test-tar-gnu-long-entry (long-name data)
  "GNU 'L' long filename entry followed by regular entry"
  (append (test-tar-entry "././@LongLink" (append (test-str-bytes long-name) (list 0)) :type #\L)
          (test-tar-entry (subseq long-name 0 (min 99 (length long-name))) data)))

(defun test-tar-archive (entries)
  "concatenate TAR entries and append two 512-byte zero end-of-archive blocks"
  (append (apply #'append entries) (make-list 1024 :initial-element 0)))

(defun test-zlib-compress (octets)
  "compress OCTETS as a valid zlib stream using lib:zlib-deflate in guest scratch"
  (let* ((n (length octets))
         (src test-work-at)
         (dst (+ test-work-at #x100000)))
    (poke-octets src octets)
    (let ((clen (zlib-deflate src n dst #x200000)))
      (when (< clen 0) (error "zlib-deflate failed: ~S" clen))
      (peek-octets dst clen))))

(defun test-make-sce-pkg (payload-octets &key (compress t) (debug nil))
  "wrap PAYLOAD-OCTETS as section 2 of a valid SCE PKG container encrypted with *SCEPKG-ERK*/*SCEPKG-RIV*"
  (let* ((sec2-plain (if compress (test-zlib-compress payload-octets) payload-octets))
         (sec0 (make-list 16 :initial-element #xAA))
         (sec1 (make-list 16 :initial-element #xBB))
         ;; layout:
         ;;   0x000: sce-header (32)
         ;;   0x020: meta-info (64)  [sce.meta = 0]
         ;;   0x060: meta-header (32)
         ;;   0x080: 3 x meta-section (3 * 48 = 144 -> 0x90)
         ;;   0x110: 2 x 16-byte keys (key 0, iv 1 -> 32 -> 0x20)
         ;;   0x130: hsize = 0x130 (304 bytes)
         ;;   0x130: sec0 (16), 0x140: sec1 (16), 0x150: sec2
         (hsize #x130)
         (s0-off hsize)
         (s1-off (+ s0-off 16))
         (s2-off (+ s1-off 16))
         (s2-len (length sec2-plain))
         (total (+ s2-off s2-len))
         (ea test-work-2)
         (meta-key (hex-octets "112233445566778899AABBCCDDEEFF00"))
         (meta-iv  (hex-octets "00112233445566778899AABBCCDDEEFF"))
         (data-key (hex-octets "A1B2C3D4E5F60718293A4B5C6D7E8F90"))
         (data-iv  (hex-octets "0102030405060708090A0B0C0D0E0F10")))
    (guest-zero ea total)
    ;; SCE header
    (guest-set sce-header magic ea sce-magic)
    (guest-set sce-header version ea 2)
    (guest-set sce-header revision ea (if debug self-revision-debug 0))
    (guest-set sce-header type ea 3)
    (guest-set sce-header meta ea 0)
    (guest-set sce-header hsize ea hsize)
    (guest-set sce-header esize ea (- total hsize))
    ;; meta-info at +0x20 (key, 16 zero pad, iv, 16 zero pad)
    (poke-octets (+ ea #x20) meta-key)
    (poke-octets (+ ea #x40) meta-iv)
    ;; meta-header at +0x60
    (guest-set meta-header section-count (+ ea #x60) 3)
    (guest-set meta-header key-count (+ ea #x60) 2)
    ;; 3 meta-sections at +0x80
    (let ((s0 (+ ea #x80)) (s1 (+ ea #x80 48)) (s2 (+ ea #x80 96)))
      (guest-set meta-section offset s0 s0-off)
      (guest-set meta-section size s0 16)
      (guest-set meta-section encrypted s0 1)
      (guest-set meta-section compressed s0 1)
      (guest-set meta-section offset s1 s1-off)
      (guest-set meta-section size s1 16)
      (guest-set meta-section encrypted s1 1)
      (guest-set meta-section compressed s1 1)
      (guest-set meta-section offset s2 s2-off)
      (guest-set meta-section size s2 s2-len)
      (guest-set meta-section encrypted s2 (if debug 1 meta-encrypted))
      (guest-set meta-section key-idx s2 0)
      (guest-set meta-section iv-idx s2 1)
      (guest-set meta-section compressed s2 (if compress self-zlib 1)))
    ;; data keys at +0x110
    (poke-octets (+ ea #x110) data-key)
    (poke-octets (+ ea #x120) data-iv)
    ;; payloads
    (poke-octets (+ ea s0-off) sec0)
    (poke-octets (+ ea s1-off) sec1)
    (poke-octets (+ ea s2-off) sec2-plain)
    ;; encrypt section 2 with AES-128-CTR unless debug
    (unless debug
      (aes-set-key (+ ea #x110) 128)
      (aes-set-iv (+ ea #x120))
      (aes-ctr (+ ea s2-off) s2-len))
    ;; encrypt meta-header + sections + keys with AES-128-CTR (meta-key, meta-iv)
    (aes-set-key (+ ea #x20) 128)
    (aes-set-iv (+ ea #x40))
    (aes-ctr (+ ea #x60) (- hsize #x60))
    ;; encrypt meta-info with AES-256-CBC (*scepkg-erk*, *scepkg-riv*) unless debug
    (unless debug
      (aes-set-key-table *scepkg-erk* 0 256)
      (aes-set-iv-table *scepkg-riv* 0)
      (aes-cbc-encrypt (+ ea #x20) 64))
    (peek-octets ea total)))

(defun test-pup-hmac (octets)
  "compute 20-byte HMAC-SHA1(*PUP-HMAC-KEY*, OCTETS) as a list of 20 octets"
  (let ((inner (make-array 20 :element-type '(unsigned-byte 8) :initial-element 0))
        (out (make-array 20 :element-type '(unsigned-byte 8) :initial-element 0)))
    (sha1-start)
    (dotimes (i 64) (sha1-byte (logxor (aref *pup-hmac-key* i) #x36)))
    (dolist (b octets) (sha1-byte b))
    (sha1-finish inner)
    (sha1-start)
    (dotimes (i 64) (sha1-byte (logxor (aref *pup-hmac-key* i) #x5C)))
    (dotimes (i 20) (sha1-byte (aref inner i)))
    (sha1-finish out)
    (coerce out 'list)))

(defun test-make-pup (entries &key (pkg-ver 1) (img-ver #x49100))
  "build a valid SCEUF PUP from ENTRIES, each (entry-id . octets)"
  (let* ((count (length entries))
         (hlen (+ 48 (* count 64) 32)) ; header + file table + hash table + 32-byte footer pad
         (cur hlen)
         (ftbl nil)
         (htbl nil)
         (data nil)
         (idx 0))
    (dolist (e entries)
      (let* ((eid (car e))
             (payload (cdr e))
             (plen (length payload))
             (h (test-pup-hmac payload)))
        (setq ftbl (append ftbl (test-be64 eid) (test-be64 cur) (test-be64 plen) (test-be64 0)))
        (setq htbl (append htbl (test-be64 idx) h (list 0 0 0 0)))
        (setq data (append data payload))
        (incf cur plen)
        (incf idx)))
    (let ((dlen (length data)))
      (append (test-be32 pup-magic-hi) (test-be32 pup-magic-lo)
              (test-be64 pkg-ver) (test-be64 img-ver)
              (test-be64 count) (test-be64 hlen) (test-be64 dlen)
              ftbl htbl (make-list 32 :initial-element 0)
              data))))

(defun test-put-str (ea s)
  (poke-string ea s))

(defun test-ref-file-string (path)
  (let ((v (gethash path *ref-host-files*)))
    (and v (coerce (loop for b across v collect (code-char b)) 'string))))

;;; ---- 1. pup-probe ---------------------------------------------------------------------------

(stage-reset)
(let* ((p1 #x52000000) (n1 (test-put-str p1 "/test/missing.pup"))
       (p2 #x52000100) (n2 (test-put-str p2 "/test/plain.bin"))
       (p3 #x52000200) (n3 (test-put-str p3 "/test/bad.PUP"))
       (p4 #x52000300) (n4 (test-put-str p4 "/test/real_fw.bin")))
  (ref-host-file-put "/test/plain.bin" (test-str-bytes "hello world"))
  (ref-host-file-put "/test/bad.PUP" (test-str-bytes "NOT_A_PUP_FILE"))
  (ref-host-file-put "/test/real_fw.bin" (append (test-be32 pup-magic-hi) (test-be32 pup-magic-lo) (list 1 2 3 4)))
  (check "probe missing" (pup-probe p1 n1) 0)
  (check "probe non-pup" (pup-probe p2 n2) 0)
  (check "probe corrupt .PUP suffix" (pup-probe p3 n3) 2)
  (check "probe valid SCEUF magic" (pup-probe p4 n4) 1))

;;; ---- 2. full retail-like PUP: encrypted zlib + debug uncompressed + plain + GNU longname ----

(defparameter *long-rel*
  "vsh/resource/very_long_directory_name_for_testing_gnu_tar_longlink_handling_exceeding_one_hundred_bytes/theme_sample.bin")

(defparameter *inner-tar-0*
  (test-tar-archive
    (list (test-tar-entry "dev_flash/" nil :type #\5)
          (test-tar-entry "dev_flash/sys/external/" nil :type #\5)
          (test-tar-entry "dev_flash/sys/external/liblv2.sprx" (test-str-bytes "LIBLV2-RETAIL-ZLIB"))
          (test-tar-entry "font.ttf" (test-str-bytes "FONT-USTAR-PREFIX") :prefix "dev_flash/data/font"))))

(defparameter *inner-tar-1*
  (test-tar-archive
    (list (test-tar-entry "./dev_flash/vsh/module/vsh.self" (test-str-bytes "VSH-DEBUG-RAW")))))

(defparameter *inner-tar-2*
  (test-tar-archive
    (list (test-tar-gnu-long-entry (concatenate 'string "dev_flash/" *long-rel*)
                                   (test-str-bytes "LONG-PATH-PAYLOAD")))))

(defparameter *pkg-0* (test-make-sce-pkg *inner-tar-0* :compress t :debug nil))
(defparameter *pkg-1* (test-make-sce-pkg *inner-tar-1* :compress nil :debug t))

(defparameter *update-files-tar*
  (test-tar-archive
    (list (test-tar-entry "CORE_OS_PACKAGE.pkg" (test-str-bytes "IGNORED-COREOS"))
          (test-tar-entry "dev_flash_000.tar.aa.2024_02_14_000000" *pkg-0*)
          (test-tar-entry "dev_flash_001.tar.aa.2024_02_14_000001" *pkg-1*)
          (test-tar-entry "dev_flash_002.tar" *inner-tar-2*))))

(defparameter *valid-pup*
  (test-make-pup (list (cons pup-entry-version (test-str-bytes (format nil "4.91~%")))
                       (cons pup-entry-update-files *update-files-tar*))))

(ref-host-file-put "/test/PS3UPDAT.PUP" *valid-pup*)

(stage-reset)
(let* ((pup-ea #x52001000) (pup-len (test-put-str pup-ea "/test/PS3UPDAT.PUP"))
       (dst-ea #x52001200) (dst-len (test-put-str dst-ea "/out/flash")))
  (check "unpack full PUP returns 4 files" (pup-unpack-file pup-ea pup-len dst-ea dst-len) 4)
  (check "extracted encrypted+zlib liblv2.sprx"
         (test-ref-file-string "/out/flash/sys/external/liblv2.sprx") "LIBLV2-RETAIL-ZLIB")
  (check "extracted USTAR prefix font.ttf"
         (test-ref-file-string "/out/flash/data/font/font.ttf") "FONT-USTAR-PREFIX")
  (check "extracted debug uncompressed vsh.self"
         (test-ref-file-string "/out/flash/vsh/module/vsh.self") "VSH-DEBUG-RAW")
  (check "extracted plain tar GNU longname"
         (test-ref-file-string (concatenate 'string "/out/flash/" *long-rel*)) "LONG-PATH-PAYLOAD")
  (check "unrelated CORE_OS_PACKAGE.pkg skipped"
         (gethash "/out/flash/CORE_OS_PACKAGE.pkg" *ref-host-files*) nil))

;;; ---- 3. cache extraction + cache hit + distinct PUP fingerprint -----------------------------

(stage-reset)
(let* ((pup-ea #x52002000) (pup-len (test-put-str pup-ea "/test/PS3UPDAT.PUP"))
       (root-ea #x52002200) (root-len (test-put-str root-ea "/cache-root"))
       (out1-ea #x52002400)
       (out2-ea #x52002800)
       (len1 (pup-extract-to-cache pup-ea pup-len root-ea root-len out1-ea 1024))
       (dir1 (if (> len1 0) (peek-string out1-ea len1) "")))
  (check "cache extract ok" (> len1 0) t)
  (check "cached liblv2 exists"
         (test-ref-file-string (concatenate 'string dir1 "/sys/external/liblv2.sprx"))
         "LIBLV2-RETAIL-ZLIB")
  ;; flip a payload byte inside the PUP in memory: header is unchanged, so .ready cache hit must win
  (let ((vec (gethash "/test/PS3UPDAT.PUP" *ref-host-files*)))
    (setf (aref vec (- (length vec) 1)) (logxor (aref vec (- (length vec) 1)) #xFF)))
  (let* ((len2 (pup-extract-to-cache pup-ea pup-len root-ea root-len out2-ea 1024))
         (dir2 (if (> len2 0) (peek-string out2-ea len2) "")))
    (check "cache hit reuses exact dir" dir2 dir1))
  ;; restore valid PUP and create a second version with a different image_version -> distinct cache key
  (ref-host-file-put "/test/PS3UPDAT.PUP" *valid-pup*)
  (let ((pup-v2 (test-make-pup (list (cons pup-entry-version (test-str-bytes (format nil "4.92~%")))
                                     (cons pup-entry-update-files *update-files-tar*))
                               :img-ver #x49200)))
    (ref-host-file-put "/test/PS3UPDAT_492.PUP" pup-v2))
  (let* ((pup2-ea #x52002C00) (pup2-len (test-put-str pup2-ea "/test/PS3UPDAT_492.PUP"))
         (out3-ea #x52002E00)
         (len3 (pup-extract-to-cache pup2-ea pup2-len root-ea root-len out3-ea 1024))
         (dir3 (if (> len3 0) (peek-string out3-ea len3) "")))
    (check "distinct PUP gets distinct cache dir" (and (> len3 0) (not (string= dir3 dir1))) t)))

;;; ---- 4. error handling and security checks --------------------------------------------------

(defun try-pup-err (label path octets want)
  (stage-reset)
  (ref-host-file-put path octets)
  (let* ((pea #x52003000) (plen (test-put-str pea path))
         (dea #x52003200) (dlen (test-put-str dea "/out/err")))
    (check label (pup-unpack-file pea plen dea dlen) want)))

;; truncated header
(try-pup-err "err truncated header" "/test/e_trunc.pup" (list #x53 #x43 #x45 #x55 #x46 0 0 0) ldr-e-format)

;; bad magic
(try-pup-err "err bad magic" "/test/e_magic.pup" (make-list 128 :initial-element #x41) ldr-e-format)

;; corrupted payload -> HMAC-SHA1 mismatch
(let ((bad (copy-list *valid-pup*)))
  (setf (nth (- (length bad) 5) bad) (logxor (nth (- (length bad) 5) bad) 1))
  (try-pup-err "err hmac mismatch" "/test/e_hmac.pup" bad ldr-e-decrypt))

;; missing entry 0x300
(try-pup-err "err missing 0x300" "/test/e_no300.pup"
             (test-make-pup (list (cons pup-entry-version (test-str-bytes (format nil "4.91~%")))))
             ldr-e-format)

;; update_files.tar with no dev_flash_* archives
(try-pup-err "err no dev_flash archives" "/test/e_nodf.pup"
             (test-make-pup (list (cons pup-entry-update-files
                                        (test-tar-archive (list (test-tar-entry "other.bin" (list 1 2 3)))))))
             ldr-e-format)

;; corrupted SCE PKG metadata
(let* ((bad-pkg (copy-list *pkg-0*)))
  (setf (nth #x20 bad-pkg) (logxor (nth #x20 bad-pkg) #x5A))
  (try-pup-err "err corrupt sce pkg metadata" "/test/e_scemeta.pup"
               (test-make-pup (list (cons pup-entry-update-files
                                          (test-tar-archive (list (test-tar-entry "dev_flash_000.tar" bad-pkg))))))
               ldr-e-decrypt))

;; corrupted zlib stream inside debug SCE PKG section 2
(let* ((bad-zpkg (test-make-sce-pkg *inner-tar-0* :compress t :debug t)))
  (setf (nth (- (length bad-zpkg) 1) bad-zpkg) (logxor (nth (- (length bad-zpkg) 1) bad-zpkg) 1))
  (try-pup-err "err corrupt zlib stream" "/test/e_zlib.pup"
               (test-make-pup (list (cons pup-entry-update-files
                                          (test-tar-archive (list (test-tar-entry "dev_flash_000.tar" bad-zpkg))))))
               ldr-e-inflate))

;; path traversal inside inner dev_flash tar
(let* ((evil-tar (test-tar-archive (list (test-tar-entry "dev_flash/../../etc/passwd" (test-str-bytes "nope")))))
       (evil-pup (test-make-pup (list (cons pup-entry-update-files
                                            (test-tar-archive (list (test-tar-entry "dev_flash_000.tar" evil-tar))))))))
  (try-pup-err "err path traversal rejected" "/test/e_trav.pup" evil-pup ldr-e-format))

;; corrupt inner tar checksum
(let* ((bad-tar (copy-list *inner-tar-2*)))
  (setf (nth 150 bad-tar) (logxor (nth 150 bad-tar) 1))
  (try-pup-err "err corrupt tar checksum" "/test/e_tarcsum.pup"
               (test-make-pup (list (cons pup-entry-update-files
                                          (test-tar-archive (list (test-tar-entry "dev_flash_000.tar" bad-tar))))))
               ldr-e-format))
