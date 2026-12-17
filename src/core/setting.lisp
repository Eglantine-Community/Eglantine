;;;; setting.lisp - the platform's settings, options of every binary: the command line's interface and its parse.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; A setting is declared once, by the subsystem whose resolute reads it (define-host-setting, host.lisp), with the
;;;; option that sets it. Every binary takes the options of the settings its loaded subsystems declare
;;;; (active-host-settings, model.lisp): the entry "main" (define-entry, host.lisp) hands each one the command line
;;;; gives to the platform (host-arg-setting), which keeps it for its resolutes
;;;; (tools/ctil/resolute/common/setting.h), before its body runs. The other arguments are the program's own. A
;;;; binary that parses its whole command line itself (define-machine-options, src/run/machine.lisp) takes the
;;;; settings' options in that parse instead (*OWN-COMMAND-LINE*).
;;;;
;;;; The references keep everything in memory: *REF-HOST-ARGS* is the command line, *REF-HOST-SETTINGS* the
;;;; settings.

(in-package :core)

(defvar *ref-host-args* nil "Reference only: the command line, a list of strings")
(defvar *ref-host-settings* (make-hash-table :test 'equal) "Reference only: setting name -> string")
(defvar *ref-exit-status* 0 "Reference only: the status the binary exits with")
(defvar *ref-console-error* 0 "Reference only: 1 while the console text is an error's")

;; the platform's file system root, under which the guest's files are: every platform's (the host file interfaces of
;; src/lib and the machines' file systems read below it)
(define-host-setting "FS_ROOT" "DIR"
  "the platform's file system root, where the guest's files are (default ./kit-fs; a machine's run with --deterministic: a fresh, empty one, removed at exit)")

;; byte K of command-line argument I (0 = the first after the program name)
;; -> 0..255, -1 past its end, -2 when there is no argument I
(defhost host-arg-byte ((i u32) (k u32)) s32
  (let ((a (nth i *ref-host-args*)))
    (cond ((null a) -2)
          ((>= k (length a)) -1)
          (t (char-code (char a k))))))

;; the platform setting NAME becomes command-line argument I -> 0, or -1 when there is no argument I
(defhost host-arg-setting ((name string) (i u32)) s32
  (let ((a (nth i *ref-host-args*)))
    (if (null a)
        -1
        (progn (setf (gethash name *ref-host-settings*) a) 0))))

;; 1 when the platform setting NAME has a value (an option gave it, or the run set it), 0 when it has none or an
;; empty one
(defhost host-setting-given ((name string)) u8
  (let ((a (gethash name *ref-host-settings*)))
    (if (and a (> (length a) 0)) 1 0)))

;; the platform setting NAME becomes a fresh, empty directory of the platform's own (unix: under $TMPDIR or
;; /tmp, removed with what is in it at exit) -> 0, or -1 when none could be made
(defhost host-setting-fresh-dir ((name string)) s32
  (progn (setf (gethash name *ref-host-settings*) "ref-fresh-dir") 0))

;; byte K of the platform setting NAME's value -> 0..255, -1 past its end, -2 when it has no value
(defhost host-setting-byte ((name string) (k u32)) s32
  (let ((a (gethash name *ref-host-settings*)))
    (cond ((null a) -2)
          ((>= k (length a)) -1)
          (t (char-code (char a k))))))

;; the platform setting NAME becomes the LEN bytes at guest EA -> 0, or -1 when it cannot be set
(defhost host-setting-set ((name string) (ea u32) (len u32)) s32
  (let ((s (make-string len)))
    (dotimes (k len) (setf (char s k) (code-char (mem-read 8 (+ ea k)))))
    (setf (gethash name *ref-host-settings*) s)
    0))

;; the console text that follows is an error's (ON 1) or the run's again (ON
;; 0): unix writes an error's to stderr, after what stdout holds
(defhost host-console-error ((on u8)) nil
  (setq *ref-console-error* on)
  nil)

;; the status the binary exits with once the entry returns
(defhost host-exit-status ((status s32)) nil
  (setq *ref-exit-status* status)
  nil)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defun settings-parse-form ()
    "the form that hands each option of an active setting (active-host-settings) the command line gives to the
     platform, at build time -> 0, or 1 after saying the one whose value is missing (the exit status 2); every
     other argument is the program's"
    (let ((i (gensym "I")))
      `(let ((,i 0))
         (declare (type u32 ,i))
         (loop
           (when (= (host-arg-byte ,i 0) -2)
             (return 0))
           (cond
             ,@(loop for s in (active-host-settings)
                     collect (let ((option (second s)) (name (third s)) (meta (fourth s)))
                               `((and ,@(loop for c across option for k from 0
                                              collect `(= (host-arg-byte ,i ,k) ,(char-code c)))
                                      (= (host-arg-byte ,i ,(length option)) -1))
                                 (when (/= (host-arg-setting ,name (+ ,i 1)) 0)
                                   (host-console-error 1)
                                   (host-write-string
                                     ,(format nil "kit: ~A needs a value (~A), and the command line ends after it"
                                              option meta))
                                   (host-newline)
                                   (host-console-error 0)
                                   (host-exit-status 2)
                                   (return 1))
                                 (setq ,i (+ ,i 2)))))
             (t (setq ,i (+ ,i 1)))))))))
