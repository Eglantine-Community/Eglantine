;;;; cost.lisp - Adreno's declarative render-pass and barrier cost model (src/core/passplan.lisp).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Tile-based deferred renderer (TBDR) with on-chip GMEM tile memory (ubwc.lisp):
;;;;   - Moving a tile between sysmem RAM and GMEM (:load-ram / :store-ram) is very expensive, while
;;;;     in-tile fast clear (:load-clear) and on-chip GMEM tile reads (:tile-read, framebuffer fetch /
;;;;     programmable blend) stay on chip for near-zero bandwidth.
;;;;   - The 2D blitter engine (:2d, present.lisp) handles copies, fills, resolves and scanout blits
;;;;     cheaper than compute or 3D, sequentially on the command processor ring.
;;;;   - Surgical PM4 CP_EVENT_WRITE cache syncs (CCU color/depth flush, UCHE texture/vertex/shader
;;;;     invalidate, 2D CCU sync) avoid the heavy CP_WAIT_FOR_IDLE full pipeline drain.

(in-package :isa.adreno)

(define-pass-host :adreno
  :architecture :tbdr
  :engines ((:cpu      :memory :host :pass-capable nil
                       :ops (:draw :clear :clear-masked :dispatch :copy :fill :resolve :write-back :flip)
                       :base-cost 20 :launch-cost 0 :per-item-cost 32
                       :op-item-cost ((:clear . 1) (:copy . 1) (:fill . 1) (:write-back . 1))
                       :switch-cost 0 :async-with (:graphics :compute :2d))
            (:graphics :memory :host :pass-capable t
                       :ops (:draw :draw-indirect :clear :clear-masked :resolve :flip)
                       :base-cost 5 :launch-cost 16000 :per-item-cost 2
                       :op-item-cost ((:clear . 0))
                       :switch-cost 20 :async-with (:cpu))
            (:compute  :memory :host :pass-capable nil
                       :ops (:dispatch :dispatch-indirect :copy :fill :write-back)
                       :base-cost 5 :op-cost ((:copy . 10) (:fill . 8))
                       :launch-cost 15000 :per-item-cost 2 :op-item-cost ((:copy . 0) (:fill . 0))
                       :switch-cost 24 :async-with (:cpu))
            (:2d       :memory :host :pass-capable nil
                       :ops (:copy :fill :clear :resolve :write-back :flip)
                       :base-cost 3 :launch-cost 10000 :per-item-cost 0
                       :switch-cost 14 :async-with (:cpu)))
  :pass-cost (:begin 90 :end 90 :load-ram 240 :store-ram 240 :load-clear 6
              :tile-read 4 :pixel-interlock nil)
  :barriers ((:adreno-uche-inv-vtx     :cost 10  :domains (:vertex))
             (:adreno-uche-inv-tex     :cost 12  :domains (:texture))
             (:adreno-uche-flush-shdr  :cost 16  :domains (:shader))
             (:adreno-ccu-inv-2d       :cost 16  :domains (:copy))
             (:adreno-ccu-flush-color  :cost 22  :domains (:color))
             (:adreno-ccu-flush-depth  :cost 22  :domains (:depth))
             (:adreno-host-sync        :cost 34  :domains (:host))
             (:adreno-wait-for-idle    :cost 180 :domains (:all))))
