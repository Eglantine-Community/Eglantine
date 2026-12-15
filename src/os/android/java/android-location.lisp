;;;; android-location.lisp - Java classes of android-location, their methods' bodies in DEX constructs (tools/dexpar/jsrc.java).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; From ScarletNX's src/android/framework, commit 0f2475458 [SCARLETNX-ANDROID] [DEXFMT] [DEX039].
;;;; The forms are tools/dexpar's; dex-* names the Dalvik instruction each operation is. An initial
;;;; import: nothing reads these forms yet; the test android_java_read reads them as Lisp.

(in-package :os.android)

(defjava-class "Landroid/location/GnssMeasurementsEvent;" :super "Ljava/lang/Object;" :access
  (:public :final)
  :source "android/location/GnssMeasurementsEvent.java")
(defjava "Landroid/location/GnssMeasurementsEvent;" "<init>" "()V" :ret :void :args
  ()
  :access (:private :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava-class "Landroid/location/GnssMeasurementsEvent$Callback;" :super "Ljava/lang/Object;" :access
  (:public :static :abstract)
  :source "android/location/GnssMeasurementsEvent.java"
  :outer "Landroid/location/GnssMeasurementsEvent;")
(defjava-field "Landroid/location/GnssMeasurementsEvent$Callback;" "STATUS_NOT_SUPPORTED" "I" :type :jint
  :access (:public :static :final)
  :value 0)
(defjava-field "Landroid/location/GnssMeasurementsEvent$Callback;" "STATUS_READY" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/location/GnssMeasurementsEvent$Callback;" "STATUS_LOCATION_DISABLED" "I" :type :jint
  :access (:public :static :final)
  :value 2)
(defjava-field "Landroid/location/GnssMeasurementsEvent$Callback;" "STATUS_NOT_ALLOWED" "I" :type :jint :access
  (:public :static :final)
  :value 3)
(defjava "Landroid/location/GnssMeasurementsEvent$Callback;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/location/GnssMeasurementsEvent$Callback;" "onGnssMeasurementsReceived"
  "(Landroid/location/GnssMeasurementsEvent;)V"
  :ret :void
  :args ((event-args :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/location/GnssMeasurementsEvent$Callback;" "onStatusChanged" "(I)V" :ret :void :args
  ((status :jint))
  :access (:public)
  (block method))
(defjava-class "Landroid/location/GnssStatus;" :super "Ljava/lang/Object;" :access
  (:public :final)
  :source "android/location/GnssStatus.java")
(defjava-field "Landroid/location/GnssStatus;" "CONSTELLATION_UNKNOWN" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/location/GnssStatus;" "CONSTELLATION_GPS" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/location/GnssStatus;" "CONSTELLATION_SBAS" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/location/GnssStatus;" "CONSTELLATION_GLONASS" "I" :type :jint :access
  (:public :static :final)
  :value 3)
(defjava-field "Landroid/location/GnssStatus;" "CONSTELLATION_QZSS" "I" :type :jint :access
  (:public :static :final)
  :value 4)
(defjava-field "Landroid/location/GnssStatus;" "CONSTELLATION_BEIDOU" "I" :type :jint :access
  (:public :static :final)
  :value 5)
(defjava-field "Landroid/location/GnssStatus;" "CONSTELLATION_GALILEO" "I" :type :jint :access
  (:public :static :final)
  :value 6)
(defjava-field "Landroid/location/GnssStatus;" "CONSTELLATION_IRNSS" "I" :type :jint :access
  (:public :static :final)
  :value 7)
(defjava-field "Landroid/location/GnssStatus;" "HAS_EPHEMERIS" "I" :type :jint :access
  (:private :static :final)
  :value 1)
(defjava-field "Landroid/location/GnssStatus;" "HAS_ALMANAC" "I" :type :jint :access
  (:private :static :final)
  :value 2)
(defjava-field "Landroid/location/GnssStatus;" "USED_IN_FIX" "I" :type :jint :access
  (:private :static :final)
  :value 4)
(defjava-field "Landroid/location/GnssStatus;" "HAS_CARRIER" "I" :type :jint :access
  (:private :static :final)
  :value 8)
(defjava-field "Landroid/location/GnssStatus;" "HAS_BASEBAND" "I" :type :jint :access
  (:private :static :final)
  :value 16)
(defjava-field "Landroid/location/GnssStatus;" "count" "I" :type :jint :access (:private :final))
(defjava-field "Landroid/location/GnssStatus;" "svidAndFlags" "[I" :type :jarray :access (:private :final))
(defjava-field "Landroid/location/GnssStatus;" "cn0" "[F" :type :jarray :access (:private :final))
(defjava-field "Landroid/location/GnssStatus;" "elevations" "[F" :type :jarray :access (:private :final))
(defjava-field "Landroid/location/GnssStatus;" "azimuths" "[F" :type :jarray :access (:private :final))
(defjava-field "Landroid/location/GnssStatus;" "carrierFrequencies" "[F" :type :jarray :access
  (:private :final))
(defjava-field "Landroid/location/GnssStatus;" "basebandCn0" "[F" :type :jarray :access (:private :final))
(defjava "Landroid/location/GnssStatus;" "<init>" "(I[I[F[F[F[F[F)V" :ret :void :args
  ((count :jint)
    (svid-and-flags :jarray)
    (cn0 :jarray)
    (elevations :jarray)
    (azimuths :jarray)
    (carrier-frequencies :jarray)
    (baseband-cn0 :jarray))
  :access (:private :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput this "Landroid/location/GnssStatus;" "count" "I" count)
    (dex-iput-object this "Landroid/location/GnssStatus;" "svidAndFlags" "[I" svid-and-flags)
    (dex-iput-object this "Landroid/location/GnssStatus;" "cn0" "[F" cn0)
    (dex-iput-object this "Landroid/location/GnssStatus;" "elevations" "[F" elevations)
    (dex-iput-object this "Landroid/location/GnssStatus;" "azimuths" "[F" azimuths)
    (dex-iput-object this "Landroid/location/GnssStatus;" "carrierFrequencies" "[F" carrier-frequencies)
    (dex-iput-object this "Landroid/location/GnssStatus;" "basebandCn0" "[F" baseband-cn0)))
(defjava "Landroid/location/GnssStatus;" "getSatelliteCount" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/location/GnssStatus;" "count" "I"))))
(defjava "Landroid/location/GnssStatus;" "getConstellationType" "(I)I" :ret :jint :args
  ((satellite-index :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-and-int
        (dex-shr-int
          (dex-aget
            (dex-iget-object this "Landroid/location/GnssStatus;" "svidAndFlags" "[I")
            satellite-index)
          8)
        15))))
(defjava "Landroid/location/GnssStatus;" "getSvid" "(I)I" :ret :jint :args
  ((satellite-index :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-ushr-int
        (dex-aget (dex-iget-object this "Landroid/location/GnssStatus;" "svidAndFlags" "[I") satellite-index)
        12))))
(defjava "Landroid/location/GnssStatus;" "getCn0DbHz" "(I)F" :ret :jfloat :args
  ((satellite-index :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-aget (dex-iget-object this "Landroid/location/GnssStatus;" "cn0" "[F") satellite-index))))
(defjava "Landroid/location/GnssStatus;" "getElevationDegrees" "(I)F" :ret :jfloat :args
  ((satellite-index :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-aget (dex-iget-object this "Landroid/location/GnssStatus;" "elevations" "[F") satellite-index))))
(defjava "Landroid/location/GnssStatus;" "getAzimuthDegrees" "(I)F" :ret :jfloat :args
  ((satellite-index :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-aget (dex-iget-object this "Landroid/location/GnssStatus;" "azimuths" "[F") satellite-index))))
(defjava "Landroid/location/GnssStatus;" "hasEphemerisData" "(I)Z" :ret :jboolean :args
  ((satellite-index :jint))
  :access (:public)
  (block method
    (return-from method
      (b2i
        (dex-if-nez
          (dex-and-int
            (dex-aget
              (dex-iget-object this "Landroid/location/GnssStatus;" "svidAndFlags" "[I")
              satellite-index)
            (dex-sget "Landroid/location/GnssStatus;" "HAS_EPHEMERIS" "I")))))))
(defjava "Landroid/location/GnssStatus;" "hasAlmanacData" "(I)Z" :ret :jboolean :args
  ((satellite-index :jint))
  :access (:public)
  (block method
    (return-from method
      (b2i
        (dex-if-nez
          (dex-and-int
            (dex-aget
              (dex-iget-object this "Landroid/location/GnssStatus;" "svidAndFlags" "[I")
              satellite-index)
            (dex-sget "Landroid/location/GnssStatus;" "HAS_ALMANAC" "I")))))))
(defjava "Landroid/location/GnssStatus;" "usedInFix" "(I)Z" :ret :jboolean :args
  ((satellite-index :jint))
  :access (:public)
  (block method
    (return-from method
      (b2i
        (dex-if-nez
          (dex-and-int
            (dex-aget
              (dex-iget-object this "Landroid/location/GnssStatus;" "svidAndFlags" "[I")
              satellite-index)
            (dex-sget "Landroid/location/GnssStatus;" "USED_IN_FIX" "I")))))))
(defjava "Landroid/location/GnssStatus;" "hasCarrierFrequencyHz" "(I)Z" :ret :jboolean :args
  ((satellite-index :jint))
  :access (:public)
  (block method
    (return-from method
      (b2i
        (dex-if-nez
          (dex-and-int
            (dex-aget
              (dex-iget-object this "Landroid/location/GnssStatus;" "svidAndFlags" "[I")
              satellite-index)
            (dex-sget "Landroid/location/GnssStatus;" "HAS_CARRIER" "I")))))))
(defjava "Landroid/location/GnssStatus;" "getCarrierFrequencyHz" "(I)F" :ret :jfloat :args
  ((satellite-index :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-aget
        (dex-iget-object this "Landroid/location/GnssStatus;" "carrierFrequencies" "[F")
        satellite-index))))
(defjava "Landroid/location/GnssStatus;" "hasBasebandCn0DbHz" "(I)Z" :ret :jboolean :args
  ((satellite-index :jint))
  :access (:public)
  (block method
    (return-from method
      (b2i
        (dex-if-nez
          (dex-and-int
            (dex-aget
              (dex-iget-object this "Landroid/location/GnssStatus;" "svidAndFlags" "[I")
              satellite-index)
            (dex-sget "Landroid/location/GnssStatus;" "HAS_BASEBAND" "I")))))))
(defjava "Landroid/location/GnssStatus;" "getBasebandCn0DbHz" "(I)F" :ret :jfloat :args
  ((satellite-index :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-aget (dex-iget-object this "Landroid/location/GnssStatus;" "basebandCn0" "[F") satellite-index))))
