;;;; gpucal_step.lisp - an effort step's price on this machine, for a calibration (tests/isel/gpucal.cmake): the
;;;; cover's searches of a few expressions on the x86-64 host, each with a memo of its own, their steps (core's
;;;; EFFORT-CHECK, which the cover counts: tile.lisp) over their time. Prints "step FS", femtoseconds a step.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
(in-package :isel)
(setq *print-pretty* nil)
(x86-tiles)
(with-ppu-x86
  (let* ((ra '(:reg isa.ppc::ra)) (rb '(:reg isa.ppc::rb))
         (exprs (list `(wrap 64 (+ ,ra ,rb)) `(wrap 64 (logand ,ra (- ,ra 1)))
                      `(wrap 64 (logxor (logxor ,ra ,rb) ,rb)) `(wrap 64 (+ (+ (+ ,ra ,ra) ,ra) ,ra))
                      `(wrap 64 (logior ,ra (ash ,rb 3))) `(wrap 64 (- 0 ,ra))))
         (u0 *effort-used*)
         (t0 (get-internal-real-time)))
    (dotimes (r 40)
      (dolist (e exprs) (cover e :i64 nil (make-hash-table :test 'equal))))
    (let ((steps (- *effort-used* u0))
          (units (- (get-internal-real-time) t0)))
      (when (= steps 0)
        (error "gpucal_step: the cover counted no effort step"))
      (format t "step ~D~%" (floor (* units (floor 1000000000000000 internal-time-units-per-second)) steps))
      (format t "# ~D steps in ~D of ~D a second~%" steps units internal-time-units-per-second))))
