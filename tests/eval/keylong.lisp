;; &key parameters whose names are longer than keyword_of's stack buffer
;; (tools/btil/src/eval.c): each keyword is the whole name, so two names that
;; differ only after byte 511 are two keys, not one truncated key
(defvar *stem* (make-string 600 :initial-element #\K))
(defun long-name (tail) (concatenate 'string *stem* tail))
(defvar *a* (intern (long-name "-A")))
(defvar *b* (intern (long-name "-B")))
(defvar *f* (eval `(lambda (&key ,*a* ,*b*) (list ,*a* ,*b*))))
(defun call-f (tail value)
  (funcall *f* (intern (long-name tail) "KEYWORD") value))
(format t "key -A: ~A~%" (call-f "-A" 1))
(format t "key -B: ~A~%" (call-f "-B" 2))
(dotimes (i 3) (format t "again -B: ~A~%" (call-f "-B" (+ i 3))))
(format t "keyword length: ~D~%"
        (length (symbol-name (intern (long-name "-B") "KEYWORD"))))
