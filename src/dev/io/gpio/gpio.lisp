;;;; gpio.lisp - general-purpose pins: ports of eight, each pin driven by its port or by the board, with interrupts.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; What every GPIO block has, whatever its register layout: for each pin
;;;; of a port, whether the block owns it (CNF: GPIO, else the pin's special
;;;; function), whether it drives it (OE) and to what (OUT); the level the
;;;; board drives on it (EXT: a button, a card-detect switch, a pull-up);
;;;; and an interrupt (INT-ENB) when the level matches (INT-LVL) or changes,
;;;; latched in INT-STA until cleared. A pin the block drives reads back
;;;; what it drives; one it does not reads the board's level.
;;;;
;;;; INT-LVL is a word per port: bits 7:0 the active level (1 high or
;;;; rising), bits 15:8 edge (1) or level (0), bits 23:16 any change (1),
;;;; one bit per pin; the layout of Tegra's GPIO_INT_LVL ([HEKATE]
;;;; bdk/soc/gpio.c, gpio_interrupt_level), which this baseline takes as its
;;;; own since it holds every case. A port whose INT-STA AND INT-ENB is not
;;;; 0 raises the block's interrupt line of its group (GPIO-IRQ-PORTS: the
;;;; ports a line serves are the derived block's).
;;;;
;;;; A pin latches INT-STA only while it is the block's (CNF) and its
;;;; interrupt is enabled (INT-ENB): a pin at its active level, or one that
;;;; changes, while not enabled leaves no status behind ([T210TRM] 9.13.5
;;;; GPIO_INT_STA: "GPIO mode (GPIO_CNF.x=1) and GPIO_INT.ENB.x=1 must be
;;;; true for this condition to be valid"). DELTA applies only to an edge
;;;; pin ([T210TRM] 9.13.7 GPIO_INT_LVL: "Trigger Interrupt on ANY change of
;;;; input if EDGE is TRUE"); a level pin with DELTA set is a level pin. The
;;;; pin's level is followed while it is not enabled, so enabling it does
;;;; not see an old change as an edge. A clear (INT_CLR) of a pin not
;;;; enabled still clears it: [T210TRM] 9.13.8 says the register is "valid
;;;; only in GPIO mode when GPIO_INT.ENB is set", but Horizon's GPIO driver
;;;; clears a pin with its interrupt disabled and enables it again *(the
;;;; reading of "valid" as "has an effect" is not taken: unverified)*.

(in-package :dev.io.gpio)

(defconstant +gpio-ports+ 32)

(defmacro gpio-port-array ()
  `(make-array +gpio-ports+ :element-type '(unsigned-byte 32) :initial-element 0))

(defstruct (gpio (:include dev) (:conc-name gpio-))
  (cnf (gpio-port-array) :type (simple-array (unsigned-byte 32) (32)))
  (oe (gpio-port-array) :type (simple-array (unsigned-byte 32) (32)))
  (out (gpio-port-array) :type (simple-array (unsigned-byte 32) (32)))
  (ext (gpio-port-array) :type (simple-array (unsigned-byte 32) (32)))       ; the board's levels
  (last (gpio-port-array) :type (simple-array (unsigned-byte 32) (32)))      ; the levels last seen
  (int-sta (gpio-port-array) :type (simple-array (unsigned-byte 32) (32)))
  (int-enb (gpio-port-array) :type (simple-array (unsigned-byte 32) (32)))
  (int-lvl (gpio-port-array) :type (simple-array (unsigned-byte 32) (32))))

(defun gpio-level (g port)
  "the levels of PORT's eight pins: driven ones what they drive, the others the board's"
  (declare (type gpio g) (type u32 port))
  (let ((driven (logand (aref (gpio-cnf g) port) (aref (gpio-oe g) port))))
    (logand #xFF (logior (logand driven (aref (gpio-out g) port))
                         (logand (logxor #xFF driven) (aref (gpio-ext g) port))))))

(defun gpio-update (g port)
  "PORT's levels seen again: the interrupts their changes and levels raise latched"
  (declare (type gpio g) (type u32 port))
  (let* ((now (gpio-level g port)) (was (aref (gpio-last g) port)) (lvl (aref (gpio-int-lvl g) port))
         (high (logand lvl #xFF)) (edge (ldb (byte 8 8) lvl)) (delta (ldb (byte 8 16) lvl))
         (changed (logxor now was))
         ;; a level pin: at its active level; an edge pin: changed to it; an edge pin with delta: changed
         (at (logxor #xFF (logxor now high)))         ; the pins at their active level
         (hit (logior (logand (logxor #xFF edge) at)
                      (logand edge (logxor #xFF delta) changed at)
                      (logand edge delta changed))))
    (setf (aref (gpio-last g) port) now)
    (setf (aref (gpio-int-sta g) port)
          (logand #xFF (logior (aref (gpio-int-sta g) port)
                               (logand hit (aref (gpio-cnf g) port) (aref (gpio-int-enb g) port)))))
    nil))

(defun gpio-drive (g port pins level)
  "the board drives PINS of PORT to LEVEL (1 high, 0 low)"
  (declare (type gpio g) (type u32 port pins level))
  (setf (aref (gpio-ext g) port)
        (if (= level 1) (logior (aref (gpio-ext g) port) pins) (logand (aref (gpio-ext g) port) (logxor #xFF pins))))
  (gpio-update g port)
  nil)

(defun gpio-irq-ports (g first n)
  "1 when one of the N ports from FIRST has an enabled interrupt latched"
  (declare (type gpio g) (type u32 first n))
  (let ((r 0))
    (dotimes (i n)
      (when (/= 0 (logand (aref (gpio-int-sta g) (+ first i)) (aref (gpio-int-enb g) (+ first i))))
        (setq r 1)))
    r))

(defun gpio-reset (g)
  (declare (type gpio g))
  (dev-reset g)
  (dotimes (p +gpio-ports+)
    (setf (aref (gpio-cnf g) p) 0 (aref (gpio-oe g) p) 0 (aref (gpio-out g) p) 0
          (aref (gpio-int-sta g) p) 0 (aref (gpio-int-enb g) p) 0 (aref (gpio-int-lvl g) p) 0)
    (setf (aref (gpio-last g) p) (gpio-level g p)))
  nil)
