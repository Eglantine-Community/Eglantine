;; hidpad.lisp - the Orbis pad's solve onto the abstract HID state (src/os/orbis/hle/pad.lisp ORBIS-PAD),
;; and its button transform proved against its rule and against the mapping before the state: tests/lib/hidprove.lisp
(in-package :os.orbis)

(lib::hid-check-pad 'orbis-pad
  '(logior (logand b #xFFFE) (if (= (logand b 1) 1) #x100000 0)))