(defjava "Landroid/location/GnssStatus;" "equals" "(Ljava/lang/Object;)Z" :ret :jboolean :args
  ((o :jobject))
  :access (:public)
  (let
    ((g 0))
    (block method
      (return-from method
        (b2i
          (and
            (and
              (and
                (and
                  (and
                    (and
                      (and
                        (let
                          ((%object-1 o))
                          (and
                            (dex-if-nez (dex-instance-of %object-1 "Landroid/location/GnssStatus;"))
                            (progn (setq g (dex-check-cast "Landroid/location/GnssStatus;" %object-1)) t)))
                        (dex-if-eq
                          (dex-iget g "Landroid/location/GnssStatus;" "count" "I")
                          (dex-iget this "Landroid/location/GnssStatus;" "count" "I")))
                      (dex-if-nez
                        (dex-invoke-static "Ljava/util/Arrays;" "equals" "([I[I)Z"
                          (dex-iget-object g "Landroid/location/GnssStatus;" "svidAndFlags" "[I")
                          (dex-iget-object this "Landroid/location/GnssStatus;" "svidAndFlags" "[I"))))
                    (dex-if-nez
                      (dex-invoke-static "Ljava/util/Arrays;" "equals" "([F[F)Z"
                        (dex-iget-object g "Landroid/location/GnssStatus;" "cn0" "[F")
                        (dex-iget-object this "Landroid/location/GnssStatus;" "cn0" "[F"))))
                  (dex-if-nez
                    (dex-invoke-static "Ljava/util/Arrays;" "equals" "([F[F)Z"
                      (dex-iget-object g "Landroid/location/GnssStatus;" "elevations" "[F")
                      (dex-iget-object this "Landroid/location/GnssStatus;" "elevations" "[F"))))
                (dex-if-nez
                  (dex-invoke-static "Ljava/util/Arrays;" "equals" "([F[F)Z"
                    (dex-iget-object g "Landroid/location/GnssStatus;" "azimuths" "[F")
                    (dex-iget-object this "Landroid/location/GnssStatus;" "azimuths" "[F"))))
              (dex-if-nez
                (dex-invoke-static "Ljava/util/Arrays;" "equals" "([F[F)Z"
                  (dex-iget-object g "Landroid/location/GnssStatus;" "carrierFrequencies" "[F")
                  (dex-iget-object this "Landroid/location/GnssStatus;" "carrierFrequencies" "[F"))))
            (dex-if-nez
              (dex-invoke-static "Ljava/util/Arrays;" "equals" "([F[F)Z"
                (dex-iget-object g "Landroid/location/GnssStatus;" "basebandCn0" "[F")
                (dex-iget-object this "Landroid/location/GnssStatus;" "basebandCn0" "[F")))))))))
(defjava "Landroid/location/GnssStatus;" "hashCode" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-add-int
        (dex-add-int
          (dex-mul-int 31
            (dex-invoke-static "Ljava/util/Arrays;" "hashCode" "([I)I"
              (dex-iget-object this "Landroid/location/GnssStatus;" "svidAndFlags" "[I")))
          (dex-invoke-static "Ljava/util/Arrays;" "hashCode" "([F)I"
            (dex-iget-object this "Landroid/location/GnssStatus;" "cn0" "[F")))
        (dex-mul-int 7 (dex-iget this "Landroid/location/GnssStatus;" "count" "I"))))))
(defjava-class "Landroid/location/GnssStatus$Builder;" :super "Ljava/lang/Object;" :access
  (:public :static :final)
  :source "android/location/GnssStatus.java"
  :outer "Landroid/location/GnssStatus;")
(defjava-field "Landroid/location/GnssStatus$Builder;" "svidAndFlags" "[I" :type :jarray :access (:private))
(defjava-field "Landroid/location/GnssStatus$Builder;" "cn0" "[F" :type :jarray :access (:private))
(defjava-field "Landroid/location/GnssStatus$Builder;" "elevations" "[F" :type :jarray :access (:private))
(defjava-field "Landroid/location/GnssStatus$Builder;" "azimuths" "[F" :type :jarray :access (:private))
(defjava-field "Landroid/location/GnssStatus$Builder;" "carrier" "[F" :type :jarray :access (:private))
(defjava-field "Landroid/location/GnssStatus$Builder;" "baseband" "[F" :type :jarray :access (:private))
(defjava "Landroid/location/GnssStatus$Builder;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/location/GnssStatus$Builder;" "svidAndFlags" "[I" (dex-new-array "[I" 0))
    (dex-iput-object this "Landroid/location/GnssStatus$Builder;" "cn0" "[F" (dex-new-array "[F" 0))
    (dex-iput-object this "Landroid/location/GnssStatus$Builder;" "elevations" "[F" (dex-new-array "[F" 0))
    (dex-iput-object this "Landroid/location/GnssStatus$Builder;" "azimuths" "[F" (dex-new-array "[F" 0))
    (dex-iput-object this "Landroid/location/GnssStatus$Builder;" "carrier" "[F" (dex-new-array "[F" 0))
    (dex-iput-object this "Landroid/location/GnssStatus$Builder;" "baseband" "[F" (dex-new-array "[F" 0))))
(defjava "Landroid/location/GnssStatus$Builder;" "addSatellite"
  "(IIFFFZZZZFZF)Landroid/location/GnssStatus$Builder;"
  :ret :jobject
  :args ((constellation-type :jint)
          (svid :jint)
          (cn0-db-hz :jfloat)
          (elevation :jfloat)
          (azimuth :jfloat)
          (has-ephemeris :jboolean)
          (has-almanac :jboolean)
          (used-in-fix :jboolean)
          (has-carrier-frequency :jboolean)
          (carrier-frequency :jfloat)
          (has-baseband-cn0-db-hz :jboolean)
          (baseband-cn0-db-hz :jfloat))
  :access (:public)
  (block method
    (let
      ((n (dex-array-length (dex-iget-object this "Landroid/location/GnssStatus$Builder;" "svidAndFlags" "[I"))))
      (dex-iput-object this "Landroid/location/GnssStatus$Builder;" "svidAndFlags" "[I"
        (dex-invoke-static "Ljava/util/Arrays;" "copyOf" "([II)[I"
          (dex-iget-object this "Landroid/location/GnssStatus$Builder;" "svidAndFlags" "[I")
          (dex-add-int n 1)))
      (let*
        ((%array-1 (dex-iget-object this "Landroid/location/GnssStatus$Builder;" "svidAndFlags" "[I"))
          (%index-2 n))
        (dex-aput %array-1 %index-2
          (dex-or-int
            (dex-or-int
              (dex-or-int
                (dex-or-int
                  (dex-or-int
                    (dex-or-int (dex-shl-int svid 12) (dex-shl-int (dex-and-int constellation-type 15) 8))
                    (if
                      (dex-if-nez has-ephemeris)
                      (dex-sget "Landroid/location/GnssStatus;" "HAS_EPHEMERIS" "I")
                      0))
                  (if (dex-if-nez has-almanac) (dex-sget "Landroid/location/GnssStatus;" "HAS_ALMANAC" "I") 0))
                (if (dex-if-nez used-in-fix) (dex-sget "Landroid/location/GnssStatus;" "USED_IN_FIX" "I") 0))
              (if
                (dex-if-nez has-carrier-frequency)
                (dex-sget "Landroid/location/GnssStatus;" "HAS_CARRIER" "I")
                0))
            (if
              (dex-if-nez has-baseband-cn0-db-hz)
              (dex-sget "Landroid/location/GnssStatus;" "HAS_BASEBAND" "I")
              0))))
      (dex-iput-object this "Landroid/location/GnssStatus$Builder;" "cn0" "[F"
        (dex-invoke-static "Landroid/location/GnssStatus$Builder;" "append" "([FF)[F"
          (dex-iget-object this "Landroid/location/GnssStatus$Builder;" "cn0" "[F")
          cn0-db-hz))
      (dex-iput-object this "Landroid/location/GnssStatus$Builder;" "elevations" "[F"
        (dex-invoke-static "Landroid/location/GnssStatus$Builder;" "append" "([FF)[F"
          (dex-iget-object this "Landroid/location/GnssStatus$Builder;" "elevations" "[F")
          elevation))
      (dex-iput-object this "Landroid/location/GnssStatus$Builder;" "azimuths" "[F"
        (dex-invoke-static "Landroid/location/GnssStatus$Builder;" "append" "([FF)[F"
          (dex-iget-object this "Landroid/location/GnssStatus$Builder;" "azimuths" "[F")
          azimuth))
      (dex-iput-object this "Landroid/location/GnssStatus$Builder;" "carrier" "[F"
        (dex-invoke-static "Landroid/location/GnssStatus$Builder;" "append" "([FF)[F"
          (dex-iget-object this "Landroid/location/GnssStatus$Builder;" "carrier" "[F")
          carrier-frequency))
      (dex-iput-object this "Landroid/location/GnssStatus$Builder;" "baseband" "[F"
        (dex-invoke-static "Landroid/location/GnssStatus$Builder;" "append" "([FF)[F"
          (dex-iget-object this "Landroid/location/GnssStatus$Builder;" "baseband" "[F")
          baseband-cn0-db-hz))
      (return-from method this))))
(defjava "Landroid/location/GnssStatus$Builder;" "append" "([FF)[F" :ret :jarray :args
  ((a :jarray) (v :jfloat))
  :access (:private :static)
  (block method
    (let
      ((b (dex-invoke-static "Ljava/util/Arrays;" "copyOf" "([FI)[F" a (dex-add-int (dex-array-length a) 1))))
      (let* ((%array-1 b) (%index-2 (dex-array-length a))) (dex-aput %array-1 %index-2 v))
      (return-from method b))))
(defjava "Landroid/location/GnssStatus$Builder;" "clearSatellites" "()Landroid/location/GnssStatus$Builder;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/location/GnssStatus$Builder;" "svidAndFlags" "[I" (dex-new-array "[I" 0))
    (dex-iput-object this "Landroid/location/GnssStatus$Builder;" "cn0" "[F"
      (let
        ((%value-4 (let ((%value-3 (let ((%value-2 (let ((%value-1 (dex-new-array "[F" 0))) (dex-iput-object this "Landroid/location/GnssStatus$Builder;" "baseband" "[F" %value-1) %value-1))) (dex-iput-object this "Landroid/location/GnssStatus$Builder;" "carrier" "[F" %value-2) %value-2))) (dex-iput-object this "Landroid/location/GnssStatus$Builder;" "azimuths" "[F" %value-3) %value-3)))
        (dex-iput-object this "Landroid/location/GnssStatus$Builder;" "elevations" "[F" %value-4)
        %value-4))
    (return-from method this)))
(defjava "Landroid/location/GnssStatus$Builder;" "build" "()Landroid/location/GnssStatus;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/location/GnssStatus;")))
        (dex-invoke-direct %new-1 "Landroid/location/GnssStatus;" "<init>" "(I[I[F[F[F[F[F)V"
          (dex-array-length
            (dex-iget-object this "Landroid/location/GnssStatus$Builder;" "svidAndFlags" "[I"))
          (dex-iget-object this "Landroid/location/GnssStatus$Builder;" "svidAndFlags" "[I")
          (dex-iget-object this "Landroid/location/GnssStatus$Builder;" "cn0" "[F")
          (dex-iget-object this "Landroid/location/GnssStatus$Builder;" "elevations" "[F")
          (dex-iget-object this "Landroid/location/GnssStatus$Builder;" "azimuths" "[F")
          (dex-iget-object this "Landroid/location/GnssStatus$Builder;" "carrier" "[F")
          (dex-iget-object this "Landroid/location/GnssStatus$Builder;" "baseband" "[F"))
        %new-1))))
(defjava-class "Landroid/location/GnssStatus$Callback;" :super "Ljava/lang/Object;" :access
  (:public :static :abstract)
  :source "android/location/GnssStatus.java"
  :outer "Landroid/location/GnssStatus;")
(defjava "Landroid/location/GnssStatus$Callback;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/location/GnssStatus$Callback;" "onStarted" "()V" :ret :void :args
  ()
  :access (:public)
  (block method))
