;;;; grvcover.lisp - generalized grv batch cover-search UNIFY kernel and flat-array reference/packer
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Implements the flat u8/u32 batch UNIFY matcher (issue #2381):
;;;;   - One batch  = one or more (subject, candidates) pairs (a cover level or whole shard).
;;;;   - One item c = one candidate tile (0 <= c < n-cand), matching its named subject c-subj[c].
;;;;   - Pattern pool (read-only prefix order): p-tag (u8: 0 VAR, 1 ATOM, 2 FORM, 3 OPEN),
;;;;     p-val (u32), p-next (u32 skip pointer after subtree).
;;;;   - Candidates: c-root (u32), c-nvars (u8), c-subj (u32 root index into subject arrays).
;;;;     (c-tile remains CPU-side for reduction.)
;;;;   - Subject(s): s-tag (u8: 1 ATOM, 2 FORM), s-val (u32), s-next (u32), s-id (u32 structural hash).
;;;;   - Outputs (pre-initialized: r-code to 0, r-bind to #xFFFFFFFF):
;;;;     r-code (u8: 0 FAIL, 1 MATCH, 2 ASK) updated byte-safely via atomic-or,
;;;;     r-bind (u32[c * maxv + v]) written on first VAR bind.
;;;;
;;;; All offsets passed via uniform parameters (binding set 1 words 0..13) into storage buffer
;;;; binding 0 (set 2 binding 0). Zero hardcoded device IDs, sizes, or paths.

(in-package :core)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (export '(+grv-cover-tag-var+ +grv-cover-tag-atom+ +grv-cover-tag-form+ +grv-cover-tag-open+
            +grv-cover-res-fail+ +grv-cover-res-match+ +grv-cover-res-ask+ +grv-cover-unset+
            +grv-cover-p-ncand+ +grv-cover-p-maxv+ +grv-cover-p-ptag+ +grv-cover-p-pval+
            +grv-cover-p-pnext+ +grv-cover-p-croot+ +grv-cover-p-cnvars+ +grv-cover-p-stag+
            +grv-cover-p-sval+ +grv-cover-p-snext+ +grv-cover-p-sid+ +grv-cover-p-rcode+
            +grv-cover-p-rbind+ +grv-cover-p-csubj+ +grv-cover-nparams+
            grv-cover-bconst grv-cover-load-u32 grv-cover-load-u8-word grv-cover-extract-u8
            grv-cover-join2 grv-cover-join3 grv-cover-join4 grv-cover-join6 grv-cover-stage5
            grv-cover-build-batch-graph
            grv-cover-read-u8 grv-cover-write-u8 grv-cover-read-u32 grv-cover-write-u32
            grv-cover-pack-u8-array grv-cover-pack-u32-array
            grv-cover-append-subject grv-cover-append-candidates
            grv-cover-pool-words grv-cover-batch-words grv-cover-pack-batch grv-cover-pack-batch-sliced
            grv-cover-cpu-unify-one grv-cover-cpu-run grv-cover-select-slot
            grv-cover-run-multi-batch)))

(defconstant +grv-cover-tag-var+ 0 "pattern node tag: variable slot v (p-val = 0..nvars-1)")
(defconstant +grv-cover-tag-atom+ 1 "pattern/subject node tag: interned atom (val = nonzero atom id)")
(defconstant +grv-cover-tag-form+ 2 "pattern/subject node tag: rigid form (val = child count n)")
(defconstant +grv-cover-tag-open+ 3 "pattern node tag: hook/view open node -> ASK")

(defconstant +grv-cover-res-fail+ 0 "candidate result code: FAIL")
(defconstant +grv-cover-res-match+ 1 "candidate result code: MATCH")
(defconstant +grv-cover-res-ask+ 2 "candidate result code: ASK (fall back to Lisp UNIFY)")

