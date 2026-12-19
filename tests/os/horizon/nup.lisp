;;;; nup.lisp - a game's NUP archive read in place (src/os/horizon/loader/nup.lisp): a synthetic archive made from the
;;;; fixture ExeFS and a small RomFS tree, its TOC and per-file SHA-256 checks, its update's partial RomFS over its base,
;;;; a zstd extent spilled through the host's temporary directory, and the refusals of a damaged TOC and a damaged file.
;;;; No game content: every file of the archive is the test's own.
(in-package :os.horizon)

(defvar *fails* 0)

(defun check (what ok)
  (format t "~60A ~:[WRONG~;yes~]~%" what ok)
  (unless ok (incf *fails*)))

(defun real-bytes (path)
  (with-open-file (s path :element-type '(unsigned-byte 8))
    (let ((bytes nil))
      (loop for b = (read-byte s nil nil) while b do (push b bytes))
      (nreverse bytes))))

(defun bytes-of (s)
  (let ((out nil))
    (dotimes (i (length s) (nreverse out))
      (push (char-code (char s i)) out))))

(defun le16 (v)
  (let ((out nil))
    (dotimes (i 2 (nreverse out))
      (push (logand (ash v (* -8 i)) #xFF) out))))

(defun le32 (v)
  (let ((out nil))
    (dotimes (i 4 (nreverse out))
      (push (logand (ash v (* -8 i)) #xFF) out))))

(defun le64 (v)
  (let ((out nil))
    (dotimes (i 8 (nreverse out))
      (push (logand (ash v (* -8 i)) #xFF) out))))

(defun zeros (n)
  (let ((out nil))
    (dotimes (i n (nreverse out))
      (push 0 out))))

(defun align16 (v)
  (logand (+ v 15) (lognot 15)))

(defun sha-list (bytes)
  "the SHA-256 of BYTES, 32 bytes as a list"
  (let* ((top *stage-top*)
         (p (stage-alloc (max 1 (length bytes))))
         (d (stage-alloc 32)))
    (dotimes (i (length bytes))
      (mem-write 8 (+ p i) (nth i bytes)))
    (sha256-message p (length bytes) d)
    (let ((out (loop for i below 32 collect (mem-read 8 (+ d i)))))
      (setq *stage-top* top)
      out)))

(defun stage-string (s)
  (let ((p (stage-alloc (length s))))
    (dotimes (i (length s))
      (mem-write 8 (+ p i) (char-code (char s i))))
    (values p (length s))))

(defun romfs-image ()
  "the mounted RomFS, read whole through romfs-read into the wide space, or :ERROR"
  (let ((at (+ +code-base+ #x400000)))
    (when (/= (os.horizon.fs:romfs-read 0 at os.horizon.fs:*romfs-size*) 0)
      (return-from romfs-image :error))
    (loop for i below os.horizon.fs:*romfs-size* collect (wr8 (+ at i)))))

;;; ---- a synthetic NUP -------------------------------------------------------------------------

(defvar *nup-dirs* nil)
(defvar *nup-files* nil)
(defvar *nup-nd* 0)
(defvar *nup-nf* 0)

;; an entry is (name :file BYTES), (name :zstd CONTENT ENCODED) or (name :dir ENTRIES), its children in
;; name byte order; a package is (title version kind flags exefs-entries romfs-entries)
(defun nup-build-dir (name entries)
  (let ((idx *nup-nd*))
    (incf *nup-nd*)
    (let ((refs nil))
      (dolist (e entries)
        (let ((kind (second e)))
          (cond
            ((eq kind :dir)
             (push (cons :dir (nup-build-dir (first e) (third e))) refs))
            ((eq kind :file)
             (let ((fi *nup-nf*))
               (setf (aref *nup-files* fi) (list (first e) (third e) 0 (third e)))
               (incf *nup-nf*)
               (push (cons :file fi) refs)))
            (t
             (let ((fi *nup-nf*))
               (setf (aref *nup-files* fi) (list (first e) (third e) 1 (fourth e)))
               (incf *nup-nf*)
               (push (cons :file fi) refs))))))
      (let ((ordered (nreverse refs)))
        (setf (aref *nup-dirs* idx) (list name ordered))
        (values idx ordered)))))

(defun nup-pool-layout (names)
  "offsets of NAMES in the pool, pool bytes and pool size"
  (let ((off 0) (offs nil) (bytes nil))
    (dolist (nm names)
      (push off offs)
      (dotimes (i (length nm))
        (push (char-code (char nm i)) bytes))
      (incf off (length nm)))
    (values (nreverse offs) (nreverse bytes) off)))

(defun nup-build (pkgs)
  "the NUP archive of PKGS as a byte list"
  (let ((*nup-dirs* (make-array 64 :initial-element nil))
        (*nup-files* (make-array 128 :initial-element nil))
        (*nup-nd* 0)
        (*nup-nf* 0)
        (npk (length pkgs))
        (infos nil))
    (dolist (p pkgs)
      (multiple-value-bind (root refs)
          (nup-build-dir (if (= (third p) 0) "base" "update")
                         (list (list "exefs" :dir (fifth p))
                               (list "romfs" :dir (sixth p))))
        (push (list (first p) (second p) (third p) (fourth p)
                    root (cdr (first refs)) (cdr (second refs)))
              infos)))
    (setq infos (nreverse infos))
    (let* ((all-names (append
                       (loop for i below *nup-nd* collect (first (aref *nup-dirs* i)))
                       (loop for i below *nup-nf* collect (first (aref *nup-files* i)))))
           (noffs nil)
           (pbytes nil)
           (psize 0))
      (multiple-value-setq (noffs pbytes psize) (nup-pool-layout all-names))
      (let* ((doffs (subseq noffs 0 *nup-nd*))
             (foffs (subseq noffs *nup-nd*))
             (nchild 0))
        (dotimes (i *nup-nd*) (incf nchild (length (second (aref *nup-dirs* i)))))
        (let* ((pool-off (+ #x30 (* npk #x40) (* *nup-nd* #x18) (* *nup-nf* #x50) (* nchild 4)))
               (toc-size (+ pool-off psize))
               (blob-off (align16 (+ #x80 toc-size)))
               (blob nil)
               (rel 0)
               (fparams nil))
          (dotimes (fi *nup-nf*)
            (let* ((f (aref *nup-files* fi))
                   (name (first f))
                   (content (second f))
                   (codec (third f))
                   (enc (fourth f))
                   (size (length content))
                   (eo 0)
                   (es 0))
              (when (> size 0)
                (let ((padded (align16 rel)))
                  (when (> padded rel)
                    (setq blob (append blob (zeros (- padded rel))) rel padded)))
                (setq eo (+ blob-off rel)
                      es (length enc)
                      blob (append blob enc)
                      rel (+ rel es)))
              (push (list (nth fi foffs) (length name) size eo es
                          (sha-list content) codec)
                    fparams)))
          (setq fparams (nreverse fparams))
          (let ((dparams nil)
                (kids nil)
                (first 0))
            (dotimes (di *nup-nd*)
              (let* ((d (aref *nup-dirs* di))
                     (name (first d))
                     (refs (second d))
                     (count (length refs)))
                (push (list (nth di doffs) (length name) first count) dparams)
                (dolist (r refs)
                  (if (eq (car r) :dir)
                      (setq kids (append kids (le32 (cdr r))))
                      (setq kids (append kids (le32 (+ *nup-nd* (cdr r)))))))
                (setq first (+ first count))))
            (setq dparams (nreverse dparams))
            (let ((pkg-bytes nil)
                  (dir-bytes nil)
                  (file-bytes nil))
              (dolist (p infos)
                (setq pkg-bytes
                      (append pkg-bytes
                              (le64 (first p)) (le32 (fifth p)) (le32 (sixth p))
                              (le32 (seventh p)) (le32 (second p))
                              (list (third p) (fourth p)) (le16 0) (le32 0)
                              (le64 0) (le32 0) (zeros 20))))
              (dolist (d dparams)
                (setq dir-bytes
                      (append dir-bytes
                              (le32 (first d)) (le32 (second d))
                              (le32 (third d)) (le32 (fourth d)) (le64 0))))
              (dolist (f fparams)
                (setq file-bytes
                      (append file-bytes
                              (le32 (first f)) (le32 (second f))
                              (le64 (third f)) (le64 (fourth f)) (le64 (fifth f))
                              (sixth f) (list (seventh f)) (list 0) (le16 0) (zeros 12))))
              (let ((toc (append
                          (le32 #x01434F54) (le32 npk)
                          (le64 *nup-nd*) (le64 *nup-nf*)
                          (le64 pool-off) (le64 psize) (le64 0)
                          pkg-bytes dir-bytes file-bytes kids pbytes)))
                (check "the synthetic TOC has its planned size" (= (length toc) toc-size))
                (let* ((toc-sha (sha-list toc))
                       (file-size (+ blob-off (length blob)))
                       (super (append
                               (list 78 85 80 1) (le16 #x80) (le16 1)
                               (le64 #x80) (le64 toc-size) toc-sha
                               (le64 blob-off) (le64 file-size) (le32 npk) (le32 0)
                               (zeros 16) (zeros 32)))
                       (gap (- blob-off (+ #x80 toc-size))))
                  (check "the synthetic superblock is 0x80 bytes" (= (length super) #x80))
                  (append super toc (zeros gap) blob))))))))))

(defun flip-byte (bytes index)
  (let ((copy (copy-list bytes)))
    (setf (nth index copy) (logxor 1 (nth index copy)))
    copy))

;;; ---- the fixture ExeFS, the tiny RomFS trees and the archives ---------------------------------

(dolist (f '("main.npdm" "rtld" "main" "subsdk0"))
  (ref-host-file-put (concatenate 'string "/exefs/" f)
                     (real-bytes (concatenate 'string *fix-dir* "/exefs/" f))))

(defun file-bytes (path)
  (real-bytes (concatenate 'string *fix-dir* "/exefs/" path)))

(defvar *npdm-bytes* (file-bytes "main.npdm"))
(defvar *rtld-bytes* (file-bytes "rtld"))
(defvar *main-bytes* (file-bytes "main"))
(defvar *sub-bytes* (file-bytes "subsdk0"))
(defvar *exefs-entries*
  (list (list "main" :file *main-bytes*)
        (list "main.npdm" :file *npdm-bytes*)
        (list "rtld" :file *rtld-bytes*)
        (list "subsdk0" :file *sub-bytes*)))

(defvar *first-file* (bytes-of "the first file"))
(defvar *c-bytes* (bytes-of "c"))
(defvar *hello-bytes* (bytes-of "hello"))
;; a zstd frame of one raw block: magic, descriptor (single segment), content size 5, last raw block of 5 bytes
(defvar *hello-zstd* (list #x28 #xB5 #x2F #xFD #x20 5 #x29 0 0 104 101 108 108 111))

(defvar *base-romfs*
  (list (list "a.txt" :file (bytes-of "old a"))
        (list "b" :dir (list (list "c.txt" :file *c-bytes*)))
        (list "z.txt" :zstd *hello-bytes* *hello-zstd*)))
(defvar *update-romfs*
  (list (list "a.txt" :file *first-file*)))

(defvar *good-nup*
  (nup-build
   (list (list #x0400486024DEC000 65536 0 0 *exefs-entries* *base-romfs*)
         (list #x0400486024DEC800 131072 1 0 *exefs-entries* *update-romfs*))))
(defvar *bad-toc-nup* (flip-byte *good-nup* (+ #x80 #x30)))
(defvar *bad-file-nup* (flip-byte *good-nup* (- (length *good-nup*) 1)))

(ref-host-file-put "/nup/test.nup" *good-nup*)
(ref-host-file-put "/nup/bad-toc.nup" *bad-toc-nup*)
(ref-host-file-put "/nup/bad-file.nup" *bad-file-nup*)

;;; ---- the folder's ExeFS and RomFS, the references ------------------------------------------

(defun modules ()
  (loop for m below *mod-count*
        collect (list (aref *mod-base* m) (aref *mod-size* m)
                      (loop for i below (aref *mod-size* m)
                            collect (wr8 (+ (aref *mod-base* m) i))))))

(stage-reset)
(multiple-value-bind (p n) (stage-string "/exefs")
  (check "the fixture ExeFS loads" (= (program-load-image p n) fmt-ok)))
(defvar *folder-modules* (modules))

(ref-host-file-put "/game/romfs/a.txt" *first-file*)
(ref-host-file-put "/game/romfs/b/c.txt" *c-bytes*)
(ref-host-file-put "/game/romfs/z.txt" *hello-bytes*)
(stage-reset)
(multiple-value-bind (p n) (stage-string "/game")
  (os.horizon.fs:romfs-init p n))
(defvar *expected-romfs* (romfs-image))
(check "the folder's RomFS builds" (listp *expected-romfs*))

;;; ---- the archive ----------------------------------------------------------------------------

(stage-reset)
(multiple-value-bind (p n) (stage-string "/nup/test.nup")
  (check "the NUP loads" (= (program-load-image p n) fmt-ok)))
(check "the program kind is NUP" (= *program-kind* +program-nup+))
(check "the NUP's ExeFS modules are the folder's, byte for byte"
       (equal (modules) *folder-modules*))
(check "the NUP's RomFS is the folder's build, the update over the base, zstd decoded"
       (progn (os.horizon.fs:romfs-init-nup)
              (equal (romfs-image) *expected-romfs*)))
(check "a damaged TOC is refused" (progn
  (stage-reset)
  (multiple-value-bind (p n) (stage-string "/nup/bad-toc.nup")
    (and (/= (program-load-image p n) fmt-ok) (= (nup-active-p) 0)))))
(check "a damaged file is refused when its bytes are read" (progn
  (stage-reset)
  (multiple-value-bind (p n) (stage-string "/nup/bad-file.nup")
    (let ((r (program-load-image p n)))
      (and (= r fmt-ok)
           (progn (os.horizon.fs:romfs-init-nup)
                  (eq (romfs-image) :error)))))))
(format t "~D failure~:P~%" *fails*)