(defjava "Landroid/location/GnssStatus$Callback;" "onStopped" "()V" :ret :void :args
  ()
  :access (:public)
  (block method))
(defjava "Landroid/location/GnssStatus$Callback;" "onFirstFix" "(I)V" :ret :void :args
  ((ttff-millis :jint))
  :access (:public)
  (block method))
(defjava "Landroid/location/GnssStatus$Callback;" "onSatelliteStatusChanged" "(Landroid/location/GnssStatus;)V"
  :ret :void
  :args ((status :jobject))
  :access (:public)
  (block method))
(defjava-class "Landroid/location/GpsSatellite;" :super "Ljava/lang/Object;" :access
  (:public :final)
  :source "android/location/GpsSatellite.java")
(defjava-field "Landroid/location/GpsSatellite;" "valid" "Z" :type :jboolean)
(defjava-field "Landroid/location/GpsSatellite;" "hasEphemeris" "Z" :type :jboolean)
(defjava-field "Landroid/location/GpsSatellite;" "hasAlmanac" "Z" :type :jboolean)
(defjava-field "Landroid/location/GpsSatellite;" "usedInFix" "Z" :type :jboolean)
(defjava-field "Landroid/location/GpsSatellite;" "prn" "I" :type :jint)
(defjava-field "Landroid/location/GpsSatellite;" "snr" "F" :type :jfloat)
(defjava-field "Landroid/location/GpsSatellite;" "elevation" "F" :type :jfloat)
(defjava-field "Landroid/location/GpsSatellite;" "azimuth" "F" :type :jfloat)
(defjava "Landroid/location/GpsSatellite;" "<init>" "(I)V" :ret :void :args
  ((prn :jint))
  :access (:constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput this "Landroid/location/GpsSatellite;" "prn" "I" prn)))
(defjava "Landroid/location/GpsSatellite;" "getPrn" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/location/GpsSatellite;" "prn" "I"))))
(defjava "Landroid/location/GpsSatellite;" "getSnr" "()F" :ret :jfloat :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/location/GpsSatellite;" "snr" "F"))))
(defjava "Landroid/location/GpsSatellite;" "getElevation" "()F" :ret :jfloat :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/location/GpsSatellite;" "elevation" "F"))))
(defjava "Landroid/location/GpsSatellite;" "getAzimuth" "()F" :ret :jfloat :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/location/GpsSatellite;" "azimuth" "F"))))
(defjava "Landroid/location/GpsSatellite;" "hasEphemeris" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-boolean this "Landroid/location/GpsSatellite;" "hasEphemeris" "Z"))))
(defjava "Landroid/location/GpsSatellite;" "hasAlmanac" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-boolean this "Landroid/location/GpsSatellite;" "hasAlmanac" "Z"))))
(defjava "Landroid/location/GpsSatellite;" "usedInFix" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-boolean this "Landroid/location/GpsSatellite;" "usedInFix" "Z"))))
(defjava-class "Landroid/location/GpsStatus;" :super "Ljava/lang/Object;" :access
  (:public :final)
  :source "android/location/GpsStatus.java")
(defjava-field "Landroid/location/GpsStatus;" "GPS_EVENT_STARTED" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/location/GpsStatus;" "GPS_EVENT_STOPPED" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/location/GpsStatus;" "GPS_EVENT_FIRST_FIX" "I" :type :jint :access
  (:public :static :final)
  :value 3)
(defjava-field "Landroid/location/GpsStatus;" "GPS_EVENT_SATELLITE_STATUS" "I" :type :jint :access
  (:public :static :final)
  :value 4)
(defjava-field "Landroid/location/GpsStatus;" "satellites" "Ljava/util/ArrayList;" :type :jobject :access
  (:private :final))
(defjava-field "Landroid/location/GpsStatus;" "timeToFirstFix" "I" :type :jint :access (:private))
(defjava "Landroid/location/GpsStatus;" "<init>" "()V" :ret :void :args
  ()
  :access (:constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/location/GpsStatus;" "satellites" "Ljava/util/ArrayList;"
      (let
        ((%new-1 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-1))))
(defjava "Landroid/location/GpsStatus;" "getTimeToFirstFix" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/location/GpsStatus;" "timeToFirstFix" "I"))))
(defjava "Landroid/location/GpsStatus;" "getSatellites" "()Ljava/lang/Iterable;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "(Ljava/util/Collection;)V"
          (dex-iget-object this "Landroid/location/GpsStatus;" "satellites" "Ljava/util/ArrayList;"))
        %new-1))))
(defjava "Landroid/location/GpsStatus;" "getMaxSatellites" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 255)))
(defjava-class "Landroid/location/GpsStatus$Listener;" :super "Ljava/lang/Object;" :access
  (:public :static :abstract :interface)
  :source "android/location/GpsStatus.java"
  :outer "Landroid/location/GpsStatus;")
(defjava "Landroid/location/GpsStatus$Listener;" "onGpsStatusChanged" "(I)V" :ret :void :args
  ((event :jint))
  :access (:public :abstract))
(defjava-class "Landroid/location/GpsStatus$NmeaListener;" :super "Ljava/lang/Object;" :access
  (:public :static :abstract :interface)
  :source "android/location/GpsStatus.java"
  :outer "Landroid/location/GpsStatus;")
(defjava "Landroid/location/GpsStatus$NmeaListener;" "onNmeaReceived" "(JLjava/lang/String;)V" :ret :void :args
  ((timestamp :jlong) (nmea :jstring))
  :access (:public :abstract))
(defjava-class "Landroid/location/Location;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable;")
  :access (:public)
  :source "android/location/Location.java")
(defjava-field "Landroid/location/Location;" "FORMAT_DEGREES" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/location/Location;" "FORMAT_MINUTES" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/location/Location;" "FORMAT_SECONDS" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/location/Location;" "HAS_ALTITUDE" "I" :type :jint :access
  (:private :static :final)
  :value 1)
(defjava-field "Landroid/location/Location;" "HAS_SPEED" "I" :type :jint :access
  (:private :static :final)
  :value 2)
(defjava-field "Landroid/location/Location;" "HAS_BEARING" "I" :type :jint :access
  (:private :static :final)
  :value 4)
(defjava-field "Landroid/location/Location;" "HAS_ACCURACY" "I" :type :jint :access
  (:private :static :final)
  :value 8)
(defjava-field "Landroid/location/Location;" "HAS_VERTICAL_ACCURACY" "I" :type :jint :access
  (:private :static :final)
  :value 16)
(defjava-field "Landroid/location/Location;" "HAS_SPEED_ACCURACY" "I" :type :jint :access
  (:private :static :final)
  :value 32)
(defjava-field "Landroid/location/Location;" "HAS_BEARING_ACCURACY" "I" :type :jint :access
  (:private :static :final)
  :value 64)
(defjava-field "Landroid/location/Location;" "HAS_MOCK" "I" :type :jint :access
  (:private :static :final)
  :value 128)
(defjava-field "Landroid/location/Location;" "provider" "Ljava/lang/String;" :type :jstring :access
  (:private))
(defjava-field "Landroid/location/Location;" "time" "J" :type :jlong :access (:private))
(defjava-field "Landroid/location/Location;" "elapsedRealtimeNanos" "J" :type :jlong :access (:private))
(defjava-field "Landroid/location/Location;" "latitude" "D" :type :jdouble :access (:private))
(defjava-field "Landroid/location/Location;" "longitude" "D" :type :jdouble :access (:private))
(defjava-field "Landroid/location/Location;" "altitude" "D" :type :jdouble :access (:private))
(defjava-field "Landroid/location/Location;" "speed" "F" :type :jfloat :access (:private))
(defjava-field "Landroid/location/Location;" "bearing" "F" :type :jfloat :access (:private))
(defjava-field "Landroid/location/Location;" "accuracy" "F" :type :jfloat :access (:private))
(defjava-field "Landroid/location/Location;" "verticalAccuracy" "F" :type :jfloat :access (:private))
(defjava-field "Landroid/location/Location;" "speedAccuracy" "F" :type :jfloat :access (:private))
(defjava-field "Landroid/location/Location;" "bearingAccuracy" "F" :type :jfloat :access (:private))
(defjava-field "Landroid/location/Location;" "fields" "I" :type :jint :access (:private))
(defjava-field "Landroid/location/Location;" "extras" "Landroid/os/Bundle;" :type :jobject :access (:private))
(defjava-field "Landroid/location/Location;" "CREATOR" "Landroid/os/Parcelable$Creator;" :type :jobject :access
  (:public :static :final))
(defjava "Landroid/location/Location;" "<init>" "(Ljava/lang/String;)V" :ret :void :args
  ((provider :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/location/Location;" "provider" "Ljava/lang/String;" provider)))
(defjava "Landroid/location/Location;" "<init>" "(Landroid/location/Location;)V" :ret :void :args
  ((l :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-invoke-virtual this "Landroid/location/Location;" "set" "(Landroid/location/Location;)V" l)))
(defjava "Landroid/location/Location;" "set" "(Landroid/location/Location;)V" :ret :void :args
  ((l :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/location/Location;" "provider" "Ljava/lang/String;"
      (dex-iget-object l "Landroid/location/Location;" "provider" "Ljava/lang/String;"))
    (dex-iput-wide this "Landroid/location/Location;" "time" "J"
      (dex-iget-wide l "Landroid/location/Location;" "time" "J"))
    (dex-iput-wide this "Landroid/location/Location;" "elapsedRealtimeNanos" "J"
      (dex-iget-wide l "Landroid/location/Location;" "elapsedRealtimeNanos" "J"))
    (dex-iput-wide this "Landroid/location/Location;" "latitude" "D"
      (dex-iget-wide l "Landroid/location/Location;" "latitude" "D"))
    (dex-iput-wide this "Landroid/location/Location;" "longitude" "D"
      (dex-iget-wide l "Landroid/location/Location;" "longitude" "D"))
    (dex-iput-wide this "Landroid/location/Location;" "altitude" "D"
      (dex-iget-wide l "Landroid/location/Location;" "altitude" "D"))
    (dex-iput this "Landroid/location/Location;" "speed" "F"
      (dex-iget l "Landroid/location/Location;" "speed" "F"))
    (dex-iput this "Landroid/location/Location;" "bearing" "F"
      (dex-iget l "Landroid/location/Location;" "bearing" "F"))
    (dex-iput this "Landroid/location/Location;" "accuracy" "F"
      (dex-iget l "Landroid/location/Location;" "accuracy" "F"))
    (dex-iput this "Landroid/location/Location;" "verticalAccuracy" "F"
      (dex-iget l "Landroid/location/Location;" "verticalAccuracy" "F"))
    (dex-iput this "Landroid/location/Location;" "speedAccuracy" "F"
      (dex-iget l "Landroid/location/Location;" "speedAccuracy" "F"))
    (dex-iput this "Landroid/location/Location;" "bearingAccuracy" "F"
      (dex-iget l "Landroid/location/Location;" "bearingAccuracy" "F"))
    (dex-iput this "Landroid/location/Location;" "fields" "I"
      (dex-iget l "Landroid/location/Location;" "fields" "I"))
    (dex-iput-object this "Landroid/location/Location;" "extras" "Landroid/os/Bundle;"
      (if
        (dex-if-nez (dex-iget-object l "Landroid/location/Location;" "extras" "Landroid/os/Bundle;"))
        (let
          ((%new-1 (dex-new-instance "Landroid/os/Bundle;")))
          (dex-invoke-direct %new-1 "Landroid/os/Bundle;" "<init>" "(Landroid/os/Bundle;)V"
            (dex-iget-object l "Landroid/location/Location;" "extras" "Landroid/os/Bundle;"))
          %new-1)
        0))))
(defjava "Landroid/location/Location;" "reset" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/location/Location;" "set" "(Landroid/location/Location;)V"
      (let
        ((%new-1 (dex-new-instance "Landroid/location/Location;")))
        (dex-invoke-direct %new-1 "Landroid/location/Location;" "<init>" "(Ljava/lang/String;)V" 0)
        %new-1))))
(defjava "Landroid/location/Location;" "has" "(I)Z" :ret :jboolean :args
  ((f :jint))
  :access (:private)
  (block method
    (return-from method
      (b2i (dex-if-nez (dex-and-int (dex-iget this "Landroid/location/Location;" "fields" "I") f))))))
(defjava "Landroid/location/Location;" "put" "(IZ)V" :ret :void :args
  ((f :jint) (on :jboolean))
  :access (:private)
  (block method
    (dex-iput this "Landroid/location/Location;" "fields" "I"
      (if
        (dex-if-nez on)
        (dex-or-int (dex-iget this "Landroid/location/Location;" "fields" "I") f)
        (dex-and-int (dex-iget this "Landroid/location/Location;" "fields" "I") (dex-not-int f))))))
(defjava "Landroid/location/Location;" "getProvider" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-object this "Landroid/location/Location;" "provider" "Ljava/lang/String;"))))
(defjava "Landroid/location/Location;" "setProvider" "(Ljava/lang/String;)V" :ret :void :args
  ((provider :jstring))
  :access (:public)
  (block method (dex-iput-object this "Landroid/location/Location;" "provider" "Ljava/lang/String;" provider)))
