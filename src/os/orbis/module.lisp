;;;; module.lisp - loading an Orbis module: its segments, its dynamic section, its libraries.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; (module-load path len) reads the host file named by the LEN bytes at
;;;; PATH (a SELF or an ELF, self.lisp) and places it in guest memory ->
;;;; the module's index, or a negative FMT-E- code. A fixed executable
;;;; (ET_SCE_EXEC) goes at its own addresses; a relocatable one (the
;;;; executable's ET_SCE_DYNEXEC, a PRX's ET_SCE_DYNAMIC) at the next free
;;;; 1 MiB boundary of the module range (+MODULE-BASE+, params.lisp).
;;;; PT_LOAD and PT_SCE_RELRO segments are copied there and the rest of their
;;;; memory size zeroed; PT_DYNAMIC and PT_SCE_DYNLIBDATA, which are not
;;;; loaded on the console (the kernel reads them), are copied after the
;;;; image, so that the module's tables stay in guest memory once the file
;;;; is gone from the staging area. The dynamic section's Orbis tags give
;;;; the string and symbol tables, the relocations, the init and fini
;;;; functions and the module's import and export libraries (names, ids,
;;;; versions). Tags and their meaning as shadPS4's src/core/module.cpp
;;;; (LoadModuleToMemory, LoadDynamicInfo) and loader/elf.h [SHADPS4];
;;;; relocation is link.lisp.
;;;;
;;;; The PS5's format. A PS5 module (and a PS5 executable) has no
;;;; PT_SCE_DYNLIBDATA: its PT_DYNAMIC lies in a PT_LOAD segment (one with no
;;;; access flags holds the tables), and its tables are named by the
;;;; standard tags (DT_STRTAB, DT_SYMTAB, DT_RELA, DT_JMPREL ... [ELF]),
;;;; whose values are addresses relative to the module's base, not offsets
;;;; into the dynamic library data; its modules and libraries by tags of
;;;; their own, with the same value layout as the PS4's (the name's offset
;;;; in bits 0-31, the version in 32-47, the id in 48-63): NEEDED_MODULE_1
;;;; #x61000045, MODULE_INFO_1 #x61000043, IMPORT_LIB_1 #x61000049,
;;;; EXPORT_LIB_1 #x61000047 (KytyPS5's src/loader/elf.h and
;;;; runtimeLinker.cpp, ParseProgramDynamicInfo, GetDynLibs [KYTYPS5]). The
;;;; size of the symbol table stays DT_SCE_SYMTABSZ. Which format a module
;;;; has is a property of its file (a PS5 runs both), so the loader reads
;;;; both; the two sets of tags never meet in one file (KytyPS5 refuses
;;;; such a file).

(in-package :os.orbis)

(defconstant +max-modules+ 32)
(defconstant +max-libs+ 1024)

