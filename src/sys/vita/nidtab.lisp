;;;; nidtab.lisp - the forms of the Vita's NID table, which the build generates from ScarletNX's .hook specs.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; A Vita program imports each system function by its NID, a 32-bit number
;;;; that names the function wherever it is imported from. tools/isagen/vnidgen.lisp
;;;; writes <build>/gen/vitanid.lisp at build time from the .hook specs of the
;;;; ScarletNX tree XSPE_SCARLETNX_DIR names (cmake/vita.cmake: not pinned to a
;;;; commit, not committed) [SCARLETNX src/vita/hle/*.hook; their NIDs are
;;;; vita-headers' VITAHEADERS]. Its forms, read here at transpile time into
;;;; *VNID-DECLS*:
;;;;
;;;;   (defvnid NID "name" "family" :ret-type ret-place
;;;;     (("arg" :type place) ...) :variadic t|nil)
;;;;
;;;; a type being :u32 :i32 :u64 :i64 :f32 :f64 :addr, a place (:r N), (:rr
;;;; N), (:s N), (:d N) or (:stack OFFSET), as the procedure call standard
;;;; puts the argument [AAPCS32] (tools/isagen/vnidgen.lisp lays them out). The
;;;; loader prints an unknown import's name from it (nidname.lisp); the HLE
;;;; declares its functions by name, their arguments read from their places
;;;; (hle/hle.lisp), so no handler names a register.

(in-package :sys.vita)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defvar *vnid-decls* nil "((nid \"name\" \"family\" ret ret-place args variadic) ...), by NID")

  (defun vnid-decl-by-name (name)
    "the declaration of the function NAME (a string), or NIL"
    (find name *vnid-decls* :key #'second :test #'string=))

  (defun vnid-decl (nid)
    (find nid *vnid-decls* :key #'first)))

(defmacro defvnid (nid name family ret ret-place args &key variadic)
  `(eval-when (:compile-toplevel :load-toplevel :execute)
     (setq *vnid-decls* (cons (list ,nid ,name ,family ,ret ',ret-place ',args ,variadic)
                              (remove ,nid *vnid-decls* :key #'first)))
     ,nid))
