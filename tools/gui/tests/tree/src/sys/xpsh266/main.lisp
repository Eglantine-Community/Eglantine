;;;; main.lisp - the options of a computer of the GUI's tests (tools/gui/tests/xmb.sh): disks, RAM, cards
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(define-machine-options "IMAGE: a hard disk's image, as --hda"
  (:path "--bios" *opt-bios* "FILE" "the flash's contents")
  (:shorthand "--hda" *opt-hd* "FILE" "a hard disk's image, its writes in IMAGE.xov" :through "--hdd" :rw *opt-hd-rw*)
  (:shorthand "-m" *opt-mem* "SIZE" "the RAM" :mib (8 64) :banks (:simms 2 :bits 32 :table +test-simms+))
  (:device "-device" "DRIVER[,PROP=VALUE]..." "a card on the ISA bus"
   (("sb16" *opt-sb16* "a Sound Blaster 16" (("irq" *opt-irq* "its IRQ" :one-of (5 7))))
    ("ne2k" *opt-ne2k* "an NE2000 network card" ()))))
