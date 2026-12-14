;;;; host.lisp - the platform's SceGxm where the SGX is the GPU host: one call for each command, run on the reference.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Loaded only where the SGX is the build's GPU host (XSPE_GPU=sgx). Each SceGxm command of cmd.lisp
;;;; (DEFGXM) is a host function of the same parameters, made here from the command's table, not
;;;; written one by one:
;;;;
;;;;   (host-gxm-<name> arg...)   the call: a Vita's resolute makes it through sceGxm (the function
;;;;                              DEFGXM names, [VITAHEADERS psp2/gxm.h]); the reference body runs
;;;;                              the command's own body on the reference SGX's state *SGX-REF*, and
;;;;                              a command that makes a draw (its body calls GFX-DRAW) then has the
;;;;                              reference executor draw it (ref.lisp). GXM-HOST-CALL chooses at
;;;;                              build time: without a Vita platform it calls the reference directly
;;;;   (host-gxm-finish)          sceGxmFinish: the GPU's work done, its memory readable (the
;;;;                              reference draws at each call: nothing to wait for)
;;;;
;;;; A parameter of domain f32 is passed as its bits (u32): a host function takes integers.
;;;; The calls come from the planner (plan.lisp, DEFINE-GXM-CALLS): a presenter never writes them.
;;;; The Vita resolute is not written (no Vita toolchain here): the calls' arguments are the
;;;; commands' (a surface, a program, a stream by its device address), where sceGxm wants objects
;;;; (a render target, a patched program, sync objects) made from them; that resolute's mapping is
;;;; the named gap.

(in-package :isa.gxm)

(declaim (type sgx *sgx-ref*))
(defvar *sgx-ref* (make-sgx) "the reference SGX's state: what the platform's SceGxm calls set")

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defun gxm-host-name (cmd)
    (intern (format nil "HOST-GXM-~A" (symbol-name (gxc-name cmd))) :isa.gxm)))

(defmacro define-gxm-hosts ()
  "a host function for each DEFGXM command"
  `(progn
     ,@(mapcar (lambda (cmd)
                 (let ((params (gxc-params cmd)))
                   `(defhost ,(gxm-host-name cmd) ,(mapcar (lambda (p) (list (first p) 'u32)) params) nil
                      (,(gxc-fn cmd) *sgx-ref*
                       ,@(mapcar (lambda (p) (if (eq (second p) 'f32) `(bits-f32 ,(first p)) (first p))) params))
                      ,@(and (gxm-op-command-p cmd) '((gxm-ref-draw *sgx-ref*)))
                      nil)))
               (gxm-cmds))))

(define-gxm-hosts)

(defhost host-gxm-finish () nil nil)

;; (gxm-host-call (command arg...)): a planned call made. On a platform with a SceGxm (a Vita: the
;; platform-vita switch, none yet) the host function, a float argument as its bits; on every other the
;; reference SGX, called directly (a resolute gives a host function's body; none gives the reference's,
;; which is Lisp): the command's body on *SGX-REF*, and the reference's draw. A build constant.
(defmacro gxm-host-call (call)
  (let ((cmd (find-gxm-cmd (car call))))
    `(build-case
       (:platform-vita
        (,(gxm-host-name cmd)
         ,@(mapcar (lambda (p a) (if (eq (second p) 'f32) `(f32-bits ,a) a)) (gxc-params cmd) (cdr call))))
       (t (,(gxc-fn cmd) *sgx-ref* ,@(cdr call))
          ,@(and (gxm-op-command-p cmd) '((gxm-ref-draw *sgx-ref*)))
          nil))))

(defmacro gxm-finish ()
  "sceGxmFinish on a Vita; the reference draws at each call: nothing to wait for"
  '(build-case (:platform-vita (host-gxm-finish)) (t nil)))
