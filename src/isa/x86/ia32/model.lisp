;;;; model.lisp - the IA-32 models (i486, i586, i686) and the features each form needs.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; A model is core's DEFMODEL (docs/norm.md, topic 9) of the family i386,
;;;; the build's CPU (XSPE_I386_MODELS, src/isa/i386/files.cmake): its
;;;; features are the base its processors all have and the optional ones the
;;;; build adds (XSPE_I386_FEATURES, <build>/gen/i386feat.lisp), which the
;;;; model file allows. A form exists in a model when the model has every
;;;; feature the form needs: its CPUID feature flag as the SDM's table gives
;;;; it ((:cpuid :sse)), or the processor that introduced its instruction,
;;;; from the page's "IA-32 Architecture Compatibility" (*i386-page-features*).
;;;; A form the model does not have gets no function (defi386.lisp): the
;;;; guest's decoder finds it and raises #UD, as the processor does; the
;;;; emitter cannot name it (I386-FORM-INDEX is an error at transpile time).
;;;;
;;;; Feature keywords: the SDM's CPUID feature flags in lower case (:fpu
;;;; :tsc :msr :cx8 :cmov :mmx :fxsr :sse :sep), and for the instructions
;;;; with no CPUID flag the processor that introduced them: :i486, :i686
;;;; (cpuid itself is :cpuid, rdpmc :pmc).

(in-package :isa.i386)