(defjava "Landroid/location/Location;" "getTime" "()J" :ret :jlong :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget-wide this "Landroid/location/Location;" "time" "J"))))
(defjava "Landroid/location/Location;" "setTime" "(J)V" :ret :void :args
  ((time :jlong))
  :access (:public)
  (block method (dex-iput-wide this "Landroid/location/Location;" "time" "J" time)))
(defjava "Landroid/location/Location;" "getElapsedRealtimeNanos" "()J" :ret :jlong :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-wide this "Landroid/location/Location;" "elapsedRealtimeNanos" "J"))))
(defjava "Landroid/location/Location;" "setElapsedRealtimeNanos" "(J)V" :ret :void :args
  ((nanos :jlong))
  :access (:public)
  (block method (dex-iput-wide this "Landroid/location/Location;" "elapsedRealtimeNanos" "J" nanos)))
(defjava "Landroid/location/Location;" "getElapsedRealtimeMillis" "()J" :ret :jlong :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-div-long
        (dex-iget-wide this "Landroid/location/Location;" "elapsedRealtimeNanos" "J")
        (dex-int-to-long 1000000)))))
(defjava "Landroid/location/Location;" "getLatitude" "()D" :ret :jdouble :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget-wide this "Landroid/location/Location;" "latitude" "D"))))
(defjava "Landroid/location/Location;" "setLatitude" "(D)V" :ret :void :args
  ((latitude :jdouble))
  :access (:public)
  (block method (dex-iput-wide this "Landroid/location/Location;" "latitude" "D" latitude)))
(defjava "Landroid/location/Location;" "getLongitude" "()D" :ret :jdouble :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget-wide this "Landroid/location/Location;" "longitude" "D"))))
(defjava "Landroid/location/Location;" "setLongitude" "(D)V" :ret :void :args
  ((longitude :jdouble))
  :access (:public)
  (block method (dex-iput-wide this "Landroid/location/Location;" "longitude" "D" longitude)))
(defjava "Landroid/location/Location;" "hasAltitude" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-direct this "Landroid/location/Location;" "has" "(I)Z"
        (dex-sget "Landroid/location/Location;" "HAS_ALTITUDE" "I")))))
(defjava "Landroid/location/Location;" "getAltitude" "()D" :ret :jdouble :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget-wide this "Landroid/location/Location;" "altitude" "D"))))
(defjava "Landroid/location/Location;" "setAltitude" "(D)V" :ret :void :args
  ((altitude :jdouble))
  :access (:public)
  (block method
    (dex-iput-wide this "Landroid/location/Location;" "altitude" "D" altitude)
    (dex-invoke-direct this "Landroid/location/Location;" "put" "(IZ)V"
      (dex-sget "Landroid/location/Location;" "HAS_ALTITUDE" "I")
      1)))
(defjava "Landroid/location/Location;" "removeAltitude" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (dex-iput-wide this "Landroid/location/Location;" "altitude" "D" (dex-int-to-double 0))
    (dex-invoke-direct this "Landroid/location/Location;" "put" "(IZ)V"
      (dex-sget "Landroid/location/Location;" "HAS_ALTITUDE" "I")
      0)))
(defjava "Landroid/location/Location;" "hasSpeed" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-direct this "Landroid/location/Location;" "has" "(I)Z"
        (dex-sget "Landroid/location/Location;" "HAS_SPEED" "I")))))
(defjava "Landroid/location/Location;" "getSpeed" "()F" :ret :jfloat :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/location/Location;" "speed" "F"))))
(defjava "Landroid/location/Location;" "setSpeed" "(F)V" :ret :void :args
  ((speed :jfloat))
  :access (:public)
  (block method
    (dex-iput this "Landroid/location/Location;" "speed" "F" speed)
    (dex-invoke-direct this "Landroid/location/Location;" "put" "(IZ)V"
      (dex-sget "Landroid/location/Location;" "HAS_SPEED" "I")
      1)))
(defjava "Landroid/location/Location;" "removeSpeed" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (dex-iput this "Landroid/location/Location;" "speed" "F" (dex-int-to-float 0))
    (dex-invoke-direct this "Landroid/location/Location;" "put" "(IZ)V"
      (dex-sget "Landroid/location/Location;" "HAS_SPEED" "I")
      0)))
(defjava "Landroid/location/Location;" "hasBearing" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-direct this "Landroid/location/Location;" "has" "(I)Z"
        (dex-sget "Landroid/location/Location;" "HAS_BEARING" "I")))))
(defjava "Landroid/location/Location;" "getBearing" "()F" :ret :jfloat :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/location/Location;" "bearing" "F"))))
(defjava "Landroid/location/Location;" "setBearing" "(F)V" :ret :void :args
  ((bearing :jfloat))
  :access (:public)
  (block method
    (let
      ((b (dex-rem-float bearing (dex-const-float #x43B40000))))
      (dex-iput this "Landroid/location/Location;" "bearing" "F"
        (if
          (dex-if-ltz (dex-cmpg-float b (dex-int-to-float 0)))
          (dex-add-float b (dex-const-float #x43B40000))
          b))
      (dex-invoke-direct this "Landroid/location/Location;" "put" "(IZ)V"
        (dex-sget "Landroid/location/Location;" "HAS_BEARING" "I")
        1))))
(defjava "Landroid/location/Location;" "removeBearing" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (dex-iput this "Landroid/location/Location;" "bearing" "F" (dex-int-to-float 0))
    (dex-invoke-direct this "Landroid/location/Location;" "put" "(IZ)V"
      (dex-sget "Landroid/location/Location;" "HAS_BEARING" "I")
      0)))
(defjava "Landroid/location/Location;" "hasAccuracy" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-direct this "Landroid/location/Location;" "has" "(I)Z"
        (dex-sget "Landroid/location/Location;" "HAS_ACCURACY" "I")))))
(defjava "Landroid/location/Location;" "getAccuracy" "()F" :ret :jfloat :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/location/Location;" "accuracy" "F"))))
(defjava "Landroid/location/Location;" "setAccuracy" "(F)V" :ret :void :args
  ((accuracy :jfloat))
  :access (:public)
  (block method
    (dex-iput this "Landroid/location/Location;" "accuracy" "F" accuracy)
    (dex-invoke-direct this "Landroid/location/Location;" "put" "(IZ)V"
      (dex-sget "Landroid/location/Location;" "HAS_ACCURACY" "I")
      1)))
(defjava "Landroid/location/Location;" "removeAccuracy" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (dex-iput this "Landroid/location/Location;" "accuracy" "F" (dex-int-to-float 0))
    (dex-invoke-direct this "Landroid/location/Location;" "put" "(IZ)V"
      (dex-sget "Landroid/location/Location;" "HAS_ACCURACY" "I")
      0)))
(defjava "Landroid/location/Location;" "hasVerticalAccuracy" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-direct this "Landroid/location/Location;" "has" "(I)Z"
        (dex-sget "Landroid/location/Location;" "HAS_VERTICAL_ACCURACY" "I")))))
(defjava "Landroid/location/Location;" "getVerticalAccuracyMeters" "()F" :ret :jfloat :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/location/Location;" "verticalAccuracy" "F"))))
(defjava "Landroid/location/Location;" "setVerticalAccuracyMeters" "(F)V" :ret :void :args
  ((meters :jfloat))
  :access (:public)
  (block method
    (dex-iput this "Landroid/location/Location;" "verticalAccuracy" "F" meters)
    (dex-invoke-direct this "Landroid/location/Location;" "put" "(IZ)V"
      (dex-sget "Landroid/location/Location;" "HAS_VERTICAL_ACCURACY" "I")
      1)))
(defjava "Landroid/location/Location;" "hasSpeedAccuracy" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-direct this "Landroid/location/Location;" "has" "(I)Z"
        (dex-sget "Landroid/location/Location;" "HAS_SPEED_ACCURACY" "I")))))
(defjava "Landroid/location/Location;" "getSpeedAccuracyMetersPerSecond" "()F" :ret :jfloat :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/location/Location;" "speedAccuracy" "F"))))
(defjava "Landroid/location/Location;" "setSpeedAccuracyMetersPerSecond" "(F)V" :ret :void :args
  ((value :jfloat))
  :access (:public)
  (block method
    (dex-iput this "Landroid/location/Location;" "speedAccuracy" "F" value)
    (dex-invoke-direct this "Landroid/location/Location;" "put" "(IZ)V"
      (dex-sget "Landroid/location/Location;" "HAS_SPEED_ACCURACY" "I")
      1)))
(defjava "Landroid/location/Location;" "hasBearingAccuracy" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-direct this "Landroid/location/Location;" "has" "(I)Z"
        (dex-sget "Landroid/location/Location;" "HAS_BEARING_ACCURACY" "I")))))
(defjava "Landroid/location/Location;" "getBearingAccuracyDegrees" "()F" :ret :jfloat :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/location/Location;" "bearingAccuracy" "F"))))
(defjava "Landroid/location/Location;" "setBearingAccuracyDegrees" "(F)V" :ret :void :args
  ((degrees :jfloat))
  :access (:public)
  (block method
    (dex-iput this "Landroid/location/Location;" "bearingAccuracy" "F" degrees)
    (dex-invoke-direct this "Landroid/location/Location;" "put" "(IZ)V"
      (dex-sget "Landroid/location/Location;" "HAS_BEARING_ACCURACY" "I")
      1)))
(defjava "Landroid/location/Location;" "isFromMockProvider" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-direct this "Landroid/location/Location;" "has" "(I)Z"
        (dex-sget "Landroid/location/Location;" "HAS_MOCK" "I")))))
