;;;; appfold.lisp - a game's file found whatever the case of the name the game asks for.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The game's directory is the first argument: a folder the test's CMake makes, holding
;;;; Media/Modules/Il2cppUser.prx. APP-PATH of /app0/Media/Modules/Il2CppUser.prx (another case),
;;;; /app0/media/modules/IL2CPPUSER.PRX and /app0/Media/Modules/Missing.prx: the host path's tail
;;;; and whether the host opens it.

(in-package :os.orbis)

(defun t-fold (guest)
  (declare (type u32 guest))
  (let* ((top *stage-top*) (p (app-path guest)) (h (host-file-open p *app-path-len*)))
    (declare (type u32 p))
    (when (>= h 0) (host-file-close h))
    (say 0 "/app0" (text (wrap 32 (+ guest 5)) (cstr-len (wrap 32 (+ guest 5)) 200)) " -> " (text (wrap 32 (+ p *game-dir-len*)) (- *app-path-len* *game-dir-len*))
         " opens " (udec (if (>= h 0) 1 0)))
    (setq *stage-top* top)))

(define-entry main "main" ()
  (stage-reset)
  (let ((dir (stage-alloc 1024)) (g (stage-alloc 256)))
    (setq *game-dir* dir *game-dir-len* (wrap 32 (max 0 (host-arg 0 dir 1000))))
    (put-literal g "/app0/Media/Modules/Il2CppUser.prx") (mem-write 8 (+ g 34) 0)
    (t-fold g)
    (put-literal g "/app0/media/modules/IL2CPPUSER.PRX") (mem-write 8 (+ g 34) 0)
    (t-fold g)
    (put-literal g "/app0/Media/Modules/Missing.prx") (mem-write 8 (+ g 31) 0)
    (t-fold g))
  nil)
#-ctil (main)
