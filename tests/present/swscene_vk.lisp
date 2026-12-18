;; swscene_vk.lisp - swscene.lisp's frame drawn by the Vulkan presenter offscreen, the frame as swscene.ppm: what
;; tests/present/swgpu.cmake compares with the software rasterizer's (on a device it names: lavapipe or NVIDIA)

(in-package :sys.ps3.present)

(define-entry main "main" ()
  (if (/= (present-open swscene:+scene-w+ swscene:+scene-h+ 2) 0)
      (progn (host-write-string "SKIP: no Vulkan device") (host-newline))
      (progn
        (host-write-string "commands ") (host-write-udec (swscene:scene-run)) (host-newline)
        (host-write-string "frames ") (host-write-udec (pr-frames *present*)) (host-newline)
        (host-write-string "draws ") (host-write-udec (pr-draws *present*))
        (host-write-string " skipped ") (host-write-udec (pr-skipped *present*)) (host-newline)
        (unless (= (host-vkp-dump "swscene.ppm") 0)
          (host-write-string "no dump") (host-newline))
        (present-close))))
