;; UNIVAC 1100 (src/isa/u1100): the worked examples of the manuals, run by the interpreter, all in octal.
;;
;;   [U1108-66] UP-4053 (1966), section 7: the adds, the multiply and divide, the double adds, the half
;;              and third adds, the loads and stores, the shifts, the index, the jumps, the tests, the logic
;;   [U1108-R1] UP-4053 Rev. 1, 6-54 to 6-60: the shifts of 765432101234
;;   [U1107]    UT-2463, PDF p36 (ADD with j, ADM), p52 and p53 (the right shifts)
;; The values of [U1108-66] that the manual prints in binary (OR, XOR, MLU) were read as octal by hand.
(in-package :isa.u1100)

(defvar *fails* 0)

(defun want (what got expected)
  (let ((*print-pretty* nil))
    (format t "~44A ~{~12,'0O~^ ~}~:[  WRONG, want ~{~12,'0O~^ ~}~;~]~%" what got (equal got expected) expected))
  (unless (equal got expected) (incf *fails*)))

(defun wd (f j a x u &key (h 0) (i 0))
  (logior (ash f 30) (ash j 26) (ash a 22) (ash x 18) (ash h 17) (ash i 16) u))

(defun cr (cpu i) (aref (u1100-cr cpu) i))
(defun set-cr (cpu i v) (setf (aref (u1100-cr cpu) i) v))
(defun a-reg (cpu a) (cr cpu (+ #o14 a)))
(defun set-a (cpu a v) (set-cr cpu (+ #o14 a) v))

(defun run-words (cpu model words &key (at #o1000) (steps 1))
  "WORDS at AT, P there, STEPS steps of MODEL"
  (loop for w in words for k from at do (u1100-set-word cpu k w))
  (setf (u1100-pc cpu) at (u1100-exc cpu) 0)
  (ecase model (:u1108 (u1108-run cpu steps)) (:u1107 (u1107-run cpu steps))))

(defun one (model f j a0 u &key (a1 0) (u1 0) (x 0) (r2 nil) (minor nil) (result :a))
  "A0 (and A1) in A0 and A1, U (and U1) at 02000 and 02001, one instruction f j on A0 -> RESULT"
  (let ((cpu (make-u1100)))
    (set-a cpu 0 a0) (set-a cpu 1 a1)
    (when r2 (set-cr cpu #o102 r2))
    (u1100-set-word cpu #o2000 u) (u1100-set-word cpu #o2001 u1)
    (run-words cpu model (list (wd f (or minor j) 0 x #o2000)))
    (ecase result
      (:a (list (a-reg cpu 0)))
      (:a1 (list (a-reg cpu 1)))
      (:a01 (list (a-reg cpu 0) (a-reg cpu 1)))
      (:a012 (list (a-reg cpu 0) (a-reg cpu 1) (a-reg cpu 2)))
      (:mem (list (u1100-word cpu #o2000)))
      (:p (list (u1100-pc cpu))))))

(defun shift (model f j a0 n &key (a1 0) (result :a))
  (let ((cpu (make-u1100)))
    (set-a cpu 0 a0) (set-a cpu 1 a1)
    (run-words cpu model (list (wd f j 0 0 n)))
    (if (eq result :a) (list (a-reg cpu 0)) (list (a-reg cpu 0) (a-reg cpu 1)))))

;; 1. the adds ([U1108-66] 7)
(want "AA" (one :u1108 #o14 0 #o000003564115 #o000001412310) '(#o000005176425))
(want "ANA" (one :u1108 #o15 0 #o000003564115 #o000001412310) '(#o000002151605))
(want "AMA" (one :u1108 #o16 0 #o000032123456 #o002244663311) '(#o002277006767))
(want "ANMA" (one :u1108 #o17 0 #o000002572043 #o000000405226) '(#o000002164615))
(want "AU" (one :u1108 #o20 0 #o000026653211 #o000000327654 :result :a1) '(#o000027203065))
(let ((cpu (make-u1100)))
  (set-cr cpu 1 #o000001005236) (u1100-set-word cpu #o2000 #o000000000625)
  (run-words cpu :u1108 (list (wd #o25 0 1 0 #o2000)))
  (want "ANX" (list (cr cpu 1)) '(#o000001004411)))

;; 2. multiply and divide
(want "MI" (one :u1108 #o30 0 #o000000520331 #o32 :result :a01) '(0 #o000021053012))
(want "MF" (one :u1108 #o32 0 #o312000000000 #o000000004444 :result :a01) '(#o000000003466 #o320000000000))
(want "DI" (one :u1108 #o34 0 0 #o1300 :a1 #o000061026335 :result :a01) '(#o000000043526 #o000000000135))
(want "DSF" (one :u1108 #o35 0 #o14 #o132 :result :a1) '(#o042104210421))
(want "DF" (one :u1108 #o36 0 0 #o1300 :a1 #o000061026335 :result :a01) '(#o000000021653 #o000000000135))

;; 3. double precision, the half and third adds
(want "DA" (one :u1108 #o71 0 #o123001230121 #o000011112431 :a1 #o400002321021 :u1 #o456321000105 :minor #o10 :result :a01)
      '(#o123012342553 #o056323321126))
(want "DAN" (one :u1108 #o71 0 #o000000543210 #o000000430100 :a1 #o210056523004 :u1 #o000042110002 :minor #o11 :result :a01)
      '(#o000000113110 #o210014413002))
(want "DLN" (one :u1108 #o71 0 0 #o432010123456 :u1 #o000123456700 :minor #o14 :result :a01)
      '(#o345767654321 #o777654321077))
(want "AH" (one :u1108 #o72 4 #o000123555123 #o000001223000) '(#o000124000124))
(want "ANH" (one :u1108 #o72 5 #o000123555123 #o000001223000) '(#o000122332123))
(want "AT" (one :u1108 #o72 6 #o000123555123 #o000001223000) '(#o000124770124))
(want "ANT" (one :u1108 #o72 7 #o000123555123 #o000001223000) '(#o000122332123))

;; 4. loads and stores
(want "LNA" (one :u1108 #o11 0 0 #o013246753135) '(#o764531024642))
(want "LMA" (one :u1108 #o12 0 0 #o457626353660) '(#o320151424117))
(want "LNMA" (one :u1108 #o13 0 0 #o357626353660) '(#o420151424117))
(want "SNA" (one :u1108 2 0 #o001133445566 0 :result :mem) '(#o776644332211))
(want "SMA" (one :u1108 3 0 #o654321012345 0 :result :mem) '(#o123456765432))

;; 5. the shifts ([U1108-66] 7, [U1108-R1] 6-54 to 6-60)
(want "SSC 014" (shift :u1108 #o73 0 #o000000012345 #o14) '(#o234500000001))
(want "DSC 024" (shift :u1108 #o73 1 0 #o24 :a1 #o123456765432 :result :a01) '(#o575306400000 #o000000024713))
(want "SSL 2" (shift :u1108 #o73 2 #o000123366157 2) '(#o000024675433))
(want "DSL 011" (shift :u1108 #o73 3 #o777666555444 #o11 :a1 #o333222112345 :result :a01)
      '(#o000777666555 #o444333222112))
(want "SSA 6" (shift :u1108 #o73 4 #o777777771352 6) '(#o777777777713))
(want "DSA 011" (shift :u1108 #o73 5 #o544332211004 #o11 :a1 #o653044135704 :result :a01)
      '(#o777544332211 #o004653044135))
(want "DLSC" (one :u1108 #o73 0 0 #o003456765432 :u1 #o111234444555 :minor 7 :result :a012)
      '(#o345676543211 #o123444455500 6))
(want "LSSC 011" (shift :u1108 #o73 #o10 #o222333444555 #o11) '(#o333444555222))
(want "LDSC 017" (shift :u1108 #o73 #o11 #o123450654321 #o17 :a1 #o000222333444 :result :a01)
      '(#o065432100022 #o233344412345))
(want "LSSL 014" (shift :u1108 #o73 #o12 #o111222333444 #o14) '(#o223334440000))
(want "LDSL 011" (shift :u1108 #o73 #o13 #o112233445566 #o11 :a1 #o776543210123 :result :a01)
      '(#o233445566776 #o543210123000))
(want "Rev. 1: SSC 6" (shift :u1108 #o73 0 #o765432101234 6) '(#o347654321012))
(want "Rev. 1: LSSC 30" (shift :u1108 #o73 #o10 #o765432101234 30) '(#o347654321012))
(want "Rev. 1: SSL 6" (shift :u1108 #o73 2 #o765432101234 6) '(#o007654321012))
(want "Rev. 1: LSSL 6" (shift :u1108 #o73 #o12 #o765432101234 6) '(#o543210123400))
(want "Rev. 1: SSA 6" (shift :u1108 #o73 4 #o765432101234 6) '(#o777654321012))

;; 6. the index registers (JMGI: 10 jumps, the step that leaves, and the illegal 0 after it: 12 steps)
(flet ((ix (f u x)
         (let ((cpu (make-u1100)))
           (set-cr cpu 1 x) (u1100-set-word cpu #o2000 u)
           (run-words cpu :u1108 (list (wd f 0 1 0 #o2000)))
           (list (cr cpu 1)))))
  (want "LXM" (ix #o26 #o333444222111 #o123456234567) '(#o123456222111))
  (want "LXI" (ix #o46 #o333444222111 #o123456234567) '(#o222111234567)))
(let ((cpu (make-u1100)))
  ;; JMGI X1 to itself: 10 jumps, then out
  (set-cr cpu 1 #o777776000012)
  (want "JMGI: steps to leave, X1" (list (run-words cpu :u1108 (list (wd #o74 #o12 1 0 #o1000)) :steps 100) (cr cpu 1))
        (list 12 #o777776777776)))

;; 7. the jumps
(let ((cpu (make-u1100)))
  (u1100-set-word cpu #o2000 #o740400065432)
  (run-words cpu :u1108 (list (wd #o72 1 0 0 #o2000)) :at #o777)
  (want "SLJ: (U), P" (list (u1100-word cpu #o2000) (u1100-pc cpu)) (list #o740400001000 #o2001)))
(let ((cpu (make-u1100)))
  (set-cr cpu 1 #o123456222333)
  (run-words cpu :u1108 (list (wd #o74 #o13 1 0 #o3000)) :at #o777)
  (want "LMJ: X1, P" (list (cr cpu 1) (u1100-pc cpu)) (list #o123456001000 #o3000)))
(want "JPS: A, P" (append (one :u1108 #o72 2 #o345670111222 0) (one :u1108 #o72 2 #o345670111222 0 :result :p))
      (list #o713560222444 #o2000))
(want "JNS: A, P" (append (one :u1108 #o72 3 #o500000000000 0) (one :u1108 #o72 3 #o500000000000 0 :result :p))
      (list #o200000000001 #o2000))
(want "JZ on -0" (one :u1108 #o74 0 #o777777777777 0 :result :p) (list #o2000))

;; 8. the tests: a skip leaves P at 01002
(let ((cpu (make-u1100)))
  (set-cr cpu 1 #o000002061234) (u1100-set-word cpu #o2000 #o000135001234)
  (run-words cpu :u1108 (list (wd #o47 0 1 0 #o2000)))
  (want "TLEM: P, X1" (list (u1100-pc cpu) (cr cpu 1)) (list #o1002 #o000002061236)))
(want "TW: no skip" (one :u1108 #o56 0 #o777777776543 #o777537123456 :a1 #o3456 :result :p) (list #o1001))
(want "TNW: skip" (one :u1108 #o57 0 #o1262 #o000122531262 :a1 #o2253 :result :p) (list #o1002))

;; 9. the logic, to A+1
;; OR: the hand reading of the printed binary gave 252577772577; the 7th digit is 2 OR 6 = 6, as the XOR of
;; the same inputs (2 XOR 6 = 4) shows, so the reading had one wrong digit
(want "OR" (one :u1108 #o40 0 #o252525252525 #o000077630077 :result :a1) '(#o252577672577))
(want "XOR" (one :u1108 #o41 0 #o252525252525 #o000077630077 :result :a1) '(#o252552462552))
(want "MLU" (one :u1108 #o43 0 #o525206625252 #o147142174312 :r2 #o000077770000 :result :a1) '(#o147106624312))

;; 10. the 1107 ([U1107] PDF p36, p52, p53)
(want "1107 ADD j=0 (p36)" (one :u1107 #o14 0 #o000003264115 #o000000412310) '(#o000003676425))
(want "1107 ADD j=3" (one :u1107 #o14 3 #o000000341221 #o000000524573) '(#o000000066015))
(want "1107 ADD j=5" (one :u1107 #o14 5 #o000000003501 #o000000004115) '(#o777777777616))
(want "1107 ADD j=6" (one :u1107 #o14 6 #o345676543210 #o000034431111) '(#o345676546653))
(want "1107 ADM" (one :u1107 #o16 0 #o000023456701 #o000015512442) '(#o000041171343))
(want "1107 ADM of a minus" (one :u1107 #o16 0 #o000000335555 #o777777444444) '(#o000000671110))
(want "1107 DCSH 030" (shift :u1107 #o73 1 #o000000025454 #o30 :a1 #o323200000000 :result :a01)
      '(#o000000000000 #o000254543232))
(want "1107 DCSH 074" (shift :u1107 #o73 1 #o000000025454 #o74 :a1 #o323200000000 :result :a01)
      '(#o000254543232 #o000000000000))
(want "1107 SLSH 6" (shift :u1107 #o73 2 #o000000015673 6) '(#o000000000156))
(want "1107 DLSH 036" (shift :u1107 #o73 3 #o000000012345 #o36 :a1 #o670000000000 :result :a01)
      '(0 #o000001234567))
(want "1107 SASH 017" (shift :u1107 #o73 4 #o777432100000 #o17) '(#o777777774321))
(want "1107 DASH 074" (shift :u1107 #o73 5 #o734522224444 #o74 :a1 #o000000000005 :result :a01)
      '(#o777777777777 #o777777777345))

;; 11. what is refused or illegal, each an exception
(flet ((exc (model w) (let ((cpu (make-u1100))) (run-words cpu model (list w)) (list (u1100-exc cpu) (u1100-pc cpu)))))
  (want "00: illegal, P kept" (exc :u1108 0) (list +exc-illegal+ #o1000))
  (want "1107 LXI (046): illegal" (exc :u1107 (wd #o46 0 0 0 0)) (list +exc-illegal+ #o1000))
  (want "076 FA: refused (float)" (exc :u1108 (wd #o76 0 0 0 0)) (list +exc-float+ #o1000))
  (want "075 LIC: refused (io)" (exc :u1108 (wd #o75 0 0 0 0)) (list +exc-io+ #o1000))
  (want "072-15 LPS: refused (guard)" (exc :u1108 (wd #o72 #o15 0 0 0)) (list +exc-guard+ #o1000))
  (want "062 SE: refused" (exc :u1108 (wd #o62 0 0 0 0)) (list +exc-refused+ #o1000))
  (want "1107 073-06 SFSH: refused" (exc :u1107 (wd #o73 6 0 0 0)) (list +exc-refused+ #o1000))
  (want "074-05 HJ: halt, P at U" (exc :u1108 (wd #o74 5 0 0 #o1234)) (list +exc-halt+ #o1234)))

;; 12. EX runs its target in the step: a skip of the target is relative to the EX
(let ((cpu (make-u1100)))
  (u1100-set-word cpu #o2000 (wd #o50 #o16 0 0 0))       ; TZ of the immediate 0: a skip
  (run-words cpu :u1108 (list (wd #o72 #o10 0 0 #o2000)))
  (want "EX of TZ: P" (list (u1100-pc cpu)) (list #o1002)))

(format t "~D wrong~%" *fails*)
