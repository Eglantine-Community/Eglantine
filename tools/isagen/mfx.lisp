;;;; mfx.lisp - the i915 MFX back end's C tables, derived from the Intel GPU description (src/isa/i915), for a build.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; docs/media.md, "The i915 MFX back end". Run by buildgen.cmake (ctil --eval after core and the i915 description
;;;; of the build's model: package, model, genxml.lisp, gen/, kmd.lisp, mfx.lisp) into the build's gen/mfxcmd.h,
;;;; never committed. tools/ctil/resolute/media/medmfx.c writes its batches with it and checks them with it; it
;;;; holds no number of its own. What it writes:
;;;;
;;;;   - for each command of the video engine the back end uses (*MFX-USED*, the model's generation): its
;;;;     length, its header's opcode and mask, a function that writes every dword at its genxml defaults
;;;;     (mbo bits set), and a setter a field, MFXC_<CMD>__<FIELD>(p, v) or, in a group, (p, i, v): the bits
;;;;     put where genxml says, an address or an offset whole (its bits in place in the qword its field
;;;;     starts in, as Mesa's __gen_address), an enumeration's values as constants; a struct-typed field's
;;;;     bit, and each struct's setters at a bit (MFXS_<STRUCT>__<FIELD>(p, bit, v));
;;;;   - the batch check's table: each allowed command's opcode, mask, length (its DWord Length field) and
;;;;     the bits of every address it holds, which must lie in the back end's own buffers;
;;;;   - the kernel's interface the back end takes (kmd.lisp): the argument structs' sizes and field offsets,
;;;;     the request numbers on FreeBSD and Linux, the constants;
;;;;   - the model's device id;
;;;;   - the JPEG MCU structures the engine decodes (mfx.lisp's *MFX-JPEG-MCUS*): mfxc_jpeg_mcu;
;;;;   - the mappings (src/isa/i915/mfx.lisp's DEFMFX-MAP): a C function each that fills its command's
;;;;     fields from the H.264 and JPEG descriptions' parsed structures (tools/isagen/mfmt.lisp's mfmt.h).

(in-package :isa.i915)

(defparameter *mfx-used*
  '("MI_NOOP" "MI_BATCH_BUFFER_END" "MI_FLUSH_DW" "MFX_WAIT" "MFX_PIPE_MODE_SELECT" "MFX_SURFACE_STATE"
    "MFX_PIPE_BUF_ADDR_STATE" "MFX_IND_OBJ_BASE_ADDR_STATE" "MFX_BSP_BUF_BASE_ADDR_STATE" "MFX_QM_STATE"
    "MFX_FQM_STATE" "MFD_AVC_PICID_STATE" "MFX_AVC_IMG_STATE" "MFX_AVC_DIRECTMODE_STATE" "MFX_AVC_REF_IDX_STATE"
    "MFX_AVC_WEIGHTOFFSET_STATE" "MFX_AVC_SLICE_STATE" "MFD_AVC_BSD_OBJECT" "MFX_JPEG_PIC_STATE"
    "MFX_JPEG_HUFF_TABLE_STATE" "MFD_JPEG_BSD_OBJECT")
  "the commands the back end writes: the batch check allows these and no other")

(defparameter *mfx-kmd-structs*
  '("drm_version" "drm_gem_close" "drm_i915_getparam" "drm_i915_gem_create" "drm_i915_gem_mmap_offset"
    "drm_i915_gem_exec_object2" "drm_i915_gem_execbuffer2" "drm_i915_gem_wait" "drm_i915_gem_context_create_ext"
    "drm_i915_gem_context_destroy" "drm_i915_gem_context_param"))

(defparameter *mfx-kmd-ioctls*
  '("DRM_IOCTL_VERSION" "DRM_IOCTL_GEM_CLOSE" "DRM_IOCTL_I915_GETPARAM" "DRM_IOCTL_I915_GEM_CREATE"
    "DRM_IOCTL_I915_GEM_MMAP_OFFSET" "DRM_IOCTL_I915_GEM_EXECBUFFER2" "DRM_IOCTL_I915_GEM_WAIT"
    "DRM_IOCTL_I915_GEM_CONTEXT_CREATE_EXT" "DRM_IOCTL_I915_GEM_CONTEXT_DESTROY"
    "DRM_IOCTL_I915_GEM_CONTEXT_SETPARAM"))

