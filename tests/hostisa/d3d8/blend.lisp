;;;; blend.lisp - the PS1's semi-transparency modes matched onto Direct3D 8's measured blend.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Each declared combine equation (src/isa/psxgpu/gp0.lisp's four) and forced mask bit, searched by
;;;; D3D8-BLEND-MATCH (src/isel/d3d8.lisp): B + F, B - F and B + F / 4 have a configuration with the mask bit
;;;; 1 (the source alpha 255 added); B / 2 + F / 2 none (it multiplies the destination: not described).

(in-package :isel)

(gfx-declare-combines
 (source destination fixed destination 64) (source zero fixed destination 128)
 (zero source fixed destination 128) (source zero fixed destination 32))

(dolist (e *gfx-combines*)
  (destructuring-bind (a b c d fixed) e
    (declare (ignore c))
    (dolist (force '(0 1))
      (let ((r (d3d8-blend-match (gfx-combine-channel-form a b d fixed 's8 'd5) force)))
        (format t "combine ~{~D~^ ~} force ~D: ~(~S~)~%" e force (if (eq (first r) :exact) (second r) :none))))))

;; the write, the blend off: the guest keeps the source's top 5 bits
(dolist (force '(0 1))
  (format t "write force ~D: ~(~S~)~%" force (d3d8-write-match '(ash s8 -3) force)))
