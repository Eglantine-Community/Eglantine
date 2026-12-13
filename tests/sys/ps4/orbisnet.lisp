;; libkernel's BSD sockets on the network state's loopback (the run's --net loop), through the HLE's own
;; functions with their arguments in the guest's registers, lowered to C: a stream listener on 127.0.0.1, a
;; connect from one thread, the accept, bytes both ways, poll of the two ends, close; a datagram socket that
;; sends to itself; the refusals (EBADF, ENOTSOCK, EAFNOSUPPORT, a port nobody listens on). One thread: a call
;; that would block is made non-blocking by MSG_DONTWAIT, so it answers EAGAIN (35) instead of waiting. Each
;; line: the call, RAX, and errno when it is -1.
(in-package :os.orbis)

(defconstant +t-mem+ #x00100000)

(defun t-say (label)
  "LABEL, RAX, and errno when RAX is -1 -> RAX"
  (host-write-string label) (host-write-string " ") (host-write-hex (gpr 0) 1)
  (when (= (gpr 0) #xFFFFFFFFFFFFFFFF)
    (host-write-string " errno ") (host-write-dec (mem-read 32 (errno-ea) :le)))
  (host-newline)
  (gpr 0))

(defmacro t-call (label f a0 a1 a2 a3 a4 a5)
  "run the HLE function named F with the arguments in RDI, RSI, RDX, RCX, R8 and R9; say LABEL, RAX
   and errno after -1 -> RAX"
  (let ((cpu (gensym "CPU")))
    `(progn
       (setf (gpr 7) ,a0 (gpr 6) ,a1 (gpr 2) ,a2 (gpr 1) ,a3 (gpr 8) ,a4 (gpr 9) ,a5 (gpr 0) #xDEAD)
       (mem-write 32 (errno-ea) 0 :le)
       (let ((,cpu *cpu*)) (,f ,cpu))
       (t-say ,label))))

(defun t-sa (at port)
  "a sockaddr_in of 127.0.0.1 and PORT at AT -> AT"
  (declare (type u64 at port))
  (guest-zero (wrap 32 at) 16)
  (mem-write 8 at 16) (mem-write 8 (+ at 1) 2) (mem-write 16 (+ at 2) port :be) (mem-write 32 (+ at 4) #x7F000001 :be)
  at)

(define-entry main "main" ()
  (stage-reset)
  (setq *net-mode* +net-mode-loop+)
  (onet-reset)
  (let* ((sa (+ +t-mem+ #x100)) (peer (+ +t-mem+ #x200)) (len (+ +t-mem+ #x300)) (buf (+ +t-mem+ #x400))
         (fds (+ +t-mem+ #x500)) (name (+ +t-mem+ #x600))
         (l (t-call "socket stream" hle/__sys_socketex name 2 1 0 0 0)))
    (t-call "bind 127.0.0.1:7000" hle/bind l (t-sa sa 7000) 16 0 0 0)
    (t-call "listen" hle/listen l 4 0 0 0 0)
    (mem-write 32 len 16 :le)
    (t-call "getsockname" hle/getsockname l peer len 0 0 0)
    (host-write-string "  port ") (host-write-dec (mem-read 16 (+ peer 2) :be)) (host-newline)
    (let ((c (t-call "socket stream" hle/__sys_socketex name 2 1 0 0 0)))
      (t-call "connect 127.0.0.1:7000" hle/connect c (t-sa sa 7000) 16 0 0 0)
      (mem-write 32 len 16 :le)
      (let ((a (t-call "accept" hle/accept l peer len 0 0 0)))
        (host-write-string "  peer port nonzero ") (host-write-dec (if (= (mem-read 16 (+ peer 2) :be) 0) 0 1))
        (host-newline)
        (put-literal buf "hello")
        (t-call "sendto c 5" hle/sendto c buf 5 0 0 0)
        ;; the pollfd array: the accepted end and the connecting one, both asked for POLLIN
        (mem-write 32 fds a :le) (mem-write 16 (+ fds 4) 1 :le)
        (mem-write 32 (+ fds 8) c :le) (mem-write 16 (+ fds 12) 1 :le)
        (t-call "poll, 0 ms" hle/poll fds 2 0 0 0 0)
        (host-write-string "  revents ") (host-write-hex (mem-read 16 (+ fds 6) :le) 1)
        (host-write-string " ") (host-write-hex (mem-read 16 (+ fds 14) :le) 1) (host-newline)
        (guest-zero (wrap 32 buf) 16)
        (t-call "recvfrom a" hle/recvfrom a buf 16 0 0 0)
        (host-write-bytes (wrap 32 buf) 5) (host-newline)
        (t-call "recvfrom a again, MSG_DONTWAIT" hle/recvfrom a buf 16 #x80 0 0)
        (t-call "close c" hle/close c 0 0 0 0 0)
        (t-call "recvfrom a after the close" hle/recvfrom a buf 16 #x80 0 0)
        (t-call "close a" hle/close a 0 0 0 0 0)))
    (t-call "close l" hle/close l 0 0 0 0 0)
    (let ((d (t-call "socket dgram" hle/__sys_socketex name 2 2 0 0 0)))
      (t-call "bind 127.0.0.1:7001" hle/bind d (t-sa sa 7001) 16 0 0 0)
      (put-literal buf "dgram")
      (t-call "sendto itself 5" hle/sendto d buf 5 0 (t-sa sa 7001) 16)
      (guest-zero (wrap 32 buf) 16)
      (mem-write 32 len 16 :le)
      (t-call "recvfrom" hle/recvfrom d buf 16 0 peer len)
      (host-write-bytes (wrap 32 buf) 5)
      (host-write-string " from port ") (host-write-dec (mem-read 16 (+ peer 2) :be)) (host-newline)
      (t-call "close d" hle/close d 0 0 0 0 0))
    (t-call "socket AF_INET6 (no HLE: EAFNOSUPPORT)" hle/__sys_socketex name 28 1 0 0 0)
    (let ((c (t-call "socket stream" hle/__sys_socketex name 2 1 0 0 0)))
      (t-call "connect 127.0.0.1:7002 (nobody listens)" hle/connect c (t-sa sa 7002) 16 0 0 0)
      (t-call "close" hle/close c 0 0 0 0 0))
    (t-call "bind 40 (no descriptor)" hle/bind 40 (t-sa sa 7003) 16 0 0 0)
    (t-call "bind 1 (not a socket)" hle/bind 1 (t-sa sa 7003) 16 0 0 0))
  nil)
#-ctil (main)
