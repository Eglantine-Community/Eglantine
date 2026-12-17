;;;; xuserx.lisp - XUser's gamer picture, token and signature, resolves, sign-out deferral and change events (xgameruntime.dll).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; What xsys.lisp's offline user has besides its handle, id and gamertag. Facts from [BLACKWALL2]
;;;; (xgameruntime_shim.cpp's XUser calls):
;;;; - The gamer picture is a PNG, whatever size is asked: the async operation's result is its bytes, XUser-
;;;;   GetGamerPictureResultSize gives their number, XUserGetGamerPictureResult copies them (a null buffer is
;;;;   E_INVALIDARG, a small one E_NOT_SUFFICIENT_BUFFER). The bytes are ours: a 1 x 1 RGBA PNG of 70 bytes.
;;;; - The token and signature: a result of a header of 32 bytes (the token's size u64 at 0, the signature's
;;;;   size u64 at 8, the token's address at 16, the signature's at 24), the token's text, then the
;;;;   signature's, each with its NUL; the sizes are in bytes. The Result call copies it into the buffer and
;;;;   sets the two addresses into the buffer; *ptr-to-buffer is the header. The request's method, url,
;;;;   headers and body are not read. The UTF-16 variants are the same with 2-byte characters (the guest's
;;;;   wchar_t; Blackwall's own layout takes its host's, 4 bytes on Linux: not a console fact). The strings
;;;;   are ours: "XBL3.0 x=<the xuid, 16 hex digits>;XspeOfflineToken" and "XspeOfflineSignature".
;;;; - A resolve with UI has no UI: the operation is S_OK with no result; a null user or url is E_INVALIDARG.
;;;; - A sign-out deferral is a handle with a count of 1; the close call counts down (the slot is free at 0).
;;;; - A change event registration gives a token from 1 up and calls nothing; Unregister is true for a
;;;;   token that was given.

(in-package :os.xbox)

(defconstant +hle-op-picture+ 2)
(defconstant +hle-op-token+ 3)
(defconstant +hle-op-token16+ 4)
(defconstant +hle-op-resolve+ 5)

(declaim (notinline gs-work))

(defconstant +dfr-base+ (+ +hobj-base+ #x8000))      ; the sign-out deferrals' handles, 16 bytes each
(defconstant +dfr-max+ 16)

(defconstant +token-chars+ 42)                       ; "XBL3.0 x=" + 16 digits + ";XspeOfflineToken"
(defconstant +signature-chars+ 20)                   ; "XspeOfflineSignature"

(declaim (type (simple-array u8 (70)) *gamer-png*) (type (simple-array u32 (16)) *dfr-refs*) (type u64 *user-events*))
;; a 1 x 1 RGBA PNG of our own (a grey pixel): signature, IHDR, IDAT (zlib), IEND, the CRCs of [PNG] chunks
(defparameter *gamer-png*
  (make-array 70 :element-type 'u8
              :initial-contents '(#x89 #x50 #x4E #x47 #x0D #x0A #x1A #x0A #x00 #x00 #x00 #x0D #x49 #x48 #x44 #x52
                                  #x00 #x00 #x00 #x01 #x00 #x00 #x00 #x01 #x08 #x06 #x00 #x00 #x00 #x1F #x15 #xC4
                                  #x89 #x00 #x00 #x00 #x0D #x49 #x44 #x41 #x54 #x78 #xDA #x63 #x68 #x68 #x68 #xF8
                                  #x0F #x00 #x05 #x84 #x02 #x80 #x53 #x93 #x74 #x36 #x00 #x00 #x00 #x00 #x49 #x45
                                  #x4E #x44 #xAE #x42 #x60 #x82)))
(defparameter *dfr-refs* (make-array 16 :element-type 'u32 :initial-element 0))
(defparameter *user-events* 0)

(defun xuserx-reset ()
  (dotimes (i +dfr-max+) (setf (aref *dfr-refs* i) 0))
  (setq *user-events* 0)
  nil)

;;; ---- the HLE operations' work and cleanup (xtask.lisp calls these) --------------------------

(defmacro put-literal-wide (ea s)
  "the characters of the literal S at EA as 16-bit units, then a NUL unit"
  (let ((e (gensym "EA")))
    `(let ((,e ,ea))
       ,@(loop for c across s for k from 0 collect `(mem-write 16 (+ ,e ,(* 2 k)) ,(char-code c) :le))
       (mem-write 16 (+ ,e ,(* 2 (length s))) 0 :le)
       ,(* 2 (+ 1 (length s))))))

(defun put-hex16 (ea wide v)
  "the 16 hex digits of V at EA, as 8-bit or 16-bit characters"
  (declare (type u64 ea v) (type u8 wide))
  (dotimes (k 16)
    (let* ((n (logand (ash v (* -4 (- 15 k))) 15)) (c (if (< n 10) (+ 48 n) (+ 55 n))))
      (if (= wide 1) (mem-write 16 (+ ea (* 2 k)) c :le) (mem-write 8 (+ ea k) c))))
  nil)

(defun token-payload (wide)
  "a block of the token and signature result (the 32-byte header, the token, the signature) -> its address, 0
   when the heap is full; WIDE 1 for 2-byte characters"
  (declare (type u8 wide))
  (let* ((unit (if (= wide 1) 2 1)) (tb (* unit (+ +token-chars+ 1))) (sb (* unit (+ +signature-chars+ 1)))
         (p (heap-alloc (+ 32 tb sb))))
    (declare (type u64 unit tb sb p))
    (unless (= p 0)
      (mem-write 64 p tb :le) (mem-write 64 (+ p 8) sb :le)
      (let ((tk (+ p 32)) (sg (+ p 32 tb)))
        (declare (type u64 tk sg))
        (mem-write 64 (+ p 16) tk :le) (mem-write 64 (+ p 24) sg :le)
        (if (= wide 1)
            (progn (put-literal-wide tk "XBL3.0 x=")
                   (put-hex16 (+ tk 18) 1 +user-xuid+)
                   (put-literal-wide (+ tk 50) ";XspeOfflineToken")
                   (put-literal-wide sg "XspeOfflineSignature"))
            (progn (put-literal tk "XBL3.0 x=")
                   (put-hex16 (+ tk 9) 0 +user-xuid+)
                   (put-literal (+ tk 25) ";XspeOfflineToken")
                   (put-literal sg "XspeOfflineSignature")))))
    p))

(defun xgr-hle-work (s)
  "the DoWork of HLE operation S (xtask.lisp): its result, its completion"
  (declare (type u32 s))
  (case (aref *as-op* s)
    (1 (setf (aref *as-result* s) (user-take))
       (async-complete s 0 8))
    (2 (let ((p (heap-alloc 70)))
         (if (= p 0)
             (async-complete s +e-outofmemory+ 0)
             (progn (dotimes (k 70) (mem-write 8 (+ p k) (aref *gamer-png* k)))
                    (setf (aref *as-result* s) p)
                    (async-complete s 0 70)))))
    ((3 4) (let* ((wide (if (= (aref *as-op* s) 4) 1 0)) (p (token-payload wide)))
             (declare (type u8 wide))
             (if (= p 0)
                 (async-complete s +e-outofmemory+ 0)
                 (progn (setf (aref *as-result* s) p)
                        (async-complete s 0 (+ 32 (* (if (= wide 1) 2 1) (+ +token-chars+ +signature-chars+ 2))))))))
    (5 (async-complete s 0 0))
    (otherwise (when (= (gs-work s) 0) (async-complete s +e-not-supported+ 0))))
  nil)

(defun xgr-hle-cleanup (s)
  "operation S ended: the payload block of a picture or a token it holds is given back"
  (declare (type u32 s))
  (when (and (= (aref *as-kind* s) +as-hle+)
             (or (and (>= (aref *as-op* s) 2) (<= (aref *as-op* s) 4)) (= (aref *as-op* s) 9)
                 (= (aref *as-op* s) 13))
             (/= (aref *as-result* s) 0))
    (heap-free (aref *as-result* s))
    (setf (aref *as-result* s) 0))
  nil)

(defun hle-async-size (block out)
  "XAsyncGetResultSize's work for an HLE operation: its status, its size in *OUT once it is done"
  (declare (type u64 block out))
  (if (= out 0)
      +e-pointer+
      (let* ((s (async-of block)) (st (if (< s 0) (block-status block) (aref *as-status* s))))
        (unless (= st +e-pending+)
          (mem-write 64 out (if (or (< s 0) (hr-failed-p st)) 0 (aref *as-size* s)) :le))
        st)))

(defun hle-async-fetch (block buffer-size buffer used)
  "an HLE operation's payload copied into BUFFER (BUFFER-SIZE bytes), its size in *USED, the operation ended
   -> an HRESULT; a small buffer leaves the operation to be asked again"
  (declare (type u64 block buffer-size buffer used))
  (let ((s (async-of block)))
    (if (< s 0)
        (block-status block)
        (progn
          (async-wait (wrap 32 s))
          (let ((st (aref *as-status* s)) (size (aref *as-size* s)) (p (aref *as-result* s)))
            (cond ((= st +e-pending+) st)
                  ((hr-failed-p st) (async-cleanup (wrap 32 s)) st)
                  ((= buffer 0) +e-invalidarg+)
                  ((< buffer-size size) +e-not-sufficient-buffer+)
                  (t (guest-move (wrap 32 buffer) (wrap 32 p) (wrap 32 size))
                     (unless (= used 0) (mem-write 64 used size :le))
                     (async-cleanup (wrap 32 s))
                     0)))))))

;;; ---- the gamer picture -----------------------------------------------------------------------

(defxhle "xgameruntime.dll" "XUserGetGamerPictureAsync"
  (if (not (user-p user)) +e-invalidarg+ (hle-async async +hle-op-picture+)))

(defxhle "xgameruntime.dll" "XUserGetGamerPictureResultSize"
  (hle-async-size async buffer-size))

(defxhle "xgameruntime.dll" "XUserGetGamerPictureResult"
  (hle-async-fetch async buffer-size buffer buffer-used))

;;; ---- the token and signature -----------------------------------------------------------------

(defxhle "xgameruntime.dll" "XUserGetTokenAndSignatureAsync"
  (if (not (user-p user)) +e-invalidarg+ (hle-async async +hle-op-token+)))

(defxhle "xgameruntime.dll" "XUserGetTokenAndSignatureUtf16Async"
  (if (not (user-p user)) +e-invalidarg+ (hle-async async +hle-op-token16+)))

(defxhle "xgameruntime.dll" "XUserGetTokenAndSignatureResultSize"
  (hle-async-size async buffer-size))

(defxhle "xgameruntime.dll" "XUserGetTokenAndSignatureUtf16ResultSize"
  (hle-async-size async buffer-size))

(defun token-result (async buffer-size buffer ptr-to-buffer buffer-used)
  "the token and signature copied into BUFFER, its two addresses set into the copy, *PTR-TO-BUFFER the header"
  (declare (type u64 async buffer-size buffer ptr-to-buffer buffer-used))
  (let ((hr (hle-async-fetch async buffer-size buffer buffer-used)))
    (when (= hr 0)
      (let ((tb (mem-read 64 buffer :le)))
        (mem-write 64 (+ buffer 16) (+ buffer 32) :le)
        (mem-write 64 (+ buffer 24) (+ buffer 32 tb) :le)
        (unless (= ptr-to-buffer 0) (mem-write 64 ptr-to-buffer buffer :le))))
    hr))

(defxhle "xgameruntime.dll" "XUserGetTokenAndSignatureResult"
  (token-result async buffer-size buffer ptr-to-buffer buffer-used))

(defxhle "xgameruntime.dll" "XUserGetTokenAndSignatureUtf16Result"
  (token-result async buffer-size buffer ptr-to-buffer buffer-used))

;;; ---- a resolve with UI: no UI ----------------------------------------------------------------

(defxhle "xgameruntime.dll" "XUserResolveIssueWithUiAsync"
  (if (or (not (user-p user)) (= url 0)) +e-invalidarg+ (hle-async async +hle-op-resolve+)))

(defxhle "xgameruntime.dll" "XUserResolveIssueWithUiUtf16Async"
  (if (or (not (user-p user)) (= url 0)) +e-invalidarg+ (hle-async async +hle-op-resolve+)))

(defxhle "xgameruntime.dll" "XUserResolvePrivilegeWithUiAsync"
  (if (not (user-p user)) +e-invalidarg+ (hle-async async +hle-op-resolve+)))

(defxhle "xgameruntime.dll" "XUserResolveIssueWithUiResult"
  (hle-async-result async))

(defxhle "xgameruntime.dll" "XUserResolveIssueWithUiUtf16Result"
  (hle-async-result async))

(defxhle "xgameruntime.dll" "XUserResolvePrivilegeWithUiResult"
  (hle-async-result async))

;;; ---- the sign-out deferral -------------------------------------------------------------------

(defun dfr-slot (h)
  "the slot of the sign-out deferral handle H, -1 when it is not a live one"
  (declare (type u64 h))
  (if (and (>= h +dfr-base+) (< h (+ +dfr-base+ (* 16 +dfr-max+))) (= (logand (- h +dfr-base+) 15) 0)
           (> (aref *dfr-refs* (ash (- h +dfr-base+) -4)) 0))
      (ash (- h +dfr-base+) -4)
      -1))

(defxhle "xgameruntime.dll" "XUserGetSignOutDeferral"
  (if (= deferral 0)
      +e-invalidarg+
      (let ((slot -1))
        (declare (type (signed-byte 32) slot))
        (dotimes (i +dfr-max+) (when (and (< slot 0) (= (aref *dfr-refs* i) 0)) (setq slot i)))
        (if (< slot 0)
            +e-outofmemory+
            (progn (setf (aref *dfr-refs* slot) 1)
                   (mem-write 64 deferral (+ +dfr-base+ (* 16 slot)) :le)
                   0)))))

(defxhle "xgameruntime.dll" "XUserCloseSignOutDeferralHandle"
  (let ((slot (dfr-slot deferral)))
    (when (>= slot 0) (setf (aref *dfr-refs* slot) (- (aref *dfr-refs* slot) 1)))
    0))

;;; ---- the change events: tokens only ----------------------------------------------------------

(defxhle "xgameruntime.dll" "XUserRegisterForChangeEvent"
  (if (or (= callback 0) (= token 0))
      +e-invalidarg+
      (progn (setq *user-events* (+ *user-events* 1))
             (mem-write 64 token *user-events* :le)
             0)))

(defxhle "xgameruntime.dll" "XUserUnregisterForChangeEvent"
  (if (and (/= token 0) (<= token *user-events*)) 1 0))
