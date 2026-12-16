;;;; x11_xcb.lisp - the x11_xcb window back end (XSPE_WINDOW_HOST=x11_xcb) as a command ISA: a picture shown through MIT-SHM pixmaps and Present.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; docs/hostisa.md. Every request is an issue (XCB sends it with the next flush, no reply waited for);
;;;; Present's PresentPixmap shows a pixmap at a target MSC, its CompleteNotify the vblank's UST and MSC
;;;; (the refresh's feedback), its IdleNotify the pixmap back. Events come on the connection's fd.
;;;;
;;;; The costs: tests/hostisa/frameloop.c calibrate, on fbsd-srv (i5-9400, FreeBSD 15, Xvfb 21.1), 2026-12-09:
;;;; medians and the 99th percentile of 200, ns. Xvfb's vblank is Present's fake CRTC: a server timer each
;;;; 16666 us whose MSC counter turns half a period before the copy, so a PresentPixmap must be in the
;;;; server about 9.2 ms before the vblank it aims at (100 of 100 made from 9.15 ms, 17 of 20 at 8.6-9.0 ms);
;;;; the server's timer and our stamps' estimate of its grid move that by half a millisecond, so :latch is
;;;; 9.7 ms (a frame loop at 9.1-9.2 missed 2 of 600).
;;;; A real CRTC's latch is the driver's vblank evasion, a few hundred microseconds: measure it there.

(in-package :isel)

(defhostisa x11-xcb
  :row ("XSPE_WINDOW_HOST" "x11_xcb")
  :clock :monotonic
  :resources ((conn :queue) (window :surface) (pic :slots 2))
  :sources ((server :kind :round-trip :fd t)
            ;; :latch Xvfb's fake CRTC's (measured, above); :latch-real a display's: the driver's vblank evasion,
            ;; declared, not measured (the user's display is off limits): i915's intel_pipe_update_start evades
            ;; the last 100 us before the vblank (VBLANK_EVASION_TIME_US, drivers/gpu/drm/i915/display/
            ;; intel_vblank.c, Linux 6.x), the X server's Present then queues the flip for that MSC; 500 us
            ;; with the server's own delay
            (vblank :kind :periodic :fd t :latch 9700000 :latch-real 500000 :latch-real-verified nil))
  ;; a picture in memory (XSPE_GPU=sw and the other screen-resolute hosts) is shown through this window;
  ;; :scanout is Present's, the schedule aimed at the vblank: winx11.c shows window 0's frames by PresentPixmap
  ;; at the MSC of the vblank the frame aims at (frame_aimed), and its completions are the vblank's stamps
  ;; (frame_vblank). A server without Present gets copy-area (no vblank's stamp: the run time's grid stays
  ;; empty, and the frame starts at the virtual clock's due time)
  :shows-picture t
  :scanout (:source vblank :complete wait-complete :poll poll-events :issue present-pixmap))

(defhostcmd x11-xcb present-pixmap
  :kind :issue :operands ((pic :slot) (target-msc :u64)) :reads (pic) :writes (conn window)
  :gives complete :holds (pic :until idle)
  :cost (:cpu 2762 :p99 17653))                ; xcb_present_pixmap + xcb_flush

(defhostcmd x11-xcb wait-complete
  :kind :wait :takes complete :on :vblank
  :after 181011 :p99 246284)                  ; the CompleteNotify's arrival after its UST

(defhostcmd x11-xcb poll-events
  :kind :poll :takes complete
  :cost (:cpu 480 :p99 500))                  ; xcb_poll_for_special_event + xcb_poll_for_event, none there

(defhostcmd x11-xcb copy-area
  :kind :sync :on :round-trip :reads (pic) :writes (conn window) :gives reply :holds (pic :until reply)
  :cost (:cpu 61000 :p99 122000)               ; win_pic_show, CopyArea + GetInputFocus's reply: KIT_FRAME_STATS'
                                               ; blocked time, its mean, NES 256 x 240 on Xvfb, fbsd-srv
                                               ; 2026-12-09 (600 frames); :p99 not taken: twice the mean
  :splits ((copy-area-issue pic) (get-input-focus :gives reply) (wait-reply reply)))   ; the show without Present
