;;;; p3fngen.lisp - the PS3's PRX functions and LV2's system calls as src/sys/ps3/gen/funcs.lisp (was tools/p3fngen)
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Settings: dir (an RPCS3 checkout), version (its commit), modules (the .cpp files of
;;;; dir/rpcs3/Emu/Cell/Modules, apart by commas: ctil has no DIRECTORY, so cmake lists them). Facts only, no code
;;;; is taken (RPCS3 is GPL-2.0-only; docs/refs.md [RPCS3]): the names, from the modules' files,
;;;; - the modules by name (DECLARE(ppu_module_manager::var)("name", ...)),
;;;; - the functions each module registers (REG_FUNC(module, name), REG_FNID(module, "name", ...);
;;;;   REG_HIDDEN_FUNC(name) is RPCS3's own and left out, as the variables REG_VAR and REG_VNID are);
;;;; and from dir/rpcs3/Emu/Cell/lv2/lv2.cpp, g_ppu_syscall_table: the system calls by number, those with a name
;;;; (BIND_SYSC(name), NULL_FUNC(name)); null_func and uns_func are numbers with no call. The output is sorted, so
;;;; a run on the same tree gives the same file. UNVERIFIED: no RPCS3 tree was on the machine of the port.

(in-package :isagen)

(defun p3-word-char-p (c)
  (and c (let ((k (char-code c)))
           (or (and (>= k 97) (<= k 122)) (and (>= k 65) (<= k 90)) (and (>= k 48) (<= k 57)) (= k 95)))))

(defun p3-skip-space (text p)
  (loop while (and (< p (length text)) (scan-space-p (char text p))) do (incf p))
  p)

(defun p3-word (text p)
  "the end of the run of word characters at P (\\w+), or NIL for none"
  (let ((e p))
    (loop while (and (< e (length text)) (p3-word-char-p (char text e))) do (incf e))
    (and (> e p) e)))

(defun p3-char-at (text p c)
  (and (< p (length text)) (char= (char text p) c)))

(defun p3-quoted (text p)
  "the end of \"[^\"]+\" at P (past its closing quote), or NIL"
  (when (p3-char-at text p #\")
    (let ((q (position #\" text :start (1+ p))))
      (and q (> q (1+ p)) (1+ q)))))

(defun p3-each (text key fn)
  "FN on each start past KEY in TEXT, left to right: FN returns the end of its match, or NIL for none"
  (let ((at 0))
    (loop
      (let ((k (search key text :start2 at)))
        (unless k (return))
        (setq at (or (funcall fn (+ k (length key))) (1+ k)))))))

(defun p3-modules (dir files)
  "a hash table: module name -> list of function names, unsorted"
  (let ((texts (mapcar (lambda (f) (file-string (format nil "~A/rpcs3/Emu/Cell/Modules/~A" dir f))) files))
        (names (make-hash-table :test #'equal))
        (out (make-hash-table :test #'equal)))
    ;; DECLARE\(ppu_module_manager::(\w+)\)\s*\(\s*"([^"]+)"
    (dolist (text texts)
      (p3-each text "DECLARE(ppu_module_manager::"
               (lambda (p)
                 (let ((e (p3-word text p)))
                   (when (and e (p3-char-at text e #\)))
                     (let ((q (p3-skip-space text (1+ e))))
                       (when (p3-char-at text q #\()
                         (let* ((s (p3-skip-space text (1+ q))) (z (p3-quoted text s)))
                           (when z
                             (setf (gethash (subseq text p e) names) (subseq text (1+ s) (1- z)))
                             z)))))))))
    (flet ((add (var fn)
             (let ((mod (or (gethash var names) var)))
               (pushnew fn (gethash mod out) :test #'string=))))
      (dolist (text texts)
        ;; REG_FUNC\(\s*(\w+)\s*,\s*(\w+)\s*[,)]
        (p3-each text "REG_FUNC("
                 (lambda (p)
                   (let* ((a (p3-skip-space text p)) (ae (p3-word text a)))
                     (when ae
                       (let ((c (p3-skip-space text ae)))
                         (when (p3-char-at text c #\,)
                           (let* ((b (p3-skip-space text (1+ c))) (be (p3-word text b)))
                             (when be
                               (let ((d (p3-skip-space text be)))
                                 (when (or (p3-char-at text d #\,) (p3-char-at text d #\)))
                                   (add (subseq text a ae) (subseq text b be))
                                   (1+ d)))))))))))
        ;; REG_FNID\(\s*(\w+)\s*,\s*"([^"]+)"
        (p3-each text "REG_FNID("
                 (lambda (p)
                   (let* ((a (p3-skip-space text p)) (ae (p3-word text a)))
                     (when ae
                       (let ((c (p3-skip-space text ae)))
                         (when (p3-char-at text c #\,)
                           (let* ((b (p3-skip-space text (1+ c))) (z (p3-quoted text b)))
                             (when z
                               (add (subseq text a ae) (subseq text (1+ b) (1- z)))
                               z))))))))))
    out))

(defun p3-strip-comments (body)
  "BODY without each // to the end of its line"
  (with-output-to-string (o)
    (let ((p 0) (n (length body)))
      (loop
        (let ((k (search "//" body :start2 p)))
          (unless k (write-string (subseq body p) o) (return))
          (write-string (subseq body p k) o)
          (setq p (or (position #\Newline body :start k) n)))))))

(defun p3-syscalls (dir)
  "a list of (number . name) of g_ppu_syscall_table's named entries"
  (let* ((text (file-string (format nil "~A/rpcs3/Emu/Cell/lv2/lv2.cpp" dir)))
         (start (or (search "g_ppu_syscall_table" text) (die "lv2.cpp: no g_ppu_syscall_table")))
         (open (or (position #\{ text :start start) (die "lv2.cpp: no {")))
         (close (or (search (format nil "~%};") text :start2 start) (die "lv2.cpp: no };")))
         (body (p3-strip-comments (subseq text (1+ open) close)))
         (len (length body))
         (out nil) (n 0) (p 0))
    ;; BIND_SYSC\(\s*(\w+)\s*\)|NULL_FUNC\(\s*(\w+)\s*\)|\b(null_func|uns_func)\b
    (flet ((call (key)
             (let ((k (length key)))
               (when (and (<= (+ p k) len) (string= key body :start2 p :end2 (+ p k)))
                 (let* ((a (p3-skip-space body (+ p k))) (ae (p3-word body a)))
                   (when ae
                     (let ((c (p3-skip-space body ae)))
                       (when (p3-char-at body c #\))
                         (push (cons n (subseq body a ae)) out)
                         (1+ c))))))))
           (bare (key)
             (let ((k (length key)))
               (when (and (<= (+ p k) len) (string= key body :start2 p :end2 (+ p k))
                          (not (and (> p 0) (p3-word-char-p (char body (1- p)))))
                          (not (and (< (+ p k) len) (p3-word-char-p (char body (+ p k))))))
                 (+ p k)))))
      (loop while (< p len)
            do (let ((e (or (call "BIND_SYSC(") (call "NULL_FUNC(") (bare "null_func") (bare "uns_func"))))
                 (if e
                     (setq n (1+ n) p e)
                     (incf p)))))
    (unless (= n 1024) (die "g_ppu_syscall_table has ~D entries, not 1024" n))
    (nreverse out)))

(defun p3fngen ()
  (let* ((dir (need-setting "dir"))
         (version (need-setting "version"))
         (mods (p3-modules dir (split (need-setting "modules") ",")))
         (calls (p3-syscalls dir))
         (keys (sort (loop for k being the hash-keys of mods collect k) #'string<))
         (n (loop for k in keys sum (length (gethash k mods)))))
    (emit-line ";;;; funcs.lisp - the PS3's PRX functions by module and LV2's system calls, GENERATED by tools/isagen (p3fngen.lisp): do not edit.")
    (emit-line ";;;; SPDX-License-Identifier: GPL-3.0-or-later")
    (emit-line ";;;;")
    (emit ";;;; Facts only (names, numbers), no code: RPCS3 commit ~A~%" version)
    (emit-line ";;;; (rpcs3/Emu/Cell/Modules: REG_FUNC, REG_FNID; rpcs3/Emu/Cell/lv2/lv2.cpp: g_ppu_syscall_table),")
    (emit ";;;; GPL-2.0-only ([RPCS3] in docs/refs.md). ~D functions in ~D modules, ~D system calls.~%"
          n (length keys) (length calls))
    (emit-line ";;;; Not loaded by a build: the universe of the PS3's functions, for counting the HLE against. Made again with the target")
    (emit-line ";;;; ps3_funcs_gen (XSPE_REGEN).")
    (emit-line)
    (emit-line "(in-package :sys.ps3.lv2)")
    (emit-line)
    (dolist (mod keys)
      (emit "(defps3-module \"~A\"" mod)
      (dolist (name (sort (copy-list (gethash mod mods)) #'string<))
        (emit "~%  \"~A\"" name))
      (emit-line ")"))
    (emit-line)
    (emit "(defps3-syscalls")
    (dolist (c calls)
      (emit "~%  (~D \"~A\")" (car c) (cdr c)))
    (emit-line ")")))

(p3fngen)