(defjava "Landroid/location/Location;" "isMock" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-direct this "Landroid/location/Location;" "has" "(I)Z"
        (dex-sget "Landroid/location/Location;" "HAS_MOCK" "I")))))
(defjava "Landroid/location/Location;" "setMock" "(Z)V" :ret :void :args
  ((mock :jboolean))
  :access (:public)
  (block method
    (dex-invoke-direct this "Landroid/location/Location;" "put" "(IZ)V"
      (dex-sget "Landroid/location/Location;" "HAS_MOCK" "I")
      mock)))
(defjava "Landroid/location/Location;" "getExtras" "()Landroid/os/Bundle;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-object this "Landroid/location/Location;" "extras" "Landroid/os/Bundle;"))))
(defjava "Landroid/location/Location;" "setExtras" "(Landroid/os/Bundle;)V" :ret :void :args
  ((extras :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/location/Location;" "extras" "Landroid/os/Bundle;"
      (if
        (dex-if-nez extras)
        (let
          ((%new-1 (dex-new-instance "Landroid/os/Bundle;")))
          (dex-invoke-direct %new-1 "Landroid/os/Bundle;" "<init>" "(Landroid/os/Bundle;)V" extras)
          %new-1)
        0))))
(defjava "Landroid/location/Location;" "toString" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
        (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "Location["))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-iget-object this "Landroid/location/Location;" "provider" "Ljava/lang/String;"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string " "))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(D)Ljava/lang/StringBuilder;"
          (dex-iget-wide this "Landroid/location/Location;" "latitude" "D"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string ","))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(D)Ljava/lang/StringBuilder;"
          (dex-iget-wide this "Landroid/location/Location;" "longitude" "D"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (if
            (dex-if-nez (dex-invoke-virtual this "Landroid/location/Location;" "hasAccuracy" "()Z"))
            (let
              ((%builder-2 (dex-new-instance "Ljava/lang/StringBuilder;")))
              (dex-invoke-direct %builder-2 "Ljava/lang/StringBuilder;" "<init>" "()V")
              (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string " hAcc="))
              (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "append"
                "(F)Ljava/lang/StringBuilder;"
                (dex-iget this "Landroid/location/Location;" "accuracy" "F"))
              (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;"))
            (dex-const-string "")))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "]"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))))
(defjava "Landroid/location/Location;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/location/Location;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret :void :args
  ((dest :jobject) (flags :jint))
  :access (:public)
  (block method
    (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeString" "(Ljava/lang/String;)V"
      (dex-iget-object this "Landroid/location/Location;" "provider" "Ljava/lang/String;"))
    (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeInt" "(I)V"
      (dex-iget this "Landroid/location/Location;" "fields" "I"))
    (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeLong" "(J)V"
      (dex-iget-wide this "Landroid/location/Location;" "time" "J"))
    (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeLong" "(J)V"
      (dex-iget-wide this "Landroid/location/Location;" "elapsedRealtimeNanos" "J"))
    (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeDouble" "(D)V"
      (dex-iget-wide this "Landroid/location/Location;" "latitude" "D"))
    (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeDouble" "(D)V"
      (dex-iget-wide this "Landroid/location/Location;" "longitude" "D"))
    (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeDouble" "(D)V"
      (dex-iget-wide this "Landroid/location/Location;" "altitude" "D"))
    (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeFloat" "(F)V"
      (dex-iget this "Landroid/location/Location;" "speed" "F"))
    (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeFloat" "(F)V"
      (dex-iget this "Landroid/location/Location;" "bearing" "F"))
    (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeFloat" "(F)V"
      (dex-iget this "Landroid/location/Location;" "accuracy" "F"))
    (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeFloat" "(F)V"
      (dex-iget this "Landroid/location/Location;" "verticalAccuracy" "F"))
    (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeFloat" "(F)V"
      (dex-iget this "Landroid/location/Location;" "speedAccuracy" "F"))
    (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeFloat" "(F)V"
      (dex-iget this "Landroid/location/Location;" "bearingAccuracy" "F"))
    (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeBundle" "(Landroid/os/Bundle;)V"
      (dex-iget-object this "Landroid/location/Location;" "extras" "Landroid/os/Bundle;"))))
(defjava "Landroid/location/Location;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/location/Location;" "CREATOR" "Landroid/os/Parcelable$Creator;"
      (let
        ((%new-1 (dex-new-instance "Landroid/location/Location$1;")))
        (dex-invoke-direct %new-1 "Landroid/location/Location$1;" "<init>" "()V")
        %new-1))))
(defjava-class "Landroid/location/Location$1;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable$Creator;")
  :source "android/location/Location.java")
(defjava "Landroid/location/Location$1;" "<init>" "()V" :ret :void :args
  ()
  :access (:constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/location/Location$1;" "createFromParcel" "(Landroid/os/Parcel;)Landroid/location/Location;"
  :ret :jobject
  :args ((in :jobject))
  :access (:public)
  (block method
    (let
      ((l (let ((%new-1 (dex-new-instance "Landroid/location/Location;"))) (dex-invoke-direct %new-1 "Landroid/location/Location;" "<init>" "(Ljava/lang/String;)V" (dex-invoke-virtual in "Landroid/os/Parcel;" "readString" "()Ljava/lang/String;")) %new-1)))
      (dex-iput l "Landroid/location/Location;" "fields" "I"
        (dex-invoke-virtual in "Landroid/os/Parcel;" "readInt" "()I"))
      (dex-iput-wide l "Landroid/location/Location;" "time" "J"
        (dex-invoke-virtual in "Landroid/os/Parcel;" "readLong" "()J"))
      (dex-iput-wide l "Landroid/location/Location;" "elapsedRealtimeNanos" "J"
        (dex-invoke-virtual in "Landroid/os/Parcel;" "readLong" "()J"))
      (dex-iput-wide l "Landroid/location/Location;" "latitude" "D"
        (dex-invoke-virtual in "Landroid/os/Parcel;" "readDouble" "()D"))
      (dex-iput-wide l "Landroid/location/Location;" "longitude" "D"
        (dex-invoke-virtual in "Landroid/os/Parcel;" "readDouble" "()D"))
      (dex-iput-wide l "Landroid/location/Location;" "altitude" "D"
        (dex-invoke-virtual in "Landroid/os/Parcel;" "readDouble" "()D"))
      (dex-iput l "Landroid/location/Location;" "speed" "F"
        (dex-invoke-virtual in "Landroid/os/Parcel;" "readFloat" "()F"))
      (dex-iput l "Landroid/location/Location;" "bearing" "F"
        (dex-invoke-virtual in "Landroid/os/Parcel;" "readFloat" "()F"))
      (dex-iput l "Landroid/location/Location;" "accuracy" "F"
        (dex-invoke-virtual in "Landroid/os/Parcel;" "readFloat" "()F"))
      (dex-iput l "Landroid/location/Location;" "verticalAccuracy" "F"
        (dex-invoke-virtual in "Landroid/os/Parcel;" "readFloat" "()F"))
      (dex-iput l "Landroid/location/Location;" "speedAccuracy" "F"
        (dex-invoke-virtual in "Landroid/os/Parcel;" "readFloat" "()F"))
      (dex-iput l "Landroid/location/Location;" "bearingAccuracy" "F"
        (dex-invoke-virtual in "Landroid/os/Parcel;" "readFloat" "()F"))
      (dex-iput-object l "Landroid/location/Location;" "extras" "Landroid/os/Bundle;"
        (dex-invoke-virtual in "Landroid/os/Parcel;" "readBundle" "()Landroid/os/Bundle;"))
      (return-from method l))))
(defjava "Landroid/location/Location$1;" "newArray" "(I)[Landroid/location/Location;" :ret :jarray :args
  ((size :jint))
  :access (:public)
  (block method (return-from method (dex-new-array "[Landroid/location/Location;" size))))
(defjava-class "Landroid/location/LocationListener;" :super "Ljava/lang/Object;" :access
  (:public :abstract :interface)
  :source "android/location/LocationListener.java")
(defjava "Landroid/location/LocationListener;" "onLocationChanged" "(Landroid/location/Location;)V" :ret :void
  :args ((location :jobject))
  :access (:public :abstract))
(defjava "Landroid/location/LocationListener;" "onLocationChanged" "(Ljava/util/List;)V" :ret :void :args
  ((locations :jobject))
  :access (:public)
  (block method
    (let
      ((%iterator-3 (dex-invoke-interface locations "Ljava/util/List;" "iterator" "()Ljava/util/Iterator;"))
        (l 0))
      (block break-1
        (loop
          (unless
            (dex-if-nez (dex-invoke-interface %iterator-3 "Ljava/util/Iterator;" "hasNext" "()Z"))
            (return-from break-1))
          (setq l (dex-invoke-interface %iterator-3 "Ljava/util/Iterator;" "next" "()Ljava/lang/Object;"))
          (block continue-2
            (dex-invoke-interface this "Landroid/location/LocationListener;" "onLocationChanged"
              "(Landroid/location/Location;)V"
              l)))))))
(defjava "Landroid/location/LocationListener;" "onFlushComplete" "(I)V" :ret :void :args
  ((request-code :jint))
  :access (:public)
  (block method))
(defjava "Landroid/location/LocationListener;" "onStatusChanged" "(Ljava/lang/String;ILandroid/os/Bundle;)V"
  :ret :void
  :args ((provider :jstring) (status :jint) (extras :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/location/LocationListener;" "onProviderEnabled" "(Ljava/lang/String;)V" :ret :void :args
  ((provider :jstring))
  :access (:public)
  (block method))
(defjava "Landroid/location/LocationListener;" "onProviderDisabled" "(Ljava/lang/String;)V" :ret :void :args
  ((provider :jstring))
  :access (:public)
  (block method))
(defjava-class "Landroid/location/LocationManager;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/location/LocationManager.java")
(defjava-field "Landroid/location/LocationManager;" "GPS_PROVIDER" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "gps"))
(defjava-field "Landroid/location/LocationManager;" "NETWORK_PROVIDER" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "network"))
(defjava-field "Landroid/location/LocationManager;" "PASSIVE_PROVIDER" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "passive"))
(defjava-field "Landroid/location/LocationManager;" "FUSED_PROVIDER" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "fused"))
(defjava-field "Landroid/location/LocationManager;" "KEY_LOCATION_CHANGED" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "location"))
(defjava-field "Landroid/location/LocationManager;" "KEY_PROVIDER_ENABLED" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "providerEnabled"))
(defjava-field "Landroid/location/LocationManager;" "KEY_STATUS_CHANGED" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "status"))
(defjava-field "Landroid/location/LocationManager;" "KEY_FLUSH_COMPLETE" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "flushComplete"))
(defjava-field "Landroid/location/LocationManager;" "KEY_LOCATIONS" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "locations"))
(defjava-field "Landroid/location/LocationManager;" "MODE_CHANGED_ACTION" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "android.location.MODE_CHANGED"))
(defjava-field "Landroid/location/LocationManager;" "PROVIDERS_CHANGED_ACTION" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.location.PROVIDERS_CHANGED"))
(defjava-field "Landroid/location/LocationManager;" "EXTRA_PROVIDER_NAME" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "android.location.extra.PROVIDER_NAME"))
(defjava-field "Landroid/location/LocationManager;" "EXTRA_PROVIDER_ENABLED" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.location.extra.PROVIDER_ENABLED"))
(defjava-field "Landroid/location/LocationManager;" "EXTRA_LOCATION_ENABLED" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.location.extra.LOCATION_ENABLED"))
(defjava-field "Landroid/location/LocationManager;" "PROVIDERS" "Ljava/util/List;" :type :jobject :access
  (:private :static :final))
(defjava "Landroid/location/LocationManager;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/location/LocationManager;" "getAllProviders" "()Ljava/util/List;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "(Ljava/util/Collection;)V"
          (dex-sget-object "Landroid/location/LocationManager;" "PROVIDERS" "Ljava/util/List;"))
        %new-1))))
