;; A real dump read in place against its extraction (the target gamerun_nx_dump, dumpchk.cmake: never a test, it
;; needs the user's keys and dump). Lowered to C on the unix resolute. Arguments: the NSP or XCI, the folder its
;; extraction left (ScarletNX's -x: exefs/, romfs/), a prod.keys (else, or "-", where ScarletNX keeps it), and an
;; update's NSP or XCI laid over the dump (the extraction then ScarletNX's -x with --update). The dump is
;; opened as the binary opens it (src/os/horizon/loader/dump.lisp); each ExeFS file is decrypted from its NCA and
;; compared byte for byte with exefs/'s, then the RomFS's tables are walked as they read from the NCA and each
;; file's data is compared with romfs/'s at its path. Each file is said with its size and whether it is the same
;; (else the first offset that differs); the last line says how many files and bytes were compared and how many
;; differ, or why the dump could not be read. Nothing of the dump or the keys is printed.
(in-package :os.horizon)

(defconstant chk-chunk #x100000)
(defconstant chk-path-max 4096)

(declaim (type u32 *chk-dir* *chk-dir-len* *chk-files* *chk-bad* *chk-a* *chk-b* *chk-path*)
         (type u64 *chk-bytes*))
(defparameter *chk-dir* 0)        ; the extraction's folder, staged
(defparameter *chk-dir-len* 0)
(defparameter *chk-files* 0)
(defparameter *chk-bad* 0)
(defparameter *chk-bytes* 0)
(defparameter *chk-a* 0)          ; two chunks: the dump's bytes and the extraction's
(defparameter *chk-b* 0)
(defparameter *chk-path* 0)       ; a file's host path, staged

(defmacro chk-put (at s)
  "the literal S at *CHK-PATH* + AT -> AT past it"
  `(progn (put-literal (+ *chk-path* ,at) ,s) (+ ,at ,(length s))))

(defun chk-compare (kind src len size)
  "the extraction's file *CHK-PATH* (LEN bytes) against SIZE bytes of the dump's: KIND 0 the ExeFS's file SRC (its
   index in the ExeFS's table), 1 the RomFS's bytes from SRC -> 0, or 1 when they differ (said)"
  (declare (type u32 kind len) (type u64 src size))
  (let ((h (host-file-open *chk-path* len)) (off 0) (diff #xFFFFFFFFFFFFFFFF) (bad 0))
    (declare (type (signed-byte 32) h) (type u64 off diff) (type u32 bad))
    (say-on 0 (text (+ *chk-path* *chk-dir-len* 1) (- len *chk-dir-len* 1)) ": " (udec size) " bytes")
    (cond
      ((< h 0) (say 0 ", the extraction has no such file") (setq bad 1))
      ((/= (host-file-size (wrap 32 h)) size)
       (say 0 ", the extraction's is " (dec (host-file-size (wrap 32 h))) " bytes") (setq bad 1))
      (t
       (loop while (and (< off size) (= bad 0)) do
         (let ((n (wrap 32 (min chk-chunk (- size off)))))
           (declare (type u32 n))
           (if (/= (if (= kind 0)
                       (nca-read (if (= *dump-patch* 1) 1 0) 0 (+ *exefs-at* (pfs-file-offset *exefs-table* (wrap 32 src)) off)
                                 *chk-a* n)
                       (dump-romfs-read (+ src off) *chk-a* n))
                   0)
               (progn (say 0 ", the dump could not be read at " (hex off 10)) (setq bad 1))
               (if (/= (host-file-read (wrap 32 h) off *chk-b* n) n)
                   (progn (say 0 ", the extraction's could not be read at " (hex off 10)) (setq bad 1))
                   (dotimes (i n)
                     (when (and (= diff #xFFFFFFFFFFFFFFFF) (/= (mem-read 8 (+ *chk-a* i)) (mem-read 8 (+ *chk-b* i))))
                       (setq diff (+ off i))))))
           (when (/= diff #xFFFFFFFFFFFFFFFF) (setq bad 1))
           (setq off (+ off n))))
       (cond ((/= diff #xFFFFFFFFFFFFFFFF) (say 0 ", differs from " (hex diff 10)))
             ((= bad 0) (say 0 ", the same")))))
    (when (>= h 0) (host-file-close (wrap 32 h)))
    (setq *chk-files* (+ *chk-files* 1) *chk-bytes* (+ *chk-bytes* size) *chk-bad* (+ *chk-bad* bad))
    bad))

(defun chk-exefs ()
  "each file of the ExeFS against exefs/'s"
  (let ((t2 *exefs-table*))
    (declare (type u32 t2))
    (dotimes (i (pfs-count t2))
      (let* ((at (chk-put *chk-dir-len* "/exefs/")) (nl (pfs-name-length t2 i)))
        (declare (type u32 at nl))
        (guest-move (+ *chk-path* at) (pfs-file-name t2 i) nl)
        (chk-compare 0 i (+ at nl) (pfs-file-size t2 i))))))

;; the RomFS's header and tables, read from the dump: ten u64s (romfs.lisp's header), the folders' table at
;; +24, the files' at +56; an entry's fields as romfs.lisp writes them
(declaim (type u32 *chk-meta*) (type u64 *chk-dtab* *chk-ftab* *chk-ftab-size* *chk-data*))
(defparameter *chk-meta* 0)
(defparameter *chk-dtab* 0)
(defparameter *chk-ftab* 0)
(defparameter *chk-ftab-size* 0)
(defparameter *chk-data* 0)

(defun chk-dir-path (d at)
  "the path of the folder at offset D of the folders' table written at *CHK-PATH* + AT (its parents first, each
   ending in /) -> the offset past it"
  (declare (type u32 d at))
  (if (= d 0)
      at
      (let* ((e (+ *chk-meta* (wrap 32 *chk-dtab*) d)) (parent (at32 e 0)) (nl (at32 e 20))
             (end (chk-dir-path parent at)))
        (declare (type u32 e parent nl end))
        (guest-move (+ *chk-path* end) (+ e 24) nl)
        (mem-write 8 (+ *chk-path* end nl) 47)
        (+ end nl 1))))

(defun chk-romfs ()
  "each file of the RomFS, in the files' table's order, against romfs/'s"
  (let ((head (stage-alloc #x50)))
    (declare (type u32 head))
    (if (or (= *dump-romfs* 0) (/= (dump-romfs-read 0 head #x50) 0))
        (say 0 "dumpchk: the dump has no RomFS")
        (let* ((meta-end (+ (at64 head 56) (at64 head 64))) (m (stage-alloc (wrap 32 meta-end))))
          (declare (type u64 meta-end) (type u32 m))
          (setq *chk-meta* m *chk-dtab* (at64 head 24) *chk-ftab* (at64 head 56) *chk-ftab-size* (at64 head 64)
                *chk-data* (at64 head 72))
          (if (/= (dump-romfs-read 0 m (wrap 32 meta-end)) 0)
              (say 0 "dumpchk: the RomFS's tables could not be read")
              (let ((f 0))
                (declare (type u64 f))
                (loop while (< f *chk-ftab-size*) do
                  (let* ((e (+ m (wrap 32 *chk-ftab*) (wrap 32 f))) (nl (at32 e 28))
                         (at (chk-dir-path (at32 e 0) (chk-put *chk-dir-len* "/romfs/"))))
                    (declare (type u32 e nl at))
                    (guest-move (+ *chk-path* at) (+ e 32) nl)
                    (chk-compare 1 (+ *chk-data* (at64 e 8)) (+ at nl) (at64 e 16))
                    (setq f (+ f #x20 (logand (+ nl 3) (lognot 3))))))))))))

(define-entry main "main" ()
  (stage-reset)
  (let* ((p (stage-alloc chk-path-max)) (n (host-arg 0 p chk-path-max))
         (d (stage-alloc chk-path-max)) (dn (host-arg 1 d chk-path-max))
         (k (stage-alloc chk-path-max)) (kn (host-arg 2 k chk-path-max))
         (u (stage-alloc chk-path-max)) (un (host-arg 3 u chk-path-max)))
    (declare (type (signed-byte 32) n dn kn un))
    ;; "-" for PROD.KEYS or UPDATE: none given
    (when (and (= kn 1) (= (mem-read 8 k) 45)) (setq kn 0))
    (when (and (= un 1) (= (mem-read 8 u) 45)) (setq un 0))
    (if (or (<= n 0) (<= dn 0))
        (say 0 "dumpchk: arguments: DUMP EXTRACTION [PROD.KEYS|- [UPDATE]]")
        (progn
          (setq *chk-dir* d *chk-dir-len* (wrap 32 dn) *chk-path* (stage-alloc chk-path-max)
                *chk-a* (stage-alloc chk-chunk) *chk-b* (stage-alloc chk-chunk))
          (guest-move *chk-path* d (wrap 32 dn))
          (dump-options u (wrap 32 (max un 0)) k (wrap 32 (max kn 0)) 0 0)
          (let ((r (dump-load p (wrap 32 n))))
            (declare (type (signed-byte 32) r))
            (if (/= r fmt-ok)
                (say 0 "dumpchk: the dump could not be read: " (dec r))
                (progn
                  (chk-exefs)
                  (chk-romfs)
                  (say 0 "dumpchk: " (udec *chk-files*) " files, " (udec *chk-bytes*) " bytes compared; "
                       (udec *chk-bad*) " differ"))))))))
