;;;; host.lisp - Direct3D 8's calls made: by the dx8 resolute on Windows, else on the reference device.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; (d3d8-host-call (command arg...)): a planned call made. A build whose GPU host is Direct3D 8 (gpu-dx8)
;;;; calls the host function HOST-D3D8-<COMMAND>, a float argument as its bits: tools/ctil/resolute/dx8 makes
;;;; the device call. Every other build runs the command's body on the reference device *D8-REF*, whose state
;;;; D3D8-DERIVE gives (it draws nothing: the pixels are the device's). A build constant.
;;;;
;;;; An object is its address: the resolute keeps a render target made by HOST-D3D8-TARGET at an address, and
;;;; SET-RENDER-TARGET names it; DRAW-PRIMITIVE-UP's address 0 is the vertices HOST-D3D8-VERTEX gave. The
;;;; device's own steps:
;;;;
;;;;   (host-d3d8-open)                            -> 0, or -1 no Direct3D 8 device
;;;;   (host-d3d8-target address w h format)       a render target of D3DFORMAT at ADDRESS -> 0, or -1
;;;;   (host-d3d8-upload address x y w h pixels)  PIXELS (16-bit, rows packed) into the rectangle: one copy
;;;;   (host-d3d8-read address x y w h pixels)    the rectangle into PIXELS, rows packed -> 0, or -1
;;;;   (host-d3d8-vertex k x y color)              vertex K: a position (f32 bits, pixels), a D3DCOLOR
;;;;   (host-d3d8-vertex-uv k x y color u v)       the same with a texture coordinate (f32 bits)
;;;;   (host-d3d8-texture address w h format)      a texture of one level of D3DFORMAT at ADDRESS -> 0, or -1
;;;;   (host-d3d8-tex-upload address w h texels)  TEXELS (32-bit, rows packed) into the texture -> 0, or -1
;;;;   (host-d3d8-close)

(in-package :hostisa.d3d8)

(declaim (type d8 *d8-ref*))
(defvar *d8-ref* (make-d8) "the reference device's state: what the planned calls set")

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defun d3d8-host-name (cmd)
    (intern (format nil "HOST-D3D8-~A" (symbol-name (callcmd-name cmd))) :hostisa.d3d8))
  (defun d3d8-cmds () (callapi-cmds (find-call-api 'd3d8))))

(defmacro define-d3d8-hosts ()
  "a host function for each DEFD3D8 call: the reference's body"
  `(progn
     ,@(mapcar (lambda (cmd)
                 (let ((params (callcmd-params cmd)))
                   `(defhost ,(d3d8-host-name cmd) ,(mapcar (lambda (p) (list (first p) 'u32)) params) nil
                      (,(callcmd-fn cmd) *d8-ref*
                       ,@(mapcar (lambda (p) (if (eq (second p) 'f32) `(bits-f32 ,(first p)) (first p))) params))
                      nil)))
               (d3d8-cmds))))

(define-d3d8-hosts)

(defhost host-d3d8-open () s32 -1)
(defhost host-d3d8-target ((address u32) (width u32) (height u32) (format u32)) s32 -1)
(defhost host-d3d8-upload ((address u32) (x u32) (y u32) (width u32) (height u32)
                            (pixels (simple-array (unsigned-byte 16) (524288))))
  nil
  (declare (ignore address x y width height pixels))
  nil)
(defhost host-d3d8-read ((address u32) (x u32) (y u32) (width u32) (height u32)
                          (pixels (simple-array (unsigned-byte 16) (524288))))
  s32
  (declare (ignore address x y width height pixels))
  -1)
(defhost host-d3d8-vertex ((k u32) (x u32) (y u32) (color u32)) nil nil)
(defhost host-d3d8-vertex-uv ((k u32) (x u32) (y u32) (color u32) (u u32) (v u32)) nil nil)
(defhost host-d3d8-texture ((address u32) (width u32) (height u32) (format u32)) s32 -1)
(defhost host-d3d8-tex-upload ((address u32) (width u32) (height u32)
                                (texels (simple-array (unsigned-byte 32) (65536))))
  s32
  (declare (ignore address width height texels))
  0)
(storeless-hosts host-d3d8-upload host-d3d8-tex-upload)
(defhost host-d3d8-close () nil nil)

(defmacro d3d8-host-call (call)
  (let ((cmd (find-call-cmd 'd3d8 (car call))))
    `(build-case
       (:gpu-dx8
        (,(d3d8-host-name cmd)
         ,@(mapcar (lambda (p a) (if (eq (second p) 'f32) `(f32-bits ,a) a)) (callcmd-params cmd) (cdr call))))
       (t (,(callcmd-fn cmd) *d8-ref* ,@(cdr call)) nil))))
