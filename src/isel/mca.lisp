;;;; mca.lisp - microarchitectural block and DAG cost simulator (port of ucas src/x86mca.c).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The ISA-neutral simulator, in Common Lisp: MCA-RUN simulates a block or a
;;;; loop cycle by cycle, and MCA-DAG-COST gives the analytic DAG cost. The
;;;; parts with no cycle loop (the ports' load, the critical path, the live
;;;; registers, the DAG's price) are the engine MCAcore (src/isel/mcacore.lisp),
;;;; which ctil runs as C: the x86-64 cover prices each candidate with them.
;;;;
;;;; An instruction descriptor is a list (or vector) of 7, 10, 11 or 12 elements:
;;;;   (lat rtp uops ports d0 d1 d2 [c0 c1 c2 [nop [class]]])
;;;; where LAT and RTP are latency and reciprocal throughput in cycles, UOPS
;;;; fused-domain uops, PORTS the execution-port bitmask, D0..D2 producer
;;;; indices (-1 for none), C0..C2 carried-dependency flags (0/1 or nil/t),
;;;; NOP marks a zero-uop placeholder (ucas's XC_NONE), and CLASS is the
;;;; register class of the result (1 to 3; 0 or absent: not counted).
;;;;
;;;; Register pressure (MCA-DAG-COST's REGS, (spill n1 n2 n3)): the most values
;;;; of each class live at once, in the order of the block (MCA-LIVE), against
;;;; the N registers of the class (0: no limit). Each value past them is
;;;; spilled: a store and a reload, 2 more uops and SPILL more cycles. With no
;;;; class past its registers the price is the plain DAG cost: it never falls
;;;; below it, and the ports, uops and latency stay in it.

(in-package :isel)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (export '(mca-ports-mask mca-model-machine mca-cost-entry mca-run mca-dag-cost mca-cost-units
            mca-live mca-live-of))

  (defconstant +mca-maxport+ 12)
  (defconstant +mca-liters+ 160)
  (defconstant +mca-lfrom+ 40)
  (defconstant +mca-huge+ 1.0d300)

  (defun mca-ports-mask (ports-str port-names)
    "bitmask of the space-separated port names in PORTS-STR against PORT-NAMES
     (a list of strings, index -> bit). Returns nil if PORTS-STR is nil/empty
     or names a port not in PORT-NAMES."
    (when (and (stringp ports-str) (> (length ports-str) 0) port-names)
      (let ((mask 0) (len (length ports-str)) (i 0) (any nil))
        (loop while (< i len) do
          (loop while (and (< i len) (char= (char ports-str i) #\Space)) do (incf i))
          (when (< i len)
            (let ((start i))
              (loop while (and (< i len) (not (char= (char ports-str i) #\Space))) do (incf i))
              (let* ((tok (subseq ports-str start i))
                     (pos (position tok port-names :test #'string=)))
                (unless (and pos (< pos +mca-maxport+))
                  (return-from mca-ports-mask nil))
                (setq mask (logior mask (ash 1 pos)) any t)))))
        (and any (> mask 0) mask))))

  ;; ---- the simulator (as ucas src/x86mca.c) ----

  (defun mca-unpack-insn (entry)
    "-> (lat-f32 rtp-f32 uops ports d0 d1 d2 c0 c1 c2 nop class)"
    (let* ((v (if (vectorp entry) entry (coerce entry 'vector)))
           (nf (length v)))
      (vector (float (svref v 0) 1.0)
              (float (svref v 1) 1.0)
              (svref v 2)
              (svref v 3)
              (svref v 4)
              (svref v 5)
              (svref v 6)
              (if (>= nf 10) (if (and (svref v 7) (not (eql (svref v 7) 0))) 1 0) 0)
              (if (>= nf 10) (if (and (svref v 8) (not (eql (svref v 8) 0))) 1 0) 0)
              (if (>= nf 10) (if (and (svref v 9) (not (eql (svref v 9) 0))) 1 0) 0)
              (if (>= nf 11) (if (and (svref v 10) (not (eql (svref v 10) 0))) 1 0) 0)
              (if (= nf 12) (svref v 11) 0))))

  (defun mca-unit-bound-p (in)
    (let ((rtp (svref in 1)) (uops (svref in 2)) (np (logcount (svref in 3))))
      (and (>= rtp 2.0)
           (> (* rtp (float np 1.0)) (* 1.5 (float uops 1.0))))))

  (defun mca-load-unpacked (ins)
    "INS, a vector of instructions as MCA-UNPACK-INSN gives them, into MCAcore's store
     (src/isel/mcacore.lisp)"
    (let ((n (length ins)))
      (unless (= (mcag-begin n) 1)
        (error "mca: a block of ~D instructions is past MCAcore's ~D (src/isel/mcacore.lisp, +MCAK-INSNS+)"
               n +mcak-insns+))
      (dotimes (i n)
        (let ((c (svref ins i)))
          (mcag-insn i (logior (f32-bits (svref c 0)) (ash (f32-bits (svref c 1)) 32)) (svref c 2) (svref c 3)
                     (svref c 4) (svref c 5) (svref c 6)
                     (logior (svref c 7) (ash (svref c 8) 1) (ash (svref c 9) 2) (ash (svref c 10) 3)
                             (ash (svref c 11) 4)))))
      n))

  (defun mca-flag (x)
    "a descriptor's carried or NOP field as 0 or 1: nil and 0 are 0"
    (if (and x (not (eql x 0))) 1 0))

  (defun mca-load (insns)
    "INSNS, descriptors as the header says (a list or a vector of each), into MCAcore's store, with no
     vector made for each (MCA-UNPACK-INSN's fields) -> their count"
    (let ((n (length insns)) (i 0))
      (unless (= (mcag-begin n) 1)
        (error "mca: a block of ~D instructions is past MCAcore's ~D (src/isel/mcacore.lisp, +MCAK-INSNS+)"
               n +mcak-insns+))
      (map nil (lambda (e)
                 (let* ((v (if (vectorp e) e (coerce e 'vector))) (nf (length v)))
                   (mcag-insn i (logior (f32-bits (svref v 0)) (ash (f32-bits (svref v 1)) 32)) (svref v 2) (svref v 3)
                              (svref v 4) (svref v 5) (svref v 6)
                              (logior (if (>= nf 10) (mca-flag (svref v 7)) 0)
                                      (ash (if (>= nf 10) (mca-flag (svref v 8)) 0) 1)
                                      (ash (if (>= nf 10) (mca-flag (svref v 9)) 0) 2)
                                      (ash (if (>= nf 11) (mca-flag (svref v 10)) 0) 3)
                                      (ash (if (= nf 12) (svref v 11) 0) 4))))
                 (incf i))
           insns)
      n))

  (defun mca-pressure (ins)
    "INS' load of each port (a vector of +MCA-MAXPORT+), the least a fractional spread of their uops
     can give, whatever their order (MCAcore's MCAK-PRESSURE, src/isel/mcacore.lisp): INS as
     MCA-UNPACK-INSN gives them"
    (mca-load-unpacked ins)
    (mcag-pressure)
    (let ((pr (make-array +mca-maxport+)))
      (dotimes (p +mca-maxport+ pr)
        (setf (svref pr p) (bits-f64 (mcag-pr p))))))

  (defun mca-latency-bound (ins loop-p)
    "the critical path of INS (as MCA-UNPACK-INSN gives them), with LOOP-P of one iteration in the
     steady state (MCAcore's MCAK-LATENCY)"
    (mca-load-unpacked ins)
    (let ((r (bits-f64 (mcag-latency (if loop-p 1 0)))))
      (unless (= (mcag-failed) 0)
        (error "mca: a loop of ~D instructions is past MCAcore's ~D cells (src/isel/mcacore.lisp, +MCAK-CELLS+)"
               (length ins) +mcak-cells+))
      r))

  (defun mca-limit-keyword (lat port fe)
    (cond ((and (>= lat port) (>= lat fe)) :latency)
          ((>= port fe) :port)
          (t :frontend)))

  (defun mca-run (width rob sched nport insns &optional loop-p)
    "Cycle-level OOO block/loop MCA simulation -> (cycles lat port fe uops
     busiest limit pressure-vec)."
    (let* ((ins (coerce (map 'list #'mca-unpack-insn insns) 'vector))
           (n (length ins)))
      (when (= n 0)
        (return-from mca-run
          (list 0.0d0 0.0d0 0.0d0 0.0d0 0.0d0 0 :latency (make-array nport :initial-element 0.0d0))))
      (let* ((iters (if loop-p +mca-liters+ 1))
             (tot (* n iters))
             (done (make-array tot :element-type 'double-float :initial-element +mca-huge+))
             (left (make-array tot :element-type 'fixnum :initial-element 0))
             (mainleft (make-array tot :element-type 'fixnum :initial-element 0))
             (pfree (make-array +mca-maxport+ :element-type 'double-float :initial-element 0.0d0))
             (pload (make-array +mca-maxport+ :element-type 'double-float :initial-element 0.0d0))
             (ret 0) (disp 0) (first-i 0) (cyc 0.0d0)
             (fe-uops 0.0d0) (cycles 0.0d0))
        (dotimes (i tot)
          (let ((c (svref ins (mod i n))))
            (if (= (svref c 10) 1)
                (setf (aref left i) 0 (aref done i) 0.0d0)
                (setf (aref left i) (if (> (svref c 2) 0) (svref c 2) 1)
                      (aref mainleft i) (if (mca-unit-bound-p c) 1 0)))))
        (dotimes (i n)
          (let ((c (svref ins i)))
            (when (= (svref c 10) 0)
              (incf fe-uops (float (svref c 2) 1.0d0)))))
        (let ((max-cyc (+ (* (float tot 1.0d0) 400.0d0) 1000.0d0)))
          (loop while (and (< ret tot) (< cyc max-cyc)) do
            (let ((budget width) (inwin 0))
              (loop while (and (< ret disp) (<= (aref done ret) cyc)) do (incf ret))
              (loop while (and (< disp tot) (< (- disp ret) rob)) do
                (let* ((m (svref ins (mod disp n)))
                       (uo (if (= (svref m 10) 1) 0 (svref m 2))))
                  (when (and (> uo budget) (< budget width)) (return))
                  (decf budget uo)
                  (incf disp)
                  (when (<= budget 0) (return))))
              (loop while (and (< first-i disp) (= (aref left first-i) 0)) do (incf first-i))
              (loop for i from first-i below disp
                    while (< inwin sched) do
                (when (> (aref left i) 0)
                  (incf inwin)
                  (let* ((m (svref ins (mod i n)))
                         (it (floor i n))
                         (ready t))
                    (dotimes (k 3)
                      (when ready
                        (let ((d (svref m (+ 4 k))))
                          (when (>= d 0)
                            (let ((car-p (= (svref m (+ 7 k)) 1)))
                              (unless (and car-p (= it 0))
                                (let ((gi (+ (* (if car-p (1- it) it) n) d)))
                                  (when (or (>= gi disp) (> (aref done gi) cyc))
                                    (setq ready nil)))))))))
                    (when ready
                      (let* ((ports (svref m 3))
                             (np (logcount ports))
                             (ub (mca-unit-bound-p m)))
                        (loop while (> (aref left i) 0) do
                          (let ((best -1) (occ 0.0d0))
                            (dotimes (p +mca-maxport+)
                              (when (and (logbitp p ports) (<= (aref pfree p) cyc)
                                         (or (< best 0) (< (aref pload p) (aref pload best))))
                                (setq best p)))
                            (when (< best 0) (return))
                            (when (>= (aref done i) (/ +mca-huge+ 2.0d0))
                              (setf (aref done i)
                                    (+ cyc (float (if (> (svref m 0) 0.0) (svref m 0) 1.0) 1.0d0))))
                            (cond
                              ((= (aref mainleft i) 1)
                               (let ((fp -1))
                                 (dotimes (p +mca-maxport+)
                                   (when (logbitp p ports) (setq fp p) (return)))
                                 (when (or (< fp 0) (> (aref pfree fp) cyc)) (return))
                                 (setq best fp occ (float (svref m 1) 1.0d0))
                                 (setf (aref mainleft i) 0)))
                              (ub (setq occ 1.0d0))
                              (t
                               (let* ((den (if (> (svref m 2) 0) (svref m 2) 1))
                                      (o (float (/ (* (svref m 1) (float np 1.0)) (float den 1.0)) 1.0d0)))
                                 (setq occ (if (< o 1.0d0) 1.0d0 o)))))
                            (setf (aref pfree best) (+ cyc occ))
                            (incf (aref pload best) occ)
                            (decf (aref left i))))))))))
            (incf cyc 1.0d0)))
        (if loop-p
            (let ((t-from 0.0d0) (t-to 0.0d0))
              (loop for i from (* (1- +mca-lfrom+) n) below (* +mca-lfrom+ n) do
                (when (> (aref done i) t-from) (setq t-from (aref done i))))
              (loop for i from (* (1- iters) n) below tot do
                (when (> (aref done i) t-to) (setq t-to (aref done i))))
              (setq cycles (/ (- t-to t-from) (float (- iters +mca-lfrom+) 1.0d0))))
            (dotimes (i tot)
              (when (and (> (aref done i) cycles) (< (aref done i) +mca-huge+))
                (setq cycles (aref done i)))))
        (let* ((pr (mca-pressure ins))
               (busiest 0))
          (dotimes (p +mca-maxport+)
            (when (> (svref pr p) (svref pr busiest)) (setq busiest p)))
          (let* ((port-bound (svref pr busiest))
                 (fe-bound (/ fe-uops (float width 1.0d0)))
                 (lat-bound (mca-latency-bound ins loop-p))
                 (pvec (make-array nport :initial-element 0.0d0)))
            (dotimes (p nport) (setf (svref pvec p) (svref pr p)))
            (list cycles lat-bound port-bound fe-bound fe-uops busiest
                  (mca-limit-keyword lat-bound port-bound fe-bound) pvec))))))

  (defun mca-su-need (kids self)
    "Sethi-Ullman over one node: KIDS ((need . hold) ...) in the order of
     NEED - HOLD, the larger first (stable) -> the registers the node needs;
     SELF: its result is of the class. An operand needs at least what it
     holds, so NEED is never below what all of them hold"
    (let ((need 0) (held 0))
      (dolist (k (stable-sort (copy-list kids) #'> :key (lambda (k) (- (car k) (cdr k)))))
        (setq need (max need (+ held (car k))) held (+ held (cdr k))))
      (if self (max need 1) need)))

  (defun mca-live-of (ins)
    "INS unpacked (MCA-UNPACK-INSN) -> (live1 live2 live3), the registers of each class the block needs at
     once in the best order of each instruction's operands (MCAcore's MCAK-LIVE)"
    (mca-load-unpacked ins)
    (mcag-live)
    (list (mcag-live-of 1) (mcag-live-of 2) (mcag-live-of 3)))

  (defun mca-dag-cost (width rob sched nport insns &optional regs)
    "Analytic steady-state DAG cost: max(port_bound, fe_bound, lat_bound / overlap),
     with REGS ((spill n1 n2 n3)) the spills of the values past the registers
     added -> (dag-cost lat port fe uops busiest live spills). MCAcore prices it
     (src/isel/mcacore.lisp, MCAG-DAG)"
    (declare (ignore nport))
    (mca-load insns)
    (mcag-dag width rob sched (if regs (f32-bits (max 0 (car regs))) 0) (if regs 1 0)
              (or (second regs) 0) (or (third regs) 0) (or (fourth regs) 0))
    (list (bits-f64 (mcag-out 0)) (bits-f64 (mcag-out 1)) (bits-f64 (mcag-out 2)) (bits-f64 (mcag-out 3))
          (bits-f64 (mcag-out 4)) (mcag-busiest) (list (mcag-live-of 1) (mcag-live-of 2) (mcag-live-of 3))
          (mcag-spills)))

  (defun mca-live (insns)
    "-> (live1 live2 live3): the most values of each register class live at
     once when INSNS run in their order (MCA-LIVE-OF)"
    (seventh (mca-dag-cost 1 1 1 1 insns)))

  (defun mca-model-machine (&optional (model *cost-cpu*))
    "-> (width rob sched nport port-names) of MODEL's machine, or nil when its props give none."
    (let* ((props (costm-props (find-cost-model model)))
           (w (getf props :dispatch)) (rob (getf props :rob)) (sched (getf props :sched))
           (ports (getf props :ports)))
      (and (integerp w) (> w 0) (integerp rob) (> rob 0) (integerp sched) (> sched 0)
           (consp ports) (<= (length ports) +mca-maxport+)
           (list w rob sched (length ports) ports))))

  (defun mca-cost-entry (entry ports-names)
    "-> (lat rtp uops port-mask) from cost ENTRY against PORTS-NAMES, or nil."
    (when (and entry (numberp (cost-lat entry)) (numberp (cost-rtp entry))
               (integerp (cost-uops entry)) (>= (cost-uops entry) 0))
      (let ((pmask (mca-ports-mask (cost-ports entry) ports-names)))
        (and pmask (list (cost-lat entry) (cost-rtp entry) (cost-uops entry) pmask)))))

  (defun mca-cost-units (dag-cost lat-bound &optional (uops 0))
    "Integer matcher units from MCA DAG cost, critical-path latency, and
     fused-domain uops: round(1000 * dag_cost) + round(lat_bound) + round(uops).
     Steady-state throughput (dag_cost) decides; latency and uop count break
     ties so a tighter sequence beats a padded one with the same bottleneck."
    (+ (round (* 1000.0d0 dag-cost)) (round lat-bound) (round uops))))
