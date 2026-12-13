;;;; cost.lisp - the selected x86-64 cost model: sample forms, coverage.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :isa.x86)

(defun show-entry (e)
  (if e
      (format t "lat ~a rtp ~a uops ~a [~a] ~(~a~) units ~d"
              (cost-lat e) (cost-rtp e) (cost-uops e) (cost-ports e) (cost-src e) (cost-units e))
      (format t "unavailable")))

(defun show-form (name &optional (model *cost-cpu*))
  (multiple-value-bind (e class width) (x86-form-cost name model)
    (format t "~(~a~) ~(~a~) ~(~a~): " name (or class "unpriced") width)
    (show-entry e)
    (terpri)))

(format t "cpu model: ~(~a~) (~a)~%" *cost-cpu* (costm-doc (find-cost-model *cost-cpu*)))

(dolist (name '(add.r/m64.r64 add.r/m32.imm8 imul.r64.r/m64 imul.r/m64 mul.r/m64
                div.r/m32 div.r/m64 idiv.r/m64 shl.r/m64.cl shl.r/m64.imm8 shlx.r64a.r/m64.r64b
                popcnt.r64.r/m64 cmovne.r64.r/m64 sete.r/m8 lea.r64.m
                vpaddd.xmm.xmm.xmm/m128 vpaddd.ymm.ymm.ymm/m256 paddd.xmm.xmm/m128
                vpshufb.xmm.xmm.xmm/m128 vpshufb.ymm.ymm.ymm/m256 vpsllw.xmm.xmm.imm8
                vpsllw.xmm.xmm.xmm/m128 vpmulld.ymm.ymm.ymm/m256 vfmadd231ps.xmm.xmm.xmm/m128
                vdivpd.ymm.ymm.ymm/m256 vpmaskmovd.m128.xmm.xmm movbe.m64.r64 cpuid movsd))
  (show-form name))

(multiple-value-bind (priced total sem-priced sem lacking) (x86-cost-coverage)
  (format t "coverage: ~d of ~d forms priced, ~d of ~d with semantics; ~d priced but lacking in ~(~a~)~%"
          priced total sem-priced sem lacking *cost-cpu*))

;; per class: the forms and their mnemonics, named by ucas's description or added here (a class
;; of costgen's own, *X86-OWN-COST-CLASSES*, has all its mnemonics added)
(let ((forms (make-hash-table)) (mnemonics (make-hash-table)) (ucas 0) (added 0))
  (dolist (f (x86-form-list))
    (let ((class (x86-form-class f)))
      (when class
        (incf (gethash class forms 0))
        (pushnew (x86-mnemonic f) (gethash class mnemonics) :test #'string=))))
  (dolist (row *x86-cost-classes*)
    (let* ((class (car row))
           (names (sort (gethash class mnemonics) #'string<))
           (mine (remove-if (lambda (m) (eq (x86-mnemonic-source m class) :ucas)) names)))
      (when names
        (incf ucas (- (length names) (length mine)))
        (incf added (length mine))
        (format t "~(~a~): ~d forms, ~d mnemonics~@[, added: ~{~a~^ ~}~]~%"
                class (gethash class forms) (length names) mine))))
  (format t "mnemonics: ~d named by ucas, ~d added~%" ucas added))

;; the forms with semantics that have no class
(format t "unpriced with semantics:~{ ~(~a~)~}~%"
        (mapcar #'x86f-name (remove-if (lambda (f) (or (x86f-unread f) (x86-form-class f)))
                                       (x86-form-list))))
