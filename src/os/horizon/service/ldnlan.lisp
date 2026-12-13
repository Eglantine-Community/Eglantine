;;;; ldnlan.lisp - ldn's LAN: ldn_mitm's protocol between consoles, over the network state's sockets.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;; Copyright 2026 the ScarletNX contributors
;;;; Ported from ScarletNX's src/common/network/net_ldn.c and net_ldn.h
;;;; ([SCARLETNX]), which speak ldn_mitm's protocol on the LAN.
;;;;
;;;; Each ldn:u object (a slot of ldn.lisp) has its network here: the
;;;; NetworkInfo of the network it hosts or joined (*LDN-NET*) and each
;;;; node's changes since the last read (*LDN-UPD*). On `--net lan' and
;;;; `host' (ldn.lisp's Initialize) the slot also has a transport on the
;;;; state's sockets (src/lib/net.lisp), as ScarletNX's snx_ldn_open has it:
;;;;
;;;;   * The console's address A, of the host's interface or 127.0.0.N.
;;;;     A stream listener at A:11452 (backlog 7). A datagram socket at
;;;;     A:11452 and, when the host lets it bind one, another at the
;;;;     subnet's broadcast address (each SO_REUSEADDR and SO_BROADCAST).
;;;;     The listener's bind tells a console that A is taken (EADDRINUSE).
;;;;   * A frame: a header of 12 bytes (the magic 0x11451400, the type, 1
;;;;     when the payload is packed, the coded length and the packed size,
;;;;     little-endian u16 each, 2 zeros), then the payload, at most 2048
;;;;     bytes in all. Packed is ldn_mitm's run-length code: a zero byte is
;;;;     followed by how many more zeros it stands for (up to 255), used
;;;;     when it is shorter. The types: SCAN 0, SCAN_RESPONSE 1, CONNECT 2,
;;;;     SYNC_NETWORK 3.
;;;;   * A scan sends SCAN to the subnet's broadcast address. A host answers
;;;;     with SCAN_RESPONSE, its NetworkInfo, to the sender. The scanner
;;;;     keeps 16 networks at most, one for each BSSID; the scan's end gives
;;;;     the ones that its filter takes and whose node 0 has a user name.
;;;;   * A station opens a stream to node 0's address at 11452 and sends
;;;;     CONNECT with its NodeInfo (its address in host order, the MAC
;;;;     02:00 and its address, connected, its user name and version). The
;;;;     host puts it in the first node of 1 to 7 that is free, marks the
;;;;     node CONNECT, and sends SYNC_NETWORK (its NetworkInfo) to each
;;;;     station. A station that leaves (its stream ends) frees its node,
;;;;     marked DISCONNECT, and the host syncs again. A station is connected
;;;;     at its first SYNC_NETWORK, and the end of its stream is the host
;;;;     going away.
;;;;
;;;; Where the kit is not ScarletNX:
;;;;
;;;;   * On loop addresses (ldn.lisp's --ldn-addr loop, and on a host with
;;;;     no interface) a scan sends SCAN to each of 127.0.0.1 to 127.0.0.8
;;;;     but its own, not to 127.255.255.255: each console then hears it on
;;;;     its own address, also on a host whose sockets do not share a port.
;;;;     A ninth console on one host is not found. The datagram socket at
;;;;     the broadcast address is still there, for a ScarletNX console's
;;;;     scan.
;;;;   * No call waits: the transport moves at each services' tick when the
;;;;     state says that a socket changed (ldn.lisp's LDN-TICK). A frame
;;;;     that a stream cannot take whole (its send would block) ends the
;;;;     session.
;;;;   * The listener takes no SO_REUSEADDR: on Windows the option lets a
;;;;     second socket take a port in use, so two consoles on one host would
;;;;     share an address. A port that a closed session left in TIME_WAIT is
;;;;     then in use for a minute: a console on loop addresses takes the next
;;;;     one, a console on the interface's address has none (NoIpAddress).
;;;;   * No Eden room (ScarletNX's ldn=room).

(in-package :os.horizon.service)

(defconstant ldn-max 4)                            ; the objects at once
(defconstant ldn-info 1152)                        ; nn::ldn::NetworkInfo's bytes
(defconstant ldn-nodes 8)
(defconstant ldn-node #x40)                        ; nn::ldn::NodeInfo's bytes
(defconstant ldn-advertise-max 384)
(defconstant ldn-user-name 33)
;; NetworkInfo's fields (net_ldn.h's SnxLdnNetworkInfo)
(defconstant ldn-i-scene #xA)
(defconstant ldn-i-session #x10)
(defconstant ldn-i-bssid #x20)
(defconstant ldn-i-ssid-length #x26)
(defconstant ldn-i-ssid #x27)
(defconstant ldn-i-channel #x48)
(defconstant ldn-i-link-level #x4A)
(defconstant ldn-i-network-type #x4B)
(defconstant ldn-i-security #x50)
(defconstant ldn-i-security-mode #x60)
(defconstant ldn-i-node-count-max #x66)
(defconstant ldn-i-node-count #x67)
(defconstant ldn-i-nodes #x68)                     ; 8 nodes of 0x40: ipv4, mac, id, connected, name, version
(defconstant ldn-i-advertise-size #x26A)
(defconstant ldn-i-advertise #x26C)
;; a node's fields
(defconstant ldn-n-id #xA)
(defconstant ldn-n-connected #xB)
(defconstant ldn-n-name #xC)
(defconstant ldn-n-version #x2E)
;; the updates of a node (GetNetworkInfoLatestUpdate)
(defconstant ldn-upd-connect 1)
(defconstant ldn-upd-disconnect 2)

(defconstant ldn-eaddrinuse 98)                    ; the state's error numbers (Linux's) that ldn reads
(defconstant ldn-enobufs 105)
(defconstant ldn-einprogress 115)
(defconstant ldn-port 11452)
(defconstant ldn-magic #x11451400)
(defconstant ldn-header 12)
(defconstant ldn-frame-max 2048)
(defconstant ldn-f-scan 0)
(defconstant ldn-f-scan-response 1)
(defconstant ldn-f-connect 2)
(defconstant ldn-f-sync 3)
(defconstant ldn-stations 7)
(defconstant ldn-streams 8)                        ; a slot's streams: 7 stations, then its own to a host
(defconstant ldn-client 7)
(defconstant ldn-scan-most 16)
(defconstant ldn-loop-most 8)                      ; the 127.0.0.N that a scan on loop addresses asks
(defconstant ldn-no-sock +net-sockets+)
(defconstant ldn-role-none 0)
(defconstant ldn-role-host 1)
(defconstant ldn-role-station 2)
(defconstant ldn-dgram (* ldn-max ldn-streams))     ; the receive area of a datagram, after the streams'
(defconstant ldn-rx-size (* (+ ldn-dgram 1) ldn-frame-max))
(defconstant ldn-scan-size (* ldn-max ldn-scan-most ldn-info))
;; the bits of LDN-LAN-POLL's answer
(defconstant ldn-poll-changed 1)
(defconstant ldn-poll-host-gone 4)

(declaim (type (simple-array (unsigned-byte 8) (4608)) *ldn-net*)
         (type (simple-array (unsigned-byte 8) (32)) *ldn-upd*)
         (type (simple-array (unsigned-byte 8) (4)) *ldn-lan* *ldn-role* *ldn-sweep* *ldn-connected* *ldn-hello*
               *ldn-scanning*)
         (type (simple-array (unsigned-byte 32) (4)) *ldn-a4* *ldn-mask* *ldn-uu* *ldn-ub* *ldn-listen* *ldn-nscan*)
         (type (simple-array (unsigned-byte 32) (32)) *ldn-st* *ldn-rxn*)
         (type (simple-array (unsigned-byte 8) (28)) *ldn-st-node*)
         (type (simple-array (unsigned-byte 8) (256)) *ldn-me*)
         (type (simple-array (unsigned-byte 8) (2048)) *ldn-pay* *ldn-tx*)
         (type (simple-array (unsigned-byte 8) (67584)) *ldn-rx*)
         (type (simple-array (unsigned-byte 8) (73728)) *ldn-scan*)
         (type (unsigned-byte 32) *ldn-f-type* *ldn-f-size* *ldn-f-used*))
(defparameter *ldn-net* (make-array 4608 :element-type '(unsigned-byte 8) :initial-element 0))
(defparameter *ldn-upd* (make-array 32 :element-type '(unsigned-byte 8) :initial-element 0))
(defparameter *ldn-lan* (make-array 4 :element-type '(unsigned-byte 8) :initial-element 0))     ; 1: a transport
(defparameter *ldn-role* (make-array 4 :element-type '(unsigned-byte 8) :initial-element 0))
(defparameter *ldn-sweep* (make-array 4 :element-type '(unsigned-byte 8) :initial-element 0))   ; 1: loop addresses
(defparameter *ldn-connected* (make-array 4 :element-type '(unsigned-byte 8) :initial-element 0))
(defparameter *ldn-hello* (make-array 4 :element-type '(unsigned-byte 8) :initial-element 0))   ; 1: CONNECT not sent
(defparameter *ldn-scanning* (make-array 4 :element-type '(unsigned-byte 8) :initial-element 0))
(defparameter *ldn-a4* (make-array 4 :element-type '(unsigned-byte 32) :initial-element #x7F000001))
(defparameter *ldn-mask* (make-array 4 :element-type '(unsigned-byte 32) :initial-element #xFF000000))
(defparameter *ldn-uu* (make-array 4 :element-type '(unsigned-byte 32) :initial-element ldn-no-sock))
(defparameter *ldn-ub* (make-array 4 :element-type '(unsigned-byte 32) :initial-element ldn-no-sock))
(defparameter *ldn-listen* (make-array 4 :element-type '(unsigned-byte 32) :initial-element ldn-no-sock))
(defparameter *ldn-nscan* (make-array 4 :element-type '(unsigned-byte 32) :initial-element 0))
;; each slot's 8 streams (7 stations, then the client), and the node of each station
(defparameter *ldn-st* (make-array 32 :element-type '(unsigned-byte 32) :initial-element ldn-no-sock))
(defparameter *ldn-rxn* (make-array 32 :element-type '(unsigned-byte 32) :initial-element 0))
(defparameter *ldn-st-node* (make-array 28 :element-type '(unsigned-byte 8) :initial-element 0))
(defparameter *ldn-me* (make-array 256 :element-type '(unsigned-byte 8) :initial-element 0))   ; a station's NodeInfo
(defparameter *ldn-pay* (make-array 2048 :element-type '(unsigned-byte 8) :initial-element 0))
(defparameter *ldn-tx* (make-array 2048 :element-type '(unsigned-byte 8) :initial-element 0))
(defparameter *ldn-rx* (make-array 67584 :element-type '(unsigned-byte 8) :initial-element 0))
(defparameter *ldn-scan* (make-array 73728 :element-type '(unsigned-byte 8) :initial-element 0))
(defparameter *ldn-f-type* 0)
(defparameter *ldn-f-size* 0)
(defparameter *ldn-f-used* 0)

(defun ldn-net-put (s off n v)
  "N bytes of V, little-endian, at OFF of slot S's network"
  (declare (type (unsigned-byte 32) s off n) (type (unsigned-byte 64) v))
  (dotimes (i n) (setf (aref *ldn-net* (+ (* s ldn-info) off i)) (ldb (byte 8 (* 8 i)) v)))
  nil)

(defun ldn-net-get (s off)
  (declare (type (unsigned-byte 32) s off))
  (aref *ldn-net* (+ (* s ldn-info) off)))

(defun ldn-ip-octet (s i)
  "octet I (0 first, as written) of slot S's address"
  (declare (type (unsigned-byte 32) s i))
  (ldb (byte 8 (* 8 (- 3 i))) (aref *ldn-a4* s)))

(defun ldn-forget (s)
  "slot S with no transport: its sockets are the state's to close (a reset of the state closed them)"
  (declare (type (unsigned-byte 32) s))
  (setf (aref *ldn-lan* s) 0 (aref *ldn-role* s) ldn-role-none (aref *ldn-connected* s) 0 (aref *ldn-hello* s) 0
        (aref *ldn-scanning* s) 0 (aref *ldn-uu* s) ldn-no-sock (aref *ldn-ub* s) ldn-no-sock
        (aref *ldn-listen* s) ldn-no-sock)
  (dotimes (k ldn-streams)
    (setf (aref *ldn-st* (+ (* s ldn-streams) k)) ldn-no-sock (aref *ldn-rxn* (+ (* s ldn-streams) k)) 0))
  (dotimes (k ldn-stations) (setf (aref *ldn-st-node* (+ (* s ldn-stations) k)) 0))
  nil)

;;; ---- frames ------------------------------------------------------------------------------------

(defun ldn-frame (type n)
  "a frame of TYPE around the first N bytes of *LDN-PAY*, into *LDN-TX* -> its length, 0 when it cannot be one"
  (declare (type (unsigned-byte 32) type n))
  (if (> n (- ldn-frame-max ldn-header))
      0
      (let ((i 0) (o ldn-header) (over 0))
        (declare (type (unsigned-byte 32) i o over))
        (loop while (and (< i n) (= over 0))
              do (let ((b (aref *ldn-pay* i)))
                   (setq i (+ i 1))
                   (if (>= o ldn-frame-max)
                       (setq over 1)
                       (progn
                         (setf (aref *ldn-tx* o) b)
                         (setq o (+ o 1))
                         (when (= b 0)
                           (let ((c 0))
                             (declare (type (unsigned-byte 32) c))
                             (loop while (and (< i n) (= (aref *ldn-pay* i) 0) (< c 255))
                                   do (setq c (+ c 1) i (+ i 1)))
                             (if (>= o ldn-frame-max)
                                 (setq over 1)
                                 (progn (setf (aref *ldn-tx* o) c) (setq o (+ o 1))))))))))
        (let ((packed (if (and (= over 0) (< (- o ldn-header) n)) 1 0)))
          (declare (type (unsigned-byte 32) packed))
          (when (= packed 0)
            (dotimes (k n) (setf (aref *ldn-tx* (+ ldn-header k)) (aref *ldn-pay* k)))
            (setq o (+ ldn-header n)))
          (dotimes (k 4) (setf (aref *ldn-tx* k) (ldb (byte 8 (* 8 k)) ldn-magic)))
          (setf (aref *ldn-tx* 4) type (aref *ldn-tx* 5) packed
                (aref *ldn-tx* 6) (ldb (byte 8 0) (- o ldn-header)) (aref *ldn-tx* 7) (ldb (byte 8 8) (- o ldn-header))
                (aref *ldn-tx* 8) (if (= packed 1) (ldb (byte 8 0) n) 0)
                (aref *ldn-tx* 9) (if (= packed 1) (ldb (byte 8 8) n) 0)
                (aref *ldn-tx* 10) 0 (aref *ldn-tx* 11) 0)
          o))))

(defun ldn-rx16 (at)
  (declare (type (unsigned-byte 32) at))
  (logior (aref *ldn-rx* at) (ash (aref *ldn-rx* (+ at 1)) 8)))

(defun ldn-unframe (base avail)
  "the frame at BASE of *LDN-RX*, of which AVAIL bytes came -> 1: its type in *LDN-F-TYPE*, its payload in
   *LDN-PAY* (*LDN-F-SIZE* bytes), its length in *LDN-F-USED*; 0 when the rest of it has not come; 2 for bytes
   that are no frame"
  (declare (type (unsigned-byte 32) base avail))
  (cond
    ((< avail ldn-header) 0)
    ((/= (logior (ldn-rx16 base) (ash (ldn-rx16 (+ base 2)) 16)) ldn-magic) 2)
    (t
      (let* ((len (ldn-rx16 (+ base 6))) (total (+ ldn-header len)) (at (+ base ldn-header)))
        (declare (type (unsigned-byte 32) len total at))
        (cond
          ((> total ldn-frame-max) 2)
          ((< avail total) 0)
          ((= (aref *ldn-rx* (+ base 5)) 0)
           (dotimes (k len) (setf (aref *ldn-pay* k) (aref *ldn-rx* (+ at k))))
           (setq *ldn-f-type* (aref *ldn-rx* (+ base 4)) *ldn-f-size* len *ldn-f-used* total)
           1)
          (t
            (let ((i 0) (o 0) (bad 0))
              (declare (type (unsigned-byte 32) i o bad))
              (loop while (and (< i len) (= bad 0))
                    do (let ((b (aref *ldn-rx* (+ at i))))
                         (setq i (+ i 1))
                         (cond ((>= o ldn-frame-max) (setq bad 1))
                               (t (setf (aref *ldn-pay* o) b)
                                  (setq o (+ o 1))
                                  (when (= b 0)
                                    (if (>= i len)
                                        (setq bad 1)
                                        (let ((c (aref *ldn-rx* (+ at i))))
                                          (setq i (+ i 1))
                                          (dotimes (k c)
                                            (if (>= o ldn-frame-max)
                                                (setq bad 1)
                                                (progn (setf (aref *ldn-pay* o) 0) (setq o (+ o 1))))))))))))
              (if (or (= bad 1) (= o 0) (/= o (ldn-rx16 (+ base 8))))
                  2
                  (progn (setq *ldn-f-type* (aref *ldn-rx* (+ base 4)) *ldn-f-size* o *ldn-f-used* total) 1)))))))))

;;; ---- the sockets -------------------------------------------------------------------------------

(defun ldn-send (id len to)
  "the first LEN bytes of *LDN-TX* on socket ID, to the call's address when TO is 1 -> T when each went"
  (declare (type (unsigned-byte 32) id len to))
  (let* ((top *stage-top*) (flat (stage-alloc ldn-frame-max)) (sent 0) (more (if (= flat 0) 0 1)))
    (declare (type (unsigned-byte 32) top flat sent more))
    (unless (= flat 0)
      (dotimes (k len) (mem-write 8 (+ flat k) (aref *ldn-tx* k))))
    (loop while (and (= more 1) (< sent len))
          do (let ((r (net-send id (+ flat sent) (- len sent) 0 to)))
               (declare (type (unsigned-byte 32) r))
               (if (or (= r +net-fail+) (= r 0)) (setq more 0) (setq sent (+ sent r)))))
    (setq *stage-top* top)
    (= sent len)))

(defun ldn-readable-p (id)
  "T when socket ID has something to read: bytes, a connection, its end or an error"
  (declare (type (unsigned-byte 32) id))
  (/= (logand (net-events id) (logior +net-pollin+ +net-pollerr+ +net-pollhup+)) 0))

(defun ldn-recv (id region have)
  "what socket ID holds, after the HAVE bytes of receive area REGION of *LDN-RX* -> the count (0 at a stream's
   end), +NET-FAIL+ when nothing came or the socket failed (*NET-ERROR*); the sender in the call's address"
  (declare (type (unsigned-byte 32) id region have))
  (let* ((top *stage-top*) (flat (stage-alloc ldn-frame-max))
         (r (if (= flat 0) (progn (setq *net-error* ldn-enobufs) +net-fail+) (net-recv id flat (- ldn-frame-max have) 0))))
    (declare (type (unsigned-byte 32) top flat r))
    (unless (= r +net-fail+)
      (dotimes (i r) (setf (aref *ldn-rx* (+ (* region ldn-frame-max) have i)) (mem-read 8 (+ flat i)))))
    (setq *stage-top* top)
    r))

(defun ldn-udp (a4)
  "a datagram socket at A4:11452, SO_REUSEADDR and SO_BROADCAST -> its id, LDN-NO-SOCK with *NET-ERROR*"
  (declare (type (unsigned-byte 32) a4))
  (let ((u (net-open +net-inet+ +net-dgram+ 0)))
    (declare (type (unsigned-byte 32) u))
    (if (= u +net-fail+)
        ldn-no-sock
        (progn (net-setopt u +net-sol-socket+ 2 1)
               (net-setopt u +net-sol-socket+ 6 1)
               (net-addr-v4 a4 ldn-port)
               (if (= (net-bind u) +net-fail+)
                   (let ((e *net-error*)) (net-close u) (setq *net-error* e) ldn-no-sock)
                   u)))))

(defun ldn-lan-open (s a4 mask sweep)
  "slot S's transport at A4 (its subnet MASK; SWEEP 1 for loop addresses) -> 0, or the error of the first socket
   that failed (EADDRINUSE: another console has A4)"
  (declare (type (unsigned-byte 32) s a4 mask sweep))
  (let ((l (net-open +net-inet+ +net-stream+ 0)))
    (declare (type (unsigned-byte 32) l))
    (if (= l +net-fail+)
        *net-error*
        (progn
          (net-addr-v4 a4 ldn-port)
          (if (or (= (net-bind l) +net-fail+) (= (net-listen l ldn-stations) +net-fail+))
              (let ((e *net-error*)) (net-close l) e)
              (let ((u (ldn-udp a4)))
                (declare (type (unsigned-byte 32) u))
                (if (= u ldn-no-sock)
                    (let ((e *net-error*)) (net-close l) e)
                    (progn
                      (ldn-forget s)
                      (setf (aref *ldn-listen* s) l (aref *ldn-uu* s) u
                            ;; a host that cannot bind a broadcast address has none, as ScarletNX's
                            (aref *ldn-ub* s) (ldn-udp (logior a4 (logxor mask #xFFFFFFFF)))
                            (aref *ldn-a4* s) a4 (aref *ldn-mask* s) mask (aref *ldn-sweep* s) sweep
                            (aref *ldn-lan* s) 1)
                      0))))))))

(defun ldn-close-stream (s k)
  (declare (type (unsigned-byte 32) s k))
  (let ((x (+ (* s ldn-streams) k)))
    (declare (type (unsigned-byte 32) x))
    (unless (= (aref *ldn-st* x) ldn-no-sock) (net-close (aref *ldn-st* x)))
    (setf (aref *ldn-st* x) ldn-no-sock (aref *ldn-rxn* x) 0)
    (when (< k ldn-stations) (setf (aref *ldn-st-node* (+ (* s ldn-stations) k)) 0)))
  nil)

(defun ldn-lan-close (s)
  "slot S's transport closed"
  (declare (type (unsigned-byte 32) s))
  (when (= (aref *ldn-lan* s) 1)
    (dotimes (k ldn-streams) (ldn-close-stream s k))
    (unless (= (aref *ldn-uu* s) ldn-no-sock) (net-close (aref *ldn-uu* s)))
    (unless (= (aref *ldn-ub* s) ldn-no-sock) (net-close (aref *ldn-ub* s)))
    (unless (= (aref *ldn-listen* s) ldn-no-sock) (net-close (aref *ldn-listen* s)))
    (ldn-forget s))
  nil)

;;; ---- the host ----------------------------------------------------------------------------------

(defun ldn-pay-net (s)
  "slot S's NetworkInfo into *LDN-PAY*"
  (declare (type (unsigned-byte 32) s))
  (dotimes (i ldn-info) (setf (aref *ldn-pay* i) (aref *ldn-net* (+ (* s ldn-info) i))))
  nil)

(defun ldn-sync (s)
  "slot S's network to each station that has a node"
  (declare (type (unsigned-byte 32) s))
  (ldn-pay-net s)
  (let ((n (ldn-frame ldn-f-sync ldn-info)))
    (declare (type (unsigned-byte 32) n))
    (dotimes (k ldn-stations)
      (let ((id (aref *ldn-st* (+ (* s ldn-streams) k))))
        (declare (type (unsigned-byte 32) id))
        (when (and (/= id ldn-no-sock) (/= (aref *ldn-st-node* (+ (* s ldn-stations) k)) 0))
          (ldn-send id n 0)))))
  nil)

(defun ldn-node-join (s k)
  "the CONNECT in *LDN-PAY* from station K of host slot S -> 1, its node taken and synced; 2 when the network is
   full or the station has a node"
  (declare (type (unsigned-byte 32) s k))
  (let ((i 1) (at (+ (* s ldn-info) ldn-i-nodes)))
    (declare (type (unsigned-byte 32) i at))
    (loop while (and (< i ldn-nodes) (= (aref *ldn-net* (+ at (* i ldn-node) ldn-n-connected)) 1))
          do (setq i (+ i 1)))
    (if (or (= i ldn-nodes) (/= (aref *ldn-st-node* (+ (* s ldn-stations) k)) 0))
        2
        (progn
          (dotimes (b ldn-node) (setf (aref *ldn-net* (+ at (* i ldn-node) b)) (aref *ldn-pay* b)))
          (setf (aref *ldn-net* (+ at (* i ldn-node) ldn-n-id)) i
                (aref *ldn-net* (+ at (* i ldn-node) ldn-n-connected)) 1
                (aref *ldn-st-node* (+ (* s ldn-stations) k)) i)
          (ldn-net-put s ldn-i-node-count 1 (+ (ldn-net-get s ldn-i-node-count) 1))
          (setf (aref *ldn-upd* (+ (* s ldn-nodes) i)) (logior (aref *ldn-upd* (+ (* s ldn-nodes) i)) ldn-upd-connect))
          (ldn-sync s)
          1))))

(defun ldn-station-gone (s k)
  "station K of host slot S left: its node freed, marked DISCONNECT, the others synced"
  (declare (type (unsigned-byte 32) s k))
  (let ((node (aref *ldn-st-node* (+ (* s ldn-stations) k))) (at (+ (* s ldn-info) ldn-i-nodes)))
    (declare (type (unsigned-byte 32) node at))
    (ldn-close-stream s k)
    (unless (= node 0)
      (dotimes (b ldn-node) (setf (aref *ldn-net* (+ at (* node ldn-node) b)) 0))
      (setf (aref *ldn-net* (+ at (* node ldn-node) ldn-n-id)) node)
      (ldn-net-put s ldn-i-node-count 1 (- (ldn-net-get s ldn-i-node-count) 1))
      (setf (aref *ldn-upd* (+ (* s ldn-nodes) node))
            (logior (aref *ldn-upd* (+ (* s ldn-nodes) node)) ldn-upd-disconnect))
      (ldn-sync s)))
  nil)

(defun ldn-lan-host (s)
  "slot S hosts the network in *LDN-NET*"
  (declare (type (unsigned-byte 32) s))
  (when (= (aref *ldn-lan* s) 1) (setf (aref *ldn-role* s) ldn-role-host))
  nil)

(defun ldn-lan-unhost (s)
  "host slot S's network gone: each station's stream closed"
  (declare (type (unsigned-byte 32) s))
  (when (= (aref *ldn-role* s) ldn-role-host)
    (dotimes (k ldn-stations) (ldn-close-stream s k))
    (setf (aref *ldn-role* s) ldn-role-none))
  nil)

(defun ldn-lan-sync (s)
  "host slot S's network, changed by the program (its advertise data), to its stations"
  (declare (type (unsigned-byte 32) s))
  (when (= (aref *ldn-role* s) ldn-role-host) (ldn-sync s))
  nil)

(defun ldn-accept (s)
  "the connections waiting at slot S's listener, each a station's stream; closed when the slot hosts nothing or
   7 stations are there (ldn_mitm's answer too)"
  (declare (type (unsigned-byte 32) s))
  (let ((l (aref *ldn-listen* s)))
    (declare (type (unsigned-byte 32) l))
    (loop while (ldn-readable-p l)
          do (let ((c (net-accept l)) (k 0))
               (declare (type (unsigned-byte 32) c k))
               (when (= c +net-fail+) (return))
               (loop while (and (< k ldn-stations) (/= (aref *ldn-st* (+ (* s ldn-streams) k)) ldn-no-sock))
                     do (setq k (+ k 1)))
               (if (or (= k ldn-stations) (/= (aref *ldn-role* s) ldn-role-host))
                   (net-close c)
                   (setf (aref *ldn-st* (+ (* s ldn-streams) k)) c (aref *ldn-rxn* (+ (* s ldn-streams) k)) 0
                         (aref *ldn-st-node* (+ (* s ldn-stations) k)) 0)))))
  nil)

;;; ---- the station -------------------------------------------------------------------------------

(defun ldn-station-sync (s)
  "the host's network in *LDN-PAY* at station slot S: each node's connection that changed marked, connected"
  (declare (type (unsigned-byte 32) s))
  (dotimes (i ldn-nodes)
    (let ((was (ldn-net-get s (+ ldn-i-nodes (* i ldn-node) ldn-n-connected)))
          (now (aref *ldn-pay* (+ ldn-i-nodes (* i ldn-node) ldn-n-connected))))
      (declare (type (unsigned-byte 32) was now))
      (unless (= was now)
        (setf (aref *ldn-upd* (+ (* s ldn-nodes) i))
              (logior (aref *ldn-upd* (+ (* s ldn-nodes) i)) (if (= now 0) ldn-upd-disconnect ldn-upd-connect))))))
  (dotimes (i ldn-info) (setf (aref *ldn-net* (+ (* s ldn-info) i)) (aref *ldn-pay* i)))
  (setf (aref *ldn-connected* s) 1)
  nil)

(defun ldn-lan-connect (s info user version)
  "station slot S joins the network whose NetworkInfo is at guest address INFO, as the user name at USER and
   VERSION: a stream to node 0's address at 11452, its CONNECT sent once the stream is up -> 0, or the error"
  (declare (type (unsigned-byte 32) s version) (type (unsigned-byte 64) info user))
  (let ((host 0) (c (net-open +net-inet+ +net-stream+ 0)) (me (* s ldn-node)))
    (declare (type (unsigned-byte 32) host c me))
    (dotimes (i 4) (setq host (logior host (ash (wr8 (+ info ldn-i-nodes i)) (* 8 i)))))
    (if (= c +net-fail+)
        *net-error*
        (progn
          (net-set-nonblock c 1)
          (net-addr-v4 host ldn-port)
          (if (and (= (net-connect c) +net-fail+) (/= *net-error* ldn-einprogress))
              (let ((e *net-error*)) (net-close c) e)
              (progn
                ;; this console's node: the address in host order, the MAC, connected, the name, the version
                (dotimes (b ldn-node) (setf (aref *ldn-me* (+ me b)) 0))
                (dotimes (i 4) (setf (aref *ldn-me* (+ me i)) (ldn-ip-octet s (- 3 i))))
                (setf (aref *ldn-me* (+ me 4)) 2 (aref *ldn-me* (+ me 5)) 0 (aref *ldn-me* (+ me ldn-n-connected)) 1
                      (aref *ldn-me* (+ me ldn-n-version)) (ldb (byte 8 0) version)
                      (aref *ldn-me* (+ me ldn-n-version 1)) (ldb (byte 8 8) version))
                (dotimes (i 4) (setf (aref *ldn-me* (+ me 6 i)) (ldn-ip-octet s i)))
                (dotimes (i (- ldn-user-name 1)) (setf (aref *ldn-me* (+ me ldn-n-name i)) (wr8 (+ user i))))
                (dotimes (i ldn-info) (setf (aref *ldn-net* (+ (* s ldn-info) i)) 0))
                (dotimes (i ldn-nodes) (setf (aref *ldn-upd* (+ (* s ldn-nodes) i)) 0))
                (ldn-close-stream s ldn-client)
                (setf (aref *ldn-st* (+ (* s ldn-streams) ldn-client)) c (aref *ldn-connected* s) 0
                      (aref *ldn-hello* s) 1 (aref *ldn-role* s) ldn-role-station)
                0))))))

(defun ldn-lan-disconnect (s)
  "station slot S leaves its network: its stream closed"
  (declare (type (unsigned-byte 32) s))
  (when (= (aref *ldn-role* s) ldn-role-station)
    (ldn-close-stream s ldn-client)
    (setf (aref *ldn-connected* s) 0 (aref *ldn-hello* s) 0 (aref *ldn-role* s) ldn-role-none))
  nil)

(defun ldn-hello (s)
  "station slot S's CONNECT, once its stream is up -> T while the stream lives"
  (declare (type (unsigned-byte 32) s))
  (let* ((id (aref *ldn-st* (+ (* s ldn-streams) ldn-client))) (e (net-events id)))
    (declare (type (unsigned-byte 32) id e))
    (cond ((/= (logand e (logior +net-pollerr+ +net-pollhup+)) 0) nil)
          ((= (logand e +net-pollout+) 0) t)
          (t (dotimes (b ldn-node) (setf (aref *ldn-pay* b) (aref *ldn-me* (+ (* s ldn-node) b))))
             (setf (aref *ldn-hello* s) 0)
             (ldn-send id (ldn-frame ldn-f-connect ldn-node) 0)))))

;;; ---- what arrives ------------------------------------------------------------------------------

(defun ldn-stream-in (s k)
  "the frames that stream K of slot S holds -> 0 when nothing changed, 1 when the network did, 2 when the other
   side is gone or sent what is not ldn's"
  (declare (type (unsigned-byte 32) s k))
  (let* ((x (+ (* s ldn-streams) k)) (id (aref *ldn-st* x)) (base (* x ldn-frame-max)) (changed 0) (gone 0))
    (declare (type (unsigned-byte 32) x id base changed gone))
    (loop while (and (= gone 0) (ldn-readable-p id))
          do (let ((r (ldn-recv id x (aref *ldn-rxn* x))))
               (declare (type (unsigned-byte 32) r))
               (if (or (= r +net-fail+) (= r 0))
                   (setq gone 1)
                   (progn
                     (setf (aref *ldn-rxn* x) (+ (aref *ldn-rxn* x) r))
                     (let ((u 1))
                       (declare (type (unsigned-byte 32) u))
                       (loop while (and (= gone 0) (= u 1))
                             do (progn
                                (setq u (ldn-unframe base (aref *ldn-rxn* x)))
                                (cond
                                  ((= u 2) (setq gone 1))
                                  ((= u 0) (when (= (aref *ldn-rxn* x) ldn-frame-max) (setq gone 1)))
                                  (t
                                    (let ((left (- (aref *ldn-rxn* x) *ldn-f-used*)))
                                      (declare (type (unsigned-byte 32) left))
                                      (dotimes (i left)
                                        (setf (aref *ldn-rx* (+ base i)) (aref *ldn-rx* (+ base *ldn-f-used* i))))
                                      (setf (aref *ldn-rxn* x) left))
                                    (cond
                                      ((= k ldn-client)
                                       (when (and (= *ldn-f-type* ldn-f-sync) (= *ldn-f-size* ldn-info))
                                         (ldn-station-sync s)
                                         (setq changed 1)))
                                      ((and (= *ldn-f-type* ldn-f-connect) (= *ldn-f-size* ldn-node))
                                       (if (= (ldn-node-join s k) 1) (setq changed 1) (setq gone 1)))))))))))))
    (if (= gone 1) 2 changed)))

(defun ldn-bssid-p (s i)
  "T when network I that a scan of slot S kept has the BSSID of the NetworkInfo in *LDN-PAY*"
  (declare (type (unsigned-byte 32) s i))
  (let ((same t) (at (+ (* (+ (* s ldn-scan-most) i) ldn-info) ldn-i-bssid)))
    (declare (type (unsigned-byte 32) at))
    (dotimes (b 6)
      (unless (= (aref *ldn-scan* (+ at b)) (aref *ldn-pay* (+ ldn-i-bssid b))) (setq same nil)))
    same))

(defun ldn-scan-keep (s)
  "the NetworkInfo in *LDN-PAY* that a scan of slot S found, kept once for each BSSID"
  (declare (type (unsigned-byte 32) s))
  (let ((i 0) (n (aref *ldn-nscan* s)))
    (declare (type (unsigned-byte 32) i n))
    (loop while (and (< i n) (not (ldn-bssid-p s i))) do (setq i (+ i 1)))
    (when (< i ldn-scan-most)
      (dotimes (b ldn-info) (setf (aref *ldn-scan* (+ (* (+ (* s ldn-scan-most) i) ldn-info) b)) (aref *ldn-pay* b)))
      (when (= i n) (setf (aref *ldn-nscan* s) (+ n 1)))))
  nil)

(defun ldn-datagram-in (s id)
  "the datagrams at socket ID of slot S: a SCAN answered when S hosts, a SCAN_RESPONSE kept while S scans"
  (declare (type (unsigned-byte 32) s id))
  (loop while (ldn-readable-p id)
        do (let ((r (ldn-recv id ldn-dgram 0)))
             (declare (type (unsigned-byte 32) r))
             (when (= r +net-fail+) (return))
             ;; not one of its own (a broadcast comes back to the socket at the broadcast address)
             (when (and (= *net-family* +net-inet+) (/= *net-a4* (aref *ldn-a4* s))
                        (= (ldn-unframe (* ldn-dgram ldn-frame-max) r) 1))
               (cond ((and (= *ldn-f-type* ldn-f-scan) (= (aref *ldn-role* s) ldn-role-host))
                      (let ((a4 *net-a4*) (port *net-port*))
                        (declare (type (unsigned-byte 32) a4 port))
                        (ldn-pay-net s)
                        (net-addr-v4 a4 port)
                        (ldn-send (aref *ldn-uu* s) (ldn-frame ldn-f-scan-response ldn-info) 1)))
                     ((and (= *ldn-f-type* ldn-f-scan-response) (= (aref *ldn-scanning* s) 1)
                           (= *ldn-f-size* ldn-info))
                      (ldn-scan-keep s))))))
  nil)

(defun ldn-lan-poll (s)
  "what came to slot S's sockets, with no wait -> LDN-POLL-CHANGED when its network changed, LDN-POLL-HOST-GONE
   when the host of the network it joined went away"
  (declare (type (unsigned-byte 32) s))
  (let ((bits 0))
    (declare (type (unsigned-byte 32) bits))
    (ldn-datagram-in s (aref *ldn-uu* s))
    (unless (= (aref *ldn-ub* s) ldn-no-sock) (ldn-datagram-in s (aref *ldn-ub* s)))
    (ldn-accept s)
    (dotimes (k ldn-stations)
      (unless (= (aref *ldn-st* (+ (* s ldn-streams) k)) ldn-no-sock)
        (let ((v (ldn-stream-in s k)))
          (declare (type (unsigned-byte 32) v))
          (cond ((= v 2) (ldn-station-gone s k) (setq bits (logior bits ldn-poll-changed)))
                ((= v 1) (setq bits (logior bits ldn-poll-changed)))))))
    ;; the station's stream: its CONNECT once it is up, then the host's network; its end, the host gone away
    ;; or refusing this station (full, or no network there)
    (when (= (aref *ldn-role* s) ldn-role-station)
      (let ((v (if (or (= (aref *ldn-hello* s) 0) (ldn-hello s)) (ldn-stream-in s ldn-client) 2)))
        (declare (type (unsigned-byte 32) v))
        (cond ((= v 2)
               (when (= (aref *ldn-connected* s) 1) (setq bits (logior bits ldn-poll-host-gone)))
               (ldn-close-stream s ldn-client)
               (setf (aref *ldn-connected* s) 0 (aref *ldn-hello* s) 0 (aref *ldn-role* s) ldn-role-none))
              ((= v 1) (setq bits (logior bits ldn-poll-changed))))))
    bits))
