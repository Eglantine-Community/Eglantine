;;;; kapr.lisp - libkernel's APR path calls past ampr.lisp: a prefix, a result per path, a stat.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The PS5 kernel gives each file an APR reads an id (ampr.lisp keeps
;;;; the table and resolves one path: apr-resolve). These calls are the
;;;; rest of the family, as KytyPS5's src/libs/libAmpr.cpp has them
;;;; [KYTYPS5]:
;;;;
;;;;   ...WithPrefixToIds[AndFileSizes] (prefix, paths, count, *ids, [*sizes,] *error-index)
;;;;   ...ToIds[AndFileSizes]ForEach    (paths, count, *ids, [*sizes,] *results)
;;;;   ...WithPrefixToIds[AndFileSizes]ForEach (prefix, paths, count, *ids, [*sizes,] *results)
;;;;   sceKernelAprGetFileStat          (id, *stat)
;;;;
;;;; The prefix goes in front of each path as it is (no "/" is added).
;;;; Without a result array the walk stops at the first path that fails:
;;;; its index goes to *error-index, its id is #xFFFFFFFF, its size 0, and
;;;; the call fails with its error (-1 and errno). With a result array
;;;; each path gets its own result (0 or the kernel error), a failed one
;;;; the same #xFFFFFFFF id and 0 size, and the call returns the number
;;;; that resolved. A list of no paths, of more than 1024, or with no
;;;; array to fill is EINVAL. A whole path longer than 1023 bytes is
;;;; ENAMETOOLONG.

(in-package :os.orbis)                  ; the kernel's descriptors and errors (src/os/orbis/hle)

(defconstant +kapr-path-max+ 1024)

(defun kapr-each (prefix list count ids sizes err results)
  "resolve COUNT paths at LIST, each after the string PREFIX (none when 0), into IDS / SIZES; ERR the
   index of a failure, RESULTS a result per path -> 0, the count resolved (with RESULTS), or a kernel
   error"
  (declare (type u64 prefix list count ids sizes err results))
  (if (or (= list 0) (= count 0) (> count 1024) (and (= ids 0) (= sizes 0) (= results 0)))
      (kerr -22)
      (let* ((top *stage-top*) (buf (stage-alloc (+ +kapr-path-max+ 64)))
             (plen (if (= prefix 0) 0 (cstr-len (wrap 32 prefix) +kapr-path-max+)))
             (r 0) (good 0) (stop 0))
        (declare (type u64 r good stop plen))
        (if (>= plen +kapr-path-max+)
            (setq r (kerr -63))
            (progn
              (when (> plen 0) (guest-move (wrap 32 buf) (wrap 32 prefix) plen))
              (dotimes (i count)
                (when (= stop 0)
                  (let* ((p (mem-read 64 (+ list (* 8 i)) :le))
                         (n (if (= p 0) 0 (cstr-len (wrap 32 p) +kapr-path-max+)))
                         (id (cond ((= p 0) -14)                                   ; EFAULT
                                   ((>= (+ plen n) +kapr-path-max+) -63)           ; ENAMETOOLONG
                                   (t (guest-move (wrap 32 (+ buf plen)) (wrap 32 p) n)
                                      (mem-write 8 (+ buf plen n) 0)
                                      (apr-resolve buf)))))
                    (declare (type (signed-byte 64) id))
                    (when (/= results 0) (mem-write 32 (+ results (* 4 i)) (if (< id 0) (kerr id) 0) :le))
                    (if (< id 0)
                        (progn (when (/= ids 0) (mem-write 32 (+ ids (* 4 i)) #xFFFFFFFF :le))
                               (when (/= sizes 0) (mem-write 64 (+ sizes (* 8 i)) 0 :le))
                               (when (/= err 0) (mem-write 32 err i :le))
                               (when (= results 0) (setq r (kerr id) stop 1)))
                        (progn (when (/= ids 0) (mem-write 32 (+ ids (* 4 i)) id :le))
                               (when (/= sizes 0) (mem-write 64 (+ sizes (* 8 i)) *apr-size* :le))
                               (setq good (+ good 1)))))))
              (when (/= results 0) (setq r good))))
        (setq *stage-top* top)
        r)))

(defposix ("sceKernelAprResolveFilepathsWithPrefixToIds") (prefix list count ids err)
  (kapr-each prefix list count ids 0 err 0))
(defposix ("sceKernelAprResolveFilepathsWithPrefixToIdsAndFileSizes") (prefix list count ids sizes err)
  (kapr-each prefix list count ids sizes err 0))
(defposix ("sceKernelAprResolveFilepathsToIdsForEach") (list count ids results)
  (kapr-each 0 list count ids 0 0 results))
(defposix ("sceKernelAprResolveFilepathsToIdsAndFileSizesForEach") (list count ids sizes results)
  (kapr-each 0 list count ids sizes 0 results))
(defposix ("sceKernelAprResolveFilepathsWithPrefixToIdsForEach") (prefix list count ids results)
  (kapr-each prefix list count ids 0 0 results))
(defposix ("sceKernelAprResolveFilepathsWithPrefixToIdsAndFileSizesForEach")
    (prefix list count ids sizes results)
  (kapr-each prefix list count ids sizes 0 results))

;; (id *stat): the stat of the file with id ID; no stat buffer is EINVAL, an id never given out ENOENT
(defposix ("sceKernelAprGetFileStat") (id st)
  (cond ((= st 0) (kerr -22))
        ((or (= id 0) (> id *apr-count*)) (kerr -2))
        (t (let* ((top *stage-top*) (p (stage-alloc (+ +apr-path-max+ 1))))
             (apr-path-to (wrap 32 id) p)
             (let ((r (path-stat p st)))
               (setq *stage-top* top)
               r)))))
