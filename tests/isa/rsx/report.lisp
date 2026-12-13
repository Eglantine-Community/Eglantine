;; occlusion queries and reports (GET_REPORT): a 16-byte report at the
;; report location, local or main; type 1 answers every sample of the
;; surface, the others 0 (after util.lisp)

(in-package :isa.rsx)

(defparameter *source*
  `((NV4097_SET_SURFACE_CLIP_HORIZONTAL ,(ash 1280 16) ,(ash 720 16))
    (NV4097_SET_CONTEXT_DMA_REPORT #x66626660)
    (NV4097_CLEAR_REPORT_VALUE 1)
    (NV4097_SET_ZPASS_PIXEL_COUNT_ENABLE 1)
    (NV4097_GET_REPORT ,(logior (ash 1 24) #x20))               ; an occlusion query's result
    (NV4097_GET_REPORT ,(logior (ash 2 24) #x30))               ; a ZCULL statistic
    (NV4097_SET_CONTEXT_DMA_REPORT #xBAD68000)                  ; the reports in main memory
    (NV4097_GET_REPORT ,(logior (ash 1 24) #x40))
    (NV4097_SET_CONTEXT_DMA_REPORT #x12345678)                  ; no such location: nothing written
    (NV4097_GET_REPORT ,(logior (ash 1 24) #x50))
    done
    (:jump done)))
(defparameter *commands* (rsx-assemble #x1000 *source*))
(defun at (label) (cdr (assoc label (rsx-assemble-labels #x1000 *source*))))

(defvar *rsx* (new-rsx))
(load-commands #x1000 *commands*)
(dotimes (i 16) (mem-write 32 (+ +labels+ #x1400 #x20 (* 4 i)) #xAAAAAAAA))
(mem-write 32 (+ +io-base+ #x0E000048) #xAAAAAAAA)
(set-put (at 'done)) (run *rsx*)
(let ((local (+ +labels+ #x1400)) (main (+ +io-base+ #x0E000000)))
  (format t "query: time ~:[0~;> 0~] value ~D pad ~D~%" (> (mem-read 64 (+ local #x20)) 0)
          (mem-read 32 (+ local #x28)) (mem-read 32 (+ local #x2C)))
  (format t "statistic: value ~D; main memory query: value ~D~%" (mem-read 32 (+ local #x38)) (mem-read 32 (+ main #x48)))
  (format t "unknown location: untouched ~X~%" (mem-read 32 (+ local #x58))))

;; conditional rendering (NV4097_SET_RENDER_ENABLE), FP16 blend color2, poly offset line/point,
;; window offset/clip, polygon stipple, strided NV0039 copy, swizzled NV309E upload
(let ((r (new-rsx)))
  ;; mode 2 (CELL_GCM_CONDITIONAL): report at +0x60 has value 0 -> draw skipped; value 5 -> draw runs;
  ;; mode 1 (CELL_GCM_TRUE): unconditional even when report at +0x00 is 0
  (mem-write 32 (+ +labels+ #x1400 #x08) 0)
  (mem-write 32 (+ +labels+ #x1400 #x68) 0)
  (rsx-method r (rmi-base (rsx-find-method 'NV4097_SET_CONTEXT_DMA_REPORT)) #x66626660)
  (rsx-method r (rmi-base (rsx-find-method 'NV4097_SET_RENDER_ENABLE)) (logior (ash 2 24) #x60))
  (rsx-method r (rmi-base (rsx-find-method 'NV4097_SET_BEGIN_END)) 5)
  (rsx-method r (rmi-base (rsx-find-method 'NV4097_DRAW_ARRAYS)) (ash 2 24))
  (rsx-method r (rmi-base (rsx-find-method 'NV4097_SET_BEGIN_END)) 0)
  (let ((d0 (rsx-draws r)))
    (mem-write 32 (+ +labels+ #x1400 #x68) 5)
    (rsx-method r (rmi-base (rsx-find-method 'NV4097_SET_RENDER_ENABLE)) (logior (ash 2 24) #x60))
    (rsx-method r (rmi-base (rsx-find-method 'NV4097_SET_BEGIN_END)) 5)
    (rsx-method r (rmi-base (rsx-find-method 'NV4097_DRAW_ARRAYS)) (ash 2 24))
    (rsx-method r (rmi-base (rsx-find-method 'NV4097_SET_BEGIN_END)) 0)
    (let ((d1 (rsx-draws r)))
      (mem-write 32 (+ +labels+ #x1400 #x68) 0)
      (rsx-method r (rmi-base (rsx-find-method 'NV4097_SET_RENDER_ENABLE)) (logior (ash 2 24) #x60))
      (rsx-method r (rmi-base (rsx-find-method 'NV4097_SET_RENDER_ENABLE)) (ash 1 24))
      (rsx-method r (rmi-base (rsx-find-method 'NV4097_SET_BEGIN_END)) 5)
      (rsx-method r (rmi-base (rsx-find-method 'NV4097_DRAW_ARRAYS)) (ash 2 24))
      (rsx-method r (rmi-base (rsx-find-method 'NV4097_SET_BEGIN_END)) 0)
      (unless (= (rsx-draws r) (+ d1 1))
        (error "NV4097_SET_RENDER_ENABLE mode 1 must draw unconditionally"))
      (setf (rsx-draws r) d1))
    ;; poly offset line enable + FP16 blend color2
    (rsx-method r (rmi-base (rsx-find-method 'NV4097_SET_POLY_OFFSET_LINE_ENABLE)) 1)
    (rsx-method r (rmi-base (rsx-find-method 'NV4097_SET_SURFACE_FORMAT)) #x10B)
    (rsx-method r (rmi-base (rsx-find-method 'NV4097_SET_BLEND_COLOR)) (logior #x3C00 (ash #x3800 16)))
    (rsx-method r (rmi-base (rsx-find-method 'NV4097_SET_BLEND_COLOR2)) (logior #x3400 (ash #x3C00 16)))
    ;; window clip rect [10,20) x [5,15) and polygon stipple
    (rsx-method r (rmi-base (rsx-find-method 'NV4097_SET_WINDOW_CLIP_HORIZONTAL)) (logior 10 (ash 20 16)))
    (rsx-method r (rmi-base (rsx-find-method 'NV4097_SET_WINDOW_CLIP_VERTICAL)) (logior 5 (ash 15 16)))
    (rsx-method r (rmi-base (rsx-find-method 'NV4097_SET_POLYGON_STIPPLE)) 1)
    (rsx-method r (rmi-base (rsx-find-method 'NV4097_SET_POLYGON_STIPPLE_PATTERN)) #x5)
    ;; strided NV0039 copy (in-inc=2, out-inc=2)
    (dotimes (k 8) (mem-write 8 (+ +io-base+ #xA000 k) (+ #x10 k)))
    (dotimes (k 8) (mem-write 8 (+ +io-base+ #xA100 k) 0))
    (rsx-method r (rmi-base (rsx-find-method 'NV0039_SET_CONTEXT_DMA_BUFFER_IN)) #xFEED0001)
    (rsx-method r (rmi-base (rsx-find-method 'NV0039_SET_CONTEXT_DMA_BUFFER_OUT)) #xFEED0001)
    (rsx-method r (rmi-base (rsx-find-method 'NV0039_OFFSET_IN)) #xA000)
    (rsx-method r (rmi-base (rsx-find-method 'NV0039_OFFSET_OUT)) #xA100)
    (rsx-method r (rmi-base (rsx-find-method 'NV0039_LINE_LENGTH_IN)) 3)
    (rsx-method r (rmi-base (rsx-find-method 'NV0039_LINE_COUNT)) 1)
    (rsx-method r (rmi-base (rsx-find-method 'NV0039_FORMAT)) #x0202)
    (rsx-method r (rmi-base (rsx-find-method 'NV0039_BUFFER_NOTIFY)) 0)
    ;; Unaligned contiguous lines, including a seven-byte tail and a
    ;; forward overlap where each byte depends on the byte just written.
    (rsx-method r (rmi-base (rsx-find-method 'NV0039_FORMAT)) #x0101)
    (rsx-method r (rmi-base (rsx-find-method 'NV0039_LINE_LENGTH_IN)) 23)
    (rsx-method r (rmi-base (rsx-find-method 'NV0039_OFFSET_IN)) #xA301)
    (dotimes (k 25)
      (mem-write 8 (+ +io-base+ #xA301 k) (+ k 1))
      (mem-write 8 (+ +io-base+ #xA400 k) 0))
    (rsx-method r (rmi-base (rsx-find-method 'NV0039_OFFSET_OUT)) #xA401)
    (rsx-method r (rmi-base (rsx-find-method 'NV0039_BUFFER_NOTIFY)) 0)
    (dotimes (k 25)
      (unless (= (mem-read 8 (+ +io-base+ #xA400 k)) (if (< k 24) k 0))
        (error "NV0039 unaligned copy")))
    (rsx-method r (rmi-base (rsx-find-method 'NV0039_OFFSET_OUT)) #xA302)
    (rsx-method r (rmi-base (rsx-find-method 'NV0039_BUFFER_NOTIFY)) 0)
    (dotimes (k 23)
      (unless (= (mem-read 8 (+ +io-base+ #xA302 k)) 1)
        (error "NV0039 forward overlap")))
    ;; swizzled NV309E upload via NV308A_COLOR at (1, 1) -> Morton index 3 -> byte offset 12
    (rsx-method r (rmi-base (rsx-find-method 'NV309E_SET_CONTEXT_DMA_IMAGE)) #xFEED0001)
    (rsx-method r (rmi-base (rsx-find-method 'NV309E_SET_OFFSET)) #xA200)
    (rsx-method r (rmi-base (rsx-find-method 'NV309E_SET_FORMAT)) (logior 10 (ash 2 16) (ash 2 24)))
    (rsx-method r (rmi-base (rsx-find-method 'NV308A_SET_CONTEXT_SURFACE)) #x31337A73)
    (rsx-method r (rmi-base (rsx-find-method 'NV308A_POINT)) (logior 1 (ash 1 16)))
    (rsx-method r (rmi-base (rsx-find-method 'NV308A_COLOR)) #xDEADBEEF)
    ;; ZPASS occlusion query disabled before GET_REPORT (standard begin/draw/end/report sequence):
    ;; a draw while counting is enabled must still report non-zero after counting is turned off,
    ;; whereas clearing without any draw reports 0.
    (let ((draws-before (rsx-draws r)))
      (rsx-method r (rmi-base (rsx-find-method 'NV4097_SET_SURFACE_CLIP_HORIZONTAL)) (ash 1280 16))
      (rsx-method r (rmi-base (rsx-find-method 'NV4097_SET_SURFACE_CLIP_VERTICAL)) (ash 720 16))
      (rsx-method r (rmi-base (rsx-find-method 'NV4097_SET_CONTEXT_DMA_REPORT)) #x66626660)
      (rsx-method r (rmi-base (rsx-find-method 'NV4097_CLEAR_REPORT_VALUE)) 1)
      (rsx-method r (rmi-base (rsx-find-method 'NV4097_SET_ZPASS_PIXEL_COUNT_ENABLE)) 1)
      (rsx-method r (rmi-base (rsx-find-method 'NV4097_SET_BEGIN_END)) 5)
      (rsx-method r (rmi-base (rsx-find-method 'NV4097_DRAW_ARRAYS)) (ash 2 24))
      (rsx-method r (rmi-base (rsx-find-method 'NV4097_SET_BEGIN_END)) 0)
      (rsx-method r (rmi-base (rsx-find-method 'NV4097_SET_ZPASS_PIXEL_COUNT_ENABLE)) 0)
      (rsx-method r (rmi-base (rsx-find-method 'NV4097_GET_REPORT)) (logior (ash 1 24) #x70))
      (unless (= (mem-read 32 (+ +labels+ #x1400 #x78)) (* 1280 720))
        (error "ZPASS GET_REPORT after draw + disable returned ~D, expected ~D"
               (mem-read 32 (+ +labels+ #x1400 #x78)) (* 1280 720)))
      (rsx-method r (rmi-base (rsx-find-method 'NV4097_CLEAR_REPORT_VALUE)) 1)
      (rsx-method r (rmi-base (rsx-find-method 'NV4097_GET_REPORT)) (logior (ash 1 24) #x80))
      (unless (= (mem-read 32 (+ +labels+ #x1400 #x88)) 0)
        (error "ZPASS GET_REPORT after clear without draw returned ~D, expected 0"
               (mem-read 32 (+ +labels+ #x1400 #x88))))
      (setf (rsx-draws r) draws-before))
    (let ((g (rsx-gfx r)))
      (format t "extra: cond-draws=(~D,~D) bias=~D blend16=(~A,~A,~A,~A) wclip=(~D,~D) stip=(~D,~D) stride=(~X,~X,~X) swz=~8,'0X~%"
              d0 (rsx-draws r) (gfx-ref g depth-bias enable)
              (gfx-ref g blend-constant r) (gfx-ref g blend-constant g)
              (gfx-ref g blend-constant b) (gfx-ref g blend-constant a)
              (rsx-window-clip-contains r 12 8) (rsx-window-clip-contains r 2 2)
              (rsx-polygon-stipple-bit r 0 0) (rsx-polygon-stipple-bit r 1 0)
              (mem-read 8 (+ +io-base+ #xA100)) (mem-read 8 (+ +io-base+ #xA102)) (mem-read 8 (+ +io-base+ #xA104))
              (mem-read 32 (+ +io-base+ #xA20C))))))
