;;;; package.lisp - the ISA.SH package: the Hitachi/Renesas SuperH family on one description; its state contract.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(defpackage :isa.sh
  (:use :cl :core)
  (:export
    ;; CPU models (model.lisp, model/*.lisp)
    #:sh-models #:sh-model-isa #:with-sh-model
    #:sh1 #:sh2 #:sh3 #:sh4
    ;; the state (state.lisp): one struct for every model
    #:sh #:make-sh #:sh-p #:copy-sh
    #:sh-r #:sh-rbank #:sh-sr #:sh-gbr #:sh-vbr #:sh-ssr #:sh-spc #:sh-sgr #:sh-dbr
    #:sh-mach #:sh-macl #:sh-pr #:sh-pc #:sh-npc #:sh-nnpc #:sh-taken #:sh-slot
    #:sh-exc #:sh-faddr #:sh-stop #:sh-refused #:sh-irq #:sh-ivec #:sh-nmi
    #:sh-fr #:sh-xf #:sh-fpscr #:sh-fpul
    #:sh-pteh #:sh-ptel #:sh-ptea #:sh-ttb #:sh-tea #:sh-mmucr #:sh-ccr
    #:sh-tra #:sh-expevt #:sh-intevt #:sh-qacr0 #:sh-qacr1 #:sh-sq
    #:sh-utlbh #:sh-utlbl #:sh-utlba
    ;; the encodings (defsh.lisp, gen/opcodes.lisp)
    #:defshenc #:defsh #:sh-encoding #:sh-encodings
    ;; the guest role (exec.lisp, exc.lisp, asm.lisp), per model: sh2-step, sh4-run ...
    #:sh-reset #:sh-assemble #:sh-report-stop #:sh-step-or-fault
    ;; a machine's bus (bus.lisp, XSPE_SH_BUS), defined again by the machine
    #:sh-bus-read8 #:sh-bus-read16 #:sh-bus-read32 #:sh-bus-write8 #:sh-bus-write16 #:sh-bus-write32
    ;; the host role (enc.lisp, cost.lisp)
    #:sh-encoder-name #:sh-emit16 #:sh-insn-cycles #:sh-insn-cost-units))
