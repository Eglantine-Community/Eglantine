;; sfdnsres (src/os/horizon/service/sfdnsres.lisp) on `--net host', in a
;; build with net-host (tests/lib/netbld.lisp). The reference bodies of
;; HOST-NET-RESOLVE and HOST-NET-RNAME have no server, so this file gives a
;; resolver of its own: example.test has two addresses, nx.example none, and
;; each other name 10.1.2.3. Each "ok" line checks a value against
;; ScarletNX's dns.c (at 6954af42) online with that resolver.
(in-package :os.horizon.ipc)

(defparameter *asked* nil "the names the host's resolver was asked, last first")
(defun put-addr (out k a) (loop for b in a for i from 0 do (mem-write 8 (+ out (* 4 k) i) b)))
(defun lib::host-net-resolve (ea n out max)
  (declare (ignore max))
  (let ((name (map 'string #'code-char (loop for i below n collect (mem-read 8 (+ ea i))))))
    (push name *asked*)
    (cond ((string= name "example.test") (put-addr out 0 '(93 184 216 34)) (put-addr out 1 '(93 184 216 35)) 2)
          ((string= name "nx.example") -8)
          (t (put-addr out 0 '(10 1 2 3)) 1))))
(defun lib::host-net-rname (a4 out max)
  (declare (ignore max))
  (if (= a4 #x5DB8D822)
      (progn (loop for c across "example.test" for i from 0 do (mem-write 8 (+ out i) (char-code c))) 12)
      -8))

(defconstant +name-buf+ +buf+)
(defconstant +svc-buf+ (+ +buf+ #x100))
(defconstant +out-buf+ (+ +buf+ #x1000))
(defun bytes (a n) (loop for i below n collect (wr8 (+ a i))))
(defun le (v n) (loop for i below n collect (ldb (byte 8 (* 8 i)) v)))
(defun by-name (name)
  (put-string +name-buf+ name (+ (length name) 1))
  (request 4 2 '(0 0 0 0) :pid t :a (list (list +name-buf+ (+ (length name) 1))) :b (list (list +out-buf+ #x400)))
  (ask *dns* (format nil "GetHostByNameRequest ~A" name) 3)
  (list (reply32 0) (reply32 1) (reply32 2)))

(boot)
(setq lib::*net-mode* lib::+net-mode-host+)
(defparameter *dns* (open-service "sfdnsres"))

(format t "~%---- names from the host's resolver~%")
(check "example.test: two addresses" (by-name "example.test") '(0 0 33))
(check "its addresses, each little-endian" (bytes (+ +out-buf+ 25) 8) (append (le #x5DB8D822 4) (le #x5DB8D823 4)))
(check "a name with no address: HOST_NOT_FOUND" (by-name "nx.example") '(1 0 0))
(check "a name under a blocked domain: TRY_AGAIN" (by-name "atum.hac.lp1.d4c.nintendo.net") '(2 0 0))
(check "a blocked domain with a dot at its end, in capitals: TRY_AGAIN" (by-name "NINTENDO.COM.") '(2 0 0))
(check "a name that only ends as one: resolved" (by-name "notnintendo.com") '(0 0 32))
(check "a number and localhost are not asked of the host" (by-name "10.9.8.7") '(0 0 25))
(by-name "localhost")
(check "the names asked" (reverse *asked*) '("example.test" "nx.example" "notnintendo.com"))

(format t "~%---- getaddrinfo's list~%")
(put-string +name-buf+ "example.test" 13)
(put-string +svc-buf+ "443" 4)
(request 4 6 '(0 0 0 0) :pid t :a (list (list +name-buf+ 13) (list +svc-buf+ 4) (list +svc-buf+ 0))
         :b (list (list +out-buf+ #x400)))
(ask *dns* "GetAddrInfoRequest example.test 443" 3)
(check "four entries and the end" (list (reply32 0) (reply32 1) (reply32 2)) '(0 0 168))
(check "stream, stream, then datagram, datagram: UDP last"
       (loop for k below 4 collect (list (wr8 (+ +out-buf+ (* 41 k) 15)) (wr8 (+ +out-buf+ (* 41 k) 19))
                                         (bytes (+ +out-buf+ (* 41 k) 28) 4)))
       (list (list 1 6 (le #x5DB8D822 4)) (list 1 6 (le #x5DB8D823 4))
             (list 2 17 (le #x5DB8D822 4)) (list 2 17 (le #x5DB8D823 4))))

(format t "~%---- the host's reverse lookup~%")
(loop for b in '(93 184 216 34) for i from 0 do (ww8 (+ +name-buf+ i) b))
(request 4 3 '(4 2 0 0 0 0) :pid t :a (list (list +name-buf+ 4)) :b (list (list +out-buf+ #x400)))
(ask *dns* "GetHostByAddrRequest 93.184.216.34" 3)
(check "example.test" (list (reply32 0) (guest-string +out-buf+ 32)) '(0 "example.test"))

(format t "~%---- lan: no query out of the LAN~%")
(setq lib::*net-mode* lib::+net-mode-lan+ *asked* nil)
(check "example.test: TRY_AGAIN" (by-name "example.test") '(2 0 0))
(check "a number still" (first (by-name "192.168.1.9")) 0)
(check "the host was not asked" *asked* nil)
