;;;; fiber5.lisp - libSceFiber's exports of libkernel functions on the PS5.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The PS5's libSceFiber also exports, by their plain names' NIDs, six libkernel functions: _umtx_op,
;;;; flock, getargc, getargv and (as _sceKernelRtldThreadAtexitIncrement and ..Decrement) the two
;;;; thread-exit counters ([KYTYPS5] src/libs/libKernel.cpp lists them among the fiber library's). A NID
;;;; is one function here: the first four are kmisc.lisp's and kproc.lisp's under their plain names;
;;;; the two counters run ksce.lisp's functions.

(in-package :os.orbis)

(defhle-aliases "libSceFiber"
  ("#Tz4RNUCBbGI" "sceKernelRtldThreadAtexitIncrement")
  ("#8OnWXlgQlvo" "sceKernelRtldThreadAtexitDecrement"))
