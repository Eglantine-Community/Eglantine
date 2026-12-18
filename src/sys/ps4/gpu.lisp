;;;; gpu.lisp - the PS4's GPU in the machine: submissions to the graphics ring, its interrupts.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The command processor (src/isa/pm4) runs a submitted command buffer
;;;; at once, whole: the GPU is synchronous with the CPU here, so a fence
;;;; the GPU writes is there when the submitting call returns. Its clock is
;;;; the guest's (the CPU's instructions at 1.6 GHz, scaled to the GPU's
;;;; 800 MHz). Interrupts it raised wait in *lvp* until the machine's
;;;; libraries take them (gpu-take-irq): the HLE's Gnm turns the end of
;;;; pipe into its event queues' events (src/sys/ps4/hle/gnm.lisp).
;;;; Nothing here depends on the HLE.

(in-package :sys.ps4)

(declaim (type u64 *gpu-submits*))
(defparameter *gpu-submits* 0)

(defun gpu-submit (addr dwords)
  "run the command buffer of DWORDS dwords at ADDR -> its status (+lvp-ok+, +lvp-error+)"
  (declare (type u64 addr dwords))
  (let ((g *lvp*))
    ;; the first submission finds the registers in their power-on state: the clear state
    (when (= *gpu-submits* 0) (pm4-reset g))
    (setf (lvp-clock g) (floor *cpu-insns* 2))
    (setq *gpu-submits* (+ *gpu-submits* 1))
    (let ((r (pm4-run g (wrap 32 addr) (wrap 32 dwords))))
      (say 2 "gpu: submit " (hex addr 8) " " (udec dwords) " dwords: packets " (udec (lvp-packets g))
           " draws " (udec (lvp-draws g)) " unknown " (udec (lvp-unknown g)))
      r)))

(defun gpu-take-irq ()
  "the interrupts raised since the last call (bits +irq-eop+ ...), cleared"
  (let ((i (lvp-irq *lvp*)))
    (setf (lvp-irq *lvp*) 0)
    i))

;;; ---- the GPU's events ------------------------------------------------------------------------
;;; The machine is the consumer of the command processor's events
;;; (isa.pm4's pm4-event, defined again here as the PS3's present.lisp does
;;; rsx-event). For now: at --log 3, each program a draw or dispatch uses
;;; is listed once (its GCN instructions' names, src/isa/gcn's decoder) to
;;; the log, to see what a game's shaders need. The presenter's draws come
;;; here with the GCN -> SPIR-V translation (TODO).