(defjava "Landroid/location/LocationManager;" "getProviders" "(Z)Ljava/util/List;" :ret :jobject :args
  ((enabled-only :jboolean))
  :access (:public)
  (block method
    (return-from method
      (if
        (dex-if-nez enabled-only)
        (let
          ((%new-1 (dex-new-instance "Ljava/util/ArrayList;")))
          (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "()V")
          %new-1)
        (dex-invoke-virtual this "Landroid/location/LocationManager;" "getAllProviders" "()Ljava/util/List;")))))
(defjava "Landroid/location/LocationManager;" "hasProvider" "(Ljava/lang/String;)Z" :ret :jboolean :args
  ((provider :jstring))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-interface
        (dex-sget-object "Landroid/location/LocationManager;" "PROVIDERS" "Ljava/util/List;")
        "Ljava/util/List;"
        "contains"
        "(Ljava/lang/Object;)Z"
        provider))))
(defjava "Landroid/location/LocationManager;" "getProvider"
  "(Ljava/lang/String;)Landroid/location/LocationProvider;"
  :ret :jobject
  :args ((name :jstring))
  :access (:public)
  (block method
    (when
      (dex-if-eqz name)
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "invalid null provider"))
          %new-1)))
    (return-from method
      (if
        (dex-if-nez
          (dex-invoke-virtual this "Landroid/location/LocationManager;" "hasProvider" "(Ljava/lang/String;)Z"
            name))
        (let
          ((%new-2 (dex-new-instance "Landroid/location/LocationProvider;")))
          (dex-invoke-direct %new-2 "Landroid/location/LocationProvider;" "<init>" "(Ljava/lang/String;)V" name)
          %new-2)
        0))))
(defjava "Landroid/location/LocationManager;" "isLocationEnabled" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/location/LocationManager;" "isProviderEnabled" "(Ljava/lang/String;)Z" :ret :jboolean :args
  ((provider :jstring))
  :access (:public)
  (block method
    (when
      (dex-if-eqz provider)
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "invalid null provider"))
          %new-1)))
    (return-from method 0)))
(defjava "Landroid/location/LocationManager;" "getLastKnownLocation"
  "(Ljava/lang/String;)Landroid/location/Location;"
  :ret :jobject
  :args ((provider :jstring))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/location/LocationManager;" "getCurrentLocation"
  "(Ljava/lang/String;Landroid/os/CancellationSignal;Ljava/util/concurrent/Executor;Ljava/util/function/Consumer;)V"
  :ret :void
  :args ((provider :jstring) (cancellation-signal :jobject) (executor :jobject) (consumer :jobject))
  :access (:public)
  (block method
    (dex-invoke-interface executor "Ljava/util/concurrent/Executor;" "execute" "(Ljava/lang/Runnable;)V"
      (dex-invoke-custom "Ljava/lang/Runnable;" "run" "()V"
        (:invoke-static "Landroid/location/LocationManager;" "lambda$getCurrentLocation$0"
          "(Ljava/util/function/Consumer;)V")
        consumer))))
(defjava "Landroid/location/LocationManager;" "requestLocationUpdates"
  "(Ljava/lang/String;JFLandroid/location/LocationListener;Landroid/os/Looper;)V"
  :ret :void
  :args ((provider :jstring)
          (min-time-ms :jlong)
          (min-distance-m :jfloat)
          (listener :jobject)
          (looper :jobject))
  :access (:public)
  (block method
    (when
      (dex-if-eqz provider)
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "invalid null provider"))
          %new-1)))
    (when
      (dex-if-eqz listener)
      (dex-throw
        (let
          ((%new-2 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-2 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "invalid null listener"))
          %new-2)))
    (dex-invoke-virtual
      (let
        ((%new-3 (dex-new-instance "Landroid/os/Handler;")))
        (dex-invoke-direct %new-3 "Landroid/os/Handler;" "<init>" "(Landroid/os/Looper;)V"
          (if
            (dex-if-nez looper)
            looper
            (if
              (dex-if-nez (dex-invoke-static "Landroid/os/Looper;" "myLooper" "()Landroid/os/Looper;"))
              (dex-invoke-static "Landroid/os/Looper;" "myLooper" "()Landroid/os/Looper;")
              (dex-invoke-static "Landroid/os/Looper;" "getMainLooper" "()Landroid/os/Looper;"))))
        %new-3)
      "Landroid/os/Handler;"
      "post"
      "(Ljava/lang/Runnable;)Z"
      (dex-invoke-custom "Ljava/lang/Runnable;" "run" "()V"
        (:invoke-static "Landroid/location/LocationManager;" "lambda$requestLocationUpdates$1"
          "(Landroid/location/LocationListener;Ljava/lang/String;)V")
        listener
        provider))))
(defjava "Landroid/location/LocationManager;" "requestLocationUpdates"
  "(Ljava/lang/String;JFLandroid/location/LocationListener;)V"
  :ret :void
  :args ((provider :jstring) (min-time-ms :jlong) (min-distance-m :jfloat) (listener :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/location/LocationManager;" "requestLocationUpdates"
      "(Ljava/lang/String;JFLandroid/location/LocationListener;Landroid/os/Looper;)V"
      provider
      min-time-ms
      min-distance-m
      listener
      0)))
(defjava "Landroid/location/LocationManager;" "requestLocationUpdates"
  "(Ljava/lang/String;JFLjava/util/concurrent/Executor;Landroid/location/LocationListener;)V"
  :ret :void
  :args ((provider :jstring)
          (min-time-ms :jlong)
          (min-distance-m :jfloat)
          (executor :jobject)
          (listener :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/location/LocationManager;" "requestLocationUpdates"
      "(Ljava/lang/String;Landroid/location/LocationRequest;Ljava/util/concurrent/Executor;Landroid/location/LocationListener;)V"
      provider
      (dex-invoke-virtual
        (dex-invoke-virtual
          (let
            ((%new-1 (dex-new-instance "Landroid/location/LocationRequest$Builder;")))
            (dex-invoke-direct %new-1 "Landroid/location/LocationRequest$Builder;" "<init>" "(J)V" min-time-ms)
            %new-1)
          "Landroid/location/LocationRequest$Builder;"
          "setMinUpdateDistanceMeters"
          "(F)Landroid/location/LocationRequest$Builder;"
          min-distance-m)
        "Landroid/location/LocationRequest$Builder;"
        "build"
        "()Landroid/location/LocationRequest;")
      executor
      listener)))
(defjava "Landroid/location/LocationManager;" "requestLocationUpdates"
  "(Ljava/lang/String;Landroid/location/LocationRequest;Ljava/util/concurrent/Executor;Landroid/location/LocationListener;)V"
  :ret :void
  :args ((provider :jstring) (location-request :jobject) (executor :jobject) (listener :jobject))
  :access (:public)
  (block method
    (when
      (dex-if-eqz provider)
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "invalid null provider"))
          %new-1)))
    (when
      (dex-if-eqz listener)
      (dex-throw
        (let
          ((%new-2 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-2 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "invalid null listener"))
          %new-2)))
    (dex-invoke-interface executor "Ljava/util/concurrent/Executor;" "execute" "(Ljava/lang/Runnable;)V"
      (dex-invoke-custom "Ljava/lang/Runnable;" "run" "()V"
        (:invoke-static "Landroid/location/LocationManager;" "lambda$requestLocationUpdates$2"
          "(Landroid/location/LocationListener;Ljava/lang/String;)V")
        listener
        provider))))
(defjava "Landroid/location/LocationManager;" "removeUpdates" "(Landroid/location/LocationListener;)V" :ret
  :void :args
  ((listener :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/location/LocationManager;" "getGnssHardwareModelName" "()Ljava/lang/String;" :ret :jstring
  :args ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/location/LocationManager;" "getGnssYearOfHardware" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/location/LocationManager;" "registerGnssStatusCallback"
  "(Landroid/location/GnssStatus$Callback;Landroid/os/Handler;)Z"
  :ret :jboolean
  :args ((callback :jobject) (handler :jobject))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/location/LocationManager;" "registerGnssStatusCallback"
  "(Ljava/util/concurrent/Executor;Landroid/location/GnssStatus$Callback;)Z"
  :ret :jboolean
  :args ((executor :jobject) (callback :jobject))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/location/LocationManager;" "unregisterGnssStatusCallback"
  "(Landroid/location/GnssStatus$Callback;)V"
  :ret :void
  :args ((callback :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/location/LocationManager;" "registerGnssMeasurementsCallback"
  "(Landroid/location/GnssMeasurementsEvent$Callback;Landroid/os/Handler;)Z"
  :ret :jboolean
  :args ((callback :jobject) (handler :jobject))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/location/LocationManager;" "registerGnssMeasurementsCallback"
  "(Ljava/util/concurrent/Executor;Landroid/location/GnssMeasurementsEvent$Callback;)Z"
  :ret :jboolean
  :args ((executor :jobject) (callback :jobject))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/location/LocationManager;" "unregisterGnssMeasurementsCallback"
  "(Landroid/location/GnssMeasurementsEvent$Callback;)V"
  :ret :void
  :args ((callback :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/location/LocationManager;" "addGpsStatusListener" "(Landroid/location/GpsStatus$Listener;)Z"
  :ret :jboolean
  :args ((listener :jobject))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/location/LocationManager;" "removeGpsStatusListener"
  "(Landroid/location/GpsStatus$Listener;)V"
  :ret :void
  :args ((listener :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/location/LocationManager;" "getGpsStatus"
  "(Landroid/location/GpsStatus;)Landroid/location/GpsStatus;"
  :ret :jobject
  :args ((status :jobject))
  :access (:public)
  (block method
    (return-from method
      (if
        (dex-if-nez status)
        status
        (let
          ((%new-1 (dex-new-instance "Landroid/location/GpsStatus;")))
          (dex-invoke-direct %new-1 "Landroid/location/GpsStatus;" "<init>" "()V")
          %new-1)))))
(defjava "Landroid/location/LocationManager;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/location/LocationManager;" "PROVIDERS" "Ljava/util/List;"
      (dex-invoke-static "Ljava/util/List;" "of"
        "(Ljava/lang/Object;Ljava/lang/Object;Ljava/lang/Object;Ljava/lang/Object;)Ljava/util/List;"
        (dex-sget-object "Landroid/location/LocationManager;" "PASSIVE_PROVIDER" "Ljava/lang/String;")
        (dex-sget-object "Landroid/location/LocationManager;" "GPS_PROVIDER" "Ljava/lang/String;")
        (dex-sget-object "Landroid/location/LocationManager;" "NETWORK_PROVIDER" "Ljava/lang/String;")
        (dex-sget-object "Landroid/location/LocationManager;" "FUSED_PROVIDER" "Ljava/lang/String;")))))
(defjava "Landroid/location/LocationManager;" "lambda$getCurrentLocation$0" "(Ljava/util/function/Consumer;)V"
  :ret :void
  :args ((consumer :jobject))
  :access (:private :static :synthetic)
  (block method
    (dex-invoke-interface consumer "Ljava/util/function/Consumer;" "accept" "(Ljava/lang/Object;)V" 0)))
(defjava "Landroid/location/LocationManager;" "lambda$requestLocationUpdates$1"
  "(Landroid/location/LocationListener;Ljava/lang/String;)V"
  :ret :void
  :args ((listener :jobject) (provider :jstring))
  :access (:private :static :synthetic)
  (block method
    (dex-invoke-interface listener "Landroid/location/LocationListener;" "onProviderDisabled"
      "(Ljava/lang/String;)V"
      provider)))
(defjava "Landroid/location/LocationManager;" "lambda$requestLocationUpdates$2"
  "(Landroid/location/LocationListener;Ljava/lang/String;)V"
  :ret :void
  :args ((listener :jobject) (provider :jstring))
  :access (:private :static :synthetic)
  (block method
    (dex-invoke-interface listener "Landroid/location/LocationListener;" "onProviderDisabled"
      "(Ljava/lang/String;)V"
      provider)))
(defjava-class "Landroid/location/LocationProvider;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/location/LocationProvider.java")
(defjava-field "Landroid/location/LocationProvider;" "OUT_OF_SERVICE" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/location/LocationProvider;" "TEMPORARILY_UNAVAILABLE" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/location/LocationProvider;" "AVAILABLE" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/location/LocationProvider;" "name" "Ljava/lang/String;" :type :jstring :access
  (:private :final))
(defjava "Landroid/location/LocationProvider;" "<init>" "(Ljava/lang/String;)V" :ret :void :args
  ((name :jstring))
  :access (:constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/location/LocationProvider;" "name" "Ljava/lang/String;" name)))
(defjava "Landroid/location/LocationProvider;" "getName" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/location/LocationProvider;" "name" "Ljava/lang/String;"))))
(defjava "Landroid/location/LocationProvider;" "requiresNetwork" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/location/LocationProvider;" "name" "Ljava/lang/String;")
        "Ljava/lang/String;"
        "equals"
        "(Ljava/lang/Object;)Z"
        (dex-sget-object "Landroid/location/LocationManager;" "NETWORK_PROVIDER" "Ljava/lang/String;")))))
(defjava "Landroid/location/LocationProvider;" "requiresSatellite" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/location/LocationProvider;" "name" "Ljava/lang/String;")
        "Ljava/lang/String;"
        "equals"
        "(Ljava/lang/Object;)Z"
        (dex-sget-object "Landroid/location/LocationManager;" "GPS_PROVIDER" "Ljava/lang/String;")))))
(defjava "Landroid/location/LocationProvider;" "requiresCell" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/location/LocationProvider;" "name" "Ljava/lang/String;")
        "Ljava/lang/String;"
        "equals"
        "(Ljava/lang/Object;)Z"
        (dex-sget-object "Landroid/location/LocationManager;" "NETWORK_PROVIDER" "Ljava/lang/String;")))))
