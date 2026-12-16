;;;; i915.lisp - the media state's i915 back end (tools/ctil/resolute/media/medmfx.c) as a command ISA.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; docs/hostisa.md, docs/media.md "The i915 MFX back end". The back end's steps, not the kernel's API: the
;;;; ioctls they are made of (DRM_IOCTL_I915_GEM_EXECBUFFER2, DRM_IOCTL_I915_GEM_WAIT) and their layouts are
;;;; src/isa/i915/kmd.lisp's, declared there only. A picture is built on the CPU (its slices parsed, one batch),
;;;; submitted on the VCS ring (an :issue: the call returns before the engine starts), decoded by the engine
;;;; while the CPU goes on, waited for only when it is given (GEM_WAIT on its surface: the :wait), and detiled
;;;; from the engine's Y-major surface into linear NV12 (:work). The back end also waits before it uses a
;;;; staging buffer or a batch again (MEDMFX_PAIRS of each: the engine is then 3 pictures ahead at most); a
;;;; solver that keeps the engine fed never blocks there.
;;;;
;;;; Costs: fbsd-srv (FreeBSD 15, i5-9400, UHD Graphics 630, device 3E98), tests/media/data/mfx's streams,
;;;; 2026-12-09, ns, means of a run (the host shared with other work: read as upper bounds). Measured with
;;;; clocks around medmfx.c's steps in a copy of it (not in the repository); media_mfx gives the whole
;;;; decode a picture against libavcodec (docs/media.md, "The i915 MFX back end"). The submit's are popola's
;;;; (its comment).

(in-package :isel)

(defhostisa mfx-i915
  :row ("XSPE_MEDIA_HOST" "i915")
  :clock :monotonic
  :resources ((staging :slots 3)                   ; MEDMFX_PAIRS: a packet's bytes, the engine reads them there
              (batch :slots 3)                     ; a picture's commands
              (picture :slots 34)                  ; MEDMFX_SLOTS: surfaces and direct-mode buffers
              (engine :slots 1))                   ; the VCS ring: one picture after another
  :sources ((vcs :kind :fence)))                   ; a batch's completion, waited on by GEM_WAIT on a buffer

;; the packet into the staging, which is the GPU's buffer (mapped write-back): the one copy of the guest's
;; bytes; media.c's memcpy, as ffmpeg's stage (not measured apart)
(defhostcmd mfx-i915 stage
  :kind :work :reads () :writes (staging)
  :cost (:cpu 0 :per ((bytes 82))))

;; the picture's slices parsed (the derived parsers) and its batch written and checked: CPU only
(defhostcmd mfx-i915 build
  :kind :work :reads (staging) :writes (batch)
  :cost-by-size ((qcif :cpu 22700) (qvga :cpu 10300) (hd720 :cpu 18800)))

;; execbuffer2 on I915_EXEC_BSD with the buffers the picture's batch names (its own, its references'), softpinned:
;; returns at once, the engine decodes after it. Measured on popola (i3-7020U, HD 620, device 5921: the model
;; kbl; Linux 6.18.57's i915, governor powersave), 2026-12-16: tests/media/data/mfx's streams in media_mfx with
;; clocks around medmfx_exec's list and ioctl (a copy, not in the repository), 9 runs, nice 10. A row is the
;; median of the runs' medians of the steady submits (after a stream's first 3, and no buffer allocated for it:
;; every buffer it lists was bound before); the runs' spread: qcif 16.2 to 19.2 us, qvga 16.5 to 18.5 us, hd720
;; 32.0 to 37.8 us. Lists of 7 to 13 buffers, about 0.5 us a buffer. Not priced here: a buffer's first submit
;; binds it (a stream's first submit, medians: 0.28 ms qcif, 1.1 ms hd720)
(defhostcmd mfx-i915 submit
  :kind :issue :on :cpu :reads (batch staging) :writes (picture) :gives decoded
  :holds (staging :until decoded)                ; and its batch: both waited on before their next use
  :cost-by-size ((qcif :cpu 17100) (qvga :cpu 17800) (hd720 :cpu 35700)))

;; the engine's decode: the time from the submit to the end of the batch a wait measured (a wait right after
;; each submit: the engine idle before each; with the engine kept fed a 720p picture takes no longer)
(defhostcmd mfx-i915 engine
  :kind :work :on :gpu :takes decoded :reads (staging batch) :writes (picture)
  :cost-by-size ((qvga :gpu 1556300) (hd720 :gpu 1079300)))

;; GEM_WAIT on the picture's surface before its detile (2 s at most, then the stream is given up)
(defhostcmd mfx-i915 wait
  :kind :wait :on :vcs :takes decoded)

;; the Y-major surface into linear NV12, 16 bytes a copy: 145 ns a thousand bytes (720p: 200 us a picture)
(defhostcmd mfx-i915 detile
  :kind :work :reads (picture)
  :cost (:cpu 0 :per ((bytes 145))))

;; the decode as the HLE asks it (host_media_decode): the packet's pictures built and submitted; the picture
;; given, if output order lets one go, waited for and detiled
(defhostcmd mfx-i915 decode
  :kind :sync :on :cpu
  :splits ((stage staging) (build batch) (submit batch :gives decoded) (wait decoded) (detile picture)))

;; the stream's end as the HLE asks it (host_media_flush), one held picture a call in output order: waited for
;; and detiled (a packet ends its pictures, so no batch is left to submit)
(defhostcmd mfx-i915 flush
  :kind :sync :on :cpu
  :splits ((wait decoded) (detile picture)))
