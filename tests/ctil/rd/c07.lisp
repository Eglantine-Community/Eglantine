;; SPDX-License-Identifier: GPL-3.0-or-later
;; feature expressions
#+ctil 1 #-ctil 2 #+(or a ctil) 3 #+(and ctil (not ctil)) 4 #+(not x) 5 (a #+x b c) #-ctil (1 2)
