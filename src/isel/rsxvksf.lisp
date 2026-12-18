;;;; surface.lisp - render surfaces and guest memory: host formats, write-back, CPU-drawn display buffers.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The RSX's surfaces are images of the target cache (frame.lisp), made in
;;;; the host format each surface format's :color or :depth plan names
;;;; (src/isa/vk/format.lisp). Guest memory and the images meet here:
;;;;
;;;;   write-back  at a flip, the display buffer's image is copied to the
;;;;               write-back buffer, and once the frame has run, stored in
;;;;               guest memory at the buffer's address and pitch, bytes
;;;;               swapped back by the plan (a repacked format is not written
;;;;               back). The CPU sees what the RSX drew from then on. Off with
;;;;               *PRESENT-WRITE-BACK* 0 (it waits for the GPU at each flip).
;;;;   CPU frames  a flip to a display buffer no surface is at shows the
;;;;               buffer's memory instead: uploaded through the texture cache
;;;;               as an A8R8G8B8 surface, re-uploaded when it changes.
;;;;
;;;; Tiled regions (cellGcmSetTileInfo) need nothing: the RSX and the CPU both
;;;; address tiled memory linearly (the memory controller tiles), so guest
;;;; memory holds the linear image either way.

(in-package :rsxvk)

(declaim (type (unsigned-byte 8) *present-write-back*))
(defvar *present-write-back* 1 "1: display buffers are written back to guest memory at each flip")

(defun present-surface-transform (code)
  "how a colour surface's host bytes become guest bytes: 0 as they are, n every n swapped, 1 not at all"
  (declare (type u32 code))
  (vk-format-transform code :color))

(declaim (type gfx *present-display-gfx*))
(defvar *present-display-gfx* (make-gfx) "scratch: a display buffer as texture unit 0")

(defun present-display-target (p rsx)
  "the target slot + 1 of the display buffer of the last flip, 0 when none is at its address"
  (declare (type present p) (type rsx rsx))
  (let* ((b (ldb (byte 3 0) (rsx-flip-buffer rsx)))
         (address (wrap 32 (+ (rsx-local-base rsx) (aref (rsx-display-offset rsx) b)))))
    (dotimes (i (pr-target-count p) 0)
      (when (and (= (aref (pr-target-address p) i) address)
                 (not (vk-depth-format-p (present-surface-vk-format (aref (pr-target-format p) i)))))
        (return (+ i 1))))))

(defun present-cpu-display-image (p rsx)
  "the display buffer of the last flip uploaded from guest memory -> its image, 0 for none"
  (declare (type present p) (type rsx rsx))
  (let* ((b (ldb (byte 3 0) (rsx-flip-buffer rsx))) (g *present-display-gfx*)
         (w (aref (rsx-display-width rsx) b)) (h (aref (rsx-display-height rsx) b)))
    (when (or (= w 0) (= h 0) (>= b (max 1 (rsx-display-count rsx))))
      (return-from present-cpu-display-image 0))
    (setf (gfx-ref g texture 0 enable) 1 (gfx-ref g texture 0 kind) (gfx-code texture-kind d2)
          (gfx-ref g texture 0 format) (rsx-color-format-code 8)               ; A8R8G8B8
          (gfx-ref g texture 0 address) (wrap 32 (+ (rsx-local-base rsx) (aref (rsx-display-offset rsx) b)))
          (gfx-ref g texture 0 layout) (gfx-code texture-layout linear)
          (gfx-ref g texture 0 pitch) (aref (rsx-display-pitch rsx) b)
          (gfx-ref g texture 0 width) w (gfx-ref g texture 0 height) h (gfx-ref g texture 0 depth) 1
          (gfx-ref g texture 0 levels) 1 (gfx-ref g texture 0 border) 0)
    (let ((entry (present-texture-image p g 0 2)))
      (if (= entry 0) 0 (aref (pc-tex-image *rsx-pc*) (- entry 1))))))

(defun present-write-back-sync-p ()
  "1 when eager synchronous write-back is forced (*PRESENT-WRITE-BACK* >= 2 or --vk-sync-writeback 1)"
  (if (or (>= *present-write-back* 2) (/= (host-vkp-sync-writeback) 0)) 1 0))

(defun present-write-back-record (p rsx)
  "record an eager display-buffer readback when synchronous write-back is forced -> target slot + 1, or 0"
  (declare (type present p) (type rsx rsx))
  (when (= (present-write-back-sync-p) 0)
    (return-from present-write-back-record 0))
  (let ((slot (present-display-target p rsx)))
    (when (or (= slot 0) (= *present-write-back* 0))
      (return-from present-write-back-record 0))
    (let* ((i (- slot 1)) (code (aref (pr-target-format p) i)))
      (when (= (present-surface-transform code) 1)
        (return-from present-write-back-record 0))
      (if (= (host-vkp-read-image (aref (pr-target-image p) i) (aref (pr-target-width p) i)
                                  (aref (pr-target-height p) i) 0 (rsx-format-bytes code))
             0)
          slot
          0))))

