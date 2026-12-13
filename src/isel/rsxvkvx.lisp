;;;; vertex.lisp - the RSX's vertex arrays as Vulkan vertex input: one binding per array, converted on upload.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Input location i is RSX attribute i (what the translated vertex program
;;;; reads as v[i]), fed from binding i:
;;;;
;;;;   an enabled array   its vertices 0..last copied into the upload buffer
;;;;                      by the format's derived plan (src/isa/vk/format.lisp):
;;;;                      bytes swapped per component (S1, F, SF, S32K), as
;;;;                      they are (UB, UB256), or repacked (CMP 11:11:10 to
;;;;                      three floats); packed at the host element size.
;;;;                      Stride 0 is one element for every vertex; a frequency
;;;;                      f > 1 reads element v / f, or v mod f where
;;;;                      SET_FREQUENCY_DIVIDER_OPERATION says modulo
;;;;   no array           the attribute's constant (SET_VERTEX_DATA4F_M, four
;;;;                      floats; white for location 3, the diffuse colour of
;;;;                      the placeholder shaders, while it is all zero), stride 0
;;;;   immediate vertices a draw of the RSX's run of them (RSX-IMMEDIATE-COUNT
;;;;                      during its event, src/isa/rsx/nv4097.lisp): every
;;;;                      attribute from the vertices, four floats each; the
;;;;                      arrays are not read (as RPCS3 observed of the
;;;;                      hardware, rpcs3/Emu/RSX/Core/RSXDrawCommands.cpp)
;;;;
;;;; Vertex input has no component swizzle, so a plan keeps the RSX's
;;;; component order; missing components read (0, 0, 0, 1).
;;;;
;;;; An array the same RSX run already put in the upload buffer (the same
;;;; address, vertices, stride, format and frequency) is not copied again:
;;;; inside one run no guest code runs between two draws, and the run's own
;;;; writes to memory (NV0039 copies, blits) end the reuse. Draws of one
;;;; buffer took it again each time (69% of the bytes copied in a frame of
;;;; a battle of game-8cf1ef23).

(in-package :rsxvk)

(define-present-convert present-convert-vertex :vertex)

(declaim (type (simple-array (unsigned-byte 32) (16)) *present-vertex-offsets*)
         (type u32 *present-vertex-bindings*))
