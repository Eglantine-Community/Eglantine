;;;; pdm.lisp - Horizon pdm IPC service commands and HLE state.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;; UNVERIFIED: Offline/default HLE state and IPC handlers for pdm promoted from service/stubs.

(in-package :os.horizon.service)

(defconstant pdm-events-max 32)

(declaim (type (unsigned-byte 32) *pdm-ev-count* *pdm-op-mode* *pdm-power-state*)
         (type (simple-array (unsigned-byte 64) (32)) *pdm-ev-id* *pdm-ev-ts*)
         (type (simple-array (unsigned-byte 32) (32)) *pdm-ev-kind*))
(defparameter *pdm-ev-count* 0)
(defparameter *pdm-op-mode* 0)
(defparameter *pdm-power-state* 0)
(defparameter *pdm-ev-id* (make-array 32 :element-type '(unsigned-byte 64) :initial-element 0))
(defparameter *pdm-ev-ts* (make-array 32 :element-type '(unsigned-byte 64) :initial-element 0))
(defparameter *pdm-ev-kind* (make-array 32 :element-type '(unsigned-byte 32) :initial-element 0))

(defun pdm-reset ()
  "reset pdm play-event and notification state at boot (services-reset, hooks.lisp)"
  (setq *pdm-ev-count* 0 *pdm-op-mode* 0 *pdm-power-state* 0)
  (dotimes (i pdm-events-max)
    (setf (aref *pdm-ev-id* i) 0 (aref *pdm-ev-ts* i) 0 (aref *pdm-ev-kind* i) 0))
  nil)

(defun pdm-record-event (id kind)
  (declare (type (unsigned-byte 64) id) (type (unsigned-byte 32) kind))
  (let ((idx (mod *pdm-ev-count* pdm-events-max)))
    (declare (type (unsigned-byte 32) idx))
    (setf (aref *pdm-ev-id* idx) id
          (aref *pdm-ev-kind* idx) kind
          (aref *pdm-ev-ts* idx) (clock-now))
    (setq *pdm-ev-count* (+ *pdm-ev-count* 1)))
  nil)

(defipc-command "nn::pdm::detail::INotifyService" 0 "NotifyAppletEvent"
  :args ((in-raw (bytes #x18 8)))
  (pdm-record-event (wr64 in-raw) (wr32 (+ in-raw 8)))
  rc-ok)

(defipc-command "nn::pdm::detail::INotifyService" 2 "NotifyOperationModeChangeEvent"
  :args ((in-raw (bytes #x1 1)))
  (setq *pdm-op-mode* (wr8 in-raw))
  rc-ok)

(defipc-command "nn::pdm::detail::INotifyService" 3 "NotifyPowerStateChangeEvent"
  :args ((in-raw (bytes #x1 1)))
  (setq *pdm-power-state* (wr8 in-raw))
  rc-ok)

(defipc-command "nn::pdm::detail::INotifyService" 4 "NotifyClearAllEvent"
  (pdm-reset)
  rc-ok)

(defipc-command "nn::pdm::detail::INotifyService" 5 "NotifyEventForDebug"
  :buffers ((buf0 #x5))
  rc-ok)

(defipc-command "nn::pdm::detail::INotifyService" 6 "SuspendUserAccountEventService"
  :args ((in-raw (bytes #x10 8)))
  rc-ok)

(defipc-command "nn::pdm::detail::INotifyService" 7 "ResumeUserAccountEventService"
  :args ((in-raw (bytes #x10 8)))
  rc-ok)

(defipc-command "nn::pdm::detail::INotifyService" 8 "NotifyLibraryAppletEvent"
  :args ((in-raw (bytes #x10 8)))
  rc-ok)

(defipc-command "nn::pdm::detail::INotifyService" 9 "Cmd9"
  :args ((in-raw (bytes #x40 8)))
  rc-ok)

(defipc-command "nn::pdm::detail::INotifyService" 20 "Cmd20"
  :args ((in-raw (bytes #x1 1)))
  rc-ok)

(defipc-command "nn::pdm::detail::INotifyService" 30 "Cmd30"
  :buffers ((buf0 #x21))
  rc-ok)

(defipc-command "nn::pdm::detail::INotifyService" 100 "Cmd100"
  :args ((in-raw (bytes #x20 8)))
  :out-objects ((out-obj0 "xspe::stub::IObject"))
  (sysmisc-give out-obj0 "xspe::stub::IObject"))

(defipc-command "nn::pdm::detail::INotifyService" 101 "Cmd101"
  :args ((in-raw (bytes #x20 8)))
  :out-objects ((out-obj0 "xspe::stub::IObject"))
  (sysmisc-give out-obj0 "xspe::stub::IObject"))

(defipc-command "nn::pdm::detail::IQueryService" 9 "GetAvailablePlayEventRange"
  :outs ((out-raw (bytes #xc 4)))
  (let* ((live (min *pdm-ev-count* pdm-events-max))
         (first (if (> *pdm-ev-count* pdm-events-max) (- *pdm-ev-count* pdm-events-max) 0))
         (last (if (= live 0) 0 (- *pdm-ev-count* 1))))
    (declare (type (unsigned-byte 32) live first last))
    (out-put out-raw 4 live)
    (out-put (+ out-raw 4) 4 first)
    (out-put (+ out-raw 8) 4 last))
  rc-ok)

(defipc-command "nn::pdm::detail::IQueryService" 10 "QueryAccountEvent"
  :args ((in-raw (bytes #x4 4)))
  :buffers ((buf0 #x6))
  :outs ((out-raw (bytes #x4 4)))
  (sysmisc-zero-buf buf0 buf0-size) (sysh-zero-out out-raw 4) rc-ok)

(defipc-command "nn::pdm::detail::IQueryService" 11 "QueryAccountPlayEvent"
  :args ((in-raw (bytes #x18 8)))
  :buffers ((buf0 #x6))
  :outs ((out-raw (bytes #x4 4)))
  (sysmisc-zero-buf buf0 buf0-size) (sysh-zero-out out-raw 4) rc-ok)

(defipc-command "nn::pdm::detail::IQueryService" 12 "GetAvailableAccountPlayEventRange"
  :args ((in-raw (bytes #x10 8)))
  :outs ((out-raw (bytes #xc 4)))
  (let* ((live (min *pdm-ev-count* pdm-events-max))
         (first (if (> *pdm-ev-count* pdm-events-max) (- *pdm-ev-count* pdm-events-max) 0))
         (last (if (= live 0) 0 (- *pdm-ev-count* 1))))
    (out-put out-raw 4 live)
    (out-put (+ out-raw 4) 4 first)
    (out-put (+ out-raw 8) 4 last))
  rc-ok)

(defipc-command "nn::pdm::detail::IQueryService" 17 "QueryLastPlayTime"
  :args ((in-raw (bytes #x1 1)))
  :buffers ((buf0 #x6) (buf1 #x5))
  :outs ((out-raw (bytes #x4 4)))
  (sysmisc-zero-buf buf0 buf0-size) (sysh-zero-out out-raw 4) rc-ok)

(defipc-command "nn::pdm::detail::IQueryService" 18 "QueryApplicationPlayStatisticsForSystem"
  :args ((in-raw (bytes #x1 1)))
  :buffers ((buf0 #x6) (buf1 #x5))
  :outs ((out-raw (bytes #x4 4)))
  (sysmisc-zero-buf buf0 buf0-size) (sysh-zero-out out-raw 4) rc-ok)

(defipc-command "nn::pdm::detail::IQueryService" 19 "QueryApplicationPlayStatisticsByUserAccountIdForSystem"
  :args ((in-raw (bytes #x18 8)))
  :buffers ((buf0 #x6) (buf1 #x5))
  :outs ((out-raw (bytes #x4 4)))
  (sysmisc-zero-buf buf0 buf0-size) (sysh-zero-out out-raw 4) rc-ok)

(defipc-command "nn::pdm::detail::IQueryService" 30 "Cmd30"
  :outs ((out-raw (bytes #x8 8)))
  (sysh-zero-out out-raw 8) rc-ok)

(defipc-command "nn::pdm::detail::IQueryService" 31 "Cmd31"
  :args ((in-raw (bytes #x10 8)))
  :outs ((out-raw (bytes #x8 8)))
  (sysh-zero-out out-raw 8) rc-ok)

(defipc-command "nn::pdm::detail::IQueryService" 100 "Cmd100"
  :args ((in-raw (bytes #x4 4)))
  :buffers ((buf0 #x6))
  :outs ((out-raw (bytes #x4 4)))
  (sysmisc-zero-buf buf0 buf0-size) (sysh-zero-out out-raw 4) rc-ok)

(defipc-command "nn::pdm::detail::IQueryService" 110 "Cmd110"
  :args ((in-raw (bytes #x18 8)))
  :buffers ((buf0 #x6) (buf1 #x6) (buf2 #x5))
  (sysmisc-zero-buf buf0 buf0-size) (sysmisc-zero-buf buf1 buf1-size) rc-ok)

(defipc-command "nn::pdm::detail::IQueryService" 118 "Cmd118"
  :buffers ((buf0 #x6) (buf1 #x5))
  :outs ((out-raw (bytes #x4 4)))
  (sysmisc-zero-buf buf0 buf0-size) (sysh-zero-out out-raw 4) rc-ok)

(defipc-command "nn::pdm::detail::IQueryService" 119 "Cmd119"
  :args ((in-raw (bytes #x10 8)))
  :buffers ((buf0 #x6) (buf1 #x5))
  :outs ((out-raw (bytes #x4 4)))
  (sysmisc-zero-buf buf0 buf0-size) (sysh-zero-out out-raw 4) rc-ok)

;;; ---- offline misc/Batch-D service handlers -----------------------------------------------------

(defun pdm-query-events (start buf buf-size out-raw)
  "fill guest BUF with 16-byte {id, kind, ts-sec} records starting from event index START"
  (declare (type (unsigned-byte 32) start out-raw) (type (unsigned-byte 64) buf buf-size))
  (let* ((live (min *pdm-ev-count* pdm-events-max))
         (oldest (if (> *pdm-ev-count* pdm-events-max) (- *pdm-ev-count* pdm-events-max) 0))
         (cap (floor buf-size 16))
         (written 0))
    (declare (type (unsigned-byte 32) live oldest cap written))
    (misc-zero-buf buf buf-size)
    (dotimes (i live)
      (let ((seq (+ oldest i)))
        (when (and (>= seq start) (< written cap))
          (let ((idx (mod seq pdm-events-max))
                (dst (+ buf (* written 16))))
            (ww64 dst (aref *pdm-ev-id* idx))
            (ww32 (+ dst 8) (aref *pdm-ev-kind* idx))
            (ww32 (+ dst 12) (wrap 32 (floor (aref *pdm-ev-ts* idx) 1000000)))
            (setq written (+ written 1))))))
    (out-put out-raw 4 written))
  rc-ok)

(defun pdm-query-stats (app-id out-raw)
  "summarize recorded events for APP-ID into 0x48-byte PlayStatistics reply"
  (declare (type (unsigned-byte 64) app-id) (type (unsigned-byte 32) out-raw))
  (misc-zero-raw out-raw #x48)
  (let ((live (min *pdm-ev-count* pdm-events-max))
        (oldest (if (> *pdm-ev-count* pdm-events-max) (- *pdm-ev-count* pdm-events-max) 0))
        (launches 0)
        (first-ts 0)
        (last-ts 0))
    (declare (type (unsigned-byte 32) live oldest launches) (type (unsigned-byte 64) first-ts last-ts))
    (dotimes (i live)
      (let ((idx (mod (+ oldest i) pdm-events-max)))
        (when (= (aref *pdm-ev-id* idx) app-id)
          (setq launches (+ launches 1) last-ts (aref *pdm-ev-ts* idx))
          (when (= first-ts 0) (setq first-ts (aref *pdm-ev-ts* idx))))))
    (out-put out-raw 8 app-id)
    (out-put (+ out-raw 8) 4 (floor first-ts 1000000))
    (out-put (+ out-raw 12) 4 (floor last-ts 1000000))
    (out-put (+ out-raw 24) 4 launches))
  rc-ok)

(defipc-command "nn::pdm::detail::IQueryService" 0 "QueryAppletEvent"
  :args ((in-raw (bytes #x8 8)))
  :buffers ((buf0 #x6))
  :outs ((out-raw (bytes #x4 4)))
  (pdm-query-events (wr32 in-raw) buf0 buf0-size out-raw))

(defipc-command "nn::pdm::detail::IQueryService" 4 "QueryPlayStatisticsByApplicationId"
  :args ((in-raw (bytes #x10 8)))
  :outs ((out-raw (bytes #x48 8)))
  (pdm-query-stats (wr64 in-raw) out-raw))

(defipc-command "nn::pdm::detail::IQueryService" 5 "QueryPlayStatisticsByApplicationIdAndUserAccountId"
  :args ((in-raw (bytes #x20 8)))
  :outs ((out-raw (bytes #x48 8)))
  (pdm-query-stats (wr64 in-raw) out-raw))

(defipc-command "nn::pdm::detail::IQueryService" 8 "QueryPlayEvent"
  :args ((in-raw (bytes #x4 4)))
  :buffers ((buf0 #x6))
  :outs ((out-raw (bytes #x4 4)))
  (pdm-query-events (wr32 in-raw) buf0 buf0-size out-raw))