(defconstant +grv-cover-unset+ #xFFFFFFFF "unset binding sentinel in r-bind (since subject indices start at 0)")

;; Uniform parameter word indices (set 1 binding 0, words 0..13)
(defconstant +grv-cover-p-ncand+ 0)
(defconstant +grv-cover-p-maxv+ 1)
(defconstant +grv-cover-p-ptag+ 2)
(defconstant +grv-cover-p-pval+ 3)
(defconstant +grv-cover-p-pnext+ 4)
(defconstant +grv-cover-p-croot+ 5)
(defconstant +grv-cover-p-cnvars+ 6)
(defconstant +grv-cover-p-stag+ 7)
(defconstant +grv-cover-p-sval+ 8)
(defconstant +grv-cover-p-snext+ 9)
(defconstant +grv-cover-p-sid+ 10)
(defconstant +grv-cover-p-rcode+ 11)
(defconstant +grv-cover-p-rbind+ 12)
(defconstant +grv-cover-p-csubj+ 13)
(defconstant +grv-cover-nparams+ 14)

(defun grv-cover-bconst (v)
  "boolean constant node (0 false, 1 true) typed +GRV-BOOL+ for phi/gamma parity"
  (declare (type u32 v))
  (grv-make (grv-kind "const") +grv-bool+ (if (/= v 0) 1 0) 0 0 0 0))

(defun grv-cover-load-u32 (s base idx)
  "emit a binding-0 dword load node at byte offset BASE + IDX * 4"
  (declare (type u32 s base idx))
  (let ((off (grv "shl" idx (grv "const" :imm 2))))
    (declare (type u32 off))
    (grv "load" s (grv "add" base off) :imm 0)))

(defun grv-cover-load-u8-word (s base idx)
  "emit a binding-0 aligned dword load node covering byte offset BASE + IDX"
  (declare (type u32 s base idx))
  (let* ((baddr (grv "add" base idx))
         (waddr (grv "and" baddr (grv "const" :imm #xFFFFFFFC))))
    (declare (type u32 baddr waddr))
    (grv "load" s waddr :imm 0)))

(defun grv-cover-extract-u8 (word base idx)
  "extract the low u8 at byte offset BASE + IDX from aligned dword load WORD"
  (declare (type u32 word base idx))
  (let* ((baddr (grv "add" base idx))
         (lane (grv "and" baddr (grv "const" :imm 3)))
         (sh (grv "shl" lane (grv "const" :imm 3))))
    (declare (type u32 baddr lane sh))
    (grv "and" (grv "shr" word sh) (grv "const" :imm #xFF))))

(defun grv-cover-join2 (s a b)
  (declare (type u32 s a b))
  (grv-stage 0 s) (grv-stage 1 a) (grv-stage 2 b)
  (grv-join 3))

(defun grv-cover-join3 (s a b c)
  (declare (type u32 s a b c))
  (grv-stage 0 s) (grv-stage 1 a) (grv-stage 2 b) (grv-stage 3 c)
  (grv-join 4))

(defun grv-cover-join4 (s a b c d)
  (declare (type u32 s a b c d))
  (grv-stage 0 s) (grv-stage 1 a) (grv-stage 2 b) (grv-stage 3 c) (grv-stage 4 d)
  (grv-join 5))

(defun grv-cover-join6 (s a b c d e f)
  (declare (type u32 s a b c d e f))
  (grv-stage 0 s) (grv-stage 1 a) (grv-stage 2 b) (grv-stage 3 c)
  (grv-stage 4 d) (grv-stage 5 e) (grv-stage 6 f)
  (grv-join 7))

(defun grv-cover-stage5 (s p sv code go)
  (declare (type u32 s p sv code go))
  (grv-stage 0 s) (grv-stage 1 p) (grv-stage 2 sv) (grv-stage 3 code) (grv-stage 4 go)
  nil)

(defun grv-cover-build-batch-graph (&optional (group-log2 6))
  "build the generalized grv compute kernel for Phee's flat-array cover-search batch UNIFY; returns root state"
  (declare (type u32 group-log2))
  (grv-reset)
  (setq *grv-group-log2* group-log2)
  (let* ((s0 (grv "state0" :imm 0))
         (n-cand (grv "param" :imm +grv-cover-p-ncand+))
         (maxv (grv "param" :imm +grv-cover-p-maxv+))
         (off-ptag (grv "param" :imm +grv-cover-p-ptag+))
         (off-pval (grv "param" :imm +grv-cover-p-pval+))
         (off-pnext (grv "param" :imm +grv-cover-p-pnext+))
         (off-croot (grv "param" :imm +grv-cover-p-croot+))
         (off-cnvars (grv "param" :imm +grv-cover-p-cnvars+))
         (off-stag (grv "param" :imm +grv-cover-p-stag+))
         (off-sval (grv "param" :imm +grv-cover-p-sval+))
         (off-snext (grv "param" :imm +grv-cover-p-snext+))
         (off-sid (grv "param" :imm +grv-cover-p-sid+))
         (off-rcode (grv "param" :imm +grv-cover-p-rcode+))
         (off-rbind (grv "param" :imm +grv-cover-p-rbind+))
         (off-csubj (grv "param" :imm +grv-cover-p-csubj+))
         (c (grv "or" (grv "shl" (grv "group-id" :imm 0) (grv "const" :imm group-log2))
                      (grv "local-id" :imm 0)))
         (in-bounds (grv "ult" c n-cand))
         (rb-then (grv-region-open)))
    (declare (type u32 s0 n-cand maxv off-ptag off-pval off-pnext off-croot off-cnvars
                       off-stag off-sval off-snext off-sid off-rcode off-rbind off-csubj c in-bounds rb-then))
    (let* ((c-root (grv-cover-load-u32 s0 off-croot c))
           (p-end (grv-cover-load-u32 s0 off-pnext c-root))
           (c-subj (grv-cover-load-u32 s0 off-csubj c))
           (w-cnvars (grv-cover-load-u8-word s0 off-cnvars c))
           (s1 (grv-cover-join4 s0 c-root p-end c-subj w-cnvars))
           (c-nvars (grv-cover-extract-u8 w-cnvars off-cnvars c))
           (base-slot (grv "mul" c maxv))
           (has-vars (grv "ult" (grv "const" :imm 0) c-nvars))
           (ri-then (grv-region-open)))
      (declare (type u32 c-root p-end c-subj w-cnvars s1 c-nvars base-slot has-vars ri-then))
      ;; Initialize r-bind[c * maxv + 0..c-nvars-1] = +grv-cover-unset+ in VRAM (eliminates host r-bind init & upload)
      (let* ((ith (grv-theta-open 2))
             (it-st (grv-arg ith 0 +grv-state+))
             (it-v (grv-arg ith 1 +grv-u32+))
             (it-addr (grv "add" off-rbind (grv "shl" (grv "add" base-slot it-v) (grv "const" :imm 2))))
             (it-st1 (grv "store" it-st it-addr (grv "const" :imm +grv-cover-unset+) :imm 0))
             (it-v1 (grv "add" it-v (grv "const" :imm 1)))
             (it-go (grv "ult" it-v1 c-nvars)))
        (declare (type u32 ith it-st it-v it-addr it-st1 it-v1 it-go))
        (grv-stage 0 it-st1) (grv-stage 1 it-v1) (grv-stage 2 it-go)
        (grv-region-close ith 3)
        (grv-stage 0 s1) (grv-stage 1 (grv "const" :imm 0))
        (let ((ith-node (grv-theta ith 2)))
          (declare (type u32 ith-node))
          (grv-stage 0 (grv-out ith-node 0 +grv-state+))
          (grv-region-close ri-then 1)))
      (let ((ri-else (grv-region-open)))
        (declare (type u32 ri-else))
        (grv-stage 0 s1)
        (grv-region-close ri-else 1)
        (let* ((gi (grv-gamma has-vars ri-then ri-else))
               (s2 (grv-out gi 0 +grv-state+))
               (has-work (grv "ult" c-root p-end))
               (rw-then (grv-region-open)))
          (declare (type u32 gi s2 has-work rw-then))
          (let* ((th (grv-theta-open 4))
                 (t-st (grv-arg th 0 +grv-state+))
                 (t-p (grv-arg th 1 +grv-u32+))
                 (t-s (grv-arg th 2 +grv-u32+))
                 (t-code (grv-arg th 3 +grv-u32+))
                 (w-ptag (grv-cover-load-u8-word t-st off-ptag t-p))
                 (l-pval (grv-cover-load-u32 t-st off-pval t-p))
                 (l-pnext (grv-cover-load-u32 t-st off-pnext t-p))
                 (w-stag (grv-cover-load-u8-word t-st off-stag t-s))
                 (l-sval (grv-cover-load-u32 t-st off-sval t-s))
                 (l-snext (grv-cover-load-u32 t-st off-snext t-s))
                 (st-ld (grv-cover-join6 t-st w-ptag l-pval l-pnext w-stag l-sval l-snext))
                 (ptag (grv-cover-extract-u8 w-ptag off-ptag t-p))
                 (stag (grv-cover-extract-u8 w-stag off-stag t-s))
                 (is-open (grv "eq" ptag (grv "const" :imm +grv-cover-tag-open+)))
                 (ro-then (grv-region-open)))
            (declare (type u32 th t-st t-p t-s t-code w-ptag l-pval l-pnext w-stag l-sval l-snext
                               st-ld ptag stag is-open ro-then))
            ;; OPEN -> mark ASK and continue checking remaining rigid subtrees so later mismatches still FAIL
            (grv-cover-stage5 st-ld l-pnext l-snext (grv "const" :imm +grv-cover-res-ask+) (grv-cover-bconst 1))
            (grv-region-close ro-then 5)
            (let* ((ro-else (grv-region-open))
                   (is-var (grv "eq" ptag (grv "const" :imm +grv-cover-tag-var+)))
                   (rv-then (grv-region-open)))
              (declare (type u32 ro-else is-var rv-then))
              ;; VAR v: check r-bind[c * maxv + l-pval]
              (let* ((slot-idx (grv "add" base-slot l-pval))
                     (bind-addr (grv "add" off-rbind (grv "shl" slot-idx (grv "const" :imm 2))))
                     (cur-bound (grv "load" st-ld bind-addr :imm 0))
                     (st-b (progn (grv-stage 0 st-ld) (grv-stage 1 cur-bound) (grv-join 2)))
                     (is-unset (grv "eq" cur-bound (grv "const" :imm +grv-cover-unset+)))
                     (ru-then (grv-region-open)))
                (declare (type u32 slot-idx bind-addr cur-bound st-b is-unset ru-then))
                ;; First bind: write s into r-bind[c * maxv + v], preserving t-code (MATCH or ASK)
                (let ((st-w (grv "store" st-b bind-addr t-s :imm 0)))
                  (declare (type u32 st-w))
                  (grv-cover-stage5 st-w l-pnext l-snext t-code (grv-cover-bconst 1))
                  (grv-region-close ru-then 5))
                (let* ((ru-else (grv-region-open))
                       (id-bound (grv-cover-load-u32 st-b off-sid cur-bound))
                       (id-s (grv-cover-load-u32 st-b off-sid t-s))
                       (st-id (grv-cover-join2 st-b id-bound id-s))
                       (same (grv "eq" id-bound id-s))
                       (vc (grv "select" same t-code (grv "const" :imm +grv-cover-res-fail+))))
                  (declare (type u32 ru-else id-bound id-s st-id same vc))
                  (grv-cover-stage5 st-id l-pnext l-snext vc same)
                  (grv-region-close ru-else 5)
                  (let ((gu (grv-gamma is-unset ru-then ru-else)))
                    (declare (type u32 gu))
                    (grv-cover-stage5 (grv-out gu 0 +grv-state+) (grv-out gu 1 +grv-u32+)
                                      (grv-out gu 2 +grv-u32+) (grv-out gu 3 +grv-u32+)
                                      (grv-out gu 4 +grv-bool+))
                    (grv-region-close rv-then 5))))
              (let* ((rv-else (grv-region-open))
                     ;; ATOM (1) or FORM (2): stag == ptag && sval == pval
                     (tag-ok (grv "eq" stag ptag))
                     (val-ok (grv "eq" l-sval l-pval))
                     (kind-ok (grv "ult" ptag (grv "const" :imm +grv-cover-tag-open+)))
                     (ok (grv "band" kind-ok (grv "band" tag-ok val-ok)))
                     (is-form (grv "eq" ptag (grv "const" :imm +grv-cover-tag-form+)))
                     (np (grv "select" is-form (grv "add" t-p (grv "const" :imm 1)) l-pnext))
                     (ns (grv "select" is-form (grv "add" t-s (grv "const" :imm 1)) l-snext))
                     (ac (grv "select" ok t-code (grv "const" :imm +grv-cover-res-fail+))))
                (declare (type u32 rv-else tag-ok val-ok kind-ok ok is-form np ns ac))
                (grv-cover-stage5 st-ld np ns ac ok)
                (grv-region-close rv-else 5)
                (let ((gv (grv-gamma is-var rv-then rv-else)))
                  (declare (type u32 gv))
                  (grv-cover-stage5 (grv-out gv 0 +grv-state+) (grv-out gv 1 +grv-u32+)
                                    (grv-out gv 2 +grv-u32+) (grv-out gv 3 +grv-u32+)
                                    (grv-out gv 4 +grv-bool+))
                  (grv-region-close ro-else 5)
                  (let* ((go-gamma (grv-gamma is-open ro-then ro-else))
                         (out-st (grv-out go-gamma 0 +grv-state+))
                         (out-p (grv-out go-gamma 1 +grv-u32+))
                         (out-s (grv-out go-gamma 2 +grv-u32+))
                         (out-code (grv-out go-gamma 3 +grv-u32+))
                         (out-go (grv-out go-gamma 4 +grv-bool+))
                         (cont (grv "band" out-go (grv "ult" out-p p-end))))
                    (declare (type u32 go-gamma out-st out-p out-s out-code out-go cont))
                    (grv-cover-stage5 out-st out-p out-s out-code cont)
                    (grv-region-close th 5)
                    (grv-stage 0 s2)
                    (grv-stage 1 c-root)
                    (grv-stage 2 c-subj)
                    (grv-stage 3 (grv "const" :imm +grv-cover-res-match+))
                    (let ((th-node (grv-theta th 4)))
                      (declare (type u32 th-node))
                      (grv-stage 0 (grv-out th-node 0 +grv-state+))
                      (grv-stage 1 (grv-out th-node 3 +grv-u32+))
                      (grv-region-close rw-then 2)
                      (let ((rw-else (grv-region-open)))
                        (declare (type u32 rw-else))
                        (grv-stage 0 s2)
                        (grv-stage 1 (grv "const" :imm +grv-cover-res-match+))
                        (grv-region-close rw-else 2)
                        (let* ((gw (grv-gamma has-work rw-then rw-else))
                               (final-st (grv-out gw 0 +grv-state+))
                               (final-code (grv-out gw 1 +grv-u32+))
                               (has-nz (grv "ne" final-code (grv "const" :imm +grv-cover-res-fail+)))
                               (rc-then (grv-region-open)))
                          (declare (type u32 gw final-st final-code has-nz rc-then))
                          ;; Byte-safe atomic-or write to pre-zeroed r-code[c]: word at (c & ~3), lane (c & 3) * 8
                          (let* ((waddr (grv "add" off-rcode (grv "and" c (grv "const" :imm #xFFFFFFFC))))
                                 (lane-sh (grv "shl" (grv "and" c (grv "const" :imm 3)) (grv "const" :imm 3)))
                                 (mask-val (grv "shl" (grv "and" final-code (grv "const" :imm #xFF)) lane-sh)))
                            (declare (type u32 waddr lane-sh mask-val))
                            (grv-stage 0 final-st)
                            (let ((at (grv-atomic-or 0 1 waddr mask-val)))
                              (declare (type u32 at))
                              (grv-stage 0 (grv-out at 1 +grv-state+))
                              (grv-region-close rc-then 1)))
                          (let ((rc-else (grv-region-open)))
                            (declare (type u32 rc-else))
                            (grv-stage 0 final-st)
                            (grv-region-close rc-else 1)
                            (let ((gc (grv-gamma has-nz rc-then rc-else)))
                              (declare (type u32 gc))
                              (grv-stage 0 (grv-out gc 0 +grv-state+))
                              (grv-region-close rb-then 1)))))))))))))
      (let ((rb-else (grv-region-open)))
        (declare (type u32 rb-else))
        (grv-stage 0 s0)
        (grv-region-close rb-else 1)
        (let* ((gb (grv-gamma in-bounds rb-then rb-else))
               (root (grv-out gb 0 +grv-state+)))
          (declare (type u32 gb root))
          (grv-root root)
          root)))))

;;; ---- Flat-array u8/u32 buffer helpers, batch packer, and CPU scalar reference

(defun grv-cover-read-u8 (mem byte-base idx)
  "read unsigned byte IDX from 32-bit word array MEM starting at byte offset BYTE-BASE"
  (declare (type (simple-array u32 (*)) mem) (type u32 byte-base idx))
  (let* ((b (+ byte-base idx))
         (w (aref mem (ash b -2)))
         (sh (ash (logand b 3) 3)))
    (declare (type u32 b w sh))
    (logand (ash w (- sh)) #xFF)))

(defun grv-cover-write-u8 (mem byte-base idx val)
  "write unsigned byte VAL at IDX into 32-bit word array MEM starting at byte offset BYTE-BASE"
  (declare (type (simple-array u32 (*)) mem) (type u32 byte-base idx val))
  (let* ((b (+ byte-base idx))
         (wi (ash b -2))
         (sh (ash (logand b 3) 3))
         (clr (logxor #xFFFFFFFF (wrap 32 (ash #xFF sh))))
         (ins (wrap 32 (ash (logand val #xFF) sh))))
    (declare (type u32 b wi sh clr ins))
    (setf (aref mem wi) (logior (logand (aref mem wi) clr) ins)))
  nil)

(defun grv-cover-read-u32 (mem byte-base idx)
  "read u32 element IDX from 32-bit word array MEM starting at aligned byte offset BYTE-BASE"
  (declare (type (simple-array u32 (*)) mem) (type u32 byte-base idx))
  (aref mem (+ (ash byte-base -2) idx)))

(defun grv-cover-write-u32 (mem byte-base idx val)
  "write u32 VAL at element IDX in 32-bit word array MEM starting at aligned byte offset BYTE-BASE"
  (declare (type (simple-array u32 (*)) mem) (type u32 byte-base idx val))
  (setf (aref mem (+ (ash byte-base -2) idx)) val)
  nil)

(defun grv-cover-pack-u8-array (mem dst-byte-off src n)
  "pack N bytes from SRC into 4-byte-aligned DST-BYTE-OFF in MEM (zeroing tail padding bytes); returns aligned end byte offset"
  (declare (type (simple-array u32 (*)) mem) (type (simple-array u8 (*)) src) (type u32 dst-byte-off n))
  (let* ((words (ash (+ n 3) -2))
         (w0 (ash dst-byte-off -2)))
    (declare (type u32 words w0))
    (dotimes (i words) (setf (aref mem (+ w0 i)) 0))
    (dotimes (i n) (grv-cover-write-u8 mem dst-byte-off i (aref src i)))
    (+ dst-byte-off (ash words 2))))

(defun grv-cover-pack-u32-array (mem dst-byte-off src n)
  "copy N dwords from SRC into 4-byte-aligned DST-BYTE-OFF in MEM; returns end byte offset"
  (declare (type (simple-array u32 (*)) mem src) (type u32 dst-byte-off n))
  (let ((w0 (ash dst-byte-off -2)))
    (declare (type u32 w0))
    (dotimes (i n) (setf (aref mem (+ w0 i)) (aref src i)))
    (+ dst-byte-off (ash n 2))))

(defun grv-cover-append-subject (dst-stag dst-sval dst-snext dst-sid ns-cur
                                 src-stag src-sval src-snext src-sid src-n)
  "append SRC-N prefix-order subject nodes into DST-S* starting at NS-CUR, relocating s-next indices;
   returns new subject node count (+ NS-CUR SRC-N)"
  (declare (type (simple-array u8 (*)) dst-stag src-stag)
           (type (simple-array u32 (*)) dst-sval dst-snext dst-sid src-sval src-snext src-sid)
           (type u32 ns-cur src-n))
  (dotimes (i src-n)
    (let ((d (+ ns-cur i)))
      (declare (type u32 d))
      (setf (aref dst-stag d) (aref src-stag i)
            (aref dst-sval d) (aref src-sval i)
            (aref dst-snext d) (+ ns-cur (aref src-snext i))
            (aref dst-sid d) (aref src-sid i))))
  (+ ns-cur src-n))

(defun grv-cover-append-candidates (dst-croot dst-cnvars dst-csubj nc-cur
                                    src-croot src-cnvars src-nc subj-base)
  "append SRC-NC candidate rows targeting SUBJ-BASE into DST-C* starting at NC-CUR; returns (+ NC-CUR SRC-NC)"
  (declare (type (simple-array u32 (*)) dst-croot dst-csubj src-croot)
           (type (simple-array u8 (*)) dst-cnvars src-cnvars)
           (type u32 nc-cur src-nc subj-base))
  (dotimes (i src-nc)
    (let ((d (+ nc-cur i)))
      (declare (type u32 d))
      (setf (aref dst-croot d) (aref src-croot i)
            (aref dst-cnvars d) (aref src-cnvars i)
            (aref dst-csubj d) subj-base)))
  (+ nc-cur src-nc))

(defun grv-cover-pool-words (np)
  "number of u32 words occupied by the immutable pattern pool prefix (p-tag, p-val, p-next) for NP nodes"
  (declare (type u32 np))
  (+ (ash (+ np 3) -2) (* np 2)))

(defun grv-cover-batch-words (np nc ns maxv)
  "total u32 words required in MEM for a flat multi-subject batch of NP pattern nodes, NC candidates, NS subject nodes, MAXV vars"
  (declare (type u32 np nc ns maxv))
  (+ (grv-cover-pool-words np)
     nc (ash (+ nc 3) -2) nc
     (ash (+ ns 3) -2) (* ns 3)
     (ash (+ nc 3) -2) (* nc maxv)))

(defun grv-cover-pack-batch-sliced (mem params p-tag p-val p-next c-root c-nvars c-subj s-tag s-val s-next s-id
                                    np nc ns maxv init-outputs skip-pool)
  "pack flat cover-search batch tables (multi-subject via C-SUBJ) into MEM and PARAMS[0..15]; returns total words.
   When SKIP-POOL /= 0, assumes MEM[0..pool-end-words) already holds the pattern pool prefix.
   When INIT-OUTPUTS = 0, skips CPU pre-zeroing/filling of r-code and r-bind (for sliced GPU dispatch)."
  (declare (type (simple-array u32 (*)) mem params p-val p-next c-root c-subj s-val s-next s-id)
           (type (simple-array u8 (*)) p-tag c-nvars s-tag)
           (type u32 np nc ns maxv init-outputs skip-pool))
  (dotimes (i 16) (setf (aref params i) 0))
  (let* ((off-ptag 0)
         (off-pval (if (/= skip-pool 0)
                       (ash (ash (+ np 3) -2) 2)
                       (grv-cover-pack-u8-array mem off-ptag p-tag np)))
         (off-pnext (if (/= skip-pool 0)
                        (+ off-pval (ash np 2))
                        (grv-cover-pack-u32-array mem off-pval p-val np)))
         (off-croot (if (/= skip-pool 0)
                        (+ off-pnext (ash np 2))
                        (grv-cover-pack-u32-array mem off-pnext p-next np)))
         (off-cnvars (grv-cover-pack-u32-array mem off-croot c-root nc))
         (off-csubj (grv-cover-pack-u8-array mem off-cnvars c-nvars nc))
         (off-stag (grv-cover-pack-u32-array mem off-csubj c-subj nc))
         (off-sval (grv-cover-pack-u8-array mem off-stag s-tag ns))
         (off-snext (grv-cover-pack-u32-array mem off-sval s-val ns))
         (off-sid (grv-cover-pack-u32-array mem off-snext s-next ns))
         (off-rcode (grv-cover-pack-u32-array mem off-sid s-id ns))
         (rc-words (ash (+ nc 3) -2))
         (off-rbind (+ off-rcode (ash rc-words 2)))
         (rb-words (* nc maxv))
         (out-word-off (ash off-rcode -2))
         (total-words (+ (ash off-rbind -2) rb-words)))
    (declare (type u32 off-ptag off-pval off-pnext off-croot off-cnvars off-csubj off-stag off-sval
                       off-snext off-sid off-rcode rc-words off-rbind rb-words out-word-off total-words))
    (when (/= init-outputs 0)
      (dotimes (i rc-words) (setf (aref mem (+ out-word-off i)) 0))
      (when (= init-outputs 1)
        (dotimes (i rb-words) (setf (aref mem (+ (ash off-rbind -2) i)) +grv-cover-unset+))))
    (setf (aref params +grv-cover-p-ncand+) nc
          (aref params +grv-cover-p-maxv+) maxv
          (aref params +grv-cover-p-ptag+) off-ptag
          (aref params +grv-cover-p-pval+) off-pval
          (aref params +grv-cover-p-pnext+) off-pnext
          (aref params +grv-cover-p-croot+) off-croot
          (aref params +grv-cover-p-cnvars+) off-cnvars
          (aref params +grv-cover-p-stag+) off-stag
          (aref params +grv-cover-p-sval+) off-sval
          (aref params +grv-cover-p-snext+) off-snext
          (aref params +grv-cover-p-sid+) off-sid
          (aref params +grv-cover-p-rcode+) off-rcode
          (aref params +grv-cover-p-rbind+) off-rbind
          (aref params +grv-cover-p-csubj+) off-csubj)
    total-words))

(defun grv-cover-pack-batch (mem params p-tag p-val p-next c-root c-nvars c-subj s-tag s-val s-next s-id np nc ns maxv)
  "pack flat cover-search batch tables (multi-subject via C-SUBJ) into MEM and PARAMS[0..15], pre-initializing outputs;
   returns total words in MEM"
  (declare (type (simple-array u32 (*)) mem params p-val p-next c-root c-subj s-val s-next s-id)
           (type (simple-array u8 (*)) p-tag c-nvars s-tag)
           (type u32 np nc ns maxv))
  (grv-cover-pack-batch-sliced mem params p-tag p-val p-next c-root c-nvars c-subj s-tag s-val s-next s-id
                               np nc ns maxv 1 0))

(defun grv-cover-cpu-unify-one (mem maxv off-ptag off-pval off-pnext off-croot off-csubj
                                    off-stag off-sval off-snext off-sid off-rcode off-rbind c
                                    &optional (off-cnvars 0 has-cnvars))
  "scalar CPU reference implementation of one candidate C against subject c-subj[c] matching the flat UNIFY kernel"
  (declare (type (simple-array u32 (*)) mem)
           (type u32 maxv off-ptag off-pval off-pnext off-croot off-csubj
                     off-stag off-sval off-snext off-sid off-rcode off-rbind c off-cnvars))
  (let* ((p (grv-cover-read-u32 mem off-croot c))
         (p-end (grv-cover-read-u32 mem off-pnext p))
         (s (grv-cover-read-u32 mem off-csubj c))
         (code +grv-cover-res-match+))
    (declare (type u32 p p-end s code))
    (when has-cnvars
      (let ((nv (grv-cover-read-u8 mem off-cnvars c))
            (base (* c maxv)))
        (declare (type u32 nv base))
        (dotimes (v nv)
          (grv-cover-write-u32 mem off-rbind (+ base v) +grv-cover-unset+))))
    (loop
      (when (>= p p-end) (return))
      (let ((ptag (grv-cover-read-u8 mem off-ptag p))
            (pval (grv-cover-read-u32 mem off-pval p))
            (pnext (grv-cover-read-u32 mem off-pnext p))
            (stag (grv-cover-read-u8 mem off-stag s))
            (sval (grv-cover-read-u32 mem off-sval s))
            (snext (grv-cover-read-u32 mem off-snext s)))
        (declare (type u32 ptag pval pnext stag sval snext))
        (cond ((= ptag +grv-cover-tag-open+)
               (setq code +grv-cover-res-ask+
                     p pnext
                     s snext))
              ((= ptag +grv-cover-tag-var+)
               (let* ((slot (+ (* c maxv) pval))
                      (cur (grv-cover-read-u32 mem off-rbind slot)))
                 (declare (type u32 slot cur))
                 (cond ((= cur +grv-cover-unset+)
                        (grv-cover-write-u32 mem off-rbind slot s))
                       ((/= (grv-cover-read-u32 mem off-sid cur)
                            (grv-cover-read-u32 mem off-sid s))
                        (setq code +grv-cover-res-fail+)
                        (return))))
               (setq p pnext s snext))
              ((and (< ptag +grv-cover-tag-open+) (= stag ptag) (= sval pval))
               (if (= ptag +grv-cover-tag-form+)
                   (setq p (+ p 1) s (+ s 1))
                   (setq p pnext s snext)))
              (t
               (setq code +grv-cover-res-fail+)
               (return)))))
    (grv-cover-write-u8 mem off-rcode c code)
    code))

(defun grv-cover-cpu-run (mem params)
  "execute all n-cand items sequentially on the scalar CPU reference using PARAMS -> nil"
  (declare (type (simple-array u32 (*)) mem params))
  (let ((nc (aref params +grv-cover-p-ncand+))
        (maxv (aref params +grv-cover-p-maxv+))
        (off-ptag (aref params +grv-cover-p-ptag+))
        (off-pval (aref params +grv-cover-p-pval+))
        (off-pnext (aref params +grv-cover-p-pnext+))
        (off-croot (aref params +grv-cover-p-croot+))
        (off-cnvars (aref params +grv-cover-p-cnvars+))
        (off-csubj (aref params +grv-cover-p-csubj+))
        (off-stag (aref params +grv-cover-p-stag+))
        (off-sval (aref params +grv-cover-p-sval+))
        (off-snext (aref params +grv-cover-p-snext+))
        (off-sid (aref params +grv-cover-p-sid+))
        (off-rcode (aref params +grv-cover-p-rcode+))
        (off-rbind (aref params +grv-cover-p-rbind+)))
    (declare (type u32 nc maxv off-ptag off-pval off-pnext off-croot off-cnvars off-csubj
                       off-stag off-sval off-snext off-sid off-rcode off-rbind))
    (dotimes (c nc)
      (grv-cover-cpu-unify-one mem maxv off-ptag off-pval off-pnext off-croot off-csubj
                               off-stag off-sval off-snext off-sid off-rcode off-rbind c off-cnvars)))
  nil)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defun grv-cover-run-multi-batch (mem params spv-words spv-n
                                    p-tag p-val p-next c-root c-nvars c-subj s-tag s-val s-next s-id
                                    np nc ns maxv
                                    &key (pool-tag 0) (skip-pool nil)
                                         (cpu-probe nil cpu-probe-p)
                                         (gpu-probes nil gpu-probes-p)
                                         (discovered nil discovered-p))
    "Pack and execute a multi-subject cover batch (NP patterns, NC candidates across subjects via C-SUBJ, NS subject nodes)
     through GPU-DISPATCH-COVER (zeroing only r-code on host; r-bind is initialized in-kernel in VRAM).
     Falls back cleanly to GRV-COVER-CPU-RUN with byte-identical answers.
     Returns (values backend slot end-fs total-words out-word-off)."
    (declare (ignore pool-tag))
    (let* ((total-words (grv-cover-pack-batch-sliced mem params p-tag p-val p-next c-root c-nvars c-subj
                                                     s-tag s-val s-next s-id np nc ns maxv
                                                     2 (if skip-pool 1 0)))
           (out-word-off (ash (aref params +grv-cover-p-rcode+) -2))
           (kw (nconc (list :n-cand nc :total-words total-words
                            :cpu-fn #'grv-cover-cpu-run)
                      (when cpu-probe-p (list :cpu-probe cpu-probe))
                      (when gpu-probes-p (list :gpu-probes gpu-probes))
                      (when discovered-p (list :discovered discovered)))))
      (if (fboundp 'gpu-dispatch-cover)
          (multiple-value-bind (backend slot end-fs notes)
              (apply #'gpu-dispatch-cover mem params spv-words spv-n kw)
            (declare (ignore notes))
            (values backend slot end-fs total-words out-word-off))
          (progn
            (grv-cover-cpu-run mem params)
            (values :cpu 0 0 total-words out-word-off))))))

(defun grv-cover-select-slot (n-cand nslots launch per)
  "select the winning execution slot index in 0..NSLOTS-1 for an N-CAND batch (whole-batch crossover using
   LAUNCH[k] + N-CAND * PER[k] femtoseconds, PER[k]=0 skipped); returns 0 if no slot is priced"
  (declare (type u64 n-cand) (type u32 nslots) (type (simple-array u64 (8)) launch per))
  (let ((best 0) (best-end 0) (found 0))
    (declare (type u32 best found) (type u64 best-end))
    (dotimes (k nslots)
      (let ((p (aref per k)))
        (declare (type u64 p))
        (when (> p 0)
          (let ((end (+ (aref launch k) (* n-cand p))))
            (declare (type u64 end))
            (when (or (= found 0) (< end best-end))
              (setq best k best-end end found 1))))))
    best))
