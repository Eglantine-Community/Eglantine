;;;; io_uring.lisp - the run loop's deadline wait by io_uring (XSPE_WAIT_HOST=io_uring), as a command ISA.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; docs/hostisa.md, "The deadline wait". Linux's io_uring (5.5: an absolute TIMEOUT): each watched fd's one-shot IORING_OP_POLL_ADD (queued again once it completed) and an IORING_OP_TIMEOUT to the absolute deadline in the SQ ring, one io_uring_enter to submit and wait, completions read from the CQ ring with no syscall (the kit's tools/ctil/resolute/unix/framewait.h, by uring.h's system calls). Gated by the build model (native: <linux/io_uring.h> with IORING_TIMEOUT_ABS, kernel.io_uring_disabled 0 and Linux 5.5; another model builds it, and a run whose kernel refuses it, a seccomp filter or an older kernel, says so and runs with the table off, pace-wait's order). Tested by tests/hostisa/framewait.c. Measured by tests/hostisa/waitlinux.c (raw io_uring_setup / io_uring_enter, the rings mmapped, an absolute TIMEOUT) on a Linux 6.12 host (Debian 13, idle, 2026-12-09): late 29 us, a wake by an fd 28 us.

(in-package :isel)

(defhostisa wait-io_uring :row ("XSPE_WAIT_HOST" "io_uring"))

;; the frame's one wait: its lateness past the deadline (median, p99), ns
(defhostcmd wait-io_uring mux-wait :kind :wait :on :kernel :fd t :late 29000 :p99 108000)
