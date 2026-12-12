;;;; hps.lisp - HP Saturn -> HP Saturn: each model on itself, the HP 71's code (lf2) on the HP 48's CPU (lr2); every covering checked on random state.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
(in-package :isel)
(print-hps-hps 'isa.saturn::lr2 'isa.saturn::lr2 50)
(print-hps-hps 'isa.saturn::lf2 'isa.saturn::lf2 50)
(print-hps-hps 'isa.saturn::lf2 'isa.saturn::lr2 50)
