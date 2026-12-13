;; The heap a program sets, and the line the end of a run gives it
;; (src/os/horizon/kernel/vmem.lisp, VM-SAY-HEAP): an SDK program sets its
;; heap to nearly all that GetInfo tells it as it starts, so the line must
;; give the heap apart from the total it was told. This boot sets 64 MiB and
;; prints the line; a second boot sets no heap and prints nothing. A third
;; sets the heap as an SDK program does, in steps of 2 MiB up to what a module
;; of 512 KiB leaves, and the line gives the 512 KiB left, not 0 MiB. (A run
;; that ends at the kit's limit: kit_nx_heap, heap.s.)
(in-package :os.horizon.ipc)

(boot)
(defparameter *rc* (os.horizon.kernel:vm-heap-set (* 64 1024 1024)))
(check "a heap of 64 MiB from the heap region's base" *rc* 0)
(os.horizon.kernel:vm-say-heap)

(boot)
(os.horizon.kernel:vm-say-heap)

(boot)
(setq os.horizon.kernel::*vm-code* #x80000)           ; a module of 512 KiB in the account
(defparameter *rc-sdk* (os.horizon.kernel:vm-heap-set (* 3284 1024 1024)))
(check "a heap of 3284 MiB beside 512 KiB of code, of 3285 MiB" *rc-sdk* 0)
(os.horizon.kernel:vm-say-heap)
