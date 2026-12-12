;; SPDX-License-Identifier: GPL-3.0-or-later
;; an error: an exit point no longer active
(setq *k* (block b (lambda () (return-from b 1))))
(funcall *k*)
