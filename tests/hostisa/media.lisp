;;;; media.lisp - the ffmpeg media back end's command table (src/hostisa/media/ffmpeg.lisp) read back: each
;;;; codec's decode priced from its splits, a packet staged and the picture converted, as a solver would.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :isel)

(defun media-codec-cost (cmd codec which)
  (getf (cdr (assoc codec (hostcmd-prop 'ffmpeg cmd :cost-by-codec))) which))

;; codec, a packet's bytes, a picture's pixels (0: audio): tests/media/data's streams
(dolist (c '((h264 734 25344) (jpeg 9464 76800) (mp3 384 0) (aac 260 0)))
  (destructuring-bind (codec bytes pixels) c
    (let* ((stage (hostcmd-cpu 'ffmpeg 'stage (list 'bytes bytes)))
           (send (media-codec-cost 'send-packet codec :cpu))
           (recv (media-codec-cost 'receive-frame codec :cpu))
           (conv (if (> pixels 0) (hostcmd-cpu 'ffmpeg 'sws-scale (list 'pixels pixels)) 0))
           (worst (+ stage (media-codec-cost 'send-packet codec :p99) (media-codec-cost 'receive-frame codec :p99))))
      (format t "~(~a~): stage ~d + send-packet ~d + receive-frame ~d = decode ~d ns (p99 ~d); convert ~d ns~%"
              codec stage send recv (+ stage send recv) worst conv))))
(format t "send-packet kind ~(~a~), with frame threads ~s~%" (hostcmd-prop 'ffmpeg 'send-packet :kind)
        (cdr (assoc :frame-threads (hostcmd-prop 'ffmpeg 'send-packet :on-mode))))
(format t "decode splits: ~(~a~)~%" (mapcar #'car (hostcmd-prop 'ffmpeg 'decode :splits)))
(format t "flush splits: ~(~a~): h264 ~d ns a held picture~%" (mapcar #'car (hostcmd-prop 'ffmpeg 'flush :splits))
        (media-codec-cost 'receive-frame 'h264 :cpu))