(declaim (type (simple-array u64 (256)) *gpu-listed*) (type u32 *gpu-listed-count*))
(defparameter *gpu-listed* (make-array 256 :element-type 'u64 :initial-element 0))
(defparameter *gpu-listed-count* 0)

(defun gpu-list-program (kind address)
  "list the GCN program at ADDRESS once (to the log)"
  (declare (type u32 kind) (type u64 address))
  (when (or (= address 0) (>= *gpu-listed-count* 256)) (return-from gpu-list-program nil))
  (dotimes (i *gpu-listed-count*)
    (when (= (aref *gpu-listed* i) address) (return-from gpu-list-program nil)))
  (setf (aref *gpu-listed* *gpu-listed-count*) address)
  (setq *gpu-listed-count* (+ *gpu-listed-count* 1))
  (host-write-string (case kind (0 "gcn: vs ") (1 "gcn: ps ") (otherwise "gcn: cs "))) (host-write-hex address 8)
  (host-write-string ":")
  (let ((at (wrap 32 address)) (n 0))
    (declare (type u32 at n))
    (loop
      (when (>= n 2048) (return))
      (let* ((lo (mem-read 32 at :le)) (hi (mem-read 32 (+ at 4) :le)) (op (isa.gcn:gcn-decode lo hi)))
        (host-write-string " ")
        (isa.gcn:gcn-say-op op)
        ;; the size with a literal (v_madmk/v_madak's K too: src/isel/amdspvt.lisp)
        (setq at (wrap 32 (+ at (* 4 (isel::gcn-insn-dwords lo))))
              n (+ n 1))
        (when (or (= lo #xBF810000) (< (isa.gcn::gcn-format-of lo) 0)) (return))))
    (host-newline)
    ;; the program's words (for an outside disassembler: llvm-mc -triple=amdgcn -mcpu=bonaire --disassemble)
    (host-write-string "gcn-words ") (host-write-hex address 8) (host-write-string ":")
    (let ((p (wrap 32 address)))
      (declare (type u32 p))
      (loop
        (when (>= p at) (return))
        (host-write-string " 0x") (host-write-hex (mem-read 32 p :le) 8)
        (setq p (wrap 32 (+ p 4))))))
  (host-newline)
  nil)

(defparameter *vs-walk* (isel:make-gcn-walk :stage 0))
(defparameter *ps-walk* (isel:make-gcn-walk :stage 1))
(defparameter *cs-walk* (isel:make-gcn-walk :stage 2))
(defparameter *xl* (isel:make-gcn-xl))

(defun gpu-walk (lvp w pgm user &optional (nuser 16))
  "walk the GCN program at PGM with NUSER user SGPRs from USER -> 1 or 0"
  (declare (type lvp lvp) (type isel:gcn-walk w) (type u32 pgm user nuser))
  (let ((address (wrap 32 (ash (logior (pm4-reg lvp pgm) (ash (ldb (byte 8 0) (pm4-reg lvp (+ pgm 1))) 32)) 8))))
    (when (= address 0) (return-from gpu-walk 0))
    (dotimes (i 16)
      (let ((v (if (< i nuser) (pm4-reg lvp (+ user i)) 0)))
        (setf (aref (isel:gw-table w) i) v (aref (isel:gw-sgpr w) i) v)))
    (isel:gcn-walk-program w address)))

(defun gpu-module (p w ps-ena extra)
  "compile or look up walked GCN stage W via amdgrv -> core:grv -> present-vkgfx-module"
  (declare (type present:present p) (type isel:gcn-walk w) (type u32 ps-ena) (type u64 extra))
  (let* ((cs (= (isel:gw-stage w) 2))
         (st (cond (cs (gfx-code shade-stage compute))
                   ((= (isel:gw-stage w) 1) (gfx-code shade-stage fragment))
                   (t (gfx-code shade-stage vertex)))))
    (declare (type u32 st))
    (present:present-vkgfx-module
      (present:*vkgfx* p (wrap 64 (logxor (isel:gw-hash w) (* ps-ena #x9E3779B9) extra)) st
       :sb-readonly (if cs 0 1) :lds-dwords (if cs (isel::gx-lds-dwords *xl*) 0)
       :local-x (if cs (isel::gx-cs-x *xl*) 0) :local-y (if cs (isel::gx-cs-y *xl*) 0) :local-z (if cs (isel::gx-cs-z *xl*) 0)
       :translate (isel:amdgrv-translate *xl* w ps-ena)
       :copy-iface (isel:amdgrv-copy-iface isel:*gs-iface*)
       :failed-code (isel:gx-failed *xl*)))))

(defun gpu-texture-image (p g u)
  "ensure unit U's detiled image in the shared presenter cache -> slot+1 or 0"
  (declare (type present:present p) (type gfx g) (type u8 u))
  (let* ((code (gfx-ref g texture u format)) (side (gcn-format-block-side code))
         (gbytes (gcn-format-bytes code)) (w (gfx-ref g texture u width)) (h (gfx-ref g texture u height))
         (d (gfx-ref g texture u depth)) (wb (floor (+ w side -1) side)) (hb (floor (+ h side -1) side))
         (geo (pm4-texture-geometry g u)) (pitch (ldb (byte 32 0) geo)) (rows (ldb (byte 32 32) geo))
         (mode (gfx-ref g texture u tile-mode)) (base (wrap 32 (gfx-ref g texture u address))))
    (declare (type u32 code side gbytes w h d wb hb pitch rows mode base))
    (present:present-vkgfx-texture-image
      (present:*vkgfx* p g u w h d wb hb gbytes (= (gfx-ref g texture u layout) (gfx-code texture-layout amd-tiled))
       (present:present-vk-texture-shape-key g u) (* pitch rows d gbytes) x y z :allow-3d t :track-stats t)
      (wrap 32 (+ base (* (+ (* z pitch rows) (* y pitch)) gbytes)))
      (wrap 32 (+ base (* z pitch rows gbytes) (tile-offset mode (* 8 gbytes) x y pitch rows))))))

(defun gpu-prepare-textures (p g w first)
  "prepare walk W's sampled textures at units FIRST.. -> unit bitmask"
  (declare (type present:present p) (type gfx g) (type isel:gcn-walk w) (type u8 first))
  (let ((img (isel:gw-img w)))
    (present:present-vkgfx-prepare-textures
      (present:*vkgfx* p g first (min (isel:gw-nimg w) (if (= first 0) 16 4)) k u key :depth-rtt t :allow-3d t)
      (progn (gcn-derive-image g u img (* 12 k) (aref (isel:gw-img-shadow w) k)) (gfx-ref g texture u enable))
      (progn (dotimes (i 4) (setq key (present:present-mix key (aref img (+ (* 12 k) 8 i)))))
             (setq key (present:present-mix key (aref (isel:gw-img-shadow w) k))))
      (gpu-texture-image p g u))))

(defun gpu-draw (lvp)
  "run LVP's draw through the guest-agnostic presenter layer"
  (declare (type lvp lvp))
  (let* ((g (lvp-gfx lvp)) (ena (pm4-reg lvp isa.pm4::+spi-ps-input-ena+))
         (rect (if (= (pm4-reg lvp isa.pm4::+vgt-primitive-type+) #x11) 1 0)) (dclear 0) (cntl-hash 0))
    (declare (type u32 ena rect dclear) (type u64 cntl-hash))
    (present:present-vkgfx-draw
      (present:*vkgfx* g (lvp-draw-count lvp) (= (lvp-draw-index lvp) 1) p pg
       :rect-p (= rect 1)
       :walk-form (if (or (= (gpu-walk lvp *vs-walk* isa.pm4::+spi-shader-pgm-lo-vs+ isa.pm4::+spi-shader-user-data-vs-0+) 0)
                          (= (gpu-walk lvp *ps-walk* isa.pm4::+spi-shader-pgm-lo-ps+ isa.pm4::+spi-shader-user-data-ps-0+) 0))
                      0
                      (progn
                        (setq cntl-hash (pm4-ps-cntl-fill lvp isa.pm4::+spi-ps-input-cntl-0+ (isel::gx-ps-cntl *xl*)))
                        (setf (isel:gx-rect *xl*) rect) 1))
       :compile-vs (gpu-module p *vs-walk* 0 (* rect #x52454354))
       :compile-fs (gpu-module p *ps-walk* ena cntl-hash)
       :stage-data (present:present-vkgfx-stage-draw-data
                     (p isel:+gcn-data-buffers+ isel:+gcn-table-dwords+ *vs-walk* *ps-walk*
                      isel:gw-nbuf isel:gw-buf-addr isel:gw-buf-bytes isel:gw-buf-slot isel:gw-table isel:gw-tn
                      :rect-p (= rect 1) :indexed-p (= (lvp-draw-index lvp) 1) :count (lvp-draw-count lvp)
                      :rect-slot isel:+gcn-rect-indices+ :index-var k :index-form (pm4-index lvp k)))
       :prepare-textures (logior (gpu-prepare-textures p g *ps-walk* 0) (gpu-prepare-textures p g *vs-walk* 16))
       :clear-form (let ((aspects (pm4-depth-clear-aspects lvp g (present:pr-pass-depth p))))
                     (declare (type u32 aspects))
                     (setq dclear (if (and (logbitp 1 aspects) (logbitp 0 (pm4-reg lvp #xA000))) 1 0))
                     (unless (= aspects 0)
                       (present:present-clear-pass-rect p aspects 0 0.0 0.0 0.0 0.0
                                                        (min 1.0 (max 0.0 (bits-f32 (pm4-reg lvp #xA00B))))
                                                        (ldb (byte 8 0) (pm4-reg lvp #xA00A)) 0 0
                                                        (present:pr-pass-width p) (present:pr-pass-height p))))
       :patch-pipeline (when (= dclear 1) (setf (gfx-ref pg depth write) 0))
       :blend-r (bits-f32 (pm4-reg lvp #xA105)) :blend-g (bits-f32 (pm4-reg lvp #xA106))
       :blend-b (bits-f32 (pm4-reg lvp #xA107)) :blend-a (bits-f32 (pm4-reg lvp #xA108))
       :index-var k :index-form (pm4-index lvp k)))))

(defun gpu-dispatch (lvp)
  "run LVP's compute dispatch through the guest-agnostic presenter layer"
  (declare (type lvp lvp))
  (let* ((g (lvp-gfx lvp)) (w *cs-walk*) (x *xl*) (cs-img (present:vgx-cs-img present:*vkgfx*))
         (rsrc2 (pm4-reg lvp (+ isa.pm4::+compute-pgm-rsrc1+ 1)))
         (tx (ldb (byte 16 0) (pm4-reg lvp isa.pm4::+compute-num-thread-x+)))
         (ty (ldb (byte 16 0) (pm4-reg lvp (+ isa.pm4::+compute-num-thread-x+ 1))))
         (tz (ldb (byte 16 0) (pm4-reg lvp (+ isa.pm4::+compute-num-thread-x+ 2))))
         (lds (* 128 (ldb (byte 9 15) rsrc2))))
    (declare (type u32 rsrc2 tx ty tz lds))
    (present:present-vkgfx-dispatch
      (present:*vkgfx* p 20 (isel:gw-nsto w) (isel::gx-sto-format x) (isel:gw-hash w)
       rsrc2 tx ty tz lds (lvp-dispatch-x lvp) (lvp-dispatch-y lvp) (lvp-dispatch-z lvp) extra
       :walk-form (let ((ok (gpu-walk lvp w isa.pm4::+compute-pgm-lo+ isa.pm4::+compute-user-data-0+ (ldb (byte 5 1) rsrc2))))
                    (when (= ok 1)
                      (setf (isel::gx-cs-rsrc2 x) rsrc2 (isel::gx-cs-x x) tx (isel::gx-cs-y x) ty (isel::gx-cs-z x) tz
                            (isel::gx-lds-dwords x) lds))
                    ok)
       :prepare-storage (present:pair-prepare-storage-images
                          ((present:vgx-pc present:*vkgfx*) p g (isel:gw-nsto w) (isel::gx-sto-format x) 16 k u :post-reject-vk t)
                          (progn (dotimes (i 12) (setf (aref cs-img (+ (* 12 k) i)) (if (< i 8) (aref (isel:gw-sto w) (+ (* 8 k) i)) 0)))
                                 (gcn-derive-image g u cs-img (* 12 k) 0))
                          (gpu-texture-image p g u))
       :prepare-textures (gpu-prepare-textures p g w 0)
       :compile-module (gpu-module p w 0 extra)
       :stage-data (present:pair-stage-compute-data p (isel:gw-nbuf w) (isel:gw-buf-addr w) (isel:gw-buf-bytes w)
                                                    (isel:gw-buf-slot w) (isel:gw-table w) (isel:gw-tn w)
                                                    (present:pc-cs-buf-off (present:vgx-pc present:*vkgfx*)) isel:+gcn-data-buffers+)
       :nbuf (isel:gw-nbuf w) :buf-wr (isel:gw-buf-wr w) :buf-addr (isel:gw-buf-addr w) :buf-bytes (isel:gw-buf-bytes w)
       :addr-var addr :on-writeback (pm4-meta-cleared lvp addr)))))

(defun pm4-event (lvp kind)
  (declare (type lvp lvp) (type u8 kind))
  (let ((vx present:*vkgfx*))
    (when (= kind +pm4-event-draw+)
      (let ((skips (present:vgx-skips vx)))
        (gpu-draw lvp)
        (unless (= skips (present:vgx-skips vx))
          (say 2 "gpu: draw " (udec (lvp-draws lvp)) " skipped: why " (udec (present:vgx-why vx))
               " failed op " (hex (present:vgx-failed-op vx) 1) " walks " (udec (isel:gw-why *vs-walk*))
               " " (udec (isel:gw-why *ps-walk*)))
          (when (and (>= *fmt-verbose* 2) (> (present:vgx-failed-op vx) 0) (< (present:vgx-failed-op vx) #x10000))
            (host-write-string "gpu: failed opcode ")
            (isa.gcn:gcn-say-op (- (present:vgx-failed-op vx) 1))
            (host-newline)))))
    (when (= kind +pm4-event-dispatch+)
      (let ((skips (present:vgx-dispatch-skips vx)))
        (gpu-dispatch lvp)
        (say 2 "gpu: dispatch " (udec (lvp-dispatches lvp)) " " (udec (lvp-dispatch-x lvp)) "x" (udec (lvp-dispatch-y lvp))
             "x" (udec (lvp-dispatch-z lvp)) " threads " (hex (pm4-reg lvp #x2E07) 1) " " (hex (pm4-reg lvp #x2E08) 1)
             " " (hex (pm4-reg lvp #x2E09) 1) " rsrc2 " (hex (pm4-reg lvp #x2E13) 1)
             " skips " (udec (- (present:vgx-dispatch-skips vx) skips)) " why " (udec (present:vgx-dispatch-why vx))
             " failed op " (hex (present:vgx-failed-op vx) 1) " walk " (udec (isel:gw-why *cs-walk*))))))
  (when (>= *fmt-verbose* 2)
    (let ((gfx (lvp-gfx lvp)))
      (cond ((= kind +pm4-event-draw+)
             (gpu-list-program 0 (gs program (gfx-code shade-stage vertex) identity))
             (gpu-list-program 1 (gs program (gfx-code shade-stage fragment) identity)))
            ((= kind +pm4-event-dispatch+)
             (gpu-list-program 2 (ash (logior (pm4-reg lvp #x2E0C) (ash (ldb (byte 8 0) (pm4-reg lvp #x2E0D)) 32)) 8))))))
  nil)
