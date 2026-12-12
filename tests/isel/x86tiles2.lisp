;; 2: the file loaded (it sets *x86-tiles*): the same tiles
(in-package :isel)
(format t "~D tiles made, ~D in the build's file: ~:[they differ~;the same~]~%"
        (length *made-tiles*) (length *x86-tiles*) (equal *made-tiles* *x86-tiles*))
(format t "flag pairs: ~D~%" (count-if (lambda (tl) (and (consp (getf tl :op)) (eq (first (getf tl :op)) :cc))) *x86-tiles*))
;; the gather tiles and their tables the file holds (*X86-GATHER-FACTS*, made once where the tiles are) are
;; the ones this process makes, for the file's own tiles, and the searches take them from there (the
;; count of gather tiles depends on the build CPU, as the count of tiles does: not printed)
(format t "gather tiles in the build's file: ~:[none~;some~], ~:[of other tiles~;of its tiles~], ~:[not those made here~;those made here~], ~:[not~;the ones~] the searches take~%"
        (cdr *x86-gather-facts*) (eq (car *x86-gather-facts*) *x86-tiles*)
        (equalp *made-gather* (cdr *x86-gather-facts*))
        (equal (mapcar #'first (x86-gather-tiles))
               (mapcar (lambda (e) (nth (first e) *x86-tiles*)) (cdr *x86-gather-facts*))))
