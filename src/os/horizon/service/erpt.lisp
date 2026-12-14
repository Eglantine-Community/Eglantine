;;;; erpt.lisp - Horizon erpt IPC service commands and HLE state.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;; UNVERIFIED: Offline/default HLE state and IPC handlers for erpt promoted from service/stubs.

(in-package :os.horizon.service)

(declaim
  (type (unsigned-byte 32) *si-kv-6* *si-kv-7* *erpt-report-count* *erpt-attach-count*)
  (type (unsigned-byte 64) *erpt-used-bytes*)
)

(defparameter *si-kv-6* 0)
(defparameter *si-kv-7* 0)
(defparameter *erpt-report-count* 0)
(defparameter *erpt-attach-count* 0)
(defparameter *erpt-used-bytes* 0)

(defun erpt-reset ()
  "reset erpt batch HLE state at boot (services-reset, hooks.lisp)"
  (setq *si-kv-6* 0 *si-kv-7* 0 *erpt-report-count* 0 *erpt-attach-count* 0 *erpt-used-bytes* 0)
  nil)

(defun erpt-record-report (bytes)
  (declare (type (unsigned-byte 64) bytes))
  (setq *erpt-report-count* (wrap 32 (+ *erpt-report-count* 1))
        *erpt-used-bytes* (wrap 64 (+ *erpt-used-bytes* (max 128 bytes))))
  rc-ok)

