;; Hardware-calibrated Adreno GPU cost models (Amberlith soccost on SM6115 & SM8750):
;; verify ADRENO-A610 and ADRENO-A830 register cleanly without clobbering *COST-GPU*,
;; preserve pass-host :adreno, and carry real silicon KGSL/Vulkan rates.
(in-package :isa.adreno)

(let* ((*print-pretty* nil)
       (m610 (find-cost-model 'adreno-a610))
       (m830 (find-cost-model 'adreno-a830))
       (p610 (costm-props m610))
       (p830 (costm-props m830)))
  (format t "host-gpu-untouched: ~A~%" (null *cost-gpu*))
  (format t "pass-host-ok: ~A~%" (not (null (member :adreno (passplan-hosts)))))
  (format t "a610: soc=~A kgsl-submit=~D vk-submit=~D rb1m=~D copy1m=~D fill1m=~D~%"
          (getf p610 :soc) (getf p610 :kgsl-submit-ns) (getf p610 :vk-submit-wait-ns)
          (getf p610 :vk-readback-1m-mbps) (getf p610 :vk-copy-1m-mbps) (getf p610 :vk-fill-1m-mbps))
  (format t "a830: soc=~A kgsl-submit=~D vk-submit=~D rb1m=~D copy1m=~D fill1m=~D~%"
          (getf p830 :soc) (getf p830 :kgsl-submit-ns) (getf p830 :vk-submit-wait-ns)
          (getf p830 :vk-readback-1m-mbps) (getf p830 :vk-copy-1m-mbps) (getf p830 :vk-fill-1m-mbps))
  (format t "a830-kgsl-faster-than-vk: ~A~%"
          (< (getf p830 :kgsl-submit-ns) (getf p830 :vk-submit-wait-ns)))
  (format t "a830-faster-than-a610: ~A~%"
          (and (< (getf p830 :kgsl-submit-ns) (getf p610 :kgsl-submit-ns))
               (> (getf p830 :vk-readback-1m-mbps) (getf p610 :vk-readback-1m-mbps))
               (> (getf p830 :vk-copy-1m-mbps) (getf p610 :vk-copy-1m-mbps))
               (> (getf p830 :vk-fill-1m-mbps) (getf p610 :vk-fill-1m-mbps)))))
