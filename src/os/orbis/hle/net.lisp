;;;; net.lisp - libkernel's BSD sockets, on the network state: the run's --net, the console's loopback by default.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; libkernel exports FreeBSD's socket calls (a C library built for the
;;;; system calls them: OpenOrbis's musl makes socket() of __sys_socketex,
;;;; whose first argument is a name for the socket). A socket is a
;;;; descriptor of kernel.lisp's table, of the kind +FD-SOCK+, the network
;;;; state's id + 1 kept as its handle (src/lib/net.lisp: the state's sockets
;;;; on loopnet, the run's --net, `loop' by default: the console's own
;;;; loopback; another address cannot be reached). Numbers are FreeBSD's
;;;; (sys/socket.h, netinet/in.h, sys/errno.h, sys/poll.h): AF_INET 2,
;;;; SOCK_STREAM 1, SOCK_DGRAM 2, SOCK_RAW 3; MSG_PEEK 2, MSG_DONTWAIT #x80;
;;;; a struct sockaddr_in of 16 bytes: its length, its family, the port and
;;;; the address in network order. The state's errors (Linux's numbers) are
;;;; given as FreeBSD's errno, the call answering -1 (posix.lisp's
;;;; convention); one FreeBSD has no number for is EINVAL, said once.
;;;;
;;;; A call that would block a blocking socket (EAGAIN with no MSG_DONTWAIT)
;;;; makes its thread wait for a change of the state, then asks again
;;;; (thread.lisp's blocking calls); each call's end wakes the threads that
;;;; wait when the state changed. poll waits the same way, at most its
;;;; timeout.

(in-package :os.orbis)

(defconstant +wait-net+ 9)              ; a call waits for a change of the network state
(declaim (type u32 *onet-changes* *onet-said*))
(defparameter *onet-changes* 0)         ; the state's changes when the waiting threads were last woken
(defparameter *onet-said* 0)            ; an error with no number of FreeBSD's was said

(defun onet-reset ()
  "the network state's sockets closed, loopnet's rings let go: at each boot, after the staging area's reset"
  (net-reset)
  (loopnet-reset)
  (setq *onet-changes* 0 *onet-said* 0)
  nil)

(defun onet-errno (e)
  "the state's error E (Linux's number) as FreeBSD's errno (sys/errno.h)"
  (declare (type u32 e))
  (case e
    (9 9) (11 35) (13 13) (22 22) (24 24) (32 32) (33 33) (88 38) (89 39) (90 40) (92 42) (93 43) (94 44)
    (95 45) (97 47) (98 48) (99 49) (100 50) (101 51) (103 53) (104 54) (105 55) (106 56) (107 57) (110 60)
    (111 61) (113 65) (114 37) (115 36)
    (t (when (= *onet-said* 0)
         (setq *onet-said* 1)
         (say 1 "kernel: the network's error " (udec e) " has no number of FreeBSD's: the program hears "
              "EINVAL (said once, for the first such error)"))
       22)))

(defun onet-woken ()
  "the threads that wait on a socket ask again when the state changed"
  (unless (= *net-changes* *onet-changes*)
    (setq *onet-changes* *net-changes*)
    (thread-wake +wait-net+ 0))
  nil)

(defun onet-answer (v)
  "a state call's answer V: itself, or the kernel's error of the state's error"
  (declare (type u32 v))
  (onet-woken)
  (if (= v +net-fail+) (kerr (- (onet-errno *net-error*))) v))

(defun onet-wait (v s flags)
  "the answer V of socket S's call: when it would block (EAGAIN) a blocking socket, with no MSG_DONTWAIT
   (#x80) in FLAGS, the thread waits for a change of the state and makes the call again -> V, or 0 while
   it waits"
  (declare (type u32 v s flags))
  (if (and (= v +net-fail+) (= *net-error* 11) (= (net-nonblock s) 0) (not (logbitp 7 flags))
           (= (thread-block +wait-net+ 0 (if (>= *net-mode* +net-mode-lan+) 1000 0)) 1))
      (progn (onet-woken) 0)
      (onet-answer v)))

(defun sock-of (fd)
  "descriptor FD's state id, or +NET-SOCKETS+ when it is no socket"
  (declare (type u64 fd))
  (if (and (fd-ok fd) (= (aref *fd-kind* fd) +fd-sock+)) (fd-h fd) +net-sockets+))

(defun sock-bad (fd)
  "EBADF for no descriptor, ENOTSOCK for one that is not a socket"
  (declare (type u64 fd))
  (if (or (< fd 3) (fd-ok fd)) (kerr -38) (kerr -9)))

(defun sa-in (at len)
  "the sockaddr_in at AT (LEN bytes) as the state's call's address -> T; NIL when it is shorter than 16
   bytes or not AF_INET (2)"
  (declare (type u64 at len))
  (if (or (= at 0) (< len 16) (/= (mem-read 8 (+ at 1)) 2))
      nil
      (progn (net-addr-v4 (mem-read 32 (+ at 4) :be) (mem-read 16 (+ at 2) :be)) t)))

(defun sa-write (at len-at)
  "the state's call's address as a sockaddr_in at AT, its length 16 at LEN-AT, when AT is given"
  (declare (type u64 at len-at))
  (unless (= at 0)
    (guest-zero (wrap 32 at) 16)
    (mem-write 8 at 16)
    (mem-write 8 (+ at 1) 2)
    (mem-write 16 (+ at 2) *net-port* :be)
    (mem-write 32 (+ at 4) (net-v4) :be)
    (unless (= len-at 0) (mem-write 32 len-at 16 :le)))
  nil)

(defun sock-new (id)
  "a descriptor for the state's socket ID -> it, or EMFILE (the socket closed)"
  (declare (type u32 id))
  (let ((fd (fd-free)))
    (declare (type (signed-byte 32) fd))
    (if (< fd 0)
        (progn (net-close id) (kerr -24))
        (progn (setf (aref *fd-host* fd) (+ id 1) (aref *fd-pos* fd) 0 (aref *fd-size* fd) 0
                     (aref *fd-kind* fd) +fd-sock+)
               fd))))

(defun sock-read (fd buf n)
  "read(2) of a socket descriptor: recv with no flags, waiting as a blocking recv does"
  (declare (type u64 fd buf n))
  (let ((s (sock-of fd))) (onet-wait (net-recv s (wrap 32 buf) (wrap 32 n) 0) s 0)))

(defun sock-write (fd buf n)
  "write(2) of a socket descriptor: send with no flags, waiting as a blocking send does"
  (declare (type u64 fd buf n))
  (let ((s (sock-of fd))) (onet-wait (net-send s (wrap 32 buf) (wrap 32 n) 0 0) s 0)))

;; the boot's hook (boot.lisp): the state reset after the staging area's, before the program's first socket
(defun hle-boot () (onet-reset))

;; __sys_socketex(name, domain, type, protocol): AF_INET (2) alone
(defun sock-open (domain type protocol)
  "a new socket's descriptor -> it, or a kernel error (EAFNOSUPPORT for a family not AF_INET)"
  (declare (type u64 domain type protocol))
  (let ((s (if (/= domain 2) (progn (setq *net-error* 97) +net-fail+) (net-open +net-inet+ type protocol))))
    (declare (type u32 s))
    (if (= s +net-fail+) (onet-answer s) (progn (onet-woken) (sock-new s)))))
(defposix ("__sys_socketex") (name domain type protocol) (sock-open domain type protocol))

(defun sock-bind (fd at len)
  (declare (type u64 fd at len))
  (let ((s (sock-of fd)))
    (cond ((= s +net-sockets+) (sock-bad fd))
          ((not (sa-in at len)) (kerr -22))
          (t (onet-answer (net-bind s))))))
(defposix ("bind" "_bind") (fd at len) (sock-bind fd at len))

(defun sock-listen (fd backlog)
  (declare (type u64 fd backlog))
  (let ((s (sock-of fd))) (if (= s +net-sockets+) (sock-bad fd) (onet-answer (net-listen s (wrap 32 backlog))))))
(defposix ("listen" "_listen") (fd backlog) (sock-listen fd backlog))

;; accept(fd, address, *length): the new socket's descriptor, the peer at ADDRESS; a blocking accept waits
(defun sock-accept (fd at len-at)
  (declare (type u64 fd at len-at))
  (let ((s (sock-of fd)))
    (if (= s +net-sockets+)
        (sock-bad fd)
        (let ((e (net-accept s)))
          (declare (type u32 e))
          (if (= e +net-fail+)
              (onet-wait e s 0)
              (progn (sa-write at len-at) (onet-woken) (sock-new e)))))))
(defposix ("accept" "_accept") (fd at len-at) (sock-accept fd at len-at))

(defun sock-connect (fd at len)
  (declare (type u64 fd at len))
  (let ((s (sock-of fd)))
    (cond ((= s +net-sockets+) (sock-bad fd))
          ((not (sa-in at len)) (kerr -22))
          (t (onet-wait (net-connect s) s 0)))))
(defposix ("connect" "_connect") (fd at len) (sock-connect fd at len))

(defun sock-name (fd at len-at)
  (declare (type u64 fd at len-at))
  (let ((s (sock-of fd)))
    (if (= s +net-sockets+)
        (sock-bad fd)
        (let ((v (net-name s)))
          (declare (type u32 v))
          (unless (= v +net-fail+) (sa-write at len-at))
          (onet-answer v)))))
(defposix ("getsockname" "_getsockname") (fd at len-at) (sock-name fd at len-at))

(defun sock-sendto (fd data size flags at len)
  (declare (type u64 fd data size flags at len))
  (let ((s (sock-of fd)))
    (cond ((= s +net-sockets+) (sock-bad fd))
          ((= at 0) (onet-wait (net-send s (wrap 32 data) (wrap 32 size) 0 0) s (wrap 32 flags)))
          ((not (sa-in at len)) (kerr -22))
          (t (onet-wait (net-send s (wrap 32 data) (wrap 32 size) 0 1) s (wrap 32 flags))))))
(defposix ("sendto" "_sendto") (fd data size flags at len) (sock-sendto fd data size flags at len))

;; recvfrom(fd, data, size, flags, address, *length): what came, the sender at ADDRESS
(defun sock-recvfrom (fd data size flags at len-at)
  (declare (type u64 fd data size flags at len-at))
  (let ((s (sock-of fd)))
    (if (= s +net-sockets+)
        (sock-bad fd)
        (let ((v (net-recv s (wrap 32 data) (wrap 32 size) (if (logbitp 1 flags) +net-msg-peek+ 0))))
          (declare (type u32 v))
          (unless (or (= v +net-fail+) (= at 0)) (sa-write at len-at))
          (onet-wait v s (wrap 32 flags))))))
(defposix ("recvfrom" "_recvfrom") (fd data size flags at len-at) (sock-recvfrom fd data size flags at len-at))

;; getpeername(fd, address, *length): the address the socket is connected to; ENOTCONN when it is not
(defun sock-peer (fd at len-at)
  (declare (type u64 fd at len-at))
  (let ((s (sock-of fd)))
    (if (= s +net-sockets+)
        (sock-bad fd)
        (let ((v (net-peer-name s)))
          (declare (type u32 v))
          (unless (= v +net-fail+) (sa-write at len-at))
          (onet-answer v)))))
(defposix ("getpeername") (fd at len-at) (sock-peer fd at len-at))

;;; sendmsg and recvmsg take FreeBSD's struct msghdr (sys/socket.h, 48 bytes): msg_name at 0, msg_namelen
;;; (u32) at 8, msg_iov at 16, msg_iovlen (int) at 24, msg_control at 32, msg_controllen (u32) at 40,
;;; msg_flags (int) at 44; struct iovec {base at 0, len at 8}. The buffers go through one staged buffer,
;;; so that a datagram stays one datagram. No control data is sent or given (msg_controllen 0 back), and
;;; no flag comes back. More than 1024 buffers (IOV_MAX) is EMSGSIZE, as FreeBSD's copyinuio answers.

(defun iov-total (iov n)
  "the bytes of the N buffers at IOV"
  (declare (type u64 iov n))
  (let ((t0 0))
    (declare (type u64 t0))
    (dotimes (i n) (setq t0 (+ t0 (mem-read 64 (+ iov (* 16 i) 8) :le))))
    t0))

(defun iov-copy (iov n buf len out)
  "LEN bytes between the staged BUF and the N buffers at IOV, in order: into them when OUT is 1, out of
   them when it is 0"
  (declare (type u64 iov n buf len out))
  (let ((at 0))
    (declare (type u64 at))
    (dotimes (i n)
      (let* ((b (mem-read 64 (+ iov (* 16 i)) :le)) (l (min (mem-read 64 (+ iov (* 16 i) 8) :le) (- len at))))
        (when (> l 0)
          (if (= out 1)
              (guest-move (wrap 32 b) (wrap 32 (+ buf at)) l)
              (guest-move (wrap 32 (+ buf at)) (wrap 32 b) l))
          (setq at (+ at l)))))
    at))

(defun sock-sendmsg (fd msg flags)
  (declare (type u64 fd msg flags))
  (let ((n (if (= msg 0) 0 (wrap 32 (mem-read 32 (+ msg 24) :le)))))
    (declare (type u64 n))
    (cond ((= msg 0) (kerr -14))
          ((> n 1024) (kerr -40))
          (t (let* ((iov (mem-read 64 (+ msg 16) :le)) (len (iov-total iov n)) (top *stage-top*)
                    (buf (if (> len #x7FFFFFFF) 0 (stage-alloc (wrap 32 (max len 1))))))
               (declare (type u64 len buf))
               (if (= buf 0)
                   (progn (setq *stage-top* top) (kerr -55))                           ; ENOBUFS
                   (progn (iov-copy iov n buf len 0)
                          (let ((r (sock-sendto fd buf len flags (mem-read 64 msg :le)
                                                (mem-read 32 (+ msg 8) :le))))
                            (setq *stage-top* top)
                            r))))))))
(defposix ("sendmsg") (fd msg flags) (sock-sendmsg fd msg flags))

(defun sock-recvmsg (fd msg flags)
  (declare (type u64 fd msg flags))
  (let ((n (if (= msg 0) 0 (wrap 32 (mem-read 32 (+ msg 24) :le)))))
    (declare (type u64 n))
    (cond ((= msg 0) (kerr -14))
          ((> n 1024) (kerr -40))
          (t (let* ((iov (mem-read 64 (+ msg 16) :le)) (len (iov-total iov n)) (top *stage-top*)
                    (buf (if (> len #x7FFFFFFF) 0 (stage-alloc (wrap 32 (max len 1)))))
                    (name (mem-read 64 msg :le)))
               (declare (type u64 len buf name))
               (if (= buf 0)
                   (progn (setq *stage-top* top) (kerr -55))
                   (let ((r (sock-recvfrom fd buf len flags name (if (= name 0) 0 (+ msg 8)))))
                     (declare (type u64 r))
                     ;; a result under the kernel's errors is a byte count (0 too while the thread waits:
                     ;; then nothing is copied, and the call is made again)
                     (when (< r #x80020000)
                       (iov-copy iov n buf r 1)
                       (mem-write 32 (+ msg 40) 0 :le)
                       (mem-write 32 (+ msg 44) 0 :le))
                     (setq *stage-top* top)
                     r)))))))
(defposix ("recvmsg") (fd msg flags) (sock-recvmsg fd msg flags))

;; poll(fds, count, timeout): struct pollfd {int fd; short events; short revents}. A socket's events as the
;; state gives them; a file of the game's, a writable mount's or the console is ready to read and to write; a
;; descriptor that is not open is POLLNVAL (#x20), a negative one is left out. None ready: the thread waits
;; TIMEOUT milliseconds (for ever when it is negative) for a change, then looks again
(defposix ("poll" "_poll") (fds count timeout)
  (let ((ready 0))
    (declare (type u64 ready))
    (dotimes (i count)
      (let* ((p (+ fds (* 8 i))) (fd (mem-read 32 p :le)) (want (mem-read 16 (+ p 4) :le))
             (got (cond ((logbitp 31 fd) 0)
                        ((< (sock-of fd) +net-sockets+) (logand (net-events (sock-of fd)) (logior want #x38)))
                        ((or (< fd 3) (fd-ok fd)) (logand want 5))
                        (t #x20))))
        (declare (type u64 got))
        (mem-write 16 (+ p 6) got :le)
        (unless (= got 0) (setq ready (+ ready 1)))))
    (cond ((or (> ready 0) (= (wrap 32 timeout) 0) (= (thread-timed-out-p) 1)) (onet-woken) ready)
          ((= (thread-block +wait-net+ 0 (if (logbitp 31 timeout) 0 (* 1000 (wrap 32 timeout)))) 1) 0)
          (t ready))))

;; socket(domain, type, protocol): __sys_socketex with no name (libScePosix's, libkernel's)
(defposix ("socket" "_socket") (domain type protocol) (sock-open domain type protocol))

;; send and recv: sendto and recvfrom with no address
(defun sock-send (fd data size flags)
  (declare (type u64 fd data size flags))
  (let ((s (sock-of fd)))
    (if (= s +net-sockets+)
        (sock-bad fd)
        (onet-wait (net-send s (wrap 32 data) (wrap 32 size) 0 0) s (wrap 32 flags)))))
(defposix ("send" "_send") (fd data size flags) (sock-send fd data size flags))
(defun sock-recv (fd data size flags)
  (declare (type u64 fd data size flags))
  (let ((s (sock-of fd)))
    (if (= s +net-sockets+)
        (sock-bad fd)
        (onet-wait (net-recv s (wrap 32 data) (wrap 32 size) (if (logbitp 1 flags) +net-msg-peek+ 0)) s
                   (wrap 32 flags)))))
(defposix ("recv" "_recv") (fd data size flags) (sock-recv fd data size flags))

;; shutdown(fd, how): SHUT_RD 0, SHUT_WR 1, SHUT_RDWR 2
(defun sock-shutdown (fd how)
  (declare (type u64 fd how))
  (let ((s (sock-of fd))) (if (= s +net-sockets+) (sock-bad fd) (onet-answer (net-shutdown s (wrap 32 how))))))
(defposix ("shutdown" "_shutdown") (fd how) (sock-shutdown fd how))

;;; ---- options ----------------------------------------------------------------------------------
;;; The levels and names are FreeBSD's (sys/socket.h, netinet/in.h, netinet/tcp.h, netinet6/in6.h): SOL_SOCKET
;;; #xFFFF, IPPROTO_IP 0, IPPROTO_TCP 6, IPPROTO_IPV6 41; the console's own at SOL_SOCKET ([ANYPS5]
;;; core/libs/prx/libSceNet/Export.cpp's NET_SO_*): SO_NBIO #x1200 (the socket non-blocking: an int),
;;; SO_SNDTIMEO and SO_RCVTIMEO again as #x1105 and #x1106 (an int of microseconds, where #x1005 and #x1006
;;; take a struct timeval of 16 bytes), SO_CONNECTTIMEO #x1109, SO_ONESBCAST #x10000, SO_USECRYPTO #x20000,
;;; SO_USESIGNATURE #x40000 (taken, nothing done with them: no peer-to-peer link, no broadcast past the
;;; loopback). Each is the state's (Linux's) option where it has one. An option the console does not have
;;; is ENOPROTOOPT, as FreeBSD's sosetopt answers. A get of a SOL_SOCKET flag (a name under #x1000, linger
;;; apart) gives the flag's own bit when it is set, as FreeBSD's sogetopt gives so_options & name (AnyPS5's
;;; SO_REUSEADDR, SO_ACCEPTCONN and SO_OOBINLINE alike).

(defconstant +oopt-none+ #xFFFFFFFF)      ; no such option
(defconstant +oopt-ignored+ #xFFFFFFFE)   ; taken, nothing done
(defconstant +oopt-nbio+ #xFFFFFFFD)      ; SO_NBIO: the socket's non-blocking flag
(declaim (type u32 *oopt-said*))
(defparameter *oopt-said* 0)              ; an option the console does not have was said

;; (orbis-opt-table (level slevel) (name sname)... ...): the console's level and name -> the state's level
;; (high half) and name, or one of the markers above for :ignored and :nbio
(defmacro orbis-opt-table (&rest levels)
  `(cond
     ,@(mapcar (lambda (l)
                 `((= level ,(first (first l)))
                   (cond ,@(mapcar (lambda (o)
                                     `((= name ,(first o))
                                       ,(case (second o)
                                          (:ignored '+oopt-ignored+)
                                          (:nbio '+oopt-nbio+)
                                          (t (logior (ash (second (first l)) 16) (second o))))))
                                   (rest l))
                         (t +oopt-none+))))
               levels)
     (t +oopt-none+)))

(defun orbis-option (level name)
  (declare (type u32 level name))
  (orbis-opt-table
   ((#xFFFF 1) (#x2 30) (#x4 2) (#x8 9) (#x10 5) (#x20 6) (#x80 13) (#x100 10) (#x200 15) (#x800 :ignored)
    (#x1001 7) (#x1002 8) (#x1003 19) (#x1004 18) (#x1005 21) (#x1006 20) (#x1007 4) (#x1008 3) (#x1016 38)
    (#x1105 21) (#x1106 20) (#x1200 :nbio)
    (#x1109 :ignored) (#x10000 :ignored) (#x20000 :ignored) (#x40000 :ignored))
   ((0 0) (2 3) (3 1) (4 2) (9 32) (10 33) (11 34) (12 35) (13 36))
   ((6 6) (#x1 1) (#x2 2) (#x100 4) (#x200 5) (#x400 6) (#x4 :ignored) (#x8 :ignored))
   ((41 41) (4 16) (9 17) (10 18) (11 19) (12 20) (13 21) (27 26))))

(defun oopt-unknown (level name)
  "ENOPROTOOPT for an option the console does not have, said once with its level and name"
  (declare (type u64 level name))
  (when (= *oopt-said* 0)
    (setq *oopt-said* 1)
    (say 1 "kernel: socket option level " (hex level 1) " name " (hex name 1)
         " is not the console's: ENOPROTOOPT (said once)"))
  (kerr -42))

(defun sock-setopt (fd level name val len)
  "setsockopt of descriptor FD: option NAME of LEVEL, LEN bytes at VAL -> 0 or a kernel error"
  (declare (type u64 fd level name val len))
  (let ((s (sock-of fd)))
    (if (= s +net-sockets+)
        (sock-bad fd)
        (let* ((o (orbis-option (wrap 32 level) (wrap 32 name))) (l (ash o -16)) (nm (logand o #xFFFF))
               (k (if (>= o +oopt-nbio+) +net-opt-unknown+ (net-opt-kind l nm))))
          (declare (type u32 o l nm k))
          (cond ((= o +oopt-none+) (oopt-unknown level name))
                ((= val 0) (kerr -14))                                        ; EFAULT
                ((= o +oopt-ignored+) 0)
                ((= o +oopt-nbio+) (if (< len 4) (kerr -22) (net-set-nonblock s (b2i (/= (mem-read 32 val :le) 0)))))
                ((and (or (= k +net-opt-rcvtimeo+) (= k +net-opt-sndtimeo+)) (>= name #x1100))
                 (cond ((< len 4) (kerr -22))
                       ((logbitp 31 (mem-read 32 val :le)) (kerr -22))
                       (t (onet-answer (net-set-timeo s nm (mem-read 32 val :le))))))
                ((or (= k +net-opt-rcvtimeo+) (= k +net-opt-sndtimeo+))
                 (let ((r (net-timeval (wrap 32 (min len 16)) 16 (if (>= len 8) (sext 64 (mem-read 64 val :le)) 0)
                                       (if (>= len 16) (sext 64 (mem-read 64 (+ val 8) :le)) 0))))
                   (declare (type u32 r))
                   (onet-answer (if (= r +net-fail+) r (net-set-timeo s nm *net-opt-usec*)))))
                ((= k +net-opt-linger+)
                 (if (< len 8) (kerr -22) (onet-answer (net-set-linger s (mem-read 32 val :le) (mem-read 32 (+ val 4) :le)))))
                ((= k +net-opt-mreq+) (if (< len 8) (kerr -22) (onet-answer (net-setopt s l nm (mem-read 32 val :be)))))
                ((= k +net-opt-mreq6+) (if (< len 20) (kerr -22) (onet-answer (net-setopt s l nm 0))))
                ((< len 4) (kerr -22))
                ((= k +net-opt-addr4+) (onet-answer (net-setopt s l nm (mem-read 32 val :be))))
                (t (onet-answer (net-setopt s l nm (mem-read 32 val :le)))))))))

(defun sock-getopt (fd level name val lenp)
  "getsockopt of descriptor FD: option NAME of LEVEL into VAL, *LENP bytes at most (the length written
   back) -> 0 or a kernel error. A timeout is a struct timeval (#x1005, #x1006) or an int of microseconds
   (#x1105, #x1106); linger {on, seconds}; the pending error FreeBSD's number; the rest an int"
  (declare (type u64 fd level name val lenp))
  (let ((s (sock-of fd)))
    (cond
      ((= s +net-sockets+) (sock-bad fd))
      ((or (= val 0) (= lenp 0)) (kerr -14))
      (t
        (let* ((o (orbis-option (wrap 32 level) (wrap 32 name))) (l (ash o -16)) (nm (logand o #xFFFF))
               (k (if (>= o +oopt-nbio+) +net-opt-int+ (net-opt-kind l nm)))
               (r (cond ((= o +oopt-none+) 0)
                        ((= o +oopt-nbio+) (setq *net-opt-value* (net-nonblock s)) 0)
                        ((>= o +oopt-ignored+) (setq *net-opt-value* 0) 0)
                        (t (net-getopt s l nm))))
               (timeo (or (= k +net-opt-rcvtimeo+) (= k +net-opt-sndtimeo+)))
               (len (cond ((and timeo (>= name #x1100)) 4) (timeo 16) ((= k +net-opt-linger+) 8) (t 4)))
               (n (min len (mem-read 32 lenp :le)))
               (v (cond ((and timeo (>= name #x1100)) (min *net-opt-usec* #x7FFFFFFF))
                        ((= k +net-opt-error+) (if (= *net-opt-value* 0) 0 (onet-errno *net-opt-value*)))
                        ((= k +net-opt-addr4+) (bswap 32 *net-opt-value*))
                        ((and (= level #xFFFF) (< name #x1000) (/= name #x80)) (if (= *net-opt-value* 0) 0 name))
                        (t *net-opt-value*))))
          (declare (type u32 o l nm k r len n) (type u64 v))
          (cond ((= o +oopt-none+) (oopt-unknown level name))
                ((= r +net-fail+) (onet-answer r))
                (t (dotimes (i n)
                     (mem-write 8 (+ val i)
                                (cond ((= len 16) (ldb (byte 8 (* 8 (mod i 8)))
                                                       (if (< i 8) (floor *net-opt-usec* 1000000) (mod *net-opt-usec* 1000000))))
                                      ((= len 8) (ldb (byte 8 (* 8 (mod i 4))) (if (< i 4) v (net-linger-secs s))))
                                      (t (ldb (byte 8 (* 8 i)) v)))))
                   (mem-write 32 lenp n :le)
                   0)))))))

(defposix ("setsockopt" "_setsockopt") (fd level name val len) (sock-setopt fd level name val len))
(defposix ("getsockopt" "_getsockopt") (fd level name val lenp) (sock-getopt fd level name val lenp))

;;; ---- select -------------------------------------------------------------------------------------
;;; select(nfds, *readfds, *writefds, *exceptfds, *timeout): FreeBSD's fd_set (a bit for each descriptor, in
;;; 64-bit words; select(2)). A socket is ready to read with IN, a pending error or HUP, to write with OUT or a
;;; pending error, as FreeBSD's sopoll; a file of the game's, a writable mount's or the console is ready to
;;; read and to write; no descriptor has an exceptional condition. A set naming a descriptor that is not open
;;; is EBADF. None ready: the thread waits for a change of the network state, at most the timeout (a struct
;;; timeval; NULL for ever), then looks again; the sets are written only when the call returns.

(defun fdset-bit (set fd)
  (declare (type u64 set fd))
  (if (= set 0) 0 (ldb (byte 1 (logand fd 63)) (mem-read 64 (+ set (* 8 (ash fd -6))) :le))))

(defun fd-ready (fd kind)
  "1 when descriptor FD is ready for KIND (0 read, 1 write, 2 an exceptional condition)"
  (declare (type u64 fd kind))
  (let ((s (sock-of fd)))
    (if (< s +net-sockets+)
        (let ((e (net-events s)))
          (declare (type u32 e))
          (case kind
            (0 (b2i (/= (logand e (logior +net-pollin+ +net-pollerr+ +net-pollhup+)) 0)))
            (1 (b2i (/= (logand e (logior +net-pollout+ +net-pollerr+)) 0)))
            (t 0)))
        (if (= kind 2) 0 1))))

(defun select-scan (nfds rd wr ex write)
  "the ready descriptors of the three sets (each bit once); WRITE 1 puts the answer in the sets -> the
   count, or #xFFFFFFFF when a set names a descriptor that is not open"
  (declare (type u64 nfds rd wr ex write))
  (let ((n 0) (bad 0))
    (declare (type u64 n bad))
    (dotimes (w (ceiling nfds 64))
      (let ((ro 0) (wo 0) (eo 0))
        (declare (type u64 ro wo eo))
        (dotimes (b 64)
          (let ((fd (+ (* w 64) b)))
            (declare (type u64 fd))
            (when (< fd nfds)
              (let ((r (fdset-bit rd fd)) (x (fdset-bit wr fd)) (e (fdset-bit ex fd)))
                (declare (type u64 r x e))
                (when (/= (logior r x e) 0)
                  (if (not (or (< fd 3) (fd-ok fd)))
                      (setq bad 1)
                      (progn
                        (when (and (= r 1) (= (fd-ready fd 0) 1)) (setq ro (logior ro (ash 1 b)) n (+ n 1)))
                        (when (and (= x 1) (= (fd-ready fd 1) 1)) (setq wo (logior wo (ash 1 b)) n (+ n 1)))
                        (when (and (= e 1) (= (fd-ready fd 2) 1)) (setq eo (logior eo (ash 1 b)) n (+ n 1))))))))))
        (when (= write 1)
          (unless (= rd 0) (mem-write 64 (+ rd (* 8 w)) ro :le))
          (unless (= wr 0) (mem-write 64 (+ wr (* 8 w)) wo :le))
          (unless (= ex 0) (mem-write 64 (+ ex (* 8 w)) eo :le)))))
    (if (= bad 1) #xFFFFFFFF n)))

(defposix ("select" "_select") (nfds rd wr ex tv)
  (let* ((n (min (wrap 32 nfds) 1024))
         (usec (if (= tv 0) 0 (+ (* 1000000 (mem-read 64 tv :le)) (mem-read 64 (+ tv 8) :le))))
         (ready (select-scan n rd wr ex 0)))
    (declare (type u64 n usec ready))
    (cond ((logbitp 31 nfds) (kerr -22))
          ((= ready #xFFFFFFFF) (kerr -9))
          ((or (> ready 0) (and (/= tv 0) (= usec 0)) (= (thread-timed-out-p) 1))
           (onet-woken)
           (select-scan n rd wr ex 1))
          ((= (thread-block +wait-net+ 0 usec) 1) 0)
          (t (select-scan n rd wr ex 1)))))

;;; ---- addresses as text ------------------------------------------------------------------------------
;;; inet_pton(af, src, dst) (POSIX, FreeBSD's inet_pton(3)): AF_INET (2): four decimal parts of 0..255,
;;; dotted, no part with a leading zero; AF_INET6 (28): RFC 4291's text forms (2.2): eight groups of at most
;;; four hexadecimal digits, one "::" for a run of zero groups, an IPv4 address in the last 32 bits. 1 and
;;; the address in network order at DST; 0 when SRC is not an address of that family (DST untouched);
;;; another family: -1, EAFNOSUPPORT. [RFC4291]

(defun hex-digit (c)
  "the value of the hexadecimal digit C, or 16"
  (declare (type u64 c))
  (cond ((and (>= c 48) (<= c 57)) (- c 48))
        ((and (>= c 97) (<= c 102)) (- c 87))
        ((and (>= c 65) (<= c 70)) (- c 55))
        (t 16)))

(defun inet4-parse (src dst)
  "the dotted IPv4 address at SRC (to its NUL) -> 1 and the 4 bytes at DST, or 0"
  (declare (type u64 src dst))
  (let ((parts 0) (val 0) (digits 0) (ok 1) (a 0) (i 0) (more 1))
    (declare (type u64 parts val digits ok a i more))
    (loop while (= more 1)
          do (let ((c (mem-read 8 (+ src i))))
               (declare (type u64 c))
               (cond ((and (>= c 48) (<= c 57))
                      (when (and (= digits 1) (= val 0)) (setq ok 0))          ; a leading zero
                      (setq val (+ (* val 10) (- c 48)) digits (+ digits 1))
                      (when (or (> val 255) (> digits 3)) (setq ok 0)))
                     ((or (= c 46) (= c 0))
                      (if (or (= digits 0) (>= parts 4))
                          (setq ok 0)
                          (setq a (logior (ash a 8) val) parts (+ parts 1) val 0 digits 0))
                      (when (= c 0) (setq more 0)))
                     (t (setq ok 0)))
               (when (= ok 0) (setq more 0))
               (setq i (+ i 1))))
    (if (and (= ok 1) (= parts 4))
        (progn (mem-write 32 dst a :be) 1)
        0)))

(defun inet6-parse (src dst)
  "the IPv6 address at SRC (to its NUL) -> 1 and the 16 bytes at DST, or 0"
  (declare (type u64 src dst))
  (let* ((top *stage-top*) (buf (stage-alloc 16)) (tp 0) (colonp -1) (val 0) (digits 0) (ok 1) (i 0) (more 1)
         (tok 0))
    (declare (type u64 tp val digits ok i more tok) (type (signed-byte 64) colonp))
    (guest-zero buf 16)
    ;; a leading ':' only as "::"
    (when (= (mem-read 8 src) 58)
      (if (= (mem-read 8 (+ src 1)) 58) (setq i 1) (setq ok 0 more 0)))
    (setq tok i)
    (loop while (= more 1)
          do (let* ((c (mem-read 8 (+ src i))) (h (hex-digit c)))
               (declare (type u64 c h))
               (cond ((< h 16)
                      (setq val (logior (ash val 4) h) digits (+ digits 1))
                      (when (> digits 4) (setq ok 0)))
                     ((= c 58)
                      (setq tok (+ i 1))
                      (cond ((= digits 0) (if (>= colonp 0) (setq ok 0) (setq colonp tp)))
                            ((= (mem-read 8 (+ src i 1)) 0) (setq ok 0))
                            ((> (+ tp 2) 16) (setq ok 0))
                            (t (mem-write 16 (+ buf tp) val :be) (setq tp (+ tp 2) val 0 digits 0))))
                     ((and (= c 46) (<= (+ tp 4) 16))
                      (if (= (inet4-parse (+ src tok) (+ buf tp)) 1)
                          (setq tp (+ tp 4) digits 0 more 0)
                          (setq ok 0)))
                     ((= c 0)
                      (when (> digits 0)
                        (if (> (+ tp 2) 16)
                            (setq ok 0)
                            (progn (mem-write 16 (+ buf tp) val :be) (setq tp (+ tp 2)))))
                      (setq more 0))
                     (t (setq ok 0)))
               (when (= ok 0) (setq more 0))
               (setq i (+ i 1))))
    ;; "::" stands for the zero groups that make it 16 bytes
    (when (and (= ok 1) (>= colonp 0))
      (if (= tp 16)
          (setq ok 0)
          (let ((n (- tp colonp)))
            (declare (type u64 n))
            (dotimes (k n)
              (mem-write 8 (+ buf (- 15 k)) (mem-read 8 (+ buf (- tp 1 k))))
              (mem-write 8 (+ buf (- tp 1 k)) 0))
            (setq tp 16))))
    (let ((r (if (and (= ok 1) (= tp 16)) (progn (guest-move (wrap 32 dst) buf 16) 1) 0)))
      (setq *stage-top* top)
      r)))

(defhle "libScePosix" "inet_pton" :ret :i32 :args ((af :i32) (src :addr) (dst :addr))
  (case (wrap 32 af)
    (2 (inet4-parse src dst))
    (28 (inet6-parse src dst))
    (t (set-errno 47) #xFFFFFFFFFFFFFFFF)))
