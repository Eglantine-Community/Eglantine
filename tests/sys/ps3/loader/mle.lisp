;; The firmware's libraries (src/sys/ps3/lv2/prx.lisp, "The firmware's libraries"), in the build's
;; mode. An mle build starts the process in liblv2.sprx of the flash (the tests' own, mkelf.lisp),
;; whose exports take the executable's import slots over the HLE's, and gives a module of the flash
;; that the host answers as one with nothing in it; an hle build loads no liblv2 and gives every
;; module as the file it is. Without a flash an mle build does not boot.
(in-package :sys.ps3.loader)

(defparameter *cpu* (make-ppu))
(defun gpr (r) (aref (ppu-gpr *cpu*) r))
(defparameter *mle* (sys.ps3.lv2::prx-mle-p))

;;; ---- which modules of the flash stay xspe's ----------------------------------------------------

(flet ((host-p (path)
         (poke-string #x00300000 path)
         (sys.ps3.lv2::prx-host-module-p #x00300000 (length path))))
  (check "the host's modules: a libsysutil module, the RSX's driver, audio, pads, files, network"
         (mapcar #'host-p '("/dev_flash/sys/external/libsysutil.sprx"
                            "/dev_flash/sys/external/libsysutil_game.sprx"
                            "/dev_flash/sys/external/libgcm_sys.sprx" "/dev_flash/sys/external/libaudio.sprx"
                            "/dev_flash/sys/external/libio.sprx" "/dev_flash/sys/external/libfs.sprx"
                            "/dev_flash/sys/external/libnet.sprx" "/dev_flash/sys/external/libnetctl.sprx"
                            "/dev_flash/sys/external/libcamera.sprx" "/dev_flash/sys/external/libgem.sprx"
                            "/dev_flash/sys/external/libmic.sprx"))
         '(t t t t t t t t t t t))
  (check "the firmware's: liblv2, libsysmodule, the resolution converter, a name only near one of the host's"
         (mapcar #'host-p '("/dev_flash/sys/external/liblv2.sprx" "/dev_flash/sys/external/libsysmodule.sprx"
                            "/dev_flash/sys/external/libresc.sprx" "/dev_flash/sys/external/libfs_155.sprx"
                            "/dev_flash/sys/external/libio.sprx2" "/dev_flash/sys/external/libsysutil"))
         '(nil nil nil nil nil nil))
  (check "only the flash's sys/external: a game's own module of the same name is its own"
         (mapcar #'host-p '("/dev_hdd0/game/NPXX00001/USRDIR/libsysutil_game.sprx"
                            "/dev_flash/sys/internal/libsysutil.sprx" "/dev_flash/sys/external/"))
         '(nil nil nil)))

;;; ---- the executable ---------------------------------------------------------------------------
;;; as MAKE-TEST-PRX-GAME (prx.lisp), without TLS: text at 0x10200, data at 0x20000 (0x1000 in memory):
;;;   0x20000 entry OPD; 0x20010 FNIDs of sysPrxForUser (get_id, load, start, exit), 0x20020 their slots
;;;   0x20030 "sysPrxForUser"; 0x20060 one libstub entry; 0x200C0 sys_process_param; 0x200E0 the PRX param
;;;   0x20110 the path of a host's module, 0x20150 the path of a firmware module the flash lacks
;;;   0x20180 sys_prx_start_module's result word, 0x20188 sys_ppu_thread_get_id's

(defparameter *host-module* "/dev_flash/sys/external/libsysutil_game.sprx")
(defparameter *absent-module* "/dev_flash/sys/external/libresc.sprx")

(defun test-mle-program ()
  (append
   '(main
     (lis 3 2) (addi 3 3 #x188) (bl getid) (mr 31 3)
     (lis 3 2) (addi 3 3 #x110) (li 4 0) (li 5 0) (bl load) (mr 30 3)
     (mr 3 30) (li 4 0) (li 5 0) (lis 6 2) (addi 6 6 #x180) (li 7 0) (li 8 0) (bl start) (mr 29 3)
     (lis 3 2) (lwz 28 #x180 3)
     (lis 3 2) (addi 3 3 #x150) (li 4 0) (li 5 0) (bl load) (mr 27 3)
     (li 3 0) (bl exit))
   '(getid) (stub-code #x20020)
   '(load) (stub-code #x20024)
   '(start) (stub-code #x20028)
   '(exit) (stub-code #x2002C)))

(defun make-test-mle-game (ea)
  "write the executable at EA -> its size"
  (loop for i below #x500 do (w8 (+ ea i) 0))
  (w32 ea #x7F454C46) (w8 (+ ea 4) 2) (w8 (+ ea 5) 2) (w8 (+ ea 6) 1) (w8 (+ ea 7) #x66)
  (w16 (+ ea 16) 2) (w16 (+ ea 18) 21) (w32 (+ ea 20) 1) (w64 (+ ea 24) #x20000)
  (w64 (+ ea 32) #x40) (w16 (+ ea 52) #x40) (w16 (+ ea 54) #x38) (w16 (+ ea 56) 4) (w16 (+ ea 58) #x40)
  (put-phdr (+ ea #x40) 1 5 #x200 #x10200 #x100 #x100)
  (put-phdr (+ ea #x78) 1 6 #x300 #x20000 #x200 #x1000)
  (put-phdr (+ ea #xB0) #x60000001 4 #x3C0 #x200C0 #x20 #x20)
  (put-phdr (+ ea #xE8) #x60000002 4 #x3E0 #x200E0 #x28 #x28)
  (let ((text (ppu-assemble (test-mle-program) #x10200)))
    (unless (<= (* 4 (length text)) #x100) (error "the test program's text is over its 0x100 bytes"))
    (loop for w in text for a from (+ ea #x200) by 4 do (w32 a w)))
  (let ((d (+ ea #x300)))
    (w32 d #x10200) (w32 (+ d 4) #x28000)
    (w32 (+ d #x10) (nid "sys_ppu_thread_get_id")) (w32 (+ d #x14) (nid "sys_prx_load_module"))
    (w32 (+ d #x18) (nid "sys_prx_start_module")) (w32 (+ d #x1C) (nid "sys_process_exit"))
    (poke-string (+ d #x30) "sysPrxForUser")
    (let ((p (+ d #x60)))
      (w8 p #x2C) (w16 (+ p 2) 1) (w16 (+ p 4) 9) (w16 (+ p 6) 4)
      (w32 (+ p #x10) #x20030) (w32 (+ p #x14) #x20010) (w32 (+ p #x18) #x20020))
    (loop for v in (list #x20 #x13BCC5F6 #x330000 #x360001 1000 #x10000 #x100000 0)
          for o from #xC0 by 4 do (w32 (+ d o) v))
    (loop for v in (list #x28 #x1B434CEC 4 0 0 0 #x20060 #x2008C)
          for o from #xE0 by 4 do (w32 (+ d o) v))
    (poke-string (+ d #x110) *host-module*)
    (poke-string (+ d #x150) *absent-module*)
    (w32 (+ d #x180) #xFFFFFFFF))
  #x500)

(let ((n (make-test-mle-game #x50000000)))
  (ref-host-file-put "/test/MLEGAME.ELF" (peek-vector #x50000000 n)))

;;; ---- the boot and the run ---------------------------------------------------------------------

(check "boot" (ldr-boot-literal *cpu* "/test/MLEGAME.ELF") 0)
(check "the process enters through liblv2.sprx's start in mle, else at the program's entry"
       (list *ldr-lv2-start* (ppu-pc *cpu*) (gpr 11))
       (if *mle* '(#x40000 #x30000 #x20000) '(0 #x10200 #x20000)))
(check "sys_ppu_thread_get_id's slot: liblv2's export in mle, else the HLE's"
       (mem-read 32 #x20020)
       (if *mle* #x40008 (hle-opd-address (hle-index "sysPrxForUser" "sys_ppu_thread_get_id"))))
(check "the other slots stay the HLE's (liblv2 does not export them)"
       (mem-read 32 #x20024) (hle-opd-address (hle-index "sysPrxForUser" "sys_prx_load_module")))
(ldr-run *cpu* 100000)
(check "runs to its exit" *run-stop* run-exit)
(check "sys_ppu_thread_get_id answers liblv2's 77 in mle, the HLE's CELL_OK in hle"
       (gpr 31) (if *mle* *test-liblv2-answer* 0))
(check "the host's module: mle gives module 2 with nothing in it, hle looks for its file (ENOENT)"
       (wrap 32 (gpr 30)) (if *mle* #x23000002 #x80010006))
(check "... it starts with no module_start (result 0) in mle; hle has no such module (ESRCH)"
       (list (wrap 32 (gpr 29)) (wrap 32 (gpr 28))) (if *mle* '(0 0) '(#x80010005 #xFFFFFFFF)))
(check "a module of the firmware that the flash lacks is looked for as a file in both (ENOENT)"
       (wrap 32 (gpr 27)) #x80010006)
(check "the modules: liblv2 and the host's in mle, none in hle"
       (sys.ps3.lv2::process-object-count #x23) (if *mle* 2 0))

;;; ---- no flash ---------------------------------------------------------------------------------

(sys.ps3.lv2::ref-fs-reset)
(check "without a flash an mle build does not boot (no liblv2.sprx); an hle build does"
       (ldr-boot-literal *cpu* "/test/MLEGAME.ELF") (if *mle* ldr-e-notfound 0))
(put-test-flash)

;; In the full address space the loader must leave the first consecutive mapper regions free.
(when *mle*
  (sys.ps3.lv2::mm-reset)
  (dolist (base '(#x50000000 #x60000000 #x70000000))
    (unless (and (zerop (sys.ps3.lv2::call-lv2 "sys_mmapper_allocate_address" *cpu* #x10000000 #x40F 0 #x00300000))
                 (= (mem-read 32 #x00300000) base)
                 (not (sys.ps3.lv2::mm-overlap-p base #x10000000 stage-base stage-size)))
      (error "loader staging displaced a mapper area")))
  (unless (sys.ps3.lv2::mm-reserved-p stage-base stage-size)
    (error "the mapper can overwrite loader staging")))