(defvar *present-vertex-offsets* (make-array 16 :element-type '(unsigned-byte 32) :initial-element 0)
  "this draw's upload offset of each binding")
(defvar *present-vertex-bindings* 0
  "number of active vertex buffer bindings for this draw")

;; the arrays uploaded lately, by slot: what each was (address, vertices, stride, format with frequency and
;; modulo), where it went, and when: the RSX's run, its copies and blits so far, the upload space's begin
(defconstant +present-array-slots+ 64)
(declaim (type (simple-array (unsigned-byte 32) (64)) *pa-address* *pa-count* *pa-stride* *pa-format* *pa-offset*
               *pa-run* *pa-writes* *pa-uploads*))
(defvar *pa-address* (make-array 64 :element-type '(unsigned-byte 32) :initial-element 0))
(defvar *pa-count* (make-array 64 :element-type '(unsigned-byte 32) :initial-element 0))
(defvar *pa-stride* (make-array 64 :element-type '(unsigned-byte 32) :initial-element 0))
(defvar *pa-format* (make-array 64 :element-type '(unsigned-byte 32) :initial-element 0))
(defvar *pa-offset* (make-array 64 :element-type '(unsigned-byte 32) :initial-element #xFFFFFFFF))
(defvar *pa-run* (make-array 64 :element-type '(unsigned-byte 32) :initial-element 0))
(defvar *pa-writes* (make-array 64 :element-type '(unsigned-byte 32) :initial-element 0))
(defvar *pa-uploads* (make-array 64 :element-type '(unsigned-byte 32) :initial-element 0))

(defun present-array-writes (rsx)
  "the RSX's own writes to memory so far: its copies and blits"
  (declare (type rsx rsx))
  (wrap 32 (+ (rsx-transfers rsx) (rsx-blits rsx))))

(defun present-array-slot (address count)
  (declare (type u32 address count))
  (logand (logxor (ash address -4) (ash address -12) count) (- +present-array-slots+ 1)))

(defun present-vertex-element (g i v)
  "the element of array I vertex V reads"
  (declare (type gfx g) (type u8 i) (type u32 v))
  (let ((f (gfx-ref g vertex-buffer i frequency)))
    (cond ((<= f 1) v)
          ((= (gfx-ref g vertex-buffer i modulo) 1) (mod v f))
          (t (floor v f)))))

(defun present-upload-vertices (p rsx g i first-base last)
  "vertices FIRST-BASE..LAST of array I, converted, or the place this RSX run already put them -> the upload offset,
   #xFFFFFFFF when there is no room"
  (declare (type present p) (type rsx rsx) (type gfx g) (type u8 i) (type u32 first-base last))
  (let* ((code (gfx-ref g vertex-attribute i format))
         (stride (gfx-ref g vertex-binding i stride))
         (raw-address (wrap 32 (gfx-ref g vertex-buffer i address)))
         (address (if (or (= stride 0) (= first-base 0))
                      raw-address
                      (wrap 32 (+ raw-address (* stride first-base)))))
         (gbytes (rsx-format-bytes code))
         (hbytes (vk-format-host-bytes code :vertex))
         (count (if (= stride 0) 1 (- (+ last 1) first-base)))
         (format (logior code (ash (gfx-ref g vertex-buffer i frequency) 8) (ash (gfx-ref g vertex-buffer i modulo) 31)))
         (slot (present-array-slot address count))
         (at (present-align p)))
    (declare (type u32 raw-address address count format slot))
    (when (and (= (aref *pa-address* slot) address) (= (aref *pa-count* slot) count)
               (= (aref *pa-stride* slot) stride) (= (aref *pa-format* slot) format)
               (= (aref *pa-run* slot) (rsx-runs rsx)) (= (aref *pa-writes* slot) (present-array-writes rsx))
               (= (aref *pa-uploads* slot) (pr-uploads p)) (/= (aref *pa-offset* slot) #xFFFFFFFF))
      (return-from present-upload-vertices (aref *pa-offset* slot)))
    (when (> (+ at (* count hbytes)) (pr-upload-size p))
      (return-from present-upload-vertices #xFFFFFFFF))
    (cond ((and (= stride gbytes) (<= (gfx-ref g vertex-buffer i frequency) 1)
                (/= (vk-format-transform code :vertex) 1))
           (present-convert-vertex code address at count gbytes hbytes))       ; packed: one run
          ((and (> stride gbytes) (<= (gfx-ref g vertex-buffer i frequency) 1)
                (/= (vk-format-transform code :vertex) 1)
                (<= (the (unsigned-byte 64) (+ address (* stride (- count 1)) gbytes)) #x100000000))
           ;; interleaved: one call for the array, not one a vertex
           (host-vkp-put-guest-strided at address count stride gbytes hbytes (vk-format-transform code :vertex)))
          (t
           (dotimes (v count)
             (present-convert-vertex code (wrap 32 (+ raw-address (* stride (present-vertex-element g i (+ first-base v)))))
                                     (+ at (* v hbytes)) 1 gbytes hbytes))))
    (setf (pr-upload p) (+ at (* count hbytes))
          (aref *pa-address* slot) address (aref *pa-count* slot) count (aref *pa-stride* slot) stride
          (aref *pa-format* slot) format (aref *pa-offset* slot) at (aref *pa-run* slot) (rsx-runs rsx)
          (aref *pa-writes* slot) (present-array-writes rsx) (aref *pa-uploads* slot) (pr-uploads p))
    at))

(defun present-upload-immediate (p rsx i count)
  "attribute I of the RSX's COUNT immediate vertices, four floats each -> the upload offset,
   #xFFFFFFFF when there is no room"
  (declare (type present p) (type rsx rsx) (type u8 i) (type u32 count))
  (let ((at (present-align p)))
    (when (> (+ at (* count 16)) (pr-upload-size p))
      (return-from present-upload-immediate #xFFFFFFFF))
    (dotimes (v count)
      (dotimes (k 4)
        (host-vkp-put32 (+ at (* 16 v) (* 4 k)) (aref (rsx-immediate rsx) (+ (* 64 v) (* 4 i) k)))))
    (setf (pr-upload p) (+ at (* count 16)))
    at))

(defun present-vertex-constant (p rsx i)
  "attribute I's constant as four floats in the upload buffer -> the offset"
  (declare (type present p) (type rsx rsx) (type u8 i))
  (let ((at (present-align p)) (zero 1))
    (declare (type u1 zero))
    (dotimes (k 4)
      (unless (= (aref (rsx-regs rsx) (+ (ash #x1C00 -2) (* 4 i) k)) 0) (setq zero 0)))
    (dotimes (k 4)
      (host-vkp-put32 (+ at (* 4 k)) (if (and (= i 3) (= zero 1))
                                         #x3F800000
                                         (aref (rsx-regs rsx) (+ (ash #x1C00 -2) (* 4 i) k)))))
    (setf (pr-upload p) (+ at 16))
    at))

(defun present-vertex-input (p rsx pg first-base last)
  "every attribute the vertex shader reads into PG (the pipeline state) and the upload buffer -> 0, or
   1 when the draw cannot be made (no room, a format with no host plan)"
  (declare (type present p) (type rsx rsx) (type gfx pg) (type u32 first-base last))
  (let* ((g (rsx-gfx rsx))
         (immediate (rsx-immediate-count rsx))
         (used (aref (psh-vs-inputs *present-shaders*) (psh-vs-entry *present-shaders*)))
         (nbind 0))
    (declare (type u32 immediate used nbind))
    (dotimes (i 16)
      (setf (gfx-ref pg vertex-attribute i enable) 0
            (gfx-ref pg vertex-attribute i binding) 0
            (gfx-ref pg vertex-attribute i format) 0
            (gfx-ref pg vertex-attribute i offset) 0
            (gfx-ref pg vertex-binding i stride) 0
            (gfx-ref pg vertex-binding i input-rate) (gfx-code input-rate vertex)
            (gfx-ref pg vertex-binding i divisor) 1))
    (dotimes (i 16)
      (when (logbitp i used)
        (let* ((code (gfx-ref g vertex-attribute i format))
               (vk (vk-format-of code :vertex))
               (on (and (= immediate 0) (= (gfx-ref g vertex-attribute i enable) 1) (/= code 0))))
          (when (and on (= vk 0))
            (return-from present-vertex-input 1))
          (let ((at (cond ((/= immediate 0) (present-upload-immediate p rsx i immediate))
                          (on (present-upload-vertices p rsx g i first-base last))
                          (t (present-vertex-constant p rsx i)))))
            (when (= at #xFFFFFFFF)
              (return-from present-vertex-input 1))
            (setf (aref *present-vertex-offsets* nbind) at
                  (gfx-ref pg vertex-attribute i enable) 1
                  (gfx-ref pg vertex-attribute i binding) nbind
                  (gfx-ref pg vertex-attribute i offset) 0
                  (gfx-ref pg vertex-attribute i format) (if on vk (vk-value VK_FORMAT_R32G32B32A32_SFLOAT))
                  (gfx-ref pg vertex-binding nbind stride) (cond ((/= immediate 0) 16)
                                                                 ((and on (/= (gfx-ref g vertex-binding i stride) 0))
                                                                  (vk-format-host-bytes code :vertex))
                                                                 (t 0))
                  (gfx-ref pg vertex-binding nbind input-rate) (gfx-code input-rate vertex)
                  (gfx-ref pg vertex-binding nbind divisor) 1)
            (setq nbind (+ nbind 1))))))
    (setf (gfx-ref pg vertex-binding count) nbind
          *present-vertex-bindings* nbind)
    0))

(defun present-bind-vertex-buffers (p)
  "bind this draw's active vertex buffers (deduplicated per command buffer)"
  (declare (type present p))
  (let ((a *present-arena*) (cb (pr-cb p)))
    (dotimes (b *present-vertex-bindings*)
      (let ((at (aref *present-vertex-offsets* b)))
        (declare (type u32 at))
        (present-emit-vertex-buffer p a cb b (present-upload-buffer-of p at) (present-upload-local p at)))))
  nil)
