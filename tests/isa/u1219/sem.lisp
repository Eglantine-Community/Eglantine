;;;; sem.lisp - UNIVAC 1219 semantics: the worked examples of [PX3943] section 1.2 and [PX5010], the one's complement corners, the teletype, the refusals, the time.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Values octal. Each case names its table of [PX3943] (PX 3943-0-1), or
;;;; [PX5010]'s "Programming considerations"; the rest are worked by hand
;;;; from the descriptions, each said so.

(in-package :isa.u1219)


(defun io-tests ()
  ;; the teletype: EXF 0 (function 11, output), OUT 0 of "HI" CR LF, then the control words ([PX3943]
  ;; Table 1.2-14: (P + 1) to 40, (P + 2) to 41; the current address past the end, the buffer no longer active)
  (with-run (cpu ((exf 0) (:word f) (:word f) (out 0) (:word last) (:word hi) (jp 0)
                  f (:word 11) hi (:text "HI") (:word 13) last (:word 10)) :steps 2)
      ()
    (terpri)
    (want "50:13, 50:12: output, P + 3 twice" (list (u1219-pc cpu) (u1219-ttym cpu) (w #o40) (w #o41) (u1219-outam cpu))
          '(#o1006 0 #o1013 #o1014 0)))
  ;; input: EXF 25, IN 0 for three words; two keys typed: input still active; the third ends it
  (with-run (cpu ((exf 0) (:word f) (:word f) (in 0) (:word #o1102) (:word #o1100) wait (skpiin 0) (jp wait) (jp 0)
                  f (:word 25)) :steps 4)
      ((u1219-tty-type cpu (char-code #\a)) (u1219-tty-type cpu (char-code #\Z)))
    (terpri)
    (want "50:11: two keys, a made upper case" (list (w #o1100) (w #o1101) (u1219-inam cpu) (u1219-pc cpu)) '(#o101 #o132 1 #o1006))
    (u1219-tty-type cpu (char-code #\3))
    (u1219-step cpu) (u1219-step cpu) (u1219-step cpu)
    (terpri)
    (want "50:21: the third key, then the skip" (list (w #o1102) (u1219-inam cpu) (u1219-pc cpu) (w #o61)) '(#o63 0 #o1010 #o1103)))
  ;; the paper tape reader ([U1219-SE] io.rs: function 105, a frame for each input word)
  (with-run (cpu ((exf 0) (:word f) (:word f) (in 0) (:word #o1102) (:word #o1100) l (jp l) f (:word 105)) :steps 2)
      ((u1219-tape-feed cpu 1) (u1219-tape-feed cpu #o77) (u1219-tape-feed cpu #o142))
    (u1219-step cpu) (u1219-step cpu)
    (want "50:13 105: the tape, 3 frames" (list (u1219-ttym cpu) (w #o1100) (w #o1101) (w #o1102) (u1219-inam cpu)) '(2 1 #o77 #o42 0)))
  ;; an unknown function word: refused when the teletype takes it, after the EXF
  (with-run (cpu ((exf 0) (:word f) (:word f) f (:word 7))) ()
    (want "function 7: refused (function)" (list (u1219-exc cpu) (u1219-refused cpu) (u1219-bad cpu) (u1219-pc cpu)) '(2 7 7 #o1003)))
  (with-run (cpu ((out #o20) (:word 0) (:word 0))) () (want "50:12 OUT 20: refused (channel)" (list (u1219-exc cpu) (u1219-refused cpu) (u1219-pc cpu)) '(2 4 #o1000)))
  ;; OUTOV 0 with output not active: one word, the buffer still not active ("whether the buffer is active or not")
  (with-run (cpu ((outov 0))) ((set-w #o40 #o1101) (set-w #o41 #o1100) (set-w #o1100 (char-code #\Q)))
    (terpri)
    (want "50:26 OUTOV 0: Q, the address on" (list (w #o41) (u1219-outam cpu)) '(#o1101 0)))

  ;; channel 3, a device that this test plays: OUT 3 of 3 words, decrementing (bit 17), with the monitor (bit 16)
  (with-run (cpu ((out 3) (:word #o1100) (:word #o601102) (jp 0)) :steps 1)
      ((set-w #o1100 #o111) (set-w #o1101 #o222) (set-w #o1102 #o333))
    (let* ((r1 (u1219-out-request cpu 3)) (a1 (w #o47)) (r2 (u1219-out-request cpu 3)) (r3 (u1219-out-request cpu 3))
           (r4 (u1219-out-request cpu 3)))
      (want "OUT 3: the words, the last marked" (list r1 a1 r2 r3 r4) (list #o333 #o601101 #o222 (logior #x80000 #o111) +io-none+))
      (want "OUT 3: control words, monitor" (list (w #o46) (w #o47) (u1219-outam cpu) (u1219-omp cpu)) '(#o1100 #o601077 0 #o10))))
  ;; channel 5 input with the continuous data mode: two words, then the CDM words (032, 033) reload the buffer
  (with-run (cpu ((in 5) (:word #o401101) (:word #o1100) (jp 0)) :steps 1)
      ((set-w #o32 #o1110) (set-w #o33 #o1110))
    (let ((acks (list (u1219-input cpu 5 #o11) (u1219-input cpu 5 #o22) (u1219-input cpu 5 #o33) (u1219-input cpu 5 #o44))))
      (want "IN 5 CDM: 4 words, 3 acknowledged" acks '(1 1 1 0))
      (want "IN 5 CDM: the words, the reload" (list (w #o1100) (w #o1101) (w #o1110) (w #o72) (w #o73) (u1219-inam cpu))
            '(#o11 #o22 #o33 #o1110 #o1111 0))))
  ;; channel 11 (the second eight): EXF 11's words at 0246 and 0247
  (with-run (cpu ((exf #o13) (:word #o1100) (:word #o1100)) :steps 1) ((set-w #o1100 5))
    (want "EXF 13: control words at 0246" (list (w #o246) (w #o247) (u1219-efam cpu) (u1219-ef-request cpu #o13))
          (list #o1100 #o1100 #o4000 (logior #x80000 5))))
  ;; SKPOIN, SKPFIN, SKPIIN on channel 4; INSTP, OUTSTP stop the buffers
  (with-run (cpu ((sout 4) (skpoin 4) (outstp 4) (skpoin 4) (jp 0) (sin 4) (skpiin 4) (instp 4) (skpiin 4)) :steps 4) ()
    (want "50:02, 50:22, 50:16: no skip, then skip" (list (u1219-pc cpu)) '(#o1005))
    (setf (u1219-pc cpu) #o1005) (u1219-step cpu) (u1219-step cpu) (u1219-step cpu) (u1219-step cpu)
    (want "50:01, 50:21, 50:15: no skip, then skip" (list (u1219-pc cpu) (u1219-inam cpu)) '(#o1012 0))))

(defun int-tests ()
  ;; the fault ([PX3943] 1.6b.2a.1, Table 1.2-15): 00 takes 2 us, P goes on; then the entrance register 0 runs
  ;; an RJP, which stores P (1001), not P + 1 (Table 1.2-6, 76); the lockout set
  (with-run (cpu ((:word 0)) :steps 2) ((set-w 0 #o761150))
    (want "00: fault, RJP at 0 stores P" (list (w #o1150) (u1219-pc cpu) (des-bit cpu +des-il+) (u1219-us cpu)) '(#o1001 #o1151 1 6)))
  ;; 50:77 with AUTO RECOVERY: the entrance at 0500
  (with-run (cpu ((:word #o507700)) :steps 2) ((u1219-set-console cpu 1 0 0 0 10) (set-w #o500 #o341150))
    (want "50:77, AUTO RECOVERY: to 0500" (list (u1219-pc cpu)) '(#o1150)))
  ;; the fault waits while the interrupt lockout is set; RIL lets it in
  (with-run (cpu ((sil) (:word #o506400) (entalk 5) (ril) (entalk 6)) :steps 5) ((set-w 0 #o761150))
    (want "50:64 under SIL, taken after RIL" (list (w #o1150) (u1219-pc cpu) (u1219-al cpu)) '(#o1004 #o1151 5)))
  ;; an entrance register that holds RIL: the interrupt ignored, the program goes on at P (1001); 2 + 2 us
  (with-run (cpu ((:word 1) (entalk 7)) :steps 3) ((set-w 0 #o503000))
    (want "01: RIL at 0, the program goes on" (list (u1219-pc cpu) (u1219-al cpu) (des-bit cpu +des-il+) (u1219-us cpu)) '(#o1002 7 0 6)))
  ;; IRJP at the entrance: P to the address in (y), y = u
  (with-run (cpu ((:word 0)) :steps 2) ((set-w 0 #o301140) (set-w #o1140 #o1150))
    (want "00: IRJP at 0 stores P" (list (w #o1150) (u1219-pc cpu)) '(#o1001 #o1151)))
  ;; no interrupt while the comparison designator is set (CMAL, then the jumps)
  (with-run (cpu ((cmal #o1100) (jpalz #o1050) (entalk 1)) :steps 1) ((setf (u1219-al cpu) 1) (set-w #o16 #o761150))
    (u1219-sync cpu) (u1219-step cpu)
    (want "sync waits through CMAL and 61" (list (u1219-pc cpu) (u1219-intp cpu)) '(#o1002 #o20))
    (u1219-step cpu)
    (want "then 70 runs, the designator cleared" (list (u1219-pc cpu)) '(#o1003))
    (u1219-step cpu)
    (want "then the synchronizing interrupt" (list (u1219-pc cpu) (w #o1150)) '(#o1151 #o1003)))
  ;; the synchronizing interrupt to 016; with EXT SYNC DISC, none
  (with-run (cpu ((entalk 1) (entalk 2)) :steps 1) ((set-w #o16 #o761150))
    (u1219-sync cpu) (u1219-step cpu)
    (want "sync: entrance 016" (list (u1219-pc cpu) (w #o1150)) '(#o1151 #o1001)))
  (with-run (cpu ((entalk 1) (entalk 2)) :steps 1) ((u1219-set-console cpu 0 0 1 0 10) (set-w #o16 #o761150))
    (u1219-sync cpu) (u1219-step cpu)
    (want "sync with EXT SYNC DISC: none" (list (u1219-pc cpu)) '(#o1002)))
  ;; WTFI: 2 us a step until the interrupt; then its entrance register
  (with-run (cpu ((wtfi) (entalk 1)) :steps 4) ((set-w #o16 #o761150))
    (want "50:24 WTFI waits" (list (u1219-pc cpu) (u1219-wait cpu) (u1219-us cpu)) '(#o1001 1 8))
    (u1219-sync cpu) (u1219-step cpu)
    (want "WTFI: the sync's RJP stores 1001" (list (u1219-pc cpu) (w #o1150) (u1219-wait cpu)) '(#o1151 #o1001 0)))

  ;; the real-time clock: 1024 counts a second; the count at 015 after 978 us (the first at 976.5625)
  (with-run (cpu (l (jp l)) :steps 489) ((set-w #o15 #o100))
    (want "RTC: 015 + 1 after 978 us" (list (u1219-us cpu) (w #o15)) '(978 #o101)))
  ;; the RTC monitor (1.6b.2a.3): RTC (50:14), then (015) = (014): entrance 012, the monitor disabled
  (with-run (cpu ((rtc) l (jp l)) :steps 1) ((set-w #o14 #o101) (set-w #o15 #o100) (set-w #o12 #o761150))
    (want "RTC monitor: taken after 978 us" (list (run-until cpu #o1151 2000) (u1219-us cpu) (w #o1150) (u1219-rtcen cpu)) '(489 982 #o1001 0)))
  ;; the RTC overflow (1.6b.2a.4: 777777 to 0): entrance 013; RTC DISC disables it
  (with-run (cpu (l (jp l)) :steps 0) ((set-w #o15 #o777777) (set-w #o13 #o761150))
    (want "RTC overflow: entrance 013" (list (run-until cpu #o1151 2000) (w #o15)) '(490 0)))
  (with-run (cpu (l (jp l)) :steps 0) ((u1219-set-console cpu 0 1 0 0 10) (set-w #o15 #o777777) (set-w #o13 #o761150))
    (want "RTC overflow with RTC DISC: none" (list (run-until cpu #o1151 2000) (u1219-intp cpu)) '(2000 0)))

  ;; an external interrupt on channel 3 (1.6b.2b.1): the code at 0107, the entrance 0106
  (with-run (cpu ((entalk 1) (entalk 2)) :steps 0) ((set-w #o106 #o761150))
    (want "EI 3: acknowledged, then not" (list (u1219-ext-interrupt cpu 3 #o4321) (u1219-ext-interrupt cpu 3 1)) '(1 0))
    (u1219-step cpu)
    (want "EI 3: code at 0107, entrance 0106" (list (w #o107) (u1219-pc cpu) (w #o1150)) '(#o4321 #o1151 #o1000)))
  ;; channel 9's at 0303 and 0302; SXL holds it, EXL lets it in
  (with-run (cpu ((sxl) (entalk 1) (exl) (entalk 2)) :steps 2) ((set-w #o302 #o761150))
    (u1219-ext-interrupt cpu 9 #o77)
    (u1219-step cpu)
    (want "EI 9 under SXL: waits, EXL runs" (list (u1219-pc cpu) (w #o303)) '(#o1003 #o77))
    (u1219-step cpu)
    (want "EI 9 after EXL: entrance 0302" (list (u1219-pc cpu) (w #o1150)) '(#o1151 #o1003)))
  ;; the output monitor of channel 2 (the device of this test asks for the one word): entrance 0144
  (with-run (cpu ((out 2) (:word #o1100) (:word #o201100) (entalk 1) (entalk 2)) :steps 1) ((set-w #o144 #o761150))
    (u1219-out-request cpu 2)
    (u1219-step cpu)
    (want "output monitor 2: entrance 0144" (list (u1219-pc cpu) (w #o1150)) '(#o1151 #o1003)))
  ;; the input monitor of channel 4: entrance 0170; higher than it, the output monitor of channel 1 (0142)
  (with-run (cpu ((in 4) (:word #o1100) (:word #o201100) (out 1) (:word #o1100) (:word #o201100) (entalk 1)) :steps 2)
      ((set-w #o170 #o761150) (set-w #o142 #o761160))
    (u1219-input cpu 4 #o55) (u1219-out-request cpu 1)
    (u1219-step cpu)
    (want "output monitor 1 before input monitor 4" (list (u1219-pc cpu) (w #o1160) (u1219-imp cpu)) '(#o1161 #o1006 #o20))
    (u1219-step cpu) (u1219-step cpu)
    (want "input monitor 4 waits: the lockout" (list (u1219-imp cpu)) '(#o20)))

  ;; the intercomputer time-out (1.6b.2a.2): channel 1 intercomputer, RTC bit 0 wired; OUT 1 holds its word; the
  ;; second time bit 0 of the count goes 0 to 1 with no resume: entrance 011. SKPNR skips; SRSM sets the resume
  (with-run (cpu ((out 1) (:word #o1100) (:word #o1100) (skpnr 1) (jp 0) l (jp l)) :steps 2)
      ((u1219-set-console cpu 0 0 0 2 0) (set-w #o15 1) (set-w #o11 #o761150))
    (want "IC 1: the word held, SKPNR skips" (list (u1219-ic-word cpu 1) (u1219-resume cpu) (u1219-pc cpu)) '(0 #o15 #o1005))
    (want "IC time-out: entrance 011" (list (run-until cpu #o1151 4000) (w #o15) (w #o1150)) '(1951 5 #o1005)))
  (with-run (cpu ((out 1) (:word #o1100) (:word #o1100) (srsm 3) (skpnr 1) (entalk 1)) :steps 3)
      ((u1219-set-console cpu 0 0 0 2 0))
    (want "50:20 SRSM 3 (group of 1): resume, SKPNR no skip" (list (u1219-resume cpu) (u1219-ofull cpu) (u1219-pc cpu)) '(#o17 0 #o1005)))
  nil)

(defun sem-tests ()
  ;; Table 1.2-3: ENTBK u = 7701 gives B = 777701; ENTALK 0001 and 7776
  (with-run (cpu ((entbk #o7701))) () (want "36 ENTBK 7701: B at 010" (list (w #o10)) '(#o777701)))
  (with-run (cpu ((enticr 3) (entbk #o7701)) :steps 2) () (want "ENTICR 3, ENTBK: B at 3" (list (w 3) (w #o10)) '(#o777701 0)))
  (with-run (cpu ((entalk 1))) () (want "70 ENTALK 0001" (list (u1219-al cpu)) '(1)))
  (with-run (cpu ((entalk #o7776))) () (want "70 ENTALK 7776" (list (u1219-al cpu)) '(#o777776)))
  (with-run (cpu ((enticr #o77) (entsr #o77)) :steps 2) () (want "ENTICR 77, ENTSR 77: low bits" (list (u1219-icr cpu) (u1219-sr cpu)) '(7 #o37)))

  ;; Table 1.2-4: STRADR, AL 742504, (y) 567777 give 562504; STRICR with ICR 0 stores 10 ([PX5010] 6)
  (with-run (cpu ((stradr #o1100))) ((setf (u1219-al cpu) #o742504) (set-w #o1100 #o567777))
    (want "74 STRADR" (list (w #o1100)) '(#o562504)))
  (with-run (cpu ((stricr #o1100))) ((set-w #o1100 #o123477)) (want "72 STRICR, ICR 0: 10" (list (w #o1100)) '(#o123410)))
  (with-run (cpu ((stricr #o1100))) ((setf (u1219-icr cpu) 5) (set-w #o1100 #o777777)) (want "72 STRICR, ICR 5" (list (w #o1100)) '(#o777705)))
  (with-run (cpu ((strsr #o1100))) ((setf (u1219-sr cpu) #o31) (set-w #o1100 #o777777))
    (want "75 STRSR: (y), SR cleared" (list (w #o1100) (u1219-sr cpu)) '(#o777731 0)))
  (with-run (cpu ((stral #o1100) (strau #o1101) (strb #o1102) (cl #o1103)) :steps 4)
      ((setf (u1219-al cpu) #o123 (u1219-au cpu) #o456) (set-w #o10 #o777) (set-w #o1103 5))
    (want "44 46 42 40: AL, AU, B, 0" (list (w #o1100) (w #o1101) (w #o1102) (w #o1103)) '(#o123 #o456 #o777 0)))

  ;; Table 1.2-5: BSK, ISK, BJP ("neg zero /= 0"), ENTBKB
  (with-run (cpu ((bsk #o1100))) ((set-w #o10 4) (set-w #o1100 4)) (want "56 BSK equal: skip" (list (u1219-pc cpu) (w #o10)) '(#o1002 4)))
  (with-run (cpu ((bsk #o1100))) ((set-w #o10 3) (set-w #o1100 4)) (want "56 BSK: B + 1" (list (u1219-pc cpu) (w #o10)) '(#o1001 4)))
  (with-run (cpu ((isk #o1100))) ((set-w #o1100 0)) (want "57 ISK 0: skip" (list (u1219-pc cpu) (w #o1100)) '(#o1002 0)))
  (with-run (cpu ((isk #o1100))) ((set-w #o1100 1)) (want "57 ISK 1: 0" (list (u1219-pc cpu) (w #o1100)) '(#o1001 0)))
  (with-run (cpu ((bjp #o1050))) ((set-w #o10 #o777777)) (want "73 BJP B = -0: jump" (list (u1219-pc cpu) (w #o10)) '(#o1050 #o777776)))
  (with-run (cpu ((bjp #o1050))) ((set-w #o10 0)) (want "73 BJP B = +0: on" (list (u1219-pc cpu) (w #o10)) '(#o1001 0)))
  (with-run (cpu ((entbkb #o7776))) ((set-w #o10 5)) (want "37 ENTBKB -1" (list (w #o10)) '(4)))
  (with-run (cpu ((entbkb 1))) ((set-w #o10 #o777776)) (want "37 ENTBKB -1 + 1: +0" (list (w #o10)) '(0)))

  ;; Table 1.2-6: IRJP at 22000, 30 6500, (26500) = 017420: 022001 at 17420, P 17421
  (with-run (cpu ((irjp #o6500)) :at #o22000) ((set-w #o26500 #o017420) (set-w #o17420 #o372164))
    (want "30 IRJP, the manual's example" (list (w #o17420) (u1219-pc cpu)) '(#o022001 #o17421)))
  ;; JPB: y = 03560 and B = 010000 go to 13560
  (with-run (cpu ((jpb #o3560))) ((set-w #o10 #o10000)) (want "35 JPB 3560 + 10000" (list (u1219-pc cpu)) '(#o13560)))
  (with-run (cpu ((jpb #o3560))) ((set-w #o10 #o777776)) (want "35 JPB 3560 - 1 (B negative)" (list (u1219-pc cpu)) '(#o3557)))
  (with-run (cpu ((rjp #o1100))) () (want "76 RJP: P + 1 at y, P y + 1" (list (w #o1100) (u1219-pc cpu)) '(#o1001 #o1101)))
  (with-run (cpu ((ijp #o1100))) ((set-w #o1100 #o732222)) (want "55 IJP: the low 16 bits" (list (u1219-pc cpu)) '(#o132222)))
  (with-run (cpu ((sil) (ijpei #o1100)) :steps 2) ((set-w #o1100 #o2000))
    (want "54 IJPEI: lockout removed" (list (u1219-pc cpu) (des-bit cpu +des-il+)) '(#o2000 0)))
  (with-run (cpu ((jp #o100)) :at #o31000) () (want "34 JP in bank 3: u_P" (list (u1219-pc cpu)) '(#o30100)))

  ;; Table 1.2-7 and 1.2-8: AU = -0 is not zero; AU positive
  (with-run (cpu ((jpauz #o1050))) ((setf (u1219-au cpu) #o777777)) (want "60 JPAUZ -0: no jump" (list (u1219-pc cpu)) '(#o1001)))
  (with-run (cpu ((jpaunz #o1050))) ((setf (u1219-au cpu) #o777777)) (want "62 JPAUNZ -0: jump" (list (u1219-pc cpu)) '(#o1050)))
  (with-run (cpu ((jpalp #o1050))) ((setf (u1219-al cpu) #o377777)) (want "65 JPALP +: jump" (list (u1219-pc cpu)) '(#o1050)))
  (with-run (cpu ((jpalng #o1050))) ((setf (u1219-al cpu) #o777777)) (want "67 JPALNG -0: jump" (list (u1219-pc cpu)) '(#o1050)))
  ;; CMAL then a string of jumps: the designator holds through the string, then cleared
  (with-run (cpu ((cmal #o1100) (jpalnz #o1050) (jpalp #o1060)) :steps 3) ((setf (u1219-al cpu) 7) (set-w #o1100 7))
    (want "02 CMAL =, 63 no jump, 65 (not <) jump" (list (u1219-pc cpu)) '(#o1060)))
  (with-run (cpu ((cmal #o1100) (jpaung #o1050)) :steps 2) ((setf (u1219-al cpu) 7) (set-w #o1100 7))
    (want "02 CMAL =, 66 (<): no jump" (list (u1219-pc cpu)) '(#o1002)))
  (with-run (cpu ((cmal #o1100) (ental #o1100) (jpalz #o1050)) :steps 3) ((setf (u1219-al cpu) 1) (set-w #o1100 0))
    (want "CMAL, ENTAL clears it, 61 on AL = +0" (list (u1219-pc cpu)) '(#o1050)))
  (with-run (cpu ((cmal #o1100))) ((setf (u1219-al cpu) #o777777) (set-w #o1100 0))
    (want "02 CMAL -0 : +0 (equal)" (list (des-bit cpu +des-eq+) (des-bit cpu +des-lt+)) '(1 0)))
  (with-run (cpu ((cmal #o1100))) ((setf (u1219-al cpu) #o777776) (set-w #o1100 1))
    (want "02 CMAL -1 : +1 (less)" (list (des-bit cpu +des-eq+) (des-bit cpu +des-lt+)) '(0 1)))
  ;; Table 1.2-10, 06: AU 007777, (y) 123451, AL 222351: 2351 against 3451, less
  (with-run (cpu ((cmsk #o1100) (jpalng #o1050)) :steps 2) ((setf (u1219-au cpu) #o7777 (u1219-al cpu) #o222351) (set-w #o1100 #o123451))
    (want "06 CMSK, the manual's example; 67" (list (u1219-pc cpu) (u1219-al cpu) (u1219-au cpu)) '(#o1050 #o222351 #o7777)))

  ;; Table 1.2-9: the sums of -0
  (with-run (cpu ((addal #o1100))) ((setf (u1219-al cpu) #o777777) (set-w #o1100 #o777777)) (want "14 ADDAL -0 + -0: -0" (list (u1219-al cpu)) '(#o777777)))
  (with-run (cpu ((subal #o1100))) ((setf (u1219-al cpu) #o777777) (set-w #o1100 0)) (want "16 SUBAL -0 - +0: -0" (list (u1219-al cpu)) '(#o777777)))
  (with-run (cpu ((addal #o1100))) ((setf (u1219-al cpu) 5) (set-w #o1100 #o777772)) (want "14 ADDAL 5 + -5: +0" (list (u1219-al cpu)) '(0)))
  (with-run (cpu ((addal #o1100) (skpov) (entalk 1) (skpov)) :steps 3) ((setf (u1219-al cpu) #o377777) (set-w #o1100 1))
    (want "14 overflow, 50:52 skips and clears" (list (u1219-al cpu) (u1219-pc cpu)) '(#o400000 #o1004)))
  (with-run (cpu ((subal #o1100))) ((setf (u1219-al cpu) #o400000) (set-w #o1100 1))
    (want "16 SUBAL -377777 - 1: overflow" (list (u1219-al cpu) (des-bit cpu +des-ov+)) '(#o377777 1)))
  ;; 71: AL 057777 + 0002 = 060001; AL 067055 + 7775 = 067053
  (with-run (cpu ((addalk 2))) ((setf (u1219-al cpu) #o057777)) (want "71 ADDALK +2" (list (u1219-al cpu)) '(#o060001)))
  (with-run (cpu ((addalk #o7775))) ((setf (u1219-al cpu) #o067055)) (want "71 ADDALK -2" (list (u1219-al cpu)) '(#o067053)))
  ;; 20: A = 201007430145, (07507, 07506) = 077430 351123: A = 300440001271, a borrow
  (with-run (cpu ((adda #o7506))) ((set-a36 cpu #o201007430145) (set-w #o7506 #o351123) (set-w #o7507 #o077430))
    (want "20 ADDA, the manual's example" (list (a36 cpu) (des-bit cpu +des-bo+)) '(#o300440001271 1)))
  (with-run (cpu ((adda #o7506) (skpnbo) (suba #o7510)) :steps 3)
      ((set-a36 cpu #o201007430145) (set-w #o7506 #o351123) (set-w #o7507 #o077430) (set-w #o7510 1) (set-w #o7511 0))
    (want "20, 50:51 no skip, 22 corrects: the sum" (list (a36 cpu) (des-bit cpu +des-bo+)) '(#o300440001270 0)))
  ;; [PX5010] "Programming considerations" 10: ADDA +0 to +0 = +1, SUBA -0 from +0 = +1
  (with-run (cpu ((adda #o7506))) () (want "20 ADDA +0 + +0: +1" (list (a36 cpu)) '(1)))
  (with-run (cpu ((suba #o7506))) ((set-w #o7506 #o777777) (set-w #o7507 #o777777)) (want "22 SUBA +0 - -0: +1" (list (a36 cpu)) '(1)))
  (with-run (cpu ((suba #o7506) (skpnbo) (entalk 1)) :steps 2) ((set-a36 cpu 7) (set-w #o7506 3))
    (want "22 SUBA 7 - 3, 50:51 skips" (list (a36 cpu) (u1219-pc cpu)) '(4 #o1003)))
  ;; 24: 3 times -4 (by hand): -12, 36 bits
  (with-run (cpu ((mulal #o1100))) ((setf (u1219-al cpu) 3) (set-w #o1100 #o777773)) (want "24 MULAL 3 x -4" (list (a36 cpu)) '(#o777777777763)))
  (with-run (cpu ((mulal #o1100))) ((setf (u1219-al cpu) #o377777) (set-w #o1100 #o377777)) (want "24 MULAL 377777 squared" (list (a36 cpu)) '(#o177777000001)))
  (with-run (cpu ((mulal #o1100))) ((setf (u1219-al cpu) #o777776) (set-w #o1100 #o777775)) (want "24 MULAL -1 x -2" (list (a36 cpu)) '(2)))
  ;; 26: the four sign combinations
  (with-run (cpu ((diva #o1100))) ((set-a36 cpu 5) (set-w #o1100 4)) (want "26 DIVA +5 / +4: +1 rem +1" (list (u1219-al cpu) (u1219-au cpu)) '(1 1)))
  (with-run (cpu ((diva #o1100))) ((set-a36 cpu 5) (set-w #o1100 #o777773)) (want "26 DIVA +5 / -4: -1 rem +1" (list (u1219-al cpu) (u1219-au cpu)) '(#o777776 1)))
  (with-run (cpu ((diva #o1100))) ((set-a36 cpu #o777777777772) (set-w #o1100 4)) (want "26 DIVA -5 / +4: -1 rem -1" (list (u1219-al cpu) (u1219-au cpu)) '(#o777776 #o777776)))
  (with-run (cpu ((diva #o1100))) ((set-a36 cpu #o777777777772) (set-w #o1100 #o777773)) (want "26 DIVA -5 / -4: +1 rem -1" (list (u1219-al cpu) (u1219-au cpu)) '(1 #o777776)))
  (with-run (cpu ((diva #o1100))) ((set-a36 cpu #o1000000) (set-w #o1100 7)) (want "26 DIVA 2^18 / 7 (by hand)" (list (u1219-al cpu) (u1219-au cpu)) '(#o111111 1)))
  (with-run (cpu ((diva #o1100))) ((set-a36 cpu #o1000000000) (set-w #o1100 1))
    (want "26 DIVA overflow: AL 0, AU kept" (list (u1219-al cpu) (u1219-au cpu) (des-bit cpu +des-ov+)) '(0 #o1000 1)))
  (with-run (cpu ((diva #o1100))) ((set-a36 cpu 5) (set-w #o1100 #o777777))
    (want "26 DIVA by -0: overflow" (list (u1219-al cpu) (des-bit cpu +des-ov+)) '(0 1)))
  ;; 50:60: AU positive + AL17; negative - (AL17)'
  (with-run (cpu ((rnd))) ((setf (u1219-au cpu) 5 (u1219-al cpu) #o400000)) (want "50:60 RND +5, AL17 1" (list (u1219-al cpu) (u1219-au cpu)) '(6 5)))
  (with-run (cpu ((rnd))) ((setf (u1219-au cpu) #o777772 (u1219-al cpu) 0)) (want "50:60 RND -5, AL17 0" (list (u1219-al cpu)) '(#o777771)))
  (with-run (cpu ((rnd))) ((setf (u1219-au cpu) #o777772 (u1219-al cpu) #o400000)) (want "50:60 RND -5, AL17 1" (list (u1219-al cpu)) '(#o777772)))

  ;; Table 1.2-10: SLSU AU 007777, (y) 123451, AL 666666: 663451; OR, AND, XOR
  (with-run (cpu ((slsu #o1100))) ((setf (u1219-au cpu) #o7777 (u1219-al cpu) #o666666) (set-w #o1100 #o123451))
    (want "04 SLSU, the manual's example" (list (u1219-al cpu)) '(#o663451)))
  (with-run (cpu ((slset #o1100))) ((setf (u1219-al cpu) #o123456) (set-w #o1100 #o77)) (want "51 SLSET" (list (u1219-al cpu)) '(#o123477)))
  (with-run (cpu ((slcl #o1100))) ((setf (u1219-al cpu) #o123456) (set-w #o1100 #o707070)) (want "52 SLCL" (list (u1219-al cpu)) '(#o103050)))
  (with-run (cpu ((slcp #o1100))) ((setf (u1219-al cpu) #o123456) (set-w #o1100 #o070007)) (want "53 SLCP" (list (u1219-al cpu)) '(#o153451)))
  (with-run (cpu ((cpal) (cpau)) :steps 2) ((setf (u1219-al cpu) 0 (u1219-au cpu) #o123))
    (want "50:61 CPAL +0 stays, 50:62 CPAU" (list (u1219-al cpu) (u1219-au cpu)) '(0 #o777654)))
  (with-run (cpu ((cpa))) ((set-a36 cpu #o1000000)) (want "50:63 CPA" (list (a36 cpu)) '(#o777776777777)))
  (with-run (cpu ((cpa))) () (want "50:63 CPA +0 stays" (list (a36 cpu)) '(0)))

  ;; Table 1.2-11: the shifts' examples
  (with-run (cpu ((rshau 2))) ((setf (u1219-au cpu) #o370000)) (want "50:41 RSHAU 2 +" (list (u1219-au cpu)) '(#o076000)))
  (with-run (cpu ((rshau 2))) ((setf (u1219-au cpu) #o400000)) (want "50:41 RSHAU 2 -" (list (u1219-au cpu)) '(#o700000)))
  (with-run (cpu ((rshau #o77))) ((setf (u1219-au cpu) #o400000)) (want "50:41 RSHAU 77: the sign" (list (u1219-au cpu)) '(#o777777)))
  (with-run (cpu ((rsha 2))) ((set-a36 cpu #o370000000000)) (want "50:43 RSHA 2 +" (list (a36 cpu)) '(#o076000000000)))
  ;; the scan prints (A)i 460000 000000 for the negative example, 600000 and 700000 after: read as 400000 000000
  (with-run (cpu ((rsha 2))) ((set-a36 cpu #o400000000000)) (want "50:43 RSHA 2 -" (list (a36 cpu)) '(#o700000000000)))
  (with-run (cpu ((rshal 3))) ((setf (u1219-al cpu) #o777770)) (want "50:42 RSHAL 3 (by hand)" (list (u1219-al cpu)) '(#o777777)))
  (with-run (cpu ((lshau 2))) ((setf (u1219-au cpu) #o300000)) (want "50:45 LSHAU 2" (list (u1219-au cpu)) '(#o400001)))
  (with-run (cpu ((lsha 2))) ((set-a36 cpu #o300000000000)) (want "50:47 LSHA 2" (list (a36 cpu)) '(#o400000000001)))
  (with-run (cpu ((lshal #o22))) ((setf (u1219-al cpu) #o123456)) (want "50:46 LSHAL 18: the same" (list (u1219-al cpu)) '(#o123456)))
  ;; SF: k = 7, 170000 000000: one shift, 6 to 00017; k = 3, 600000 000000: one shift, 2; k = 1,
  ;; 070000 000000: one shift, 0
  (with-run (cpu ((sf 7))) ((set-a36 cpu #o170000000000)) (want "50:44 SF 7" (list (a36 cpu) (w #o17)) '(#o360000000000 6)))
  (with-run (cpu ((sf 3))) ((set-a36 cpu #o600000000000)) (want "50:44 SF 3 (circular: the low 1)" (list (a36 cpu) (w #o17)) '(#o400000000001 2)))
  (with-run (cpu ((sf 1))) ((set-a36 cpu #o070000000000)) (want "50:44 SF 1" (list (a36 cpu) (w #o17)) '(#o160000000000 0)))

  ;; Table 1.2-12: SKPODD AU 000077, AL 127723: 000023, odd: skip
  (with-run (cpu ((skpodd))) ((setf (u1219-au cpu) #o77 (u1219-al cpu) #o127723)) (want "50:54 SKPODD, the manual's example" (list (u1219-pc cpu)) '(#o1002)))
  (with-run (cpu ((skpevn))) ((setf (u1219-au cpu) #o77 (u1219-al cpu) #o127723)) (want "50:55 SKPEVN: no skip" (list (u1219-pc cpu)) '(#o1001)))
  ;; Table 1.2-13 and 1.2-15: the keys; k bit 5 skips and stops always
  (with-run (cpu ((skp 2))) ((u1219-set-keys cpu 0 2)) (want "50:50 SKP 2, key 1 set" (list (u1219-pc cpu)) '(#o1002)))
  (with-run (cpu ((skp 1))) ((u1219-set-keys cpu 0 2)) (want "50:50 SKP 1, key 0 not set" (list (u1219-pc cpu)) '(#o1001)))
  (with-run (cpu ((skp #o40))) () (want "50:50 SKP 40: skip" (list (u1219-pc cpu)) '(#o1002)))
  (with-run (cpu ((stop 2) (stop 1) (entalk 1)) :steps 3) ((u1219-set-keys cpu 1 0))
    (want "50:56 STOP 2 on, STOP 1 stops" (list (u1219-stop cpu) (u1219-stopped cpu) (u1219-pc cpu) (u1219-al cpu)) '(1 1 #o1002 0)))
  (with-run (cpu ((stop #o40))) () (want "50:56 STOP 40: stops" (list (u1219-stop cpu) (u1219-pc cpu)) '(1 #o1001)))

  ;; 1.2-4b: u_SR. SR 11 (active, bank 1): ENTAL 100 reads 10100; STRSR leaves the SR inactive
  (with-run (cpu ((entsr #o11) (ental #o100) (entalb #o100)) :steps 3) ((set-w #o10100 #o4321) (set-w #o10102 #o1234) (set-w #o10 2))
    (want "u_SR: 12 and 13 in bank 1" (list (u1219-al cpu)) '(#o1234)))
  (with-run (cpu ((entsr #o31) (ental #o100)) :steps 2) ((set-w #o110100 #o7654))
    (want "u_SR: SR4 is address bit 15" (list (u1219-al cpu)) '(#o7654)))
  (with-run (cpu ((entsr #o11) (slset #o100)) :steps 2) ((set-w #o10100 1) (set-w #o100 2))
    (want "u_SR: 51 takes u_P" (list (u1219-al cpu)) '(2)))

;; the teletype and the channels: io-tests; the interrupts: int-tests
  (io-tests)
  (int-tests)

  ;; the time ([PX3943] Table 1.2-2): 2 + 4 + 6 + 14 + 2 + 6 (RSHA 4) + 2 (RSHA 0) + 34 (LSHA 77) + 4 (SF 0)
  (with-run (cpu ((entalk 1) (stral #o1100) (adda #o7506) (mulal #o1100) (jp next) next (rsha 4) (rsha 0)
                  (lsha #o77) (sf 0)) :steps 9)
      ()
    (want "the time of 9 instructions" (list (u1219-us cpu)) (list (+ 2 4 6 14 2 6 2 34 4))))
  (with-run (cpu ((sf 9))) ((set-a36 cpu 1)) (want "50:44 SF 9 of 1: 9 shifts, 8 us" (list (a36 cpu) (w #o17) (u1219-us cpu)) '(#o1000 0 8)))

  ;; the host role: the encoders give the words that the assembler gives ([U1219-SE] instruction.rs encode)
  (want "the encoders" (list (u1219-enc/out 0) (u1219-enc/stop 1) (u1219-enc/wtfi) (u1219-enc/srsm 3) (u1219-enc/stral #o2000)
                             (u1219-enc/entalk #o7776) (u1219-enc/enticr 1) (u1219-enc/entalk #o10000))
        (list #o501200 #o505601 #o502400 #o502003 #o442000 #o707776 #o507201 +enc-refused+))
  (summary))

(sem-tests)
