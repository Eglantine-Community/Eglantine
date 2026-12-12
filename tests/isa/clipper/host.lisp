;; the CLIPPER as a host (src/isel/clipper.lisp): the tiles from the semantics, each CLIPPER instruction
;; covered by them and its plan checked on random inputs, and our program run on the guest model
(in-package :isel)

(defun clip-probe ()
  (let ((tiles (clipper-tiles)) (*print-pretty* nil))
    (format t "~D tiles:~{ ~(~A~)~}~%" (length tiles) (mapcar (lambda (tl) (getf tl :op)) tiles))
    (let* ((ts (clipper-clipper-tilings)) (ok 0) (n 0))
      (dolist (x ts)
        (when (second x)
          (incf n)
          (let ((v (verify-clipper (first x) (third x) (fourth x) (sixth x) 16)))
            (when (= v 16) (incf ok)))))
      (format t "~D instructions with one result, ~D covered, ~D of them verified 16/16~%"
              (length ts) n ok)
      (format t "not covered:~{ ~(~A~)~}~%" (mapcar #'first (remove-if #'second ts))))))

(clip-probe)
;; our program: guest instructions with their fields; each is covered by the tiles, the plan's code
;; encoded from the tiles' instructions, and both run on the guest model from the same random registers
(defparameter *clip-prog*
  '((isa.clipper::loadi :imm 1234 :r2 3) (isa.clipper::addw :r1 1 :r2 3) (isa.clipper::shli :imm 3 :r2 3)
    (isa.clipper::xori :imm #x5a5a :r2 3) (isa.clipper::andi32 :lo #x0000ffff :hi 0 :r2 3)
    (isa.clipper::storw-r12 :d 8 :r1 15 :r2 3) (isa.clipper::loadw-r12 :d 8 :r1 15 :r2 4)
    (isa.clipper::subw :r1 2 :r2 4) (isa.clipper::mulw :r1 1 :r2 4) (isa.clipper::negw :r1 4 :r2 5)
    (isa.clipper::rotw :r1 2 :r2 5) (isa.clipper::shai :imm -2 :r2 5) (isa.clipper::loadb-r12 :d 9 :r1 15 :r2 6)
    (isa.clipper::orw :r1 6 :r2 5)))

(defun clip-plan-insn (plan guest-fields)
  "the host instruction (name . plist) of the one-tile PLAN, its leaves the guest's field values"
  (let* ((tile (find (second plan) (clipper-tiles) :key (lambda (tl) (getf tl :op))))
         (plist nil))
    (loop for p in (getf tile :params) for sp in (nthcdr 4 plan)
          do (let* ((leaf (second sp))
                    (f (if (consp leaf) (second leaf) leaf)))
               (setq plist (list* (intern (symbol-name p) :keyword)
                                  (getf guest-fields (intern (symbol-name f) :keyword))
                                  plist))))
    ;; the fields that the body does not read (LO, HI as one value) come from the guest
    (loop for (k v) on guest-fields by #'cddr unless (getf plist k) do (setq plist (list* k v plist)))
    (cons (second plan) plist)))

(defun clip-parcels (insn)
  (let ((w (apply #'isa-encode 'isa.clipper:clipper insn))
        (n (/ (isa.clipper:clipper-op-bytes (find (car insn) (isa.clipper:clipper-ops)
                                                 :key #'isa.clipper:clipper-op-name)) 2)))
    (loop for k below n collect (ldb (byte 16 (- 48 (* 16 k))) w))))

(defvar *clip-rand* 12345)
(defun clip-rand () (setq *clip-rand* (ldb (byte 32 0) (+ (* *clip-rand* 1103515245) 12345))))

(defun clip-run-code (insns regs)
  "INSNS at 1000 from REGS (R15 the data at 8000) -> R0..R15, the flags, the words at 8008"
  (let ((cpu (isa.clipper:make-clipper)) (at #x1000) (end 0))
    (with-isa (isa.clipper:clipper)
      (set-mem 32 #x8008 0)
      (dolist (i insns)
        (dolist (p (clip-parcels i)) (set-mem 16 at p) (incf at 2)))
      (setq end at))
    (loop for v in regs for k from 0 do (setf (aref (isa.clipper:clipper-r cpu) k) v))
    (setf (aref (isa.clipper:clipper-r cpu) 15) #x8000 (isa.clipper:clipper-pc cpu) #x1000)
    (isa.clipper:clipper-run cpu end 100)
    (list (coerce (isa.clipper:clipper-r cpu) 'list) (logand (isa.clipper:clipper-psw cpu) 15)
          (with-isa (isa.clipper:clipper) (mem 32 #x8008)))))

(defun clip-program ()
  (let* ((tilings (clipper-clipper-tilings))
         (host (loop for g in *clip-prog*
                     collect (let ((x (find (car g) tilings :key #'first)))
                               (unless (second x) (error "~S is not covered" (car g)))
                               (clip-plan-insn (third x) (cdr g)))))
         (agree 0) (*print-pretty* nil))
    (format t "program: ~D instructions, ~D parcels as host code:~{ ~(~A~)~}~%" (length host)
            (reduce #'+ (mapcar (lambda (i) (length (clip-parcels i))) host)) (mapcar #'car host))
    (dotimes (k 32)
      (let ((regs (loop repeat 16 collect (clip-rand))))
        (when (equal (clip-run-code *clip-prog* regs) (clip-run-code host regs)) (incf agree))))
    (let ((one (clip-run-code host (loop for k below 16 collect (* k 1000)))))
      (format t "from Rk = 1000k: R3 ~X, R4 ~X, R5 ~X, R6 ~X, the word at 8008 ~X; ~D/32 runs agree~%"
              (nth 3 (first one)) (nth 4 (first one)) (nth 5 (first one)) (nth 6 (first one)) (third one) agree))))

(clip-program)
