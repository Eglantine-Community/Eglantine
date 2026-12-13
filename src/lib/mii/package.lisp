;;;; package.lisp - the LIB.MII package: the Mii the 3DS and the Switch share, and the parts a Mii's head is drawn from.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Not an area of every build: the machines with Miis (src/os/horizon's, src/sys/ctr) load it after LIB.

(defpackage :lib.mii
  (:use :cl :core :lib)
  (:export
    ;; the database, CharInfo and the 3DS's form (db.lisp)
    #:mii-fields #:mii-db-count #:mii-db-own #:mii-defaults #:mii-charinfo #:mii-name #:mii-type #:*mii-db-ids*
    #:*mii-ci* #:*mii-id* #:*mii-given* #:mii-build #:mii-color #:mii-ctr-size #:*mii-ctr* #:mii-ctr-build
    #:mii-ctr-crc
    ;; the Switch's MiiModel files (file.lisp)
    #:mm-model-files #:mm-model-file #:mm-model-same #:mm-model-name
    ;; the 3DS's CFL_Res.dat in its archive's RomFS (cfl.lisp)
    #:mm-cfl-romfs #:mm-cfl-write))
