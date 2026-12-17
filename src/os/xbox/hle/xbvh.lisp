;;;; xbvh.lisp - XboxBvhBuilder: the builder object, its flags, the argument checks and the refusals of the GPU builds (XboxBvhBuilder.dll).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Facts from [BLACKWALL2] (commit 04b83c3): src/shims/xbox_bvh_builder_shim.cpp (the object's three words, the
;;;; constructor and destructor, the morton flag, the checks of each entry point, the rehydrate, discard and serialize
;;;; answers, ValidateRehydrate's rules), xbox_bvh_builder.def (the export names and their order), and the
;;;; xbox_bvh_builder_gpu.h / _lifetimes.h / _rt_cache.h headers (the device side: not described here).
;;;;
;;;; Facts used, in short:
;;;; - The object is 24 bytes at the title's address: device 0, flags 8 (bit 0 rehydrate-only, bit 1 the 64-bit morton
;;;;   codes), reserved 16. The constructor writes the device and the rehydrate-only flag; the destructor clears the 24 bytes.
;;;; - Set64BitMortonCodes sets or clears bit 1 (null object: nothing).
;;;; - ValidateRehydrate(desc): E_INVALIDARG for a null desc, a bottom-level build with no geometry, or a top-level build
;;;;   with a pointer layout (descs_layout 1); S_OK else. The desc's inputs are at 8: kind 0 top-level / 1 bottom-level,
;;;;   num_descs 16, descs_layout 20.
;;;; - Rehydrate (from a blob): E_INVALIDARG for a null destination, a null blob, or a zero size or result size.
;;;;   Batched rehydrate: E_INVALIDARG for a null object, or zero descs with a null list; zero descs is S_OK.
;;;; - Discard: E_INVALIDARG for a zero address, and for an address this builder kept (no kept structure here: see the header).
;;;; - Serialize: E_INVALIDARG for a zero address or a null out size; the out size is written as 0 first.
;;;; - GetRaytracingAccelerationStructurePrebuildInfo: the out record of 3 u64 (result, scratch, update scratch).
;;;;
;;;; Ours:
;;;; - The builds, the copy, the rehydrates from a device, serialization, and the CPU check of a result build a structure
;;;;   with the device's driver. None is described here, so each is refused and counted in *BVH-REFUSED* (see the codes
;;;;   below). An HRESULT refusal is E_FAIL (80004005h); a void one does nothing.
;;;; - The prebuild sizes come from the device's driver (the shim asks the D3D12 device). They are written as 0 and counted
;;;;   (code 5): a title that sizes a buffer from them would get a zero size, which is why this is a refusal and not a result.
;;;; - Codes: 0 BuildRaytracingAccelerationStructure, 1 Batched2X, 2 BatchedX, 3 CopyRaytracingAccelerationStructure,
;;;;   4 CpuValidateResultX, 5 GetRaytracingAccelerationStructurePrebuildInfo, 6 Serialize, 7 Rehydrate (device),
;;;;   8 Rehydrate from blob, 9 Rehydrate Batched (2X and X).
;;;; - The shim's flat C names (XboxBvhGetPrebuildInfo, XboxBvhBuildBlas, ... XboxBvhDestroy: 8 of the .def's 24) are
;;;;   the shim's own ABI, not in the console's export table (src/os/xbox/gen/exports.lisp), so they are not implemented here.
;;;; - The 16 mangled names of the table have no prototype there: each entry gives its :ret and :args here, from the
;;;;   mangling (this first, then the parameters in order; _N bool, _K 64-bit, I 32-bit, W4 enum as 32-bit).

(in-package :os.xbox)

