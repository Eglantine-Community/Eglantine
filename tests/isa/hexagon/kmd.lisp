;;;; kmd.lisp - FastRPC mainline & Android adsprpc ABI numbers, scalars, and mock submission traces.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :isa.hexagon)

;; 1. Verify exact Linux mainline <uapi/misc/fastrpc.h> and Android adsprpc_shared.h ioctl numbers & sizes
(defparameter *expected-mainline-ioctls*
  '(("FASTRPC_IOCTL_ALLOC_DMA_BUFF"     #xC0105201)
    ("FASTRPC_IOCTL_FREE_DMA_BUFF"      #xC0045202)
    ("FASTRPC_IOCTL_INVOKE"             #xC0105203)
    ("FASTRPC_IOCTL_INIT_ATTACH"        #x00005204)
    ("FASTRPC_IOCTL_INIT_CREATE"        #xC0185205)
    ("FASTRPC_IOCTL_MMAP"               #xC0205206)
    ("FASTRPC_IOCTL_MUNMAP"             #xC0105207)
    ("FASTRPC_IOCTL_INIT_ATTACH_SNS"    #x00005208)
    ("FASTRPC_IOCTL_INIT_CREATE_STATIC" #xC0105209)
    ("FASTRPC_IOCTL_MEM_MAP"            #xC040520A)
    ("FASTRPC_IOCTL_MEM_UNMAP"          #xC030520B)
    ("FASTRPC_IOCTL_INVOKEV2"           #xC038520C)
    ("FASTRPC_IOCTL_GET_DSP_INFO"       #xC01C520D)))

(defparameter *expected-adsprpc-ioctls*
  '(("ADSPRPC_IOCTL_INVOKE"       #xC0105201)
    ("ADSPRPC_IOCTL_MMAP"         #xC0205202)
    ("ADSPRPC_IOCTL_MUNMAP"       #xC0105203)
    ("ADSPRPC_IOCTL_INVOKE_FD"    #xC0185204)
    ("ADSPRPC_IOCTL_SETMODE"      #xC0045205)
    ("ADSPRPC_IOCTL_INIT"         #xC0285206)
    ("ADSPRPC_IOCTL_INVOKE_ATTRS" #xC0205207)
    ("ADSPRPC_IOCTL_GETINFO"      #xC0045208)
    ("ADSPRPC_IOCTL_INIT_ATTRS"   #xC030520A)
    ("ADSPRPC_IOCTL_CONTROL"      #xC00C520C)))

(let ((bad 0))
  (format t "=== Mainline FastRPC ioctls ===~%")
  (dolist (e *expected-mainline-ioctls*)
    (let ((got (fastrpc-ioctl-number (first e))))
      (format t "~A: ~8,'0X~%" (first e) got)
      (unless (= got (second e))
        (incf bad)
        (format t "  BAD: expected ~8,'0X~%" (second e)))))
  (format t "=== Android adsprpc ioctls ===~%")
  (dolist (e *expected-adsprpc-ioctls*)
    (let ((got (adsprpc-ioctl-number (first e))))
      (format t "~A: ~8,'0X~%" (first e) got)
      (unless (= got (second e))
        (incf bad)
        (format t "  BAD: expected ~8,'0X~%" (second e)))))
  (format t "=== Struct layouts ===~%")
  (dolist (name (append *fastrpc-struct-names* '("fastrpc_invokev2") *adsprpc-struct-names*))
    (let ((s (kmd-struct name)))
      (format t "~A: ~D bytes~{ ~{~A@~D~}~}~%" (first s) (second s)
              (mapcar (lambda (f) (list (first f) (second f))) (fourth s)))))
  (when (> bad 0) (error "FastRPC ioctl mismatch: ~D wrong" bad)))

;; 2. FASTRPC_SCALARS bitfield encoding & decoding round-trip
(format t "~%=== FASTRPC_SCALARS ===~%")
(let ((cases '((0 0 1 1 0 0 #x00010100)
               (0 3 2 1 0 0 #x03020100)
               (5 17 4 2 3 1 #xB1040231)
               (7 31 255 255 15 15 #xFFFFFFFF))))
  (dolist (c cases)
    (destructuring-bind (attr method in out oin oout want) c
      (let ((sc (fastrpc-scalars-ex attr method in out oin oout)))
        (unless (and (= sc want)
                     (= (fastrpc-scalars-attr sc) attr)
                     (= (fastrpc-scalars-method sc) method)
                     (= (fastrpc-scalars-inbufs sc) in)
                     (= (fastrpc-scalars-outbufs sc) out)
                     (= (fastrpc-scalars-inhandles sc) oin)
                     (= (fastrpc-scalars-outhandles sc) oout)
                     (= (fastrpc-scalars-length sc) (+ in out oin oout)))
          (error "FASTRPC_SCALARS mismatch for ~S: got ~8,'0X want ~8,'0X" c sc want))
        (format t "scalars(attr=~D method=~D in=~D out=~D oin=~D oout=~D) = ~8,'0X len=~D~%"
                attr method in out oin oout sc (fastrpc-scalars-length sc)))))
  (unless (= (fastrpc-scalars 3 2 1) #x03020100)
    (error "fastrpc-scalars shorthand mismatch")))

;; 3. Reference kernel submission traces
(defun run-trace (mode)
  (setq *fastrpc-ref-kernel* mode
        *fastrpc-ref-maps* nil
        *fastrpc-ref-next-dmabuf* 10
        *fastrpc-ref-next-va* #x80000000)
  (format t "~%=== kernel ~(~A~) ===~%" mode)
  (let ((d (make-fastrpc-dev)))
    (when (= (fastrpc-open d) 1)
      (format t "open: fd=~D abi=~D domain=~D~%" (fastrpc-fd d) (fastrpc-abi d) (fastrpc-domain d))
      (fastrpc-probe-caps d)
      (format t "caps: arch=~X hvx128=~D vtcm=~X unsigned_pd=~D~%"
              (fastrpc-arch-ver d) (fastrpc-hvx-128b d) (fastrpc-vtcm-page d) (fastrpc-unsigned-pd-ok d))
      (let* ((elf (hex-elf-pack-packets :v73
                                        '(((a2_add :d 0 :s 1 :t 2))
                                          ((j2_jumpr :s 31)))))
             (elf-sz (hex-elf-size elf)))
        (cond
          ((eq mode :mainline-cdsp)
           (let ((eslot (fastrpc-alloc-dmabuf d 4096 0))
                 (islot (fastrpc-alloc-dmabuf d 4096 0))
                 (oslot (fastrpc-alloc-dmabuf d 4096 0)))
             (host-fastrpc-map-put-bytes (aref (fastrpc-buf-map d) eslot) 0 (hex-elf-bytes elf) elf-sz)
             (host-fastrpc-map-write32 (aref (fastrpc-buf-map d) islot) 0 #x11223344)
             (format t "unsigned-pd init: ~D (pd-ready=~D)~%"
                     (fastrpc-init-unsigned-pd d eslot elf-sz) (fastrpc-pd-ready d))
             (format t "mem-map in: ~D va=~X~%"
                     (fastrpc-mem-map d islot (fastrpc-const "FASTRPC_MAP_FD"))
                     (aref (fastrpc-buf-dsp-va d) islot))
             (format t "mem-map out: ~D va=~X~%"
                     (fastrpc-mem-map d oslot (fastrpc-const "FASTRPC_MAP_FD"))
                     (aref (fastrpc-buf-dsp-va d) oslot))
             (fastrpc-invoke-reset d)
             (fastrpc-invoke-add-buf d islot 0 256 0)
             (fastrpc-invoke-add-buf d oslot 0 256 0)
             (format t "invoke: ~D~%" (fastrpc-invoke-call d #x100 2 1 1 0 0))))
          ((eq mode :mainline-adsp)
           (format t "attach: ~D (pd-ready=~D)~%"
                   (fastrpc-init-attach d) (fastrpc-pd-ready d))
           (let ((islot (fastrpc-alloc-dmabuf d 4096 0)))
             (fastrpc-invoke-reset d)
             (fastrpc-invoke-add-buf d islot 0 128 0)
             (format t "invoke: ~D~%" (fastrpc-invoke-call d #x200 1 1 0 0 0))))
          ((eq mode :adsprpc-cdsp)
           (format t "latency qos: ~D~%" (fastrpc-set-latency d 1 2))
           (let ((eslot (fastrpc-register-dmabuf d 20 4096))
                 (islot (fastrpc-register-dmabuf d 21 4096))
                 (oslot (fastrpc-register-dmabuf d 22 4096)))
             (host-fastrpc-map-put-bytes (aref (fastrpc-buf-map d) eslot) 0 (hex-elf-bytes elf) elf-sz)
             (format t "unsigned-pd init: ~D (pd-ready=~D)~%"
                     (fastrpc-init-unsigned-pd d eslot elf-sz) (fastrpc-pd-ready d))
             (format t "mmap in: ~D va=~X~%"
                     (fastrpc-mem-map d islot 0) (aref (fastrpc-buf-dsp-va d) islot))
             (fastrpc-invoke-reset d)
             (fastrpc-invoke-add-buf d islot 0 512 (fastrpc-const "FASTRPC_ATTR_NON_COHERENT"))
             (fastrpc-invoke-add-buf d oslot 0 512 0)
             (format t "invoke: ~D~%" (fastrpc-invoke-call d #x300 4 1 1 0 0))))
          ((eq mode :adsprpc-adsp)
           (format t "attach: ~D (pd-ready=~D)~%"
                   (fastrpc-init-attach d) (fastrpc-pd-ready d)))))
      (fastrpc-close d))))

(run-trace :none)
(run-trace :mainline-cdsp)
(run-trace :mainline-adsp)
(run-trace :adsprpc-cdsp)
(run-trace :adsprpc-adsp)
