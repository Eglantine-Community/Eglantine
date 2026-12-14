;;;; plan.lisp - SceGxm calls planned by inverting the commands' meanings: the shared planner, on SceGxm.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; With the SGX as the GPU host, a presenter says what abstract state it wants (gfx places and
;;;; values); the planner finds the SceGxm calls whose meaning gives it, as the Voodoo's planner
;;;; (src/isa/voodoo/splan.lisp) does for register writes. Nothing maps a mode to an argument by
;;;; hand: a call's meaning is its DEFGXM body (cmd.lisp) followed by GXM-DERIVE (derive.lisp). The
;;;; planner is every described API's (src/core/callplan.lisp, CALL-STATE-PLAN); these are its SceGxm
;;;; names:
;;;;
;;;;   1. a parameter's variables, from its domain: an enumeration one variable of its values, a
;;;;      (field pos width) one of k << pos, each field of a (fields ...) one, u32 and f32 a number
;;;;   2. the variables a wanted place depends on: those whose change changes it, found by running
;;;;      the command on the state and deriving (CALL-PROBE; the state put back after), also with one
;;;;      other variable changed
;;;;   3. the values: the free variables enumerated when they have at most 4096 combinations, and
;;;;      in each at most one number solved as an affine function (probed at two points, checked)
;;;;   4. a parameter that only indexes an array (an attribute's, a stream's) is tried at each value
;;;;
;;;;   (gxm-state-plan g '(((raster cull-mode) 2) ((depth compare) 3)))
;;;;     -> ((set-cull-mode 2) (set-front-depth-func #x...)) and the places refused, each with its
;;;;        reason; G is then the state after those calls
;;;;
;;;; The other arguments of a call keep their current values (GXM-<NAME>-NOW). A gfx operation is
;;;; made by the command whose body calls it (GXM-OP-PLAN), as VD-OP-PLAN does; that command's own
;;;; arguments (a draw's topology, index type, count) are solved the same way. The maintainer chose
;;;; this: the planner solves them, the presenter does not pass them.

(in-package :isa.gxm)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defun gxm-gfx-get (gfx place)
    "the value of PLACE (group [i] field) in GFX"
    (call-gfx-get gfx place))

  (defun gxm-state-plan (g wants)
    "the SceGxm calls giving WANTS ((place value) ...) from G -> (values ((command arg...) ...) refused)"
    (call-state-plan 'gxm g wants))

  (defun gxm-op-plan (op &optional g wants)
    "the SceGxm command that makes the gfx operation OP -> (values command args refused) (CALL-OP-PLAN)"
    (call-op-plan 'gxm op g wants))

  (defun gxm-planned ()
    "((name prep calls) ...): the calls DEFINE-GXM-CALLS planned, at the bases"
    (callapi-planned (find-call-api 'gxm))))

;;;   (define-gxm-calls name (earlier ...) prep fixed vars [op op-fixed])
;;;
;;; DEFINE-API-CALLS on SceGxm (src/core/callplan.lisp): defines (NAME var ...), the calls (GXM-HOST-CALL,
;;; host.lisp) that give FIXED and VARS on the state the EARLIER definitions' calls leave, then OP's command.
;;; PREP sets what is a program's fact and no gfx place gives: an attribute's PA register, which the shader
;;; patcher reads from the GXP.
(defmacro define-gxm-calls (name earlier prep fixed vars &optional op op-fixed)
  `(define-api-calls gxm ,name ,earlier ,prep ,fixed ,vars ,op ,op-fixed))