(eval-when (:compile-toplevel :load-toplevel :execute)
  ;; page -> the features its forms need. Each from the pinned SDM (325383-093US), Vol. 2, the page's
  ;; IA-32 Architecture Compatibility or Description section, or Vol. 2D, Appendix B [SDM]:
  (defparameter *i386-page-features*
    '(;; "not supported on IA-32 processors earlier than the Intel486 processor family" (BSWAP)
      ("BSWAP" :i486)
      ;; "not supported on Intel processors earlier than the Intel486 processors" (CMPXCHG)
      ("CMPXCHG" :i486)
      ;; "IA-32 processors earlier than the Intel486 processor do not recognize this instruction" (XADD)
      ("XADD" :i486)
      ;; "not supported on IA-32 processors earlier than the Intel486 processor" (INVD, INVLPG, WBINVD)
      ("INVD" :i486) ("INVLPG" :i486) ("WBINVD" :i486)
      ;; "CPUID is not supported in early models of the Intel486 processor": the i486 model is an early
      ;; one (no CPUID); the CPUID flag of the later ones is the feature :cpuid
      ("CPUID" :cpuid)
      ;; "not supported on Intel processors earlier than the Pentium processors" (CMPXCHG8B; Table B-16,
      ;; the Pentium processor family's instructions); CPUID.CX8
      ("CMPXCHG8B/CMPXCHG16B" :cx8)
      ;; "This instruction was introduced by the Pentium processor" (RDTSC); CPUID.TSC
      ("RDTSC" :tsc)
      ;; "The MSRs and the ability to read them with the RDMSR instruction were introduced into the IA-32
      ;; Architecture with the Pentium processor" (RDMSR, WRMSR); CPUID.MSR
      ("RDMSR" :msr) ("WRMSR" :msr)
      ;; "The CMOVcc instructions were introduced in P6 family processors"; CPUID.CMOV (Table B-21)
      ("CMOVcc" :cmov)
      ;; "The FCMOVcc instructions were introduced to the IA-32 Architecture in the P6 family processors";
      ;; "The FCOMI/FCOMIP/FUCOMI/FUCOMIP instructions were introduced to the IA-32 Architecture in the P6
      ;; family processors": CPUID.CMOV and CPUID.FPU both (the FCMOVcc page's CPUID note)
      ("FCMOVcc" :fpu :cmov) ("FCOMI/FCOMIP/ FUCOMI/FUCOMIP" :fpu :cmov)
      ;; "RDPMC instruction was introduced into the IA-32 Architecture in the Pentium Pro processor and the
      ;; Pentium processor with MMX technology"
      ("RDPMC" :pmc)
      ;; "The SYSENTER and SYSEXIT instructions were introduced into the IA-32 architecture in the Pentium II
      ;; processor"; CPUID.SEP
      ("SYSENTER" :sep) ("SYSEXIT" :sep)
      ;; FXSAVE, FXRSTOR: CPUID.FXSR (the pages' tables give it)
      ("FXSAVE" :fxsr) ("FXRSTOR" :fxsr)
      ;; the pages of later instructions whose legacy tables have no CPUID column, from their text: "The
      ;; availability of CLFLUSH is indicated by ... CLFLUSH (CPUID.01H:EDX[19])" (CLFLUSH), "... CLFLUSHOPT"
      ;; (CLFLUSHOPT), "#UD If CPUID.01H:ECX.MONITOR[3] = 0" (MONITOR, MWAIT), "#UD If
      ;; CPUID.80000001H:EDX.RDTSCP[27] = 0" (RDTSCP), "#UD If CPUID.01H:ECX.XSAVE[26] = 0" (XGETBV,
      ;; XSETBV), EMMS "Empty MMX Technology State" (MMX); the SSE pages whose rows name mm registers
      ;; (PSHUFW, MASKMOVQ, the CVT*PI* conversions, SFENCE, PREFETCHh: Vol. 1, 10.4 *(unverified)*); CRC32
      ;; (SSE4.2, its own table's flag lost by the extraction *(unverified)*); ERETU (FRED)
      ("CLFLUSH" :clfsh) ("CLFLUSHOPT" :clflushopt) ("MONITOR" :monitor) ("MWAIT" :monitor)
      ("RDTSCP" :rdtscp) ("XGETBV" :xsave) ("XSETBV" :xsave) ("EMMS" :mmx)
      ("PSHUFW" :sse) ("MASKMOVQ" :sse) ("SFENCE" :sse) ("PREFETCHh" :sse)
      ("CVTPI2PS" :sse) ("CVTPS2PI" :sse) ("CVTTPS2PI" :sse) ("CVTPI2PD" :sse2) ("CVTTPD2PI" :sse2)
      ("CRC32" :sse4-2) ("ERETU" :fred)))

  ;; a form of a page whose rows name more than one instruction: by its mnemonic (the UD page's UD2,
  ;; which the pinned SDM does not date: *(unverified)*, from memory the Pentium Pro's)
  ;; and the NOP page's multi-byte form (0F 1F, 'NOP r/m32'): "available on processors with model encoding:
  ;; CPUID.01H:EAX[Bytes 11:8] = 0110B or 1111B" (family 6, the P6 family, or 15), else #UD
  (defparameter *i386-mnemonic-features* '(("UD2" :i686) ("NOP r/m16" :i686) ("NOP r/m32" :i686)))

  (defun i386-form-features (page asm cpuid)
    "the features a form of PAGE (its instruction column ASM, its (:cpuid ...) CPUID) needs"
    (let* ((mn (subseq asm 0 (or (position #\Space asm) (length asm))))
           (fs (append (cdr (assoc page *i386-page-features* :test #'string=))
                       (cdr (assoc mn *i386-mnemonic-features* :test #'string=))
                       (cdr (assoc asm *i386-mnemonic-features* :test #'string=))
                       cpuid)))
      ;; the x87 forms need the FPU (an i386's or an i486SX's is a coprocessor): every F... page of
      ;; the x87 (Vol. 1, 8) but FXSAVE and FXRSTOR
      (when (and (> (length page) 1) (char= (char page 0) #\F)
                 (not (member page '("FXSAVE" "FXRSTOR") :test #'string=)))
        (push :fpu fs))
      (remove-duplicates fs :from-end t)))

  (defvar *i386-extra-features* nil
    "the optional features the build adds to its model (XSPE_I386_FEATURES, <build>/gen/i386feat.lisp)"))

(defmacro define-i386-model (name &key doc base optional implies march signature)
  "model NAME of the family i386: BASE, the features every such processor has, and those of
   *I386-EXTRA-FEATURES* that OPTIONAL allows, with what IMPLIES ((feature implied...) ...) adds; MARCH,
   ((features . -march) ...), the compiler's -march for the build's C (the first entry whose features the
   model has); SIGNATURE, CPUID.01H:EAX and EDX after reset (sys.lisp's default without it)"
  (dolist (f *i386-extra-features*)
    (unless (member f optional)
      (error "XSPE_I386_FEATURES: the model ~(~A~) has no optional feature ~S (it allows ~S)" name f optional)))
  (let* ((extra (remove-duplicates
                 (append *i386-extra-features*
                         (loop for (f . more) in implies when (member f *i386-extra-features*) append more))
                 :from-end t))
         (features (append base (remove-if (lambda (f) (member f base)) extra))))
    `(progn
       (defmodel ,name :family i386 :isa i386 :doc ,doc :features ,features
         :optional ,optional :signature ,signature
         :march ,(cdr (find-if (lambda (m) (every (lambda (f) (member f features)) (car m))) march)))
       ',name)))

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defun i386-model () (isa-model 'i386))
  (defun i386-model-features () (model-features (i386-model)))
  (defun i386-form-in-model-p (form)
    "does the build's model have every feature FORM (an x86-form) needs?"
    (model-has-all (i386-model) (x86f-cpuid form))))