(defipc-command "nn::erpt::sf::IAttachment" 0 "Open"
  :args ((in-raw (bytes #x14 4)))
  rc-ok)

(defipc-command "nn::erpt::sf::IAttachment" 1 "Read"
  :buffers ((buf0 #x6))
  :outs ((out-raw (bytes #x4 4)))
  (sysmisc-zero-buf buf0 buf0-size) (sysh-zero-out out-raw 4) rc-ok)

(defipc-command "nn::erpt::sf::IAttachment" 2 "SetFlags"
  :args ((in-raw (bytes #x4 4)))
  (setq *si-kv-6* (wr32 in-raw)) rc-ok)

(defipc-command "nn::erpt::sf::IAttachment" 3 "GetFlags"
  :outs ((out-raw (bytes #x4 4)))
  (out-put out-raw 4 *si-kv-6*) rc-ok)

(defipc-command "nn::erpt::sf::IAttachment" 4 "Close"
  rc-ok)

(defipc-command "nn::erpt::sf::IAttachment" 5 "GetSize"
  :outs ((out-raw (bytes #x8 8)))
  (sysh-zero-out out-raw 8) rc-ok)

(defipc-command "nn::erpt::sf::IContext" 10 "CreateReportWithAttachments"
  :args ((in-raw (bytes #xc 4)))
  :buffers ((buf0 #x5) (buf1 #x5) (buf2 #x5))
  (erpt-record-report (+ buf0-size buf1-size buf2-size)))

(defipc-command "nn::erpt::sf::IContext" 13 "SubmitAttachmentWithLz4Compression"
  :buffers ((buf0 #x5) (buf1 #x5))
  :outs ((out-raw (bytes #x14 4)))
  (setq *erpt-attach-count* (wrap 32 (+ *erpt-attach-count* 1))
        *erpt-used-bytes* (wrap 64 (+ *erpt-used-bytes* buf1-size)))
  (sysh-zero-out out-raw 20)
  (out-put out-raw 4 *erpt-attach-count*)
  rc-ok)

(defipc-command "nn::erpt::sf::IContext" 14 "CreateReportWithSpecifiedReprotId"
  :args ((in-raw (bytes #x20 8)))
  :buffers ((buf0 #x5) (buf1 #x5) (buf2 #x5) (buf3 #x5))
  (erpt-record-report (+ buf0-size buf1-size buf2-size buf3-size)))

(defipc-command "nn::erpt::sf::IContext" 20 "RegisterRunningApplet"
  :args ((in-raw (bytes #x8 8)))
  rc-ok)

(defipc-command "nn::erpt::sf::IContext" 21 "UnregisterRunningApplet"
  :args ((in-raw (bytes #x8 8)))
  rc-ok)

(defipc-command "nn::erpt::sf::IContext" 22 "UpdateAppletSuspendedDuration"
  :args ((in-raw (bytes #x10 8)))
  rc-ok)

(defipc-command "nn::erpt::sf::IContext" 30 "InvalidateForcedShutdownDetection"
  rc-ok)

(defipc-command "nn::erpt::sf::IContext" 40 "WaitForReportCreation"
  rc-ok)

(defipc-command "nn::erpt::sf::IManager" 2 "CleanupReports"
  (setq *erpt-report-count* 0 *erpt-attach-count* 0 *erpt-used-bytes* 0)
  rc-ok)

(defipc-command "nn::erpt::sf::IManager" 3 "DeleteReport"
  :args ((in-raw (bytes #x14 4)))
  (when (> *erpt-report-count* 0) (setq *erpt-report-count* (- *erpt-report-count* 1)))
  rc-ok)

(defipc-command "nn::erpt::sf::IManager" 4 "GetStorageUsageStatistics"
  :args ((in-raw (bytes #x1 1)))
  :outs ((out-raw (bytes #x38 8)))
  (sysh-zero-out out-raw 56)
  (out-put out-raw 8 *erpt-used-bytes*)
  (out-put (+ out-raw 24) 4 *erpt-report-count*)
  (out-put (+ out-raw 28) 4 *erpt-attach-count*)
  rc-ok)

(defipc-command "nn::erpt::sf::IManager" 6 "GetAttachmentList_6"
  :args ((in-raw (bytes #x14 4)))
  :buffers ((buf0 #x6))
  :outs ((out-raw (bytes #x4 4)))
  (sysmisc-zero-buf buf0 buf0-size) (sysh-zero-out out-raw 4) rc-ok)

(defipc-command "nn::erpt::sf::IManager" 10 "GetReportSizeMax"
  :outs ((out-raw (bytes #x4 4)))
  (out-put out-raw 4 #x40000) rc-ok)

(defipc-command "nn::erpt::sf::IReport" 0 "Open"
  :args ((in-raw (bytes #x14 4)))
  rc-ok)

(defipc-command "nn::erpt::sf::IReport" 1 "Read"
  :buffers ((buf0 #x6))
  :outs ((out-raw (bytes #x4 4)))
  (sysmisc-zero-buf buf0 buf0-size) (sysh-zero-out out-raw 4) rc-ok)

(defipc-command "nn::erpt::sf::IReport" 2 "SetFlags"
  :args ((in-raw (bytes #x4 4)))
  (setq *si-kv-7* (wr32 in-raw)) rc-ok)

(defipc-command "nn::erpt::sf::IReport" 3 "GetFlags"
  :outs ((out-raw (bytes #x4 4)))
  (out-put out-raw 4 *si-kv-7*) rc-ok)

(defipc-command "nn::erpt::sf::IReport" 4 "Close"
  rc-ok)

(defipc-command "nn::erpt::sf::IReport" 5 "GetSize"
  :outs ((out-raw (bytes #x8 8)))
  (sysh-zero-out out-raw 8) rc-ok)

;;; ---- offline misc/Batch-D service handlers -----------------------------------------------------

(defipc-command "nn::erpt::sf::IContext" 0 "SubmitContext"
  :buffers ((buf0 #x5) (buf1 #x5))
  rc-ok)

(defipc-command "nn::erpt::sf::IContext" 1 "CreateReportV0"
  :args ((in-raw (bytes #x4 4)))
  :buffers ((buf0 #x5) (buf1 #x5) (buf2 #x5))
  (erpt-record-report (+ buf0-size buf1-size buf2-size)))

(defipc-command "nn::erpt::sf::IContext" 2 "SetInitialLaunchSettingsCompletionTime"
  :args ((in-raw (bytes #x20 8)))
  rc-ok)

(defipc-command "nn::erpt::sf::IContext" 3 "ClearInitialLaunchSettingsCompletionTime"
  rc-ok)

(defipc-command "nn::erpt::sf::IContext" 5 "CreateReportWithAdditionalContext"
  :args ((in-raw (bytes #xC 4)))
  :buffers ((buf0 #x5) (buf1 #x5) (buf2 #x5) (buf3 #x5) (buf4 #x5) (buf5 #x5))
  (erpt-record-report (+ buf0-size buf1-size buf2-size buf3-size buf4-size buf5-size)))

(defipc-command "nn::erpt::sf::IContext" 6 "SubmitMultipleContext"
  :buffers ((buf0 #x5) (buf1 #x5) (buf2 #x5))
  rc-ok)

(defipc-command "nn::erpt::sf::IContext" 7 "RegisterRunningApplicationInfo"
  :args ((in-raw (bytes #x10 8)))
  rc-ok)

(defipc-command "nn::erpt::sf::IContext" 8 "UnregisterRunningApplicationInfo"
  rc-ok)

(defipc-command "nn::erpt::sf::IContext" 9 "SubmitAttachment"
  :buffers ((buf0 #x5) (buf1 #x5))
  :outs ((out-raw (bytes #x14 4)))
  (setq *erpt-attach-count* (wrap 32 (+ *erpt-attach-count* 1))
        *erpt-used-bytes* (wrap 64 (+ *erpt-used-bytes* buf1-size)))
  (misc-zero-raw out-raw 20)
  (out-put out-raw 4 *erpt-attach-count*)
  rc-ok)

(defipc-command "nn::erpt::sf::IContext" 11 "CreateReportV1"
  :args ((in-raw (bytes #x8 8)))
  :buffers ((buf0 #x5) (buf1 #x5) (buf2 #x5))
  (erpt-record-report (+ buf0-size buf1-size buf2-size)))

(defipc-command "nn::erpt::sf::IContext" 12 "CreateReport"
  :args ((in-raw (bytes #xC 4)))
  :buffers ((buf0 #x5) (buf1 #x5) (buf2 #x5))
  (erpt-record-report (+ buf0-size buf1-size buf2-size)))

(defipc-command "nn::erpt::sf::ISession" 0 "OpenReport"
  :out-objects ((out-obj0 "nn::erpt::sf::IReport"))
  (misc-give out-obj0 "nn::erpt::sf::IReport"))

(defipc-command "nn::erpt::sf::ISession" 1 "OpenManager"
  :out-objects ((out-obj0 "nn::erpt::sf::IManager"))
  (misc-give out-obj0 "nn::erpt::sf::IManager"))

(defipc-command "nn::erpt::sf::ISession" 2 "OpenAttachment"
  :out-objects ((out-obj0 "nn::erpt::sf::IAttachment"))
  (misc-give out-obj0 "nn::erpt::sf::IAttachment"))

(defipc-command "nn::erpt::sf::IManager" 0 "GetReportList"
  :args ((in-raw (bytes #x4 4)))
  :buffers ((buf0 #x6))
  (misc-zero-buf buf0 buf0-size)
  rc-ok)

(defipc-command "nn::erpt::sf::IManager" 1 "GetEvent"
  :out-handles ((out-handle0 copy))
  (misc-event out-handle0))
