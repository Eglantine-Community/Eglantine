;; HOST-WMEM-ZERO of a range past the end of the wide space, lowered to C on the unix resolute (lower_horizon_wzpast):
;; the program stops with a trap that names the size and the address, before an mmap with MAP_FIXED maps over host
;; memory that is not the space's. Only lowered: the reference has no space to leave.
(in-package :os.horizon)

(define-entry main "main" ()
  (host-wmem-reserve 39)
  (host-write-string "before the zeroing")
  (host-newline)
  (host-wmem-zero #x7FFFFFF000 #x2000)
  (host-write-string "after the zeroing")
  (host-newline))
