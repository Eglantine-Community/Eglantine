;; An object src/rec/elfout.lisp writes, linked by the system's linker with a C driver (tests/rec/elfdrv.c,
;; elfout.cmake): a function that returns 42; one that calls the host's host_add(40, 2) through a PLT32
;; relocation; one that returns the address of an object of .data through an absolute (64) relocation; a
;; local function among the globals; 64 bytes of .bss. The object goes to stdout, byte for byte.
(in-package :elfout)

(defconstant +out+ #x100000)

(defconstant +names+ #x80000)

;; (sym "name" section value size kind global): the name's bytes at +names+, then elf-symbol of them
(defmacro sym (name &rest args)
  `(progn ,@(loop for c across name for i from 0 collect `(mem-write 8 (+ +names+ ,i) ,(char-code c)))
          (elf-symbol +names+ ,(length name) ,@args)))

(defmacro bytes (&rest bs)
  `(progn ,@(mapcar (lambda (b) `(elf-text-byte ,b)) bs) nil))

(define-entry main "main" ()
  (elf-reset #x10000000 #x20000000 #x30000000 #x10000000 #x10000000 #x10000000 +em-x86-64+)
  ;; aot_answer: mov eax, 42; ret
  (bytes #xB8 42 0 0 0 #xC3)
  (loop while (< *elf-ntext* 16) do (elf-text-byte #xCC))
  ;; aot_local: ret (a local symbol between the globals)
  (bytes #xC3)
  (loop while (< *elf-ntext* 32) do (elf-text-byte #xCC))
  ;; aot_call: sub rsp, 8; mov edi, 40; mov esi, 2; call host_add; add rsp, 8; ret
  (bytes #x48 #x83 #xEC #x08 #xBF 40 0 0 0 #xBE 2 0 0 0 #xE8 0 0 0 0 #x48 #x83 #xC4 #x08 #xC3)
  (loop while (< *elf-ntext* 64) do (elf-text-byte #xCC))
  ;; aot_ptr: mov rax, imm64 (aot_value); ret
  (bytes #x48 #xB8 0 0 0 0 0 0 0 0 #xC3)
  (dotimes (i 8) (elf-data-byte (ldb (byte 8 (* 8 i)) #x1122334455667788)))
  (let ((host (sym "host_add" +elf-undef+ 0 0 +elf-func+ 1))
        (value (progn
                 (sym "aot_answer" +elf-text+ 0 6 +elf-func+ 1)
                 (sym "aot_local" +elf-text+ 16 1 +elf-func+ 0)
                 (sym "aot_call" +elf-text+ 32 24 +elf-func+ 1)
                 (sym "aot_ptr" +elf-text+ 64 11 +elf-func+ 1)
                 (sym "aot_value" +elf-data+ 0 8 +elf-object+ 1))))
    (sym "aot_zero" +elf-bss+ (elf-bss 64 16) 64 +elf-object+ 1)
    (elf-reloc +elf-text+ 47 host +r-x86-64-plt32+ (ldb (byte 64 0) -4))
    (elf-reloc +elf-text+ 66 value +r-x86-64-64+ 0))
  (lib::host-write-bytes +out+ (elf-write +out+ #x100000))
  nil)
