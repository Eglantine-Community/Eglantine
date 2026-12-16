;;;; mmu4k.lisp - the VR4300's address translation: the segments, the 32-entry joint TLB, the address and TLB exceptions.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Translated from [AETHER64] src/cpu/mmu.c (mmu_lookup, tlb_lookup,
;;;; tlb_exception), r4300.c (cpu_address_error, translate_data,
;;;; slow_translate, fetch); [VR4300UM] ch. 5 "Memory Management System".
;;;; The VR4300 translates in the ISA (src/sys/n64/README.md): every load,
;;;; store and fetch of the model goes through VR4300-TRANSLATE (state.lisp
;;;; WITH-VADDR, exec.lisp's fetch), and the machine's bus sees the
;;;; physical address it gives.
;;;;
;;;; In 32-bit mode an address is a 32-bit value sign-extended:
;;;;   kuseg 0000_0000-7FFF_FFFF  user, mapped by the TLB (unmapped with ERL)
;;;;   kseg0 8000_0000-9FFF_FFFF  kernel, the physical address - 8000_0000, cached
;;;;   kseg1 A000_0000-BFFF_FFFF  kernel, - A000_0000, uncached
;;;;   ksseg C000_0000-DFFF_FFFF  supervisor, mapped
;;;;   kseg3 E000_0000-FFFF_FFFF  kernel, mapped
;;;; An entry maps an even and odd pair of pages of 4 KiB to 16 MiB
;;;; (PageMask); it matches when VPN2 and the region bits R agree under the
;;;; mask, and the entry is global or its ASID is EntryHi's. V clear is an
;;;; invalid page, D clear on a store a modification; no entry is a refill
;;;; (its own vector, cop0r4k.lisp).
;;;;
;;;; The result of a lookup is one integer: the physical address (bits
;;;; 31..0), the outcome (bits 34..32: 0 mapped, 1 an address error, 2 no
;;;; entry, 3 the entry invalid, 4 a store to a clean page) and the cache
;;;; attribute (bit 35: 1 cached, kseg0 or a page whose C is not 2).
;;;;
;;;; LLE only (';; LLE:'):
;;;;   - 64-bit addressing: with KX, SX or UX the segments xkuseg, xksseg,
;;;;     xkphys and xkseg, for loads, stores and fetches: the pc is 64 bits
;;;;     (state.lisp VR-PC64). An HLE build's pc is 32 bits: a pc that is
;;;;     not a sign-extended 32-bit address is refused there (vrdefs.lisp,
;;;;     gap +vr-gap-pc64+).
;;;;     An HLE build describes 32-bit kernel mode (an address that is
;;;;     not sign-extended an address error, as games can make one), and
;;;;     xkphys with KX, which it maps without the checks (libdragon
;;;;     reaches the RCP's registers there, its io_read and io_write, with
;;;;     KX set): an access in another mode, or with KX at another 64-bit
;;;;     address, is refused (+vr-gap-hle-mode+);
;;;;   - the privilege modes' segment checks (user and supervisor mode);
;;;;   - reverse endian (SR.RE in user mode): an access of SIZE bytes at
;;;;     the physical address with its low bits XORed with 8 - SIZE;
;;;;   - the cache attribute and the address kept for the data cache
;;;;     (mips-cached, mips-lastva; cache4k.lisp).

(in-package :isa.mips)

;; VPN2 and the region bits of an address or EntryHi
(defconstant +vpn2-region+ #xC00000FFFFFFE000)

(defun vr4300-tlb-lookup (cpu va store)
  "VA (64 bits) through the TLB, for a store when STORE is 1: a lookup
   result (the header)"
  (declare (type mips cpu) (type (unsigned-byte 64) va) (type (unsigned-byte 8) store))
  (let ((tlb (mips-tlbw cpu)) (asid (wrap 8 (aref (mips-cop0w cpu) 10))))
    (dotimes (i 32)
      (let* ((k (* 4 i)) (hi (aref tlb k)) (pm (aref tlb (+ k 3)))
             (mask (logand (wrap 64 (lognot (logior (logand pm #x1FFE000) #x1FFF))) +vpn2-region+)))
        (when (and (= (logand (logxor va hi) mask) 0)
                   (or (= (bit-at pm 0) 1) (= (wrap 8 hi) asid)))
          ;; the bit just above the page offset picks the even or odd page
          (let* ((offset (logior (ash (logand pm #x1FFE000) -1) #xFFF))
                 (lo (aref tlb (+ k (if (= (logand va (+ offset 1)) 0) 1 2)))))
            (return-from vr4300-tlb-lookup
              (cond ((= (bit-at lo 1) 0) (ash 3 32))                       ; V clear
                    ((and (= store 1) (= (bit-at lo 2) 0)) (ash 4 32))     ; D clear
                    (t (logior (logand (ash (bit-field lo 6 20) 12) (wrap 32 (lognot offset)))
                               (logand va offset)
                               (ash (b2i (/= (bit-field lo 3 3) 2)) 35)))))))))
    (ash 2 32)))

(defun vr4300-lookup (cpu va access)
  "the lookup result (the header) of the virtual address VA (64 bits) for
   ACCESS (0 load, 1 store, 2 fetch) in the current mode: no state changes"
  (declare (type mips cpu) (type (unsigned-byte 64) va) (type (unsigned-byte 8) access))
  (let ((status (vr-status)) (store (if (= access 1) 1 0)))
    (build-case
      (:hle
       ;; 32-bit kernel mode: a sign-extended 32-bit address, else an
       ;; address error without KX; and xkphys, which libdragon reaches the
       ;; RCP through (KX set: its io_read and io_write)
       (let ((a (wrap 32 va)))
         (cond ((not (vr-addr32-p va))
                (if (and (= (ldb (byte 2 62) va) 2) (/= (logand status +vr-kx+) 0))   ; xkphys
                    (logior a (ash (b2i (/= (ldb (byte 3 59) va) 2)) 35))
                    (ash 1 32)))
               ((= (ldb (byte 3 29) a) 4) (logior (- a #x80000000) (ash 1 35)))   ; kseg0
               ((= (ldb (byte 3 29) a) 5) (- a #xA0000000))                       ; kseg1
               ((and (< a #x80000000) (/= (logand status +vr-erl+) 0)) a)
               (t (vr4300-tlb-lookup cpu (wrap 64 (sext 32 a)) store)))))
      ;; LLE: the modes' segments and 64-bit addressing (games run in 32-bit kernel mode)
      (t
       (let ((mode (vr4300-mode status)))
         (if (= va (wrap 64 (sext 32 va)))
             ;; a 32-bit compatible address
             (let ((a (wrap 32 va)))
               (cond ((< a #x80000000)
                      (if (and (/= (logand status +vr-erl+) 0) (= mode 0))
                          a
                          (vr4300-tlb-lookup cpu va store)))
                     ((= mode 2) (ash 1 32))
                     ((and (>= a #xC0000000) (< a #xE0000000)) (vr4300-tlb-lookup cpu va store))
                     ((/= mode 0) (ash 1 32))
                     ((< a #xA0000000) (logior (- a #x80000000) (ash 1 35)))
                     ((< a #xC0000000) (- a #xA0000000))
                     (t (vr4300-tlb-lookup cpu va store))))
             ;; a 64-bit address: only with 64-bit addressing
             (let ((offset (ldb (byte 62 0) va)))
               (cond ((not (vr4300-wide-p status)) (ash 1 32))
                     ((= (ldb (byte 2 62) va) 0)                                  ; xkuseg
                      (if (>= va (ash 1 40)) (ash 1 32) (vr4300-tlb-lookup cpu va store)))
                     ((= (ldb (byte 2 62) va) 1)                                  ; xksseg
                      (if (or (= mode 2) (>= offset (ash 1 40))) (ash 1 32) (vr4300-tlb-lookup cpu va store)))
                     ((= (ldb (byte 2 62) va) 2)                                  ; xkphys
                      (if (or (/= mode 0) (/= (logand va #x07FFFFFF00000000) 0))
                          (ash 1 32)
                          (logior (wrap 32 va) (ash (b2i (/= (ldb (byte 3 59) va) 2)) 35))))
                     (t                                                           ; xkseg
                      (if (or (/= mode 0) (>= offset #xFF80000000))
                          (ash 1 32)
                          (vr4300-tlb-lookup cpu va store)))))))))))

;; the fields an address or TLB exception latches: BadVAddr, Context's
;; BadVPN2, XContext's R and BadVPN2, EntryHi's VPN2 and R (its ASID kept)
(defun vr4300-latch-address (cpu va)
  (declare (type mips cpu) (type (unsigned-byte 64) va))
  (let ((w (mips-cop0w cpu)))
    (setf (aref w 8) va
          (aref w 4) (logior (logand (aref w 4) (wrap 64 (lognot #x7FFFF0))) (logand (ash va -9) #x7FFFF0))
          (aref w 20) (logior (logand (aref w 20) (wrap 64 (lognot #x1FFFFFFF0)))
                              (ash (ldb (byte 2 62) va) 31)
                              (ash (ldb (byte 27 13) va) 4))
          (aref w 10) (logior (logand va +vpn2-region+) (wrap 8 (aref w 10))))
    nil))

(defun vr4300-address-error (cpu va access)
  "an address error at VA for ACCESS (0 load, 1 store, 2 fetch): AdEL or AdES"
  (declare (type mips cpu) (type (unsigned-byte 64) va) (type (unsigned-byte 8) access))
  (vr4300-latch-address cpu va)
  (with-isa (vr4300)
    (if (= access 1) (raise :address-error :access :store) (raise :address-error :access :load))))

(defun vr4300-tlb-error (cpu va access outcome)
  "the exception of the lookup OUTCOME (1 to 4, the header) at VA for ACCESS"
  (declare (type mips cpu) (type (unsigned-byte 64) va) (type (unsigned-byte 8) access outcome))
  (if (= outcome 1)
      (vr4300-address-error cpu va access)
      (progn
        (vr4300-latch-address cpu va)
        (with-isa (vr4300)
          (cond ((= outcome 4) (raise :tlb-modified))
                ((= outcome 2) (if (= access 1) (raise :tlb-refill :access :store) (raise :tlb-refill :access :load)))
                (t (if (= access 1) (raise :tlb-invalid :access :store) (raise :tlb-invalid :access :load))))))))

;; The translation as a call effect (core's DEFCALL, src/core/call.lisp):
;; every place it reads or writes is declared, so that isel and fnprove can
;; take what a load or a store does through it as a described effect, its
;; body unread (tests/isa/mips/vrcall.lisp holds the body to the
;; declaration in each build). It reads no memory: Status (cop0 12),
;; EntryHi's ASID (cop0w 10) and the TLB (tlbw), in an LLE build reverse
;; endian (re). An address or TLB exception writes BadVAddr, Context,
;; XContext and EntryHi (cop0w 8, 4, 20, 10) and the pending exception
;; (exc); an HLE build's refusal the gap's count, why and exc
;; (VR4300-REFUSE; the gap's name is said once on the kit's output); an
;; LLE build's access the cache attribute and the address kept for the
;; data cache (cached, lastva). It never stalls, halts or yields, and ends
;; no block: a raised exception is left in exc for the run loop, as every
;; raise of the description is.
(defcall vr4300-translate (cpu mips)
    ((va (unsigned-byte 64)) (access (unsigned-byte 8)) (bytes (unsigned-byte 8)) (fault (unsigned-byte 64)))
    (unsigned-byte 32)
  (:memory nil
   :channels (:read (tlbw re gaps) :write (exc why gaps cached lastva))
   :blocking nil
   :registers (:read (cop0 cop0w) :write (cop0w))
   :flags nil
   :end-block nil
   :doc "the physical address of an access of BYTES bytes (1 2 4 8) at the
         virtual address VA for ACCESS (0 load, 1 store, 2 fetch); a misaligned
         VA, an unmapped one or a TLB fault raises its exception instead (FAULT
         the address it reports) and gives 0")
  (cond
    ((build-case (:hle (or (/= (vr4300-mode (vr-status)) 0)
                            (and (not (vr-addr32-p va)) (/= (ldb (byte 2 62) va) 2)
                                 (/= (logand (vr-status) +vr-kx+) 0))))
                 (t nil))
     ;; HLE: only 32-bit kernel mode (where an address that is not
     ;; sign-extended is an address error, VR4300-LOOKUP) and xkphys are
     ;; described: other modes and 64-bit addressing's other segments are
     ;; refused
     (vr4300-refuse cpu +vr-gap-hle-mode+) 0)
    ((/= (logand va (- bytes 1)) 0)
     (vr4300-address-error cpu fault access) 0)
    (t
      (let* ((r (vr4300-lookup cpu va access)) (outcome (ldb (byte 3 32) r)))
        (if (/= outcome 0)
            (progn (vr4300-tlb-error cpu fault access outcome) 0)
            (build-case
              (:hle (wrap 32 r))
              ;; LLE: the data cache's attribute and index, reverse endian's mirror
              (t (setf (mips-cached cpu) (bit-at r 35) (mips-lastva cpu) va)
                 (logxor (wrap 32 r) (logand (mips-re cpu) (- 8 bytes))))))))))

(defun vr4300-vtop (cpu va)
  "the physical address of the virtual address VA as a load reaches it,
   or #x100000000 when it has none: no exception, no state changed (for a
   machine's HLE and debuggers)"
  (declare (type mips cpu) (type (unsigned-byte 64) va))
  (let ((r (vr4300-lookup cpu va 0)))
    (if (= (ldb (byte 3 32) r) 0) (wrap 32 r) #x100000000)))

;;; ---- the fetch ([AETHER64] r4300.c fetch) --------------------------------------------

(defun vr4300-fetch-word (cpu)
  "the instruction word at pc: translated (its exceptions raised, then 0),
   read through the instruction cache in an LLE build"
  (declare (type mips cpu))
  ;; HLE: the instruction at 7FFF_FFFCh falls through to
  ;; 0000_0000_8000_0000h unless a branch took it elsewhere: not a 32-bit pc
  (build-case (:hle (when (and (= (mips-pc cpu) #x7FFFFFFC) (= (mips-jmp cpu) 0))
                      (vr4300-refuse cpu +vr-gap-pc64+)))
              (t nil))
  (let* ((va (vr-pc64 (mips-pc cpu) (mips-pcx cpu)))
         (pa (if (= (mips-exc cpu) 0) (vr4300-translate cpu va 2 4 va) 0)))
    (if (/= (mips-exc cpu) 0)
        0
        (build-case
          (:hle (vr-phys-read 32 pa))
          ;; LLE: the instruction cache (no game depends on its lines)
          (t (if (= (mips-cached cpu) 1) (vr4300-iread cpu va pa) (vr-phys-read 32 pa)))))))
