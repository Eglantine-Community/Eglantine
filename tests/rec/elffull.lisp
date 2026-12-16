;; An object src/rec/elfout.lisp cannot hold (elffull.cmake): .text given 16 bytes of room and written 40, then
;; 4000 more; .data and the string table within theirs. elf-write writes nothing and answers 0, and says so in one
;; line, with what .text needed and its room, however many bytes went past it; the program then ends with
;; status 2, as cbcaot does.
(in-package :elfout)

(defconstant +out+ #x100000)

(defconstant +names+ #x80000)

(define-entry main "main" ()
  ;; what it says goes to stderr
  (run:host-console-error 1)
  (elf-reset #x10000000 #x20000000 #x30000000 16 64 4096 +em-x86-64+)
  (dotimes (i 4040) (elf-text-byte #x90))
  (dotimes (i 8) (elf-data-byte i))
  (mem-write 8 +names+ #x66)                    ; the symbol's name, "f"
  (elf-symbol +names+ 1 +elf-text+ 0 4040 +elf-func+ 1)
  (let ((size (elf-write +out+ 65536)))
    (run:host-exit-status (if (= size 0) 2 0))
    (when (/= size 0)
      (lib::host-write-bytes +out+ size)))
  nil)