;; dynamic tags
(defconstant dt-init #x0C)
(defconstant dt-fini #x0D)
(defconstant dt-init-array #x19)
(defconstant dt-fini-array #x1A)
(defconstant dt-init-arraysz #x1B)
(defconstant dt-fini-arraysz #x1C)
(defconstant dt-preinit-array #x20)
(defconstant dt-preinit-arraysz #x21)
(defconstant dt-sce-module-info #x6100000D)
(defconstant dt-sce-needed-module #x6100000F)
(defconstant dt-sce-export-lib #x61000013)
(defconstant dt-sce-import-lib #x61000015)
(defconstant dt-sce-hash #x61000025)
(defconstant dt-sce-pltgot #x61000027)
(defconstant dt-sce-jmprel #x61000029)
(defconstant dt-sce-pltrelsz #x6100002D)
(defconstant dt-sce-rela #x6100002F)
(defconstant dt-sce-relasz #x61000031)
(defconstant dt-sce-strtab #x61000035)
(defconstant dt-sce-strsz #x61000037)
(defconstant dt-sce-symtab #x61000039)
(defconstant dt-sce-symtabsz #x6100003F)
;; the PS5's format: the standard tags of the tables, the modules' and libraries' own
(defconstant dt-pltrelsz #x02)
(defconstant dt-pltgot #x03)
(defconstant dt-strtab #x05)
(defconstant dt-symtab #x06)
(defconstant dt-rela #x07)
(defconstant dt-relasz #x08)
(defconstant dt-strsz #x0A)
(defconstant dt-jmprel #x17)
(defconstant dt-sce-module-info-1 #x61000043)
(defconstant dt-sce-needed-module-1 #x61000045)
(defconstant dt-sce-export-lib-1 #x61000047)
(defconstant dt-sce-import-lib-1 #x61000049)

;; the module table: one row per module, a column per field (guest addresses
;; are absolute; the tables' are into the copied dynamic library data)
(defmacro define-module-table (&rest names)
  `(progn
     (declaim (type (simple-array u64 (,+max-modules+)) ,@names))
     ,@(mapcar (lambda (n) `(defparameter ,n (make-array ,+max-modules+ :element-type 'u64 :initial-element 0)))
               names)))

(define-module-table
  *mod-base* *mod-end* *mod-type* *mod-entry* *mod-name* *mod-namelen*
  *mod-init* *mod-fini* *mod-init-array* *mod-init-arraysz* *mod-preinit-array* *mod-preinit-arraysz*
  *mod-strtab* *mod-strsz* *mod-symtab* *mod-symsz* *mod-rela* *mod-relasz* *mod-jmprel* *mod-jmprelsz*
  *mod-pltgot* *mod-procparam* *mod-moduleparam* *mod-ehhdr* *mod-ehhdrsz* *mod-text* *mod-textsz*
  *mod-tls-image* *mod-tls-filesz* *mod-tls-memsz* *mod-tls-align* *mod-tls-modid* *mod-tls-offset*
  *mod-started*)

(declaim (type u32 *mod-count* *lib-count*) (type u64 *mod-next*))
(defparameter *mod-count* 0)
(defparameter *mod-next* +module-base+)   ; where the next relocatable module goes

;; the library table: the import and export libraries (and modules) every
;; module names, one row each: its module, kind, id, version, name, hash
(defconstant lib-import 0)
(defconstant lib-export 1)
(defconstant lib-needed-module 2)
(defconstant lib-own-module 3)
(declaim (type (simple-array u64 (1024)) *lib-name* *lib-hash*)
         (type (simple-array u32 (1024)) *lib-module* *lib-kind* *lib-id* *lib-version* *lib-namelen*))
(defparameter *lib-count* 0)
(defparameter *lib-module* (make-array 1024 :element-type 'u32 :initial-element 0))
(defparameter *lib-kind* (make-array 1024 :element-type 'u32 :initial-element 0))
(defparameter *lib-id* (make-array 1024 :element-type 'u32 :initial-element 0))
(defparameter *lib-version* (make-array 1024 :element-type 'u32 :initial-element 0))
(defparameter *lib-name* (make-array 1024 :element-type 'u64 :initial-element 0))
(defparameter *lib-namelen* (make-array 1024 :element-type 'u32 :initial-element 0))
(defparameter *lib-hash* (make-array 1024 :element-type 'u64 :initial-element 0))

(defun module-reset ()
  (setq *mod-count* 0 *mod-next* +module-base+ *lib-count* 0))

(defmacro define-module-clear (&rest names)
  `(defun module-clear (m)
     (declare (type u32 m))
     (setf ,@(loop for n in names append `((aref ,n m) 0)))))

(define-module-clear
  *mod-base* *mod-end* *mod-init* *mod-fini* *mod-init-array* *mod-init-arraysz*
  *mod-preinit-array* *mod-preinit-arraysz* *mod-strtab* *mod-strsz* *mod-symtab* *mod-symsz*
  *mod-rela* *mod-relasz* *mod-jmprel* *mod-jmprelsz* *mod-pltgot* *mod-procparam* *mod-moduleparam*
  *mod-ehhdr* *mod-ehhdrsz* *mod-text* *mod-textsz*
  *mod-tls-image* *mod-tls-filesz* *mod-tls-memsz* *mod-tls-align* *mod-tls-modid* *mod-tls-offset*
  *mod-started*)

(defun page-up (x align)
  (declare (type u64 x align))
  (* align (ceiling x align)))

(defun lib-add (m kind value)
  "a library or module row of module M from a dynamic entry's VALUE (its name an offset, for now)"
  (declare (type u32 m kind) (type u64 value))
  (when (< *lib-count* +max-libs+)
    (let ((i *lib-count*))
      (setf (aref *lib-module* i) m (aref *lib-kind* i) kind
            (aref *lib-name* i) (ldb (byte 32 0) value)
            (aref *lib-version* i) (ldb (byte 16 32) value)
            (aref *lib-id* i) (ldb (byte 16 48) value))
      (setq *lib-count* (+ i 1)))))

(defun lib-find (m id kind)
  "the row of module M's library (or module, by KIND) with ID; imports, then exports -> row or -1"
  (declare (type u32 m id kind))
  (let ((found -1))
    (declare (type (signed-byte 32) found))
    (dotimes (i *lib-count*)
      (when (and (< found 0) (= (aref *lib-module* i) m) (= (aref *lib-id* i) id)
                 (if (= kind lib-import)
                     (or (= (aref *lib-kind* i) lib-import) (= (aref *lib-kind* i) lib-export))
                     (or (= (aref *lib-kind* i) lib-needed-module) (= (aref *lib-kind* i) lib-own-module))))
        (setq found i)))
    ;; an own export may share an id with an import: exports are a second pass
    found))

(defun module-dynamic (m dyn data)
  "read the dynamic entries at DYN (in guest memory) into module M's row; DATA is the address
   the tables' values are relative to: the dynamic library data (the PS4's format, DT_SCE_ tags),
   or the module's base (the PS5's, standard tags)"
  (declare (type u32 m) (type u64 dyn data))
  (let ((first-lib *lib-count*) (stroff 0) (e dyn))
    (declare (type u64 stroff e))
    (loop
      (let ((tag (mem-read 64 e :le)) (v (mem-read 64 (+ e 8) :le)))
        (when (= tag 0) (return))
        (cond ((= tag dt-init) (setf (aref *mod-init* m) v))
              ((= tag dt-fini) (setf (aref *mod-fini* m) v))
              ((= tag dt-init-array) (setf (aref *mod-init-array* m) v))
              ((= tag dt-init-arraysz) (setf (aref *mod-init-arraysz* m) v))
              ((= tag dt-preinit-array) (setf (aref *mod-preinit-array* m) v))
              ((= tag dt-preinit-arraysz) (setf (aref *mod-preinit-arraysz* m) v))
              ((or (= tag dt-sce-strtab) (= tag dt-strtab)) (setq stroff v))
              ((or (= tag dt-sce-strsz) (= tag dt-strsz)) (setf (aref *mod-strsz* m) v))
              ((or (= tag dt-sce-symtab) (= tag dt-symtab)) (setf (aref *mod-symtab* m) (+ data v)))
              ((= tag dt-sce-symtabsz) (setf (aref *mod-symsz* m) v))
              ((or (= tag dt-sce-rela) (= tag dt-rela)) (setf (aref *mod-rela* m) (+ data v)))
              ((or (= tag dt-sce-relasz) (= tag dt-relasz)) (setf (aref *mod-relasz* m) v))
              ((or (= tag dt-sce-jmprel) (= tag dt-jmprel)) (setf (aref *mod-jmprel* m) (+ data v)))
              ((or (= tag dt-sce-pltrelsz) (= tag dt-pltrelsz)) (setf (aref *mod-jmprelsz* m) v))
              ((or (= tag dt-sce-pltgot) (= tag dt-pltgot)) (setf (aref *mod-pltgot* m) v))
              ((or (= tag dt-sce-import-lib) (= tag dt-sce-import-lib-1)) (lib-add m lib-import v))
              ((or (= tag dt-sce-export-lib) (= tag dt-sce-export-lib-1)) (lib-add m lib-export v))
              ((or (= tag dt-sce-needed-module) (= tag dt-sce-needed-module-1)) (lib-add m lib-needed-module v))
              ((or (= tag dt-sce-module-info) (= tag dt-sce-module-info-1)) (lib-add m lib-own-module v)))
        (setq e (+ e 16))))
    (let ((strtab (+ data stroff)))
      (setf (aref *mod-strtab* m) strtab)
      ;; the rows' names: offsets into the string table -> addresses, lengths, hashes
      (loop for i from first-lib below *lib-count*
            do (let* ((ea (+ strtab (aref *lib-name* i))) (n (cstr-len (wrap 32 ea) 256)))
                 (setf (aref *lib-name* i) ea (aref *lib-namelen* i) n
                       (aref *lib-hash* i) (name-hash ea n)))))))

(defun module-place (m)
  "copy the image's segments to module M's base (set), its dynamic data after them -> FMT-OK or an error"
  (declare (type u32 m))
  (let ((base (aref *mod-base* m)) (top 0) (dyn 0) (dynsz 0) (dynva 0) (lib 0) (libsz 0) (r fmt-ok))
    (declare (type u64 top dyn dynsz dynva lib libsz) (type (signed-byte 32) r))
    ;; the image's extent
    (dotimes (i (img-phnum))
      (let* ((ph (img-phdr i)) (type (guest-ref oelf-phdr type ph)))
        (when (and (or (= type pt-load) (= type pt-sce-relro)) (/= (guest-ref oelf-phdr memsz ph) 0))
          (setq top (max top (page-up (+ (guest-ref oelf-phdr vaddr ph) (guest-ref oelf-phdr memsz ph))
                                      #x4000))))))
    (dotimes (i (img-phnum))
      (let* ((ph (img-phdr i)) (type (guest-ref oelf-phdr type ph))
             (vaddr (guest-ref oelf-phdr vaddr ph)) (filesz (guest-ref oelf-phdr filesz ph))
             (memsz (guest-ref oelf-phdr memsz ph)))
        (cond ((and (or (= type pt-load) (= type pt-sce-relro)) (/= memsz 0))
               (let ((data (img-segment-data i)))
                 (cond ((= data 1) (setq r fmt-e-nokey))
                       ((and (= data 0) (/= filesz 0)) (setq r fmt-e-format))
                       ((> filesz memsz) (setq r fmt-e-format))
                       (t (when (and (logbitp 0 (guest-ref oelf-phdr flags ph)) (= (aref *mod-textsz* m) 0))
                            (setf (aref *mod-text* m) (+ base vaddr) (aref *mod-textsz* m) memsz))
                          (guest-zero (wrap 32 (+ base vaddr)) memsz)
                          (guest-move (wrap 32 (+ base vaddr)) (wrap 32 data) filesz)
                          (say 2 "orbis: segment " (hex (+ base vaddr) 8) " size " (hex memsz 8)
                               " flags " (hex (guest-ref oelf-phdr flags ph) 1))))))
              ((= type pt-dynamic) (setq dyn (img-segment-data i) dynsz filesz dynva vaddr))
              ((= type pt-sce-dynlibdata) (setq lib (img-segment-data i) libsz filesz))
              ((= type pt-tls)
               (setf (aref *mod-tls-image* m) (+ base vaddr) (aref *mod-tls-filesz* m) filesz
                     (aref *mod-tls-memsz* m) memsz (aref *mod-tls-align* m) (guest-ref oelf-phdr align ph)))
              ((= type pt-gnu-eh-frame) (setf (aref *mod-ehhdr* m) (+ base vaddr) (aref *mod-ehhdrsz* m) memsz))
              ((= type pt-sce-procparam) (setf (aref *mod-procparam* m) (+ base vaddr)))
              ((= type pt-sce-moduleparam) (setf (aref *mod-moduleparam* m) (+ base vaddr))))))
    (when (and (= r fmt-ok) (or (<= dyn 1) (= lib 1)))
      (setq r fmt-e-format))
    ;; the PS5's format (no dynamic library data): the dynamic section must lie in the loaded image
    (when (and (= r fmt-ok) (= lib 0) (> (+ dynva dynsz) top))
      (setq r fmt-e-format))
    (when (= r fmt-ok)
      (if (= lib 0)
          ;; the PS5's: the dynamic section where the image has it, the tables relative to the base
          (progn (setf (aref *mod-end* m) (+ base top))
                 (module-dynamic m (+ base dynva) base))
          ;; the PS4's: the dynamic section and the dynamic library data after the image
          (let* ((dyn-ea (+ base top)) (lib-ea (page-up (+ dyn-ea dynsz) #x1000)))
            (guest-move (wrap 32 dyn-ea) (wrap 32 dyn) dynsz)
            (guest-move (wrap 32 lib-ea) (wrap 32 lib) libsz)
            (setf (aref *mod-end* m) (page-up (+ lib-ea libsz) #x4000))
            (module-dynamic m dyn-ea lib-ea))))
    r))

(defun module-load (path len)
  "load the module in the host file named by the LEN bytes at PATH -> its index, or a negative code"
  (declare (type u32 path len))
  (let ((h (host-file-open path len)) (mark *stage-top*))
    (if (< h 0)
        fmt-e-io
        ;; the staging area's first +stage-limit+ bytes only: the kernel's memory follows (params.lisp)
        (let* ((size (host-file-size h))
               (f (if (and (> size 0) (<= (+ *stage-top* size) (+ stage-base +stage-limit+))) (stage-alloc (wrap 32 size)) 0)))
          (if (= f 0)
              (progn (host-file-close h) fmt-e-space)
              (let ((got (host-file-read h 0 f (wrap 32 size))))
                (host-file-close h)
                (let ((r (if (= got size) (orbis-image f (wrap 64 size)) fmt-e-io)) (m *mod-count*))
                  (when (and (= r fmt-ok) (>= m +max-modules+)) (setq r fmt-e-space))
                  (when (= r fmt-ok)
                    (let ((type (guest-ref oelf-ehdr type *img-elf*)))
                      (module-clear m)
                      (setf (aref *mod-type* m) type
                            (aref *mod-base* m) (if (= type et-sce-exec) 0 *mod-next*)
                            (aref *mod-entry* m) (guest-ref oelf-ehdr entry *img-elf*))
                      (setq r (module-place m))
                      (when (= r fmt-ok)
                        (setf (aref *mod-entry* m) (+ (aref *mod-base* m) (aref *mod-entry* m)))
                        (setq *mod-next* (max *mod-next* (page-up (aref *mod-end* m) #x100000))
                              *mod-count* (+ m 1))
                        ;; the module's name: the file's, after the last slash, kept in the
                        ;; kernel's data (+KDATA-BASE+, 256 bytes a module)
                        (let ((s 0) (dst (+ +kdata-base+ (* m 256))))
                          (declare (type u32 s))
                          (dotimes (i len) (when (= (mem-read 8 (+ path i)) 47) (setq s (+ i 1))))
                          (let ((n (min 255 (- len s))))
                            (guest-move dst (+ path s) n)
                            (mem-write 8 (+ dst n) 0)
                            (setf (aref *mod-name* m) dst (aref *mod-namelen* m) n))))))
                  (setq *stage-top* mark)
                  (if (= r fmt-ok) m r))))))))
