;;;; onidgen.lisp - the Orbis libraries' functions by NID as src/sys/orbis/gen/nids.lisp (was tools/onidgen)
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Settings: anyps5 (an AnyPS5 checkout), anyps5-version (its commit), anyps5-files (the files under
;;;; anyps5/core/libs/prx, relative to it, apart by commas), kyty (a KytyPS5 checkout), kyty-version (its commit),
;;;; kyty-files (the files under kyty/src/libs, relative to it, apart by commas). ctil has no DIRECTORY, so cmake
;;;; lists the files (file(GLOB_RECURSE ... RELATIVE)); this file puts them in the order of a walk of the tree,
;;;; each directory's files (sorted) before its directories (sorted).
;;;;
;;;; Facts only, no code is taken (both projects are GPL-2.0-only; docs/refs.md [ANYPS5], [KYTYPS5]):
;;;; - AnyPS5's core/libs/prx/<library>/: the functions each library declares in its include/ headers, by name. A
;;;;   name AnyPS5 writes as <Prefix>Unknown_<nid>_nid_no_patch or <Prefix>Inventory_<nid>_nid_no_patch is a
;;;;   function known by its NID only (_plus_ is '+', _minus_ '-'); another *_nid_no_patch name is AnyPS5's own
;;;;   helper, not an export, and is left out. A name AnyPS5 writes as NAME_nid_postfix (an export whose name its
;;;;   C++ cannot take as is) is NAME: KytyPS5's NIDs match NAME's, never the whole.
;;;; - KytyPS5's src/libs: LIB_NAME("Library", "Module") and the NIDs of its LIB_FUNC("nid", Function) lines. A NID
;;;;   that AnyPS5's names give already is one function; another is added to the library LIB_NAME names
;;;;   (libSce<Library>, or <Library> when it starts with "lib"), with its function's name when that name's NID is
;;;;   the NID (the name is then the export's own), else with no name.
;;;; A NID is SHA-1(name ++ salt)'s first 8 bytes, little-endian, in the base-64 alphabet of src/sys/orbis/nid.lisp
;;;; ([SHADPS4]). The output is sorted, so a run on the same trees gives the same file. UNVERIFIED: no AnyPS5 or
;;;; KytyPS5 tree was on the machine of the port; trees made from the committed file gave the bytes of
;;;; tools/onidgen/onidgen.py.

(in-package :isagen)

;;; ---- SHA-1 (FIPS 180-4) over a vector of bytes

(defun onid-rol (x n)
  (logand #xFFFFFFFF (logior (ash x n) (ash x (- n 32)))))

(defun onid-sha1 (bytes)
  "the 20 bytes of SHA-1 of BYTES (a list of integers 0..255)"
  (let* ((len (length bytes))
         (pad (append bytes (list #x80)
                      (make-list (mod (- 56 (mod (1+ len) 64)) 64) :initial-element 0)
                      (loop for i from 7 downto 0 collect (ldb (byte 8 (* 8 i)) (* 8 len)))))
         (msg (coerce pad 'vector))
         (h0 #x67452301) (h1 #xEFCDAB89) (h2 #x98BADCFE) (h3 #x10325476) (h4 #xC3D2E1F0)
         (w (make-array 80 :initial-element 0)))
    (loop for chunk from 0 below (length msg) by 64
          do (dotimes (i 16)
               (setf (aref w i) (logior (ash (aref msg (+ chunk (* 4 i))) 24) (ash (aref msg (+ chunk (* 4 i) 1)) 16)
                                        (ash (aref msg (+ chunk (* 4 i) 2)) 8) (aref msg (+ chunk (* 4 i) 3)))))
             (loop for i from 16 below 80
                   do (setf (aref w i) (onid-rol (logxor (aref w (- i 3)) (aref w (- i 8)) (aref w (- i 14))
                                                         (aref w (- i 16)))
                                                 1)))
             (let ((a h0) (b h1) (c h2) (d h3) (e h4))
               (dotimes (i 80)
                 (multiple-value-bind (f k)
                     (cond ((< i 20) (values (logior (logand b c) (logand (logxor b #xFFFFFFFF) d)) #x5A827999))
                           ((< i 40) (values (logxor b c d) #x6ED9EBA1))
                           ((< i 60) (values (logior (logand b c) (logand b d) (logand c d)) #x8F1BBCDC))
                           (t (values (logxor b c d) #xCA62C1D6)))
                   (let ((tmp (logand #xFFFFFFFF (+ (onid-rol a 5) f e k (aref w i)))))
                     (setq e d d c c (onid-rol b 30) b a a tmp))))
               (setq h0 (logand #xFFFFFFFF (+ h0 a)) h1 (logand #xFFFFFFFF (+ h1 b)) h2 (logand #xFFFFFFFF (+ h2 c))
                     h3 (logand #xFFFFFFFF (+ h3 d)) h4 (logand #xFFFFFFFF (+ h4 e)))))
    (loop for h in (list h0 h1 h2 h3 h4) nconc (loop for i from 3 downto 0 collect (ldb (byte 8 (* 8 i)) h)))))

(defparameter *onid-salt* '(#x51 #x8D #x64 #xA6 #x35 #xDE #xD8 #xC1 #xE6 #xB0 #x39 #xB1 #xC3 #xE5 #x52 #x30))
(defparameter *onid-alphabet* "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+-")

(defun onid-nid (name)
  "the eleven characters of NAME's NID"
  (let* ((d (onid-sha1 (append (map 'list #'char-code name) *onid-salt*)))
         (v (loop for i from 0 below 8 sum (ash (nth i d) (* 8 i)))))
    (let ((out (make-string 11)))
      (dotimes (i 10)
        (setf (char out i) (char *onid-alphabet* (ldb (byte 6 (- 58 (* 6 i))) v))))
      (setf (char out 10) (char *onid-alphabet* (* 4 (logand v 15))))
      out)))

;;; ---- the trees

(defun onid-walk-before-p (a b)
  "path A (a list of its parts) comes before B in a walk: each directory's files (sorted), then its directories"
  (loop
    (cond ((null a) (return nil))
          ((null b) (return nil))
          ((string= (first a) (first b)) (setq a (rest a) b (rest b)))
          (t (let ((afile (null (rest a))) (bfile (null (rest b))))
               (return (cond ((and afile (not bfile)) t)
                             ((and bfile (not afile)) nil)
                             (t (string< (first a) (first b))))))))))

(defun onid-walk (files)
  "FILES (a comma list of relative paths) as lists of their parts, in the order of a walk"
  (sort (mapcar (lambda (f) (split f "/")) (split files ",")) #'onid-walk-before-p))

(defun onid-suffixp (suffix s)
  (let ((n (length s)) (k (length suffix)))
    (and (>= n k) (string= suffix s :start2 (- n k)))))

(defun onid-ident-start-p (c)
  (and (onid-ident-p c) (not (digit-char-p c))))

(defun onid-ident-p (c)
  (let ((k (char-code c)))
    (or (and (>= k 97) (<= k 122)) (and (>= k 65) (<= k 90)) (and (>= k 48) (<= k 57)) (= k 95))))

(defun onid-run (text p test)
  (loop while (and (< p (length text)) (funcall test (char text p))) do (incf p))
  p)

(defun onid-replace (s from to)
  (with-output-to-string (o)
    (let ((p 0))
      (loop
        (let ((k (search from s :start2 p)))
          (unless k (write-string (subseq s p) o) (return))
          (write-string (subseq s p k) o)
          (write-string to o)
          (setq p (+ k (length from))))))))

(defun onid-set (libs lib code name &key keep)
  "LIBS' LIB's CODE as NAME (NIL for none); with KEEP, only when CODE has no entry yet"
  (let ((funcs (or (gethash lib libs) (setf (gethash lib libs) (make-hash-table :test #'equal)))))
    (unless (and keep (nth-value 1 (gethash code funcs)))
      (setf (gethash code funcs) name))))

(defun onid-anyps5 (top files)
  "a hash table: library -> (hash table: nid -> name or NIL)"
  (let ((out (make-hash-table :test #'equal)))
    (dolist (parts (onid-walk files) out)
      (let ((n (length parts)))
        (when (and (>= n 2) (string= (nth (- n 2) parts) "include")
                   (or (onid-suffixp ".hpp" (car (last parts))) (onid-suffixp ".h" (car (last parts)))))
          (let ((text (file-string (format nil "~A/core/libs/prx/~{~A~^/~}" top parts)))
                (lib (first parts)) (at 0))
            ;; APS5_VABI\s+([A-Za-z_][A-Za-z0-9_]*)\s*\(
            (loop
              (let ((k (search "APS5_VABI" text :start2 at)))
                (unless k (return))
                (setq at (1+ k))
                (let* ((s (+ k 9)) (a (onid-run text s #'scan-space-p)))
                  (when (and (> a s) (< a (length text)) (onid-ident-start-p (char text a)))
                    (let* ((e (onid-run text a #'onid-ident-p)) (p (onid-run text e #'scan-space-p)))
                      (when (and (< p (length text)) (char= (char text p) #\())
                        (setq at (1+ p))
                        (onid-decl out lib (subseq text a e))))))))))))))

(defun onid-decl (out lib name)
  (if (onid-suffixp "_nid_no_patch" name)
      ;; ^[A-Za-z0-9]*(?:Unknown|Inventory)_(.+)_nid_no_patch$
      (let* ((u (position #\_ name))
             (end (- (length name) 13))
             (head (subseq name 0 u))
             (body (if (< u end) (subseq name (1+ u) end) "")))
        (when (and (or (onid-suffixp "Unknown" head) (onid-suffixp "Inventory" head)) (plusp (length body)))
          (let ((code (onid-replace (onid-replace body "_plus_" "+") "_minus_" "-")))
            (when (and (= (length code) 11) (every (lambda (c) (find c *onid-alphabet*)) code))
              (onid-set out lib code nil :keep t)))))
      (let ((name (if (onid-suffixp "_nid_postfix" name) (subseq name 0 (- (length name) 12)) name)))
        (onid-set out lib (onid-nid name) name))))

(defun onid-last-part (fn)
  "FN's last part between \"::\", as Python's split('::')[-1] gives it (ctil's SEARCH has no :FROM-END)"
  (let ((p 0))
    (loop
      (let ((k (search "::" fn :start2 p)))
        (unless k (return (subseq fn p)))
        (setq p (+ k 2))))))

(defun onid-quoted (text p)
  "\"[^\"]+\" at P: (start end) of its body, or NIL"
  (when (and (< p (length text)) (char= (char text p) #\"))
    (let ((q (position #\" text :start (1+ p))))
      (and q (> q (1+ p)) (list (1+ p) q)))))

(defun onid-kyty (top files)
  "a list of (library nid name-or-NIL) from KytyPS5's src/libs, in file order"
  (let ((out nil))
    (dolist (parts (onid-walk files) (nreverse out))
      (when (onid-suffixp ".cpp" (car (last parts)))
        (let ((text (file-string (format nil "~A/src/libs/~{~A~^/~}" top parts)))
              (lib nil) (at 0))
          (flet ((sp (p) (onid-run text p #'scan-space-p))
                 (ch (p c) (and (< p (length text)) (char= (char text p) c))))
            (loop
              (let ((k (search "LIB_" text :start2 at)))
                (unless k (return))
                (setq at (1+ k))
                (cond
                  ;; LIB_NAME\(\s*"([^"]+)"\s*,\s*"([^"]+)"\s*\)
                  ((and (<= (+ k 9) (length text)) (string= "LIB_NAME(" text :start2 k :end2 (+ k 9)))
                   (let* ((q1 (onid-quoted text (sp (+ k 9))))
                          (c (and q1 (sp (1+ (second q1)))))
                          (q2 (and (ch c #\,) (onid-quoted text (sp (1+ c)))))
                          (z (and q2 (sp (1+ (second q2))))))
                     (when (and z (ch z #\)))
                       (setq at (1+ z))
                       (let ((name (first (split (subseq text (first q1) (second q1)) "." :keep-empty t))))
                         (setq lib (if (prefixp "lib" name) name (format nil "libSce~A" name)))))))
                  ;; LIB_FUNC\(\s*"([A-Za-z0-9+-]{11})"\s*,\s*([A-Za-z_][A-Za-z0-9_:]*)\s*\)
                  ((and (<= (+ k 9) (length text)) (string= "LIB_FUNC(" text :start2 k :end2 (+ k 9)))
                   (let* ((q1 (onid-quoted text (sp (+ k 9))))
                          (code (and q1 (subseq text (first q1) (second q1))))
                          (ok (and code (= (length code) 11)
                                   (every (lambda (c) (or (onid-ident-p c) (find c "+-"))) code)
                                   (notany (lambda (c) (char= c #\_)) code)))
                          (c (and ok (sp (1+ (second q1)))))
                          (a (and (ch c #\,) (sp (1+ c))))
                          (e (and a (< a (length text)) (onid-ident-start-p (char text a))
                                  (onid-run text a (lambda (x) (or (onid-ident-p x) (char= x #\:))))))
                          (z (and e (sp e))))
                     (when (and z (ch z #\)))
                       (setq at (1+ z))
                       (when lib
                         (let* ((fn (subseq text a e))
                                (fn (onid-last-part fn)))
                           (push (list lib code (if (string= (onid-nid fn) code) fn nil)) out)))))))))))))))

(defun onid-merge (a k)
  (let ((known (make-hash-table :test #'equal))
        (lower (make-hash-table :test #'equal)))
    (maphash (lambda (lib funcs)
               (setf (gethash (string-downcase lib) lower) lib)
               (maphash (lambda (c v) (declare (ignore v)) (setf (gethash c known) t)) funcs))
             a)
    (dolist (e k a)
      (destructuring-bind (lib code name) e
        (unless (gethash code known)
          (let* ((lib (or (gethash (string-downcase lib) lower) lib))
                 (funcs (or (gethash lib a) (setf (gethash lib a) (make-hash-table :test #'equal)))))
            (when (null (gethash code funcs))
              (setf (gethash code funcs) name))
            (setf (gethash code known) t)))))))

(defun onid-lisp-string (s)
  (format nil "\"~A\"" (onid-replace (onid-replace s "\\" "\\\\") "\"" "\\\"")))

(defun onid-entry< (x y)
  "(code . name): the named first, by name, then by code"
  (let ((nx (cdr x)) (ny (cdr y)))
    (cond ((and nx (not ny)) t)
          ((and ny (not nx)) nil)
          ((and nx (string/= nx ny)) (string< nx ny))
          (t (string< (car x) (car y))))))

(defun onidgen ()
  (let* ((libs (onid-merge (onid-anyps5 (need-setting "anyps5") (need-setting "anyps5-files"))
                           (onid-kyty (need-setting "kyty") (need-setting "kyty-files"))))
         (names (sort (loop for k being the hash-keys of libs collect k) #'string<))
         (n (loop for l in names sum (hash-table-count (gethash l libs)))))
    (emit-line ";;;; nids.lisp - the Orbis libraries' functions by NID (PS4, PS5), GENERATED by tools/isagen (onidgen.lisp): do not edit.")
    (emit-line ";;;; SPDX-License-Identifier: GPL-3.0-or-later")
    (emit-line ";;;;")
    (emit ";;;; Facts only (names, NIDs, library names), no code: AnyPS5 commit ~A~%" (need-setting "anyps5-version"))
    (emit ";;;; (core/libs/prx: each library's declared functions) and KytyPS5 commit ~A (src/libs:~%"
          (need-setting "kyty-version"))
    (emit ";;;; LIB_NAME and LIB_FUNC), both GPL-2.0-only ([ANYPS5], [KYTYPS5] in docs/refs.md). ~D functions~%" n)
    (emit ";;;; in ~D libraries; a NID with nil has no known name. Not loaded by a build: the universe of the~%"
          (length names))
    (emit-line ";;;; Orbis functions, for counting the HLE against. Made again with the target orbis_nid_gen (XSPE_REGEN).")
    (emit-line)
    (emit-line "(in-package :sys.orbis)")
    (emit-line)
    (loop for lib in names for first = t then nil
          do (unless first (emit-line))
             (emit "(deforbis-library ~A" (onid-lisp-string lib))
      (let ((entries nil))
        (maphash (lambda (c v) (push (cons c v) entries)) (gethash lib libs))
        (dolist (e (sort entries #'onid-entry<))
          (emit "~%  (~A ~A)" (onid-lisp-string (car e)) (if (cdr e) (onid-lisp-string (cdr e)) "nil"))))
             (emit-line ")"))))

(onidgen)
