;;;; asan.lisp - libSceDbgAddressSanitizer: the run-time calls of a program built with AddressSanitizer.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The calls [KYTYPS5] src/libs/libDbgAsan.cpp has (no other source has them): __asan_init, the version
;;;; check, the globals' registration, the dynamic-init markers, __asan_memcpy and __asan_memset, and the
;;;; variable __asan_option_detect_stack_use_after_return (0: no fake stacks). KytyPS5 maps the shadow
;;;; memory ((address >> 3) + #x10000000000, in pages of 64 KiB) for the stack, the globals and the
;;;; kernel's allocations; the kit's guest memory ends below 4 GiB, so no shadow is mapped: __asan_init
;;;; says so once, and an instrumented check that reads the shadow reads memory the kit does not have.

(in-package :os.orbis)

(defhle "libSceDbgAddressSanitizer" "__asan_init" :ret :void :args ()
  (say 1 "asan: an AddressSanitizer build: its shadow memory (from #x10000000000) is not mapped, its checks"
       " are not served")
  0)
(defhle "libSceDbgAddressSanitizer" "__asan_version_mismatch_check_v8" :ret :void :args () 0)
;; (*flag start stop): the globals from START to STOP (records of 64 bytes) would get their shadow;
;; *FLAG not 0 means done already ([KYTYPS5] leaves it 0)
(defhle "libSceDbgAddressSanitizer" "__asan_register_elf_globals" :ret :void :args ((flag :addr) (start :addr) (stop :addr))
  (when (and (/= flag 0) (/= start 0) (/= stop 0) (= (mem-read 64 flag :le) 0))
    (say 2 "asan: " (udec (floor (- stop start) 64)) " globals registered (no shadow)"))
  0)
(defhle "libSceDbgAddressSanitizer" "__asan_before_dynamic_init" :ret :void :args ((name :addr)) 0)
(defhle "libSceDbgAddressSanitizer" "__asan_after_dynamic_init" :ret :void :args () 0)
;; (dst src n) -> dst; (dst c n) -> dst: the C library's memcpy and memset, unchecked
(defhle "libSceDbgAddressSanitizer" "__asan_memcpy" :ret :addr :args ((dst :addr) (src :addr) (n :usize))
  (guest-move (wrap 32 dst) (wrap 32 src) n)
  dst)
(defhle "libSceDbgAddressSanitizer" "__asan_memset" :ret :addr :args ((dst :addr) (c :i32) (n :usize))
  (dotimes (i n) (mem-write 8 (+ dst i) (wrap 8 c)))
  dst)
(defhle-object "libSceDbgAddressSanitizer" "__asan_option_detect_stack_use_after_return" 4 (a))