(defjava "Landroid/location/LocationProvider;" "hasMonetaryCost" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/location/LocationProvider;" "supportsAltitude" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/location/LocationProvider;" "name" "Ljava/lang/String;")
        "Ljava/lang/String;"
        "equals"
        "(Ljava/lang/Object;)Z"
        (dex-sget-object "Landroid/location/LocationManager;" "GPS_PROVIDER" "Ljava/lang/String;")))))
(defjava "Landroid/location/LocationProvider;" "supportsSpeed" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/location/LocationProvider;" "name" "Ljava/lang/String;")
        "Ljava/lang/String;"
        "equals"
        "(Ljava/lang/Object;)Z"
        (dex-sget-object "Landroid/location/LocationManager;" "GPS_PROVIDER" "Ljava/lang/String;")))))
(defjava "Landroid/location/LocationProvider;" "supportsBearing" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/location/LocationProvider;" "name" "Ljava/lang/String;")
        "Ljava/lang/String;"
        "equals"
        "(Ljava/lang/Object;)Z"
        (dex-sget-object "Landroid/location/LocationManager;" "GPS_PROVIDER" "Ljava/lang/String;")))))
(defjava "Landroid/location/LocationProvider;" "getPowerRequirement" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 1)))
(defjava "Landroid/location/LocationProvider;" "getAccuracy" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (if
        (dex-if-nez
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/location/LocationProvider;" "name" "Ljava/lang/String;")
            "Ljava/lang/String;"
            "equals"
            "(Ljava/lang/Object;)Z"
            (dex-sget-object "Landroid/location/LocationManager;" "GPS_PROVIDER" "Ljava/lang/String;")))
        1
        2))))
(defjava-class "Landroid/location/LocationRequest;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable;")
  :access (:public :final)
  :source "android/location/LocationRequest.java")
(defjava-field "Landroid/location/LocationRequest;" "PASSIVE_INTERVAL" "J" :type :jlong :access
  (:public :static :final)
  :value 9223372036854775807)
(defjava-field "Landroid/location/LocationRequest;" "QUALITY_HIGH_ACCURACY" "I" :type :jint :access
  (:public :static :final)
  :value 100)
(defjava-field "Landroid/location/LocationRequest;" "QUALITY_BALANCED_POWER_ACCURACY" "I" :type :jint :access
  (:public :static :final)
  :value 102)
(defjava-field "Landroid/location/LocationRequest;" "QUALITY_LOW_POWER" "I" :type :jint :access
  (:public :static :final)
  :value 104)
(defjava-field "Landroid/location/LocationRequest;" "interval" "J" :type :jlong :access (:private :final))
(defjava-field "Landroid/location/LocationRequest;" "minUpdateInterval" "J" :type :jlong :access
  (:private :final))
(defjava-field "Landroid/location/LocationRequest;" "duration" "J" :type :jlong :access (:private :final))
(defjava-field "Landroid/location/LocationRequest;" "maxUpdateDelay" "J" :type :jlong :access
  (:private :final))
(defjava-field "Landroid/location/LocationRequest;" "quality" "I" :type :jint :access (:private :final))
(defjava-field "Landroid/location/LocationRequest;" "maxUpdates" "I" :type :jint :access (:private :final))
(defjava-field "Landroid/location/LocationRequest;" "minUpdateDistance" "F" :type :jfloat :access
  (:private :final))
(defjava-field "Landroid/location/LocationRequest;" "CREATOR" "Landroid/os/Parcelable$Creator;" :type :jobject
  :access (:public :static :final))
(defjava "Landroid/location/LocationRequest;" "<init>" "(JIJIJFJ)V" :ret :void :args
  ((interval :jlong)
    (quality :jint)
    (duration :jlong)
    (max-updates :jint)
    (min-update-interval :jlong)
    (min-update-distance :jfloat)
    (max-update-delay :jlong))
  :access (:private :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-wide this "Landroid/location/LocationRequest;" "interval" "J" interval)
    (dex-iput this "Landroid/location/LocationRequest;" "quality" "I" quality)
    (dex-iput-wide this "Landroid/location/LocationRequest;" "duration" "J" duration)
    (dex-iput this "Landroid/location/LocationRequest;" "maxUpdates" "I" max-updates)
    (dex-iput-wide this "Landroid/location/LocationRequest;" "minUpdateInterval" "J" min-update-interval)
    (dex-iput this "Landroid/location/LocationRequest;" "minUpdateDistance" "F" min-update-distance)
    (dex-iput-wide this "Landroid/location/LocationRequest;" "maxUpdateDelay" "J" max-update-delay)))
(defjava "Landroid/location/LocationRequest;" "getIntervalMillis" "()J" :ret :jlong :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget-wide this "Landroid/location/LocationRequest;" "interval" "J"))))
(defjava "Landroid/location/LocationRequest;" "getQuality" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/location/LocationRequest;" "quality" "I"))))
(defjava "Landroid/location/LocationRequest;" "getDurationMillis" "()J" :ret :jlong :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget-wide this "Landroid/location/LocationRequest;" "duration" "J"))))
(defjava "Landroid/location/LocationRequest;" "getMaxUpdates" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/location/LocationRequest;" "maxUpdates" "I"))))
(defjava "Landroid/location/LocationRequest;" "getMinUpdateIntervalMillis" "()J" :ret :jlong :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-wide this "Landroid/location/LocationRequest;" "minUpdateInterval" "J"))))
(defjava "Landroid/location/LocationRequest;" "getMinUpdateDistanceMeters" "()F" :ret :jfloat :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget this "Landroid/location/LocationRequest;" "minUpdateDistance" "F"))))
(defjava "Landroid/location/LocationRequest;" "getMaxUpdateDelayMillis" "()J" :ret :jlong :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-wide this "Landroid/location/LocationRequest;" "maxUpdateDelay" "J"))))
(defjava "Landroid/location/LocationRequest;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/location/LocationRequest;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret :void :args
  ((dest :jobject) (flags :jint))
  :access (:public)
  (block method (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeValue" "(Ljava/lang/Object;)V" this)))
(defjava "Landroid/location/LocationRequest;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/location/LocationRequest;" "CREATOR" "Landroid/os/Parcelable$Creator;"
      (let
        ((%new-1 (dex-new-instance "Landroid/location/LocationRequest$1;")))
        (dex-invoke-direct %new-1 "Landroid/location/LocationRequest$1;" "<init>" "()V")
        %new-1))))
(defjava-class "Landroid/location/LocationRequest$1;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable$Creator;")
  :source "android/location/LocationRequest.java")
(defjava "Landroid/location/LocationRequest$1;" "<init>" "()V" :ret :void :args
  ()
  :access (:constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/location/LocationRequest$1;" "createFromParcel"
  "(Landroid/os/Parcel;)Landroid/location/LocationRequest;"
  :ret :jobject
  :args ((in :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "Landroid/location/LocationRequest;"
        (dex-invoke-virtual in "Landroid/os/Parcel;" "readValue" "(Ljava/lang/ClassLoader;)Ljava/lang/Object;"
          0)))))
(defjava "Landroid/location/LocationRequest$1;" "newArray" "(I)[Landroid/location/LocationRequest;" :ret
  :jarray :args
  ((size :jint))
  :access (:public)
  (block method (return-from method (dex-new-array "[Landroid/location/LocationRequest;" size))))
(defjava-class "Landroid/location/LocationRequest$Builder;" :super "Ljava/lang/Object;" :access
  (:public :static :final)
  :source "android/location/LocationRequest.java"
  :outer "Landroid/location/LocationRequest;")
(defjava-field "Landroid/location/LocationRequest$Builder;" "IMPLICIT_MIN_UPDATE_INTERVAL" "J" :type :jlong
  :access (:private :static :final)
  :value -1)
(defjava-field "Landroid/location/LocationRequest$Builder;" "interval" "J" :type :jlong :access (:private))
(defjava-field "Landroid/location/LocationRequest$Builder;" "quality" "I" :type :jint :access (:private))
(defjava-field "Landroid/location/LocationRequest$Builder;" "duration" "J" :type :jlong :access (:private))
(defjava-field "Landroid/location/LocationRequest$Builder;" "maxUpdates" "I" :type :jint :access (:private))
(defjava-field "Landroid/location/LocationRequest$Builder;" "minUpdateInterval" "J" :type :jlong :access
  (:private))
(defjava-field "Landroid/location/LocationRequest$Builder;" "minUpdateDistance" "F" :type :jfloat :access
  (:private))
