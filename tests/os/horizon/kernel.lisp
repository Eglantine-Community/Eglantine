;; the kernel's tests in the deterministic mode (kernprog.lisp): the five
;; parts of kern.s, part 4 with 50 increments a thread, part 5 the
;; scheduler's choices (the host mode has none: kernhost.lisp leaves it)
(in-package :os.horizon.kernel)

(ref-host-file-slurp (kern-nro-path))
(kern-part 1 0)
(kern-part 2 0)
(kern-part 3 0)
(kern-part 4 50)
(kern-part 5 0)