(defconstant +bvh-e-invalidarg+ #x80070057)
(defconstant +bvh-e-fail+ #x80004005)
(defconstant +bvh-obj-size+ 24)

(declaim (type (simple-array u32 (10)) *bvh-refused*))
(defparameter *bvh-refused* (make-array 10 :element-type 'u32 :initial-element 0))

(defun xbvh-reset ()
  (dotimes (i 10) (setf (aref *bvh-refused* i) 0))
  nil)

(defun bvh-refuse (code)
  (declare (type u32 code))
  (setf (aref *bvh-refused* code) (+ (aref *bvh-refused* code) 1))
  nil)

(defun bvh-fail (code)
  (declare (type u32 code))
  (bvh-refuse code)
  +bvh-e-fail+)

;;; ---- the object ---------------------------------------------------------------------------------

(defxhle "XboxBvhBuilder.dll" "??0XboxBvhBuilder@@QEAA@PEAUID3D12Device11@@_N@Z"
  :ret :addr :args ((this :addr) (device :addr) (rehydrate-only :bool))
  (progn
    (when (/= this 0)
      (mem-write 64 this device :le)
      (mem-write 64 (+ this 8) (if (= rehydrate-only 1) 1 0) :le)
      (mem-write 64 (+ this 16) 0 :le))
    this))

(defxhle "XboxBvhBuilder.dll" "??1XboxBvhBuilder@@QEAA@XZ"
  :ret :void :args ((this :addr))
  (progn
    (when (/= this 0)
      (dotimes (i 3) (mem-write 64 (+ this (* 8 i)) 0 :le)))
    0))

(defxhle "XboxBvhBuilder.dll" "?Set64BitMortonCodes@XboxBvhBuilder@@QEAAX_N@Z"
  :ret :void :args ((this :addr) (enable :bool))
  (progn
    (when (/= this 0)
      (let ((flags (mem-read 64 (+ this 8) :le)))
        (declare (type u64 flags))
        (mem-write 64 (+ this 8)
                   (if (= enable 1) (logior flags 2) (logand flags (logxor #xFFFFFFFFFFFFFFFF 2)))
                   :le)))
    0))

;;; ---- the checks and the answers that need no device --------------------------------------------

(defxhle "XboxBvhBuilder.dll" "?ValidateRehydrateAccelerationStructureBuildDesc@XboxBvhBuilder@@QEAAJPEBUD3D12_BUILD_RAYTRACING_ACCELERATION_STRUCTURE_DESC@@@Z"
  :ret :i32 :args ((this :addr) (desc :addr))
  (let ((kind 0) (num 0) (layout 0))
    (declare (type u32 kind num layout))
    (cond ((= desc 0) +bvh-e-invalidarg+)
          (t (setq kind (mem-read 32 (+ desc 8) :le)
                   num (mem-read 32 (+ desc 16) :le)
                   layout (mem-read 32 (+ desc 20) :le))
             (cond ((and (= kind 1) (= num 0)) +bvh-e-invalidarg+)
                   ((and (= kind 0) (/= layout 0)) +bvh-e-invalidarg+)
                   (t 0))))))

(defxhle "XboxBvhBuilder.dll" "?DiscardRaytracingAccelerationStructureX@XboxBvhBuilder@@QEAAJ_K@Z"
  :ret :i32 :args ((this :addr) (structure-va :u64))
  ;; no structure is kept by this builder (every build is refused), so no address is one of its own
  (progn structure-va +bvh-e-invalidarg+))

(defxhle "XboxBvhBuilder.dll" "?SerializeRaytracingAccelerationStructureX@XboxBvhBuilder@@QEAAJ_KPEAX_KPEA_K@Z"
  :ret :i32 :args ((this :addr) (structure-va :u64) (blob :addr) (blob-size :u64) (out-size :addr))
  (if (or (= this 0) (= structure-va 0) (= out-size 0))
      +bvh-e-invalidarg+
      (progn (mem-write 64 out-size 0 :le)
             (bvh-fail 6))))

(defxhle "XboxBvhBuilder.dll" "?GetRaytracingAccelerationStructurePrebuildInfo@XboxBvhBuilder@@QEAAXPEBUD3D12_BUILD_RAYTRACING_ACCELERATION_STRUCTURE_INPUTS@@PEBUD3D12XBOX_XDXR_STREAM_DESC@@PEAUD3D12_RAYTRACING_ACCELERATION_STRUCTURE_PREBUILD_INFO@@@Z"
  :ret :void :args ((this :addr) (inputs :addr) (stream-desc :addr) (out-info :addr))
  (progn
    (when (/= out-info 0)
      (mem-write 64 out-info 0 :le)
      (mem-write 64 (+ out-info 8) 0 :le)
      (mem-write 64 (+ out-info 16) 0 :le))
    (bvh-refuse 5)
    0))

;;; ---- the builds, copies and rehydrates on the device: refused ---------------------------------

(defxhle "XboxBvhBuilder.dll" "?BuildRaytracingAccelerationStructure@XboxBvhBuilder@@QEAAXPEAUID3D12GraphicsCommandList4@@PEBUD3D12_BUILD_RAYTRACING_ACCELERATION_STRUCTURE_DESC@@IPEBUD3D12_RAYTRACING_ACCELERATION_STRUCTURE_POSTBUILD_INFO_DESC@@@Z"
  :ret :void :args ((this :addr) (cmd-list :addr) (desc :addr) (num-postbuild :u32) (postbuild :addr))
  (progn (bvh-refuse 0) 0))

(defxhle "XboxBvhBuilder.dll" "?BuildRaytracingAccelerationStructureBatched2X@XboxBvhBuilder@@QEAAXPEAUID3D12GraphicsCommandList6@@IPEBUD3D12XBOX_BUILD_RAYTRACING_ACCELERATION_STRUCTURE_BATCHED_DESC2@@@Z"
  :ret :void :args ((this :addr) (cmd-list :addr) (num-descs :u32) (descs :addr))
  (progn (bvh-refuse 1) 0))

(defxhle "XboxBvhBuilder.dll" "?BuildRaytracingAccelerationStructureBatchedX@XboxBvhBuilder@@QEAAXPEAUID3D12GraphicsCommandList4@@IPEBUD3D12_BUILD_RAYTRACING_ACCELERATION_STRUCTURE_DESC@@@Z"
  :ret :void :args ((this :addr) (cmd-list :addr) (num-descs :u32) (descs :addr))
  (progn (bvh-refuse 2) 0))

(defxhle "XboxBvhBuilder.dll" "?CopyRaytracingAccelerationStructure@XboxBvhBuilder@@QEAAXPEAUID3D12GraphicsCommandList4@@_K1W4D3D12_RAYTRACING_ACCELERATION_STRUCTURE_COPY_MODE@@@Z"
  :ret :void :args ((this :addr) (cmd-list :addr) (dest-va :u64) (src-va :u64) (mode :u32))
  (progn
    ;; a copy with a zero address does nothing (the shim's check), the rest is the device's
    (if (or (= dest-va 0) (= src-va 0)) 0 (bvh-refuse 3))
    0))

(defxhle "XboxBvhBuilder.dll" "?CpuValidateResultX@XboxBvhBuilder@@QEAAXPEAUID3D12GraphicsCommandList4@@PEBUD3D12_BUILD_RAYTRACING_ACCELERATION_STRUCTURE_DESC@@@Z"
  :ret :void :args ((this :addr) (cmd-list :addr) (desc :addr))
  (progn (bvh-refuse 4) 0))

(defxhle "XboxBvhBuilder.dll" "?RehydrateRaytracingAccelerationStructureBatched2X@XboxBvhBuilder@@QEAAJPEAUID3D12GraphicsCommandList8@@IPEBUD3D12_BUILD_RAYTRACING_ACCELERATION_STRUCTURE_DESC@@PEB_K@Z"
  :ret :i32 :args ((this :addr) (cmd-list :addr) (num-descs :u32) (descs :addr) (src-vas :addr))
  (cond ((or (= this 0) (and (> num-descs 0) (= descs 0))) +bvh-e-invalidarg+)
        ((= num-descs 0) 0)
        (t (bvh-fail 9))))

(defxhle "XboxBvhBuilder.dll" "?RehydrateRaytracingAccelerationStructureBatchedX@XboxBvhBuilder@@QEAAJPEAUID3D12GraphicsCommandList8@@IPEBUD3D12_BUILD_RAYTRACING_ACCELERATION_STRUCTURE_DESC@@@Z"
  :ret :i32 :args ((this :addr) (cmd-list :addr) (num-descs :u32) (descs :addr))
  (cond ((or (= this 0) (and (> num-descs 0) (= descs 0))) +bvh-e-invalidarg+)
        ((= num-descs 0) 0)
        (t (bvh-fail 9))))

(defxhle "XboxBvhBuilder.dll" "?RehydrateRaytracingAccelerationStructureX@XboxBvhBuilder@@QEAAJPEAUID3D12Device11@@PEBUD3D12_BUILD_RAYTRACING_ACCELERATION_STRUCTURE_DESC@@@Z"
  :ret :i32 :args ((this :addr) (device :addr) (desc :addr))
  (if (= desc 0) +bvh-e-invalidarg+ (bvh-fail 7)))

(defxhle "XboxBvhBuilder.dll" "?RehydrateRaytracingAccelerationStructureFromBlobX@XboxBvhBuilder@@QEAAJ_KPEBX_K_K@Z"
  :ret :i32 :args ((this :addr) (dest-va :u64) (blob :addr) (blob-size :u64) (result-bytes :u64))
  (if (or (= this 0) (= dest-va 0) (= blob 0) (= blob-size 0) (= result-bytes 0))
      +bvh-e-invalidarg+
      (bvh-fail 8)))
