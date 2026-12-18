;;;; fmode.lisp - float modes: where an ISA's floating point weakens or leaves IEEE 754, declared once.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; An ISA's float semantics are the primitives of float.lisp with its own rules around them (its NaNs,
;;;; flush to zero, clamping). Those rules stay in the ISA's files, where the interpreter runs them. A
;;;; float mode says the same thing once more, as data: what a solver, a cover or a prover needs to know of
;;;; the rules without reading them back from the code (the maintainer's rule: each ISA describes exactly
;;;; where it weakens or breaks IEEE semantics, and the deviations are part of its description, never a
;;;; hand case of a pair). IEEE 754 is the mode with no key. One ISA may declare several modes (A64's
;;;; FPCR, Alpha's instruction qualifiers): a mode is named, and its keys say what its controls select.
;;;;
;;;; (DEFFLOAT-MODE isa name key value ...), the keys:
;;;;
;;;;   :formats      the formats the mode computes in (:f16 :f32 :f64)
;;;;   :control      the state that selects the mode's variants: (slot (field pos width) ...)
;;;;   :rounding     the modes it rounds in: a list of core's keywords (:rne :rna :rtz :rup :rdn), with
;;;;                 :field (pos width) and :codes, the keyword of each value of the field, where a
;;;;                 control selects it; or one keyword, a mode fixed (PS2 VU :rtz)
;;;;   :nan-rule     which NaN an operation on NaNs gives: :first-operand (the first NaN operand quieted),
;;;;                 :snan-first (the first signalling NaN quieted, else the first quiet NaN), :default
;;;;                 (always the default NaN), :none (no NaN: :inf-nan :clamp-max)
;;;;   :default-nan  the NaN an invalid operation gives, by format: ((:f32 . bits) (:f64 . bits));
;;;;                 :core where it is float.lisp's (FDEFAULT-NAN: sign 0, the quiet bit only)
;;;;   :dn           where a control replaces every NaN result by the default NaN: (field pos)
;;;;   :snan         how a signalling NaN operand is taken: :quieted (its quiet bit set, invalid raised)
;;;;   :daz          a subnormal operand read as a zero of its sign: nil (never), t (always), or the
;;;;                 control's field (pos) that selects it; :daz-flag, the sticky flag it sets, if any
;;;;   :ftz          a subnormal result written as a zero of its sign: nil, t or (pos); :ftz-tiny
;;;;                 :before or :after rounding (the tininess it tests)
;;;;   :tininess     :before or :after rounding, for the underflow flag
;;;;   :exceptions   the flags: (:slot slot :sticky ((flag bit) ...)) with flag one of :invalid :divzero
;;;;                 :overflow :underflow :inexact :denormal; :traps nil where none is ever taken
;;;;   :inf-nan      :ieee, or :clamp-max (no infinity or NaN: the largest finite value instead)
;;;;   :denormals    :ieee or :none
;;;;   :fused        t where the mode has a fused multiply-add
;;;;   :fma-nan-order the NaN rule's operand order in a fused multiply-add A*B + C: a list of :addend,
;;;;                 :first, :second (A64: (:addend :first :second)); without it, :first :second :addend
;;;;   :fma-qnan-addend-invalid   t where a quiet NaN addend with infinity times zero gives the default NaN
;;;;
;;;; Keys a mode of one family needs and others do not:
;;;;
;;;;   :rounding-except   ((primitive . mode) ...): the operations that round otherwise (the EE FPU's quotient
;;;;                      and root, to nearest)
;;;;   :invalid-result    what an invalid operation gives where the mode has no NaN: :magnitude (the
;;;;                      operation on the operands' magnitudes, the EE's root of a negative number)
;;;;   :nan-rule          also :last-operand (the last NaN operand's: the Alpha's Fb before Fa)
;;;;   :snan              also :trap (an invalid operation trap, the Alpha without /S)
;;;;   :daz-otherwise     what a denormal operand is where :daz does not hold (:trap: the Alpha)
;;;;   :ftz-sign          :positive where a flushed result is +0 whatever its sign (the Alpha's true zero)
;;;;   :underflow, :inexact   :trap or :zero / nil: what those exceptions do in the mode (Alpha's /U, /I)
;;;;   :exceptions        also :last (the flags of the last operation, beside the sticky ones: FCR31) and
;;;;                      :per-lane (a vector unit's per-lane flags: the VUs' MAC)
;;;;
;;;; FLOAT-MODE gives a mode's keys; FLOAT-MODE-KEY one of them. Nothing in the kit reads a mode at run
;;;; time: isel reads them when it searches (src/isel/fnan.lisp: a guest's NaN rule on a host's).

(in-package :core)

(defvar *float-modes* nil
  "((isa name . keys) ...): every DEFFLOAT-MODE, the latest first")

(defmacro deffloat-mode (isa name &rest keys)
  "ISA's float mode NAME (a keyword) with KEYS (the header): data, read by isel"
  `(progn
     (setq *float-modes* (cons (list* ',isa ',name ',keys)
                               (remove-if (lambda (m) (and (eq (first m) ',isa) (eq (second m) ',name)))
                                          *float-modes*)))
     ',name))

(defun float-mode (isa &optional name)
  "the keys of ISA's float mode NAME, or of its first declared mode without NAME; nil for none (IEEE 754)"
  (let ((m (find-if (lambda (m) (and (eq (first m) isa) (or (null name) (eq (second m) name))))
                    (reverse *float-modes*))))
    (cddr m)))

(defun float-mode-key (isa key &optional name)
  "KEY of ISA's float mode NAME (FLOAT-MODE)"
  (getf (float-mode isa name) key))

(defun float-mode-default-nan (isa fmt &optional name)
  "the bits of the NaN ISA's mode gives for an invalid operation in FMT, or nil where it declares none"
  (let ((d (float-mode-key isa :default-nan name)))
    (cond ((eq d :core) (ieee-dnan (float-desc fmt)))
          ((consp d) (cdr (assoc fmt d)))
          (t nil))))

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defvar *grv-float-model* :exact "the build's float model: :exact or :unsafe (XSPE_FLOAT_MODEL)")
  ;; Pre-export core RVSDG (grv) symbols that host layers or isel/package.lisp may reference before
  ;; XSPE_CORE_GRV is loaded, so :isel inherits the exact :core symbols without shadowing.
  (export '(*grv-float-model* defgrv-kind grv-kind-list grv-kind-number grv-kind-prop
            grv-reset grv grv-root +grv-none+)
          :core))
