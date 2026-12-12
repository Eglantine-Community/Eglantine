;;;; clipper.lisp - the CLIPPER as an isel host: its tiles, from the DEFCLIP semantics, for any guest.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The host layer of src/isa/clipper (docs/isa.md, "As a host"), made by
;;;; the builder that every DEFINSN host shares (host.lisp: INSN-HOST,
;;;; INSN-TILE, WIDTH-NORMAL), with what is the CLIPPER's own:
;;;;
;;;;  - R0-R15 are the GPRs (:reg n), 32 bits, with no wired zero.
;;;;  - The condition codes. An instruction that sets C, V, Z, N writes
;;;;    PSW: that write is not its result. It falls away from the tile, and
;;;;    the tile says it clobbers PSW (:clobbers (:psw)). An instruction
;;;;    that reads a flag (ADDWC, SUBWC, B*) reads other state: no tile.
;;;;  - The shifts' values (SHA-RES, SHA-V, SHL-RES, ROT-RES) are pure
;;;;    functions of the state's values: their calls are no effects.
;;;;  - Memory. A store (set-mem) is an effect tile; a load is a register
;;;;    result of a memory read, as the other DEFINSN hosts have them.
;;;;  - Floating point. An FP operation writes PSW's FP flags (CLIP-FFLAGS,
;;;;    a call with the state) and can trap: it is no tile yet (README,
;;;;    the open question on the FP tiles).
;;;;
;;;; Prices: the sources give no cycle table for the C100 that the kit can
;;;; read (the data sheet gives cycles in a table of the scan, not typed
;;;; here): a tile costs its length in parcels (CLIPPER-TILE-COST), the
;;;; fetch cost of the instruction. The README names this choice.

(in-package :isel)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (export '(clipper-insn-result clipper-host clipper-tiles clipper-tile-cost clipper-clipper-tilings
            verify-clipper clipper-plan-code))

  (defun clipper-psw-write-p (w)
    "is W (a symexec write) a write of PSW?"
    (or (tree-has 'isa.clipper:clipper-psw (car w))
        (tree-has 'isa.clipper::psw (car w))))

  (defparameter *clipper-pure*
    '(isa.clipper::sha-res isa.clipper::sha-v isa.clipper::shl-res isa.clipper::rot-res isa.clipper:clipper-psw)
    "the functions of the bodies whose calls have no effect: the shifts' values, and the read of PSW")

  (defun clipper-pure-call-p (w)
    (and (consp (car w)) (eq (car (car w)) :effect) (member (second (car w)) *clipper-pure*)))

  (defun clipper-insn-result (insn)
    "-> the key of INSN's one write besides PSW ((:reg f) or (:effect
     mem-write)), its value, the trap conditions, and whether it writes PSW;
     nil when it writes anything else or reads other state (a flag)"
    (multiple-value-bind (w traps) (guest-writes insn (guest-assumptions insn) :traps t)
      (when (and (listp w) (every #'consp w))
        (let* ((w (latest-writes w))
               (w (remove-if #'clipper-pure-call-p w))
               (psw (some #'clipper-psw-write-p w))
               (w (remove-if #'clipper-psw-write-p w))
               (key (car (first w))) (e (cdr (first w))))
          (when (and (= (length w) 1) (not (eq e :unknown)) (consp key) (not (member :unknown traps))
                     (not (reads-other-state-p e)) (notany #'reads-other-state-p traps)
                     ;; a flag read: other state
                     (not (tree-has 'isa.clipper:clipper-psw e))
                     (or (and (eq (car key) :reg) (symbolp (second key)))
                         (and (eq (car key) :effect) (eq (second key) 'mem-write) (consp e))))
            (values key e traps psw))))))

  (defun clipper-result (insn)
    "INSN-TILE's RESULT: the write and the traps (CLIPPER-INSN-RESULT without the PSW flag)"
    (multiple-value-bind (key e traps) (clipper-insn-result insn)
      (values key e traps)))

  (defvar *clipper-tiles* nil)

  (defun clipper-tiles ()
    "the tiles of the CLIPPER: each instruction with one result, and :clobbers (:psw) where it sets flags"
    (or *clipper-tiles*
        (setq *clipper-tiles*
              (loop for i in (isa-insn-list 'isa.clipper:clipper)
                    for tl = (insn-tile i #'clipper-result)
                    when tl collect (if (nth-value 3 (clipper-insn-result i))
                                        (append tl (list :clobbers '(:psw)))
                                        tl)))))

  (defun clipper-tile-cost (op)
    "the length of OP in parcels"
    (let ((o (find op (isa.clipper:clipper-ops) :key #'isa.clipper:clipper-op-name)))
      (if o (/ (isa.clipper:clipper-op-bytes o) 2) 1)))

  (defun clipper-host ()
    "the host table (tile.lisp) of the CLIPPER"
    (insn-host 'isa.clipper:clipper
               :tiles #'clipper-tiles
               :cost (lambda (op kind) (declare (ignore kind)) (clipper-tile-cost op))
               :bind-target (width-bind-target 32)))

  (defun clipper-guest-result (insn)
    "the register field INSN writes (nil for a store), its value and traps in the host's terms"
    (multiple-value-bind (key e traps) (clipper-insn-result insn)
      (when key
        (values (if (eq (car key) :reg) (second key) nil)
                (width-normal e insn)
                (mapcar (lambda (tr) (width-normal `(b2i ,tr) insn)) traps)))))

  (defun clipper-clipper-tilings ()
    "for each CLIPPER instruction with one register result or a store: (name cost plan dest guards traps)"
    (insn-pair-tilings 'isa.clipper:clipper (clipper-host) :result #'clipper-guest-result :uwidth t))

  (defun verify-clipper (name plan dest traps samples)
    "VERIFY-INSN-PAIR of the CLIPPER instruction NAME's PLAN on the CLIPPER"
    (verify-insn-pair 'isa.clipper:clipper (clipper-host) name plan dest traps samples)))
