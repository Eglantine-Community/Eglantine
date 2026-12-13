;; hidpad.lisp - the Switch controller's solve onto the abstract HID state (src/os/horizon/service/hid.lisp
;; NX-PAD), and its NpadButton word proved against its rule and against the mapping before the state (hid.lisp at
;; 74f277d5e, HID-BUTTONS: by place, the right face button A): tests/lib/hidprove.lisp
(in-package :os.horizon.service)

(lib::hid-check-pad 'nx-pad
  '(logior (if (= (logand (ash b -13) 1) 1) #x1 0) (if (= (logand (ash b -14) 1) 1) #x2 0)
           (if (= (logand (ash b -12) 1) 1) #x4 0) (if (= (logand (ash b -15) 1) 1) #x8 0)
           (if (= (logand (ash b -1) 1) 1) #x10 0) (if (= (logand (ash b -2) 1) 1) #x20 0)
           (if (= (logand (ash b -10) 1) 1) #x40 0) (if (= (logand (ash b -11) 1) 1) #x80 0)
           (if (= (logand (ash b -8) 1) 1) #x100 0) (if (= (logand (ash b -9) 1) 1) #x200 0)
           (if (= (logand (ash b -3) 1) 1) #x400 0) (if (= (logand (ash b 0) 1) 1) #x800 0)
           (if (= (logand (ash b -7) 1) 1) #x1000 0) (if (= (logand (ash b -4) 1) 1) #x2000 0)
           (if (= (logand (ash b -5) 1) 1) #x4000 0) (if (= (logand (ash b -6) 1) 1) #x8000 0)))
