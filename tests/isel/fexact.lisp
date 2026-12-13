;; The float exact cases (src/isel/fexact.lisp): the facts read off the SPU's widened single,
;; the identities offered only where their conditions hold, and each identity checked on
;; sampled operands in every mode against the reference primitives, with the conditions
;; shown to be needed (the same rule on operands that break them differs).
(in-package :isel)

(defparameter *wide-x* (macroexpand-1 '(isa.spu::spu-wide x)))
(defparameter *wide-y* (macroexpand-1 '(isa.spu::spu-wide y)))

;; 1. the facts of a widened single: 29 trailing zero fraction bits, exponents 896..1151
(let ((*print-pretty* nil))
  (format t "widened single: ~S~%" (multiple-value-list (double-facts *wide-x*)))
  (format t "a plain double: ~S~%" (multiple-value-list (double-facts 'd)))
  (format t "product of widened singles exact: ~A; of plain doubles: ~A~%"
          (and (fexact-product *wide-x* *wide-y*) t) (and (fexact-product 'd 'e) t))
  (format t "alternatives of a product rounded toward zero:~%  ~S~%"
          (fexact-alternatives `(fmul :f64 :rtz ,*wide-x* ,*wide-y*)))
  (format t "  of plain doubles: ~S~%" (fexact-alternatives '(fmul :f64 :rtz d e)))
  (format t "a sum rounded toward zero has ~D alternative; rounded down ~D (rdn's -0 of x + -x)~%"
          (length (fexact-alternatives `(fadd :f64 :rtz ,*wide-x* ,*wide-y*)))
          (length (fexact-alternatives `(fadd :f64 :rdn ,*wide-x* ,*wide-y*)))))

;; 2. sampled checks: SPU singles, half of them at the edges of the extended range
(defun rbit ()
  ;; a coin from the generator's top bit: its low bits have short periods
  ;; (bit 0 alternates), so (rnd 1) would give every sample of a sequence one sign
  (ash (rnd 31) -30))

(defun sample-single ()
  (let ((e (if (= (rbit) 0) (nth (rnd 3) '(0 1 2 127 128 253 254 255)) (rnd 8)))
        (f (if (= (rbit) 0) (nth (rnd 2) '(0 1 #x7FFFFF #x400000)) (rnd 23))))
    (logior (ash (rbit) 31) (ash e 23) f)))

(defun sample-double ()
  ;; a finite binary64 of any exponent but the top ones (no infinities or NaNs)
  (logior (ash (rbit) 63) (ash (mod (rnd 11) 2040) 52) (rnd 52)))

(defun count-differences (a b pairs vars)
  "how many of PAIRS (values of VARS) give A and B different bits"
  (let ((fa (eval `(function (lambda ,vars ,a)))) (fb (eval `(function (lambda ,vars ,b)))) (n 0))
    (dolist (p pairs n)
      (unless (= (funcall fa (car p) (cdr p)) (funcall fb (car p) (cdr p))) (incf n)))))

(let ((singles (loop repeat 300 collect (cons (sample-single) (sample-single))))
      (doubles (loop repeat 300 collect (cons (sample-double) (sample-double)))))
  ;; the samples' signs, so a generator that gives one sign shows
  (format t "negative samples: ~D and ~D of 300 singles, ~D and ~D of 300 doubles~%"
          (count-if (lambda (p) (logbitp 31 (car p))) singles) (count-if (lambda (p) (logbitp 31 (cdr p))) singles)
          (count-if (lambda (p) (logbitp 63 (car p))) doubles) (count-if (lambda (p) (logbitp 63 (cdr p))) doubles))
  (dolist (rm '(:rtz :rup :rdn :rne))
    (format t "product in ~(~A~) = in rne, widened singles: ~D of 300 differ~%" rm
            (count-differences `(fmul :f64 ,rm ,*wide-x* ,*wide-y*) `(fmul :f64 :rne ,*wide-x* ,*wide-y*)
                               singles '(x y))))
  (format t "  plain doubles, toward zero (the condition broken): ~D of 300 differ~%"
          (count-differences '(fmul :f64 :rtz d e) '(fmul :f64 :rne d e) doubles '(d e)))
  (dolist (rm '(:rtz :rup))
    (format t "sum in ~(~A~) = TwoSum's step, widened singles: ~D of 300 differ~%" rm
            (count-differences `(fadd :f64 ,rm ,*wide-x* ,*wide-y*) (fexact-step-sum *wide-x* *wide-y* rm)
                               singles '(x y))))
  (format t "  the step toward +inf used for toward zero (wrong): ~D of 300 differ~%"
          (count-differences `(fadd :f64 :rtz ,*wide-x* ,*wide-y*) (fexact-step-sum *wide-x* *wide-y* :rup)
                             singles '(x y)))
  (format t "  no step at all (wrong): ~D of 300 differ~%"
          (count-differences `(fadd :f64 :rtz ,*wide-x* ,*wide-y*) `(fadd :f64 :rne ,*wide-x* ,*wide-y*)
                             singles '(x y))))

;; 3. the cases the x86 float lanes use: a fused multiply-add of an exact product is
;; the sum of that product; a difference is the sum of the negated subtrahend; the
;; sign-bit spellings of a sign, a zero test and an order; the facts of an exact product
(defparameter *wide-z* (macroexpand-1 '(isa.spu::spu-wide z)))

(defun count-differences-n (a b tuples vars)
  "how many of TUPLES (values of VARS) give A and B different values"
  (let ((fa (eval `(function (lambda ,vars ,a)))) (fb (eval `(function (lambda ,vars ,b)))) (n 0))
    (dolist (p tuples n)
      (unless (eql (apply fa p) (apply fb p)) (incf n)))))

(defun low-zero-count (x) (if (= x 0) 52 (min 52 (1- (integer-length (logand x (- x)))))))

(let* ((*print-pretty* nil)
       (triples (loop repeat 300 collect (list (sample-single) (sample-single) (sample-single))))
       (dtriples (loop repeat 300 collect (list (sample-double) (sample-double) (sample-double))))
       (fma `(ffma :f64 :rtz ,*wide-x* ,*wide-y* ,*wide-z*))
       (alt (fexact-alternatives fma)))
  (format t "a fused multiply-add of widened singles has ~D alternative: ~S~%"
          (length alt) (and alt (list (car (first alt)) (car (fourth (first alt))))))
  (dolist (rm '(:rtz :rup :rdn :rne))
    (format t "fused multiply-add in ~(~A~) = the sum of the product, widened singles: ~D of 300 differ~%" rm
            (count-differences-n `(ffma :f64 ,rm ,*wide-x* ,*wide-y* ,*wide-z*)
                                 (first (fexact-alternatives `(ffma :f64 ,rm ,*wide-x* ,*wide-y* ,*wide-z*)))
                                 triples '(x y z))))
  (format t "  plain doubles (the condition broken): ~D alternatives; the same rule differs on ~D of 300~%"
          (length (fexact-alternatives '(ffma :f64 :rtz d e g)))
          (count-differences-n '(ffma :f64 :rtz d e g) '(fadd :f64 :rtz (fmul :f64 :rne d e) g) dtriples '(d e g)))
  (dolist (rm '(:rtz :rup :rdn))
    (format t "difference in ~(~A~) = the sum of the negated subtrahend, plain doubles: ~D of 300 differ~%" rm
            (count-differences-n `(fsub :f64 ,rm d e) (first (fexact-alternatives `(fsub :f64 ,rm d e)))
                                 dtriples '(d e g))))
  (format t "  the sum of the subtrahend itself (wrong): ~D of 300 differ~%"
          (count-differences-n '(fsub :f64 :rtz d e) '(fadd :f64 :rtz d e) dtriples '(d e g)))
  ;; the sign-bit spellings, on doubles with zeros among them
  (let ((ds (loop repeat 300 collect (list (if (= (rnd 2) 0) (ash (rbit) 63) (sample-double))
                                           (if (= (rnd 2) 0) (ash (rbit) 63) (sample-double)) 0)))
        (wx `(wrap 63 ,*wide-x*)) (wy `(wrap 63 ,*wide-y*)))
    (format t "sign = bit 63: ~D of 300 differ; zero test = the magnitude bits zero: ~D of 300 differ~%"
            (count-differences-n '(fsign :f64 d) (first (fexact-alternatives '(fsign :f64 d))) ds '(d e g))
            (count-differences-n '(b2i (fzero-p :f64 d)) `(b2i ,(first (fexact-alternatives '(fzero-p :f64 d))))
                                 ds '(d e g)))
    (format t "order of two widened singles' magnitudes = their patterns' order: ~D alternative, ~D of 300 differ~%"
            (length (fexact-alternatives `(flt :f64 ,wx ,wy)))
            (count-differences-n `(flt :f64 ,wx ,wy) (first (fexact-alternatives `(flt :f64 ,wx ,wy)))
                                 triples '(x y z)))
    (format t "  of signed doubles (the condition broken): ~D alternatives; the patterns' order differs on ~D of 300~%"
            (length (fexact-alternatives '(flt :f64 d e)))
            (count-differences-n '(flt :f64 d e) '(b2i (< d e)) ds '(d e g)))
    ;; with no fact, the keys behind tests that neither is a NaN: on doubles with NaNs and
    ;; infinities among them (an exponent of all ones, a fraction or none, either sign), drawn
    ;; from a generator of their own so the samples after them are the ones they were
    (let* ((*seed* 20261207)
           (nds (loop repeat 300
                     collect (list (if (= (rnd 2) 0) (logior #x7FF0000000000000 (ash (rbit) 63) (if (= (rbit) 0) 0 (rnd 52))) (sample-double))
                                   (if (= (rnd 2) 0) (logior #x7FF0000000000000 (ash (rbit) 63) (if (= (rbit) 0) 0 (rnd 52))) (sample-double))
                                   0))))
      (dolist (op '(flt fle feq))
        (format t "  ~(~A~) of doubles, NaNs and infinities among them, by keys behind NaN tests: ~D of 300 differ~%" op
                (count-differences-n `(,op :f64 d e) (first (fexact-alternatives `(,op :f64 d e))) nds '(d e g)))))
    ;; any two patterns that are no NaN, by their order keys: the signed widened singles
    ;; (the facts allow it), and the rule itself on signed doubles and zeros of both signs
    (dolist (op '(flt fle feq))
      (format t "~(~A~) of signed widened singles by order keys: ~D alternative, ~D of 300 differ; of doubles: ~D of 300 differ~%"
              op (length (fexact-alternatives `(,op :f64 ,*wide-x* ,*wide-y*)))
              (count-differences-n `(,op :f64 ,*wide-x* ,*wide-y*) (first (fexact-alternatives `(,op :f64 ,*wide-x* ,*wide-y*)))
                                   triples '(x y z))
              (count-differences-n `(,op :f64 d e)
                                   `(b2i (,(ecase op (flt '<) (fle '<=) (feq '=)) ,(fkey 'd) ,(fkey 'e)))
                                   ds '(d e g))))
    (format t "  the patterns as two's complement integers, no key (wrong): ~D of 300 differ~%"
            (count-differences-n '(flt :f64 d e) '(b2i (< (sext 64 d) (sext 64 e))) ds '(d e g)))
    ;; a signed word converted, by the magic number
    (let ((words (loop repeat 300 collect (list (if (= (rnd 2) 0) (nth (rnd 2) '(0 1 #x7FFFFFFF #x80000000)) (rnd 32)) 0 0))))
      (format t "a signed word converted = by its offset fraction: ~D alternative, ~D of 300 differ~%"
              (length (fexact-alternatives '(int-to-f :f64 :rne (sext 32 d))))
              (count-differences-n '(int-to-f :f64 :rne (sext 32 d)) (first (fexact-alternatives '(int-to-f :f64 :rne (sext 32 d))))
                                   words '(d e g)))
      (format t "  a signed word without the 2^31 offset (wrong): ~D of 300 differ~%"
              (count-differences-n '(int-to-f :f64 :rne (sext 32 d))
                                   '(fsub :f64 :rne (logior (wrap 32 d) #x4330000000000000) #x4330000000000000)
                                   words '(d e g))))
    ;; a widened single scaled and truncated to a word, signed and unsigned, by the magic number
    (dolist (b '((#x-80000000 #x7FFFFFFF) (0 #xFFFFFFFF)))
      (let ((e `(fcvt-to-int :f64 :rtz (fmul :f64 :rne ,*wide-x* ,(ash (+ 1023 20) 52)) ,@b)))
        (format t "truncation to [~D, ~D] by the magic number: ~D alternative, ~D of 300 differ; as a word: ~D of 300 differ~%"
                (first b) (second b) (length (fexact-alternatives e))
                (count-differences-n e (first (fexact-alternatives e)) triples '(x y z))
                (count-differences-n `(wrap 32 ,e) (first (fexact-alternatives `(wrap 32 ,e))) triples '(x y z)))))
    (let ((e `(fcvt-to-int :f64 :rtz (fmul :f64 :rne ,*wide-x* ,(ash (+ 1023 20) 52)) #x-80000000 #x7FFFFFFF)))
      (format t "  rounded to nearest, no step toward zero (wrong): ~D of 300 differ~%"
              (count-differences-n e `(let ((d (fmul :f64 :rne ,*wide-x* ,(ash (+ 1023 20) 52))))
                                       (if (= (fle :f64 ,(integer-double-bits #x80000000) d) 1) #x7FFFFFFF
                                           (if (= (fle :f64 d ,(integer-double-bits #x-80000001)) 1) #x-80000000
                                               (sext 64 (wrap 64 (- (fadd :f64 :rne d #x4338000000000000) #x4338000000000000))))))
                                   triples '(x y z)))))
  ;; the facts of an exact product, against the products themselves
  (multiple-value-bind (z lo hi) (double-facts `(fmul :f64 :rtz ,*wide-x* ,*wide-y*))
    (let ((fp (eval `(function (lambda (x y) (fmul :f64 :rne ,*wide-x* ,*wide-y*))))) (bad 0))
      (dolist (p triples)
        (let ((v (funcall fp (first p) (second p))))
          (unless (or (= (ldb (byte 63 0) v) 0)
                      (and (>= (low-zero-count (ldb (byte 52 0) v)) z) (<= lo (ldb (byte 11 52) v) hi)))
            (incf bad))))
      (format t "product of widened singles: ~D trailing zeros, exponents ~D..~D; ~D of 300 products outside~%"
              z lo hi bad))))

;; a status as these lines show it: without what the solver chose (a counterexample, the
;; values there), so a refutation is its name and an unknown its reason up to them
(defun status-shown (r)
  (cond ((eq (car r) :refuted) :refuted)
        ((and (eq (car r) :unknown) (stringp (second r)) (search " when run at" (second r)))
         (list :unknown (subseq (second r) 0 (or (search " give" (second r)) (search " when run at" (second r))))))
        (t r)))

;; 4. the prover's floats (src/isel/prove.lisp): an IEEE operation is a function of its
;; operands' bits (equal operands, swapped ones for a product, give equal results), its
;; result free when an operand is not finite, and the guest is spelled by the exact
;; cases first; each wrong question must be refuted (as an hle build answers: a wrong
;; question's model often sits at an input where the sides agree, part 6)
(let ((*print-pretty* nil) (singles '((x . 32) (y . 32) (z . 32))) (doubles '((d . 64) (e . 64)))
      (*prove-build-mode* :hle)
      (finite '(and (/= (bit-field d 52 11) 2047) (/= (bit-field e 52 11) 2047))))
  (flet ((show (what r) (format t "~A: ~(~S~)~%" what (status-shown r))))
    (show "a product of widened singles toward zero = to nearest even"
          (prove-same `(fmul :f64 :rtz ,*wide-x* ,*wide-y*) `(fmul :f64 :rne ,*wide-x* ,*wide-y*) :fields singles))
    (show "  its operands swapped"
          (prove-same `(fmul :f64 :rtz ,*wide-x* ,*wide-y*) `(fmul :f64 :rne ,*wide-y* ,*wide-x*) :fields singles))
    (show "  a sum for the product (wrong)"
          (prove-same `(fmul :f64 :rtz ,*wide-x* ,*wide-y*) `(fadd :f64 :rne ,*wide-x* ,*wide-y*) :fields singles))
    (show "  of plain doubles (wrong: not exact)"
          (prove-same '(fmul :f64 :rtz d e) '(fmul :f64 :rne d e) :fields doubles))
    (show "one product of plain doubles against itself (an operand may not be finite)"
          (prove-same '(fmul :f64 :rne d e) '(fmul :f64 :rne d e) :fields doubles))
    (show "  finite operands assumed"
          (prove-same '(fmul :f64 :rne d e) '(fmul :f64 :rne d e) :fields doubles :assume finite))
    ;; a host form's result is free only where IEEE gives a NaN: an infinity is a value
    (show "one sum against itself, d any value but a NaN, e finite (d may be an infinity)"
          (prove-same '(fadd :f64 :rne d e) '(fadd :f64 :rne d e) :fields doubles
                      :assume '(and (not (fnan-p :f64 d)) (/= (bit-field e 52 11) 2047))))
    (show "  e any value but a NaN too (an infinity less itself is a NaN)"
          (prove-same '(fadd :f64 :rne d e) '(fadd :f64 :rne d e) :fields doubles
                      :assume '(and (not (fnan-p :f64 d)) (not (fnan-p :f64 e)))))
    (show "one product against itself, no NaN, no zero operand (an infinity times a value)"
          (prove-same '(fmul :f64 :rne d e) '(fmul :f64 :rne d e) :fields doubles
                      :assume '(and (not (fnan-p :f64 d)) (not (fnan-p :f64 e)) (not (fzero-p :f64 d)) (not (fzero-p :f64 e)))))
    (show "a fused multiply-add of widened singles = the sum of the product"
          (prove-same `(ffma :f64 :rtz ,*wide-x* ,*wide-y* ,*wide-z*)
                      `(fadd :f64 :rtz (fmul :f64 :rne ,*wide-x* ,*wide-y*) ,*wide-z*) :fields singles))
    (show "a difference = the sum of the negated subtrahend"
          (prove-same '(fsub :f64 :rne d e) '(fadd :f64 :rne d (fneg :f64 e)) :fields doubles :assume finite))
    (show "  of the subtrahend itself (wrong)"
          (prove-same '(fsub :f64 :rne d e) '(fadd :f64 :rne d e) :fields doubles :assume finite))
    ;; a result toward zero is an infinity only where the exact result is one, and then every
    ;; mode's (FLOAT-DIRECTED-FACTS): a sum toward zero with its last bit set where it is inexact
    ;; (a rounding to odd) is no NaN; the sum to nearest even overflows to an infinity, inexact
    (let ((valid '(and (not (fnan-p :f64 d)) (not (fnan-p :f64 e))
                       (not (and (finf-p :f64 d) (finf-p :f64 e) (/= (fsign :f64 d) (fsign :f64 e))))))
          (inexact '(/= (logand (fflags fadd :f64 :rtz d e) 16) 0)))
      (show "a sum toward zero made odd where inexact is no NaN (no NaN operand, no invalid sum)"
            (prove-same `(b2i (fnan-p :f64 (if ,inexact (logior (fadd :f64 :rtz d e) 1) (fadd :f64 :rtz d e)))) 0
                        :fields doubles :assume valid))
      (show "  the sum to nearest even made odd (wrong: an overflow is an infinity, inexact)"
            (prove-same `(b2i (fnan-p :f64 (if ,inexact (logior (fadd :f64 :rne d e) 1) (fadd :f64 :rne d e)))) 0
                        :fields doubles :assume valid))
      ;; a conversion between the formats is a function of its operand's bits in its mode
      (show "a double as a single and back against itself, no NaN"
            (prove-same '(fcvt :f64 :f32 :rne (fcvt :f32 :f64 :rne d)) '(fcvt :f64 :f32 :rne (fcvt :f32 :f64 :rne d))
                        :fields doubles :assume '(not (fnan-p :f64 d))))
      (show "  toward zero for to nearest even (wrong)"
            (prove-same '(fcvt :f64 :f32 :rne (fcvt :f32 :f64 :rne d)) '(fcvt :f64 :f32 :rne (fcvt :f32 :f64 :rtz d))
                        :fields doubles :assume '(not (fnan-p :f64 d)))))
    ;; a NaN in a comparison is a test of the operand's bits (IEEE 754-2019, 5.11), on both
    ;; sides and for any operand: two values are unordered when one is a NaN, and a value is
    ;; unequal to itself only when it is one (tile.lisp's rewrites of FUNORD, isel_egraph)
    (show "unordered = either operand unequal to itself"
          (prove-same '(funord :f64 d e) '(logior (- 1 (feq :f64 d d)) (- 1 (feq :f64 e e))) :fields doubles))
    (show "  of singles"
          (prove-same '(funord :f32 x y) '(logior (- 1 (feq :f32 x x)) (- 1 (feq :f32 y y))) :fields singles))
    (show "  with a zero = the other unequal to itself"
          (prove-same '(funord :f32 x 0) '(- 1 (feq :f32 x x)) :fields singles))
    (show "  the first operand's test alone (wrong)"
          (prove-same '(funord :f64 d e) '(- 1 (feq :f64 d d)) :fields doubles))
    (show "a value equal to itself = it is no NaN"
          (prove-same '(feq :f64 d d) '(b2i (not (fnan-p :f64 d))) :fields doubles))
    (show "  always (wrong)" (prove-same '(feq :f64 d d) 1 :fields doubles))
    (show "  equal to another value of the same bits but one (wrong)"
          (prove-same '(feq :f64 d (logxor d 1)) '(b2i (not (fnan-p :f64 d))) :fields doubles))
    ;; a single's comparisons by their bits (FEXACT-F32-COMPARE): related to each other, as a host's
    ;; predicate table reads them (VMX's vcmpgefp is fle, the table's GE reads flt and feq)
    (show "a single's <= = its < or its ="
          (prove-same '(fle :f32 x y) '(logior (flt :f32 x y) (feq :f32 x y)) :fields singles))
    (show "  its < alone (wrong)" (prove-same '(fle :f32 x y) '(flt :f32 x y) :fields singles))
    (show "a single's < = not >= and ordered"
          (prove-same '(flt :f32 x y) '(b2i (and (= (fle :f32 y x) 0) (= (funord :f32 x y) 0))) :fields singles))))

;; the fact the prover takes of the directed roundings (prove.lisp, FLOAT-DIRECTED-FACTS), against the
;; reference primitives on the edges (the infinities, the largest finite values, 1, the zeros, 2^1023, the
;; smallest denormal, each with each): where an operation toward zero gives an infinity, every other mode
;; gives it too; the same said of the result to nearest even is wrong at an overflow
(let* ((edges '(#x7FF0000000000000 #xFFF0000000000000 #x7FEFFFFFFFFFFFFF #xFFEFFFFFFFFFFFFF #x3FF0000000000000
                #x0000000000000000 #x8000000000000000 #x7FE0000000000000 #x0000000000000001))
       (pairs (loop for a in edges append (loop for b in edges collect (cons a b)))))
  (flet ((count-infinite (mode others)
           (let ((infinite 0) (differ 0))
             (dolist (op '(fadd fsub fmul fdiv))
               (let ((fz (eval `(function (lambda (d e) (,op :f64 ,mode d e)))))
                     (fo (mapcar (lambda (m) (eval `(function (lambda (d e) (,op :f64 ,m d e))))) others)))
                 (dolist (p pairs)
                   (let ((z (funcall fz (car p) (cdr p))))
                     (when (= (logand z #x7FFFFFFFFFFFFFFF) #x7FF0000000000000)
                       (incf infinite)
                       (unless (every (lambda (f) (= (funcall f (car p) (cdr p)) z)) fo) (incf differ)))))))
             (list infinite differ))))
    (format t "an infinite result toward zero is every mode's: ~{~D of 324 infinite, ~D differ in another mode~}~%"
            (count-infinite :rtz '(:rne :rup :rdn)))
    (format t "  an infinite result to nearest even (wrong: an overflow): ~{~D of 324 infinite, ~D differ in another mode~}~%"
            (count-infinite :rne '(:rtz :rup :rdn)))))

;; 5. a value a LET names is read as the value written in place. The cover reads a guest's
;; lane as one tree with no names; the prover meets the same lane with its LETs (a narrowing's
;; double, VMAP's lane variable). Every fact must give both the same answer, or the prover
;; spells the guest otherwise than the plan was made and refutes a plan that is right: an
;; order of a named quotient left a free function where the plan compares integers, and the
;; magic-number sum of a named word left free where the plan's product needs it finite.
(let* ((*print-pretty* nil) (singles '((x . 32))) (*prove-build-mode* :hle)
       (one #x3FF0000000000000) (magic #x4330000000000000)
       (quotient `(fdiv :f64 :rtz ,one ,*wide-x*))
       (narrow (macroexpand-1 '(isa.spu::spu-narrow d))))
  (labels ((show (what r) (format t "~A: ~(~S~)~%" what (status-shown r)))
           ;; a narrowing of D as symexec hands it over (a magnitude is the sign cleared),
           ;; D a name or a form written in place
           (narrowing (d &optional (x narrow))
             (cond ((eq x 'd) d)
                   ((atom x) x)
                   ((equal x '(fabs :f64 d)) `(wrap 63 ,d))
                   (t (mapcar (lambda (y) (narrowing d y)) x))))
           (named (form) `(let ((d ,form)) ,(narrowing 'd))))
    ;; the facts, asked of the name and of the form
    (let ((*fexact-bindings* (list (list* 'd quotient nil))))
      (format t "a quotient no NaN: in place ~A, by its name ~A; its magnitude ordered by keys: in place ~D alternative, by its name ~D~%"
              (and (fnonnan-p quotient) t) (and (fnonnan-p 'd) t)
              (length (fexact-alternatives `(flt :f64 (wrap 63 ,quotient) ,isa.spu::+smin-d+)))
              (length (fexact-alternatives `(flt :f64 (wrap 63 d) ,isa.spu::+smin-d+)))))
    (let ((*fexact-bindings* (list (list* 'v '(lane 32 r 0) nil))))
      (format t "a word's magic-number pattern: facts in place ~S, by its name ~S~%"
              (multiple-value-list (double-facts `(logior (wrap 32 x) ,magic)))
              (multiple-value-list (double-facts `(logior v ,magic)))))
    ;; a name is its form where the form stands: d names a widened single outside (finite);
    ;; inside, a d bound to 1 divided by that d (an infinity when it is zero, never a NaN)
    (let* ((outer (list (list* 'd *wide-x* nil)))
           (*fexact-bindings* (cons (list* 'd `(fdiv :f64 :rne ,one d) outer) outer)))
      (format t "a name bound to a form of the outer name: finite ~A (the outer one alone: ~A), no NaN ~A~%"
              (and (fexact-finite-p 'd) t) (let ((*fexact-bindings* outer)) (and (fexact-finite-p 'd) t))
              (and (fnonnan-p 'd) t)))
    ;; one reading for every fact (FEXACT-FORM, FEXACT-SIGN): a sign cleared or flipped in each
    ;; of its spellings, of the quotient in place and by its name; a constant by a name; the
    ;; low zero bits, the range and the width of what a name names, a name's name too
    (let ((*fexact-bindings* (list (list* 'd quotient nil))) (m (1- (ash 1 63))) (top (ash 1 63)))
      (format t "no NaN, the sign cleared or flipped:~{ ~A~}~%"
              (loop for q in (list quotient 'd)
                    append (loop for e in (list `(fabs :f64 ,q) `(wrap 63 ,q) `(logand ,q ,m) `(logand ,m ,q)
                                                `(fneg :f64 ,q) `(logxor ,q ,top) `(logxor ,top ,q))
                                 collect (if (fnonnan-p e) "T" "NIL"))))
      (format t "  ordered by keys under each: ~{~D~^ ~} alternative~%"
              (loop for e in (list `(fabs :f64 d) `(wrap 63 d) `(logand ,m d) `(fneg :f64 d))
                    collect (length (fexact-alternatives `(flt :f64 ,e ,isa.spu::+smin-d+))))))
    (let* ((names (list (list* 'k one nil)))
           (*fexact-bindings* (cons (list* 'c 'k names) names)))
      (format t "a quotient of a constant by its name's name: no NaN ~A, ~D alternative toward zero~%"
              (and (fnonnan-p `(fdiv :f64 :rne c ,*wide-x*)) t)
              (length (fexact-alternatives `(fdiv :f64 :rtz c ,*wide-x*)))))
    (let* ((n1 (list (list* 'w '(lane 32 r 0) nil)))
           (n2 (cons (list* 'f '(ash w 29) n1) n1))
           (*fexact-bindings* (cons (list* 'e '(+ (bit-field w 23 8) 896) n2) n2))
           (*field-widths* '((w . 5))))
      ;; (w is a field's name too, 5 bits wide: the variable is not the field)
      (format t "named parts of a pattern: low zero bits ~D, width ~S, an exponent's range ~S, the word's ~S, facts ~S~%"
              (low-zero-bits 'f) (fexact-int-width '(logior f 1))
              (multiple-value-list (fexact-range 'e)) (multiple-value-list (fexact-range 'w))
              (multiple-value-list (double-facts '(logior (ash e 52) (wrap 52 f))))))
    ;; the prover's two readings of one lane: the guest's with its LET, the plan's in place
    (show "1/x toward zero narrowed, its double named = written in place"
          (prove-same (named quotient) (narrowing quotient) :fields singles))
    ;; the narrowing cuts the place the step moves: each of its readers is one of single
    ;; precision (part 7), so the guest's quotient is read as the one to nearest even
    (show "  the quotient to nearest even, no step toward zero"
          (prove-same (named quotient) (narrowing `(fdiv :f64 :rne ,one ,*wide-x*)) :fields singles))
    ;; a field from a lower bit is no reader of single precision: not proved
    (show "  its field from bit 28, of the quotient to nearest even (no such reader)"
          (prove-same `(let ((d ,quotient)) (bit-field d 28 24)) `(bit-field (fdiv :f64 :rne ,one ,*wide-x*) 28 24)
                      :fields singles))
    (show "  the square root's quotient for it (wrong)"
          (prove-same (named quotient)
                      (narrowing `(fdiv :f64 :rtz ,one (fsqrt :f64 :rne (wrap 63 ,*wide-x*)))) :fields singles))
    (show "an unsigned word converted and narrowed, the word named = written in place"
          (prove-same `(let ((v (wrap 32 x))) ,(named `(fmul :f64 :rne (int-to-f :f64 :rne v) ,one)))
                      (narrowing `(fmul :f64 :rne (int-to-f :f64 :rne (wrap 32 x)) ,one)) :fields singles))
    (show "  the signed conversion for it (wrong)"
          (prove-same `(let ((v (wrap 32 x))) ,(named `(fmul :f64 :rne (int-to-f :f64 :rne v) ,one)))
                      (narrowing `(fmul :f64 :rne (int-to-f :f64 :rne (sext 32 (wrap 32 x))) ,one)) :fields singles))
    ;; the narrowing as the description writes it (a magnitude by fabs), named and in place
    (show "1/x toward zero narrowed as written (fabs), its double named = written in place"
          (prove-same `(isa.spu::spu-narrow ,quotient) (subst quotient 'd narrow) :fields singles))
    (show "  the root's quotient for it (wrong)"
          (prove-same `(isa.spu::spu-narrow ,quotient)
                      (subst `(fdiv :f64 :rtz ,one (fsqrt :f64 :rne (wrap 63 ,*wide-x*))) 'd narrow) :fields singles))))

;; 6. a counterexample is run before it refutes. A float operation is a free function in the
;; solver's question, so a model may give one a value IEEE 754 does not: both sides are then
;; blasted again with the model's inputs as constants, each float operation the primitive.
;; Equal there, the counterexample was the model's and the answer is unknown, with that
;; reason; different, it is a refutation with both values. (What the solver chose is left out
;; of these lines: the values are checked against the primitives instead.)
;; The free functions are a product and a sum: the orders of binary64 and of binary32 values have
;; spellings by their bits (part 3, FEXACT-F32-COMPARE), so they are no free functions any more.
(let ((*print-pretty* nil) (doubles '((d . 64) (e . 64)))
      (finite '(and (/= (bit-field d 52 11) 2047) (/= (bit-field e 52 11) 2047)))
      (one #x3FF0000000000000) (two #x4000000000000000))
  (labels ((at (r name) (cdr (assoc name (second r))))
           (head (r) (second (status-shown r)))
           (values-of (r) (getf (cddr r) :values))
           (show (what r guest)
             ;; the status; for a refutation that was run, that the sides differ and that the
             ;; guest's value is the primitive's at the counterexample's inputs
             (format t "~A: ~(~A~)~A~A~A~A~A~%"
                     what (car r)
                     (if (eq (car r) :unknown) (format nil " ~S" (head r)) "")
                     (if (values-of r)
                         (format nil ", values differ ~A~A"
                                 (if (equal (first (values-of r)) (second (values-of r))) "NIL" "T")
                                 (if guest
                                     (format nil ", the guest's is the primitive's ~A"
                                             (if (eql (first (values-of r)) (funcall guest (at r 'd) (at r 'e))) "T" "NIL"))
                                     ""))
                         "")
                     (if (getf (cddr r) :fed)
                         (format nil ", ~D host form fed operands whose result is a NaN~A" (length (getf (cddr r) :fed))
                                 (if (getf (cddr r) :other) " (the sides agree with the primitive's value there)" ""))
                         "")
                     (if (getf (cddr r) :not-run) (format nil ", not run: ~A" (getf (cddr r) :not-run)) "")
                     (if (getf (cddr r) :sampled) ", by a sampled input" ""))))
    (format t "this build answers as ~(~A~)~%" (prove-build-mode))
    ;; the maintainer's rule: a sampled input may refute for HLE; on LLE a counterexample that
    ;; was the model's is unknown. Each question as each build answers it
    (dolist (mode '(:hle :lle))
      (let ((*prove-build-mode* mode))
        (format t "as an ~(~A~) build:~%" mode)
        ;; the model's: a doubling as a product on one side and as a sum on the other, two free
        ;; functions the prover does not relate (equal on finite doubles: 2d is exact in both). A
        ;; single's order is no longer such a function: the prover reads it by its bits
        (show "  a double times 2 against its sum with itself"
              (prove-same `(fmul :f64 :rne d ,two) '(fadd :f64 :rne d d) :fields doubles :assume finite) nil)
        ;; an assumption the model holds by a free value and the run does not
        (show "  a double against 1, its product by 2 assumed 2"
              (prove-same 'd one :fields doubles :assume `(and ,finite (= (fmul :f64 :rne d ,two) ,two))) nil)
        ;; truly wrong, and the model's counterexample sits where the sides agree: a sampled
        ;; input refutes in hle; unknown in lle; proved in neither
        (show "  a difference against the sum (wrong)"
              (prove-same '(fsub :f64 :rne d e) '(fadd :f64 :rne d e) :fields doubles :assume finite)
              (lambda (d e) (fsub :f64 :rne d e)))
        (show "  a product toward zero against to nearest even, plain doubles (wrong)"
              (prove-same '(fmul :f64 :rtz d e) '(fmul :f64 :rne d e) :fields doubles :assume finite)
              (lambda (d e) (fmul :f64 :rtz d e)))
        (show "  a product against the sum (wrong)"
              (prove-same '(fmul :f64 :rne d e) '(fadd :f64 :rne d e) :fields doubles :assume finite)
              (lambda (d e) (fmul :f64 :rne d e)))
        (show "  an unsigned word converted against the signed one (wrong)"
              (prove-same '(int-to-f :f64 :rne (wrap 32 d)) '(int-to-f :f64 :rne (sext 32 (wrap 32 d))) :fields doubles)
              (lambda (d e) (declare (ignore e)) (int-to-f :f64 :rne (wrap 32 d))))
        ;; truly wrong at the model's own counterexample: refuted in both, with the values of the run
        (show "  a product against itself with a bit flipped (wrong)"
              (prove-same '(fmul :f64 :rne d e) '(logxor (fmul :f64 :rne d e) 1) :fields doubles :assume finite)
              (lambda (d e) (fmul :f64 :rne d e)))
        ;; a host form fed operands whose IEEE result is a NaN is a refutation though the primitives agree
        (show "  one product against itself, any operands (a NaN, zero times an infinity)"
              (prove-same '(fmul :f64 :rne d e) '(fmul :f64 :rne d e) :fields doubles) nil)))
    ;; the reason says which applied
    (let ((why (lambda (mode)
                 (let* ((*prove-build-mode* mode)
                        (r (prove-same `(fmul :f64 :rne d ,two) '(fadd :f64 :rne d d) :fields doubles :assume finite)))
                   (subseq (second r) (+ 2 (or (search "; an hle build" (second r))
                                               (search "; an lle build" (second r)))))))))
      (format t "the reason's end, hle: ~A~%the reason's end, lle: ~A~%" (funcall why :hle) (funcall why :lle)))
    ;; what cannot be run keeps its refutation, and says the applications with no pair
    (let ((r (prove-same `(fmul :f64 :rne d ,two) '(logxor (fadd :f64 :rne d d) (logand (undefined 64) 0)) :fields doubles
                         :assume finite)))
      (show "a doubling against the sum beside an undefined value" r nil)
      (format t "  unpaired ~S~%" (getf (cddr r) :unpaired)))
    (show "a product against its operands swapped"
          (prove-same '(fmul :f64 :rne d e) '(fmul :f64 :rne e d) :fields doubles :assume finite) nil)
    ;; the rows a report prints
    (prove-report "the report's rows"
                  (list (list "the model's" (list :unknown "the counterexample is the model's: both sides give #x1 when run at ((d . 1) (e . 2)); it reads float applications the other side has no pair for, free values in the prover's model: 1 of the guest's 1 (1 not the IEEE value), 0 of the host's 0; an lle build: no sampled input is run") 0)
                        (list "wrong" (list :refuted '((d . 1) (e . 2)) :values (list 5 6)) 0)
                        (list "fed" (list :refuted '((d . 1) (e . 2)) :values (list 5 6) :fed (list (list '(fmul :f64 :rne) 1 2))) 0)
                        (list "fed, any value" (list :refuted '((d . 1) (e . 2)) :values (list 5 6)
                                                     :fed (list (list '(fmul :f64 :rne) 1 2)) :other t) 0)
                        (list "sampled" (list :refuted '((d . 3) (e . 4)) :values (list 7 8) :sampled t) 0)
                        (list "not run" (list :refuted '((d . 1)) :unpaired (list 1 1 1 0 0 0) :not-run "an undefined value") 0)))))

;; 7. a reader of single precision (FEXACT-SINGLE-READ): a rule of what reads a quotient, not
;; of the quotient. 1/x and x/y of widened singles toward zero and to nearest even differ as
;; doubles; each reader the SPU's narrowing has (a field from bit 29 up, the sign, a zero
;; test, an order against a 24-bit value) reads them alike, of the quotient, its magnitude
;; and its negation, in place and by a LET's name. Where a condition breaks the rule gives
;; no spelling, and the spelling made by hand differs: an order against a value of 53
;; bits, operands of 53 bits, a quotient past the largest finite value. A field from bit 28
;; gets no spelling either (no reader of single precision), though the header's argument
;; reaches down to bit 23. The mutant is the rule with its bound at bit 22: it gives a
;; spelling, and one pair of singles catches it (no sample would: the two quotients differ
;; in bit 0, and bit 22 moves only when the 22 bits under it carry).
(let* ((*print-pretty* nil)
       (singles (loop repeat 300 collect (cons (sample-single) (sample-single))))
       (one #x3FF0000000000000)
       (quotients (list (list "1/x" `(fdiv :f64 :rtz ,one ,*wide-x*)) (list "x/y" `(fdiv :f64 :rtz ,*wide-x* ,*wide-y*)))))
  (labels ((rne (q) (list* 'fdiv :f64 :rne (cdddr q)))
           (differ (a b) (count-differences a b singles '(x y)))
           (bool (e) (if (and (consp e) (eq (car e) 'fzero-p)) `(b2i ,e) e))
           (at (e x y) (funcall (eval `(function (lambda (x y) (declare (ignorable x y)) ,e))) x y)))
    (dolist (q quotients)
      (format t "~A toward zero and to nearest even, as doubles: ~D of 300 differ~%" (first q)
              (differ (second q) (rne (second q)))))
    ;; each reader of q, wy the widened y
    (dolist (reader '((bit-field q 29 23) (bit-field q 52 11) (fsign :f64 q) (fzero-p :f64 (wrap 63 q))
                      (flt :f64 (fabs :f64 q) isa.spu::+smin-d+) (flt :f64 isa.spu::+smax-d+ (wrap 63 q))
                      (fle :f64 (fneg :f64 q) wy) (feq :f64 wy q)))
      (format t "~(~S~):~{ ~A~^,~}~%" reader
              (loop for q in quotients
                    collect (let* ((e (sublis (list (cons 'q (second q)) (cons 'wy *wide-y*)) reader))
                                   (r (fexact-single-read e)))
                              (if r
                                  (format nil "of ~A ~D of 300 differ" (first q) (differ (bool e) (bool r)))
                                  (format nil "of ~A no spelling" (first q)))))))
    ;; the spelling is the reader of the quotient to nearest even, and by a LET's name the
    ;; same tree as in place (no name left in it)
    (let* ((q (second (first quotients)))
           (in-place (fexact-single-read `(bit-field (wrap 63 ,q) 29 23)))
           (named (let ((*fexact-bindings* (list (list* 'm '(wrap 63 d) (list (list* 'd q nil))) (list* 'd q nil))))
                    (fexact-single-read '(bit-field m 29 23)))))
      (format t "a field of 1/x's magnitude: of the quotient to nearest even ~A, by a name's name the same tree ~A~%"
              (if (equal in-place `(bit-field (wrap 63 ,(rne q)) 29 23)) "T" "NIL") (if (equal in-place named) "T" "NIL")))
    ;; the conditions, each needed
    (let ((q (second (second quotients))))
      (format t "an order against the quotient to nearest even (53 bits): ~:[no spelling~;a spelling~]; made by hand ~D of 300 differ~%"
              (fexact-single-read `(feq :f64 ,q ,(rne q))) (differ `(feq :f64 ,q ,(rne q)) `(feq :f64 ,(rne q) ,(rne q)))))
    ;; operands of 53 bits: (1 + 2^-23 + 2^-52) / (1 + 2^-52) is within 2^-75 under 1 + 2^-23
    (let* ((q `(fdiv :f64 :rtz #x3FF0000020000001 #x3FF0000000000001)) (e `(bit-field ,q 29 23)))
      (format t "operands of 53 bits: ~:[no spelling~;a spelling~]; the field toward zero #x~X, to nearest even #x~X~%"
              (fexact-single-read e) (eval e) (eval `(bit-field ,(rne q) 29 23))))
    ;; 2^1023 / 2^-1, two 24-bit values: the largest finite value toward zero, an infinity to nearest
    (let* ((q `(fdiv :f64 :rtz #x7FE0000000000000 #x3FE0000000000000)) (e `(bit-field ,q 29 23)))
      (format t "a quotient past the largest finite value: ~:[no spelling~;a spelling~]; the field toward zero #x~X, to nearest even #x~X~%"
              (fexact-single-read e) (eval e) (eval `(bit-field ,(rne q) 29 23))))
    ;; the root's quotient (frsqest): its divisor is a root of 53 bits
    (format t "1 over a root toward zero: ~:[no spelling~;a spelling~]~%"
            (fexact-single-read `(bit-field (fdiv :f64 :rtz ,one (fsqrt :f64 :rne (wrap 63 ,*wide-x*))) 29 23)))
    ;; the bound. x/y with significands A = 2^24 - 2^16 + 2 and B = 2^23 + 1: v B - A 2^30 = 1
    ;; for v = 2^31 - 2^23 + 1, so the quotient is 1 / (2^30 B) under v / 2^30, less than
    ;; half a unit of 53 bits: to nearest even it is v / 2^30, toward zero one unit less,
    ;; and bit 22 differs. From bit 23 up they agree, as the argument says
    (let* ((q (second (second quotients))) (x #x3FFF0002) (y #x3F800001))
      (format t "a field from bit 28: ~:[no spelling~;a spelling~]~%" (fexact-single-read `(bit-field ,q 28 24)))
      (dolist (p '(22 23))
        (let* ((e `(bit-field ,q ,p ,(- 52 p)))
               (mutant (let ((*f64-single-low-bits* p)) (fexact-single-read e))))
          (format t "the rule with its bound at bit ~D~A: ~:[no spelling~;a spelling~]; at that pair toward zero #x~X, the spelling #x~X~%"
                  p (if (= p 22) " (a mutant)" " (as far as the argument reaches)") mutant (at e x y) (if mutant (at mutant x y) 0)))))
    ;; the sampled check of the run that trusts the rule
    (let ((c (assoc *fexact-single-read-case* (fexact-check) :test #'string=)))
      (format t "~A, sampled by the run: ~D of ~D differ~%" (car c) (cadr c) (cddr c)))))

;; 8. identities with no condition (fexact.lisp): an operation whose rounding mode is a value
;; (PowerPC's FPSCR[RN]) is the choice among it in the modes the value can give; an inexact flag
;; is the operation's two directed results differing, not both zeros; the NaN tests and a quieted
;; NaN are bits. Each sampled by the run, and the prover takes them, on finite operands (where it
;; reads a float operation as a function of its operands' bits)
(let* ((*print-pretty* nil) (*prove-build-mode* :hle)
       (fields '((d . 64) (e . 64) (fpscr . 32)))
       (m '(if (= (bit-field fpscr 0 2) 0) 0 (+ (bit-field fpscr 0 2) 1)))
       (finite '(and (/= (bit-field d 52 11) 2047) (/= (bit-field e 52 11) 2047))))
  (flet ((show (what r) (format t "~A: ~(~S~)~%" what (status-shown r))))
    (format t "the modes FPSCR[RN] gives, as codes: ~S~%" (fexact-mode-codes m))
    (format t "  a 3-bit field as the mode (it may give no mode): ~S~%" (fexact-mode-codes '(bit-field fpscr 0 3)))
    (format t "  a value read from no field: ~S~%" (fexact-mode-codes '(logand d 3)))
    (format t "a sum in that mode: ~(~S~)~%" (fexact-mode-choice `(fadd :f64 ,m d e)))
    (format t "  a conversion to single: ~(~S~)~%" (fexact-mode-choice `(fcvt :f32 :f64 ,m d)))
    (show "the sum in the mode FPSCR[RN] gives = the choice of the four"
          (prove-same `(fadd :f64 ,m d e)
                      `(if (= (bit-field fpscr 0 2) 0) (fadd :f64 :rne d e)
                           (if (= (bit-field fpscr 0 2) 1) (fadd :f64 :rtz d e)
                               (if (= (bit-field fpscr 0 2) 2) (fadd :f64 :rup d e) (fadd :f64 :rdn d e))))
                      :fields fields :assume finite))
    (show "  upward and downward swapped (wrong)"
          (prove-same `(fadd :f64 ,m d e)
                      `(if (= (bit-field fpscr 0 2) 0) (fadd :f64 :rne d e)
                           (if (= (bit-field fpscr 0 2) 1) (fadd :f64 :rtz d e)
                               (if (= (bit-field fpscr 0 2) 2) (fadd :f64 :rdn d e) (fadd :f64 :rup d e))))
                      :fields fields :assume finite))
    (let ((test '(/= (logand (fflags fadd :f64 :rtz d e) +fflag-inexact+) 0)))
      (format t "an inexact flag toward zero: ~(~S~)~%" (fexact-inexact-test test))
      (show "  the flag = the two directed sums differ, not both zeros"
            (prove-same `(b2i ,test)
                        '(b2i (and (not (= (fadd :f64 :rup d e) (fadd :f64 :rdn d e)))
                                   (not (and (fzero-p :f64 (fadd :f64 :rup d e)) (fzero-p :f64 (fadd :f64 :rdn d e))))))
                        :fields fields :assume finite)))
    (format t "NaN tests by their bits:~{ ~(~S~)~}~%"
            (mapcar (lambda (op) (first (fbits-alternatives `(,op :f64 d)))) '(fnan-p fsnan-p fquiet)))
    (show "a signaling NaN = a NaN with its quiet bit clear"
          (prove-same '(b2i (fsnan-p :f64 d)) '(b2i (and (fnan-p :f64 d) (= (bit-at d 51) 0))) :fields fields))
    (show "an infinity = its magnitude's bits" 
          (prove-same '(b2i (finf-p :f64 d)) '(b2i (= (logand d #x7FFFFFFFFFFFFFFF) #x7FF0000000000000)) :fields fields))
    (show "  a NaN's bits for it (wrong)"
          (prove-same '(b2i (finf-p :f64 d)) '(b2i (> (logand d #x7FFFFFFFFFFFFFFF) #x7FF0000000000000)) :fields fields))
    ;; the zero clause is needed: x + -x is an exact +0 upward and -0 downward
    (let* ((e `(fadd :f64 :rtz ,*wide-x* (fneg :f64 ,*wide-x*)))
           (r (fexact-differences (list (list `(b2i (/= (logand (fflags ,@e) 16) 0))
                                              `(b2i (not (= ,(fexact-in-mode e 2 :rup) ,(fexact-in-mode e 2 :rdn)))))))))
      (format t "  without its zero clause, on x + -x: ~D of ~D differ~%" (car r) (cdr r)))
    (dolist (name (list "NaN bits" *fexact-mode-case* *fexact-inexact-case*))
      (let ((c (assoc name (fexact-check) :test #'string=)))
        (format t "~A, sampled by the run: ~D of ~D differ~%" (car c) (cadr c) (cddr c))))
    ;; the other flags by the operands' classes and the results (FEXACT-FLAG-TEST): each spelling, its samples
    ;; of the run, and each clause shown needed on the same operands (a spelling without it differs)
    (dolist (flag '((1 "invalid") (4 "overflow") (8 "underflow")))
      (let ((sp (fexact-flag-test `(/= (logand (fflags ffma :f64 :rne d e f :tiny :before) ,(first flag)) 0))))
        (format t "a fused multiply-add's ~A flag: ~(~S~)~%" (second flag) (first sp))))
    (format t "an overflow flag toward zero has no spelling: ~(~S~)~%"
            (fexact-flag-test '(/= (logand (fflags fmul :f64 :rtz d e) 4) 0)))
    (format t "an underflow flag with tininess after rounding has none: ~(~S~)~%"
            (fexact-flag-test '(/= (logand (fflags fmul :f64 :rne d e) 8) 0)))
    (dolist (name (list *fexact-invalid-case* *fexact-overflow-case* *fexact-underflow-case*))
      (let ((c (assoc name (fexact-check) :test #'string=)))
        (format t "~A, sampled by the run: ~D of ~D differ~%" (car c) (cadr c) (cddr c))))
    ;; underflow before rounding with no directed result (FEXACT-RESIDUAL-UNDERFLOW): a quotient's spelling,
    ;; its samples of the run, and its clause at the least normal needed (samples of their own)
    (format t "a quotient's underflow flag from its result and residual: ~(~S~)~%"
            (fexact-residual-underflow '(fdiv :f64 :rne d e)))
    (let ((c (assoc *fexact-underflow-residual-case* (fexact-check) :test #'string=)))
      (format t "~A, sampled by the run: ~D of ~D differ~%" (car c) (cadr c) (cddr c)))
    (let* ((*seed* 20261213)
           (r (fexact-differences (fexact-residual-pairs '(:rne :rtz :rup :rdn) :edge nil))))
      (format t "  without the clause at the least normal: ~D of ~D differ~%" (car r) (cdr r)))
    ;; a directed result from the result to nearest (FEXACT-DIRECTED-FROM-NEAREST): its samples of the run, and
    ;; the rule with no step (the result to nearest itself) differs on the same operands
    (let ((c (assoc *fexact-directed-case* (fexact-check) :test #'string=)))
      (format t "~A, sampled by the run: ~D of ~D differ~%" (car c) (cadr c) (cddr c)))
    (let* ((*seed* 20261214)
           (r (fexact-differences (mapcar (lambda (p) (list (first p) (fexact-in-mode (first p) 2 :rne)))
                                          (fexact-directed-pairs)))))
      (format t "  the result to nearest instead: ~D of ~D differ~%" (car r) (cdr r)))
    ;; each clause needed: the spelling without it differs, on operands that reach the clause. Samples of
    ;; their own, so that the sections after these draw what they drew before
    (let ((*seed* 20261208))
      (flet ((wrong (what pairs change)
               (let ((r (fexact-differences (mapcar (lambda (p) (list (first p) (funcall change (second p)))) pairs))))
                 (format t "  ~A: ~D of ~D differ~%" what (car r) (cdr r))))
             (pair (e k)
               (let ((test `(/= (logand (fflags ,@e :tiny :before) ,k) 0)))
                 (list `(b2i ,test) `(b2i ,(first (fexact-flag-test test)))))))
        ;; an infinite operand's infinite result is no overflow
        (wrong "overflow as an infinite result alone" (fexact-flag-pairs 4 '(:rne))
               (lambda (x) (labels ((cut (y) (cond ((atom y) y)
                                                   ((and (eq (car y) 'and) (> (length y) 2) (consp (third y))
                                                         (eq (car (third y)) 'not))
                                                    (list 'and (second y)))
                                                   (t (mapcar #'cut y)))))
                             (cut x))))
        ;; x + -x, x finite and not zero, is an exact +0 upward and -0 downward: two results that differ, under
        ;; the least normal, and no underflow
        (let ((a '(logior (ash (bit-at x 31) 63) (ash (+ 1 (bit-field y 0 10)) 52) (ash (bit-field x 0 23) 29))))
          (wrong "underflow without the zero clause, on x + -x" (list (pair `(fadd :f64 :rne ,a (fneg :f64 ,a)) 8)
                                                                      (pair `(fadd :f64 :rup ,a (fneg :f64 ,a)) 8))
                 (lambda (x) (labels ((cut (y) (cond ((atom y) y)
                                                     ((and (eq (car y) 'and) (= (length y) 4) (consp (third y))
                                                           (eq (car (third y)) 'not) (consp (second (third y)))
                                                           (eq (car (second (third y))) 'and))
                                                      (list 'and (second y) (fourth y)))
                                                     (t (mapcar #'cut y)))))
                               (cut x)))))
        ;; a quiet NaN addend keeps a zero times an infinity quiet (src/core/float.lisp's IEEE-FMA)
        (let ((zero '(ash (bit-at x 31) 63)) (inf '(logior (ash (bit-at y 31) 63) #x7FF0000000000000))
              (qnan '(logior #x7FF8000000000000 (ash (bit-at z 31) 63) (bit-field z 0 23))))
          (wrong "invalid with no test of a NaN addend, on 0 * inf + a quiet NaN"
                 (list (pair `(ffma :f64 :rne ,zero ,inf ,qnan) 1) (pair `(ffma :f64 :rne ,inf ,zero ,qnan) 1))
                 (lambda (x) (labels ((cut (y) (cond ((atom y) y)
                                                     ((and (eq (car y) 'not) (consp (second y)) (eq (car (second y)) '>)) t)
                                                     (t (mapcar #'cut y)))))
                               (cut x)))))))))

;; 4. A sum of singles in a directed rounding as TwoSum's step for every operand
;; (FDIR-SUM32, step 9's G8: SM53's FADD .RM .RP .RZ on SPIR-V): the rule against
;; FADD in each mode on sampled singles, a third of them edges (zeros, subnormals,
;; the largest finite values, infinities, NaNs), with sums that cancel and sums
;; that overflow; and each case of the rule shown needed, each mutant on the same samples
(defun top-bits (n)
  ;; N bits from the generator's top (RBIT's reason)
  (ash (rnd 31) (- n 31)))

(defun edge-single ()
  (logior (ash (rbit) 31) (ash (nth (top-bits 3) '(0 1 2 126 127 253 254 255)) 23)
          (nth (top-bits 2) '(0 1 #x7FFFFF #x400000))))

(defun any-single ()
  (case (top-bits 2) (0 (edge-single)) (1 (sample-single)) (t (logior (ash (rbit) 31) (rnd 31)))))

(defun dir32-pairs ()
  (append
   (loop repeat 3000 collect (cons (any-single) (any-single)))
   ;; cancellation: x and -x moved by a few units
   (loop repeat 1000 collect (let ((x (any-single)))
                               (cons x (logxor #x80000000 (ldb (byte 32 0) (+ x (- (top-bits 2) 2)))))))
   ;; overflow: two large values of one sign
   (loop repeat 1000 collect (let ((s (ash (rbit) 31)))
                               (cons (logior s (ash 254 23) (rnd 23)) (logior s (ash (+ 252 (top-bits 1)) 23) (rnd 23)))))))

(let* ((*print-pretty* nil) (pairs (dir32-pairs)))
  (format t "directed sums of singles: ~D pairs, ~D NaN operands, ~D infinite sums~%" (length pairs)
          (count-if (lambda (p) (or (fnan-p :f32 (car p)) (fnan-p :f32 (cdr p)))) pairs)
          (count-if (lambda (p) (finf-p :f32 (fadd :f32 :rne (car p) (cdr p)))) pairs))
  (dolist (rm '(:rtz :rup :rdn))
    (let* ((rule (fdir-sum32 'x 'y rm))
           (s (third rule))
           ;; the overflow case taken out: an infinite sum of finite operands left as s
           (no-overflow `(if ,(second rule) ,s (if ,(second (fourth rule)) ,s ,(fourth (fourth rule)))))
           ;; the larger magnitude not first: Fast2Sum's error is then not exact
           (unordered (subst '(= 0 0) '(>= (logand x #x7FFFFFFF) (logand y #x7FFFFFFF)) rule :test #'equal)))
      (format t "sum in ~(~A~) = FDIR-SUM32: ~D of ~D differ~%" rm
              (count-differences `(fadd :f32 ,rm x y) rule pairs '(x y)) (length pairs))
      (format t "  without the overflow case: ~D differ; the operands unordered: ~D differ~%"
              (count-differences `(fadd :f32 ,rm x y) no-overflow pairs '(x y))
              (count-differences `(fadd :f32 ,rm x y) unordered pairs '(x y)))
      (when (eq rm :rdn)
        ;; the exact zero sum's sign taken out: x + -x is -0 downward
        (let ((no-zero `(if ,(second rule) ,s (if ,(second (third (cdr rule))) ,(third (third (cdr rule)))
                                                    ,(fourth (fourth (third (cdr rule))))))))
          (format t "  without the zero sum's sign: ~D differ~%"
                  (count-differences `(fadd :f32 ,rm x y) no-zero pairs '(x y)))))))
  (format t "the step of the wrong mode (toward +inf for toward zero): ~D differ~%"
          (count-differences '(fadd :f32 :rtz x y) (fdir-sum32 'x 'y :rup) pairs '(x y))))
