;;;; state.lisp - the iAPX 432 GDP's state: the instruction pointer, the operand stack, the entered access descriptors.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; [I432-GDP] 7: an instruction is a bit string at a bit displacement (16
;;;; bits) in the data part of an instruction object. The bits are read from
;;;; the lower address to the higher, and in a byte from bit 0 (our reading
;;;; of "the bit stream is scanned from lower-address to higher-address
;;;; bits" for an Intel little-endian part *(unverified)*).
;;;;
;;;; The objects: a data reference selects an access descriptor (AD) in one
;;;; of the four entered environments (ENV 0 to 3) by an access index, and the
;;;; AD's object holds the operand. The object table, the object descriptors
;;;; and the AD's rights ([I432-GDP] 4, 9) are not described: the state holds
;;;; each direct AD already resolved, its data part's base address and length
;;;; (ad-base, ad-len; 64 indices for each environment), as the GDP's data
;;;; segment cache holds them. That is :object-table, refused (README.md).
;;;;
;;;; The operand stack is in the context's stack object: stkbase, stklen, and
;;;; sp, the byte displacement of the next free byte. It grows toward higher
;;;; addresses, and each operand takes its length, at least 2 bytes
;;;; ([I432-GDP] 10-15: a character takes "the lower byte" of a double-byte
;;;; location) *(the direction is unverified)*.

(in-package :isa.i432)

(defstruct (gdp (:conc-name gdp-))
  (ip 0 :type (unsigned-byte 32))
  (nip 0 :type (unsigned-byte 32))
  (cur 0 :type (unsigned-byte 32))      ; the decoder's bit cursor
  (ibase 0 :type (unsigned-byte 32))
  (ilen 0 :type (unsigned-byte 32))
  (stkbase 0 :type (unsigned-byte 32))
  (stklen 0 :type (unsigned-byte 32))
  (sp 0 :type (unsigned-byte 32))
  (ad-base (make-array 256 :element-type '(unsigned-byte 32) :initial-element 0)
   :type (simple-array (unsigned-byte 32) (256)))
  (ad-len (make-array 256 :element-type '(unsigned-byte 32) :initial-element 0)
   :type (simple-array (unsigned-byte 32) (256)))
  ;; the decoded instruction: each operand's place (0 the stack, k the k-th data reference), the
  ;; swap of the two stack sources ("stk2 stk1"), each data reference (AD index << 16 | displacement)
  (omap (make-array 3 :element-type '(unsigned-byte 8) :initial-element 0) :type (simple-array (unsigned-byte 8) (3)))
  (swap 0 :type (unsigned-byte 8))
  (refs (make-array 3 :element-type '(unsigned-byte 32) :initial-element 0) :type (simple-array (unsigned-byte 32) (3)))
  (nrefs 0 :type (unsigned-byte 8))
  (target 0 :type (unsigned-byte 32))   ; a branch reference's target, a bit displacement
  (exc 0 :type (unsigned-byte 8))
  (fault 0 :type (unsigned-byte 32)))   ; the fault's detail: the operand length, or the refused class

(defconstant +exc-none+ 0)
(defconstant +exc-overflow+ 1)        ; the Character, Short Ordinal, ... Overflow Faults
(defconstant +exc-underflow+ 2)       ; MIR's Underflow Faults
(defconstant +exc-divide-zero+ 3)
(defconstant +exc-displacement+ 4)    ; a data reference past its object's data part, or a null AD
(defconstant +exc-instruction+ 5)     ; the Instruction Object Displacement Fault
(defconstant +exc-stack+ 6)           ; the operand stack past its object
(defconstant +exc-breakpoint+ 7)
(defconstant +exc-refused+ 8)         ; a part that is not described (README.md), its class in fault

(defexceptions gdp :place (gdp-exc cpu)
  :record ((:address (gdp-fault cpu) 32))
  :kinds ((:overflow +exc-overflow+) (:underflow +exc-underflow+) (:divide-zero +exc-divide-zero+)
          (:displacement +exc-displacement+) (:instruction +exc-instruction+) (:stack +exc-stack+)
          (:breakpoint +exc-breakpoint+) (:refused +exc-refused+)))
(defregs gdp
  (sp :width 32 :slot gdp-sp :doc "the operand stack's top, a byte displacement"))
(defcontrol gdp :pc (gdp-ip cpu) :npc (gdp-nip cpu) :addr-width 16 :insn-bytes 1 :rel-base :pc)
(defmem gdp :order :le :addr-width 32)
(defisa i432 :width 32 :endian :little :state gdp
  :doc "the iAPX 432 General Data Processor, from its Architecture Reference Manual 171860-004")
