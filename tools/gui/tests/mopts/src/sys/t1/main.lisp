;;;; main.lisp - a machine's options for the GUI's reader of them (make check, tools/gui/mopts.c)
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Not a machine: the forms that src/sys/*/main.lisp declare options with. A macro with &rest whose
;;;; template splices it, BUILD-CASE with a switch, a list of switches and T, a "string \"with\" escapes",
;;;; :needs, the shorthands, and the forms that are not shown.

(defmacro t1-options (&rest more)
  `(define-machine-options "IMAGE: anything"
     (:flag "--cards" *opt-cards* "memory cards \"in\" both slots")
     (:number "--cpi" *opt-cpi* "N" "cycles" :range (1 64))
     (:env "T1_RECORD" "FILE" "a setting with no option")
     ,@more))

(build-case
  (:voodoo (t1-options (:flag "--rdp-software" *opt-rdp* "the RDP draws in software")))
  ((:hle :mle) (t1-options))
  (t (t1-options (:path "--bios" *opt-bios* "FILE" "a BIOS image" :needs (:lle))
                 (:shorthand "--sd" *opt-sd* "FILE" "an SD card" :needs (:mle :lle))
                 (:setting "--flash" "FLASH" "FILE|DIR" "a firmware package or dump" :needs (:mle))
                 (:shorthand "--hda" *opt-hd* "FILE" "the disks" :through "--hdc")
                 (:video-aspect ("4:3" "16:9") "the window's shape"))))
