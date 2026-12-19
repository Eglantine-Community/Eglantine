;;;; nup.lisp - Eglantine's NUP archive read in place: packages, a virtual ExeFS, and a RomFS.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; A NUP holds a base program, its updates and add-on content in one file:
;;;; a 0x80-byte superblock (magic "NUP\x01", the TOC's offset/size/SHA-256,
;;;; the blob's offset and the file size), a TOC (packages, folders, files,
;;;; children and the name pool) and file extents in the blob region, raw or
;;;; one zstd frame. The TOC's SHA-256 and every file's SHA-256 are checked
;;;; against the archive before its bytes are used (the TOC on open, a file
;;;; when it is first read; a decompressed extent is spilled to a temporary
;;;; file so later reads do not decompress it again).
;;;; The selected program is the launch program (or the lowest one), its
;;;; newest update's ExeFS and its RomFS with the update's RomFS overlaid.

(in-package :os.horizon)

(defconstant +nup-no-dir+ #xFFFFFFFF)
(defconstant nup-max-packages 4096)
(defconstant nup-chunk #x10000)
(defconstant nup-spill-max 512)
(defconstant nup-digest-bytes 32)

(declaim (type u32 *nup-active* *nup-toc* *nup-toc-size* *nup-pkg-count* *nup-dir-count*
               *nup-file-count* *nup-child-count* *nup-pkgs* *nup-dirs* *nup-files* *nup-children*
               *nup-pool* *nup-pool-size* *nup-verified* *nup-exefs-dir* *nup-base-romfs*
               *nup-update-romfs* *nup-staged-size* *nup-spill-dir-len* *nup-said* *nup-spill-file*)
         (type u64 *nup-file-size* *nup-toc-offset* *nup-blob-offset*)
         (type (signed-byte 32) *nup-h* *nup-spill-h* *nup-error* *nup-base-pkg* *nup-update-pkg*)
         (type (simple-array u8 (512)) *nup-spill-dir*)
         (type (simple-array u8 (32)) *nup-expect-sha*)
         (type (simple-array (unsigned-byte 32) (8)) *nup-sha-h*))

(defparameter *nup-active* 0)
(defparameter *nup-h* -1)
(defparameter *nup-file-size* 0)
(defparameter *nup-toc-offset* 0)
(defparameter *nup-toc-size* 0)
(defparameter *nup-blob-offset* 0)
(defparameter *nup-pkg-count* 0)
(defparameter *nup-dir-count* 0)
(defparameter *nup-file-count* 0)
(defparameter *nup-child-count* 0)
(defparameter *nup-toc* 0)
(defparameter *nup-pkgs* 0)
(defparameter *nup-dirs* 0)
(defparameter *nup-files* 0)
(defparameter *nup-children* 0)
(defparameter *nup-pool* 0)
(defparameter *nup-pool-size* 0)
(defparameter *nup-verified* 0)
(defparameter *nup-exefs-dir* +nup-no-dir+)
(defparameter *nup-base-romfs* +nup-no-dir+)
(defparameter *nup-update-romfs* +nup-no-dir+)
(defparameter *nup-base-pkg* -1)
(defparameter *nup-update-pkg* -1)
(defparameter *nup-error* 0)
(defparameter *nup-staged-size* 0)
(defparameter *nup-spill-h* -1)
(defparameter *nup-spill-file* #xFFFFFFFF)
(defparameter *nup-spill-dir* (make-array 512 :element-type 'u8 :initial-element 0))
(defparameter *nup-spill-dir-len* 0)
(defparameter *nup-said* 0)
(defparameter *nup-expect-sha* (make-array 32 :element-type 'u8 :initial-element 0))
(defparameter *nup-sha-h* (make-array 8 :element-type '(unsigned-byte 32) :initial-element 0))

;;; ---- little-endian fields ----------------------------------------------------------------

(defun nup-u16 (ea)
  (declare (type u32 ea))
  (mem-read 16 ea :le))

(defun nup-u32 (ea)
  (declare (type u32 ea))
  (mem-read 32 ea :le))

(defun nup-u64 (ea)
  (declare (type u32 ea))
  (mem-read 64 ea :le))

(defun nup-pkg-ea (i off)
  (declare (type u32 i off))
  (wrap 32 (+ *nup-pkgs* (+ (* i #x40) off))))

(defun nup-dir-ea (d off)
  (declare (type u32 d off))
  (wrap 32 (+ *nup-dirs* (+ (* d #x18) off))))

(defun nup-file-ea (fi off)
  (declare (type u32 fi off))
  (wrap 32 (+ *nup-files* (+ (* fi #x50) off))))

(defun nup-pkg-title (i) (declare (type u32 i)) (nup-u64 (nup-pkg-ea i 0)))
(defun nup-pkg-root (i) (declare (type u32 i)) (nup-u32 (nup-pkg-ea i 8)))
(defun nup-pkg-exefs (i) (declare (type u32 i)) (nup-u32 (nup-pkg-ea i 12)))
(defun nup-pkg-romfs (i) (declare (type u32 i)) (nup-u32 (nup-pkg-ea i 16)))
(defun nup-pkg-version (i) (declare (type u32 i)) (nup-u32 (nup-pkg-ea i 20)))
(defun nup-pkg-kind (i) (declare (type u32 i)) (mem-read 8 (nup-pkg-ea i 24)))
(defun nup-pkg-flags (i) (declare (type u32 i)) (mem-read 8 (nup-pkg-ea i 25)))
(defun nup-pkg-meta-off (i) (declare (type u32 i)) (nup-u64 (nup-pkg-ea i 32)))
(defun nup-pkg-meta-size (i) (declare (type u32 i)) (nup-u32 (nup-pkg-ea i 40)))

(defun nup-file-size (fi)
  "the uncompressed size of file node FI"
  (declare (type u32 fi))
  (nup-u64 (nup-file-ea fi 8)))

(defun nup-file-extent-off (fi)
  (declare (type u32 fi))
  (nup-u64 (nup-file-ea fi 16)))

(defun nup-file-extent-size (fi)
  (declare (type u32 fi))
  (nup-u64 (nup-file-ea fi 24)))

(defun nup-file-sha-ea (fi)
  (declare (type u32 fi))
  (nup-file-ea fi 32))

(defun nup-file-codec (fi)
  (declare (type u32 fi))
  (mem-read 8 (nup-file-ea fi 64)))

(defun nup-dir-first (d) (declare (type u32 d)) (nup-u32 (nup-dir-ea d 8)))
(defun nup-dir-count-of (d) (declare (type u32 d)) (nup-u32 (nup-dir-ea d 12)))

(defun nup-name-ea (node)
  "the flat address of directory or file NODE's name in the pool"
  (declare (type u32 node))
  (if (< node *nup-dir-count*)
      (wrap 32 (+ *nup-pool* (nup-u32 (nup-dir-ea node 0))))
      (wrap 32 (+ *nup-pool* (nup-u32 (nup-file-ea (- node *nup-dir-count*) 0))))))

(defun nup-node-name-len (node)
  (declare (type u32 node))
  (if (< node *nup-dir-count*)
      (nup-u32 (nup-dir-ea node 4))
      (nup-u32 (nup-file-ea (- node *nup-dir-count*) 4))))

(defun nup-node-dir-p (node)
  (declare (type u32 node))
  (if (< node *nup-dir-count*) 1 0))

(defun nup-node-file-index (node)
  (declare (type u32 node))
  (- node *nup-dir-count*))

(defun nup-file-index-of-name (name nlen fi)
  "1 when file node FI's name is the NLEN bytes at NAME, else 0"
  (declare (type u32 name nlen fi))
  (let ((nl (nup-u32 (nup-file-ea fi 4))) (ea (nup-node-name-ea (+ fi *nup-dir-count*))))
    (declare (type u32 nl ea))
    (if (/= nl nlen)
        0
        (let ((i 0))
          (declare (type u32 i))
          (loop while (< i nl) do
            (when (/= (mem-read 8 (+ ea i)) (mem-read 8 (+ name i)))
              (return-from nup-file-index-of-name 0))
            (setq i (+ i 1)))
          1))))

;;; ---- public accessors used by the RomFS builder -------------------------------------------

(defun nup-active-p ()
  *nup-active*)

(defun nup-base-romfs-dir ()
  *nup-base-romfs*)

(defun nup-update-romfs-dir ()
  *nup-update-romfs*)

(defun nup-dir-child-count (d)
  (declare (type u32 d))
  (if (< d *nup-dir-count*) (nup-dir-count-of d) 0))

(defun nup-dir-child (d k)
  "child K (0-based) of directory D's children array"
  (declare (type u32 d k))
  (let ((first (nup-dir-first d)))
    (declare (type u32 first))
    (nup-u32 (wrap 32 (+ *nup-children* (* (wrap 32 (+ first k)) 4))))))

(defun nup-node-name-length (node)
  (declare (type u32 node))
  (nup-node-name-len node))

(defun nup-node-name-address (node)
  (declare (type u32 node))
  (nup-name-ea node))

(defun nup-node-file (node)
  (declare (type u32 node))
  (nup-node-file-index node))

;;; ---- bytes, names and SHA-256 --------------------------------------------------------------

(defun nup-flat-bytes-equal (a b n)
  (declare (type u32 a b n))
  (let ((i 0))
    (declare (type u32 i))
    (loop while (< i n) do
      (when (/= (mem-read 8 (+ a i)) (mem-read 8 (+ b i))) (return-from nup-flat-bytes-equal 0))
      (setq i (+ i 1)))
    1))

(defun nup-sha-eq-expect (digest)
  (declare (type u32 digest))
  (let ((i 0))
    (declare (type u32 i))
    (loop while (< i 32) do
      (when (/= (mem-read 8 (+ digest i)) (aref *nup-expect-sha* i)) (return-from nup-sha-eq-expect 0))
      (setq i (+ i 1)))
    1))

(defun nup-sha-eq-file (digest exp-ea)
  (declare (type u32 digest exp-ea))
  (nup-flat-bytes-equal digest exp-ea 32))

(defun nup-flat-sha-eq (ea n exp-ea)
  "1 when the SHA-256 of the N flat bytes at EA is the 32 bytes at EXP-EA"
  (declare (type u32 ea n exp-ea))
  (if (> n #x7FFFFFFF)
      0
      (let ((top *stage-top*) (dig (stage-alloc 32)) (ok 0))
        (declare (type u32 top dig) (type u32 ok))
        (when (/= dig 0)
          (sha256-message ea n dig)
          (setq ok (nup-sha-eq-file dig exp-ea)))
        (setq *stage-top* top)
        ok)))

(defun nup-stream-sha-eq (h off size exp-ea)
  "1 when the SHA-256 of SIZE bytes at OFF of host file H is the 32 bytes at flat EXP-EA"
  (declare (type u32 h exp-ea) (type u64 off size))
  (let ((top *stage-top*) (buf (stage-alloc nup-chunk)) (ok 0) (good 0))
    (declare (type u32 top buf) (type u32 ok good))
    (when (/= buf 0)
      (let ((done 0) (left (floor size 64)) (rem (- size (* (floor size 64) 64))))
        (declare (type u64 done left rem))
        (setq good 1)
        (sha256-init *nup-sha-h*)
        (loop while (and (= good 1) (> left 0)) do
          (let ((nb (wrap 32 (min left 1024))) (bytes (wrap 32 (* 64 (min left 1024)))))
            (declare (type u32 nb bytes))
            (if (/= (host-file-read h (+ off done) buf bytes) bytes)
                (setq good 0 left 0)
                (progn
                  (dotimes (b nb)
                    (sha256-block *nup-sha-h* (wrap 32 (+ buf (* b 64)))))
                  (setq done (+ done bytes) left (- left nb))))))
        ;; rem is at most 63 bytes: the padding fits in buf's first 128 bytes
        (when (= good 1)
          (dotimes (k 128) (mem-write 8 (+ buf k) 0))
          (let ((r32 (wrap 32 rem)))
            (declare (type u32 r32))
            (if (and (> r32 0)
                     (/= (host-file-read h (+ off done) buf r32) r32))
                (setq good 0)
                (progn
                  (mem-write 8 (+ buf r32) #x80)
                  (let ((blocks (if (< r32 56) 1 2)) (bits (wrap 64 (* 8 size))))
                    (declare (type u32 blocks) (type u64 bits))
                    (dotimes (k 8)
                      (mem-write 8 (- (+ buf (* 64 blocks)) 1 k) (ldb (byte 8 (* 8 k)) bits)))
                    (dotimes (b blocks)
                      (sha256-block *nup-sha-h* (wrap 32 (+ buf (* 64 b)))))
                    (let ((out (wrap 32 (+ buf 256))))
                      (declare (type u32 out))
                      (dotimes (k 8)
                        (dotimes (j 4)
                          (mem-write 8 (+ out (* k 4) j)
                                     (ldb (byte 8 (- 24 (* 8 j))) (aref *nup-sha-h* k)))))
                      (setq ok (nup-sha-eq-file out exp-ea)))))))))
      (setq *stage-top* top))
    ok))

(defun nup-verified-p (fi)
  (declare (type u32 fi))
  (if (or (= *nup-verified* 0) (>= fi *nup-file-count*))
      0
      (if (/= (logand (mem-read 8 (+ *nup-verified* (ash fi -3))) (ash 1 (logand fi 7))) 0) 1 0)))

(defun nup-verify-set (fi)
  (declare (type u32 fi))
  (when (and (/= *nup-verified* 0) (< fi *nup-file-count*))
    (let ((ea (wrap 32 (+ *nup-verified* (ash fi -3)))))
      (declare (type u32 ea))
      (mem-write 8 ea (logior (mem-read 8 ea) (ash 1 (logand fi 7))))))
  nil)

(defun nup-name-equal (a alen b blen)
  (declare (type u32 a alen b blen))
  (if (/= alen blen)
      0
      (let ((i 0))
        (declare (type u32 i))
        (loop while (< i alen) do
          (when (/= (mem-read 8 (+ a i)) (mem-read 8 (+ b i)))
            (return-from nup-name-equal 0))
          (setq i (+ i 1)))
        1)))

(defun nup-log-bad (fi kind)
  "say that file FI failed a check, KIND 1 its SHA-256, 2 no spill directory, 3 zstd decode or SHA-256 (at most 8)"
  (declare (type u32 fi kind))
  (when (< *nup-said* 8)
    (say-on 0 "nup: file #" (udec fi) " ("
            (text (nup-name-ea (+ fi *nup-dir-count*)) (nup-node-name-len (+ fi *nup-dir-count*)))
            "): ")
    (case kind
      (2 (say 0 "no temporary directory for its compressed data"))
      (3 (say 0 "zstd decode or SHA-256 mismatch"))
      (t (say 0 "SHA-256 mismatch")))
    (setq *nup-said* (+ *nup-said* 1)))
  nil)

;;; ---- resetting and parsing ----------------------------------------------------------------

(defun nup-reset ()
  (when (>= *nup-h* 0) (host-file-close (wrap 32 *nup-h*)))
  (when (>= *nup-spill-h* 0) (host-file-close (wrap 32 *nup-spill-h*)))
  (setq *nup-active* 0 *nup-h* -1 *nup-spill-h* -1 *nup-spill-file* #xFFFFFFFF
        *nup-file-size* 0 *nup-toc-offset* 0 *nup-toc-size* 0 *nup-blob-offset* 0
        *nup-pkg-count* 0 *nup-dir-count* 0 *nup-file-count* 0 *nup-child-count* 0
        *nup-toc* 0 *nup-pkgs* 0 *nup-dirs* 0 *nup-files* 0 *nup-children* 0 *nup-pool* 0
        *nup-pool-size* 0 *nup-verified* 0 *nup-exefs-dir* +nup-no-dir+
        *nup-base-romfs* +nup-no-dir+ *nup-update-romfs* +nup-no-dir+
        *nup-base-pkg* -1 *nup-update-pkg* -1 *nup-error* fmt-ok *nup-staged-size* 0 *nup-said* 0)
  nil)

(defun nup-file-p (p n)
  "1 when the host file named by the N bytes at P starts with the NUP magic"
  (declare (type u32 p n))
  (let ((h (host-file-open p n)))
    (declare (type (signed-byte 32) h))
    (if (< h 0)
        0
        (let ((top *stage-top*) (b (stage-alloc 4)) (ok 0))
          (declare (type u32 top b) (type u32 ok))
          (when (and (/= b 0) (= (host-file-read (wrap 32 h) 0 b 4) 4)
                     (= (mem-read 8 b) 78) (= (mem-read 8 (+ b 1)) 85)
                     (= (mem-read 8 (+ b 2)) 80) (= (mem-read 8 (+ b 3)) 1))
            (setq ok 1))
          (host-file-close (wrap 32 h))
          (setq *stage-top* top)
          ok))))

(defun nup-read-super (h fs)
  (declare (type u32 h) (type (signed-byte 64) fs))
  (let ((top *stage-top*) (b (stage-alloc #x80)) (r fmt-ok))
    (declare (type u32 top b) (type (signed-byte 32) r))
    (cond
      ((= b 0) (setq r fmt-e-space))
      ((/= (host-file-read h 0 b #x80) #x80) (setq r fmt-e-io))
      (t
       (let ((magic (logior (mem-read 8 b) (ash (mem-read 8 (+ b 1)) 8)
                            (ash (mem-read 8 (+ b 2)) 16) (ash (mem-read 8 (+ b 3)) 24)))
             (hsize (nup-u16 (+ b 4)))
             (flags (nup-u32 (+ b #x4C)))
             (toc-off (nup-u64 (+ b 8)))
             (toc-sz (nup-u64 (+ b 16)))
             (blob-off (nup-u64 (+ b 56)))
             (file-sz (nup-u64 (+ b 64)))
             (pkgc (nup-u32 (+ b 72))))
         (declare (type u32 magic hsize flags pkgc) (type u64 toc-off toc-sz blob-off file-sz))
         (cond
           ((or (/= magic #x0150554E) (< hsize #x80) (/= flags 0)) (setq r fmt-e-format))
           ((or (= pkgc 0) (> pkgc nup-max-packages)) (setq r fmt-e-format))
           ((or (< fs 0) (/= file-sz (wrap 64 fs)) (< toc-off #x80) (> blob-off file-sz)
                (> toc-off blob-off) (> toc-sz (- blob-off toc-off))
                (/= (logand blob-off #xF) 0) (> toc-sz #xFFFFFFFF))
            (setq r fmt-e-format))
           (t
            (dotimes (i 32) (setf (aref *nup-expect-sha* i) (mem-read 8 (+ b 24 i))))
            (setq *nup-file-size* file-sz *nup-toc-offset* toc-off
                  *nup-toc-size* (wrap 32 toc-sz) *nup-blob-offset* blob-off
                  *nup-pkg-count* pkgc))))))
    (setq *stage-top* top)
    r))

(defun nup-set-toc-pointers (toc tocsz)
  (declare (type u32 toc tocsz))
  (let* ((pkgc *nup-pkg-count*)
         (dirs64 (nup-u64 (+ toc 8)))
         (files64 (nup-u64 (+ toc 16)))
         (pooloff (nup-u64 (+ toc 24)))
         (poolsz (nup-u64 (+ toc 32))))
    (declare (type u32 pkgc) (type u64 dirs64 files64 pooloff poolsz))
    (cond
      ((or (/= (nup-u32 toc) #x01434F54) (/= (nup-u32 (+ toc 4)) pkgc) (= pkgc 0))
       fmt-e-format)
      ((or (> dirs64 (floor tocsz #x18)) (> files64 (floor tocsz #x50))
           (> dirs64 #x7FFFFFFF) (> files64 #x7FFFFFFF))
       fmt-e-format)
      (t
       (let* ((needed (+ #x30 (* pkgc #x40) (* dirs64 #x18) (* files64 #x50)))
              (children (if (>= pooloff needed) (- pooloff needed) 0)))
         (declare (type u64 needed children))
         (cond
           ((or (> needed tocsz) (< pooloff needed) (> pooloff tocsz)
                (> poolsz (- tocsz pooloff)) (/= (logand children 3) 0)
                (> children #x7FFFFFFF))
            fmt-e-format)
           (t
            (let* ((d32 (wrap 32 dirs64)) (f32 (wrap 32 files64))
                   (o32 (wrap 32 pooloff)) (p32 (wrap 32 poolsz))
                   (c32 (wrap 32 (floor children 4)))
                   (pkg-base (wrap 32 (+ toc #x30)))
                   (dirs-base (wrap 32 (+ pkg-base (* pkgc #x40))))
                   (files-base (wrap 32 (+ dirs-base (* d32 #x18))))
                   (child-base (wrap 32 (+ toc #x30 (* pkgc #x40) (* d32 #x18) (* f32 #x50))))
                   (pool-base (wrap 32 (+ toc o32))))
              (declare (type u32 d32 f32 o32 p32 c32 pkg-base dirs-base files-base child-base pool-base))
              (setq *nup-toc* toc *nup-pkg-count* pkgc *nup-dir-count* d32 *nup-file-count* f32
                    *nup-pool-size* p32 *nup-child-count* c32 *nup-pkgs* pkg-base
                    *nup-dirs* dirs-base *nup-files* files-base *nup-children* child-base
                    *nup-pool* pool-base)
              fmt-ok))))))))

(defun nup-load-toc (h)
  (declare (type u32 h))
  (let ((top *stage-top*) (r fmt-ok) (toc 0) (ts *nup-toc-size*))
    (declare (type u32 top toc ts) (type (signed-byte 32) r))
    (cond
      ((= ts 0) (setq r fmt-e-format))
      ((> ts (- (+ stage-base stage-size) top)) (setq r fmt-e-space))
      ((= (setq toc (stage-alloc ts)) 0) (setq r fmt-e-space))
      ((/= (host-file-read h *nup-toc-offset* toc ts) ts) (setq r fmt-e-io))
      (t
       (let ((after *stage-top*) (dig (stage-alloc 32)))
         (declare (type u32 after dig))
         (if (= dig 0)
             (setq r fmt-e-space)
             (progn
               (sha256-message toc ts dig)
               (when (= (nup-sha-eq-expect dig) 0)
                 (say 0 "nup: TOC SHA-256 mismatch: the archive is damaged")
                 (setq r fmt-e-decrypt))))
         (setq *stage-top* after)
         (when (= r fmt-ok) (setq r (nup-set-toc-pointers toc ts))))))
    (when (/= r fmt-ok) (setq *stage-top* top))
    r))

(defun nup-validate-dir (d state depth)
  (declare (type u32 d state depth))
  (when (> depth 128) (return-from nup-validate-dir 1))
  (when (= (mem-read 8 (+ state d)) 1) (return-from nup-validate-dir 1))
  (when (= (mem-read 8 (+ state d)) 2) (return-from nup-validate-dir 0))
  (mem-write 8 (+ state d) 1)
  (let ((first (nup-dir-first d)) (count (nup-dir-count-of d)))
    (declare (type u32 first count))
    (dotimes (k count)
      (let ((ch (nup-u32 (wrap 32 (+ *nup-children* (* (wrap 32 (+ first k)) 4))))))
        (declare (type u32 ch))
        (when (and (< ch *nup-dir-count*)
                   (/= (nup-validate-dir ch state (+ depth 1)) 0))
          (return-from nup-validate-dir 1)))))
  (mem-write 8 (+ state d) 2)
  0)

(defun nup-validate-records ()
  (let ((r fmt-ok) (d 0))
    (declare (type (signed-byte 32) r) (type u32 d))
    ;; packages
    (loop while (and (= r fmt-ok) (< d *nup-pkg-count*)) do
      (let ((kind (nup-pkg-kind d)) (flags (nup-pkg-flags d)) (root (nup-pkg-root d))
            (exefs (nup-pkg-exefs d)) (romfs (nup-pkg-romfs d)))
        (declare (type u8 kind flags) (type u32 root exefs romfs))
        (when (or (> kind 2) (/= (logand flags #xFA) 0) (>= root *nup-dir-count*)
                  (and (/= exefs +nup-no-dir+) (>= exefs *nup-dir-count*))
                  (and (/= romfs +nup-no-dir+) (>= romfs *nup-dir-count*)))
          (setq r fmt-e-format)))
      (setq d (+ d 1)))
    ;; folders
    (setq d 0)
    (loop while (and (= r fmt-ok) (< d *nup-dir-count*)) do
      (let ((no (nup-u32 (nup-dir-ea d 0))) (nl (nup-u32 (nup-dir-ea d 4)))
            (first (nup-dir-first d)) (count (nup-dir-count-of d)))
        (declare (type u32 no nl first count))
        (when (or (> (+ (wrap 64 no) nl) *nup-pool-size*)
                  (> count *nup-child-count*)
                  (> (wrap 64 first) (- (wrap 64 *nup-child-count*) count)))
          (setq r fmt-e-format)))
      (setq d (+ d 1)))
    ;; files
    (setq d 0)
    (loop while (and (= r fmt-ok) (< d *nup-file-count*)) do
      (let ((no (nup-u32 (nup-file-ea d 0))) (nl (nup-u32 (nup-file-ea d 4)))
            (size (nup-file-size d)) (eo (nup-file-extent-off d))
            (es (nup-file-extent-size d)) (codec (nup-file-codec d))
            (cflags (mem-read 8 (nup-file-ea d 65))))
        (declare (type u32 no nl) (type u64 size eo es) (type u8 codec cflags))
        (when (or (> (+ (wrap 64 no) nl) *nup-pool-size*) (> codec 1) (/= cflags 0))
          (setq r fmt-e-format))
        (when (and (= r fmt-ok) (= size 0) (or (/= eo 0) (/= es 0)))
          (setq r fmt-e-format))
        (when (and (= r fmt-ok) (/= size 0)
                   (or (= es 0) (< eo *nup-blob-offset*) (/= (logand eo #xF) 0)
                       (> eo *nup-file-size*) (> es (- *nup-file-size* eo))
                       (and (= codec 0) (< es size))))
          (setq r fmt-e-format)))
      (setq d (+ d 1)))
    ;; children array
    (setq d 0)
    (let ((total (+ *nup-dir-count* *nup-file-count*)))
      (declare (type u32 total))
      (loop while (and (= r fmt-ok) (< d *nup-child-count*)) do
        (when (>= (nup-u32 (wrap 32 (+ *nup-children* (* d 4)))) total)
          (setq r fmt-e-format))
        (setq d (+ d 1))))
    ;; directory tree (cycles and depth)
    (when (= r fmt-ok)
      (let ((top *stage-top*) (state (stage-alloc *nup-dir-count*)))
        (declare (type u32 top state))
        (if (= state 0)
            (setq r fmt-e-space)
            (progn
              (dotimes (i *nup-dir-count*) (mem-write 8 (+ state i) 0))
              (setq d 0)
              (loop while (and (= r fmt-ok) (< d *nup-dir-count*)) do
                (when (and (= (mem-read 8 (+ state d)) 0)
                           (/= (nup-validate-dir d state 0) 0))
                  (setq r fmt-e-format))
                (setq d (+ d 1)))
              (setq *stage-top* top)))))
    r))

(defun nup-name-romfs-p (ea len)
  (declare (type u32 ea len))
  (if (and (= len 5)
           (= (logand (mem-read 8 ea) #xDF) 82)
           (= (logand (mem-read 8 (+ ea 1)) #xDF) 79)
           (= (logand (mem-read 8 (+ ea 2)) #xDF) 77)
           (= (logand (mem-read 8 (+ ea 3)) #xDF) 70)
           (= (logand (mem-read 8 (+ ea 4)) #xDF) 83))
      1
      0))

(defun nup-resolve-sibling-romfs ()
  (dotimes (pi *nup-pkg-count*)
    (let ((kind (nup-pkg-kind pi)) (exefs (nup-pkg-exefs pi)) (romfs (nup-pkg-romfs pi)))
      (declare (type u8 kind) (type u32 exefs romfs))
      (when (and (/= kind 2) (/= exefs +nup-no-dir+) (= romfs +nup-no-dir+))
        (let ((found 0) (d 0))
          (declare (type u32 found d))
          (loop while (and (= found 0) (< d *nup-dir-count*)) do
            (let ((first (nup-dir-first d)) (count (nup-dir-count-of d)))
              (declare (type u32 first count))
              (when (and (<= first exefs)
                         (< (wrap 64 exefs) (+ (wrap 64 first) count)))
                (setq found 1)))
            (setq d (+ d 1)))
          (when (/= found 0)
            (setq d (- d 1))
            (let ((first (nup-dir-first d)) (count (nup-dir-count-of d)) (sib +nup-no-dir+) (k 0))
              (declare (type u32 first count sib k))
              (loop while (and (< k count) (= sib +nup-no-dir+)) do
                (let ((ch (nup-u32 (wrap 32 (+ *nup-children* (* (wrap 32 (+ first k)) 4))))))
                  (declare (type u32 ch))
                  (when (and (< ch *nup-dir-count*)
                             (/= (nup-name-romfs-p (nup-name-ea ch) (nup-node-name-len ch)) 0))
                    (setq sib ch)))
                (setq k (+ k 1)))
              (when (/= sib +nup-no-dir+)
                (mem-write 32 (nup-pkg-ea pi 16) sib :le))))))))
  nil)

(defun nup-has-base-title (tid)
  (declare (type u64 tid))
  (let ((found 0) (i 0))
    (declare (type u32 found i))
    (loop while (and (= found 0) (< i *nup-pkg-count*)) do
      (when (and (= (nup-pkg-kind i) 0) (= (nup-pkg-title i) tid)) (setq found 1))
      (setq i (+ i 1)))
    found))

(defun nup-program-id-p (tid)
  (declare (type u64 tid))
  (let ((found 0) (i 0))
    (declare (type u32 found i))
    (loop while (and (= found 0) (< i *nup-pkg-count*)) do
      (let ((k (nup-pkg-kind i)))
        (declare (type u8 k))
        (when (= (nup-pkg-title i) tid)
          (cond ((= k 0) (setq found 1))
                ((and (= k 1) (/= (logand (nup-pkg-flags i) 1) 0)
                      (= (nup-has-base-title tid) 0))
                 (setq found 1)))))
      (setq i (+ i 1)))
    found))

(defun nup-select-packages ()
  (let ((pcount 0) (have-min 0) (min-tid 0) (i 0))
    (declare (type u32 pcount have-min i) (type u64 min-tid))
    ;; unique program ids (base packages, and standalone updates without a base)
    (loop while (< i *nup-pkg-count*) do
      (let ((k (nup-pkg-kind i)))
        (declare (type u8 k))
        (when (or (= k 0) (and (= k 1) (/= (logand (nup-pkg-flags i) 1) 0)))
          (let ((tid (nup-pkg-title i)))
            (declare (type u64 tid))
            (when (nup-program-id-p tid)
              (let ((seen 0) (j 0))
                (declare (type u32 seen j))
                (loop while (and (= seen 0) (< j i)) do
                  (when (and (= (nup-pkg-title j) tid) (nup-program-id-p tid)) (setq seen 1))
                  (setq j (+ j 1)))
                (when (= seen 0)
                  (setq pcount (+ pcount 1))
                  (when (or (= have-min 0) (< tid min-tid))
                    (setq min-tid tid have-min 1))))))))
      (setq i (+ i 1)))
    (when (= pcount 0)
      (say 0 "nup: the archive has no program")
      (return-from nup-select-packages fmt-e-notfound))
    (let ((single (if (<= pcount 1) 1 0)) (launch 0) (found 0) (j 0))
      (declare (type u32 single found j) (type u64 launch))
      (setq launch min-tid)
      (loop while (and (= found 0) (< j *nup-pkg-count*)) do
        (let ((k (nup-pkg-kind j)))
          (declare (type u8 k))
          (when (and (/= k 2) (/= (logand (nup-pkg-flags j) 4) 0)
                     (/= (nup-program-id-p (nup-pkg-title j)) 0))
            (setq launch (nup-pkg-title j) found 1)))
        (setq j (+ j 1)))
      (let ((base -1) (update -1) (best-ver 0) (i2 0))
        (declare (type (signed-byte 32) base update) (type u32 best-ver i2))
        (loop while (< i2 *nup-pkg-count*) do
          (let ((k (nup-pkg-kind i2)) (ver (nup-pkg-version i2)) (tid (nup-pkg-title i2)))
            (declare (type u8 k) (type u32 ver) (type u64 tid))
            (cond
              ((= k 0)
               (when (and (= base -1) (or (= single 1) (= tid launch))) (setq base i2)))
              ((= k 1)
               (when (and (or (= single 1) (= tid launch))
                          (or (= update -1) (> ver best-ver)))
                 (setq update i2 best-ver ver)))))
          (setq i2 (+ i2 1)))
        (when (and (= base -1) (= update -1))
          (say 0 "nup: the archive's program has no base or update package")
          (return-from nup-select-packages fmt-e-notfound))
        (let ((exefs +nup-no-dir+) (bromfs +nup-no-dir+) (uromfs +nup-no-dir+))
          (declare (type u32 exefs bromfs uromfs))
          (when (and (>= update 0)
                     (/= (nup-pkg-exefs (wrap 32 update)) +nup-no-dir+)
                     (> (nup-dir-child-count (nup-pkg-exefs (wrap 32 update))) 0))
            (setq exefs (nup-pkg-exefs (wrap 32 update))))
          (when (and (= exefs +nup-no-dir+) (>= base 0)
                     (/= (nup-pkg-exefs (wrap 32 base)) +nup-no-dir+)
                     (> (nup-dir-child-count (nup-pkg-exefs (wrap 32 base))) 0))
            (setq exefs (nup-pkg-exefs (wrap 32 base))))
          (when (and (= exefs +nup-no-dir+) (>= update 0)
                     (/= (nup-pkg-exefs (wrap 32 update)) +nup-no-dir+))
            (setq exefs (nup-pkg-exefs (wrap 32 update))))
          (cond
            ((= exefs +nup-no-dir+)
             (say 0 "nup: the program has no ExeFS")
             fmt-e-notfound)
            (t
             (when (>= base 0)
               (when (/= (nup-pkg-romfs (wrap 32 base)) +nup-no-dir+)
                 (setq bromfs (nup-pkg-romfs (wrap 32 base)))))
             (when (>= update 0)
               (when (/= (nup-pkg-romfs (wrap 32 update)) +nup-no-dir+)
                 (setq uromfs (nup-pkg-romfs (wrap 32 update)))))
             (setq *nup-exefs-dir* exefs *nup-base-romfs* bromfs *nup-update-romfs* uromfs
                   *nup-base-pkg* base *nup-update-pkg* update)
             (say 1 "nup: program " (hex launch 16) ", base package " (dec base)
                  ", update package " (dec update))
             fmt-ok)))))))

(defun nup-prepare ()
  (let ((vbytes (ceiling *nup-file-count* 8)))
    (declare (type u32 vbytes))
    (let ((v (if (> *nup-file-count* 0) (stage-alloc vbytes) 0)))
      (declare (type u32 v))
      (cond
        ((and (> *nup-file-count* 0) (= v 0)) (return-from nup-prepare fmt-e-space))
        (t
         (when (> *nup-file-count* 0)
           (dotimes (i vbytes) (mem-write 8 (+ v i) 0)))
         (setq *nup-verified* v)))))
  (when (= *nup-spill-dir-len* 0)
    (if (= (host-setting-fresh-dir "NUP_SPILL") 0)
        (let ((i 0) (c 0))
          (declare (type u32 i) (type (signed-byte 32) c))
          (loop while (and (< i (- nup-spill-max 16)) (>= c 0)) do
            (setq c (host-setting-byte "NUP_SPILL" i))
            (when (>= c 0)
              (setf (aref *nup-spill-dir* i) (wrap 8 c))
              (setq i (+ i 1))))
          (setq *nup-spill-dir-len* i))
        ;; a process has one fresh directory (--deterministic's FS_ROOT may have taken it):
        ;; spill files directly under FS_ROOT, which exists whenever a setting names it
        (let ((i 0) (c 0))
          (declare (type u32 i) (type (signed-byte 32) c))
          (loop while (and (< i (- nup-spill-max 16)) (>= c 0)) do
            (setq c (host-setting-byte "FS_ROOT" i))
            (when (>= c 0)
              (setf (aref *nup-spill-dir* i) (wrap 8 c))
              (setq i (+ i 1))))
          (setq *nup-spill-dir-len* i))))
  fmt-ok)

(defun nup-open (p n)
  "open the NUP named by the N bytes at P, validate its TOC and select its program"
  (declare (type u32 p n))
  (nup-reset)
  (let ((base-top *stage-top*) (h (host-file-open p n)) (r fmt-ok) (fs 0))
    (declare (type u32 base-top) (type (signed-byte 32) h) (type (signed-byte 32) r)
             (type (signed-byte 64) fs))
    (cond
      ((< h 0)
       (say 0 "nup: " (text p n) " cannot be opened")
       (setq r fmt-e-io))
      (t
       (setq *nup-h* h fs (host-file-size (wrap 32 h)))
       (when (< fs 0) (setq r fmt-e-io))
       (when (= r fmt-ok) (setq r (nup-read-super (wrap 32 h) fs)))
       (when (= r fmt-ok) (setq r (nup-load-toc (wrap 32 h))))
       (when (= r fmt-ok) (setq r (nup-validate-records)))
       (when (= r fmt-ok)
         (nup-resolve-sibling-romfs)
         (setq r (nup-select-packages)))
       (when (= r fmt-ok) (setq r (nup-prepare)))
       (if (/= r fmt-ok)
           (progn
             (say 0 "nup: " (text p n) ": invalid archive (" (dec r) ")")
             (nup-reset)
             (setq *stage-top* base-top))
           (progn
             (setq *nup-active* 1 *nup-error* fmt-ok)
             (say 1 "nup: " (text p n) ": " (udec *nup-pkg-count*) " package(s), "
                  (udec *nup-dir-count*) " folders, " (udec *nup-file-count*) " files")))))
    (setq *nup-error* r)
    r))

;;; ---- ExeFS files and the blob region ------------------------------------------------------

(defun nup-load-file-flat (fi dst)
  "decode and SHA-256 check file FI's whole content into flat DST -> 0 or -1"
  (declare (type u32 fi dst))
  (let ((size (nup-file-size fi)) (codec (nup-file-codec fi))
        (eo (nup-file-extent-off fi)) (es (nup-file-extent-size fi)) (r 0))
    (declare (type u64 size eo es) (type u8 codec) (type (signed-byte 32) r))
    (cond
      ((> size #x7FFFFFFF) (setq r -1))
      ((= size 0) (setq r 0))
      ((= codec 0)
       (when (/= (host-file-read (wrap 32 *nup-h*) eo dst (wrap 32 size)) (wrap 64 size))
         (setq r -1)))
      ((= codec 1)
       (let ((top *stage-top*) (src (if (> es #x7FFFFFFF) 0 (stage-alloc (wrap 32 es)))))
         (declare (type u32 top src))
         (if (= src 0)
             (setq r -1)
             (progn
               (when (/= (host-file-read (wrap 32 *nup-h*) eo src (wrap 32 es)) (wrap 64 es))
                 (setq r -1))
               (when (= r 0)
                 (let ((got (zstd-frame src (wrap 32 es) dst (wrap 32 size))))
                   (declare (type (signed-byte 32) got))
                   (when (/= got (wrap 32 size)) (setq r -1))))
               (setq *stage-top* top)))))
      (t (setq r -1)))
    (when (= r 0)
      (if (/= (nup-flat-sha-eq dst (wrap 32 size) (nup-file-sha-ea fi)) 0)
          (nup-verify-set fi)
          (progn (nup-log-bad fi 1) (setq r -1))))
    r))

(defun nup-exefs-stage (name nlen)
  "the selected ExeFS's file NLEN bytes at NAME, decoded and verified into the staging area -> its
   address (size in *NUP-STAGED-SIZE*), or 0 when it is not there or cannot be read"
  (declare (type u32 name nlen))
  (setq *nup-error* fmt-ok *nup-staged-size* 0)
  (when (or (= *nup-active* 0) (= *nup-exefs-dir* +nup-no-dir+)
            (>= *nup-exefs-dir* *nup-dir-count*))
    (return-from nup-exefs-stage 0))
  (let ((first (nup-dir-first *nup-exefs-dir*)) (count (nup-dir-count-of *nup-exefs-dir*)))
    (declare (type u32 first count))
    (dotimes (k count)
      (let ((ch (nup-u32 (wrap 32 (+ *nup-children* (* (wrap 32 (+ first k)) 4))))))
        (declare (type u32 ch))
        (when (and (>= ch *nup-dir-count*)
                   (/= (nup-name-equal (nup-name-ea ch) (nup-node-name-len ch) name nlen) 0))
          (let ((fi (- ch *nup-dir-count*)))
            (declare (type u32 fi))
            (let ((size (nup-file-size fi)))
              (declare (type u64 size))
              (when (>= size stage-size)
                (say 0 "nup: the ExeFS file " (text name nlen) " is too large for the staging area")
                (setq *nup-error* fmt-e-space)
                (return-from nup-exefs-stage 0))
              (let ((dst (stage-alloc (wrap 32 size))))
                (declare (type u32 dst))
                (when (= dst 0)
                  (say 0 "nup: no staging space for " (text name nlen))
                  (setq *nup-error* fmt-e-space)
                  (return-from nup-exefs-stage 0))
                (when (/= (nup-load-file-flat fi dst) 0)
                  (setq *nup-error* fmt-e-format)
                  (return-from nup-exefs-stage 0))
                (setq *nup-staged-size* (wrap 32 size))
                (return-from nup-exefs-stage dst))))))))
  0)

(defun nup-verify-raw (fi)
  (declare (type u32 fi))
  (let ((size (nup-file-size fi)) (eo (nup-file-extent-off fi)))
    (declare (type u64 size eo))
    (if (/= (nup-stream-sha-eq (wrap 32 *nup-h*) eo size (nup-file-sha-ea fi)) 0)
        (progn (nup-verify-set fi) 0)
        (progn (nup-log-bad fi 1) -1))))

(defun nup-build-spill-path (path fi)
  "write the spill file path for FI into flat PATH -> its byte length"
  (declare (type u32 path fi))
  (let ((len 0) (i 0))
    (declare (type u32 len i))
    (loop while (< i *nup-spill-dir-len*) do
      (mem-write 8 (+ path len) (aref *nup-spill-dir* i))
      (setq len (+ len 1) i (+ i 1)))
    (when (and (> len 0)
               (/= (mem-read 8 (+ path (- len 1))) 47)
               (/= (mem-read 8 (+ path (- len 1))) 92))
      (mem-write 8 (+ path len) 47)
      (setq len (+ len 1)))
    (mem-write 8 (+ path len) 110) (setq len (+ len 1)) ; n
    (mem-write 8 (+ path len) 117) (setq len (+ len 1)) ; u
    (mem-write 8 (+ path len) 112) (setq len (+ len 1)) ; p
    (mem-write 8 (+ path len) 45) (setq len (+ len 1))  ; -
    (let ((digits (make-array 16 :element-type 'u8 :initial-element 0)) (n fi) (d 0))
      (declare (type u32 n d))
      (loop while (> n 0) do
        (setf (aref digits d) (wrap 8 (+ 48 (mod n 10))))
        (setq n (floor n 10) d (+ d 1)))
      (when (= d 0) (setf (aref digits 0) 48) (setq d 1))
      (loop while (> d 0) do
        (setq d (- d 1))
        (mem-write 8 (+ path len) (aref digits d))
        (setq len (+ len 1))))
    len))

(defun nup-spill-create (fi path plen)
  "decode and SHA-256 check file FI and write it to the spill file at PATH -> 0 or -1"
  (declare (type u32 fi path plen))
  (let ((size (nup-file-size fi)) (eo (nup-file-extent-off fi))
        (es (nup-file-extent-size fi)) (top *stage-top*))
    (declare (type u64 size eo es) (type u32 top))
    (if (or (not (> size 0)) (> size #x7FFFFFFF) (not (> es 0)) (> es #x7FFFFFFF))
        -1
        (let ((out (stage-alloc (wrap 32 size))))
          (declare (type u32 out))
          (if (= out 0)
              (progn (setq *stage-top* top) -1)
              (let ((src (stage-alloc (wrap 32 es))) (r -1))
                (declare (type u32 src) (type (signed-byte 32) r))
                (when (and (/= src 0)
                           (= (host-file-read (wrap 32 *nup-h*) eo src (wrap 32 es))
                              (wrap 64 es)))
                  (let ((got (zstd-frame src (wrap 32 es) out (wrap 32 size))))
                    (declare (type (signed-byte 32) got))
                    (when (and (= got (wrap 32 size))
                               (/= (nup-flat-sha-eq out (wrap 32 size) (nup-file-sha-ea fi)) 0))
                      (let ((wh (host-file-create path plen)))
                        (declare (type (signed-byte 32) wh))
                        (when (>= wh 0)
                          (let ((wrote (= (host-file-write (wrap 32 wh) 0 out (wrap 32 size))
                                          (wrap 64 size))))
                            (host-file-close (wrap 32 wh))
                            (when wrote
                              (let ((rh (host-file-open path plen)))
                                (declare (type (signed-byte 32) rh))
                                (when (>= rh 0)
                                  (setq *nup-spill-h* rh *nup-spill-file* fi r 0)
                                  (nup-verify-set fi))))))))))
                (setq *stage-top* top)
                r))))))

(defun nup-ensure-spill (fi)
  "a verified temporary file holding file FI, decompressed if needed -> 0 or -1"
  (declare (type u32 fi))
  (when (and (= *nup-spill-file* fi) (>= *nup-spill-h* 0))
    (return-from nup-ensure-spill 0))
  (when (>= *nup-spill-h* 0)
    (host-file-close (wrap 32 *nup-spill-h*))
    (setq *nup-spill-h* -1 *nup-spill-file* #xFFFFFFFF))
  (when (= *nup-spill-dir-len* 0)
    (nup-log-bad fi 2)
    (return-from nup-ensure-spill -1))
  (let ((top *stage-top*) (r -1))
    (declare (type u32 top) (type (signed-byte 32) r))
    (let ((path (stage-alloc nup-spill-max)))
      (declare (type u32 path))
      (when (= path 0) (return-from nup-ensure-spill -1))
      (let ((plen (nup-build-spill-path path fi)))
        (declare (type u32 plen))
        (let ((sh (host-file-open path plen)))
          (declare (type (signed-byte 32) sh))
          (if (and (>= sh 0) (/= (nup-verified-p fi) 0))
              (setq *nup-spill-h* sh *nup-spill-file* fi r 0)
              (when (>= sh 0) (host-file-close (wrap 32 sh)))))
      (when (= r -1)
        (setq r (nup-spill-create fi path plen))
        (when (= r -1) (nup-log-bad fi 3)))
      (setq *stage-top* top)
      r))))

(defun nup-copy-wide (h off dst n)
  "copy N bytes at OFF of host file H to the wide space at DST (unread bytes zero) -> 0 or -1"
  (declare (type u32 h) (type u64 off dst n))
  (let ((top *stage-top*) (buf (stage-alloc nup-chunk)) (r 0) (o off) (d dst) (left n))
    (declare (type u32 top buf) (type (signed-byte 32) r) (type u64 o d left))
    (if (= buf 0)
        -1
        (progn
          (loop while (> left 0) do
            (let* ((k (min nup-chunk left)) (k32 (wrap 32 k)) (got (host-file-read h o buf k32))
                   (took (if (> got 0) (min got k) 0)))
              (declare (type u64 k took) (type u32 k32) (type (signed-byte 64) got))
              (dotimes (i (wrap 32 took))
                (ww8 (+ d i) (mem-read 8 (+ buf i))))
              (if (= took k)
                  (setq o (+ o k) d (+ d k) left (- left k))
                  (progn
                    (dotimes (i (- k32 (wrap 32 took)))
                      (ww8 (+ d took i) 0))
                    (setq r -1 left 0)))))
          (setq *stage-top* top)
          r))))

(defun nup-romfs-file-read (fi rel dst n)
  "read N bytes at REL of file FI to the wide space at DST -> 0 or -1"
  (declare (type u32 fi) (type u64 rel dst n))
  (when (>= fi *nup-file-count*) (return-from nup-romfs-file-read -1))
  (let ((size (nup-file-size fi)) (codec (nup-file-codec fi)))
    (declare (type u64 size) (type u8 codec))
    (cond
      ((= size 0)
       (if (or (/= (nup-verified-p fi) 0) (= (nup-verify-raw fi) 0)) 0 -1))
      ((>= rel size) 0)
      ((= n 0) 0)
      ((= codec 0)
       (if (/= (nup-verified-p fi) 0)
           (nup-copy-wide (wrap 32 *nup-h*) (+ (nup-file-extent-off fi) rel) dst n)
           (if (/= (nup-verify-raw fi) 0)
               -1
               (nup-copy-wide (wrap 32 *nup-h*) (+ (nup-file-extent-off fi) rel) dst n))))
      ((= codec 1)
       (if (/= (nup-ensure-spill fi) 0)
           -1
           (nup-copy-wide (wrap 32 *nup-spill-h*) rel dst n)))
      (t -1))))

(defun nup-nacp-from-package (pkg)
  "copy PACKAGE's raw NACP metadata (type 2) into *NACP-BYTES* -> 1 or 0"
  (declare (type (signed-byte 32) pkg))
  (let* ((pi (wrap 32 pkg)) (mo (nup-pkg-meta-off pi)) (ms (nup-pkg-meta-size pi))
         (ok 0))
    (declare (type u32 pi ms ok) (type u64 mo))
    (when (and (> ms 8) (<= ms #x100000) (> mo 0) (<= (+ mo (wrap 64 ms)) *nup-file-size*))
      (let ((top *stage-top*) (buf (stage-alloc ms)))
        (declare (type u32 top buf))
        (when (and (/= buf 0)
                   (= (host-file-read (wrap 32 *nup-h*) mo buf ms) ms))
          (let ((pos 0))
            (declare (type u32 pos))
            (loop while (and (= ok 0) (<= (+ pos 8) ms)) do
              (let ((type (nup-u16 (+ buf pos))) (size (nup-u32 (+ buf pos 4))))
                (declare (type u32 type size))
                (setq pos (+ pos 8))
                (when (> (+ (wrap 64 pos) size) ms)
                  (setq pos ms size 0))
                (when (and (= type 2) (= size #x4000) (<= (+ pos size) ms))
                  (nacp-stage-set (wrap 32 (+ buf pos)) size)
                  (setq ok 1))
                (setq pos (+ pos size))))))
        (setq *stage-top* top)))
    ok))

(defun nup-nacp-stage ()
  "copy the selected package's raw NACP metadata (type 2), or the base's, into *NACP-BYTES* -> 1 or 0"
  (cond ((and (>= *nup-update-pkg* 0) (/= (nup-nacp-from-package *nup-update-pkg*) 0)) 1)
        ((>= *nup-base-pkg* 0) (nup-nacp-from-package *nup-base-pkg*))
        (t 0)))
