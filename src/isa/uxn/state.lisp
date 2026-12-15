;;;; state.lisp - Uxn's state: the pc, the two stacks and their pointers, the memory, the device page.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; [UXNTAL7] "DESCRIPTION": "ROMs consist of a 16-bit address space of
;;;; bytes ... A 2-byte program counter (pc) determines the address of the
;;;; next instruction ... two stacks: a working stack (wst) and a return
;;;; stack (rst). Each stack consists of 256 bytes, and in the case of
;;;; overflow or underflow the stack pointer will wrap (the stacks are
;;;; circular). There are also 256 bytes of device memory." Shorts are
;;;; big-endian, in memory and on a stack: "#abcd [is] equivalent to #ab #cd".
;;;;
;;;; In core's flat memory (DEFMEM, big-endian, every access a byte here):
;;;;
;;;;   +UXN-RAM+   the memory: bank 0 is the 64 KiB the instructions address;
;;;;               banks 1 to +UXN-BANKS+ - 1 follow it, for the System
;;;;               device's expansion ([VARVARA] "System": "Emulators are
;;;;               recommended to support 16 banks")
;;;;   +UXN-WST+   the working stack, 256 bytes
;;;;   +UXN-RST+   the return stack, 256 bytes
;;;;   +UXN-DEV+   the device page, 256 bytes
;;;;
;;;; The stack pointers are 8-bit registers (WSP, RSP): the byte above the top
;;;; of the stack, as [UXN11]'s ptr[]. A push writes stack[ptr] and adds 1, so
;;;; the pointers wrap at 256 and nothing is an error.
;;;;
;;;; The devices are call effects (core's DEFCALL): (uxn-dei cpu port) and
;;;; (uxn-deo cpu port). DEO writes the byte to the device page first, then
;;;; calls UXN-DEVICE-OUT; DEI returns UXN-DEVICE-IN's byte. A machine
;;;; defines both again (src/sys/varvara/dev.lisp). Here, the reference has
;;;; device memory and nothing else: DEI reads the page, DEO does nothing
;;;; more. That is [UXN11]'s emu_dei and emu_deo for a port with no handler.

(in-package :isa.uxn)

(defstruct (uxn (:conc-name uxn-))
  (pc 0 :type (unsigned-byte 16))       ; the instruction being executed
  (npc 0 :type (unsigned-byte 16))      ; the next one (a jump writes it)
  (wsp 0 :type (unsigned-byte 8))       ; the working stack's pointer
  (rsp 0 :type (unsigned-byte 8))       ; the return stack's pointer
  (exc 0 :type (unsigned-byte 8)))      ; a pending exception, polled by the run loop

;;; pending exceptions (uxn-exc)
(defconstant +exc-none+ 0)
(defconstant +exc-brk+ 1)               ; BRK: the vector ended ([UXNTAL7] "BRK")

(defconstant +uxn-banks+ 16)
(defconstant +uxn-ram+ #x00000000)
(defconstant +uxn-wst+ #x00100000)
(defconstant +uxn-rst+ #x00100100)
(defconstant +uxn-dev+ #x00100200)

(defexceptions uxn :place (uxn-exc cpu)
  :kinds ((:breakpoint +exc-brk+)))
(defregs uxn
  (wsp :width 8 :slot uxn-wsp :doc "the working stack's pointer: the byte above its top")
  (rsp :width 8 :slot uxn-rsp :doc "the return stack's pointer"))
(defcontrol uxn :pc (uxn-pc cpu) :npc (uxn-npc cpu) :addr-width 16 :insn-bytes :variable :rel-base :pc)
(defmem uxn :order :be :addr-width 32)

;;; ---- the places, in a body --------------------------------------------------------------
;;; Each address wraps where [UXN11] wraps it: a stack index at 8 bits, a
;;; memory address at 16, a device port at 8.

(defmacro ram (a) `(mem 8 (+ +uxn-ram+ (wrap 16 ,a))))
(defmacro set-ram (a v) `(set-mem 8 (+ +uxn-ram+ (wrap 16 ,a)) (wrap 8 ,v)))
(defmacro dev (p) `(mem 8 (+ +uxn-dev+ (wrap 8 ,p))))
(defmacro set-dev (p v) `(set-mem 8 (+ +uxn-dev+ (wrap 8 ,p)) (wrap 8 ,v)))

;; stack S (0 the working stack, 1 the return stack): its pointer, its byte at index I
(defmacro sp (s) (if (= s 0) '(reg wsp) '(reg rsp)))
(defmacro set-sp (s v) (if (= s 0) `(set-reg wsp (wrap 8 ,v)) `(set-reg rsp (wrap 8 ,v))))
(defmacro stk (s i) `(mem 8 (+ ,(if (= s 0) '+uxn-wst+ '+uxn-rst+) (wrap 8 ,i))))
(defmacro set-stk (s i v) `(set-mem 8 (+ ,(if (= s 0) '+uxn-wst+ '+uxn-rst+) (wrap 8 ,i)) (wrap 8 ,v)))

;;; ---- outside an instruction: loaders, machines, tests -----------------------------------

(defmacro uxn-ram8 (a) `(with-isa (uxn) (mem 8 (+ +uxn-ram+ ,a))))
(defmacro uxn-set-ram8 (a v) `(with-isa (uxn) (set-mem 8 (+ +uxn-ram+ ,a) (wrap 8 ,v))))
(defmacro uxn-dev8 (p) `(with-isa (uxn) (mem 8 (+ +uxn-dev+ (wrap 8 ,p)))))
(defmacro uxn-set-dev8 (p v) `(with-isa (uxn) (set-mem 8 (+ +uxn-dev+ (wrap 8 ,p)) (wrap 8 ,v))))
(defmacro uxn-dev16 (p)
  `(logior (ash (uxn-dev8 ,p) 8) (uxn-dev8 (+ ,p 1))))
(defmacro uxn-set-dev16 (p v)
  `(progn (uxn-set-dev8 ,p (ash ,v -8)) (uxn-set-dev8 (+ ,p 1) ,v)))
(defmacro uxn-wst8 (i) `(with-isa (uxn) (mem 8 (+ +uxn-wst+ (wrap 8 ,i)))))
(defmacro uxn-rst8 (i) `(with-isa (uxn) (mem 8 (+ +uxn-rst+ (wrap 8 ,i)))))
(defmacro uxn-set-wst8 (i v) `(with-isa (uxn) (set-mem 8 (+ +uxn-wst+ (wrap 8 ,i)) (wrap 8 ,v))))
(defmacro uxn-set-rst8 (i v) `(with-isa (uxn) (set-mem 8 (+ +uxn-rst+ (wrap 8 ,i)) (wrap 8 ,v))))

;;; ---- the devices --------------------------------------------------------------------------

;; a machine defines them again (src/sys/varvara/dev.lisp)
(declaim (notinline uxn-device-in uxn-device-out))

(defun uxn-device-in (cpu port)
  "the byte DEI reads at PORT: the reference reads the device page"
  (declare (type uxn cpu) (type (unsigned-byte 8) port) (ignore cpu))
  (the (unsigned-byte 8) (uxn-dev8 port)))

(defun uxn-device-out (cpu port)
  "DEO wrote the device page at PORT: the reference does nothing more"
  (declare (type uxn cpu) (type (unsigned-byte 8) port) (ignore cpu port))
  nil)

;; a device may read and write the memory (the File device, the System's expansion) and the stack
;; pointers (System/wst and System/rst, [VARVARA] "System"), and it may end the vector's run (a halt)
(defcall uxn-dei (cpu uxn) ((port u8)) u8
  (:memory (:read (:mem) :write (:mem)) :channels nil :blocking nil
   :registers (:read (wsp rsp) :write (wsp rsp)) :flags nil :end-block nil
   :doc "DEI: the byte of device port PORT")
  (uxn-device-in cpu port))

(defcall uxn-deo (cpu uxn) ((port u8)) nil
  (:memory (:read (:mem) :write (:mem)) :channels nil :blocking nil
   :registers (:read (wsp rsp) :write (wsp rsp)) :flags nil :end-block t
   :doc "DEO: device port PORT was written (its byte is on the device page)")
  (uxn-device-out cpu port))