(defun present-write-back-defer (p rsx slot)
  "register a lazy display-buffer write-back for SLOT (elided across flips, materialized on demand by
   host-vkp-pixel/dump/free) and mark the display buffer RSX-written"
  (declare (type present p) (type rsx rsx) (type u32 slot))
  (unless (= slot 0)
    (let* ((i (- slot 1)) (code (aref (pr-target-format p) i))
           (bytes (rsx-format-bytes code))
           (b (ldb (byte 3 0) (rsx-flip-buffer rsx)))
           (w (aref (pr-target-width p) i)) (h (aref (pr-target-height p) i))
           (stride (max (aref (rsx-display-pitch rsx) b) (* w bytes)))
           (address (wrap 32 (aref (pr-target-address p) i)))
           (swap (present-surface-transform code)))
      (declare (type u32 i code bytes b w h stride address swap))
      (rsx-display-wrote rsx address (* h stride))
      (when (and (= *present-write-back* 1) (= (present-write-back-sync-p) 0) (/= swap 1))
        (host-vkp-defer-writeback (aref (pr-target-image p) i) w h bytes address stride swap))))
  nil)

(defun present-write-back-finish (p rsx slot)
  "store what SLOT's image held at the flip (PRESENT-WRITE-BACK-RECORD) in guest memory"
  (declare (type present p) (type rsx rsx) (type u32 slot))
  (unless (= slot 0)
    (host-vkp-wait-last)
    (let* ((i (- slot 1)) (code (aref (pr-target-format p) i)) (bytes (rsx-format-bytes code))
           (b (ldb (byte 3 0) (rsx-flip-buffer rsx)))
           (w (aref (pr-target-width p) i)) (h (aref (pr-target-height p) i))
           (stride (max (aref (rsx-display-pitch rsx) b) (* w bytes)))
           (address (wrap 32 (aref (pr-target-address p) i)))
           (swap (present-surface-transform code)))
      (rsx-display-wrote rsx address (* h stride))
      (host-vkp-get-guest-rect address 0 (* w bytes) h stride swap)))
  nil)

(declaim (type u32 *present-sync-draws*)
         (type (simple-array (unsigned-byte 64) (8)) *present-main-addrs*)
         (type (simple-array (unsigned-byte 32) (8)) *present-main-pitches*)
         (type u32 *present-main-count*))
