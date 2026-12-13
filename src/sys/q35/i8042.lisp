;;;; i8042.lisp - the glue of the i8042 with its PS/2 keyboard and mouse (src/dev/input/ps2): ports 60h, 64h, IRQ 1 and 12.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Replaces the stub ps2.lisp (README.md, "Legacy I/O ports"). After each
;;;; access the controller's lines go to ISA IRQ 1 and 12, its output port's
;;;; A20 to the memory map, its reset request to the CPU. Once a frame
;;;; (I8042-FRAME, from main.lisp) the host's keys feed the keyboard by
;;;; the path the build solved (dev.input.ps2:kbc-host-keys, docs/hid.md "Paths":
;;;; taken while the keyboard's queue has room for a key's codes) and its
;;;; pointer the mouse, over the picture's size.

(in-package :sys.q35)

(declaim (type dev.input.ps2:kbc *kbc*) (type u32 *kbc-lines*))
(defparameter *kbc* (dev.input.ps2:make-kbc))
(defparameter *kbc-lines* 0)

(define-q35-ports i8042 (#x60 #x60) (#x64 #x64))
(define-q35-reset i8042)

(defun i8042-sync ()
  "the lines, A20 and the reset request after the controller changed"
  (let ((l (dev.input.ps2:kbc-lines *kbc*)))
    (declare (type u32 l))
    (unless (= l *kbc-lines*)
      (unless (= (logand (logxor l *kbc-lines*) 1) 0) (q35-isa-irq 1 (logand l 1)))
      (unless (= (logand (logxor l *kbc-lines*) 2) 0) (q35-isa-irq 12 (ash l -1)))
      (setq *kbc-lines* l)))
  (let ((m (if (= (dev.input.ps2:kbc-a20 *kbc*) 1) #xFFFFFFFF #xFFEFFFFF)))
    (declare (type u32 m))
    (unless (= m *a20-mask*) (setq *a20-mask* m) (map-changed)))
  (when (= (dev.input.ps2:kbc-reset-request *kbc*) 1)
    (dev.input.ps2:kbc-reset-taken *kbc*)
    (setq *reset-req* 1))
  nil)

(defun i8042-port-read (port size)
  "a read; one of 60h takes the byte and lowers its line, which the next byte waiting raises again: an edge
   the PIC sees, as QEMU's ps2_read_data lowers and raises its IRQ ([QEMU-PC])"
  (declare (type u32 port size) (ignorable size))
  (let ((was *kbc-lines*))
    (declare (type u32 was))
    (prog1 (dev.input.ps2:kbc-read *kbc* port)
      (when (and (= port #x60) (/= was 0))
        (let ((l (dev.input.ps2:kbc-lines *kbc*)))
          (declare (type u32 l))
          (unless (= (logand was l 1) 0) (q35-isa-irq 1 0) (setq *kbc-lines* (logand *kbc-lines* 2)))
          (unless (= (logand was l 2) 0) (q35-isa-irq 12 0) (setq *kbc-lines* (logand *kbc-lines* 1)))))
      (i8042-sync))))

(defun i8042-port-write (port size v)
  (declare (type u32 port size v) (ignorable size))
  (dev.input.ps2:kbc-write *kbc* port (logand v #xFF))
  (i8042-sync)
  nil)

(defun i8042-reset ()
  (dev.input.ps2:kbc-reset *kbc*)
  (setq *kbc-lines* 0)
  nil)

(defun i8042-frame ()
  "the host's keys to the keyboard (by the path the build solved, src/dev/input/ps2/feed.lisp: on the dos host the 8042's
   own bytes, elsewhere the usage events; while its queue has room) and its pointer to the mouse"
  (dev.input.ps2:kbc-host-keys *kbc*)
  (let ((s (q35-picture-size)))
    (declare (type u32 s))
    (dev.input.ps2:kbc-pad *kbc* 0 (host-pointer 0) (max 1 (logand s #xFFFF)) (max 1 (ash s -16))))
  (i8042-sync)
  nil)
