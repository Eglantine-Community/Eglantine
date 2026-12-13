;;;; ces.lisp - libSceCesCs: character sets to and from UTF-8 (Windows-1252, Shift_JIS's single bytes).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The functions KytyPS5 implements, with the checks and the codes of
;;;; [ANYPS5] core/libs/prx/libSceCesCs/Export.cpp (sceCesSbcToUtf8,
;;;; sceCesUtf8ToSbc: the outputs zeroed first, then the source, the
;;;; profile, the destination checked in that order) and the conversion of
;;;; [KYTYPS5] src/libs/libCes.cpp (ConvertMbcsToUtf8: the source to its
;;;; NUL or its maximum, 0 for none; the destination NUL-terminated).
;;;;
;;;; A profile is an address: Windows-1252's is the library's own (16
;;;; bytes of the kernel's range, a tag at 0); Shift_JIS's (SJIS-1997 on
;;;; CP932) is the game's 256-byte sheet, the tag written at its 0, as
;;;; KytyPS5 writes the name of the encoding there; a context (256 bytes)
;;;; holds its profile at 0. Windows-1252 is the WHATWG Encoding Standard's
;;;; table [WHATWGENC] (index-windows-1252); its five unassigned bytes
;;;; (81 8D 8F 90 9D) are UNASSIGNED_CODE both ways. Shift_JIS is converted
;;;; for its single bytes: ASCII and the half-width katakana (A1-DF to
;;;; U+FF61-FF9F); a double-byte character needs the JIS X 0208 table,
;;;; which is not described yet: refused (UNASSIGNED_CODE), said once.

(in-package :os.orbis)

(defconstant +ces-error-invalid-parameter+ #x805C0001)
(defconstant +ces-error-invalid-profile+ #x805C0004)
(defconstant +ces-error-invalid-src-buffer+ #x805C0010)
(defconstant +ces-error-src-buffer-end+ #x805C0011)
(defconstant +ces-error-invalid-encode+ #x805C0014)
(defconstant +ces-error-unassigned-code+ #x805C0020)
(defconstant +ces-error-invalid-dst-buffer+ #x805C0030)
(defconstant +ces-error-dst-buffer-end+ #x805C0031)
(defconstant +ces-tag-cp1252+ #x3235323150435345)   ; "ESCP1252"
(defconstant +ces-tag-sjis+ #x00534A4953534543)     ; "CESSJIS"

;; Windows-1252's bytes 80-9F as Unicode, 0 unassigned [WHATWGENC]
(declaim (type (simple-array u32 (32)) *cp1252-high*))
(defparameter *cp1252-high*
  (make-array 32 :element-type 'u32
                 :initial-contents '(#x20AC 0 #x201A #x0192 #x201E #x2026 #x2020 #x2021
                                     #x02C6 #x2030 #x0160 #x2039 #x0152 0 #x017D 0
                                     0 #x2018 #x2019 #x201C #x201D #x2022 #x2013 #x2014
                                     #x02DC #x2122 #x0161 #x203A #x0153 0 #x017E #x0178)))

(declaim (type u64 *ces-cp1252*) (type u32 *ces-len*))
(defparameter *ces-cp1252* 0)
(defparameter *ces-len* 0)              ; the bytes the last decode read

(defun ces-cp1252-profile ()
  (when (= *ces-cp1252* 0)
    (let ((p (kmem-alloc 16 16)))
      (mem-write 64 p +ces-tag-cp1252+ :le)
      (mem-write 64 (+ p 8) 0 :le)
      (setq *ces-cp1252* p)))
  *ces-cp1252*)

(defun ces-cp1252-p (profile)
  (declare (type u64 profile))
  (and (/= profile 0) (= profile (ces-cp1252-profile))))

(defun ces-sbc-to-ucs (b)
  "Windows-1252 byte B as Unicode, or #xFFFFFFFF when it is unassigned"
  (declare (type u64 b))
  (cond ((or (< b #x80) (>= b #xA0)) b)
        ((= (aref *cp1252-high* (- b #x80)) 0) #xFFFFFFFF)
        (t (aref *cp1252-high* (- b #x80)))))

(defun ces-ucs-to-sbc (code)
  "Unicode CODE as a Windows-1252 byte, or #x100 when it has none"
  (declare (type u64 code))
  (let ((r #x100))
    (declare (type u64 r))
    (cond ((or (< code #x80) (and (>= code #xA0) (<= code #xFF))) (setq r code))
          (t (dotimes (i 32) (when (and (/= code 0) (= (aref *cp1252-high* i) code)) (setq r (+ #x80 i))))))
    r))

(defun ces-utf8-decode (p max)
  "the scalar value of the UTF-8 at P (MAX bytes there) -> it, *ces-len* its bytes; or an error code with
the top bit 63 set (INVALID_ENCODE for a malformed one, SRC_BUFFER_END for one cut by MAX)"
  (declare (type u64 p max))
  (let* ((c0 (mem-read 8 p))
         (n (cond ((< c0 #x80) 1) ((= (logand c0 #xE0) #xC0) 2) ((= (logand c0 #xF0) #xE0) 3)
                  ((= (logand c0 #xF8) #xF0) 4) (t 0)))
         (code (case n (1 c0) (2 (logand c0 #x1F)) (3 (logand c0 #x0F)) (otherwise (logand c0 #x07))))
         (bad 0))
    (declare (type u64 n code bad))
    (setq *ces-len* 1)
    (cond ((= n 0) (logior (ash 1 63) +ces-error-invalid-encode+))
          ((> n max) (setq *ces-len* (wrap 32 max)) (logior (ash 1 63) +ces-error-src-buffer-end+))
          (t (loop for i from 1 below n
                   do (let ((c (mem-read 8 (+ p i))))
                        (if (/= (logand c #xC0) #x80) (setq bad 1) (setq code (logior (ash code 6) (logand c #x3F))))))
             (setq *ces-len* (wrap 32 n))
             (if (or (= bad 1) (and (= n 2) (< code #x80)) (and (= n 3) (< code #x800)) (and (= n 4) (< code #x10000))
                     (> code #x10FFFF) (and (>= code #xD800) (<= code #xDFFF)))
                 (logior (ash 1 63) +ces-error-invalid-encode+)
                 code)))))

(defun ces-utf8-len (code)
  (declare (type u64 code))
  (cond ((< code #x80) 1) ((< code #x800) 2) ((< code #x10000) 3) (t 4)))

(defun ces-utf8-put (code dst)
  "CODE's UTF-8 at DST -> its length"
  (declare (type u64 code dst))
  (let ((n (ces-utf8-len code)))
    (case n
      (1 (mem-write 8 dst code))
      (2 (mem-write 8 dst (logior #xC0 (ash code -6))) (mem-write 8 (+ dst 1) (logior #x80 (logand code #x3F))))
      (3 (mem-write 8 dst (logior #xE0 (ash code -12)))
         (mem-write 8 (+ dst 1) (logior #x80 (logand (ash code -6) #x3F)))
         (mem-write 8 (+ dst 2) (logior #x80 (logand code #x3F))))
      (otherwise (mem-write 8 dst (logior #xF0 (ash code -18)))
                 (mem-write 8 (+ dst 1) (logior #x80 (logand (ash code -12) #x3F)))
                 (mem-write 8 (+ dst 2) (logior #x80 (logand (ash code -6) #x3F)))
                 (mem-write 8 (+ dst 3) (logior #x80 (logand code #x3F)))))
    n))

(defhle "libSceCesCs" "sceCesRefersUcsProfileCp1252" :ret :addr :args () (ces-cp1252-profile))

;; (profile sbc *utf8 utf8Max *utf8Len)
(defhle "libSceCesCs" "sceCesSbcToUtf8" :ret :i32 :args ((profile :addr) (sbc :u8) (utf8 :addr) (max :u32) (len :addr))
  (when (/= len 0) (mem-write 32 len 0 :le))
  (let ((code (ces-sbc-to-ucs (logand sbc #xFF))))
    (cond ((= profile 0) +ces-error-invalid-profile+)
          ((not (ces-cp1252-p profile)) +ces-error-invalid-parameter+)
          ((= code #xFFFFFFFF) +ces-error-unassigned-code+)
          (t (let ((n (ces-utf8-len code)))
               (when (/= len 0) (mem-write 32 len n :le))
               (cond ((= utf8 0) +ces-error-invalid-dst-buffer+)
                     ((< (wrap 32 max) n) +ces-error-dst-buffer-end+)
                     (t (ces-utf8-put code utf8) 0)))))))
;; (*utf8 utf8Max *utf8Len profile *sbc)
(defhle "libSceCesCs" "sceCesUtf8ToSbc" :ret :i32 :args ((utf8 :addr) (max :u32) (len :addr) (profile :addr) (sbc :addr))
  (when (/= len 0) (mem-write 32 len 0 :le))
  (when (/= sbc 0) (mem-write 8 sbc 0))
  (if (or (= utf8 0) (= (wrap 32 max) 0))
      +ces-error-invalid-src-buffer+
      (let ((code (ces-utf8-decode utf8 (wrap 32 max))))
        (when (/= len 0) (mem-write 32 len *ces-len* :le))
        (cond ((logbitp 63 code) (wrap 32 code))
              ((= profile 0) +ces-error-invalid-profile+)
              ((not (ces-cp1252-p profile)) +ces-error-invalid-parameter+)
              ((= (ces-ucs-to-sbc code) #x100) +ces-error-unassigned-code+)
              ((= sbc 0) +ces-error-invalid-dst-buffer+)
              (t (mem-write 8 sbc (ces-ucs-to-sbc code)) 0)))))

;; (*sheet): a 256-byte profile sheet made Shift_JIS's -> the sheet
(defhle "libSceCesCs" "sceCesUcsProfileInitSJis1997Cp932" :ret :addr :args ((sheet :addr))
  (when (/= sheet 0)
    (guest-zero (wrap 32 sheet) 256)
    (mem-write 64 sheet +ces-tag-sjis+ :le))
  sheet)
;; (*context *profile)
(defhle "libSceCesCs" "sceCesMbcsUcsContextInit" :ret :i32 :args ((ctx :addr) (profile :addr))
  (if (or (= ctx 0) (= profile 0))
      +ces-error-invalid-parameter+
      (progn (guest-zero (wrap 32 ctx) 256) (mem-write 64 ctx profile :le) 0)))

(defun ces-sjis-to-utf8 (ctx src smax slen dst dmax dlen measure)
  "a Shift_JIS string (to its NUL or SMAX bytes, 0: no maximum) as UTF-8 at DST (DMAX bytes, the NUL among
them) or only measured -> 0 or the error; *SLEN the bytes read, *DLEN the bytes written (NUL not counted)"
  (declare (type u64 ctx src smax slen dst dmax dlen measure))
  (when (/= slen 0) (mem-write 32 slen 0 :le))
  (when (/= dlen 0) (mem-write 32 dlen 0 :le))
  (when (and (/= dst 0) (/= dmax 0)) (mem-write 8 dst 0))
  (let ((profile (if (= ctx 0) 0 (mem-read 64 ctx :le))))
    (cond ((= ctx 0) +ces-error-invalid-parameter+)
          ((or (= profile 0) (/= (mem-read 64 profile :le) +ces-tag-sjis+)) +ces-error-invalid-profile+)
          ((= src 0) +ces-error-invalid-src-buffer+)
          ((and (= measure 0) (= dst 0)) +ces-error-invalid-dst-buffer+)
          ((and (= measure 0) (= dmax 0)) +ces-error-dst-buffer-end+)
          (t (let ((size 0) (i 0) (out 0) (r 0) (more 1))
               (declare (type u64 size i out r) (type u32 more))
               (loop while (and (or (= smax 0) (< size smax)) (/= (mem-read 8 (+ src size)) 0))
                     do (setq size (+ size 1)))
               (loop while (and (= more 1) (< i size))
                     do (let* ((b (mem-read 8 (+ src i)))
                               (code (cond ((< b #x80) b)
                                           ((and (>= b #xA1) (<= b #xDF)) (+ #xFF61 (- b #xA1)))
                                           (t #xFFFFFFFF)))
                               (n (if (= code #xFFFFFFFF) 0 (ces-utf8-len code))))
                          (cond ((/= code #xFFFFFFFF)
                                 (if (and (= measure 0) (> (+ out n) (- dmax 1)))
                                     (setq r +ces-error-dst-buffer-end+ more 0)
                                     (progn (when (= measure 0) (ces-utf8-put code (+ dst out)))
                                            (setq out (+ out n) i (+ i 1)))))
                                ((or (and (>= b #x81) (<= b #x9F)) (and (>= b #xE0) (<= b #xFC)))
                                 (cond ((>= (+ i 1) size)
                                        (setq r (if (and (/= smax 0) (= size smax)) +ces-error-src-buffer-end+
                                                    +ces-error-invalid-encode+)
                                              more 0))
                                       (t (say 1 "ces: a Shift_JIS double-byte character refused (no JIS X 0208 table yet)")
                                          (setq r +ces-error-unassigned-code+ more 0))))
                                (t (setq r +ces-error-invalid-encode+ more 0)))))
               (when (= measure 0) (mem-write 8 (+ dst out) 0))
               (when (/= slen 0) (mem-write 32 slen i :le))
               (when (/= dlen 0) (mem-write 32 dlen out :le))
               r)))))
;; (*context *src srcMax *srcLen *utf8Len)
(defhle "libSceCesCs" "sceCesMbcsStrGetUtf8Len" :ret :i32 :args ((ctx :addr) (src :addr) (smax :u32) (slen :addr) (dlen :addr))
  (ces-sjis-to-utf8 ctx src (wrap 32 smax) slen 0 0 dlen 1))
;; (*context *src srcMax *srcLen *utf8 utf8Max *utf8Len)
(defhle "libSceCesCs" "sceCesMbcsStrToUtf8Str" :ret :i32 :args ((ctx :addr) (src :addr) (smax :u32) (slen :addr) (dst :addr) (dmax :u32) (dlen :addr))
  (ces-sjis-to-utf8 ctx src (wrap 32 smax) slen dst (wrap 32 dmax) dlen 0))
