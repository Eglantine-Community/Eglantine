;;;; dev.lisp - unit tests for N-Gage memory map, LCD RGB444/RGB565/XRGB8888, keypad, audio and Symbian SWI HLE.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.ngage)

(defparameter *fail* 0)
(defun chk (name got want)
  (when (/= got want)
    (setq *fail* (+ *fail* 1))
    (format t "FAIL ~A: got ~8,'0X want ~8,'0X~%" name got want)))

(defun run-dev-tests ()
  (ngage-reset)
  ;; 1. SDRAM, VRAM & hardware MMIO
  (ng-write32 #x00100000 #xCAFEBABE)
  (chk "sdram" (ng-read32 #x00100000) #xCAFEBABE)
  (chk "dev-uid" (ng-read32 #xFF000400) +device-uid+)
  (chk "lcd-w" (ng-read32 #xFF000008) 176)
  (chk "lcd-h" (ng-read32 #xFF00000C) 208)

  ;; 2. LCD RGB444, RGB565 and XRGB8888 pixel scan-out
  (ng-write32 #xFF000000 1)             ; enable, RGB444
  (ng-write16 +vram-base+ #x0F00)       ; pure red
  (chk "lcd-rgb444" (screen-pixel 0 0) #xFF0000)
  (ng-write32 #xFF000000 3)             ; enable, RGB565
  (ng-write16 +vram-base+ #x07E0)       ; pure green
  (chk "lcd-rgb565" (screen-pixel 0 0) #x00FF00)
  (ng-write32 #xFF000000 5)             ; enable, XRGB8888
  (ng-write32 +vram-base+ #x00123456)
  (chk "lcd-xrgb" (screen-pixel 0 0) #x123456)
  (ng-write32 #xFF000000 1)             ; back to RGB444

  ;; 3. Symbian SWI HLE: HalGet, ChunkCreate, KeypadRead, AudioOpen/Write
  (setf (aref (arm-r *cpu*) 0) 0)
  (symbian-swi *cpu* #x03)              ; HalGet(0) = MachineUid
  (chk "hal-uid" (aref (arm-r *cpu*) 0) +device-uid+)
  (setf (aref (arm-r *cpu*) 0) #x1000)
  (symbian-swi *cpu* #x04)              ; ChunkCreate(4096)
  (chk "chunk-alloc" (aref (arm-r *cpu*) 0) #x00400000)
  (setq *keypad-state* #x00000055)
  (symbian-swi *cpu* #x06)              ; KeypadRead
  (chk "keypad" (aref (arm-r *cpu*) 0) #x00000055)
  (setf (aref (arm-r *cpu*) 0) 22050 (aref (arm-r *cpu*) 1) 2)
  (symbian-swi *cpu* #x08)              ; AudioOpen
  (setf (aref (arm-r *cpu*) 0) #x00400000 (aref (arm-r *cpu*) 1) 512)
  (symbian-swi *cpu* #x09)              ; AudioWrite
  (chk "audio-samples" *audio-samples* 512)
  ;; Stop on the instruction budget just after a Thumb KeypadRead.
  (setq *ng-entry* (+ +code-base+ 1) *insn-limit* 1)
  (ng-write16 +code-base+ (isa-encode 'isa.a32::t16 'isa.a32::svc-t1 :imm8 6))
  (ngage-boot)
  (ngage-run)
  (chk "thumb-svc" (aref (arm-r *cpu*) 0) #x55)
  (chk "thumb-next" (arm-pc *cpu*) (+ +code-base+ 2))
  (chk "insn-limit" *ngage-stop* 1)
  (chk "unmapped-zero" (wrap 32 *ng-unmapped*) 0)

  (format t "ngage_dev: ~D failures~%" *fail*))

(run-dev-tests)