(defvar *present-sync-draws* 0 "PR-DRAWS at the last mid-frame write-back")
(defvar *present-main-addrs* (make-array 8 :element-type '(unsigned-byte 64) :initial-element 0)
  "small main-memory colour targets rendered this frame, written back at flip if not synced")
(defvar *present-main-pitches* (make-array 8 :element-type '(unsigned-byte 32) :initial-element 0))
(defvar *present-main-count* 0)

(defun present-note-main-targets (p rsx)
  "record any small main-memory colour attachment drawn in this pass (e.g. 1x1 auto-exposure
   luminance) so it is written back to guest RAM at flip when not synced mid-frame"
  (declare (type present p) (type rsx rsx))
  (let* ((g (rsx-gfx rsx))
         (n (min 4 (gfx-ref g color-target count)))
         (w (gfx-ref g pass width))
         (h (gfx-ref g pass height))
         (local (rsx-local-base rsx)))
    (declare (type u32 n w h local))
    (dotimes (i n)
      (let ((img (aref (pr-pass-color p) i)))
        (unless (= img 0)
          (let ((addr (gfx-ref g attachment i address)))
            (when (and (/= addr 0) (< addr local))
              (let* ((code (gfx-ref g color-target i format))
                     (bytes (rsx-format-bytes code))
                     (size (* w h bytes)))
                (when (and (> size 0) (<= size 65536) (/= (present-surface-transform code) 1))
                  (let ((found 0))
                    (declare (type u1 found))
                    (dotimes (k *present-main-count*)
                      (when (= (aref *present-main-addrs* k) addr)
                        (setf (aref *present-main-pitches* k) (gfx-ref g attachment i pitch))
                        (setq found 1)))
                    (when (and (= found 0) (< *present-main-count* 8))
                      (let ((k *present-main-count*))
                        (setf (aref *present-main-addrs* k) addr
                              (aref *present-main-pitches* k) (gfx-ref g attachment i pitch)
                              *present-main-count* (+ k 1)))))))))))))
  nil)

(defun present-flush-main-targets (p rsx)
  "write back small main-memory colour targets rendered this frame into guest RAM"
  (declare (type present p) (type rsx rsx))
  (when (or (= *present-write-back* 0) (= *present-main-count* 0))
    (setf *present-main-count* 0)
    (return-from present-flush-main-targets nil))
  (let ((n *present-main-count*))
    (declare (type u32 n))
    (setf *present-main-count* 0)
    (dotimes (k n)
      (let* ((addr (aref *present-main-addrs* k))
             (pitch (aref *present-main-pitches* k))
             (slot (present-target-at-for p addr 0)))
        (unless (= slot 0)
          (let* ((i (- slot 1)) (code (aref (pr-target-format p) i))
                 (swap (present-surface-transform code)))
            (unless (or (= swap 1) (vk-depth-format-p (present-surface-vk-format code)))
              (let ((image (aref (pr-target-image p) i))
                    (base (aref (pr-target-address p) i))
                    (w (aref (pr-target-width p) i)) (h (aref (pr-target-height p) i))
                    (bytes (rsx-format-bytes code)))
                (present-end-pass p)
                (present-frame p)
                (when (= (host-vkp-read-image image w h 0 bytes) 0)
                  (present-flush p)
                  (host-vkp-wait-last)
                  (let ((stride (max pitch (* w bytes))))
                    (rsx-display-wrote rsx (wrap 32 base) (* h stride))
                    (host-vkp-get-guest-rect (wrap 32 base) 0 (* w bytes) h stride swap))))))))))
  nil)

(defun present-target-containing (p address)
  "the colour target slot + 1 whose memory range contains guest ADDRESS, 0 for none"
  (declare (type present p) (type u64 address))
  (dotimes (i (pr-target-count p) 0)
    (let* ((base (aref (pr-target-address p) i))
           (code (aref (pr-target-format p) i))
           (bytes (rsx-format-bytes code))
           (size (* (aref (pr-target-width p) i) (aref (pr-target-height p) i) bytes)))
      (when (and (>= address base) (< address (+ base size))
                 (not (vk-depth-format-p (present-surface-vk-format code))))
        (return (+ i 1))))))

(defun present-sync (p rsx)
  "on NV3089_IMAGE_IN (or BACK_END_WRITE_SEMAPHORE_RELEASE for a main-memory target or when eager
   sync write-back is forced): write back the colour target to guest memory"
  (declare (type present p) (type rsx rsx))
  (let* ((req (rsx-sync-addr rsx))
         (g (rsx-gfx rsx))
         (c0 (gfx-ref g attachment 0 address))
         (main-c0 (if (and (= req 0) (/= c0 0) (< c0 (rsx-local-base rsx))) 1 0)))
    (declare (type u32 req) (type u64 c0) (type u1 main-c0))
    (when (or (= *present-write-back* 0)
              (= (pr-draws p) *present-sync-draws*)
              (and (= req 0) (= main-c0 0) (= (present-write-back-sync-p) 0)))
      (return-from present-sync nil))
    (let ((address (if (/= req 0) req c0))
          (pitch (if (/= req 0) 0 (gfx-ref g attachment 0 pitch))))
      (when (= address 0) (return-from present-sync nil))
      (let ((slot (if (/= req 0) (present-target-containing p address) (present-target-at-for p address 0))))
        (when (= slot 0) (return-from present-sync nil))
        (let* ((i (- slot 1)) (code (aref (pr-target-format p) i))
               (swap (present-surface-transform code)))
          (when (or (= swap 1) (vk-depth-format-p (present-surface-vk-format code)))
            (return-from present-sync nil))
          (let ((image (aref (pr-target-image p) i))
                (base (aref (pr-target-address p) i))
                (w (aref (pr-target-width p) i)) (h (aref (pr-target-height p) i))
                (bytes (rsx-format-bytes code)))
            (present-end-pass p)
            (present-frame p)
            (when (= (host-vkp-read-image image w h 0 bytes) 0)
              (present-flush p)
              (host-vkp-wait-last)
              (setq *present-sync-draws* (pr-draws p))
              (dotimes (k *present-main-count*)
                (when (= (aref *present-main-addrs* k) base)
                  (setf (aref *present-main-addrs* k) 0)))
              (let ((stride (max pitch (* w bytes))))
                (rsx-display-wrote rsx (wrap 32 base) (* h stride))
                (host-vkp-get-guest-rect (wrap 32 base) 0 (* w bytes) h stride swap))))))))
  nil)
