;;;; ctrfont.lisp - the 3DS's shared font stand-in as the bytes of a RomFS (was tools/ctrfont)
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Settings: in (Azahar's shared_font.app.romfs.h, docs/refs.md [AZAHARFONT]). Azahar's
;;;; externals/open_source_archives carries the shared font system archive that B3n30/citra_system_archives makes
;;;; (a RomFS holding cbf_std.bcfnt.lz: Montserrat, SIL OFL 1.1, with GNU Unifont 10.0.05, GPL-2.0-or-later with
;;;; the font exception) as a C header of one byte array, "unsigned char SHARED_FONT_DATA[] = { 0x28, ... };" and
;;;; "unsigned int SHARED_FONT_DATA_len = N;". It writes the array's bytes, N of them, on standard output: the file
;;;; <build>/ctr/shared_font.romfs of cmake/ctr.cmake. A byte that is not an integer of 0 to 255, or a count other
;;;; than N, stops the run.

(in-package :isagen)

(defun ctrfont ()
  (let* ((s (make-scan (file-string (need-setting "in"))))
         (text (scan-text s))
         (end (length text))
         (n 0))
    (scan-find s "SHARED_FONT_DATA[] = {" "the array SHARED_FONT_DATA")
    (loop
      (loop while (and (< (scan-pos s) end) (member (char text (scan-pos s)) '(#\Space #\Tab #\Newline #\Return #\,)))
            do (incf (scan-pos s)))
      (when (eql (scan-peek s) #\}) (return))
      (let ((b (scan-c-integer s "SHARED_FONT_DATA")))
        (unless (<= 0 b 255) (die "SHARED_FONT_DATA: ~D is not a byte" b))
        ;; write-char, not a string: a string's NUL ends its output in ctil
        (write-char (code-char b))
        (incf n)))
    (scan-find s "SHARED_FONT_DATA_len =" "SHARED_FONT_DATA_len")
    (let ((len (scan-c-integer s "SHARED_FONT_DATA_len")))
      (unless (= n len) (die "SHARED_FONT_DATA has ~D bytes, not ~D" n len)))))

(ctrfont)
