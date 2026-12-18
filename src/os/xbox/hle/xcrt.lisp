;;;; xcrt.lisp - the C runtime's files: fopen, _wfopen, _open, fread, _read, _stat64, remove on the title's drive (ucrtbase.dll).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The same paths as xfile.lisp (the title's drive G:, read only), so a name means one file to the kernel32 and the CRT.
;;;; A FILE* and a file descriptor are the handle table's values (xfile.lisp): a FILE* is the handle, a descriptor is
;;;; its slot + 3 (the CRT's first free number is 3). A mode or flag that writes, creates or truncates is refused with
;;;; the file layer's refusal (reason 0); errno is not kept in the TLS (ours: the functions return the CRT's codes).
;;;;
;;;; Ours, not in the generated table (tools/xgdkgen reads Blackwall's exports, which do not name these): fclose, _read
;;;; and _close, the CRT's own names, so that a title can close what it opens.
;;;;
;;;; The stat layouts are MSVC's sys/stat.h as remembered *(unverified: no header was read)*: struct _stat64i32 is 36
;;;; bytes (st_size a 32-bit long at 20H), struct __stat64 is 56 bytes (st_size an __int64 at 18H, the times 64-bit
;;;; at 20H, 28H and 30H). A folder's st_mode is S_IFDIR | 0444, a file's S_IFREG | 0444 (read only).

(in-package :os.xbox)

(defconstant +errno-enoent+ 2)
(defconstant +errno-eacces+ 13)
(defconstant +errno-einval+ 22)
(defconstant +xf-fd-base+ 3)

(defun xf-last-error ()
  "the calling thread's last error (xf-set-error's), read back"
  (let ((teb (isa.x86:x86-gsbase *cpu*)))
    (if (= teb 0) 0 (mem-read 32 (+ teb #x68) :le))))

(defun xf-errno (win)
  "the CRT's errno for the Win32 error WIN"
  (declare (type u32 win))
  (case win (5 +errno-eacces+) (t +errno-enoent+)))

(defun xf-read-at (s buf n)
  "N bytes of the file in slot S at its position to BUF, the position moved past them -> the bytes read, or -1"
  (declare (type (signed-byte 32) s) (type u64 buf) (type u32 n))
  (let* ((at (aref *xf-slot-pos* s))
         (size (host-file-size (aref *xf-hfd* s)))
         (got (cond ((< size 0) -1)
                    ((>= at size) 0)
                    (t (host-file-read (aref *xf-hfd* s) at buf (min n (- size at)))))))
    (declare (type u64 at) (type s64 size got))
    (when (> got 0) (setf (aref *xf-slot-pos* s) (+ at got)))
    got))

;;; ---- opening -------------------------------------------------------------------------------

(defun crt-fopen (path wide mode wide-mode)
  "fopen's work: the file at PATH with MODE (both wide when WIDE/WIDE-MODE) -> a FILE* (the handle), or 0"
  (declare (type u64 path mode) (type u32 wide wide-mode))
  (let ((m0 (if (= wide-mode 1) (mem-read 16 mode :le) (mem-read 8 mode :le)))
        (m1 (if (= wide-mode 1) (mem-read 16 (+ mode 2) :le) (mem-read 8 (+ mode 1) :le)))
        (m2 (if (= wide-mode 1) (mem-read 16 (+ mode 4) :le) (mem-read 8 (+ mode 2) :le))))
    (declare (type u32 m0 m1 m2))
    (if (and (= m0 114) (/= m1 43) (/= m2 43) (/= m1 119) (/= m1 97))
        (let ((h (xf-open path wide #x80000000 3)))
          (declare (type u64 h))
          (if (= h +xf-invalid+) 0 h))
        (progn (xf-refuse 0 "a CRT open for writing (w, a or +) on the title's read-only drive")
               (xf-set-error +we-access-denied+)
               0))))

(defxhle "ucrtbase.dll" "_wfopen" :ret :u64
  :args ((path :addr) (mode :addr))
  (crt-fopen path 1 mode 1))

(defxhle "ucrtbase.dll" "fopen" :ret :u64
  :args ((path :addr) (mode :addr))
  (crt-fopen path 0 mode 0))

(defxhle "ucrtbase.dll" "_wfopen_s" :ret :i32
  :args ((out :addr) (path :addr) (mode :addr))
  (if (= out 0)
      +errno-einval+
      (let ((f (crt-fopen path 1 mode 1)))
        (declare (type u64 f))
        (mem-write 64 out f :le)
        (if (= f 0) (xf-errno (xf-last-error)) 0))))

(defxhle "ucrtbase.dll" "fopen_s" :ret :i32
  :args ((out :addr) (path :addr) (mode :addr))
  (if (= out 0)
      +errno-einval+
      (let ((f (crt-fopen path 0 mode 0)))
        (declare (type u64 f))
        (mem-write 64 out f :le)
        (if (= f 0) (xf-errno (xf-last-error)) 0))))

(defxhle "ucrtbase.dll" "fread" :ret :usize
  :args ((buffer :addr) (size :usize) (count :usize) (file :u64))
  (let ((s (xf-slot-of file 1)))
    (declare (type (signed-byte 32) s))
    (if (or (< s 0) (= size 0) (= count 0))
        0
        (let* ((want (min (* size count) #xFFFFFFFF))
               (got (xf-read-at s buffer (wrap 32 want))))
          (declare (type s64 got))
          (if (< got 0) 0 (floor got size))))))

(defxhle "ucrtbase.dll" "fclose" :ret :i32
  :args ((file :u64))
  (if (= (xfile-close-handle file) 1) 0 -1))

(defun crt-open-fd (path wide oflag)
  "_open's work -> a descriptor (the slot + 3), or -1"
  (declare (type u64 path) (type u32 wide oflag))
  (let* ((access (if (= (logand oflag 3) 0) #x80000000 #x40000000))
         (disp (cond ((logtest oflag #x200) 2) ((logtest oflag #x100) 4) (t 3)))
         (h (xf-open path wide access disp)))
    (declare (type u64 h))
    (if (= h +xf-invalid+)
        -1
        (+ (xf-slot h) +xf-fd-base+))))

(defun crt-fd-slot (fd)
  "the slot of a descriptor of a live file, -1 when it is not one"
  (declare (type s32 fd))
  (let ((s (- fd +xf-fd-base+)))
    (declare (type (signed-byte 32) s))
    (if (and (>= s 0) (< s +xf-max+) (= (aref *xf-kind-slot* s) 1)) s -1)))

(defxhle "ucrtbase.dll" "_open" :ret :i32
  :args ((path :addr) (oflag :i32))
  (crt-open-fd path 0 oflag))

(defxhle "ucrtbase.dll" "_wopen" :ret :i32
  :args ((path :addr) (oflag :i32))
  (crt-open-fd path 1 oflag))

(defxhle "ucrtbase.dll" "_read" :ret :i32
  :args ((fd :i32) (buffer :addr) (count :u32))
  (let ((s (crt-fd-slot fd)))
    (declare (type (signed-byte 32) s))
    (if (< s 0)
        -1
        (let ((got (xf-read-at s buffer count)))
          (declare (type s64 got))
          (if (< got 0) -1 got)))))

(defxhle "ucrtbase.dll" "_close" :ret :i32
  :args ((fd :i32))
  (let ((s (crt-fd-slot fd)))
    (declare (type (signed-byte 32) s))
    (if (< s 0)
        -1
        (progn (xfile-close-handle (xf-handle s)) 0))))

;;; ---- stat and remove -----------------------------------------------------------------------

(defun crt-stat (path wide out wide-layout)
  "the stat of the file or folder at PATH into OUT (the 36-byte _stat64i32 or the 56-byte __stat64) -> 0, or -1"
  (declare (type u64 path out) (type u32 wide wide-layout))
  (let ((e (xf-map path wide)))
    (declare (type u32 e))
    (if (/= e 0)
        (progn (xf-set-error e) -1)
        (let ((w (xf-walk *xf-vpn* *xf-vpn*)))
          (declare (type u32 w))
          (if (/= w 0)
              (progn (xf-set-error w) -1)
              (let ((mode (if (= *xf-kind* 2) #x4124 #x8124)))
                (declare (type u32 mode))
                (dotimes (i (if (= wide-layout 1) 56 36)) (mem-write 8 (+ out i) 0 :le))
                (mem-write 16 (+ out 6) mode :le)
                (mem-write 16 (+ out 8) 1 :le)
                (if (= wide-layout 1)
                    (mem-write 64 (+ out 24) *xf-size* :le)
                    (mem-write 32 (+ out 20) *xf-size* :le))
                0))))))

(defxhle "ucrtbase.dll" "_stat64i32" :ret :i32
  :args ((path :addr) (out :addr))
  (crt-stat path 0 out 0))

(defxhle "ucrtbase.dll" "_wstat64" :ret :i32
  :args ((path :addr) (out :addr))
  (crt-stat path 1 out 1))

(defxhle "ucrtbase.dll" "remove" :ret :i32
  :args ((path :addr))
  (let ((e (xf-map path 0)))
    (declare (type u32 e))
    (if (/= e 0)
        -1
        (let ((w (xf-walk *xf-vpn* *xf-vpn*)))
          (declare (type u32 w))
          (cond ((/= w 0) -1)
                (t (xf-refuse 0 "a remove on the title's read-only drive")
                   -1))))))