(defjava-field "Landroid/location/LocationRequest$Builder;" "maxUpdateDelay" "J" :type :jlong :access
  (:private))
(defjava "Landroid/location/LocationRequest$Builder;" "<init>" "(J)V" :ret :void :args
  ((interval-millis :jlong))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput this "Landroid/location/LocationRequest$Builder;" "quality" "I"
      (dex-sget "Landroid/location/LocationRequest;" "QUALITY_BALANCED_POWER_ACCURACY" "I"))
    (dex-iput-wide this "Landroid/location/LocationRequest$Builder;" "duration" "J"
      (dex-sget-wide "Ljava/lang/Long;" "MAX_VALUE" "J"))
    (dex-iput this "Landroid/location/LocationRequest$Builder;" "maxUpdates" "I"
      (dex-sget "Ljava/lang/Integer;" "MAX_VALUE" "I"))
    (dex-iput-wide this "Landroid/location/LocationRequest$Builder;" "minUpdateInterval" "J"
      (dex-sget-wide "Landroid/location/LocationRequest$Builder;" "IMPLICIT_MIN_UPDATE_INTERVAL" "J"))
    (dex-invoke-virtual this "Landroid/location/LocationRequest$Builder;" "setIntervalMillis"
      "(J)Landroid/location/LocationRequest$Builder;"
      interval-millis)))
(defjava "Landroid/location/LocationRequest$Builder;" "<init>" "(Landroid/location/LocationRequest;)V" :ret
  :void :args
  ((r :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput this "Landroid/location/LocationRequest$Builder;" "quality" "I"
      (dex-sget "Landroid/location/LocationRequest;" "QUALITY_BALANCED_POWER_ACCURACY" "I"))
    (dex-iput-wide this "Landroid/location/LocationRequest$Builder;" "duration" "J"
      (dex-sget-wide "Ljava/lang/Long;" "MAX_VALUE" "J"))
    (dex-iput this "Landroid/location/LocationRequest$Builder;" "maxUpdates" "I"
      (dex-sget "Ljava/lang/Integer;" "MAX_VALUE" "I"))
    (dex-iput-wide this "Landroid/location/LocationRequest$Builder;" "minUpdateInterval" "J"
      (dex-sget-wide "Landroid/location/LocationRequest$Builder;" "IMPLICIT_MIN_UPDATE_INTERVAL" "J"))
    (dex-iput-wide this "Landroid/location/LocationRequest$Builder;" "interval" "J"
      (dex-iget-wide r "Landroid/location/LocationRequest;" "interval" "J"))
    (dex-iput this "Landroid/location/LocationRequest$Builder;" "quality" "I"
      (dex-iget r "Landroid/location/LocationRequest;" "quality" "I"))
    (dex-iput-wide this "Landroid/location/LocationRequest$Builder;" "duration" "J"
      (dex-iget-wide r "Landroid/location/LocationRequest;" "duration" "J"))
    (dex-iput this "Landroid/location/LocationRequest$Builder;" "maxUpdates" "I"
      (dex-iget r "Landroid/location/LocationRequest;" "maxUpdates" "I"))
    (dex-iput-wide this "Landroid/location/LocationRequest$Builder;" "minUpdateInterval" "J"
      (dex-iget-wide r "Landroid/location/LocationRequest;" "minUpdateInterval" "J"))
    (dex-iput this "Landroid/location/LocationRequest$Builder;" "minUpdateDistance" "F"
      (dex-iget r "Landroid/location/LocationRequest;" "minUpdateDistance" "F"))
    (dex-iput-wide this "Landroid/location/LocationRequest$Builder;" "maxUpdateDelay" "J"
      (dex-iget-wide r "Landroid/location/LocationRequest;" "maxUpdateDelay" "J"))))
(defjava "Landroid/location/LocationRequest$Builder;" "positive" "(JLjava/lang/String;)J" :ret :jlong :args
  ((v :jlong) (what :jstring))
  :access (:private :static)
  (block method
    (when
      (dex-if-ltz (dex-cmp-long v (dex-int-to-long 0)))
      (dex-throw
        (let
          ((%new-2 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-2 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (let
              ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
              (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                what)
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string " must be greater than or equal to 0"))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
          %new-2)))
    (return-from method v)))
(defjava "Landroid/location/LocationRequest$Builder;" "setIntervalMillis"
  "(J)Landroid/location/LocationRequest$Builder;"
  :ret :jobject
  :args ((interval-millis :jlong))
  :access (:public)
  (block method
    (dex-iput-wide this "Landroid/location/LocationRequest$Builder;" "interval" "J"
      (dex-invoke-static "Landroid/location/LocationRequest$Builder;" "positive" "(JLjava/lang/String;)J"
        interval-millis
        (dex-const-string "intervalMillis")))
    (return-from method this)))
(defjava "Landroid/location/LocationRequest$Builder;" "setQuality"
  "(I)Landroid/location/LocationRequest$Builder;"
  :ret :jobject
  :args ((quality :jint))
  :access (:public)
  (block method
    (when
      (and
        (and
          (dex-if-ne quality (dex-sget "Landroid/location/LocationRequest;" "QUALITY_HIGH_ACCURACY" "I"))
          (dex-if-ne quality
            (dex-sget "Landroid/location/LocationRequest;" "QUALITY_BALANCED_POWER_ACCURACY" "I")))
        (dex-if-ne quality (dex-sget "Landroid/location/LocationRequest;" "QUALITY_LOW_POWER" "I")))
      (dex-throw
        (let
          ((%new-2 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-2 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (let
              ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
              (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string "quality must be a defined QUALITY constant, not "))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(I)Ljava/lang/StringBuilder;"
                quality)
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
          %new-2)))
    (dex-iput this "Landroid/location/LocationRequest$Builder;" "quality" "I" quality)
    (return-from method this)))
(defjava "Landroid/location/LocationRequest$Builder;" "setDurationMillis"
  "(J)Landroid/location/LocationRequest$Builder;"
  :ret :jobject
  :args ((duration-millis :jlong))
  :access (:public)
  (block method
    (when
      (dex-if-lez (dex-cmp-long duration-millis (dex-int-to-long 0)))
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "durationMillis must be greater than 0"))
          %new-1)))
    (dex-iput-wide this "Landroid/location/LocationRequest$Builder;" "duration" "J" duration-millis)
    (return-from method this)))
(defjava "Landroid/location/LocationRequest$Builder;" "setMaxUpdates"
  "(I)Landroid/location/LocationRequest$Builder;"
  :ret :jobject
  :args ((max-updates :jint))
  :access (:public)
  (block method
    (when
      (dex-if-lez max-updates)
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "maxUpdates must be greater than 0"))
          %new-1)))
    (dex-iput this "Landroid/location/LocationRequest$Builder;" "maxUpdates" "I" max-updates)
    (return-from method this)))
(defjava "Landroid/location/LocationRequest$Builder;" "setMinUpdateIntervalMillis"
  "(J)Landroid/location/LocationRequest$Builder;"
  :ret :jobject
  :args ((min-update-interval-millis :jlong))
  :access (:public)
  (block method
    (dex-iput-wide this "Landroid/location/LocationRequest$Builder;" "minUpdateInterval" "J"
      (dex-invoke-static "Landroid/location/LocationRequest$Builder;" "positive" "(JLjava/lang/String;)J"
        min-update-interval-millis
        (dex-const-string "minUpdateIntervalMillis")))
    (return-from method this)))
(defjava "Landroid/location/LocationRequest$Builder;" "clearMinUpdateIntervalMillis"
  "()Landroid/location/LocationRequest$Builder;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (dex-iput-wide this "Landroid/location/LocationRequest$Builder;" "minUpdateInterval" "J"
      (dex-sget-wide "Landroid/location/LocationRequest$Builder;" "IMPLICIT_MIN_UPDATE_INTERVAL" "J"))
    (return-from method this)))
(defjava "Landroid/location/LocationRequest$Builder;" "setMinUpdateDistanceMeters"
  "(F)Landroid/location/LocationRequest$Builder;"
  :ret :jobject
  :args ((min-update-distance-meters :jfloat))
  :access (:public)
  (block method
    (when
      (not (dex-if-gez (dex-cmpl-float min-update-distance-meters (dex-int-to-float 0))))
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "minUpdateDistanceMeters must be greater than or equal to 0"))
          %new-1)))
    (dex-iput this "Landroid/location/LocationRequest$Builder;" "minUpdateDistance" "F"
      min-update-distance-meters)
    (return-from method this)))
(defjava "Landroid/location/LocationRequest$Builder;" "setMaxUpdateDelayMillis"
  "(J)Landroid/location/LocationRequest$Builder;"
  :ret :jobject
  :args ((max-update-delay-millis :jlong))
  :access (:public)
  (block method
    (dex-iput-wide this "Landroid/location/LocationRequest$Builder;" "maxUpdateDelay" "J"
      (dex-invoke-static "Landroid/location/LocationRequest$Builder;" "positive" "(JLjava/lang/String;)J"
        max-update-delay-millis
        (dex-const-string "maxUpdateDelayMillis")))
    (return-from method this)))
(defjava "Landroid/location/LocationRequest$Builder;" "build" "()Landroid/location/LocationRequest;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method
    (when
      (and
        (dex-if-eqz
          (dex-cmp-long
            (dex-iget-wide this "Landroid/location/LocationRequest$Builder;" "interval" "J")
            (dex-sget-wide "Landroid/location/LocationRequest;" "PASSIVE_INTERVAL" "J")))
        (dex-if-eqz
          (dex-cmp-long
            (dex-iget-wide this "Landroid/location/LocationRequest$Builder;" "minUpdateInterval" "J")
            (dex-sget-wide "Landroid/location/LocationRequest$Builder;" "IMPLICIT_MIN_UPDATE_INTERVAL" "J"))))
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalStateException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalStateException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "passive location requests must have an explicit minimum update interval"))
          %new-1)))
    (let
      ((min (if (dex-if-eqz (dex-cmp-long (dex-iget-wide this "Landroid/location/LocationRequest$Builder;" "minUpdateInterval" "J") (dex-sget-wide "Landroid/location/LocationRequest$Builder;" "IMPLICIT_MIN_UPDATE_INTERVAL" "J"))) (dex-iget-wide this "Landroid/location/LocationRequest$Builder;" "interval" "J") (dex-invoke-static "Ljava/lang/Math;" "min" "(JJ)J" (dex-iget-wide this "Landroid/location/LocationRequest$Builder;" "minUpdateInterval" "J") (dex-iget-wide this "Landroid/location/LocationRequest$Builder;" "interval" "J")))))
      (return-from method
        (let
          ((%new-2 (dex-new-instance "Landroid/location/LocationRequest;")))
          (dex-invoke-direct %new-2 "Landroid/location/LocationRequest;" "<init>" "(JIJIJFJ)V"
            (dex-iget-wide this "Landroid/location/LocationRequest$Builder;" "interval" "J")
            (dex-iget this "Landroid/location/LocationRequest$Builder;" "quality" "I")
            (dex-iget-wide this "Landroid/location/LocationRequest$Builder;" "duration" "J")
            (dex-iget this "Landroid/location/LocationRequest$Builder;" "maxUpdates" "I")
            min
            (dex-iget this "Landroid/location/LocationRequest$Builder;" "minUpdateDistance" "F")
            (dex-iget-wide this "Landroid/location/LocationRequest$Builder;" "maxUpdateDelay" "J"))
          %new-2)))))
