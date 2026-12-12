;; The x86-64 tiles the build made once (tests/CMakeLists.txt, DEFINE-HOST-TILES) are the ones this
;; process makes, and making them leaves RND's global seed as it was. 1: make them, then load the file.
(in-package :isel)
(defvar *seed-before* *seed*)
(defvar *made-tiles* (x86-tiles))
(format t "making the tiles drew ~:[on~;nothing from~] RND's global seed~%" (eql *seed* *seed-before*))
(setq *x86-tiles* nil)
;; the gather tiles and their tables (x86vec.lisp's X86-GATHER-FACTS), made here
(defvar *made-gather* (x86-gather-facts *made-tiles*))