(defparameter *mfx-kmd-constants*
  '("I915_PARAM_CHIPSET_ID" "I915_PARAM_HAS_BSD" "I915_EXEC_BSD" "I915_EXEC_NO_RELOC" "I915_EXEC_BATCH_FIRST"
    "EXEC_OBJECT_WRITE" "EXEC_OBJECT_PINNED" "EXEC_OBJECT_SUPPORTS_48B_ADDRESS" "I915_MMAP_OFFSET_WC"
    "I915_MMAP_OFFSET_WB" "I915_CONTEXT_PARAM_BANNABLE" "I915_CONTEXT_PARAM_RECOVERABLE"))

(defun mx-id (name)
  "NAME as a C identifier, upper case: each run of other characters one _, none at the ends"
  (let ((out (make-string-output-stream)) (gap nil) (any nil))
    (loop for c across name
          do (if (alphanumericp c)
                 (progn (when (and gap any) (write-char #\_ out))
                        (write-char (char-upcase c) out)
                        (setq gap nil any t))
                 (setq gap t)))
    (let ((s (get-output-stream-string out)))
      (if (digit-char-p (char s 0)) (concatenate 'string "N" s) s))))

(defun mx-lower (name) (string-downcase (mx-id name)))

(defun mx-builtin-p (type)
  (or (member type '("uint" "int" "bool" "address" "offset" "mbo" "mbz" "float") :test #'string=)
      (and (> (length type) 1) (member (char type 0) '(#\u #\s)) (digit-char-p (char type 1)))))

(defun mx-enum-p (type)
  (find-if (lambda (e) (and (string= (first e) type) (member (i915-gen) (getf (second e) :gens)))) *i915-enums*))

(defun mx-setter (prefix cname field start size)
  "the setter of FIELD (name lo hi type . plist) of the element CNAME, its bits START + i * SIZE + lo..hi when
   SIZE (a group's), else lo..hi"
  (destructuring-bind (name lo hi type &rest plist) field
    (let ((id (format nil "~A_~A__~A" prefix cname (mx-id name)))
          (at (if size (format nil "~D + (i) * ~D" (+ start lo) size) (format nil "~D" lo)))
          (to (if size (format nil "~D + (i) * ~D" (+ start hi) size) (format nil "~D" hi))))
      (when (and size (string= type "address") (/= 0 (mod size 32)))
        (error "~A.~A: an address in a group of ~D bits" cname name size))
      (cond ((and (not (mx-builtin-p type)) (not (mx-enum-p type)))
             ;; a struct: its first bit, the struct's own setters take it
             (if size
                 (format t "#define ~A_BIT(i) (~A)~%" id at)
                 (format t "#define ~A_BIT ~A~%" id at)))
            ((member type '("address" "offset") :test #'string=)
             (let ((shift (mod (+ (if size start 0) lo) 32)))
               (if size
                   (format t "#define ~A(p, i, v) mfxc_put((p), ~A, ~A, (uint64_t)(v) >> ~D)~%" id at to shift)
                   (format t "#define ~A(p, v) mfxc_put((p), ~A, ~A, (uint64_t)(v) >> ~D)~%" id at to shift))))
            ((member type '("mbo" "mbz") :test #'string=))
            (size (format t "#define ~A(p, i, v) mfxc_put((p), ~A, ~A, (uint64_t)(v))~%" id at to))
            (t (format t "#define ~A(p, v) mfxc_put((p), ~A, ~A, (uint64_t)(v))~%" id at to)))
      (dolist (v (getf plist :values))
        (format t "#define ~A_~A ~Du~%" id (mx-id (first v)) (second v))))))

(defun mx-outside-p (it)
  "a field genxml places past its command's length (gen/cmds.lisp's :outside): not the command's"
  (and (not (eq (first it) :group)) (getf (cddddr it) :outside)))

(defun mx-items (prefix cname items)
  (dolist (it (remove-if #'mx-outside-p items))
    (if (eq (first it) :group)
        (destructuring-bind (start count size &rest rest) (rest it)
          (let ((fields (remove-if #'keywordp (remove-if-not #'consp rest))))
            (format t "#define ~A_~A__GROUP_~D_COUNT ~D~%" prefix cname start count)
            (dolist (f fields) (mx-setter prefix cname f start size))))
        (mx-setter prefix cname it 0 nil))))

(defun mx-addresses (spec)
  "every address field of command SPEC as (lo hi shift), groups expanded"
  (let ((out nil))
    (dolist (it (remove-if #'mx-outside-p (cddr spec)) (nreverse out))
      (if (eq (first it) :group)
          (destructuring-bind (start count size &rest rest) (rest it)
            (dolist (f (remove-if-not #'consp rest))
              (when (string= (fourth f) "address")
                (dotimes (i count)
                  (let ((lo (+ start (* i size) (second f))) (hi (+ start (* i size) (third f))))
                    (push (list lo hi (mod lo 32)) out))))))
          (when (string= (fourth it) "address")
            (push (list (second it) (third it) (mod (second it) 32)) out))))))

(defun mx-command (name)
  (let* ((spec (i915-cmd-spec name)) (c (mx-id name)) (len (getf (second spec) :length))
         (op (i915-cmd-opcode spec)))
    (format t "~%/* ~A: ~D dwords (~A gen ~D) */~%" name len (or (getf (second spec) :source) "genxml") (i915-gen))
    (format t "#define MFXC_~A_DWORDS ~Du~%#define MFXC_~A_OPCODE 0x~8,'0Xu~%#define MFXC_~A_MASK 0x~8,'0Xu~%"
            c len c (first op) c (second op))
    (format t "static MFXC_FN void mfxc_~A(uint32_t *p)~%{~%" (mx-lower name))
    (dotimes (d len)
      (format t "	p[~D] = 0x~8,'0Xu;~%" d (i915-pack-dword spec d nil)))
    (format t "}~%")
    (mx-items "MFXC" c (cddr spec))))

(defun mx-struct (name)
  (let ((spec (i915-struct-spec name)) (c (mx-id name)))
    (format t "~%/* struct ~A: ~D dwords (genxml gen ~D) */~%" name (getf (second spec) :length) (i915-gen))
    (dolist (f (i915-spec-fields spec))
      (destructuring-bind (fname lo hi type &rest plist) f
        (let ((id (format nil "MFXS_~A__~A" c (mx-id fname))))
          (if (or (mx-builtin-p type) (mx-enum-p type))
              (format t "#define ~A(p, bit, v) mfxc_put((p), (bit) + ~D, (bit) + ~D, (uint64_t)(v))~%" id lo hi)
              (format t "#define ~A_BIT ~D /* struct ~A */~%" id lo type))
          (dolist (v (getf plist :values))
            (format t "#define ~A_~A ~Du~%" id (mx-id (first v)) (second v))))))))

(defun mx-struct-types ()
  "the structs the used commands' fields name"
  (let ((out nil))
    (dolist (name *mfx-used* (nreverse out))
      (dolist (it (cddr (i915-cmd-spec name)))
        (dolist (f (if (eq (first it) :group) (remove-if-not #'consp (cddddr it)) (list it)))
          (unless (or (mx-builtin-p (fourth f)) (member (fourth f) out :test #'string=)
                      (mx-enum-p (fourth f)))
            (push (fourth f) out)))))))

(defun mx-check-table ()
  (let ((addrs nil) (n 0))
    (format t "~%/* the batch check: the commands allowed, each with its length field and its addresses */~%")
    (format t "struct mfxc_allowed {~%	const char *name;~%	uint32_t opcode, mask;~%	uint8_t len_lo, len_hi, bias;~%	uint16_t dwords;~%	uint16_t addr_first, addr_count;~%};~%")
    (format t "static MFXC_FN const struct mfxc_allowed mfxc_allowed[] = {~%")
    (dolist (name *mfx-used*)
      (let* ((spec (i915-cmd-spec name)) (op (i915-cmd-opcode spec))
             (lf (find "DWord Length" (i915-spec-fields spec) :key #'first :test #'string=))
             (a (mx-addresses spec)))
        (format t "	{\"~A\", 0x~8,'0Xu, 0x~8,'0Xu, ~D, ~D, ~D, ~D, ~D, ~D},~%" name (first op) (second op)
                (if lf (second lf) 0) (if lf (third lf) 0) (getf (second spec) :bias) (getf (second spec) :length)
                n (length a))
        (setq addrs (append addrs a) n (+ n (length a)))))
    (format t "};~%#define MFXC_ALLOWED ~D~%" (length *mfx-used*))
    (format t "static MFXC_FN const uint16_t mfxc_allowed_addr[][3] = {~%")
    (dolist (a addrs) (format t "	{~D, ~D, ~D},~%" (first a) (second a) (third a)))
    (format t "};~%")))

(defun mx-kmd ()
  (format t "~%/* the kernel's interface (src/isa/i915/kmd.lisp, src/core/kmd.lisp; LP64) */~%")
  (dolist (s *mfx-kmd-structs*)
    (let ((k (kmd-struct s)))
      (format t "#define MFXK_~A__SIZEOF ~Du~%" (mx-id s) (second k))
      (dolist (f (fourth k))
        (format t "#define MFXK_~A__~A ~Du /* ~D bytes */~%" (mx-id s) (mx-id (first f)) (second f) (third f)))))
  (format t "#if defined(__FreeBSD__)~%")
  (dolist (i *mfx-kmd-ioctls*)
    (format t "#define MFXK_~A 0x~8,'0Xu~%" (mx-id i) (i915-ioctl-number i :freebsd)))
  (format t "#else~%")
  (dolist (i *mfx-kmd-ioctls*)
    (format t "#define MFXK_~A 0x~8,'0Xu~%" (mx-id i) (i915-ioctl-number i :linux)))
  (format t "#endif~%")
  (dolist (c *mfx-kmd-constants*)
    (format t "#define MFXK_~A 0x~Xu~%" (mx-id c) (i915-kmd-constant c)))
  (format t "#define MFXK_DEVICE_ID 0x~4,'0Xu /* the model's, ~(~A~) */~%" (model-prop (i915-model) :device-id)
          (i915-model)))

;;; ---- the mappings (src/isa/i915/mfx.lisp)

(defun mx-member (sym)
  "ARG.FIELD -> arg->field"
  (let* ((s (symbol-name sym)) (dot (position #\. s)))
    (unless dot (error "mfx map: ~A is no ARG.FIELD" sym))
    (format nil "~A->~A" (string-downcase (subseq s 0 dot))
            (substitute #\_ #\- (string-downcase (subseq s (1+ dot)))))))

(defvar *mx-vars* nil "the index variables of the group sets around an expression")

(defun mx-expr (e field)
  "EXPR as C (int64_t), FIELD the genxml field a string names a value of"
  (cond ((integerp e) (format nil "INT64_C(~D)" e))
        ((stringp e)
         (let ((v (find e (getf (cddddr field) :values) :key #'first :test #'string=)))
           (unless v (error "mfx map: the field ~A has no value ~A" (first field) e))
           (format nil "INT64_C(~D)" (second v))))
        ((member e *mx-vars*) (format nil "~(~A~)" e))
        ((symbolp e) (format nil "(int64_t)~A" (mx-member e)))
        ((eq (car e) 'aref) (format nil "(int64_t)~A[~A]" (mx-member (second e)) (mx-expr (third e) field)))
        ((eq (car e) :table)
         (format nil "mfmt_tab_~A[~A]" (substitute #\_ #\- (string-downcase (symbol-name (second e))))
                 (mx-expr (third e) field)))
        (t (let ((a (mapcar (lambda (x) (mx-expr x field)) (cdr e))))
             (flet ((infix (op) (format nil "(~{~A~^ ~A ~})" (loop for x in a for i from 0
                                                                   append (if (= i 0) (list x) (list op x))))))
               (case (car e)
                 (+ (infix "+")) (* (infix "*")) (logand (infix "&")) (logior (infix "|"))
                 (- (if (cdr a) (infix "-") (format nil "(-~A)" (first a))))
                 (floor (format nil "(~A / ~A)" (first a) (second a)))
                 (mod (format nil "(~A % ~A)" (first a) (second a)))
                 (ash (if (and (integerp (third e)) (< (third e) 0))
                          (format nil "(~A >> ~D)" (first a) (- (third e)))
                          (format nil "(~A << ~A)" (first a) (second a))))
                 (= (format nil "(int64_t)(~A == ~A)" (first a) (second a)))
                 (/= (format nil "(int64_t)(~A != ~A)" (first a) (second a)))
                 (< (format nil "(int64_t)(~A < ~A)" (first a) (second a)))
                 (<= (format nil "(int64_t)(~A <= ~A)" (first a) (second a)))
                 (> (format nil "(int64_t)(~A > ~A)" (first a) (second a)))
                 (>= (format nil "(int64_t)(~A >= ~A)" (first a) (second a)))
                 (and (format nil "(int64_t)(~{~A~^ && ~})" a))
                 (or (format nil "(int64_t)(~{~A~^ || ~})" a))
                 (not (format nil "(int64_t)!~A" (first a)))
                 (if (format nil "(~A ? ~A : ~A)" (first a) (second a) (third a)))
                 (t (error "mfx map: no operator ~A" (car e)))))))))

(defun mx-group-field (spec name)
  "field NAME of a group of command SPEC: (field count), or an error naming the groups' fields"
  (let ((all nil))
    (dolist (it (cddr spec))
      (when (eq (first it) :group)
        (dolist (f (remove-if-not #'consp (cddddr it)))
          (when (string= (first f) name) (return-from mx-group-field (list f (third it))))
          (push (first f) all))))
    (error "mfx map: ~A has no group field ~S (its groups' fields: ~{~S~^ ~})" (first spec) name (reverse all))))

(defun mx-group-set (c spec s)
  "(FIELD (I N [AT]) EXPR): a loop setting the group field's elements"
  (destructuring-bind (name (var n &optional at) e) s
    (destructuring-bind (f count) (mx-group-field spec name)
      (unless (and (integerp n) (<= 1 n count))
        (error "mfx map: ~A's ~A sets ~A elements, the group has ~D" (first spec) name n count))
      (let ((*mx-vars* (list var)) (v (string-downcase (symbol-name var))))
        (format t "	for (int64_t ~A = 0; ~A < ~D; ~A++)" v v n v)
        (if at
            ;; an element the index names: one past the group's writes nothing
            (format t " {~%		int64_t at = ~A;~%		if (at >= 0 && at < ~D)~%			MFXC_~A__~A(p, at, ~A);~%	}~%"
                    (mx-expr at f) count c (mx-id name) (mx-expr e f))
            (format t "~%		MFXC_~A__~A(p, ~A, ~A);~%" c (mx-id name) v (mx-expr e f)))))))

(defun mx-maps ()
  (format t "~%/* the mappings (src/isa/i915/mfx.lisp): each command's fields from the descriptions' */~%")
  (format t "#ifdef MFXC_MAPS~%")
  (dolist (m *mfx-maps*)
    (destructuring-bind (name cmd args sets) m
      (let* ((spec (i915-cmd-spec cmd)) (c (mx-id cmd)))
        (format t "~%/* ~(~A~): ~A */~%static MFXC_FN void mfxm_~A(uint32_t *p~{, ~A~})~%{~%	mfxc_~A(p);~%"
                name cmd (substitute #\_ #\- (string-downcase (symbol-name name)))
                (mapcar (lambda (a) (format nil "~A~(~A~)" (second a) (first a))) args) (mx-lower cmd))
        (dolist (s sets)
          (cond ((and (= (length s) 3) (consp (second s))) (mx-group-set c spec s))
                ((= (length s) 3)
                 (let* ((f (i915-field-spec spec (first s)))
                        (st (i915-struct-spec (fourth f)))
                        (sf (i915-field-spec st (second s))))
                   (format t "	MFXS_~A__~A(p, MFXC_~A__~A_BIT, ~A);~%" (mx-id (fourth f)) (mx-id (second s)) c
                           (mx-id (first s)) (mx-expr (third s) sf))))
                (t
                 (let ((f (i915-field-spec spec (first s))))
                   (format t "	MFXC_~A__~A(p, ~A);~%" c (mx-id (first s)) (mx-expr (second s) f))))))
        (format t "}~%"))))
  (format t "#endif~%"))

(defun mx-jpeg-mcus ()
  "mfx.lisp's *MFX-JPEG-MCUS*: Input Format YUV's value (MFX_JPEG_PIC_STATE's), H1 H2 H3, V1 V2 V3"
  (let ((f (i915-field-spec (i915-cmd-spec "MFX_JPEG_PIC_STATE") "Input Format YUV")))
    (format t "~%/* the MCU structures of three components the engine decodes (mfx.lisp's *MFX-JPEG-MCUS*, [KBLPRM8]):~%")
    (format t " * Input Format YUV, then the frame header's H1 H2 H3 and V1 V2 V3 */~%#define MFXC_JPEG_MCUS ~Du~%"
            (length *mfx-jpeg-mcus*))
    (format t "static MFXC_FN const uint8_t mfxc_jpeg_mcu[][7] = {~%")
    (dolist (m *mfx-jpeg-mcus*)
      (let ((v (find (first m) (getf (cddddr f) :values) :key #'first :test #'string=)))
        (unless v (error "*mfx-jpeg-mcus*: Input Format YUV has no value ~A" (first m)))
        (format t "	{~D~{, ~D~}}, /* ~A */~%" (second v) (rest m) (first m))))
    (format t "};~%")))

(format t "/* mfxcmd.h - the i915 MFX back end's tables, derived from src/isa/i915 by tools/isagen/mfx.lisp for the
 * model ~(~A~) (genxml gen ~D). Made at build time; do not edit. */~%" (i915-model) (i915-gen))
(format t "#ifndef MFXCMD_H~%#define MFXCMD_H~%#include <stdint.h>~%")
(format t "#if defined(__GNUC__) || defined(__clang__)~%#define MFXC_FN __attribute__((unused))~%#else~%#define MFXC_FN~%#endif~%")
(write-string "
/* bits LO..HI of the dwords at P (bit 0 the first dword's least significant) set to V's low bits */
static MFXC_FN inline void mfxc_put(uint32_t *p, unsigned lo, unsigned hi, uint64_t v)
{
	while (lo <= hi) {
		unsigned d = lo >> 5, b = lo & 31u, k = 32u - b;
		uint32_t m;
		if (k > hi - lo + 1u)
			k = hi - lo + 1u;
		m = (k == 32u ? 0xFFFFFFFFu : ((1u << k) - 1u)) << b;
		p[d] = (p[d] & ~m) | ((uint32_t)(v << b) & m);
		v = k == 64u ? 0 : v >> k;
		lo += k;
	}
}
")
(dolist (c *mfx-used*) (mx-command c))
(dolist (s (mx-struct-types)) (mx-struct s))
(mx-check-table)
(mx-kmd)
(when (boundp '*mfx-jpeg-mcus*) (mx-jpeg-mcus))
(when (boundp '*mfx-maps*) (mx-maps))
(format t "~%#endif~%")
