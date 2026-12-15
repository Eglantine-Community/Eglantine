;;;; android-opengl.lisp - Java classes of android-opengl, their methods' bodies in DEX constructs (tools/dexpar/jsrc.java).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; From ScarletNX's src/android/framework, commit 0f2475458 [SCARLETNX-ANDROID] [DEXFMT] [DEX039].
;;;; The forms are tools/dexpar's; dex-* names the Dalvik instruction each operation is. An initial
;;;; import: nothing reads these forms yet; the test android_java_read reads them as Lisp.

(in-package :os.android)

(defjava-class "Landroid/opengl/EGL14;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/opengl/EGL14.java")
(defjava-field "Landroid/opengl/EGL14;" "EGL_SUCCESS" "I" :type :jint :access
  (:public :static :final)
  :value 12288)
(defjava-field "Landroid/opengl/EGL14;" "EGL_NOT_INITIALIZED" "I" :type :jint :access
  (:public :static :final)
  :value 12289)
(defjava-field "Landroid/opengl/EGL14;" "EGL_BAD_ACCESS" "I" :type :jint :access
  (:public :static :final)
  :value 12290)
(defjava-field "Landroid/opengl/EGL14;" "EGL_BAD_ALLOC" "I" :type :jint :access
  (:public :static :final)
  :value 12291)
(defjava-field "Landroid/opengl/EGL14;" "EGL_BAD_ATTRIBUTE" "I" :type :jint :access
  (:public :static :final)
  :value 12292)
(defjava-field "Landroid/opengl/EGL14;" "EGL_BAD_CONFIG" "I" :type :jint :access
  (:public :static :final)
  :value 12293)
(defjava-field "Landroid/opengl/EGL14;" "EGL_BAD_CONTEXT" "I" :type :jint :access
  (:public :static :final)
  :value 12294)
(defjava-field "Landroid/opengl/EGL14;" "EGL_BAD_CURRENT_SURFACE" "I" :type :jint :access
  (:public :static :final)
  :value 12295)
(defjava-field "Landroid/opengl/EGL14;" "EGL_BAD_DISPLAY" "I" :type :jint :access
  (:public :static :final)
  :value 12296)
(defjava-field "Landroid/opengl/EGL14;" "EGL_BAD_MATCH" "I" :type :jint :access
  (:public :static :final)
  :value 12297)
(defjava-field "Landroid/opengl/EGL14;" "EGL_BAD_NATIVE_PIXMAP" "I" :type :jint :access
  (:public :static :final)
  :value 12298)
(defjava-field "Landroid/opengl/EGL14;" "EGL_BAD_NATIVE_WINDOW" "I" :type :jint :access
  (:public :static :final)
  :value 12299)
(defjava-field "Landroid/opengl/EGL14;" "EGL_BAD_PARAMETER" "I" :type :jint :access
  (:public :static :final)
  :value 12300)
(defjava-field "Landroid/opengl/EGL14;" "EGL_BAD_SURFACE" "I" :type :jint :access
  (:public :static :final)
  :value 12301)
(defjava-field "Landroid/opengl/EGL14;" "EGL_BUFFER_SIZE" "I" :type :jint :access
  (:public :static :final)
  :value 12320)
(defjava-field "Landroid/opengl/EGL14;" "EGL_ALPHA_SIZE" "I" :type :jint :access
  (:public :static :final)
  :value 12321)
(defjava-field "Landroid/opengl/EGL14;" "EGL_BLUE_SIZE" "I" :type :jint :access
  (:public :static :final)
  :value 12322)
(defjava-field "Landroid/opengl/EGL14;" "EGL_GREEN_SIZE" "I" :type :jint :access
  (:public :static :final)
  :value 12323)
(defjava-field "Landroid/opengl/EGL14;" "EGL_RED_SIZE" "I" :type :jint :access
  (:public :static :final)
  :value 12324)
(defjava-field "Landroid/opengl/EGL14;" "EGL_DEPTH_SIZE" "I" :type :jint :access
  (:public :static :final)
  :value 12325)
(defjava-field "Landroid/opengl/EGL14;" "EGL_STENCIL_SIZE" "I" :type :jint :access
  (:public :static :final)
  :value 12326)
(defjava-field "Landroid/opengl/EGL14;" "EGL_CONFIG_CAVEAT" "I" :type :jint :access
  (:public :static :final)
  :value 12327)
(defjava-field "Landroid/opengl/EGL14;" "EGL_CONFIG_ID" "I" :type :jint :access
  (:public :static :final)
  :value 12328)
(defjava-field "Landroid/opengl/EGL14;" "EGL_LEVEL" "I" :type :jint :access
  (:public :static :final)
  :value 12329)
(defjava-field "Landroid/opengl/EGL14;" "EGL_MAX_PBUFFER_HEIGHT" "I" :type :jint :access
  (:public :static :final)
  :value 12330)
(defjava-field "Landroid/opengl/EGL14;" "EGL_MAX_PBUFFER_PIXELS" "I" :type :jint :access
  (:public :static :final)
  :value 12331)
(defjava-field "Landroid/opengl/EGL14;" "EGL_MAX_PBUFFER_WIDTH" "I" :type :jint :access
  (:public :static :final)
  :value 12332)
(defjava-field "Landroid/opengl/EGL14;" "EGL_NATIVE_RENDERABLE" "I" :type :jint :access
  (:public :static :final)
  :value 12333)
(defjava-field "Landroid/opengl/EGL14;" "EGL_NATIVE_VISUAL_ID" "I" :type :jint :access
  (:public :static :final)
  :value 12334)
(defjava-field "Landroid/opengl/EGL14;" "EGL_NATIVE_VISUAL_TYPE" "I" :type :jint :access
  (:public :static :final)
  :value 12335)
(defjava-field "Landroid/opengl/EGL14;" "EGL_SAMPLES" "I" :type :jint :access
  (:public :static :final)
  :value 12337)
(defjava-field "Landroid/opengl/EGL14;" "EGL_SAMPLE_BUFFERS" "I" :type :jint :access
  (:public :static :final)
  :value 12338)
(defjava-field "Landroid/opengl/EGL14;" "EGL_SURFACE_TYPE" "I" :type :jint :access
  (:public :static :final)
  :value 12339)
(defjava-field "Landroid/opengl/EGL14;" "EGL_TRANSPARENT_TYPE" "I" :type :jint :access
  (:public :static :final)
  :value 12340)
(defjava-field "Landroid/opengl/EGL14;" "EGL_TRANSPARENT_BLUE_VALUE" "I" :type :jint :access
  (:public :static :final)
  :value 12341)
(defjava-field "Landroid/opengl/EGL14;" "EGL_TRANSPARENT_GREEN_VALUE" "I" :type :jint :access
  (:public :static :final)
  :value 12342)
(defjava-field "Landroid/opengl/EGL14;" "EGL_TRANSPARENT_RED_VALUE" "I" :type :jint :access
  (:public :static :final)
  :value 12343)
(defjava-field "Landroid/opengl/EGL14;" "EGL_NONE" "I" :type :jint :access
  (:public :static :final)
  :value 12344)
(defjava-field "Landroid/opengl/EGL14;" "EGL_LUMINANCE_SIZE" "I" :type :jint :access
  (:public :static :final)
  :value 12349)
(defjava-field "Landroid/opengl/EGL14;" "EGL_ALPHA_MASK_SIZE" "I" :type :jint :access
  (:public :static :final)
  :value 12350)
(defjava-field "Landroid/opengl/EGL14;" "EGL_COLOR_BUFFER_TYPE" "I" :type :jint :access
  (:public :static :final)
  :value 12351)
(defjava-field "Landroid/opengl/EGL14;" "EGL_RENDERABLE_TYPE" "I" :type :jint :access
  (:public :static :final)
  :value 12352)
(defjava-field "Landroid/opengl/EGL14;" "EGL_SLOW_CONFIG" "I" :type :jint :access
  (:public :static :final)
  :value 12368)
(defjava-field "Landroid/opengl/EGL14;" "EGL_NON_CONFORMANT_CONFIG" "I" :type :jint :access
  (:public :static :final)
  :value 12369)
(defjava-field "Landroid/opengl/EGL14;" "EGL_TRANSPARENT_RGB" "I" :type :jint :access
  (:public :static :final)
  :value 12370)
(defjava-field "Landroid/opengl/EGL14;" "EGL_RGB_BUFFER" "I" :type :jint :access
  (:public :static :final)
  :value 12430)
(defjava-field "Landroid/opengl/EGL14;" "EGL_LUMINANCE_BUFFER" "I" :type :jint :access
  (:public :static :final)
  :value 12431)
(defjava-field "Landroid/opengl/EGL14;" "EGL_VENDOR" "I" :type :jint :access
  (:public :static :final)
  :value 12371)
(defjava-field "Landroid/opengl/EGL14;" "EGL_VERSION" "I" :type :jint :access
  (:public :static :final)
  :value 12372)
(defjava-field "Landroid/opengl/EGL14;" "EGL_EXTENSIONS" "I" :type :jint :access
  (:public :static :final)
  :value 12373)
(defjava-field "Landroid/opengl/EGL14;" "EGL_HEIGHT" "I" :type :jint :access
  (:public :static :final)
  :value 12374)
(defjava-field "Landroid/opengl/EGL14;" "EGL_WIDTH" "I" :type :jint :access
  (:public :static :final)
  :value 12375)
(defjava-field "Landroid/opengl/EGL14;" "EGL_LARGEST_PBUFFER" "I" :type :jint :access
  (:public :static :final)
  :value 12376)
(defjava-field "Landroid/opengl/EGL14;" "EGL_RENDER_BUFFER" "I" :type :jint :access
  (:public :static :final)
  :value 12422)
(defjava-field "Landroid/opengl/EGL14;" "EGL_COLORSPACE" "I" :type :jint :access
  (:public :static :final)
  :value 12423)
(defjava-field "Landroid/opengl/EGL14;" "EGL_ALPHA_FORMAT" "I" :type :jint :access
  (:public :static :final)
  :value 12424)
(defjava-field "Landroid/opengl/EGL14;" "EGL_HORIZONTAL_RESOLUTION" "I" :type :jint :access
  (:public :static :final)
  :value 12432)
(defjava-field "Landroid/opengl/EGL14;" "EGL_VERTICAL_RESOLUTION" "I" :type :jint :access
  (:public :static :final)
  :value 12433)
(defjava-field "Landroid/opengl/EGL14;" "EGL_PIXEL_ASPECT_RATIO" "I" :type :jint :access
  (:public :static :final)
  :value 12434)
(defjava-field "Landroid/opengl/EGL14;" "EGL_SINGLE_BUFFER" "I" :type :jint :access
  (:public :static :final)
  :value 12421)
(defjava-field "Landroid/opengl/EGL14;" "EGL_CORE_NATIVE_ENGINE" "I" :type :jint :access
  (:public :static :final)
  :value 12379)
(defjava-field "Landroid/opengl/EGL14;" "EGL_DRAW" "I" :type :jint :access
  (:public :static :final)
  :value 12377)
(defjava-field "Landroid/opengl/EGL14;" "EGL_READ" "I" :type :jint :access
  (:public :static :final)
  :value 12378)
(defjava-field "Landroid/opengl/EGL14;" "EGL_DONT_CARE" "I" :type :jint :access
  (:public :static :final)
  :value -1)
(defjava-field "Landroid/opengl/EGL14;" "EGL_PBUFFER_BIT" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/opengl/EGL14;" "EGL_PIXMAP_BIT" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/opengl/EGL14;" "EGL_WINDOW_BIT" "I" :type :jint :access
  (:public :static :final)
  :value 4)
(defjava-field "Landroid/opengl/EGL14;" "EGL_FALSE" "I" :type :jint :access (:public :static :final) :value 0)
(defjava-field "Landroid/opengl/EGL14;" "EGL_TRUE" "I" :type :jint :access (:public :static :final) :value 1)
(defjava-field "Landroid/opengl/EGL14;" "EGL_DEFAULT_DISPLAY" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/opengl/EGL14;" "EGL_CONTEXT_LOST" "I" :type :jint :access
  (:public :static :final)
  :value 12302)
(defjava-field "Landroid/opengl/EGL14;" "EGL_BIND_TO_TEXTURE_RGB" "I" :type :jint :access
  (:public :static :final)
  :value 12345)
(defjava-field "Landroid/opengl/EGL14;" "EGL_BIND_TO_TEXTURE_RGBA" "I" :type :jint :access
  (:public :static :final)
  :value 12346)
(defjava-field "Landroid/opengl/EGL14;" "EGL_MIN_SWAP_INTERVAL" "I" :type :jint :access
  (:public :static :final)
  :value 12347)
(defjava-field "Landroid/opengl/EGL14;" "EGL_MAX_SWAP_INTERVAL" "I" :type :jint :access
  (:public :static :final)
  :value 12348)
(defjava-field "Landroid/opengl/EGL14;" "EGL_MATCH_NATIVE_PIXMAP" "I" :type :jint :access
  (:public :static :final)
  :value 12353)
(defjava-field "Landroid/opengl/EGL14;" "EGL_CONFORMANT" "I" :type :jint :access
  (:public :static :final)
  :value 12354)
(defjava-field "Landroid/opengl/EGL14;" "EGL_CLIENT_APIS" "I" :type :jint :access
  (:public :static :final)
  :value 12429)
(defjava-field "Landroid/opengl/EGL14;" "EGL_TEXTURE_FORMAT" "I" :type :jint :access
  (:public :static :final)
  :value 12416)
(defjava-field "Landroid/opengl/EGL14;" "EGL_TEXTURE_TARGET" "I" :type :jint :access
  (:public :static :final)
  :value 12417)
(defjava-field "Landroid/opengl/EGL14;" "EGL_MIPMAP_TEXTURE" "I" :type :jint :access
  (:public :static :final)
  :value 12418)
(defjava-field "Landroid/opengl/EGL14;" "EGL_MIPMAP_LEVEL" "I" :type :jint :access
  (:public :static :final)
  :value 12419)
(defjava-field "Landroid/opengl/EGL14;" "EGL_BACK_BUFFER" "I" :type :jint :access
  (:public :static :final)
  :value 12420)
(defjava-field "Landroid/opengl/EGL14;" "EGL_VG_COLORSPACE" "I" :type :jint :access
  (:public :static :final)
  :value 12423)
(defjava-field "Landroid/opengl/EGL14;" "EGL_VG_ALPHA_FORMAT" "I" :type :jint :access
  (:public :static :final)
  :value 12424)
(defjava-field "Landroid/opengl/EGL14;" "EGL_SWAP_BEHAVIOR" "I" :type :jint :access
  (:public :static :final)
  :value 12435)
(defjava-field "Landroid/opengl/EGL14;" "EGL_MULTISAMPLE_RESOLVE" "I" :type :jint :access
  (:public :static :final)
  :value 12441)
(defjava-field "Landroid/opengl/EGL14;" "EGL_CONTEXT_CLIENT_TYPE" "I" :type :jint :access
  (:public :static :final)
  :value 12439)
(defjava-field "Landroid/opengl/EGL14;" "EGL_CONTEXT_CLIENT_VERSION" "I" :type :jint :access
  (:public :static :final)
  :value 12440)
(defjava-field "Landroid/opengl/EGL14;" "EGL_NO_TEXTURE" "I" :type :jint :access
  (:public :static :final)
  :value 12380)
(defjava-field "Landroid/opengl/EGL14;" "EGL_TEXTURE_RGB" "I" :type :jint :access
  (:public :static :final)
  :value 12381)
(defjava-field "Landroid/opengl/EGL14;" "EGL_TEXTURE_RGBA" "I" :type :jint :access
  (:public :static :final)
  :value 12382)
(defjava-field "Landroid/opengl/EGL14;" "EGL_TEXTURE_2D" "I" :type :jint :access
  (:public :static :final)
  :value 12383)
(defjava-field "Landroid/opengl/EGL14;" "EGL_VG_COLORSPACE_sRGB" "I" :type :jint :access
  (:public :static :final)
  :value 12425)
(defjava-field "Landroid/opengl/EGL14;" "EGL_VG_COLORSPACE_LINEAR" "I" :type :jint :access
  (:public :static :final)
  :value 12426)
(defjava-field "Landroid/opengl/EGL14;" "EGL_VG_ALPHA_FORMAT_NONPRE" "I" :type :jint :access
  (:public :static :final)
  :value 12427)
(defjava-field "Landroid/opengl/EGL14;" "EGL_VG_ALPHA_FORMAT_PRE" "I" :type :jint :access
  (:public :static :final)
  :value 12428)
(defjava-field "Landroid/opengl/EGL14;" "EGL_DISPLAY_SCALING" "I" :type :jint :access
  (:public :static :final)
  :value 10000)
(defjava-field "Landroid/opengl/EGL14;" "EGL_BUFFER_PRESERVED" "I" :type :jint :access
  (:public :static :final)
  :value 12436)
(defjava-field "Landroid/opengl/EGL14;" "EGL_BUFFER_DESTROYED" "I" :type :jint :access
  (:public :static :final)
  :value 12437)
(defjava-field "Landroid/opengl/EGL14;" "EGL_OPENVG_IMAGE" "I" :type :jint :access
  (:public :static :final)
  :value 12438)
(defjava-field "Landroid/opengl/EGL14;" "EGL_MULTISAMPLE_RESOLVE_DEFAULT" "I" :type :jint :access
  (:public :static :final)
  :value 12442)
(defjava-field "Landroid/opengl/EGL14;" "EGL_MULTISAMPLE_RESOLVE_BOX" "I" :type :jint :access
  (:public :static :final)
  :value 12443)
(defjava-field "Landroid/opengl/EGL14;" "EGL_OPENGL_ES_API" "I" :type :jint :access
  (:public :static :final)
  :value 12448)
(defjava-field "Landroid/opengl/EGL14;" "EGL_OPENVG_API" "I" :type :jint :access
  (:public :static :final)
  :value 12449)
(defjava-field "Landroid/opengl/EGL14;" "EGL_OPENGL_API" "I" :type :jint :access
  (:public :static :final)
  :value 12450)
(defjava-field "Landroid/opengl/EGL14;" "EGL_VG_COLORSPACE_LINEAR_BIT" "I" :type :jint :access
  (:public :static :final)
  :value 32)
(defjava-field "Landroid/opengl/EGL14;" "EGL_VG_ALPHA_FORMAT_PRE_BIT" "I" :type :jint :access
  (:public :static :final)
  :value 64)
(defjava-field "Landroid/opengl/EGL14;" "EGL_MULTISAMPLE_RESOLVE_BOX_BIT" "I" :type :jint :access
  (:public :static :final)
  :value 512)
(defjava-field "Landroid/opengl/EGL14;" "EGL_SWAP_BEHAVIOR_PRESERVED_BIT" "I" :type :jint :access
  (:public :static :final)
  :value 1024)
(defjava-field "Landroid/opengl/EGL14;" "EGL_OPENGL_ES_BIT" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/opengl/EGL14;" "EGL_OPENVG_BIT" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/opengl/EGL14;" "EGL_OPENGL_ES2_BIT" "I" :type :jint :access
  (:public :static :final)
  :value 4)
(defjava-field "Landroid/opengl/EGL14;" "EGL_OPENGL_BIT" "I" :type :jint :access
  (:public :static :final)
  :value 8)
(defjava-field "Landroid/opengl/EGL14;" "EGL_UNKNOWN" "I" :type :jint :access
  (:public :static :final)
  :value -1)
(defjava-field "Landroid/opengl/EGL14;" "EGL_NO_DISPLAY" "Landroid/opengl/EGLDisplay;" :type :jobject :access
  (:public :static :final))
(defjava-field "Landroid/opengl/EGL14;" "EGL_NO_CONTEXT" "Landroid/opengl/EGLContext;" :type :jobject :access
  (:public :static :final))
(defjava-field "Landroid/opengl/EGL14;" "EGL_NO_SURFACE" "Landroid/opengl/EGLSurface;" :type :jobject :access
  (:public :static :final))
(defjava-field "Landroid/opengl/EGL14;" "objects" "Ljava/util/HashMap;" :type :jobject :access
  (:private :static :final))
(defjava "Landroid/opengl/EGL14;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/opengl/EGL14;" "object"
  "(JLjava/util/function/LongFunction;Landroid/opengl/EGLObjectHandle;)Landroid/opengl/EGLObjectHandle;"
  :ret :jobject
  :args ((h :jlong) (make :jobject) (none :jobject))
  :access (:private :static :synchronized)
  (block method
    (when (dex-if-eqz (dex-cmp-long h (dex-int-to-long 0))) (return-from method none))
    (return-from method
      (dex-check-cast "Landroid/opengl/EGLObjectHandle;"
        (dex-invoke-virtual
          (dex-sget-object "Landroid/opengl/EGL14;" "objects" "Ljava/util/HashMap;")
          "Ljava/util/HashMap;"
          "computeIfAbsent"
          "(Ljava/lang/Object;Ljava/util/function/Function;)Ljava/lang/Object;"
          (dex-invoke-static "Ljava/lang/Long;" "valueOf" "(J)Ljava/lang/Long;" h)
          (dex-invoke-custom "Ljava/util/function/Function;" "apply" "(Ljava/lang/Object;)Ljava/lang/Object;"
            (:invoke-interface "Ljava/util/function/LongFunction;" "apply" "(J)Ljava/lang/Object;")
            make))))))
(defjava "Landroid/opengl/EGL14;" "forget" "(J)V" :ret :void :args
  ((h :jlong))
  :access (:private :static :synchronized)
  (block method
    (dex-check-cast "Landroid/opengl/EGLObjectHandle;"
      (dex-invoke-virtual
        (dex-sget-object "Landroid/opengl/EGL14;" "objects" "Ljava/util/HashMap;")
        "Ljava/util/HashMap;"
        "remove"
        "(Ljava/lang/Object;)Ljava/lang/Object;"
        (dex-invoke-static "Ljava/lang/Long;" "valueOf" "(J)Ljava/lang/Long;" h)))))
(defjava "Landroid/opengl/EGL14;" "h" "(Landroid/opengl/EGLObjectHandle;)J" :ret :jlong :args
  ((o :jobject))
  :access (:private :static)
  (block method
    (return-from method
      (if
        (dex-if-nez o)
        (dex-invoke-virtual o "Landroid/opengl/EGLObjectHandle;" "getNativeHandle" "()J")
        (dex-int-to-long 0)))))
(defjava "Landroid/opengl/EGL14;" "window" "([II)[I" :ret :jarray :args
  ((array :jarray) (offset :jint))
  :access (:private :static)
  (block method
    (when (dex-if-eqz array) (return-from method 0))
    (when
      (or (dex-if-ltz offset) (dex-if-gt offset (dex-array-length array)))
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "offset < 0 || offset > length"))
          %new-1)))
    (return-from method
      (if
        (dex-if-eqz offset)
        array
        (dex-invoke-static "Ljava/util/Arrays;" "copyOfRange" "([III)[I" array offset
          (dex-array-length array))))))
(defjava "Landroid/opengl/EGL14;" "eglGetError" "()I" :ret :jint :args
  ()
  :access (:public :static)
  (block method (return-from method (dex-invoke-static "Lsnx/android/opengl/Egl10;" "nativeError" "()I"))))
(defjava "Landroid/opengl/EGL14;" "eglGetDisplay" "(I)Landroid/opengl/EGLDisplay;" :ret :jobject :args
  ((display_id :jint))
  :access (:public :static)
  (block method
    (return-from method
      (dex-check-cast "Landroid/opengl/EGLDisplay;"
        (dex-invoke-static "Landroid/opengl/EGL14;" "object"
          "(JLjava/util/function/LongFunction;Landroid/opengl/EGLObjectHandle;)Landroid/opengl/EGLObjectHandle;"
          (dex-invoke-static "Lsnx/android/opengl/Egl10;" "nativeDisplay" "()J")
          (dex-invoke-custom "Ljava/util/function/LongFunction;" "apply" "(J)Ljava/lang/Object;"
            (:new-instance "Landroid/opengl/EGLDisplay;" "<init>" "(J)V"))
          (dex-sget-object "Landroid/opengl/EGL14;" "EGL_NO_DISPLAY" "Landroid/opengl/EGLDisplay;"))))))
(defjava "Landroid/opengl/EGL14;" "eglGetDisplay" "(J)Landroid/opengl/EGLDisplay;" :ret :jobject :args
  ((display_id :jlong))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/opengl/EGL14;" "eglGetDisplay" "(I)Landroid/opengl/EGLDisplay;"
        (dex-long-to-int display_id)))))
(defjava "Landroid/opengl/EGL14;" "eglInitialize" "(Landroid/opengl/EGLDisplay;[II[II)Z" :ret :jboolean :args
  ((dpy :jobject) (major :jarray) (major-offset :jint) (minor :jarray) (minor-offset :jint))
  :access (:public :static)
  (block method
    (let
      ((version (dex-new-array "[I" 2)))
      (when
        (not
          (dex-if-nez
            (dex-invoke-static "Lsnx/android/opengl/Egl10;" "nativeInitialize" "(J[I)Z"
              (dex-invoke-static "Landroid/opengl/EGL14;" "h" "(Landroid/opengl/EGLObjectHandle;)J" dpy)
              version)))
        (return-from method 0))
      (when
        (dex-if-nez major)
        (let* ((%array-1 major) (%index-2 major-offset)) (dex-aput %array-1 %index-2 (dex-aget version 0))))
      (when
        (dex-if-nez minor)
        (let* ((%array-3 minor) (%index-4 minor-offset)) (dex-aput %array-3 %index-4 (dex-aget version 1))))
      (return-from method 1))))
(defjava "Landroid/opengl/EGL14;" "eglTerminate" "(Landroid/opengl/EGLDisplay;)Z" :ret :jboolean :args
  ((dpy :jobject))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Lsnx/android/opengl/Egl10;" "nativeTerminate" "(J)Z"
        (dex-invoke-static "Landroid/opengl/EGL14;" "h" "(Landroid/opengl/EGLObjectHandle;)J" dpy)))))
(defjava "Landroid/opengl/EGL14;" "eglQueryString" "(Landroid/opengl/EGLDisplay;I)Ljava/lang/String;" :ret
  :jstring :args
  ((dpy :jobject) (name :jint))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Lsnx/android/opengl/Egl10;" "nativeQueryString" "(JI)Ljava/lang/String;"
        (dex-invoke-static "Landroid/opengl/EGL14;" "h" "(Landroid/opengl/EGLObjectHandle;)J" dpy)
        name))))
(defjava "Landroid/opengl/EGL14;" "eglGetConfigs"
  "(Landroid/opengl/EGLDisplay;[Landroid/opengl/EGLConfig;II[II)Z"
  :ret :jboolean
  :args ((dpy :jobject)
          (configs :jarray)
          (configs-offset :jint)
          (config_size :jint)
          (num_config :jarray)
          (num_config-offset :jint))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/opengl/EGL14;" "eglChooseConfig"
        "(Landroid/opengl/EGLDisplay;[II[Landroid/opengl/EGLConfig;II[II)Z"
        dpy
        (let
          ((%array-1 (dex-new-array "[I" 1)))
          (dex-aput %array-1 0 (dex-sget "Landroid/opengl/EGL14;" "EGL_NONE" "I"))
          %array-1)
        0
        configs
        configs-offset
        config_size
        num_config
        num_config-offset))))
(defjava "Landroid/opengl/EGL14;" "eglChooseConfig"
  "(Landroid/opengl/EGLDisplay;[II[Landroid/opengl/EGLConfig;II[II)Z"
  :ret :jboolean
  :args ((dpy :jobject)
          (attrib_list :jarray)
          (attrib_list-offset :jint)
          (configs :jarray)
          (configs-offset :jint)
          (config_size :jint)
          (num_config :jarray)
          (num_config-offset :jint))
  :access (:public :static)
  (block method
    (when
      (or
        (dex-if-eqz num_config)
        (and
          (dex-if-nez configs)
          (dex-if-lt (dex-sub-int (dex-array-length configs) configs-offset) config_size)))
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "()V")
          %new-1)))
    (let
      ((found (dex-new-array "[J" (if (dex-if-nez configs) config_size 0))))
      (let
        ((n (dex-invoke-static "Lsnx/android/opengl/Egl10;" "nativeChooseConfig" "(J[I[J)I" (dex-invoke-static "Landroid/opengl/EGL14;" "h" "(Landroid/opengl/EGLObjectHandle;)J" dpy) (dex-invoke-static "Landroid/opengl/EGL14;" "window" "([II)[I" attrib_list attrib_list-offset) (if (dex-if-nez configs) found 0))))
        (when (dex-if-ltz n) (return-from method 0))
        (let*
          ((%array-2 num_config) (%index-3 num_config-offset))
          (dex-aput %array-2 %index-3
            (if (dex-if-nez configs) (dex-invoke-static "Ljava/lang/Math;" "min" "(II)I" n config_size) n)))
        (let*
          ((i 0))
          (block break-4
            (loop
              (unless
                (and
                  (dex-if-nez configs)
                  (dex-if-lt i (dex-invoke-static "Ljava/lang/Math;" "min" "(II)I" n config_size)))
                (return-from break-4))
              (block continue-5
                (let*
                  ((%array-6 configs) (%index-7 (dex-add-int configs-offset i)))
                  (dex-aput-object %array-6 %index-7
                    (dex-check-cast "Landroid/opengl/EGLConfig;"
                      (dex-invoke-static "Landroid/opengl/EGL14;" "object"
                        "(JLjava/util/function/LongFunction;Landroid/opengl/EGLObjectHandle;)Landroid/opengl/EGLObjectHandle;"
                        (dex-aget-wide found i)
                        (dex-invoke-custom "Ljava/util/function/LongFunction;" "apply" "(J)Ljava/lang/Object;"
                          (:new-instance "Landroid/opengl/EGLConfig;" "<init>" "(J)V"))
                        0)))))
              (setq i (dex-add-int i 1)))))
        (return-from method 1)))))
(defjava "Landroid/opengl/EGL14;" "eglGetConfigAttrib"
  "(Landroid/opengl/EGLDisplay;Landroid/opengl/EGLConfig;I[II)Z"
  :ret :jboolean
  :args ((dpy :jobject) (config :jobject) (attribute :jint) (value :jarray) (offset :jint))
  :access (:public :static)
  (block method
    (let
      ((v (dex-new-array "[I" 1)))
      (when
        (not
          (dex-if-nez
            (dex-invoke-static "Lsnx/android/opengl/Egl10;" "nativeConfigAttrib" "(JJI[I)Z"
              (dex-invoke-static "Landroid/opengl/EGL14;" "h" "(Landroid/opengl/EGLObjectHandle;)J" dpy)
              (dex-invoke-static "Landroid/opengl/EGL14;" "h" "(Landroid/opengl/EGLObjectHandle;)J" config)
              attribute
              v)))
        (return-from method 0))
      (let* ((%array-1 value) (%index-2 offset)) (dex-aput %array-1 %index-2 (dex-aget v 0)))
      (return-from method 1))))
(defjava "Landroid/opengl/EGL14;" "eglCreateWindowSurface"
  "(Landroid/opengl/EGLDisplay;Landroid/opengl/EGLConfig;Ljava/lang/Object;[II)Landroid/opengl/EGLSurface;"
  :ret :jobject
  :args ((dpy :jobject) (config :jobject) (win :jobject) (attrib_list :jarray) (offset :jint))
  :access (:public :static)
  (let
    ((holder 0) (surface 0) (view 0))
    (block method
      (let
        ((s 0))
        (if
          (let
            ((%object-1 win))
            (and
              (dex-if-nez (dex-instance-of %object-1 "Landroid/view/SurfaceHolder;"))
              (progn (setq holder (dex-check-cast "Landroid/view/SurfaceHolder;" %object-1)) t)))
          (setq s
            (dex-invoke-interface holder "Landroid/view/SurfaceHolder;" "getSurface" "()Landroid/view/Surface;"))
          (if
            (let
              ((%object-2 win))
              (and
                (dex-if-nez (dex-instance-of %object-2 "Landroid/view/Surface;"))
                (progn (setq surface (dex-check-cast "Landroid/view/Surface;" %object-2)) t)))
            (setq s surface)
            (when
              (let
                ((%object-3 win))
                (and
                  (dex-if-nez (dex-instance-of %object-3 "Landroid/view/SurfaceView;"))
                  (progn (setq view (dex-check-cast "Landroid/view/SurfaceView;" %object-3)) t)))
              (setq s
                (dex-invoke-interface
                  (dex-invoke-virtual view "Landroid/view/SurfaceView;" "getHolder"
                    "()Landroid/view/SurfaceHolder;")
                  "Landroid/view/SurfaceHolder;"
                  "getSurface"
                  "()Landroid/view/Surface;")))))
        (when
          (or
            (dex-if-eqz s)
            (not (dex-if-nez (dex-invoke-virtual s "Landroid/view/Surface;" "isWindow" "()Z"))))
          (dex-throw
            (let
              ((%new-4 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
              (dex-invoke-direct %new-4 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
                (dex-const-string "Make sure the SurfaceView or associated SurfaceHolder has a valid Surface"))
              %new-4)))
        (return-from method
          (dex-check-cast "Landroid/opengl/EGLSurface;"
            (dex-invoke-static "Landroid/opengl/EGL14;" "object"
              "(JLjava/util/function/LongFunction;Landroid/opengl/EGLObjectHandle;)Landroid/opengl/EGLObjectHandle;"
              (dex-invoke-static "Lsnx/android/opengl/Egl10;" "nativeCreateWindowSurface" "(JJII[I)J"
                (dex-invoke-static "Landroid/opengl/EGL14;" "h" "(Landroid/opengl/EGLObjectHandle;)J" dpy)
                (dex-invoke-static "Landroid/opengl/EGL14;" "h" "(Landroid/opengl/EGLObjectHandle;)J" config)
                (dex-invoke-virtual s "Landroid/view/Surface;" "width" "()I")
                (dex-invoke-virtual s "Landroid/view/Surface;" "height" "()I")
                (dex-invoke-static "Landroid/opengl/EGL14;" "window" "([II)[I" attrib_list offset))
              (dex-invoke-custom "Ljava/util/function/LongFunction;" "apply" "(J)Ljava/lang/Object;"
                (:new-instance "Landroid/opengl/EGLSurface;" "<init>" "(J)V"))
              (dex-sget-object "Landroid/opengl/EGL14;" "EGL_NO_SURFACE" "Landroid/opengl/EGLSurface;"))))))))
(defjava "Landroid/opengl/EGL14;" "eglCreatePbufferSurface"
  "(Landroid/opengl/EGLDisplay;Landroid/opengl/EGLConfig;[II)Landroid/opengl/EGLSurface;"
  :ret :jobject
  :args ((dpy :jobject) (config :jobject) (attrib_list :jarray) (offset :jint))
  :access (:public :static)
  (block method
    (return-from method
      (dex-check-cast "Landroid/opengl/EGLSurface;"
        (dex-invoke-static "Landroid/opengl/EGL14;" "object"
          "(JLjava/util/function/LongFunction;Landroid/opengl/EGLObjectHandle;)Landroid/opengl/EGLObjectHandle;"
          (dex-invoke-static "Lsnx/android/opengl/Egl10;" "nativeCreatePbufferSurface" "(JJ[I)J"
            (dex-invoke-static "Landroid/opengl/EGL14;" "h" "(Landroid/opengl/EGLObjectHandle;)J" dpy)
            (dex-invoke-static "Landroid/opengl/EGL14;" "h" "(Landroid/opengl/EGLObjectHandle;)J" config)
            (dex-invoke-static "Landroid/opengl/EGL14;" "window" "([II)[I" attrib_list offset))
          (dex-invoke-custom "Ljava/util/function/LongFunction;" "apply" "(J)Ljava/lang/Object;"
            (:new-instance "Landroid/opengl/EGLSurface;" "<init>" "(J)V"))
          (dex-sget-object "Landroid/opengl/EGL14;" "EGL_NO_SURFACE" "Landroid/opengl/EGLSurface;"))))))
(defjava "Landroid/opengl/EGL14;" "eglCreatePixmapSurface"
  "(Landroid/opengl/EGLDisplay;Landroid/opengl/EGLConfig;I[II)Landroid/opengl/EGLSurface;"
  :ret :jobject
  :args ((dpy :jobject) (config :jobject) (pixmap :jint) (attrib_list :jarray) (offset :jint))
  :access (:public :static)
  (block method
    (dex-throw
      (let
        ((%new-1 (dex-new-instance "Ljava/lang/UnsupportedOperationException;")))
        (dex-invoke-direct %new-1 "Ljava/lang/UnsupportedOperationException;" "<init>" "(Ljava/lang/String;)V"
          (dex-const-string "eglCreatePixmapSurface"))
        %new-1))))
(defjava "Landroid/opengl/EGL14;" "eglDestroySurface"
  "(Landroid/opengl/EGLDisplay;Landroid/opengl/EGLSurface;)Z"
  :ret :jboolean
  :args ((dpy :jobject) (surface :jobject))
  :access (:public :static)
  (block method
    (let
      ((ok (dex-invoke-static "Lsnx/android/opengl/Egl10;" "nativeDestroySurface" "(JJ)Z" (dex-invoke-static "Landroid/opengl/EGL14;" "h" "(Landroid/opengl/EGLObjectHandle;)J" dpy) (dex-invoke-static "Landroid/opengl/EGL14;" "h" "(Landroid/opengl/EGLObjectHandle;)J" surface))))
      (when
        (dex-if-nez ok)
        (dex-invoke-static "Landroid/opengl/EGL14;" "forget" "(J)V"
          (dex-invoke-static "Landroid/opengl/EGL14;" "h" "(Landroid/opengl/EGLObjectHandle;)J" surface)))
      (return-from method ok))))
(defjava "Landroid/opengl/EGL14;" "eglQuerySurface"
  "(Landroid/opengl/EGLDisplay;Landroid/opengl/EGLSurface;I[II)Z"
  :ret :jboolean
  :args ((dpy :jobject) (surface :jobject) (attribute :jint) (value :jarray) (offset :jint))
  :access (:public :static)
  (block method
    (let
      ((v (dex-new-array "[I" 1)))
      (when
        (not
          (dex-if-nez
            (dex-invoke-static "Lsnx/android/opengl/Egl10;" "nativeQuerySurface" "(JJI[I)Z"
              (dex-invoke-static "Landroid/opengl/EGL14;" "h" "(Landroid/opengl/EGLObjectHandle;)J" dpy)
              (dex-invoke-static "Landroid/opengl/EGL14;" "h" "(Landroid/opengl/EGLObjectHandle;)J" surface)
              attribute
              v)))
        (return-from method 0))
      (let* ((%array-1 value) (%index-2 offset)) (dex-aput %array-1 %index-2 (dex-aget v 0)))
      (return-from method 1))))
(defjava "Landroid/opengl/EGL14;" "eglCreateContext"
  "(Landroid/opengl/EGLDisplay;Landroid/opengl/EGLConfig;Landroid/opengl/EGLContext;[II)Landroid/opengl/EGLContext;"
  :ret :jobject
  :args ((dpy :jobject) (config :jobject) (share_context :jobject) (attrib_list :jarray) (offset :jint))
  :access (:public :static)
  (block method
    (return-from method
      (dex-check-cast "Landroid/opengl/EGLContext;"
        (dex-invoke-static "Landroid/opengl/EGL14;" "object"
          "(JLjava/util/function/LongFunction;Landroid/opengl/EGLObjectHandle;)Landroid/opengl/EGLObjectHandle;"
          (dex-invoke-static "Lsnx/android/opengl/Egl10;" "nativeCreateContext" "(JJJ[I)J"
            (dex-invoke-static "Landroid/opengl/EGL14;" "h" "(Landroid/opengl/EGLObjectHandle;)J" dpy)
            (dex-invoke-static "Landroid/opengl/EGL14;" "h" "(Landroid/opengl/EGLObjectHandle;)J" config)
            (dex-invoke-static "Landroid/opengl/EGL14;" "h" "(Landroid/opengl/EGLObjectHandle;)J" share_context)
            (dex-invoke-static "Landroid/opengl/EGL14;" "window" "([II)[I" attrib_list offset))
          (dex-invoke-custom "Ljava/util/function/LongFunction;" "apply" "(J)Ljava/lang/Object;"
            (:new-instance "Landroid/opengl/EGLContext;" "<init>" "(J)V"))
          (dex-sget-object "Landroid/opengl/EGL14;" "EGL_NO_CONTEXT" "Landroid/opengl/EGLContext;"))))))
(defjava "Landroid/opengl/EGL14;" "eglDestroyContext"
  "(Landroid/opengl/EGLDisplay;Landroid/opengl/EGLContext;)Z"
  :ret :jboolean
  :args ((dpy :jobject) (ctx :jobject))
  :access (:public :static)
  (block method
    (let
      ((ok (dex-invoke-static "Lsnx/android/opengl/Egl10;" "nativeDestroyContext" "(JJ)Z" (dex-invoke-static "Landroid/opengl/EGL14;" "h" "(Landroid/opengl/EGLObjectHandle;)J" dpy) (dex-invoke-static "Landroid/opengl/EGL14;" "h" "(Landroid/opengl/EGLObjectHandle;)J" ctx))))
      (when
        (dex-if-nez ok)
        (dex-invoke-static "Landroid/opengl/EGL14;" "forget" "(J)V"
          (dex-invoke-static "Landroid/opengl/EGL14;" "h" "(Landroid/opengl/EGLObjectHandle;)J" ctx)))
      (return-from method ok))))
(defjava "Landroid/opengl/EGL14;" "eglQueryContext"
  "(Landroid/opengl/EGLDisplay;Landroid/opengl/EGLContext;I[II)Z"
  :ret :jboolean
  :args ((dpy :jobject) (ctx :jobject) (attribute :jint) (value :jarray) (offset :jint))
  :access (:public :static)
  (block method
    (let
      ((v (dex-new-array "[I" 1)))
      (when
        (not
          (dex-if-nez
            (dex-invoke-static "Lsnx/android/opengl/Egl10;" "nativeQueryContext" "(JJI[I)Z"
              (dex-invoke-static "Landroid/opengl/EGL14;" "h" "(Landroid/opengl/EGLObjectHandle;)J" dpy)
              (dex-invoke-static "Landroid/opengl/EGL14;" "h" "(Landroid/opengl/EGLObjectHandle;)J" ctx)
              attribute
              v)))
        (return-from method 0))
      (let* ((%array-1 value) (%index-2 offset)) (dex-aput %array-1 %index-2 (dex-aget v 0)))
      (return-from method 1))))
(defjava "Landroid/opengl/EGL14;" "eglMakeCurrent"
  "(Landroid/opengl/EGLDisplay;Landroid/opengl/EGLSurface;Landroid/opengl/EGLSurface;Landroid/opengl/EGLContext;)Z"
  :ret :jboolean
  :args ((dpy :jobject) (draw :jobject) (read :jobject) (ctx :jobject))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Lsnx/android/opengl/Egl10;" "nativeMakeCurrent" "(JJJJ)Z"
        (dex-invoke-static "Landroid/opengl/EGL14;" "h" "(Landroid/opengl/EGLObjectHandle;)J" dpy)
        (dex-invoke-static "Landroid/opengl/EGL14;" "h" "(Landroid/opengl/EGLObjectHandle;)J" draw)
        (dex-invoke-static "Landroid/opengl/EGL14;" "h" "(Landroid/opengl/EGLObjectHandle;)J" read)
        (dex-invoke-static "Landroid/opengl/EGL14;" "h" "(Landroid/opengl/EGLObjectHandle;)J" ctx)))))
(defjava "Landroid/opengl/EGL14;" "eglGetCurrentContext" "()Landroid/opengl/EGLContext;" :ret :jobject :args
  ()
  :access (:public :static)
  (block method
    (return-from method
      (dex-check-cast "Landroid/opengl/EGLContext;"
        (dex-invoke-static "Landroid/opengl/EGL14;" "object"
          "(JLjava/util/function/LongFunction;Landroid/opengl/EGLObjectHandle;)Landroid/opengl/EGLObjectHandle;"
          (dex-invoke-static "Lsnx/android/opengl/Egl10;" "nativeCurrent" "(I)J" 0)
          (dex-invoke-custom "Ljava/util/function/LongFunction;" "apply" "(J)Ljava/lang/Object;"
            (:new-instance "Landroid/opengl/EGLContext;" "<init>" "(J)V"))
          (dex-sget-object "Landroid/opengl/EGL14;" "EGL_NO_CONTEXT" "Landroid/opengl/EGLContext;"))))))
(defjava "Landroid/opengl/EGL14;" "eglGetCurrentDisplay" "()Landroid/opengl/EGLDisplay;" :ret :jobject :args
  ()
  :access (:public :static)
  (block method
    (return-from method
      (dex-check-cast "Landroid/opengl/EGLDisplay;"
        (dex-invoke-static "Landroid/opengl/EGL14;" "object"
          "(JLjava/util/function/LongFunction;Landroid/opengl/EGLObjectHandle;)Landroid/opengl/EGLObjectHandle;"
          (dex-invoke-static "Lsnx/android/opengl/Egl10;" "nativeCurrent" "(I)J" 1)
          (dex-invoke-custom "Ljava/util/function/LongFunction;" "apply" "(J)Ljava/lang/Object;"
            (:new-instance "Landroid/opengl/EGLDisplay;" "<init>" "(J)V"))
          (dex-sget-object "Landroid/opengl/EGL14;" "EGL_NO_DISPLAY" "Landroid/opengl/EGLDisplay;"))))))
(defjava "Landroid/opengl/EGL14;" "eglGetCurrentSurface" "(I)Landroid/opengl/EGLSurface;" :ret :jobject :args
  ((readdraw :jint))
  :access (:public :static)
  (block method
    (return-from method
      (dex-check-cast "Landroid/opengl/EGLSurface;"
        (dex-invoke-static "Landroid/opengl/EGL14;" "object"
          "(JLjava/util/function/LongFunction;Landroid/opengl/EGLObjectHandle;)Landroid/opengl/EGLObjectHandle;"
          (dex-invoke-static "Lsnx/android/opengl/Egl10;" "nativeCurrent" "(I)J"
            (if (dex-if-eq readdraw (dex-sget "Landroid/opengl/EGL14;" "EGL_READ" "I")) 3 2))
          (dex-invoke-custom "Ljava/util/function/LongFunction;" "apply" "(J)Ljava/lang/Object;"
            (:new-instance "Landroid/opengl/EGLSurface;" "<init>" "(J)V"))
          (dex-sget-object "Landroid/opengl/EGL14;" "EGL_NO_SURFACE" "Landroid/opengl/EGLSurface;"))))))
(defjava "Landroid/opengl/EGL14;" "eglSwapBuffers" "(Landroid/opengl/EGLDisplay;Landroid/opengl/EGLSurface;)Z"
  :ret :jboolean
  :args ((dpy :jobject) (surface :jobject))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Lsnx/android/opengl/Egl10;" "nativeSwapBuffers" "(JJ)Z"
        (dex-invoke-static "Landroid/opengl/EGL14;" "h" "(Landroid/opengl/EGLObjectHandle;)J" dpy)
        (dex-invoke-static "Landroid/opengl/EGL14;" "h" "(Landroid/opengl/EGLObjectHandle;)J" surface)))))
(defjava "Landroid/opengl/EGL14;" "eglBindAPI" "(I)Z" :ret :jboolean :args
  ((api :jint))
  :access (:public :static)
  (block method
    (return-from method (b2i (dex-if-eq api (dex-sget "Landroid/opengl/EGL14;" "EGL_OPENGL_ES_API" "I"))))))
(defjava "Landroid/opengl/EGL14;" "eglQueryAPI" "()I" :ret :jint :args
  ()
  :access (:public :static)
  (block method (return-from method (dex-sget "Landroid/opengl/EGL14;" "EGL_OPENGL_ES_API" "I"))))
(defjava "Landroid/opengl/EGL14;" "eglReleaseThread" "()Z" :ret :jboolean :args
  ()
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Egl10;" "nativeMakeCurrent" "(JJJJ)Z"
      (dex-invoke-static "Lsnx/android/opengl/Egl10;" "nativeCurrent" "(I)J" 1)
      (dex-int-to-long 0)
      (dex-int-to-long 0)
      (dex-int-to-long 0))
    (return-from method 1)))
(defjava "Landroid/opengl/EGL14;" "eglSwapInterval" "(Landroid/opengl/EGLDisplay;I)Z" :ret :jboolean :args
  ((dpy :jobject) (interval :jint))
  :access (:public :static)
  (block method (return-from method 1)))
(defjava "Landroid/opengl/EGL14;" "eglWaitClient" "()Z" :ret :jboolean :args
  ()
  :access (:public :static)
  (block method (return-from method 1)))
(defjava "Landroid/opengl/EGL14;" "eglWaitGL" "()Z" :ret :jboolean :args
  ()
  :access (:public :static)
  (block method (return-from method 1)))
(defjava "Landroid/opengl/EGL14;" "eglWaitNative" "(I)Z" :ret :jboolean :args
  ((engine :jint))
  :access (:public :static)
  (block method (return-from method 1)))
(defjava "Landroid/opengl/EGL14;" "eglSurfaceAttrib"
  "(Landroid/opengl/EGLDisplay;Landroid/opengl/EGLSurface;II)Z"
  :ret :jboolean
  :args ((dpy :jobject) (surface :jobject) (attribute :jint) (value :jint))
  :access (:public :static)
  (block method (return-from method 1)))
(defjava "Landroid/opengl/EGL14;" "eglBindTexImage"
  "(Landroid/opengl/EGLDisplay;Landroid/opengl/EGLSurface;I)Z"
  :ret :jboolean
  :args ((dpy :jobject) (surface :jobject) (buffer :jint))
  :access (:public :static)
  (block method (return-from method 0)))
(defjava "Landroid/opengl/EGL14;" "eglReleaseTexImage"
  "(Landroid/opengl/EGLDisplay;Landroid/opengl/EGLSurface;I)Z"
  :ret :jboolean
  :args ((dpy :jobject) (surface :jobject) (buffer :jint))
  :access (:public :static)
  (block method (return-from method 0)))
(defjava "Landroid/opengl/EGL14;" "eglCopyBuffers" "(Landroid/opengl/EGLDisplay;Landroid/opengl/EGLSurface;I)Z"
  :ret :jboolean
  :args ((dpy :jobject) (surface :jobject) (target :jint))
  :access (:public :static)
  (block method (return-from method 0)))
(defjava "Landroid/opengl/EGL14;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/opengl/EGL14;" "EGL_NO_DISPLAY" "Landroid/opengl/EGLDisplay;"
      (let
        ((%new-1 (dex-new-instance "Landroid/opengl/EGLDisplay;")))
        (dex-invoke-direct %new-1 "Landroid/opengl/EGLDisplay;" "<init>" "(J)V" (dex-int-to-long 0))
        %new-1))
    (dex-sput-object "Landroid/opengl/EGL14;" "EGL_NO_CONTEXT" "Landroid/opengl/EGLContext;"
      (let
        ((%new-2 (dex-new-instance "Landroid/opengl/EGLContext;")))
        (dex-invoke-direct %new-2 "Landroid/opengl/EGLContext;" "<init>" "(J)V" (dex-int-to-long 0))
        %new-2))
    (dex-sput-object "Landroid/opengl/EGL14;" "EGL_NO_SURFACE" "Landroid/opengl/EGLSurface;"
      (let
        ((%new-3 (dex-new-instance "Landroid/opengl/EGLSurface;")))
        (dex-invoke-direct %new-3 "Landroid/opengl/EGLSurface;" "<init>" "(J)V" (dex-int-to-long 0))
        %new-3))
    (dex-sput-object "Landroid/opengl/EGL14;" "objects" "Ljava/util/HashMap;"
      (let
        ((%new-4 (dex-new-instance "Ljava/util/HashMap;")))
        (dex-invoke-direct %new-4 "Ljava/util/HashMap;" "<init>" "()V")
        %new-4))))
(defjava-class "Landroid/opengl/EGLConfig;" :super "Landroid/opengl/EGLObjectHandle;" :access
  (:public)
  :source "android/opengl/EGLConfig.java")
(defjava "Landroid/opengl/EGLConfig;" "<init>" "(J)V" :ret :void :args
  ((handle :jlong))
  :access (:constructor)
  (block method (dex-invoke-direct this "Landroid/opengl/EGLObjectHandle;" "<init>" "(J)V" handle)))
(defjava "Landroid/opengl/EGLConfig;" "equals" "(Ljava/lang/Object;)Z" :ret :jboolean :args
  ((o :jobject))
  :access (:public)
  (let
    ((e 0))
    (block method
      (return-from method
        (b2i
          (and
            (let
              ((%object-1 o))
              (and
                (dex-if-nez (dex-instance-of %object-1 "Landroid/opengl/EGLConfig;"))
                (progn (setq e (dex-check-cast "Landroid/opengl/EGLConfig;" %object-1)) t)))
            (dex-if-eqz
              (dex-cmp-long
                (dex-invoke-virtual e "Landroid/opengl/EGLConfig;" "getNativeHandle" "()J")
                (dex-invoke-virtual this "Landroid/opengl/EGLConfig;" "getNativeHandle" "()J")))))))))
(defjava-class "Landroid/opengl/EGLContext;" :super "Landroid/opengl/EGLObjectHandle;" :access
  (:public)
  :source "android/opengl/EGLContext.java")
(defjava "Landroid/opengl/EGLContext;" "<init>" "(J)V" :ret :void :args
  ((handle :jlong))
  :access (:constructor)
  (block method (dex-invoke-direct this "Landroid/opengl/EGLObjectHandle;" "<init>" "(J)V" handle)))
(defjava "Landroid/opengl/EGLContext;" "equals" "(Ljava/lang/Object;)Z" :ret :jboolean :args
  ((o :jobject))
  :access (:public)
  (let
    ((e 0))
    (block method
      (return-from method
        (b2i
          (and
            (let
              ((%object-1 o))
              (and
                (dex-if-nez (dex-instance-of %object-1 "Landroid/opengl/EGLContext;"))
                (progn (setq e (dex-check-cast "Landroid/opengl/EGLContext;" %object-1)) t)))
            (dex-if-eqz
              (dex-cmp-long
                (dex-invoke-virtual e "Landroid/opengl/EGLContext;" "getNativeHandle" "()J")
                (dex-invoke-virtual this "Landroid/opengl/EGLContext;" "getNativeHandle" "()J")))))))))
(defjava-class "Landroid/opengl/EGLDisplay;" :super "Landroid/opengl/EGLObjectHandle;" :access
  (:public)
  :source "android/opengl/EGLDisplay.java")
(defjava "Landroid/opengl/EGLDisplay;" "<init>" "(J)V" :ret :void :args
  ((handle :jlong))
  :access (:constructor)
  (block method (dex-invoke-direct this "Landroid/opengl/EGLObjectHandle;" "<init>" "(J)V" handle)))
(defjava "Landroid/opengl/EGLDisplay;" "equals" "(Ljava/lang/Object;)Z" :ret :jboolean :args
  ((o :jobject))
  :access (:public)
  (let
    ((e 0))
    (block method
      (return-from method
        (b2i
          (and
            (let
              ((%object-1 o))
              (and
                (dex-if-nez (dex-instance-of %object-1 "Landroid/opengl/EGLDisplay;"))
                (progn (setq e (dex-check-cast "Landroid/opengl/EGLDisplay;" %object-1)) t)))
            (dex-if-eqz
              (dex-cmp-long
                (dex-invoke-virtual e "Landroid/opengl/EGLDisplay;" "getNativeHandle" "()J")
                (dex-invoke-virtual this "Landroid/opengl/EGLDisplay;" "getNativeHandle" "()J")))))))))
(defjava-class "Landroid/opengl/EGLObjectHandle;" :super "Ljava/lang/Object;" :access
  (:public :abstract)
  :source "android/opengl/EGLObjectHandle.java")
(defjava-field "Landroid/opengl/EGLObjectHandle;" "handle" "J" :type :jlong :access (:private :final))
(defjava "Landroid/opengl/EGLObjectHandle;" "<init>" "(J)V" :ret :void :args
  ((handle :jlong))
  :access (:protected :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-wide this "Landroid/opengl/EGLObjectHandle;" "handle" "J" handle)))
(defjava "Landroid/opengl/EGLObjectHandle;" "<init>" "(I)V" :ret :void :args
  ((handle :jint))
  :access (:protected :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-wide this "Landroid/opengl/EGLObjectHandle;" "handle" "J" (dex-int-to-long handle))))
(defjava "Landroid/opengl/EGLObjectHandle;" "getHandle" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-long-to-int (dex-iget-wide this "Landroid/opengl/EGLObjectHandle;" "handle" "J")))))
(defjava "Landroid/opengl/EGLObjectHandle;" "getNativeHandle" "()J" :ret :jlong :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget-wide this "Landroid/opengl/EGLObjectHandle;" "handle" "J"))))
(defjava "Landroid/opengl/EGLObjectHandle;" "hashCode" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-static "Ljava/lang/Long;" "hashCode" "(J)I"
        (dex-iget-wide this "Landroid/opengl/EGLObjectHandle;" "handle" "J")))))
(defjava-class "Landroid/opengl/EGLSurface;" :super "Landroid/opengl/EGLObjectHandle;" :access
  (:public)
  :source "android/opengl/EGLSurface.java")
(defjava "Landroid/opengl/EGLSurface;" "<init>" "(J)V" :ret :void :args
  ((handle :jlong))
  :access (:constructor)
  (block method (dex-invoke-direct this "Landroid/opengl/EGLObjectHandle;" "<init>" "(J)V" handle)))
(defjava "Landroid/opengl/EGLSurface;" "equals" "(Ljava/lang/Object;)Z" :ret :jboolean :args
  ((o :jobject))
  :access (:public)
  (let
    ((e 0))
    (block method
      (return-from method
        (b2i
          (and
            (let
              ((%object-1 o))
              (and
                (dex-if-nez (dex-instance-of %object-1 "Landroid/opengl/EGLSurface;"))
                (progn (setq e (dex-check-cast "Landroid/opengl/EGLSurface;" %object-1)) t)))
            (dex-if-eqz
              (dex-cmp-long
                (dex-invoke-virtual e "Landroid/opengl/EGLSurface;" "getNativeHandle" "()J")
                (dex-invoke-virtual this "Landroid/opengl/EGLSurface;" "getNativeHandle" "()J")))))))))
(defjava-class "Landroid/opengl/GLES20;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/opengl/GLES20.java")
(defjava-field "Landroid/opengl/GLES20;" "NO_INTS" "[J" :type :jarray :access (:private :static :final))
(defjava-field "Landroid/opengl/GLES20;" "NO_FLOATS" "[F" :type :jarray :access (:private :static :final))
(defjava-field "Landroid/opengl/GLES20;" "GL_GLES_PROTOTYPES" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/opengl/GLES20;" "GL_DEPTH_BUFFER_BIT" "I" :type :jint :access
  (:public :static :final)
  :value 256)
(defjava-field "Landroid/opengl/GLES20;" "GL_STENCIL_BUFFER_BIT" "I" :type :jint :access
  (:public :static :final)
  :value 1024)
(defjava-field "Landroid/opengl/GLES20;" "GL_COLOR_BUFFER_BIT" "I" :type :jint :access
  (:public :static :final)
  :value 16384)
(defjava-field "Landroid/opengl/GLES20;" "GL_FALSE" "I" :type :jint :access (:public :static :final) :value 0)
(defjava-field "Landroid/opengl/GLES20;" "GL_TRUE" "I" :type :jint :access (:public :static :final) :value 1)
(defjava-field "Landroid/opengl/GLES20;" "GL_POINTS" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/opengl/GLES20;" "GL_LINES" "I" :type :jint :access (:public :static :final) :value 1)
(defjava-field "Landroid/opengl/GLES20;" "GL_LINE_LOOP" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/opengl/GLES20;" "GL_LINE_STRIP" "I" :type :jint :access
  (:public :static :final)
  :value 3)
(defjava-field "Landroid/opengl/GLES20;" "GL_TRIANGLES" "I" :type :jint :access
  (:public :static :final)
  :value 4)
(defjava-field "Landroid/opengl/GLES20;" "GL_TRIANGLE_STRIP" "I" :type :jint :access
  (:public :static :final)
  :value 5)
(defjava-field "Landroid/opengl/GLES20;" "GL_TRIANGLE_FAN" "I" :type :jint :access
  (:public :static :final)
  :value 6)
(defjava-field "Landroid/opengl/GLES20;" "GL_ZERO" "I" :type :jint :access (:public :static :final) :value 0)
(defjava-field "Landroid/opengl/GLES20;" "GL_ONE" "I" :type :jint :access (:public :static :final) :value 1)
(defjava-field "Landroid/opengl/GLES20;" "GL_SRC_COLOR" "I" :type :jint :access
  (:public :static :final)
  :value 768)
(defjava-field "Landroid/opengl/GLES20;" "GL_ONE_MINUS_SRC_COLOR" "I" :type :jint :access
  (:public :static :final)
  :value 769)
(defjava-field "Landroid/opengl/GLES20;" "GL_SRC_ALPHA" "I" :type :jint :access
  (:public :static :final)
  :value 770)
(defjava-field "Landroid/opengl/GLES20;" "GL_ONE_MINUS_SRC_ALPHA" "I" :type :jint :access
  (:public :static :final)
  :value 771)
(defjava-field "Landroid/opengl/GLES20;" "GL_DST_ALPHA" "I" :type :jint :access
  (:public :static :final)
  :value 772)
(defjava-field "Landroid/opengl/GLES20;" "GL_ONE_MINUS_DST_ALPHA" "I" :type :jint :access
  (:public :static :final)
  :value 773)
(defjava-field "Landroid/opengl/GLES20;" "GL_DST_COLOR" "I" :type :jint :access
  (:public :static :final)
  :value 774)
(defjava-field "Landroid/opengl/GLES20;" "GL_ONE_MINUS_DST_COLOR" "I" :type :jint :access
  (:public :static :final)
  :value 775)
(defjava-field "Landroid/opengl/GLES20;" "GL_SRC_ALPHA_SATURATE" "I" :type :jint :access
  (:public :static :final)
  :value 776)
(defjava-field "Landroid/opengl/GLES20;" "GL_FUNC_ADD" "I" :type :jint :access
  (:public :static :final)
  :value 32774)
(defjava-field "Landroid/opengl/GLES20;" "GL_BLEND_EQUATION" "I" :type :jint :access
  (:public :static :final)
  :value 32777)
(defjava-field "Landroid/opengl/GLES20;" "GL_BLEND_EQUATION_RGB" "I" :type :jint :access
  (:public :static :final)
  :value 32777)
(defjava-field "Landroid/opengl/GLES20;" "GL_BLEND_EQUATION_ALPHA" "I" :type :jint :access
  (:public :static :final)
  :value 34877)
(defjava-field "Landroid/opengl/GLES20;" "GL_FUNC_SUBTRACT" "I" :type :jint :access
  (:public :static :final)
  :value 32778)
(defjava-field "Landroid/opengl/GLES20;" "GL_FUNC_REVERSE_SUBTRACT" "I" :type :jint :access
  (:public :static :final)
  :value 32779)
(defjava-field "Landroid/opengl/GLES20;" "GL_BLEND_DST_RGB" "I" :type :jint :access
  (:public :static :final)
  :value 32968)
(defjava-field "Landroid/opengl/GLES20;" "GL_BLEND_SRC_RGB" "I" :type :jint :access
  (:public :static :final)
  :value 32969)
(defjava-field "Landroid/opengl/GLES20;" "GL_BLEND_DST_ALPHA" "I" :type :jint :access
  (:public :static :final)
  :value 32970)
(defjava-field "Landroid/opengl/GLES20;" "GL_BLEND_SRC_ALPHA" "I" :type :jint :access
  (:public :static :final)
  :value 32971)
(defjava-field "Landroid/opengl/GLES20;" "GL_CONSTANT_COLOR" "I" :type :jint :access
  (:public :static :final)
  :value 32769)
(defjava-field "Landroid/opengl/GLES20;" "GL_ONE_MINUS_CONSTANT_COLOR" "I" :type :jint :access
  (:public :static :final)
  :value 32770)
(defjava-field "Landroid/opengl/GLES20;" "GL_CONSTANT_ALPHA" "I" :type :jint :access
  (:public :static :final)
  :value 32771)
(defjava-field "Landroid/opengl/GLES20;" "GL_ONE_MINUS_CONSTANT_ALPHA" "I" :type :jint :access
  (:public :static :final)
  :value 32772)
(defjava-field "Landroid/opengl/GLES20;" "GL_BLEND_COLOR" "I" :type :jint :access
  (:public :static :final)
  :value 32773)
(defjava-field "Landroid/opengl/GLES20;" "GL_ARRAY_BUFFER" "I" :type :jint :access
  (:public :static :final)
  :value 34962)
(defjava-field "Landroid/opengl/GLES20;" "GL_ELEMENT_ARRAY_BUFFER" "I" :type :jint :access
  (:public :static :final)
  :value 34963)
(defjava-field "Landroid/opengl/GLES20;" "GL_ARRAY_BUFFER_BINDING" "I" :type :jint :access
  (:public :static :final)
  :value 34964)
(defjava-field "Landroid/opengl/GLES20;" "GL_ELEMENT_ARRAY_BUFFER_BINDING" "I" :type :jint :access
  (:public :static :final)
  :value 34965)
(defjava-field "Landroid/opengl/GLES20;" "GL_STREAM_DRAW" "I" :type :jint :access
  (:public :static :final)
  :value 35040)
(defjava-field "Landroid/opengl/GLES20;" "GL_STATIC_DRAW" "I" :type :jint :access
  (:public :static :final)
  :value 35044)
(defjava-field "Landroid/opengl/GLES20;" "GL_DYNAMIC_DRAW" "I" :type :jint :access
  (:public :static :final)
  :value 35048)
(defjava-field "Landroid/opengl/GLES20;" "GL_BUFFER_SIZE" "I" :type :jint :access
  (:public :static :final)
  :value 34660)
(defjava-field "Landroid/opengl/GLES20;" "GL_BUFFER_USAGE" "I" :type :jint :access
  (:public :static :final)
  :value 34661)
(defjava-field "Landroid/opengl/GLES20;" "GL_CURRENT_VERTEX_ATTRIB" "I" :type :jint :access
  (:public :static :final)
  :value 34342)
(defjava-field "Landroid/opengl/GLES20;" "GL_FRONT" "I" :type :jint :access
  (:public :static :final)
  :value 1028)
(defjava-field "Landroid/opengl/GLES20;" "GL_BACK" "I" :type :jint :access
  (:public :static :final)
  :value 1029)
(defjava-field "Landroid/opengl/GLES20;" "GL_FRONT_AND_BACK" "I" :type :jint :access
  (:public :static :final)
  :value 1032)
(defjava-field "Landroid/opengl/GLES20;" "GL_TEXTURE_2D" "I" :type :jint :access
  (:public :static :final)
  :value 3553)
(defjava-field "Landroid/opengl/GLES20;" "GL_CULL_FACE" "I" :type :jint :access
  (:public :static :final)
  :value 2884)
(defjava-field "Landroid/opengl/GLES20;" "GL_BLEND" "I" :type :jint :access
  (:public :static :final)
  :value 3042)
(defjava-field "Landroid/opengl/GLES20;" "GL_DITHER" "I" :type :jint :access
  (:public :static :final)
  :value 3024)
(defjava-field "Landroid/opengl/GLES20;" "GL_STENCIL_TEST" "I" :type :jint :access
  (:public :static :final)
  :value 2960)
(defjava-field "Landroid/opengl/GLES20;" "GL_DEPTH_TEST" "I" :type :jint :access
  (:public :static :final)
  :value 2929)
(defjava-field "Landroid/opengl/GLES20;" "GL_SCISSOR_TEST" "I" :type :jint :access
  (:public :static :final)
  :value 3089)
(defjava-field "Landroid/opengl/GLES20;" "GL_POLYGON_OFFSET_FILL" "I" :type :jint :access
  (:public :static :final)
  :value 32823)
(defjava-field "Landroid/opengl/GLES20;" "GL_SAMPLE_ALPHA_TO_COVERAGE" "I" :type :jint :access
  (:public :static :final)
  :value 32926)
(defjava-field "Landroid/opengl/GLES20;" "GL_SAMPLE_COVERAGE" "I" :type :jint :access
  (:public :static :final)
  :value 32928)
(defjava-field "Landroid/opengl/GLES20;" "GL_NO_ERROR" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/opengl/GLES20;" "GL_INVALID_ENUM" "I" :type :jint :access
  (:public :static :final)
  :value 1280)
(defjava-field "Landroid/opengl/GLES20;" "GL_INVALID_VALUE" "I" :type :jint :access
  (:public :static :final)
  :value 1281)
(defjava-field "Landroid/opengl/GLES20;" "GL_INVALID_OPERATION" "I" :type :jint :access
  (:public :static :final)
  :value 1282)
(defjava-field "Landroid/opengl/GLES20;" "GL_OUT_OF_MEMORY" "I" :type :jint :access
  (:public :static :final)
  :value 1285)
(defjava-field "Landroid/opengl/GLES20;" "GL_CW" "I" :type :jint :access (:public :static :final) :value 2304)
(defjava-field "Landroid/opengl/GLES20;" "GL_CCW" "I" :type :jint :access
  (:public :static :final)
  :value 2305)
(defjava-field "Landroid/opengl/GLES20;" "GL_LINE_WIDTH" "I" :type :jint :access
  (:public :static :final)
  :value 2849)
(defjava-field "Landroid/opengl/GLES20;" "GL_ALIASED_POINT_SIZE_RANGE" "I" :type :jint :access
  (:public :static :final)
  :value 33901)
(defjava-field "Landroid/opengl/GLES20;" "GL_ALIASED_LINE_WIDTH_RANGE" "I" :type :jint :access
  (:public :static :final)
  :value 33902)
(defjava-field "Landroid/opengl/GLES20;" "GL_CULL_FACE_MODE" "I" :type :jint :access
  (:public :static :final)
  :value 2885)
(defjava-field "Landroid/opengl/GLES20;" "GL_FRONT_FACE" "I" :type :jint :access
  (:public :static :final)
  :value 2886)
(defjava-field "Landroid/opengl/GLES20;" "GL_DEPTH_RANGE" "I" :type :jint :access
  (:public :static :final)
  :value 2928)
(defjava-field "Landroid/opengl/GLES20;" "GL_DEPTH_WRITEMASK" "I" :type :jint :access
  (:public :static :final)
  :value 2930)
(defjava-field "Landroid/opengl/GLES20;" "GL_DEPTH_CLEAR_VALUE" "I" :type :jint :access
  (:public :static :final)
  :value 2931)
(defjava-field "Landroid/opengl/GLES20;" "GL_DEPTH_FUNC" "I" :type :jint :access
  (:public :static :final)
  :value 2932)
(defjava-field "Landroid/opengl/GLES20;" "GL_STENCIL_CLEAR_VALUE" "I" :type :jint :access
  (:public :static :final)
  :value 2961)
(defjava-field "Landroid/opengl/GLES20;" "GL_STENCIL_FUNC" "I" :type :jint :access
  (:public :static :final)
  :value 2962)
(defjava-field "Landroid/opengl/GLES20;" "GL_STENCIL_FAIL" "I" :type :jint :access
  (:public :static :final)
  :value 2964)
(defjava-field "Landroid/opengl/GLES20;" "GL_STENCIL_PASS_DEPTH_FAIL" "I" :type :jint :access
  (:public :static :final)
  :value 2965)
(defjava-field "Landroid/opengl/GLES20;" "GL_STENCIL_PASS_DEPTH_PASS" "I" :type :jint :access
  (:public :static :final)
  :value 2966)
(defjava-field "Landroid/opengl/GLES20;" "GL_STENCIL_REF" "I" :type :jint :access
  (:public :static :final)
  :value 2967)
(defjava-field "Landroid/opengl/GLES20;" "GL_STENCIL_VALUE_MASK" "I" :type :jint :access
  (:public :static :final)
  :value 2963)
(defjava-field "Landroid/opengl/GLES20;" "GL_STENCIL_WRITEMASK" "I" :type :jint :access
  (:public :static :final)
  :value 2968)
(defjava-field "Landroid/opengl/GLES20;" "GL_STENCIL_BACK_FUNC" "I" :type :jint :access
  (:public :static :final)
  :value 34816)
(defjava-field "Landroid/opengl/GLES20;" "GL_STENCIL_BACK_FAIL" "I" :type :jint :access
  (:public :static :final)
  :value 34817)
(defjava-field "Landroid/opengl/GLES20;" "GL_STENCIL_BACK_PASS_DEPTH_FAIL" "I" :type :jint :access
  (:public :static :final)
  :value 34818)
(defjava-field "Landroid/opengl/GLES20;" "GL_STENCIL_BACK_PASS_DEPTH_PASS" "I" :type :jint :access
  (:public :static :final)
  :value 34819)
(defjava-field "Landroid/opengl/GLES20;" "GL_STENCIL_BACK_REF" "I" :type :jint :access
  (:public :static :final)
  :value 36003)
(defjava-field "Landroid/opengl/GLES20;" "GL_STENCIL_BACK_VALUE_MASK" "I" :type :jint :access
  (:public :static :final)
  :value 36004)
(defjava-field "Landroid/opengl/GLES20;" "GL_STENCIL_BACK_WRITEMASK" "I" :type :jint :access
  (:public :static :final)
  :value 36005)
(defjava-field "Landroid/opengl/GLES20;" "GL_VIEWPORT" "I" :type :jint :access
  (:public :static :final)
  :value 2978)
(defjava-field "Landroid/opengl/GLES20;" "GL_SCISSOR_BOX" "I" :type :jint :access
  (:public :static :final)
  :value 3088)
(defjava-field "Landroid/opengl/GLES20;" "GL_COLOR_CLEAR_VALUE" "I" :type :jint :access
  (:public :static :final)
  :value 3106)
(defjava-field "Landroid/opengl/GLES20;" "GL_COLOR_WRITEMASK" "I" :type :jint :access
  (:public :static :final)
  :value 3107)
(defjava-field "Landroid/opengl/GLES20;" "GL_UNPACK_ALIGNMENT" "I" :type :jint :access
  (:public :static :final)
  :value 3317)
(defjava-field "Landroid/opengl/GLES20;" "GL_PACK_ALIGNMENT" "I" :type :jint :access
  (:public :static :final)
  :value 3333)
(defjava-field "Landroid/opengl/GLES20;" "GL_MAX_TEXTURE_SIZE" "I" :type :jint :access
  (:public :static :final)
  :value 3379)
(defjava-field "Landroid/opengl/GLES20;" "GL_MAX_VIEWPORT_DIMS" "I" :type :jint :access
  (:public :static :final)
  :value 3386)
(defjava-field "Landroid/opengl/GLES20;" "GL_SUBPIXEL_BITS" "I" :type :jint :access
  (:public :static :final)
  :value 3408)
(defjava-field "Landroid/opengl/GLES20;" "GL_RED_BITS" "I" :type :jint :access
  (:public :static :final)
  :value 3410)
(defjava-field "Landroid/opengl/GLES20;" "GL_GREEN_BITS" "I" :type :jint :access
  (:public :static :final)
  :value 3411)
(defjava-field "Landroid/opengl/GLES20;" "GL_BLUE_BITS" "I" :type :jint :access
  (:public :static :final)
  :value 3412)
(defjava-field "Landroid/opengl/GLES20;" "GL_ALPHA_BITS" "I" :type :jint :access
  (:public :static :final)
  :value 3413)
(defjava-field "Landroid/opengl/GLES20;" "GL_DEPTH_BITS" "I" :type :jint :access
  (:public :static :final)
  :value 3414)
(defjava-field "Landroid/opengl/GLES20;" "GL_STENCIL_BITS" "I" :type :jint :access
  (:public :static :final)
  :value 3415)
(defjava-field "Landroid/opengl/GLES20;" "GL_POLYGON_OFFSET_UNITS" "I" :type :jint :access
  (:public :static :final)
  :value 10752)
(defjava-field "Landroid/opengl/GLES20;" "GL_POLYGON_OFFSET_FACTOR" "I" :type :jint :access
  (:public :static :final)
  :value 32824)
(defjava-field "Landroid/opengl/GLES20;" "GL_TEXTURE_BINDING_2D" "I" :type :jint :access
  (:public :static :final)
  :value 32873)
(defjava-field "Landroid/opengl/GLES20;" "GL_SAMPLE_BUFFERS" "I" :type :jint :access
  (:public :static :final)
  :value 32936)
(defjava-field "Landroid/opengl/GLES20;" "GL_SAMPLES" "I" :type :jint :access
  (:public :static :final)
  :value 32937)
(defjava-field "Landroid/opengl/GLES20;" "GL_SAMPLE_COVERAGE_VALUE" "I" :type :jint :access
  (:public :static :final)
  :value 32938)
(defjava-field "Landroid/opengl/GLES20;" "GL_SAMPLE_COVERAGE_INVERT" "I" :type :jint :access
  (:public :static :final)
  :value 32939)
(defjava-field "Landroid/opengl/GLES20;" "GL_NUM_COMPRESSED_TEXTURE_FORMATS" "I" :type :jint :access
  (:public :static :final)
  :value 34466)
(defjava-field "Landroid/opengl/GLES20;" "GL_COMPRESSED_TEXTURE_FORMATS" "I" :type :jint :access
  (:public :static :final)
  :value 34467)
(defjava-field "Landroid/opengl/GLES20;" "GL_DONT_CARE" "I" :type :jint :access
  (:public :static :final)
  :value 4352)
(defjava-field "Landroid/opengl/GLES20;" "GL_FASTEST" "I" :type :jint :access
  (:public :static :final)
  :value 4353)
(defjava-field "Landroid/opengl/GLES20;" "GL_NICEST" "I" :type :jint :access
  (:public :static :final)
  :value 4354)
(defjava-field "Landroid/opengl/GLES20;" "GL_GENERATE_MIPMAP_HINT" "I" :type :jint :access
  (:public :static :final)
  :value 33170)
(defjava-field "Landroid/opengl/GLES20;" "GL_BYTE" "I" :type :jint :access
  (:public :static :final)
  :value 5120)
(defjava-field "Landroid/opengl/GLES20;" "GL_UNSIGNED_BYTE" "I" :type :jint :access
  (:public :static :final)
  :value 5121)
(defjava-field "Landroid/opengl/GLES20;" "GL_SHORT" "I" :type :jint :access
  (:public :static :final)
  :value 5122)
(defjava-field "Landroid/opengl/GLES20;" "GL_UNSIGNED_SHORT" "I" :type :jint :access
  (:public :static :final)
  :value 5123)
(defjava-field "Landroid/opengl/GLES20;" "GL_INT" "I" :type :jint :access
  (:public :static :final)
  :value 5124)
(defjava-field "Landroid/opengl/GLES20;" "GL_UNSIGNED_INT" "I" :type :jint :access
  (:public :static :final)
  :value 5125)
(defjava-field "Landroid/opengl/GLES20;" "GL_FLOAT" "I" :type :jint :access
  (:public :static :final)
  :value 5126)
(defjava-field "Landroid/opengl/GLES20;" "GL_FIXED" "I" :type :jint :access
  (:public :static :final)
  :value 5132)
(defjava-field "Landroid/opengl/GLES20;" "GL_DEPTH_COMPONENT" "I" :type :jint :access
  (:public :static :final)
  :value 6402)
(defjava-field "Landroid/opengl/GLES20;" "GL_ALPHA" "I" :type :jint :access
  (:public :static :final)
  :value 6406)
(defjava-field "Landroid/opengl/GLES20;" "GL_RGB" "I" :type :jint :access
  (:public :static :final)
  :value 6407)
(defjava-field "Landroid/opengl/GLES20;" "GL_RGBA" "I" :type :jint :access
  (:public :static :final)
  :value 6408)
(defjava-field "Landroid/opengl/GLES20;" "GL_LUMINANCE" "I" :type :jint :access
  (:public :static :final)
  :value 6409)
(defjava-field "Landroid/opengl/GLES20;" "GL_LUMINANCE_ALPHA" "I" :type :jint :access
  (:public :static :final)
  :value 6410)
(defjava-field "Landroid/opengl/GLES20;" "GL_UNSIGNED_SHORT_4_4_4_4" "I" :type :jint :access
  (:public :static :final)
  :value 32819)
(defjava-field "Landroid/opengl/GLES20;" "GL_UNSIGNED_SHORT_5_5_5_1" "I" :type :jint :access
  (:public :static :final)
  :value 32820)
(defjava-field "Landroid/opengl/GLES20;" "GL_UNSIGNED_SHORT_5_6_5" "I" :type :jint :access
  (:public :static :final)
  :value 33635)
(defjava-field "Landroid/opengl/GLES20;" "GL_FRAGMENT_SHADER" "I" :type :jint :access
  (:public :static :final)
  :value 35632)
(defjava-field "Landroid/opengl/GLES20;" "GL_VERTEX_SHADER" "I" :type :jint :access
  (:public :static :final)
  :value 35633)
(defjava-field "Landroid/opengl/GLES20;" "GL_MAX_VERTEX_ATTRIBS" "I" :type :jint :access
  (:public :static :final)
  :value 34921)
(defjava-field "Landroid/opengl/GLES20;" "GL_MAX_VERTEX_UNIFORM_VECTORS" "I" :type :jint :access
  (:public :static :final)
  :value 36347)
(defjava-field "Landroid/opengl/GLES20;" "GL_MAX_VARYING_VECTORS" "I" :type :jint :access
  (:public :static :final)
  :value 36348)
(defjava-field "Landroid/opengl/GLES20;" "GL_MAX_COMBINED_TEXTURE_IMAGE_UNITS" "I" :type :jint :access
  (:public :static :final)
  :value 35661)
(defjava-field "Landroid/opengl/GLES20;" "GL_MAX_VERTEX_TEXTURE_IMAGE_UNITS" "I" :type :jint :access
  (:public :static :final)
  :value 35660)
(defjava-field "Landroid/opengl/GLES20;" "GL_MAX_TEXTURE_IMAGE_UNITS" "I" :type :jint :access
  (:public :static :final)
  :value 34930)
(defjava-field "Landroid/opengl/GLES20;" "GL_MAX_FRAGMENT_UNIFORM_VECTORS" "I" :type :jint :access
  (:public :static :final)
  :value 36349)
(defjava-field "Landroid/opengl/GLES20;" "GL_SHADER_TYPE" "I" :type :jint :access
  (:public :static :final)
  :value 35663)
(defjava-field "Landroid/opengl/GLES20;" "GL_DELETE_STATUS" "I" :type :jint :access
  (:public :static :final)
  :value 35712)
(defjava-field "Landroid/opengl/GLES20;" "GL_LINK_STATUS" "I" :type :jint :access
  (:public :static :final)
  :value 35714)
(defjava-field "Landroid/opengl/GLES20;" "GL_VALIDATE_STATUS" "I" :type :jint :access
  (:public :static :final)
  :value 35715)
(defjava-field "Landroid/opengl/GLES20;" "GL_ATTACHED_SHADERS" "I" :type :jint :access
  (:public :static :final)
  :value 35717)
(defjava-field "Landroid/opengl/GLES20;" "GL_ACTIVE_UNIFORMS" "I" :type :jint :access
  (:public :static :final)
  :value 35718)
(defjava-field "Landroid/opengl/GLES20;" "GL_ACTIVE_UNIFORM_MAX_LENGTH" "I" :type :jint :access
  (:public :static :final)
  :value 35719)
(defjava-field "Landroid/opengl/GLES20;" "GL_ACTIVE_ATTRIBUTES" "I" :type :jint :access
  (:public :static :final)
  :value 35721)
(defjava-field "Landroid/opengl/GLES20;" "GL_ACTIVE_ATTRIBUTE_MAX_LENGTH" "I" :type :jint :access
  (:public :static :final)
  :value 35722)
(defjava-field "Landroid/opengl/GLES20;" "GL_SHADING_LANGUAGE_VERSION" "I" :type :jint :access
  (:public :static :final)
  :value 35724)
(defjava-field "Landroid/opengl/GLES20;" "GL_CURRENT_PROGRAM" "I" :type :jint :access
  (:public :static :final)
  :value 35725)
(defjava-field "Landroid/opengl/GLES20;" "GL_NEVER" "I" :type :jint :access
  (:public :static :final)
  :value 512)
(defjava-field "Landroid/opengl/GLES20;" "GL_LESS" "I" :type :jint :access
  (:public :static :final)
  :value 513)
(defjava-field "Landroid/opengl/GLES20;" "GL_EQUAL" "I" :type :jint :access
  (:public :static :final)
  :value 514)
(defjava-field "Landroid/opengl/GLES20;" "GL_LEQUAL" "I" :type :jint :access
  (:public :static :final)
  :value 515)
(defjava-field "Landroid/opengl/GLES20;" "GL_GREATER" "I" :type :jint :access
  (:public :static :final)
  :value 516)
(defjava-field "Landroid/opengl/GLES20;" "GL_NOTEQUAL" "I" :type :jint :access
  (:public :static :final)
  :value 517)
(defjava-field "Landroid/opengl/GLES20;" "GL_GEQUAL" "I" :type :jint :access
  (:public :static :final)
  :value 518)
(defjava-field "Landroid/opengl/GLES20;" "GL_ALWAYS" "I" :type :jint :access
  (:public :static :final)
  :value 519)
(defjava-field "Landroid/opengl/GLES20;" "GL_KEEP" "I" :type :jint :access
  (:public :static :final)
  :value 7680)
(defjava-field "Landroid/opengl/GLES20;" "GL_REPLACE" "I" :type :jint :access
  (:public :static :final)
  :value 7681)
(defjava-field "Landroid/opengl/GLES20;" "GL_INCR" "I" :type :jint :access
  (:public :static :final)
  :value 7682)
(defjava-field "Landroid/opengl/GLES20;" "GL_DECR" "I" :type :jint :access
  (:public :static :final)
  :value 7683)
(defjava-field "Landroid/opengl/GLES20;" "GL_INVERT" "I" :type :jint :access
  (:public :static :final)
  :value 5386)
(defjava-field "Landroid/opengl/GLES20;" "GL_INCR_WRAP" "I" :type :jint :access
  (:public :static :final)
  :value 34055)
(defjava-field "Landroid/opengl/GLES20;" "GL_DECR_WRAP" "I" :type :jint :access
  (:public :static :final)
  :value 34056)
(defjava-field "Landroid/opengl/GLES20;" "GL_VENDOR" "I" :type :jint :access
  (:public :static :final)
  :value 7936)
(defjava-field "Landroid/opengl/GLES20;" "GL_RENDERER" "I" :type :jint :access
  (:public :static :final)
  :value 7937)
(defjava-field "Landroid/opengl/GLES20;" "GL_VERSION" "I" :type :jint :access
  (:public :static :final)
  :value 7938)
(defjava-field "Landroid/opengl/GLES20;" "GL_EXTENSIONS" "I" :type :jint :access
  (:public :static :final)
  :value 7939)
(defjava-field "Landroid/opengl/GLES20;" "GL_NEAREST" "I" :type :jint :access
  (:public :static :final)
  :value 9728)
(defjava-field "Landroid/opengl/GLES20;" "GL_LINEAR" "I" :type :jint :access
  (:public :static :final)
  :value 9729)
(defjava-field "Landroid/opengl/GLES20;" "GL_NEAREST_MIPMAP_NEAREST" "I" :type :jint :access
  (:public :static :final)
  :value 9984)
(defjava-field "Landroid/opengl/GLES20;" "GL_LINEAR_MIPMAP_NEAREST" "I" :type :jint :access
  (:public :static :final)
  :value 9985)
(defjava-field "Landroid/opengl/GLES20;" "GL_NEAREST_MIPMAP_LINEAR" "I" :type :jint :access
  (:public :static :final)
  :value 9986)
(defjava-field "Landroid/opengl/GLES20;" "GL_LINEAR_MIPMAP_LINEAR" "I" :type :jint :access
  (:public :static :final)
  :value 9987)
(defjava-field "Landroid/opengl/GLES20;" "GL_TEXTURE_MAG_FILTER" "I" :type :jint :access
  (:public :static :final)
  :value 10240)
(defjava-field "Landroid/opengl/GLES20;" "GL_TEXTURE_MIN_FILTER" "I" :type :jint :access
  (:public :static :final)
  :value 10241)
(defjava-field "Landroid/opengl/GLES20;" "GL_TEXTURE_WRAP_S" "I" :type :jint :access
  (:public :static :final)
  :value 10242)
(defjava-field "Landroid/opengl/GLES20;" "GL_TEXTURE_WRAP_T" "I" :type :jint :access
  (:public :static :final)
  :value 10243)
(defjava-field "Landroid/opengl/GLES20;" "GL_TEXTURE" "I" :type :jint :access
  (:public :static :final)
  :value 5890)
(defjava-field "Landroid/opengl/GLES20;" "GL_TEXTURE_CUBE_MAP" "I" :type :jint :access
  (:public :static :final)
  :value 34067)
(defjava-field "Landroid/opengl/GLES20;" "GL_TEXTURE_BINDING_CUBE_MAP" "I" :type :jint :access
  (:public :static :final)
  :value 34068)
(defjava-field "Landroid/opengl/GLES20;" "GL_TEXTURE_CUBE_MAP_POSITIVE_X" "I" :type :jint :access
  (:public :static :final)
  :value 34069)
(defjava-field "Landroid/opengl/GLES20;" "GL_TEXTURE_CUBE_MAP_NEGATIVE_X" "I" :type :jint :access
  (:public :static :final)
  :value 34070)
(defjava-field "Landroid/opengl/GLES20;" "GL_TEXTURE_CUBE_MAP_POSITIVE_Y" "I" :type :jint :access
  (:public :static :final)
  :value 34071)
(defjava-field "Landroid/opengl/GLES20;" "GL_TEXTURE_CUBE_MAP_NEGATIVE_Y" "I" :type :jint :access
  (:public :static :final)
  :value 34072)
(defjava-field "Landroid/opengl/GLES20;" "GL_TEXTURE_CUBE_MAP_POSITIVE_Z" "I" :type :jint :access
  (:public :static :final)
  :value 34073)
(defjava-field "Landroid/opengl/GLES20;" "GL_TEXTURE_CUBE_MAP_NEGATIVE_Z" "I" :type :jint :access
  (:public :static :final)
  :value 34074)
(defjava-field "Landroid/opengl/GLES20;" "GL_MAX_CUBE_MAP_TEXTURE_SIZE" "I" :type :jint :access
  (:public :static :final)
  :value 34076)
(defjava-field "Landroid/opengl/GLES20;" "GL_TEXTURE0" "I" :type :jint :access
  (:public :static :final)
  :value 33984)
(defjava-field "Landroid/opengl/GLES20;" "GL_TEXTURE1" "I" :type :jint :access
  (:public :static :final)
  :value 33985)
(defjava-field "Landroid/opengl/GLES20;" "GL_TEXTURE2" "I" :type :jint :access
  (:public :static :final)
  :value 33986)
(defjava-field "Landroid/opengl/GLES20;" "GL_TEXTURE3" "I" :type :jint :access
  (:public :static :final)
  :value 33987)
(defjava-field "Landroid/opengl/GLES20;" "GL_TEXTURE4" "I" :type :jint :access
  (:public :static :final)
  :value 33988)
(defjava-field "Landroid/opengl/GLES20;" "GL_TEXTURE5" "I" :type :jint :access
  (:public :static :final)
  :value 33989)
(defjava-field "Landroid/opengl/GLES20;" "GL_TEXTURE6" "I" :type :jint :access
  (:public :static :final)
  :value 33990)
(defjava-field "Landroid/opengl/GLES20;" "GL_TEXTURE7" "I" :type :jint :access
  (:public :static :final)
  :value 33991)
(defjava-field "Landroid/opengl/GLES20;" "GL_TEXTURE8" "I" :type :jint :access
  (:public :static :final)
  :value 33992)
(defjava-field "Landroid/opengl/GLES20;" "GL_TEXTURE9" "I" :type :jint :access
  (:public :static :final)
  :value 33993)
(defjava-field "Landroid/opengl/GLES20;" "GL_TEXTURE10" "I" :type :jint :access
  (:public :static :final)
  :value 33994)
(defjava-field "Landroid/opengl/GLES20;" "GL_TEXTURE11" "I" :type :jint :access
  (:public :static :final)
  :value 33995)
(defjava-field "Landroid/opengl/GLES20;" "GL_TEXTURE12" "I" :type :jint :access
  (:public :static :final)
  :value 33996)
(defjava-field "Landroid/opengl/GLES20;" "GL_TEXTURE13" "I" :type :jint :access
  (:public :static :final)
  :value 33997)
(defjava-field "Landroid/opengl/GLES20;" "GL_TEXTURE14" "I" :type :jint :access
  (:public :static :final)
  :value 33998)
(defjava-field "Landroid/opengl/GLES20;" "GL_TEXTURE15" "I" :type :jint :access
  (:public :static :final)
  :value 33999)
(defjava-field "Landroid/opengl/GLES20;" "GL_TEXTURE16" "I" :type :jint :access
  (:public :static :final)
  :value 34000)
(defjava-field "Landroid/opengl/GLES20;" "GL_TEXTURE17" "I" :type :jint :access
  (:public :static :final)
  :value 34001)
(defjava-field "Landroid/opengl/GLES20;" "GL_TEXTURE18" "I" :type :jint :access
  (:public :static :final)
  :value 34002)
(defjava-field "Landroid/opengl/GLES20;" "GL_TEXTURE19" "I" :type :jint :access
  (:public :static :final)
  :value 34003)
(defjava-field "Landroid/opengl/GLES20;" "GL_TEXTURE20" "I" :type :jint :access
  (:public :static :final)
  :value 34004)
(defjava-field "Landroid/opengl/GLES20;" "GL_TEXTURE21" "I" :type :jint :access
  (:public :static :final)
  :value 34005)
(defjava-field "Landroid/opengl/GLES20;" "GL_TEXTURE22" "I" :type :jint :access
  (:public :static :final)
  :value 34006)
(defjava-field "Landroid/opengl/GLES20;" "GL_TEXTURE23" "I" :type :jint :access
  (:public :static :final)
  :value 34007)
(defjava-field "Landroid/opengl/GLES20;" "GL_TEXTURE24" "I" :type :jint :access
  (:public :static :final)
  :value 34008)
(defjava-field "Landroid/opengl/GLES20;" "GL_TEXTURE25" "I" :type :jint :access
  (:public :static :final)
  :value 34009)
(defjava-field "Landroid/opengl/GLES20;" "GL_TEXTURE26" "I" :type :jint :access
  (:public :static :final)
  :value 34010)
(defjava-field "Landroid/opengl/GLES20;" "GL_TEXTURE27" "I" :type :jint :access
  (:public :static :final)
  :value 34011)
(defjava-field "Landroid/opengl/GLES20;" "GL_TEXTURE28" "I" :type :jint :access
  (:public :static :final)
  :value 34012)
(defjava-field "Landroid/opengl/GLES20;" "GL_TEXTURE29" "I" :type :jint :access
  (:public :static :final)
  :value 34013)
(defjava-field "Landroid/opengl/GLES20;" "GL_TEXTURE30" "I" :type :jint :access
  (:public :static :final)
  :value 34014)
(defjava-field "Landroid/opengl/GLES20;" "GL_TEXTURE31" "I" :type :jint :access
  (:public :static :final)
  :value 34015)
(defjava-field "Landroid/opengl/GLES20;" "GL_ACTIVE_TEXTURE" "I" :type :jint :access
  (:public :static :final)
  :value 34016)
(defjava-field "Landroid/opengl/GLES20;" "GL_REPEAT" "I" :type :jint :access
  (:public :static :final)
  :value 10497)
(defjava-field "Landroid/opengl/GLES20;" "GL_CLAMP_TO_EDGE" "I" :type :jint :access
  (:public :static :final)
  :value 33071)
(defjava-field "Landroid/opengl/GLES20;" "GL_MIRRORED_REPEAT" "I" :type :jint :access
  (:public :static :final)
  :value 33648)
(defjava-field "Landroid/opengl/GLES20;" "GL_FLOAT_VEC2" "I" :type :jint :access
  (:public :static :final)
  :value 35664)
(defjava-field "Landroid/opengl/GLES20;" "GL_FLOAT_VEC3" "I" :type :jint :access
  (:public :static :final)
  :value 35665)
(defjava-field "Landroid/opengl/GLES20;" "GL_FLOAT_VEC4" "I" :type :jint :access
  (:public :static :final)
  :value 35666)
(defjava-field "Landroid/opengl/GLES20;" "GL_INT_VEC2" "I" :type :jint :access
  (:public :static :final)
  :value 35667)
(defjava-field "Landroid/opengl/GLES20;" "GL_INT_VEC3" "I" :type :jint :access
  (:public :static :final)
  :value 35668)
(defjava-field "Landroid/opengl/GLES20;" "GL_INT_VEC4" "I" :type :jint :access
  (:public :static :final)
  :value 35669)
(defjava-field "Landroid/opengl/GLES20;" "GL_BOOL" "I" :type :jint :access
  (:public :static :final)
  :value 35670)
(defjava-field "Landroid/opengl/GLES20;" "GL_BOOL_VEC2" "I" :type :jint :access
  (:public :static :final)
  :value 35671)
(defjava-field "Landroid/opengl/GLES20;" "GL_BOOL_VEC3" "I" :type :jint :access
  (:public :static :final)
  :value 35672)
(defjava-field "Landroid/opengl/GLES20;" "GL_BOOL_VEC4" "I" :type :jint :access
  (:public :static :final)
  :value 35673)
(defjava-field "Landroid/opengl/GLES20;" "GL_FLOAT_MAT2" "I" :type :jint :access
  (:public :static :final)
  :value 35674)
(defjava-field "Landroid/opengl/GLES20;" "GL_FLOAT_MAT3" "I" :type :jint :access
  (:public :static :final)
  :value 35675)
(defjava-field "Landroid/opengl/GLES20;" "GL_FLOAT_MAT4" "I" :type :jint :access
  (:public :static :final)
  :value 35676)
(defjava-field "Landroid/opengl/GLES20;" "GL_SAMPLER_2D" "I" :type :jint :access
  (:public :static :final)
  :value 35678)
(defjava-field "Landroid/opengl/GLES20;" "GL_SAMPLER_CUBE" "I" :type :jint :access
  (:public :static :final)
  :value 35680)
(defjava-field "Landroid/opengl/GLES20;" "GL_VERTEX_ATTRIB_ARRAY_ENABLED" "I" :type :jint :access
  (:public :static :final)
  :value 34338)
(defjava-field "Landroid/opengl/GLES20;" "GL_VERTEX_ATTRIB_ARRAY_SIZE" "I" :type :jint :access
  (:public :static :final)
  :value 34339)
(defjava-field "Landroid/opengl/GLES20;" "GL_VERTEX_ATTRIB_ARRAY_STRIDE" "I" :type :jint :access
  (:public :static :final)
  :value 34340)
(defjava-field "Landroid/opengl/GLES20;" "GL_VERTEX_ATTRIB_ARRAY_TYPE" "I" :type :jint :access
  (:public :static :final)
  :value 34341)
(defjava-field "Landroid/opengl/GLES20;" "GL_VERTEX_ATTRIB_ARRAY_NORMALIZED" "I" :type :jint :access
  (:public :static :final)
  :value 34922)
(defjava-field "Landroid/opengl/GLES20;" "GL_VERTEX_ATTRIB_ARRAY_POINTER" "I" :type :jint :access
  (:public :static :final)
  :value 34373)
(defjava-field "Landroid/opengl/GLES20;" "GL_VERTEX_ATTRIB_ARRAY_BUFFER_BINDING" "I" :type :jint :access
  (:public :static :final)
  :value 34975)
(defjava-field "Landroid/opengl/GLES20;" "GL_IMPLEMENTATION_COLOR_READ_TYPE" "I" :type :jint :access
  (:public :static :final)
  :value 35738)
(defjava-field "Landroid/opengl/GLES20;" "GL_IMPLEMENTATION_COLOR_READ_FORMAT" "I" :type :jint :access
  (:public :static :final)
  :value 35739)
(defjava-field "Landroid/opengl/GLES20;" "GL_COMPILE_STATUS" "I" :type :jint :access
  (:public :static :final)
  :value 35713)
(defjava-field "Landroid/opengl/GLES20;" "GL_INFO_LOG_LENGTH" "I" :type :jint :access
  (:public :static :final)
  :value 35716)
(defjava-field "Landroid/opengl/GLES20;" "GL_SHADER_SOURCE_LENGTH" "I" :type :jint :access
  (:public :static :final)
  :value 35720)
(defjava-field "Landroid/opengl/GLES20;" "GL_SHADER_COMPILER" "I" :type :jint :access
  (:public :static :final)
  :value 36346)
(defjava-field "Landroid/opengl/GLES20;" "GL_SHADER_BINARY_FORMATS" "I" :type :jint :access
  (:public :static :final)
  :value 36344)
(defjava-field "Landroid/opengl/GLES20;" "GL_NUM_SHADER_BINARY_FORMATS" "I" :type :jint :access
  (:public :static :final)
  :value 36345)
(defjava-field "Landroid/opengl/GLES20;" "GL_LOW_FLOAT" "I" :type :jint :access
  (:public :static :final)
  :value 36336)
(defjava-field "Landroid/opengl/GLES20;" "GL_MEDIUM_FLOAT" "I" :type :jint :access
  (:public :static :final)
  :value 36337)
(defjava-field "Landroid/opengl/GLES20;" "GL_HIGH_FLOAT" "I" :type :jint :access
  (:public :static :final)
  :value 36338)
(defjava-field "Landroid/opengl/GLES20;" "GL_LOW_INT" "I" :type :jint :access
  (:public :static :final)
  :value 36339)
(defjava-field "Landroid/opengl/GLES20;" "GL_MEDIUM_INT" "I" :type :jint :access
  (:public :static :final)
  :value 36340)
(defjava-field "Landroid/opengl/GLES20;" "GL_HIGH_INT" "I" :type :jint :access
  (:public :static :final)
  :value 36341)
(defjava-field "Landroid/opengl/GLES20;" "GL_FRAMEBUFFER" "I" :type :jint :access
  (:public :static :final)
  :value 36160)
(defjava-field "Landroid/opengl/GLES20;" "GL_RENDERBUFFER" "I" :type :jint :access
  (:public :static :final)
  :value 36161)
(defjava-field "Landroid/opengl/GLES20;" "GL_RGBA4" "I" :type :jint :access
  (:public :static :final)
  :value 32854)
(defjava-field "Landroid/opengl/GLES20;" "GL_RGB5_A1" "I" :type :jint :access
  (:public :static :final)
  :value 32855)
(defjava-field "Landroid/opengl/GLES20;" "GL_RGB565" "I" :type :jint :access
  (:public :static :final)
  :value 36194)
(defjava-field "Landroid/opengl/GLES20;" "GL_DEPTH_COMPONENT16" "I" :type :jint :access
  (:public :static :final)
  :value 33189)
(defjava-field "Landroid/opengl/GLES20;" "GL_STENCIL_INDEX8" "I" :type :jint :access
  (:public :static :final)
  :value 36168)
(defjava-field "Landroid/opengl/GLES20;" "GL_RENDERBUFFER_WIDTH" "I" :type :jint :access
  (:public :static :final)
  :value 36162)
(defjava-field "Landroid/opengl/GLES20;" "GL_RENDERBUFFER_HEIGHT" "I" :type :jint :access
  (:public :static :final)
  :value 36163)
(defjava-field "Landroid/opengl/GLES20;" "GL_RENDERBUFFER_INTERNAL_FORMAT" "I" :type :jint :access
  (:public :static :final)
  :value 36164)
(defjava-field "Landroid/opengl/GLES20;" "GL_RENDERBUFFER_RED_SIZE" "I" :type :jint :access
  (:public :static :final)
  :value 36176)
(defjava-field "Landroid/opengl/GLES20;" "GL_RENDERBUFFER_GREEN_SIZE" "I" :type :jint :access
  (:public :static :final)
  :value 36177)
(defjava-field "Landroid/opengl/GLES20;" "GL_RENDERBUFFER_BLUE_SIZE" "I" :type :jint :access
  (:public :static :final)
  :value 36178)
(defjava-field "Landroid/opengl/GLES20;" "GL_RENDERBUFFER_ALPHA_SIZE" "I" :type :jint :access
  (:public :static :final)
  :value 36179)
(defjava-field "Landroid/opengl/GLES20;" "GL_RENDERBUFFER_DEPTH_SIZE" "I" :type :jint :access
  (:public :static :final)
  :value 36180)
(defjava-field "Landroid/opengl/GLES20;" "GL_RENDERBUFFER_STENCIL_SIZE" "I" :type :jint :access
  (:public :static :final)
  :value 36181)
(defjava-field "Landroid/opengl/GLES20;" "GL_FRAMEBUFFER_ATTACHMENT_OBJECT_TYPE" "I" :type :jint :access
  (:public :static :final)
  :value 36048)
(defjava-field "Landroid/opengl/GLES20;" "GL_FRAMEBUFFER_ATTACHMENT_OBJECT_NAME" "I" :type :jint :access
  (:public :static :final)
  :value 36049)
(defjava-field "Landroid/opengl/GLES20;" "GL_FRAMEBUFFER_ATTACHMENT_TEXTURE_LEVEL" "I" :type :jint :access
  (:public :static :final)
  :value 36050)
(defjava-field "Landroid/opengl/GLES20;" "GL_FRAMEBUFFER_ATTACHMENT_TEXTURE_CUBE_MAP_FACE" "I" :type :jint
  :access (:public :static :final)
  :value 36051)
(defjava-field "Landroid/opengl/GLES20;" "GL_COLOR_ATTACHMENT0" "I" :type :jint :access
  (:public :static :final)
  :value 36064)
(defjava-field "Landroid/opengl/GLES20;" "GL_DEPTH_ATTACHMENT" "I" :type :jint :access
  (:public :static :final)
  :value 36096)
(defjava-field "Landroid/opengl/GLES20;" "GL_STENCIL_ATTACHMENT" "I" :type :jint :access
  (:public :static :final)
  :value 36128)
(defjava-field "Landroid/opengl/GLES20;" "GL_NONE" "I" :type :jint :access (:public :static :final) :value 0)
(defjava-field "Landroid/opengl/GLES20;" "GL_FRAMEBUFFER_COMPLETE" "I" :type :jint :access
  (:public :static :final)
  :value 36053)
(defjava-field "Landroid/opengl/GLES20;" "GL_FRAMEBUFFER_INCOMPLETE_ATTACHMENT" "I" :type :jint :access
  (:public :static :final)
  :value 36054)
(defjava-field "Landroid/opengl/GLES20;" "GL_FRAMEBUFFER_INCOMPLETE_MISSING_ATTACHMENT" "I" :type :jint :access
  (:public :static :final)
  :value 36055)
(defjava-field "Landroid/opengl/GLES20;" "GL_FRAMEBUFFER_INCOMPLETE_DIMENSIONS" "I" :type :jint :access
  (:public :static :final)
  :value 36057)
(defjava-field "Landroid/opengl/GLES20;" "GL_FRAMEBUFFER_UNSUPPORTED" "I" :type :jint :access
  (:public :static :final)
  :value 36061)
(defjava-field "Landroid/opengl/GLES20;" "GL_FRAMEBUFFER_BINDING" "I" :type :jint :access
  (:public :static :final)
  :value 36006)
(defjava-field "Landroid/opengl/GLES20;" "GL_RENDERBUFFER_BINDING" "I" :type :jint :access
  (:public :static :final)
  :value 36007)
(defjava-field "Landroid/opengl/GLES20;" "GL_MAX_RENDERBUFFER_SIZE" "I" :type :jint :access
  (:public :static :final)
  :value 34024)
(defjava-field "Landroid/opengl/GLES20;" "GL_INVALID_FRAMEBUFFER_OPERATION" "I" :type :jint :access
  (:public :static :final)
  :value 1286)
(defjava "Landroid/opengl/GLES20;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/opengl/GLES20;" "glShaderSource" "(ILjava/lang/String;)V" :ret :void :args
  ((shader :jint) (string :jstring))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glShaderSource")
      (dex-const-string "iiSi")
      (let
        ((%array-1 (dex-new-array "[J" 3)))
        (dex-aput-wide %array-1 0 (dex-int-to-long shader))
        (dex-aput-wide %array-1 1 (dex-int-to-long 1))
        (dex-aput-wide %array-1 2 (dex-int-to-long 0))
        %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      (let ((%array-2 (dex-new-array "[Ljava/lang/Object;" 1))) (dex-aput-object %array-2 0 string) %array-2)
      (let ((%array-3 (dex-new-array "[I" 1))) (dex-aput %array-3 0 0) %array-3))))
(defjava "Landroid/opengl/GLES20;" "glGetString" "(I)Ljava/lang/String;" :ret :jstring :args
  ((name :jint))
  :access (:public :static)
  (block method
    (return-from method (dex-invoke-static "Lsnx/android/opengl/Gles;" "string" "(I)Ljava/lang/String;" name))))
(defjava "Landroid/opengl/GLES20;" "glGetShaderInfoLog" "(I)Ljava/lang/String;" :ret :jstring :args
  ((shader :jint))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/opengl/GLES20;" "infoLog"
        "(Ljava/lang/String;Ljava/lang/String;I)Ljava/lang/String;"
        (dex-const-string "glGetShaderiv")
        (dex-const-string "glGetShaderInfoLog")
        shader))))
(defjava "Landroid/opengl/GLES20;" "glGetProgramInfoLog" "(I)Ljava/lang/String;" :ret :jstring :args
  ((program :jint))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/opengl/GLES20;" "infoLog"
        "(Ljava/lang/String;Ljava/lang/String;I)Ljava/lang/String;"
        (dex-const-string "glGetProgramiv")
        (dex-const-string "glGetProgramInfoLog")
        program))))
(defjava "Landroid/opengl/GLES20;" "infoLog" "(Ljava/lang/String;Ljava/lang/String;I)Ljava/lang/String;" :ret
  :jstring :args
  ((query :jstring) (get :jstring) (object :jint))
  :access (:private :static)
  (block method
    (let
      ((length (dex-new-array "[I" 1)))
      (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
        "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
        query
        (dex-const-string "iip")
        (let
          ((%array-1 (dex-new-array "[J" 2)))
          (dex-aput-wide %array-1 0 (dex-int-to-long object))
          (dex-aput-wide %array-1 1
            (dex-int-to-long (dex-sget "Landroid/opengl/GLES20;" "GL_INFO_LOG_LENGTH" "I")))
          %array-1)
        (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
        (let
          ((%array-2 (dex-new-array "[Ljava/lang/Object;" 1)))
          (dex-aput-object %array-2 0 length)
          %array-2)
        (let ((%array-3 (dex-new-array "[I" 1))) (dex-aput %array-3 0 0) %array-3))
      (when (dex-if-lez (dex-aget length 0)) (return-from method (dex-const-string "")))
      (let
        ((text (dex-new-array "[B" (dex-aget length 0))))
        (let
          ((written (dex-new-array "[I" 1)))
          (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
            "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
            get
            (dex-const-string "iipp")
            (let
              ((%array-4 (dex-new-array "[J" 2)))
              (dex-aput-wide %array-4 0 (dex-int-to-long object))
              (dex-aput-wide %array-4 1 (dex-int-to-long (dex-aget length 0)))
              %array-4)
            (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
            (let
              ((%array-5 (dex-new-array "[Ljava/lang/Object;" 2)))
              (dex-aput-object %array-5 0 written)
              (dex-aput-object %array-5 1 text)
              %array-5)
            (let ((%array-6 (dex-new-array "[I" 2))) (dex-aput %array-6 0 0) (dex-aput %array-6 1 0) %array-6))
          (let
            ((n (dex-invoke-static "Ljava/lang/Math;" "max" "(II)I" 0 (dex-invoke-static "Ljava/lang/Math;" "min" "(II)I" (dex-aget written 0) (dex-array-length text)))))
            (return-from method
              (let
                ((%new-7 (dex-new-instance "Ljava/lang/String;")))
                (dex-invoke-direct %new-7 "Ljava/lang/String;" "<init>" "([BIILjava/nio/charset/Charset;)V"
                  text
                  0
                  n
                  (dex-sget-object "Ljava/nio/charset/StandardCharsets;" "UTF_8" "Ljava/nio/charset/Charset;"))
                %new-7))))))))
(defjava "Landroid/opengl/GLES20;" "glActiveTexture" "(I)V" :ret :void :args
  ((a0 :jint))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glActiveTexture")
      (dex-const-string "i")
      (let ((%array-1 (dex-new-array "[J" 1))) (dex-aput-wide %array-1 0 (dex-int-to-long a0)) %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      0
      0)))
(defjava "Landroid/opengl/GLES20;" "glAttachShader" "(II)V" :ret :void :args
  ((a0 :jint) (a1 :jint))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glAttachShader")
      (dex-const-string "ii")
      (let
        ((%array-1 (dex-new-array "[J" 2)))
        (dex-aput-wide %array-1 0 (dex-int-to-long a0))
        (dex-aput-wide %array-1 1 (dex-int-to-long a1))
        %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      0
      0)))
(defjava "Landroid/opengl/GLES20;" "glBindAttribLocation" "(IILjava/lang/String;)V" :ret :void :args
  ((a0 :jint) (a1 :jint) (a2 :jstring))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glBindAttribLocation")
      (dex-const-string "iis")
      (let
        ((%array-1 (dex-new-array "[J" 2)))
        (dex-aput-wide %array-1 0 (dex-int-to-long a0))
        (dex-aput-wide %array-1 1 (dex-int-to-long a1))
        %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      (let ((%array-2 (dex-new-array "[Ljava/lang/Object;" 1))) (dex-aput-object %array-2 0 a2) %array-2)
      (let ((%array-3 (dex-new-array "[I" 1))) (dex-aput %array-3 0 0) %array-3))))
(defjava "Landroid/opengl/GLES20;" "glBindBuffer" "(II)V" :ret :void :args
  ((a0 :jint) (a1 :jint))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glBindBuffer")
      (dex-const-string "ii")
      (let
        ((%array-1 (dex-new-array "[J" 2)))
        (dex-aput-wide %array-1 0 (dex-int-to-long a0))
        (dex-aput-wide %array-1 1 (dex-int-to-long a1))
        %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      0
      0)))
(defjava "Landroid/opengl/GLES20;" "glBindFramebuffer" "(II)V" :ret :void :args
  ((a0 :jint) (a1 :jint))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glBindFramebuffer")
      (dex-const-string "ii")
      (let
        ((%array-1 (dex-new-array "[J" 2)))
        (dex-aput-wide %array-1 0 (dex-int-to-long a0))
        (dex-aput-wide %array-1 1 (dex-int-to-long a1))
        %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      0
      0)))
(defjava "Landroid/opengl/GLES20;" "glBindRenderbuffer" "(II)V" :ret :void :args
  ((a0 :jint) (a1 :jint))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glBindRenderbuffer")
      (dex-const-string "ii")
      (let
        ((%array-1 (dex-new-array "[J" 2)))
        (dex-aput-wide %array-1 0 (dex-int-to-long a0))
        (dex-aput-wide %array-1 1 (dex-int-to-long a1))
        %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      0
      0)))
(defjava "Landroid/opengl/GLES20;" "glBindTexture" "(II)V" :ret :void :args
  ((a0 :jint) (a1 :jint))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glBindTexture")
      (dex-const-string "ii")
      (let
        ((%array-1 (dex-new-array "[J" 2)))
        (dex-aput-wide %array-1 0 (dex-int-to-long a0))
        (dex-aput-wide %array-1 1 (dex-int-to-long a1))
        %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      0
      0)))
(defjava "Landroid/opengl/GLES20;" "glBlendColor" "(FFFF)V" :ret :void :args
  ((a0 :jfloat) (a1 :jfloat) (a2 :jfloat) (a3 :jfloat))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glBlendColor")
      (dex-const-string "ffff")
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_INTS" "[J")
      (let
        ((%array-1 (dex-new-array "[F" 4)))
        (dex-aput %array-1 0 a0)
        (dex-aput %array-1 1 a1)
        (dex-aput %array-1 2 a2)
        (dex-aput %array-1 3 a3)
        %array-1)
      0
      0)))
(defjava "Landroid/opengl/GLES20;" "glBlendEquation" "(I)V" :ret :void :args
  ((a0 :jint))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glBlendEquation")
      (dex-const-string "i")
      (let ((%array-1 (dex-new-array "[J" 1))) (dex-aput-wide %array-1 0 (dex-int-to-long a0)) %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      0
      0)))
(defjava "Landroid/opengl/GLES20;" "glBlendEquationSeparate" "(II)V" :ret :void :args
  ((a0 :jint) (a1 :jint))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glBlendEquationSeparate")
      (dex-const-string "ii")
      (let
        ((%array-1 (dex-new-array "[J" 2)))
        (dex-aput-wide %array-1 0 (dex-int-to-long a0))
        (dex-aput-wide %array-1 1 (dex-int-to-long a1))
        %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      0
      0)))
(defjava "Landroid/opengl/GLES20;" "glBlendFunc" "(II)V" :ret :void :args
  ((a0 :jint) (a1 :jint))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glBlendFunc")
      (dex-const-string "ii")
      (let
        ((%array-1 (dex-new-array "[J" 2)))
        (dex-aput-wide %array-1 0 (dex-int-to-long a0))
        (dex-aput-wide %array-1 1 (dex-int-to-long a1))
        %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      0
      0)))
(defjava "Landroid/opengl/GLES20;" "glBlendFuncSeparate" "(IIII)V" :ret :void :args
  ((a0 :jint) (a1 :jint) (a2 :jint) (a3 :jint))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glBlendFuncSeparate")
      (dex-const-string "iiii")
      (let
        ((%array-1 (dex-new-array "[J" 4)))
        (dex-aput-wide %array-1 0 (dex-int-to-long a0))
        (dex-aput-wide %array-1 1 (dex-int-to-long a1))
        (dex-aput-wide %array-1 2 (dex-int-to-long a2))
        (dex-aput-wide %array-1 3 (dex-int-to-long a3))
        %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      0
      0)))
(defjava "Landroid/opengl/GLES20;" "glBufferData" "(IILjava/nio/Buffer;I)V" :ret :void :args
  ((a0 :jint) (a1 :jint) (a2 :jobject) (a3 :jint))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glBufferData")
      (dex-const-string "iipi")
      (let
        ((%array-1 (dex-new-array "[J" 3)))
        (dex-aput-wide %array-1 0 (dex-int-to-long a0))
        (dex-aput-wide %array-1 1 (dex-int-to-long a1))
        (dex-aput-wide %array-1 2 (dex-int-to-long a3))
        %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      (let
        ((%array-2 (dex-new-array "[Ljava/lang/Object;" 1)))
        (dex-aput-object %array-2 0
          (dex-invoke-static "Lsnx/android/opengl/Gles;" "base" "(Ljava/nio/Buffer;)Ljava/lang/Object;" a2))
        %array-2)
      (let
        ((%array-3 (dex-new-array "[I" 1)))
        (dex-aput %array-3 0
          (dex-invoke-static "Lsnx/android/opengl/Gles;" "offset" "(Ljava/nio/Buffer;)I" a2))
        %array-3))))
(defjava "Landroid/opengl/GLES20;" "glBufferSubData" "(IIILjava/nio/Buffer;)V" :ret :void :args
  ((a0 :jint) (a1 :jint) (a2 :jint) (a3 :jobject))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glBufferSubData")
      (dex-const-string "iiip")
      (let
        ((%array-1 (dex-new-array "[J" 3)))
        (dex-aput-wide %array-1 0 (dex-int-to-long a0))
        (dex-aput-wide %array-1 1 (dex-int-to-long a1))
        (dex-aput-wide %array-1 2 (dex-int-to-long a2))
        %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      (let
        ((%array-2 (dex-new-array "[Ljava/lang/Object;" 1)))
        (dex-aput-object %array-2 0
          (dex-invoke-static "Lsnx/android/opengl/Gles;" "base" "(Ljava/nio/Buffer;)Ljava/lang/Object;" a3))
        %array-2)
      (let
        ((%array-3 (dex-new-array "[I" 1)))
        (dex-aput %array-3 0
          (dex-invoke-static "Lsnx/android/opengl/Gles;" "offset" "(Ljava/nio/Buffer;)I" a3))
        %array-3))))
(defjava "Landroid/opengl/GLES20;" "glCheckFramebufferStatus" "(I)I" :ret :jint :args
  ((a0 :jint))
  :access (:public :static)
  (block method
    (return-from method
      (dex-long-to-int
        (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
          "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
          (dex-const-string "glCheckFramebufferStatus")
          (dex-const-string "i")
          (let ((%array-1 (dex-new-array "[J" 1))) (dex-aput-wide %array-1 0 (dex-int-to-long a0)) %array-1)
          (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
          0
          0)))))
(defjava "Landroid/opengl/GLES20;" "glClear" "(I)V" :ret :void :args
  ((a0 :jint))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glClear")
      (dex-const-string "i")
      (let ((%array-1 (dex-new-array "[J" 1))) (dex-aput-wide %array-1 0 (dex-int-to-long a0)) %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      0
      0)))
(defjava "Landroid/opengl/GLES20;" "glClearColor" "(FFFF)V" :ret :void :args
  ((a0 :jfloat) (a1 :jfloat) (a2 :jfloat) (a3 :jfloat))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glClearColor")
      (dex-const-string "ffff")
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_INTS" "[J")
      (let
        ((%array-1 (dex-new-array "[F" 4)))
        (dex-aput %array-1 0 a0)
        (dex-aput %array-1 1 a1)
        (dex-aput %array-1 2 a2)
        (dex-aput %array-1 3 a3)
        %array-1)
      0
      0)))
(defjava "Landroid/opengl/GLES20;" "glClearDepthf" "(F)V" :ret :void :args
  ((a0 :jfloat))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glClearDepthf")
      (dex-const-string "f")
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_INTS" "[J")
      (let ((%array-1 (dex-new-array "[F" 1))) (dex-aput %array-1 0 a0) %array-1)
      0
      0)))
(defjava "Landroid/opengl/GLES20;" "glClearStencil" "(I)V" :ret :void :args
  ((a0 :jint))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glClearStencil")
      (dex-const-string "i")
      (let ((%array-1 (dex-new-array "[J" 1))) (dex-aput-wide %array-1 0 (dex-int-to-long a0)) %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      0
      0)))
(defjava "Landroid/opengl/GLES20;" "glColorMask" "(ZZZZ)V" :ret :void :args
  ((a0 :jboolean) (a1 :jboolean) (a2 :jboolean) (a3 :jboolean))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glColorMask")
      (dex-const-string "iiii")
      (let
        ((%array-1 (dex-new-array "[J" 4)))
        (dex-aput-wide %array-1 0 (dex-int-to-long (if (dex-if-nez a0) 1 0)))
        (dex-aput-wide %array-1 1 (dex-int-to-long (if (dex-if-nez a1) 1 0)))
        (dex-aput-wide %array-1 2 (dex-int-to-long (if (dex-if-nez a2) 1 0)))
        (dex-aput-wide %array-1 3 (dex-int-to-long (if (dex-if-nez a3) 1 0)))
        %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      0
      0)))
(defjava "Landroid/opengl/GLES20;" "glCompileShader" "(I)V" :ret :void :args
  ((a0 :jint))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glCompileShader")
      (dex-const-string "i")
      (let ((%array-1 (dex-new-array "[J" 1))) (dex-aput-wide %array-1 0 (dex-int-to-long a0)) %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      0
      0)))
(defjava "Landroid/opengl/GLES20;" "glCompressedTexImage2D" "(IIIIIIILjava/nio/Buffer;)V" :ret :void :args
  ((a0 :jint) (a1 :jint) (a2 :jint) (a3 :jint) (a4 :jint) (a5 :jint) (a6 :jint) (a7 :jobject))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glCompressedTexImage2D")
      (dex-const-string "iiiiiiip")
      (let
        ((%array-1 (dex-new-array "[J" 7)))
        (dex-aput-wide %array-1 0 (dex-int-to-long a0))
        (dex-aput-wide %array-1 1 (dex-int-to-long a1))
        (dex-aput-wide %array-1 2 (dex-int-to-long a2))
        (dex-aput-wide %array-1 3 (dex-int-to-long a3))
        (dex-aput-wide %array-1 4 (dex-int-to-long a4))
        (dex-aput-wide %array-1 5 (dex-int-to-long a5))
        (dex-aput-wide %array-1 6 (dex-int-to-long a6))
        %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      (let
        ((%array-2 (dex-new-array "[Ljava/lang/Object;" 1)))
        (dex-aput-object %array-2 0
          (dex-invoke-static "Lsnx/android/opengl/Gles;" "base" "(Ljava/nio/Buffer;)Ljava/lang/Object;" a7))
        %array-2)
      (let
        ((%array-3 (dex-new-array "[I" 1)))
        (dex-aput %array-3 0
          (dex-invoke-static "Lsnx/android/opengl/Gles;" "offset" "(Ljava/nio/Buffer;)I" a7))
        %array-3))))
(defjava "Landroid/opengl/GLES20;" "glCompressedTexSubImage2D" "(IIIIIIIILjava/nio/Buffer;)V" :ret :void :args
  ((a0 :jint) (a1 :jint) (a2 :jint) (a3 :jint) (a4 :jint) (a5 :jint) (a6 :jint) (a7 :jint) (a8 :jobject))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glCompressedTexSubImage2D")
      (dex-const-string "iiiiiiiip")
      (let
        ((%array-1 (dex-new-array "[J" 8)))
        (dex-aput-wide %array-1 0 (dex-int-to-long a0))
        (dex-aput-wide %array-1 1 (dex-int-to-long a1))
        (dex-aput-wide %array-1 2 (dex-int-to-long a2))
        (dex-aput-wide %array-1 3 (dex-int-to-long a3))
        (dex-aput-wide %array-1 4 (dex-int-to-long a4))
        (dex-aput-wide %array-1 5 (dex-int-to-long a5))
        (dex-aput-wide %array-1 6 (dex-int-to-long a6))
        (dex-aput-wide %array-1 7 (dex-int-to-long a7))
        %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      (let
        ((%array-2 (dex-new-array "[Ljava/lang/Object;" 1)))
        (dex-aput-object %array-2 0
          (dex-invoke-static "Lsnx/android/opengl/Gles;" "base" "(Ljava/nio/Buffer;)Ljava/lang/Object;" a8))
        %array-2)
      (let
        ((%array-3 (dex-new-array "[I" 1)))
        (dex-aput %array-3 0
          (dex-invoke-static "Lsnx/android/opengl/Gles;" "offset" "(Ljava/nio/Buffer;)I" a8))
        %array-3))))
(defjava "Landroid/opengl/GLES20;" "glCopyTexImage2D" "(IIIIIIII)V" :ret :void :args
  ((a0 :jint) (a1 :jint) (a2 :jint) (a3 :jint) (a4 :jint) (a5 :jint) (a6 :jint) (a7 :jint))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glCopyTexImage2D")
      (dex-const-string "iiiiiiii")
      (let
        ((%array-1 (dex-new-array "[J" 8)))
        (dex-aput-wide %array-1 0 (dex-int-to-long a0))
        (dex-aput-wide %array-1 1 (dex-int-to-long a1))
        (dex-aput-wide %array-1 2 (dex-int-to-long a2))
        (dex-aput-wide %array-1 3 (dex-int-to-long a3))
        (dex-aput-wide %array-1 4 (dex-int-to-long a4))
        (dex-aput-wide %array-1 5 (dex-int-to-long a5))
        (dex-aput-wide %array-1 6 (dex-int-to-long a6))
        (dex-aput-wide %array-1 7 (dex-int-to-long a7))
        %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      0
      0)))
(defjava "Landroid/opengl/GLES20;" "glCopyTexSubImage2D" "(IIIIIIII)V" :ret :void :args
  ((a0 :jint) (a1 :jint) (a2 :jint) (a3 :jint) (a4 :jint) (a5 :jint) (a6 :jint) (a7 :jint))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glCopyTexSubImage2D")
      (dex-const-string "iiiiiiii")
      (let
        ((%array-1 (dex-new-array "[J" 8)))
        (dex-aput-wide %array-1 0 (dex-int-to-long a0))
        (dex-aput-wide %array-1 1 (dex-int-to-long a1))
        (dex-aput-wide %array-1 2 (dex-int-to-long a2))
        (dex-aput-wide %array-1 3 (dex-int-to-long a3))
        (dex-aput-wide %array-1 4 (dex-int-to-long a4))
        (dex-aput-wide %array-1 5 (dex-int-to-long a5))
        (dex-aput-wide %array-1 6 (dex-int-to-long a6))
        (dex-aput-wide %array-1 7 (dex-int-to-long a7))
        %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      0
      0)))
(defjava "Landroid/opengl/GLES20;" "glCreateProgram" "()I" :ret :jint :args
  ()
  :access (:public :static)
  (block method
    (return-from method
      (dex-long-to-int
        (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
          "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
          (dex-const-string "glCreateProgram")
          (dex-const-string "")
          (dex-sget-object "Landroid/opengl/GLES20;" "NO_INTS" "[J")
          (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
          0
          0)))))
(defjava "Landroid/opengl/GLES20;" "glCreateShader" "(I)I" :ret :jint :args
  ((a0 :jint))
  :access (:public :static)
  (block method
    (return-from method
      (dex-long-to-int
        (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
          "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
          (dex-const-string "glCreateShader")
          (dex-const-string "i")
          (let ((%array-1 (dex-new-array "[J" 1))) (dex-aput-wide %array-1 0 (dex-int-to-long a0)) %array-1)
          (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
          0
          0)))))
(defjava "Landroid/opengl/GLES20;" "glCullFace" "(I)V" :ret :void :args
  ((a0 :jint))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glCullFace")
      (dex-const-string "i")
      (let ((%array-1 (dex-new-array "[J" 1))) (dex-aput-wide %array-1 0 (dex-int-to-long a0)) %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      0
      0)))
(defjava "Landroid/opengl/GLES20;" "glDeleteBuffers" "(ILjava/nio/IntBuffer;)V" :ret :void :args
  ((a0 :jint) (a1 :jobject))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glDeleteBuffers")
      (dex-const-string "ip")
      (let ((%array-1 (dex-new-array "[J" 1))) (dex-aput-wide %array-1 0 (dex-int-to-long a0)) %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      (let
        ((%array-2 (dex-new-array "[Ljava/lang/Object;" 1)))
        (dex-aput-object %array-2 0
          (dex-invoke-static "Lsnx/android/opengl/Gles;" "base" "(Ljava/nio/Buffer;)Ljava/lang/Object;" a1))
        %array-2)
      (let
        ((%array-3 (dex-new-array "[I" 1)))
        (dex-aput %array-3 0
          (dex-invoke-static "Lsnx/android/opengl/Gles;" "offset" "(Ljava/nio/Buffer;)I" a1))
        %array-3))))
(defjava "Landroid/opengl/GLES20;" "glDeleteBuffers" "(I[II)V" :ret :void :args
  ((a0 :jint) (a1 :jarray) (a2 :jint))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "checkArray" "(Ljava/lang/Object;I)V" a1 a2)
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glDeleteBuffers")
      (dex-const-string "ip")
      (let ((%array-1 (dex-new-array "[J" 1))) (dex-aput-wide %array-1 0 (dex-int-to-long a0)) %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      (let ((%array-2 (dex-new-array "[Ljava/lang/Object;" 1))) (dex-aput-object %array-2 0 a1) %array-2)
      (let ((%array-3 (dex-new-array "[I" 1))) (dex-aput %array-3 0 (dex-shl-int a2 2)) %array-3))))
(defjava "Landroid/opengl/GLES20;" "glDeleteFramebuffers" "(ILjava/nio/IntBuffer;)V" :ret :void :args
  ((a0 :jint) (a1 :jobject))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glDeleteFramebuffers")
      (dex-const-string "ip")
      (let ((%array-1 (dex-new-array "[J" 1))) (dex-aput-wide %array-1 0 (dex-int-to-long a0)) %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      (let
        ((%array-2 (dex-new-array "[Ljava/lang/Object;" 1)))
        (dex-aput-object %array-2 0
          (dex-invoke-static "Lsnx/android/opengl/Gles;" "base" "(Ljava/nio/Buffer;)Ljava/lang/Object;" a1))
        %array-2)
      (let
        ((%array-3 (dex-new-array "[I" 1)))
        (dex-aput %array-3 0
          (dex-invoke-static "Lsnx/android/opengl/Gles;" "offset" "(Ljava/nio/Buffer;)I" a1))
        %array-3))))
(defjava "Landroid/opengl/GLES20;" "glDeleteFramebuffers" "(I[II)V" :ret :void :args
  ((a0 :jint) (a1 :jarray) (a2 :jint))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "checkArray" "(Ljava/lang/Object;I)V" a1 a2)
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glDeleteFramebuffers")
      (dex-const-string "ip")
      (let ((%array-1 (dex-new-array "[J" 1))) (dex-aput-wide %array-1 0 (dex-int-to-long a0)) %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      (let ((%array-2 (dex-new-array "[Ljava/lang/Object;" 1))) (dex-aput-object %array-2 0 a1) %array-2)
      (let ((%array-3 (dex-new-array "[I" 1))) (dex-aput %array-3 0 (dex-shl-int a2 2)) %array-3))))
(defjava "Landroid/opengl/GLES20;" "glDeleteProgram" "(I)V" :ret :void :args
  ((a0 :jint))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glDeleteProgram")
      (dex-const-string "i")
      (let ((%array-1 (dex-new-array "[J" 1))) (dex-aput-wide %array-1 0 (dex-int-to-long a0)) %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      0
      0)))
(defjava "Landroid/opengl/GLES20;" "glDeleteRenderbuffers" "(ILjava/nio/IntBuffer;)V" :ret :void :args
  ((a0 :jint) (a1 :jobject))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glDeleteRenderbuffers")
      (dex-const-string "ip")
      (let ((%array-1 (dex-new-array "[J" 1))) (dex-aput-wide %array-1 0 (dex-int-to-long a0)) %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      (let
        ((%array-2 (dex-new-array "[Ljava/lang/Object;" 1)))
        (dex-aput-object %array-2 0
          (dex-invoke-static "Lsnx/android/opengl/Gles;" "base" "(Ljava/nio/Buffer;)Ljava/lang/Object;" a1))
        %array-2)
      (let
        ((%array-3 (dex-new-array "[I" 1)))
        (dex-aput %array-3 0
          (dex-invoke-static "Lsnx/android/opengl/Gles;" "offset" "(Ljava/nio/Buffer;)I" a1))
        %array-3))))
(defjava "Landroid/opengl/GLES20;" "glDeleteRenderbuffers" "(I[II)V" :ret :void :args
  ((a0 :jint) (a1 :jarray) (a2 :jint))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "checkArray" "(Ljava/lang/Object;I)V" a1 a2)
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glDeleteRenderbuffers")
      (dex-const-string "ip")
      (let ((%array-1 (dex-new-array "[J" 1))) (dex-aput-wide %array-1 0 (dex-int-to-long a0)) %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      (let ((%array-2 (dex-new-array "[Ljava/lang/Object;" 1))) (dex-aput-object %array-2 0 a1) %array-2)
      (let ((%array-3 (dex-new-array "[I" 1))) (dex-aput %array-3 0 (dex-shl-int a2 2)) %array-3))))
(defjava "Landroid/opengl/GLES20;" "glDeleteShader" "(I)V" :ret :void :args
  ((a0 :jint))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glDeleteShader")
      (dex-const-string "i")
      (let ((%array-1 (dex-new-array "[J" 1))) (dex-aput-wide %array-1 0 (dex-int-to-long a0)) %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      0
      0)))
(defjava "Landroid/opengl/GLES20;" "glDeleteTextures" "(ILjava/nio/IntBuffer;)V" :ret :void :args
  ((a0 :jint) (a1 :jobject))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glDeleteTextures")
      (dex-const-string "ip")
      (let ((%array-1 (dex-new-array "[J" 1))) (dex-aput-wide %array-1 0 (dex-int-to-long a0)) %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      (let
        ((%array-2 (dex-new-array "[Ljava/lang/Object;" 1)))
        (dex-aput-object %array-2 0
          (dex-invoke-static "Lsnx/android/opengl/Gles;" "base" "(Ljava/nio/Buffer;)Ljava/lang/Object;" a1))
        %array-2)
      (let
        ((%array-3 (dex-new-array "[I" 1)))
        (dex-aput %array-3 0
          (dex-invoke-static "Lsnx/android/opengl/Gles;" "offset" "(Ljava/nio/Buffer;)I" a1))
        %array-3))))
(defjava "Landroid/opengl/GLES20;" "glDeleteTextures" "(I[II)V" :ret :void :args
  ((a0 :jint) (a1 :jarray) (a2 :jint))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "checkArray" "(Ljava/lang/Object;I)V" a1 a2)
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glDeleteTextures")
      (dex-const-string "ip")
      (let ((%array-1 (dex-new-array "[J" 1))) (dex-aput-wide %array-1 0 (dex-int-to-long a0)) %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      (let ((%array-2 (dex-new-array "[Ljava/lang/Object;" 1))) (dex-aput-object %array-2 0 a1) %array-2)
      (let ((%array-3 (dex-new-array "[I" 1))) (dex-aput %array-3 0 (dex-shl-int a2 2)) %array-3))))
(defjava "Landroid/opengl/GLES20;" "glDepthFunc" "(I)V" :ret :void :args
  ((a0 :jint))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glDepthFunc")
      (dex-const-string "i")
      (let ((%array-1 (dex-new-array "[J" 1))) (dex-aput-wide %array-1 0 (dex-int-to-long a0)) %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      0
      0)))
(defjava "Landroid/opengl/GLES20;" "glDepthMask" "(Z)V" :ret :void :args
  ((a0 :jboolean))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glDepthMask")
      (dex-const-string "i")
      (let
        ((%array-1 (dex-new-array "[J" 1)))
        (dex-aput-wide %array-1 0 (dex-int-to-long (if (dex-if-nez a0) 1 0)))
        %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      0
      0)))
(defjava "Landroid/opengl/GLES20;" "glDepthRangef" "(FF)V" :ret :void :args
  ((a0 :jfloat) (a1 :jfloat))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glDepthRangef")
      (dex-const-string "ff")
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_INTS" "[J")
      (let ((%array-1 (dex-new-array "[F" 2))) (dex-aput %array-1 0 a0) (dex-aput %array-1 1 a1) %array-1)
      0
      0)))
(defjava "Landroid/opengl/GLES20;" "glDetachShader" "(II)V" :ret :void :args
  ((a0 :jint) (a1 :jint))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glDetachShader")
      (dex-const-string "ii")
      (let
        ((%array-1 (dex-new-array "[J" 2)))
        (dex-aput-wide %array-1 0 (dex-int-to-long a0))
        (dex-aput-wide %array-1 1 (dex-int-to-long a1))
        %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      0
      0)))
(defjava "Landroid/opengl/GLES20;" "glDisable" "(I)V" :ret :void :args
  ((a0 :jint))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glDisable")
      (dex-const-string "i")
      (let ((%array-1 (dex-new-array "[J" 1))) (dex-aput-wide %array-1 0 (dex-int-to-long a0)) %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      0
      0)))
(defjava "Landroid/opengl/GLES20;" "glDisableVertexAttribArray" "(I)V" :ret :void :args
  ((a0 :jint))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glDisableVertexAttribArray")
      (dex-const-string "i")
      (let ((%array-1 (dex-new-array "[J" 1))) (dex-aput-wide %array-1 0 (dex-int-to-long a0)) %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      0
      0)))
(defjava "Landroid/opengl/GLES20;" "glDrawArrays" "(III)V" :ret :void :args
  ((a0 :jint) (a1 :jint) (a2 :jint))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glDrawArrays")
      (dex-const-string "iii")
      (let
        ((%array-1 (dex-new-array "[J" 3)))
        (dex-aput-wide %array-1 0 (dex-int-to-long a0))
        (dex-aput-wide %array-1 1 (dex-int-to-long a1))
        (dex-aput-wide %array-1 2 (dex-int-to-long a2))
        %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      0
      0)))
(defjava "Landroid/opengl/GLES20;" "glDrawElements" "(IIII)V" :ret :void :args
  ((a0 :jint) (a1 :jint) (a2 :jint) (a3 :jint))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glDrawElements")
      (dex-const-string "iiii")
      (let
        ((%array-1 (dex-new-array "[J" 4)))
        (dex-aput-wide %array-1 0 (dex-int-to-long a0))
        (dex-aput-wide %array-1 1 (dex-int-to-long a1))
        (dex-aput-wide %array-1 2 (dex-int-to-long a2))
        (dex-aput-wide %array-1 3 (dex-int-to-long a3))
        %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      0
      0)))
(defjava "Landroid/opengl/GLES20;" "glDrawElements" "(IIILjava/nio/Buffer;)V" :ret :void :args
  ((a0 :jint) (a1 :jint) (a2 :jint) (a3 :jobject))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glDrawElements")
      (dex-const-string "iiip")
      (let
        ((%array-1 (dex-new-array "[J" 3)))
        (dex-aput-wide %array-1 0 (dex-int-to-long a0))
        (dex-aput-wide %array-1 1 (dex-int-to-long a1))
        (dex-aput-wide %array-1 2 (dex-int-to-long a2))
        %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      (let
        ((%array-2 (dex-new-array "[Ljava/lang/Object;" 1)))
        (dex-aput-object %array-2 0
          (dex-invoke-static "Lsnx/android/opengl/Gles;" "base" "(Ljava/nio/Buffer;)Ljava/lang/Object;" a3))
        %array-2)
      (let
        ((%array-3 (dex-new-array "[I" 1)))
        (dex-aput %array-3 0
          (dex-invoke-static "Lsnx/android/opengl/Gles;" "offset" "(Ljava/nio/Buffer;)I" a3))
        %array-3))))
(defjava "Landroid/opengl/GLES20;" "glEnable" "(I)V" :ret :void :args
  ((a0 :jint))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glEnable")
      (dex-const-string "i")
      (let ((%array-1 (dex-new-array "[J" 1))) (dex-aput-wide %array-1 0 (dex-int-to-long a0)) %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      0
      0)))
(defjava "Landroid/opengl/GLES20;" "glEnableVertexAttribArray" "(I)V" :ret :void :args
  ((a0 :jint))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glEnableVertexAttribArray")
      (dex-const-string "i")
      (let ((%array-1 (dex-new-array "[J" 1))) (dex-aput-wide %array-1 0 (dex-int-to-long a0)) %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      0
      0)))
(defjava "Landroid/opengl/GLES20;" "glFinish" "()V" :ret :void :args
  ()
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glFinish")
      (dex-const-string "")
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_INTS" "[J")
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      0
      0)))
(defjava "Landroid/opengl/GLES20;" "glFlush" "()V" :ret :void :args
  ()
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glFlush")
      (dex-const-string "")
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_INTS" "[J")
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      0
      0)))
(defjava "Landroid/opengl/GLES20;" "glFramebufferRenderbuffer" "(IIII)V" :ret :void :args
  ((a0 :jint) (a1 :jint) (a2 :jint) (a3 :jint))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glFramebufferRenderbuffer")
      (dex-const-string "iiii")
      (let
        ((%array-1 (dex-new-array "[J" 4)))
        (dex-aput-wide %array-1 0 (dex-int-to-long a0))
        (dex-aput-wide %array-1 1 (dex-int-to-long a1))
        (dex-aput-wide %array-1 2 (dex-int-to-long a2))
        (dex-aput-wide %array-1 3 (dex-int-to-long a3))
        %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      0
      0)))
(defjava "Landroid/opengl/GLES20;" "glFramebufferTexture2D" "(IIIII)V" :ret :void :args
  ((a0 :jint) (a1 :jint) (a2 :jint) (a3 :jint) (a4 :jint))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glFramebufferTexture2D")
      (dex-const-string "iiiii")
      (let
        ((%array-1 (dex-new-array "[J" 5)))
        (dex-aput-wide %array-1 0 (dex-int-to-long a0))
        (dex-aput-wide %array-1 1 (dex-int-to-long a1))
        (dex-aput-wide %array-1 2 (dex-int-to-long a2))
        (dex-aput-wide %array-1 3 (dex-int-to-long a3))
        (dex-aput-wide %array-1 4 (dex-int-to-long a4))
        %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      0
      0)))
(defjava "Landroid/opengl/GLES20;" "glFrontFace" "(I)V" :ret :void :args
  ((a0 :jint))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glFrontFace")
      (dex-const-string "i")
      (let ((%array-1 (dex-new-array "[J" 1))) (dex-aput-wide %array-1 0 (dex-int-to-long a0)) %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      0
      0)))
(defjava "Landroid/opengl/GLES20;" "glGenBuffers" "(ILjava/nio/IntBuffer;)V" :ret :void :args
  ((a0 :jint) (a1 :jobject))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glGenBuffers")
      (dex-const-string "ip")
      (let ((%array-1 (dex-new-array "[J" 1))) (dex-aput-wide %array-1 0 (dex-int-to-long a0)) %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      (let
        ((%array-2 (dex-new-array "[Ljava/lang/Object;" 1)))
        (dex-aput-object %array-2 0
          (dex-invoke-static "Lsnx/android/opengl/Gles;" "base" "(Ljava/nio/Buffer;)Ljava/lang/Object;" a1))
        %array-2)
      (let
        ((%array-3 (dex-new-array "[I" 1)))
        (dex-aput %array-3 0
          (dex-invoke-static "Lsnx/android/opengl/Gles;" "offset" "(Ljava/nio/Buffer;)I" a1))
        %array-3))))
(defjava "Landroid/opengl/GLES20;" "glGenBuffers" "(I[II)V" :ret :void :args
  ((a0 :jint) (a1 :jarray) (a2 :jint))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "checkArray" "(Ljava/lang/Object;I)V" a1 a2)
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glGenBuffers")
      (dex-const-string "ip")
      (let ((%array-1 (dex-new-array "[J" 1))) (dex-aput-wide %array-1 0 (dex-int-to-long a0)) %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      (let ((%array-2 (dex-new-array "[Ljava/lang/Object;" 1))) (dex-aput-object %array-2 0 a1) %array-2)
      (let ((%array-3 (dex-new-array "[I" 1))) (dex-aput %array-3 0 (dex-shl-int a2 2)) %array-3))))
(defjava "Landroid/opengl/GLES20;" "glGenFramebuffers" "(ILjava/nio/IntBuffer;)V" :ret :void :args
  ((a0 :jint) (a1 :jobject))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glGenFramebuffers")
      (dex-const-string "ip")
      (let ((%array-1 (dex-new-array "[J" 1))) (dex-aput-wide %array-1 0 (dex-int-to-long a0)) %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      (let
        ((%array-2 (dex-new-array "[Ljava/lang/Object;" 1)))
        (dex-aput-object %array-2 0
          (dex-invoke-static "Lsnx/android/opengl/Gles;" "base" "(Ljava/nio/Buffer;)Ljava/lang/Object;" a1))
        %array-2)
      (let
        ((%array-3 (dex-new-array "[I" 1)))
        (dex-aput %array-3 0
          (dex-invoke-static "Lsnx/android/opengl/Gles;" "offset" "(Ljava/nio/Buffer;)I" a1))
        %array-3))))
(defjava "Landroid/opengl/GLES20;" "glGenFramebuffers" "(I[II)V" :ret :void :args
  ((a0 :jint) (a1 :jarray) (a2 :jint))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "checkArray" "(Ljava/lang/Object;I)V" a1 a2)
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glGenFramebuffers")
      (dex-const-string "ip")
      (let ((%array-1 (dex-new-array "[J" 1))) (dex-aput-wide %array-1 0 (dex-int-to-long a0)) %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      (let ((%array-2 (dex-new-array "[Ljava/lang/Object;" 1))) (dex-aput-object %array-2 0 a1) %array-2)
      (let ((%array-3 (dex-new-array "[I" 1))) (dex-aput %array-3 0 (dex-shl-int a2 2)) %array-3))))
(defjava "Landroid/opengl/GLES20;" "glGenRenderbuffers" "(ILjava/nio/IntBuffer;)V" :ret :void :args
  ((a0 :jint) (a1 :jobject))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glGenRenderbuffers")
      (dex-const-string "ip")
      (let ((%array-1 (dex-new-array "[J" 1))) (dex-aput-wide %array-1 0 (dex-int-to-long a0)) %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      (let
        ((%array-2 (dex-new-array "[Ljava/lang/Object;" 1)))
        (dex-aput-object %array-2 0
          (dex-invoke-static "Lsnx/android/opengl/Gles;" "base" "(Ljava/nio/Buffer;)Ljava/lang/Object;" a1))
        %array-2)
      (let
        ((%array-3 (dex-new-array "[I" 1)))
        (dex-aput %array-3 0
          (dex-invoke-static "Lsnx/android/opengl/Gles;" "offset" "(Ljava/nio/Buffer;)I" a1))
        %array-3))))
(defjava "Landroid/opengl/GLES20;" "glGenRenderbuffers" "(I[II)V" :ret :void :args
  ((a0 :jint) (a1 :jarray) (a2 :jint))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "checkArray" "(Ljava/lang/Object;I)V" a1 a2)
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glGenRenderbuffers")
      (dex-const-string "ip")
      (let ((%array-1 (dex-new-array "[J" 1))) (dex-aput-wide %array-1 0 (dex-int-to-long a0)) %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      (let ((%array-2 (dex-new-array "[Ljava/lang/Object;" 1))) (dex-aput-object %array-2 0 a1) %array-2)
      (let ((%array-3 (dex-new-array "[I" 1))) (dex-aput %array-3 0 (dex-shl-int a2 2)) %array-3))))
(defjava "Landroid/opengl/GLES20;" "glGenTextures" "(ILjava/nio/IntBuffer;)V" :ret :void :args
  ((a0 :jint) (a1 :jobject))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glGenTextures")
      (dex-const-string "ip")
      (let ((%array-1 (dex-new-array "[J" 1))) (dex-aput-wide %array-1 0 (dex-int-to-long a0)) %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      (let
        ((%array-2 (dex-new-array "[Ljava/lang/Object;" 1)))
        (dex-aput-object %array-2 0
          (dex-invoke-static "Lsnx/android/opengl/Gles;" "base" "(Ljava/nio/Buffer;)Ljava/lang/Object;" a1))
        %array-2)
      (let
        ((%array-3 (dex-new-array "[I" 1)))
        (dex-aput %array-3 0
          (dex-invoke-static "Lsnx/android/opengl/Gles;" "offset" "(Ljava/nio/Buffer;)I" a1))
        %array-3))))
(defjava "Landroid/opengl/GLES20;" "glGenTextures" "(I[II)V" :ret :void :args
  ((a0 :jint) (a1 :jarray) (a2 :jint))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "checkArray" "(Ljava/lang/Object;I)V" a1 a2)
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glGenTextures")
      (dex-const-string "ip")
      (let ((%array-1 (dex-new-array "[J" 1))) (dex-aput-wide %array-1 0 (dex-int-to-long a0)) %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      (let ((%array-2 (dex-new-array "[Ljava/lang/Object;" 1))) (dex-aput-object %array-2 0 a1) %array-2)
      (let ((%array-3 (dex-new-array "[I" 1))) (dex-aput %array-3 0 (dex-shl-int a2 2)) %array-3))))
(defjava "Landroid/opengl/GLES20;" "glGenerateMipmap" "(I)V" :ret :void :args
  ((a0 :jint))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glGenerateMipmap")
      (dex-const-string "i")
      (let ((%array-1 (dex-new-array "[J" 1))) (dex-aput-wide %array-1 0 (dex-int-to-long a0)) %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      0
      0)))
(defjava "Landroid/opengl/GLES20;" "glGetActiveAttrib" "(III[II[II[II[BI)V" :ret :void :args
  ((a0 :jint)
    (a1 :jint)
    (a2 :jint)
    (a3 :jarray)
    (a4 :jint)
    (a5 :jarray)
    (a6 :jint)
    (a7 :jarray)
    (a8 :jint)
    (a9 :jarray)
    (a10 :jint))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "checkArray" "(Ljava/lang/Object;I)V" a3 a4)
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "checkArray" "(Ljava/lang/Object;I)V" a5 a6)
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "checkArray" "(Ljava/lang/Object;I)V" a7 a8)
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "checkArray" "(Ljava/lang/Object;I)V" a9 a10)
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glGetActiveAttrib")
      (dex-const-string "iiipppp")
      (let
        ((%array-1 (dex-new-array "[J" 3)))
        (dex-aput-wide %array-1 0 (dex-int-to-long a0))
        (dex-aput-wide %array-1 1 (dex-int-to-long a1))
        (dex-aput-wide %array-1 2 (dex-int-to-long a2))
        %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      (let
        ((%array-2 (dex-new-array "[Ljava/lang/Object;" 4)))
        (dex-aput-object %array-2 0 a3)
        (dex-aput-object %array-2 1 a5)
        (dex-aput-object %array-2 2 a7)
        (dex-aput-object %array-2 3 a9)
        %array-2)
      (let
        ((%array-3 (dex-new-array "[I" 4)))
        (dex-aput %array-3 0 (dex-shl-int a4 2))
        (dex-aput %array-3 1 (dex-shl-int a6 2))
        (dex-aput %array-3 2 (dex-shl-int a8 2))
        (dex-aput %array-3 3 a10)
        %array-3))))
(defjava "Landroid/opengl/GLES20;" "glGetActiveUniform" "(III[II[II[II[BI)V" :ret :void :args
  ((a0 :jint)
    (a1 :jint)
    (a2 :jint)
    (a3 :jarray)
    (a4 :jint)
    (a5 :jarray)
    (a6 :jint)
    (a7 :jarray)
    (a8 :jint)
    (a9 :jarray)
    (a10 :jint))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "checkArray" "(Ljava/lang/Object;I)V" a3 a4)
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "checkArray" "(Ljava/lang/Object;I)V" a5 a6)
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "checkArray" "(Ljava/lang/Object;I)V" a7 a8)
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "checkArray" "(Ljava/lang/Object;I)V" a9 a10)
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glGetActiveUniform")
      (dex-const-string "iiipppp")
      (let
        ((%array-1 (dex-new-array "[J" 3)))
        (dex-aput-wide %array-1 0 (dex-int-to-long a0))
        (dex-aput-wide %array-1 1 (dex-int-to-long a1))
        (dex-aput-wide %array-1 2 (dex-int-to-long a2))
        %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      (let
        ((%array-2 (dex-new-array "[Ljava/lang/Object;" 4)))
        (dex-aput-object %array-2 0 a3)
        (dex-aput-object %array-2 1 a5)
        (dex-aput-object %array-2 2 a7)
        (dex-aput-object %array-2 3 a9)
        %array-2)
      (let
        ((%array-3 (dex-new-array "[I" 4)))
        (dex-aput %array-3 0 (dex-shl-int a4 2))
        (dex-aput %array-3 1 (dex-shl-int a6 2))
        (dex-aput %array-3 2 (dex-shl-int a8 2))
        (dex-aput %array-3 3 a10)
        %array-3))))
(defjava "Landroid/opengl/GLES20;" "glGetAttachedShaders" "(IILjava/nio/IntBuffer;Ljava/nio/IntBuffer;)V" :ret
  :void :args
  ((a0 :jint) (a1 :jint) (a2 :jobject) (a3 :jobject))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glGetAttachedShaders")
      (dex-const-string "iipp")
      (let
        ((%array-1 (dex-new-array "[J" 2)))
        (dex-aput-wide %array-1 0 (dex-int-to-long a0))
        (dex-aput-wide %array-1 1 (dex-int-to-long a1))
        %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      (let
        ((%array-2 (dex-new-array "[Ljava/lang/Object;" 2)))
        (dex-aput-object %array-2 0
          (dex-invoke-static "Lsnx/android/opengl/Gles;" "base" "(Ljava/nio/Buffer;)Ljava/lang/Object;" a2))
        (dex-aput-object %array-2 1
          (dex-invoke-static "Lsnx/android/opengl/Gles;" "base" "(Ljava/nio/Buffer;)Ljava/lang/Object;" a3))
        %array-2)
      (let
        ((%array-3 (dex-new-array "[I" 2)))
        (dex-aput %array-3 0
          (dex-invoke-static "Lsnx/android/opengl/Gles;" "offset" "(Ljava/nio/Buffer;)I" a2))
        (dex-aput %array-3 1
          (dex-invoke-static "Lsnx/android/opengl/Gles;" "offset" "(Ljava/nio/Buffer;)I" a3))
        %array-3))))
(defjava "Landroid/opengl/GLES20;" "glGetAttribLocation" "(ILjava/lang/String;)I" :ret :jint :args
  ((a0 :jint) (a1 :jstring))
  :access (:public :static)
  (block method
    (return-from method
      (dex-long-to-int
        (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
          "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
          (dex-const-string "glGetAttribLocation")
          (dex-const-string "is")
          (let ((%array-1 (dex-new-array "[J" 1))) (dex-aput-wide %array-1 0 (dex-int-to-long a0)) %array-1)
          (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
          (let ((%array-2 (dex-new-array "[Ljava/lang/Object;" 1))) (dex-aput-object %array-2 0 a1) %array-2)
          (let ((%array-3 (dex-new-array "[I" 1))) (dex-aput %array-3 0 0) %array-3))))))
(defjava "Landroid/opengl/GLES20;" "glGetBooleanv" "(ILjava/nio/IntBuffer;)V" :ret :void :args
  ((a0 :jint) (a1 :jobject))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glGetBooleanv")
      (dex-const-string "ip")
      (let ((%array-1 (dex-new-array "[J" 1))) (dex-aput-wide %array-1 0 (dex-int-to-long a0)) %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      (let
        ((%array-2 (dex-new-array "[Ljava/lang/Object;" 1)))
        (dex-aput-object %array-2 0
          (dex-invoke-static "Lsnx/android/opengl/Gles;" "base" "(Ljava/nio/Buffer;)Ljava/lang/Object;" a1))
        %array-2)
      (let
        ((%array-3 (dex-new-array "[I" 1)))
        (dex-aput %array-3 0
          (dex-invoke-static "Lsnx/android/opengl/Gles;" "offset" "(Ljava/nio/Buffer;)I" a1))
        %array-3))))
(defjava "Landroid/opengl/GLES20;" "glGetBufferParameteriv" "(IILjava/nio/IntBuffer;)V" :ret :void :args
  ((a0 :jint) (a1 :jint) (a2 :jobject))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glGetBufferParameteriv")
      (dex-const-string "iip")
      (let
        ((%array-1 (dex-new-array "[J" 2)))
        (dex-aput-wide %array-1 0 (dex-int-to-long a0))
        (dex-aput-wide %array-1 1 (dex-int-to-long a1))
        %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      (let
        ((%array-2 (dex-new-array "[Ljava/lang/Object;" 1)))
        (dex-aput-object %array-2 0
          (dex-invoke-static "Lsnx/android/opengl/Gles;" "base" "(Ljava/nio/Buffer;)Ljava/lang/Object;" a2))
        %array-2)
      (let
        ((%array-3 (dex-new-array "[I" 1)))
        (dex-aput %array-3 0
          (dex-invoke-static "Lsnx/android/opengl/Gles;" "offset" "(Ljava/nio/Buffer;)I" a2))
        %array-3))))
(defjava "Landroid/opengl/GLES20;" "glGetError" "()I" :ret :jint :args
  ()
  :access (:public :static)
  (block method
    (return-from method
      (dex-long-to-int
        (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
          "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
          (dex-const-string "glGetError")
          (dex-const-string "")
          (dex-sget-object "Landroid/opengl/GLES20;" "NO_INTS" "[J")
          (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
          0
          0)))))
(defjava "Landroid/opengl/GLES20;" "glGetFloatv" "(ILjava/nio/FloatBuffer;)V" :ret :void :args
  ((a0 :jint) (a1 :jobject))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glGetFloatv")
      (dex-const-string "ip")
      (let ((%array-1 (dex-new-array "[J" 1))) (dex-aput-wide %array-1 0 (dex-int-to-long a0)) %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      (let
        ((%array-2 (dex-new-array "[Ljava/lang/Object;" 1)))
        (dex-aput-object %array-2 0
          (dex-invoke-static "Lsnx/android/opengl/Gles;" "base" "(Ljava/nio/Buffer;)Ljava/lang/Object;" a1))
        %array-2)
      (let
        ((%array-3 (dex-new-array "[I" 1)))
        (dex-aput %array-3 0
          (dex-invoke-static "Lsnx/android/opengl/Gles;" "offset" "(Ljava/nio/Buffer;)I" a1))
        %array-3))))
(defjava "Landroid/opengl/GLES20;" "glGetFramebufferAttachmentParameteriv" "(IIILjava/nio/IntBuffer;)V" :ret
  :void :args
  ((a0 :jint) (a1 :jint) (a2 :jint) (a3 :jobject))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glGetFramebufferAttachmentParameteriv")
      (dex-const-string "iiip")
      (let
        ((%array-1 (dex-new-array "[J" 3)))
        (dex-aput-wide %array-1 0 (dex-int-to-long a0))
        (dex-aput-wide %array-1 1 (dex-int-to-long a1))
        (dex-aput-wide %array-1 2 (dex-int-to-long a2))
        %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      (let
        ((%array-2 (dex-new-array "[Ljava/lang/Object;" 1)))
        (dex-aput-object %array-2 0
          (dex-invoke-static "Lsnx/android/opengl/Gles;" "base" "(Ljava/nio/Buffer;)Ljava/lang/Object;" a3))
        %array-2)
      (let
        ((%array-3 (dex-new-array "[I" 1)))
        (dex-aput %array-3 0
          (dex-invoke-static "Lsnx/android/opengl/Gles;" "offset" "(Ljava/nio/Buffer;)I" a3))
        %array-3))))
(defjava "Landroid/opengl/GLES20;" "glGetIntegerv" "(ILjava/nio/IntBuffer;)V" :ret :void :args
  ((a0 :jint) (a1 :jobject))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glGetIntegerv")
      (dex-const-string "ip")
      (let ((%array-1 (dex-new-array "[J" 1))) (dex-aput-wide %array-1 0 (dex-int-to-long a0)) %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      (let
        ((%array-2 (dex-new-array "[Ljava/lang/Object;" 1)))
        (dex-aput-object %array-2 0
          (dex-invoke-static "Lsnx/android/opengl/Gles;" "base" "(Ljava/nio/Buffer;)Ljava/lang/Object;" a1))
        %array-2)
      (let
        ((%array-3 (dex-new-array "[I" 1)))
        (dex-aput %array-3 0
          (dex-invoke-static "Lsnx/android/opengl/Gles;" "offset" "(Ljava/nio/Buffer;)I" a1))
        %array-3))))
(defjava "Landroid/opengl/GLES20;" "glGetProgramiv" "(IILjava/nio/IntBuffer;)V" :ret :void :args
  ((a0 :jint) (a1 :jint) (a2 :jobject))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glGetProgramiv")
      (dex-const-string "iip")
      (let
        ((%array-1 (dex-new-array "[J" 2)))
        (dex-aput-wide %array-1 0 (dex-int-to-long a0))
        (dex-aput-wide %array-1 1 (dex-int-to-long a1))
        %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      (let
        ((%array-2 (dex-new-array "[Ljava/lang/Object;" 1)))
        (dex-aput-object %array-2 0
          (dex-invoke-static "Lsnx/android/opengl/Gles;" "base" "(Ljava/nio/Buffer;)Ljava/lang/Object;" a2))
        %array-2)
      (let
        ((%array-3 (dex-new-array "[I" 1)))
        (dex-aput %array-3 0
          (dex-invoke-static "Lsnx/android/opengl/Gles;" "offset" "(Ljava/nio/Buffer;)I" a2))
        %array-3))))
(defjava "Landroid/opengl/GLES20;" "glGetRenderbufferParameteriv" "(IILjava/nio/IntBuffer;)V" :ret :void :args
  ((a0 :jint) (a1 :jint) (a2 :jobject))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glGetRenderbufferParameteriv")
      (dex-const-string "iip")
      (let
        ((%array-1 (dex-new-array "[J" 2)))
        (dex-aput-wide %array-1 0 (dex-int-to-long a0))
        (dex-aput-wide %array-1 1 (dex-int-to-long a1))
        %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      (let
        ((%array-2 (dex-new-array "[Ljava/lang/Object;" 1)))
        (dex-aput-object %array-2 0
          (dex-invoke-static "Lsnx/android/opengl/Gles;" "base" "(Ljava/nio/Buffer;)Ljava/lang/Object;" a2))
        %array-2)
      (let
        ((%array-3 (dex-new-array "[I" 1)))
        (dex-aput %array-3 0
          (dex-invoke-static "Lsnx/android/opengl/Gles;" "offset" "(Ljava/nio/Buffer;)I" a2))
        %array-3))))
(defjava "Landroid/opengl/GLES20;" "glGetShaderPrecisionFormat" "(IILjava/nio/IntBuffer;Ljava/nio/IntBuffer;)V"
  :ret :void
  :args ((a0 :jint) (a1 :jint) (a2 :jobject) (a3 :jobject))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glGetShaderPrecisionFormat")
      (dex-const-string "iipp")
      (let
        ((%array-1 (dex-new-array "[J" 2)))
        (dex-aput-wide %array-1 0 (dex-int-to-long a0))
        (dex-aput-wide %array-1 1 (dex-int-to-long a1))
        %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      (let
        ((%array-2 (dex-new-array "[Ljava/lang/Object;" 2)))
        (dex-aput-object %array-2 0
          (dex-invoke-static "Lsnx/android/opengl/Gles;" "base" "(Ljava/nio/Buffer;)Ljava/lang/Object;" a2))
        (dex-aput-object %array-2 1
          (dex-invoke-static "Lsnx/android/opengl/Gles;" "base" "(Ljava/nio/Buffer;)Ljava/lang/Object;" a3))
        %array-2)
      (let
        ((%array-3 (dex-new-array "[I" 2)))
        (dex-aput %array-3 0
          (dex-invoke-static "Lsnx/android/opengl/Gles;" "offset" "(Ljava/nio/Buffer;)I" a2))
        (dex-aput %array-3 1
          (dex-invoke-static "Lsnx/android/opengl/Gles;" "offset" "(Ljava/nio/Buffer;)I" a3))
        %array-3))))
(defjava "Landroid/opengl/GLES20;" "glGetShaderiv" "(IILjava/nio/IntBuffer;)V" :ret :void :args
  ((a0 :jint) (a1 :jint) (a2 :jobject))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glGetShaderiv")
      (dex-const-string "iip")
      (let
        ((%array-1 (dex-new-array "[J" 2)))
        (dex-aput-wide %array-1 0 (dex-int-to-long a0))
        (dex-aput-wide %array-1 1 (dex-int-to-long a1))
        %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      (let
        ((%array-2 (dex-new-array "[Ljava/lang/Object;" 1)))
        (dex-aput-object %array-2 0
          (dex-invoke-static "Lsnx/android/opengl/Gles;" "base" "(Ljava/nio/Buffer;)Ljava/lang/Object;" a2))
        %array-2)
      (let
        ((%array-3 (dex-new-array "[I" 1)))
        (dex-aput %array-3 0
          (dex-invoke-static "Lsnx/android/opengl/Gles;" "offset" "(Ljava/nio/Buffer;)I" a2))
        %array-3))))
(defjava "Landroid/opengl/GLES20;" "glGetTexParameterfv" "(IILjava/nio/FloatBuffer;)V" :ret :void :args
  ((a0 :jint) (a1 :jint) (a2 :jobject))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glGetTexParameterfv")
      (dex-const-string "iip")
      (let
        ((%array-1 (dex-new-array "[J" 2)))
        (dex-aput-wide %array-1 0 (dex-int-to-long a0))
        (dex-aput-wide %array-1 1 (dex-int-to-long a1))
        %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      (let
        ((%array-2 (dex-new-array "[Ljava/lang/Object;" 1)))
        (dex-aput-object %array-2 0
          (dex-invoke-static "Lsnx/android/opengl/Gles;" "base" "(Ljava/nio/Buffer;)Ljava/lang/Object;" a2))
        %array-2)
      (let
        ((%array-3 (dex-new-array "[I" 1)))
        (dex-aput %array-3 0
          (dex-invoke-static "Lsnx/android/opengl/Gles;" "offset" "(Ljava/nio/Buffer;)I" a2))
        %array-3))))
(defjava "Landroid/opengl/GLES20;" "glGetTexParameteriv" "(IILjava/nio/IntBuffer;)V" :ret :void :args
  ((a0 :jint) (a1 :jint) (a2 :jobject))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glGetTexParameteriv")
      (dex-const-string "iip")
      (let
        ((%array-1 (dex-new-array "[J" 2)))
        (dex-aput-wide %array-1 0 (dex-int-to-long a0))
        (dex-aput-wide %array-1 1 (dex-int-to-long a1))
        %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      (let
        ((%array-2 (dex-new-array "[Ljava/lang/Object;" 1)))
        (dex-aput-object %array-2 0
          (dex-invoke-static "Lsnx/android/opengl/Gles;" "base" "(Ljava/nio/Buffer;)Ljava/lang/Object;" a2))
        %array-2)
      (let
        ((%array-3 (dex-new-array "[I" 1)))
        (dex-aput %array-3 0
          (dex-invoke-static "Lsnx/android/opengl/Gles;" "offset" "(Ljava/nio/Buffer;)I" a2))
        %array-3))))
(defjava "Landroid/opengl/GLES20;" "glGetUniformLocation" "(ILjava/lang/String;)I" :ret :jint :args
  ((a0 :jint) (a1 :jstring))
  :access (:public :static)
  (block method
    (return-from method
      (dex-long-to-int
        (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
          "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
          (dex-const-string "glGetUniformLocation")
          (dex-const-string "is")
          (let ((%array-1 (dex-new-array "[J" 1))) (dex-aput-wide %array-1 0 (dex-int-to-long a0)) %array-1)
          (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
          (let ((%array-2 (dex-new-array "[Ljava/lang/Object;" 1))) (dex-aput-object %array-2 0 a1) %array-2)
          (let ((%array-3 (dex-new-array "[I" 1))) (dex-aput %array-3 0 0) %array-3))))))
(defjava "Landroid/opengl/GLES20;" "glGetUniformfv" "(IILjava/nio/FloatBuffer;)V" :ret :void :args
  ((a0 :jint) (a1 :jint) (a2 :jobject))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glGetUniformfv")
      (dex-const-string "iip")
      (let
        ((%array-1 (dex-new-array "[J" 2)))
        (dex-aput-wide %array-1 0 (dex-int-to-long a0))
        (dex-aput-wide %array-1 1 (dex-int-to-long a1))
        %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      (let
        ((%array-2 (dex-new-array "[Ljava/lang/Object;" 1)))
        (dex-aput-object %array-2 0
          (dex-invoke-static "Lsnx/android/opengl/Gles;" "base" "(Ljava/nio/Buffer;)Ljava/lang/Object;" a2))
        %array-2)
      (let
        ((%array-3 (dex-new-array "[I" 1)))
        (dex-aput %array-3 0
          (dex-invoke-static "Lsnx/android/opengl/Gles;" "offset" "(Ljava/nio/Buffer;)I" a2))
        %array-3))))
(defjava "Landroid/opengl/GLES20;" "glGetUniformiv" "(IILjava/nio/IntBuffer;)V" :ret :void :args
  ((a0 :jint) (a1 :jint) (a2 :jobject))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glGetUniformiv")
      (dex-const-string "iip")
      (let
        ((%array-1 (dex-new-array "[J" 2)))
        (dex-aput-wide %array-1 0 (dex-int-to-long a0))
        (dex-aput-wide %array-1 1 (dex-int-to-long a1))
        %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      (let
        ((%array-2 (dex-new-array "[Ljava/lang/Object;" 1)))
        (dex-aput-object %array-2 0
          (dex-invoke-static "Lsnx/android/opengl/Gles;" "base" "(Ljava/nio/Buffer;)Ljava/lang/Object;" a2))
        %array-2)
      (let
        ((%array-3 (dex-new-array "[I" 1)))
        (dex-aput %array-3 0
          (dex-invoke-static "Lsnx/android/opengl/Gles;" "offset" "(Ljava/nio/Buffer;)I" a2))
        %array-3))))
(defjava "Landroid/opengl/GLES20;" "glGetVertexAttribfv" "(IILjava/nio/FloatBuffer;)V" :ret :void :args
  ((a0 :jint) (a1 :jint) (a2 :jobject))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glGetVertexAttribfv")
      (dex-const-string "iip")
      (let
        ((%array-1 (dex-new-array "[J" 2)))
        (dex-aput-wide %array-1 0 (dex-int-to-long a0))
        (dex-aput-wide %array-1 1 (dex-int-to-long a1))
        %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      (let
        ((%array-2 (dex-new-array "[Ljava/lang/Object;" 1)))
        (dex-aput-object %array-2 0
          (dex-invoke-static "Lsnx/android/opengl/Gles;" "base" "(Ljava/nio/Buffer;)Ljava/lang/Object;" a2))
        %array-2)
      (let
        ((%array-3 (dex-new-array "[I" 1)))
        (dex-aput %array-3 0
          (dex-invoke-static "Lsnx/android/opengl/Gles;" "offset" "(Ljava/nio/Buffer;)I" a2))
        %array-3))))
(defjava "Landroid/opengl/GLES20;" "glGetVertexAttribiv" "(IILjava/nio/IntBuffer;)V" :ret :void :args
  ((a0 :jint) (a1 :jint) (a2 :jobject))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glGetVertexAttribiv")
      (dex-const-string "iip")
      (let
        ((%array-1 (dex-new-array "[J" 2)))
        (dex-aput-wide %array-1 0 (dex-int-to-long a0))
        (dex-aput-wide %array-1 1 (dex-int-to-long a1))
        %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      (let
        ((%array-2 (dex-new-array "[Ljava/lang/Object;" 1)))
        (dex-aput-object %array-2 0
          (dex-invoke-static "Lsnx/android/opengl/Gles;" "base" "(Ljava/nio/Buffer;)Ljava/lang/Object;" a2))
        %array-2)
      (let
        ((%array-3 (dex-new-array "[I" 1)))
        (dex-aput %array-3 0
          (dex-invoke-static "Lsnx/android/opengl/Gles;" "offset" "(Ljava/nio/Buffer;)I" a2))
        %array-3))))
(defjava "Landroid/opengl/GLES20;" "glHint" "(II)V" :ret :void :args
  ((a0 :jint) (a1 :jint))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glHint")
      (dex-const-string "ii")
      (let
        ((%array-1 (dex-new-array "[J" 2)))
        (dex-aput-wide %array-1 0 (dex-int-to-long a0))
        (dex-aput-wide %array-1 1 (dex-int-to-long a1))
        %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      0
      0)))
(defjava "Landroid/opengl/GLES20;" "glIsBuffer" "(I)Z" :ret :jboolean :args
  ((a0 :jint))
  :access (:public :static)
  (block method
    (return-from method
      (b2i
        (dex-if-nez
          (dex-cmp-long
            (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
              "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
              (dex-const-string "glIsBuffer")
              (dex-const-string "i")
              (let
                ((%array-1 (dex-new-array "[J" 1)))
                (dex-aput-wide %array-1 0 (dex-int-to-long a0))
                %array-1)
              (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
              0
              0)
            (dex-int-to-long 0)))))))
(defjava "Landroid/opengl/GLES20;" "glIsEnabled" "(I)Z" :ret :jboolean :args
  ((a0 :jint))
  :access (:public :static)
  (block method
    (return-from method
      (b2i
        (dex-if-nez
          (dex-cmp-long
            (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
              "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
              (dex-const-string "glIsEnabled")
              (dex-const-string "i")
              (let
                ((%array-1 (dex-new-array "[J" 1)))
                (dex-aput-wide %array-1 0 (dex-int-to-long a0))
                %array-1)
              (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
              0
              0)
            (dex-int-to-long 0)))))))
(defjava "Landroid/opengl/GLES20;" "glIsFramebuffer" "(I)Z" :ret :jboolean :args
  ((a0 :jint))
  :access (:public :static)
  (block method
    (return-from method
      (b2i
        (dex-if-nez
          (dex-cmp-long
            (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
              "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
              (dex-const-string "glIsFramebuffer")
              (dex-const-string "i")
              (let
                ((%array-1 (dex-new-array "[J" 1)))
                (dex-aput-wide %array-1 0 (dex-int-to-long a0))
                %array-1)
              (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
              0
              0)
            (dex-int-to-long 0)))))))
(defjava "Landroid/opengl/GLES20;" "glIsProgram" "(I)Z" :ret :jboolean :args
  ((a0 :jint))
  :access (:public :static)
  (block method
    (return-from method
      (b2i
        (dex-if-nez
          (dex-cmp-long
            (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
              "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
              (dex-const-string "glIsProgram")
              (dex-const-string "i")
              (let
                ((%array-1 (dex-new-array "[J" 1)))
                (dex-aput-wide %array-1 0 (dex-int-to-long a0))
                %array-1)
              (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
              0
              0)
            (dex-int-to-long 0)))))))
(defjava "Landroid/opengl/GLES20;" "glIsRenderbuffer" "(I)Z" :ret :jboolean :args
  ((a0 :jint))
  :access (:public :static)
  (block method
    (return-from method
      (b2i
        (dex-if-nez
          (dex-cmp-long
            (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
              "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
              (dex-const-string "glIsRenderbuffer")
              (dex-const-string "i")
              (let
                ((%array-1 (dex-new-array "[J" 1)))
                (dex-aput-wide %array-1 0 (dex-int-to-long a0))
                %array-1)
              (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
              0
              0)
            (dex-int-to-long 0)))))))
(defjava "Landroid/opengl/GLES20;" "glIsShader" "(I)Z" :ret :jboolean :args
  ((a0 :jint))
  :access (:public :static)
  (block method
    (return-from method
      (b2i
        (dex-if-nez
          (dex-cmp-long
            (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
              "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
              (dex-const-string "glIsShader")
              (dex-const-string "i")
              (let
                ((%array-1 (dex-new-array "[J" 1)))
                (dex-aput-wide %array-1 0 (dex-int-to-long a0))
                %array-1)
              (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
              0
              0)
            (dex-int-to-long 0)))))))
(defjava "Landroid/opengl/GLES20;" "glIsTexture" "(I)Z" :ret :jboolean :args
  ((a0 :jint))
  :access (:public :static)
  (block method
    (return-from method
      (b2i
        (dex-if-nez
          (dex-cmp-long
            (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
              "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
              (dex-const-string "glIsTexture")
              (dex-const-string "i")
              (let
                ((%array-1 (dex-new-array "[J" 1)))
                (dex-aput-wide %array-1 0 (dex-int-to-long a0))
                %array-1)
              (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
              0
              0)
            (dex-int-to-long 0)))))))
(defjava "Landroid/opengl/GLES20;" "glLineWidth" "(F)V" :ret :void :args
  ((a0 :jfloat))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glLineWidth")
      (dex-const-string "f")
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_INTS" "[J")
      (let ((%array-1 (dex-new-array "[F" 1))) (dex-aput %array-1 0 a0) %array-1)
      0
      0)))
(defjava "Landroid/opengl/GLES20;" "glLinkProgram" "(I)V" :ret :void :args
  ((a0 :jint))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glLinkProgram")
      (dex-const-string "i")
      (let ((%array-1 (dex-new-array "[J" 1))) (dex-aput-wide %array-1 0 (dex-int-to-long a0)) %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      0
      0)))
(defjava "Landroid/opengl/GLES20;" "glPixelStorei" "(II)V" :ret :void :args
  ((a0 :jint) (a1 :jint))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glPixelStorei")
      (dex-const-string "ii")
      (let
        ((%array-1 (dex-new-array "[J" 2)))
        (dex-aput-wide %array-1 0 (dex-int-to-long a0))
        (dex-aput-wide %array-1 1 (dex-int-to-long a1))
        %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      0
      0)))
(defjava "Landroid/opengl/GLES20;" "glPolygonOffset" "(FF)V" :ret :void :args
  ((a0 :jfloat) (a1 :jfloat))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glPolygonOffset")
      (dex-const-string "ff")
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_INTS" "[J")
      (let ((%array-1 (dex-new-array "[F" 2))) (dex-aput %array-1 0 a0) (dex-aput %array-1 1 a1) %array-1)
      0
      0)))
(defjava "Landroid/opengl/GLES20;" "glReadPixels" "(IIIIIILjava/nio/Buffer;)V" :ret :void :args
  ((a0 :jint) (a1 :jint) (a2 :jint) (a3 :jint) (a4 :jint) (a5 :jint) (a6 :jobject))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glReadPixels")
      (dex-const-string "iiiiiip")
      (let
        ((%array-1 (dex-new-array "[J" 6)))
        (dex-aput-wide %array-1 0 (dex-int-to-long a0))
        (dex-aput-wide %array-1 1 (dex-int-to-long a1))
        (dex-aput-wide %array-1 2 (dex-int-to-long a2))
        (dex-aput-wide %array-1 3 (dex-int-to-long a3))
        (dex-aput-wide %array-1 4 (dex-int-to-long a4))
        (dex-aput-wide %array-1 5 (dex-int-to-long a5))
        %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      (let
        ((%array-2 (dex-new-array "[Ljava/lang/Object;" 1)))
        (dex-aput-object %array-2 0
          (dex-invoke-static "Lsnx/android/opengl/Gles;" "base" "(Ljava/nio/Buffer;)Ljava/lang/Object;" a6))
        %array-2)
      (let
        ((%array-3 (dex-new-array "[I" 1)))
        (dex-aput %array-3 0
          (dex-invoke-static "Lsnx/android/opengl/Gles;" "offset" "(Ljava/nio/Buffer;)I" a6))
        %array-3))))
(defjava "Landroid/opengl/GLES20;" "glReleaseShaderCompiler" "()V" :ret :void :args
  ()
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glReleaseShaderCompiler")
      (dex-const-string "")
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_INTS" "[J")
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      0
      0)))
(defjava "Landroid/opengl/GLES20;" "glRenderbufferStorage" "(IIII)V" :ret :void :args
  ((a0 :jint) (a1 :jint) (a2 :jint) (a3 :jint))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glRenderbufferStorage")
      (dex-const-string "iiii")
      (let
        ((%array-1 (dex-new-array "[J" 4)))
        (dex-aput-wide %array-1 0 (dex-int-to-long a0))
        (dex-aput-wide %array-1 1 (dex-int-to-long a1))
        (dex-aput-wide %array-1 2 (dex-int-to-long a2))
        (dex-aput-wide %array-1 3 (dex-int-to-long a3))
        %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      0
      0)))
(defjava "Landroid/opengl/GLES20;" "glSampleCoverage" "(FZ)V" :ret :void :args
  ((a0 :jfloat) (a1 :jboolean))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glSampleCoverage")
      (dex-const-string "fi")
      (let
        ((%array-1 (dex-new-array "[J" 1)))
        (dex-aput-wide %array-1 0 (dex-int-to-long (if (dex-if-nez a1) 1 0)))
        %array-1)
      (let ((%array-2 (dex-new-array "[F" 1))) (dex-aput %array-2 0 a0) %array-2)
      0
      0)))
(defjava "Landroid/opengl/GLES20;" "glScissor" "(IIII)V" :ret :void :args
  ((a0 :jint) (a1 :jint) (a2 :jint) (a3 :jint))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glScissor")
      (dex-const-string "iiii")
      (let
        ((%array-1 (dex-new-array "[J" 4)))
        (dex-aput-wide %array-1 0 (dex-int-to-long a0))
        (dex-aput-wide %array-1 1 (dex-int-to-long a1))
        (dex-aput-wide %array-1 2 (dex-int-to-long a2))
        (dex-aput-wide %array-1 3 (dex-int-to-long a3))
        %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      0
      0)))
(defjava "Landroid/opengl/GLES20;" "glShaderBinary" "(ILjava/nio/IntBuffer;ILjava/nio/Buffer;I)V" :ret :void
  :args ((a0 :jint) (a1 :jobject) (a2 :jint) (a3 :jobject) (a4 :jint))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glShaderBinary")
      (dex-const-string "ipipi")
      (let
        ((%array-1 (dex-new-array "[J" 3)))
        (dex-aput-wide %array-1 0 (dex-int-to-long a0))
        (dex-aput-wide %array-1 1 (dex-int-to-long a2))
        (dex-aput-wide %array-1 2 (dex-int-to-long a4))
        %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      (let
        ((%array-2 (dex-new-array "[Ljava/lang/Object;" 2)))
        (dex-aput-object %array-2 0
          (dex-invoke-static "Lsnx/android/opengl/Gles;" "base" "(Ljava/nio/Buffer;)Ljava/lang/Object;" a1))
        (dex-aput-object %array-2 1
          (dex-invoke-static "Lsnx/android/opengl/Gles;" "base" "(Ljava/nio/Buffer;)Ljava/lang/Object;" a3))
        %array-2)
      (let
        ((%array-3 (dex-new-array "[I" 2)))
        (dex-aput %array-3 0
          (dex-invoke-static "Lsnx/android/opengl/Gles;" "offset" "(Ljava/nio/Buffer;)I" a1))
        (dex-aput %array-3 1
          (dex-invoke-static "Lsnx/android/opengl/Gles;" "offset" "(Ljava/nio/Buffer;)I" a3))
        %array-3))))
(defjava "Landroid/opengl/GLES20;" "glStencilFunc" "(III)V" :ret :void :args
  ((a0 :jint) (a1 :jint) (a2 :jint))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glStencilFunc")
      (dex-const-string "iii")
      (let
        ((%array-1 (dex-new-array "[J" 3)))
        (dex-aput-wide %array-1 0 (dex-int-to-long a0))
        (dex-aput-wide %array-1 1 (dex-int-to-long a1))
        (dex-aput-wide %array-1 2 (dex-int-to-long a2))
        %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      0
      0)))
(defjava "Landroid/opengl/GLES20;" "glStencilFuncSeparate" "(IIII)V" :ret :void :args
  ((a0 :jint) (a1 :jint) (a2 :jint) (a3 :jint))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glStencilFuncSeparate")
      (dex-const-string "iiii")
      (let
        ((%array-1 (dex-new-array "[J" 4)))
        (dex-aput-wide %array-1 0 (dex-int-to-long a0))
        (dex-aput-wide %array-1 1 (dex-int-to-long a1))
        (dex-aput-wide %array-1 2 (dex-int-to-long a2))
        (dex-aput-wide %array-1 3 (dex-int-to-long a3))
        %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      0
      0)))
(defjava "Landroid/opengl/GLES20;" "glStencilMask" "(I)V" :ret :void :args
  ((a0 :jint))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glStencilMask")
      (dex-const-string "i")
      (let ((%array-1 (dex-new-array "[J" 1))) (dex-aput-wide %array-1 0 (dex-int-to-long a0)) %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      0
      0)))
(defjava "Landroid/opengl/GLES20;" "glStencilMaskSeparate" "(II)V" :ret :void :args
  ((a0 :jint) (a1 :jint))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glStencilMaskSeparate")
      (dex-const-string "ii")
      (let
        ((%array-1 (dex-new-array "[J" 2)))
        (dex-aput-wide %array-1 0 (dex-int-to-long a0))
        (dex-aput-wide %array-1 1 (dex-int-to-long a1))
        %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      0
      0)))
(defjava "Landroid/opengl/GLES20;" "glStencilOp" "(III)V" :ret :void :args
  ((a0 :jint) (a1 :jint) (a2 :jint))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glStencilOp")
      (dex-const-string "iii")
      (let
        ((%array-1 (dex-new-array "[J" 3)))
        (dex-aput-wide %array-1 0 (dex-int-to-long a0))
        (dex-aput-wide %array-1 1 (dex-int-to-long a1))
        (dex-aput-wide %array-1 2 (dex-int-to-long a2))
        %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      0
      0)))
(defjava "Landroid/opengl/GLES20;" "glStencilOpSeparate" "(IIII)V" :ret :void :args
  ((a0 :jint) (a1 :jint) (a2 :jint) (a3 :jint))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glStencilOpSeparate")
      (dex-const-string "iiii")
      (let
        ((%array-1 (dex-new-array "[J" 4)))
        (dex-aput-wide %array-1 0 (dex-int-to-long a0))
        (dex-aput-wide %array-1 1 (dex-int-to-long a1))
        (dex-aput-wide %array-1 2 (dex-int-to-long a2))
        (dex-aput-wide %array-1 3 (dex-int-to-long a3))
        %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      0
      0)))
(defjava "Landroid/opengl/GLES20;" "glTexImage2D" "(IIIIIIIILjava/nio/Buffer;)V" :ret :void :args
  ((a0 :jint) (a1 :jint) (a2 :jint) (a3 :jint) (a4 :jint) (a5 :jint) (a6 :jint) (a7 :jint) (a8 :jobject))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glTexImage2D")
      (dex-const-string "iiiiiiiip")
      (let
        ((%array-1 (dex-new-array "[J" 8)))
        (dex-aput-wide %array-1 0 (dex-int-to-long a0))
        (dex-aput-wide %array-1 1 (dex-int-to-long a1))
        (dex-aput-wide %array-1 2 (dex-int-to-long a2))
        (dex-aput-wide %array-1 3 (dex-int-to-long a3))
        (dex-aput-wide %array-1 4 (dex-int-to-long a4))
        (dex-aput-wide %array-1 5 (dex-int-to-long a5))
        (dex-aput-wide %array-1 6 (dex-int-to-long a6))
        (dex-aput-wide %array-1 7 (dex-int-to-long a7))
        %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      (let
        ((%array-2 (dex-new-array "[Ljava/lang/Object;" 1)))
        (dex-aput-object %array-2 0
          (dex-invoke-static "Lsnx/android/opengl/Gles;" "base" "(Ljava/nio/Buffer;)Ljava/lang/Object;" a8))
        %array-2)
      (let
        ((%array-3 (dex-new-array "[I" 1)))
        (dex-aput %array-3 0
          (dex-invoke-static "Lsnx/android/opengl/Gles;" "offset" "(Ljava/nio/Buffer;)I" a8))
        %array-3))))
(defjava "Landroid/opengl/GLES20;" "glTexParameterf" "(IIF)V" :ret :void :args
  ((a0 :jint) (a1 :jint) (a2 :jfloat))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glTexParameterf")
      (dex-const-string "iif")
      (let
        ((%array-1 (dex-new-array "[J" 2)))
        (dex-aput-wide %array-1 0 (dex-int-to-long a0))
        (dex-aput-wide %array-1 1 (dex-int-to-long a1))
        %array-1)
      (let ((%array-2 (dex-new-array "[F" 1))) (dex-aput %array-2 0 a2) %array-2)
      0
      0)))
(defjava "Landroid/opengl/GLES20;" "glTexParameterfv" "(IILjava/nio/FloatBuffer;)V" :ret :void :args
  ((a0 :jint) (a1 :jint) (a2 :jobject))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glTexParameterfv")
      (dex-const-string "iip")
      (let
        ((%array-1 (dex-new-array "[J" 2)))
        (dex-aput-wide %array-1 0 (dex-int-to-long a0))
        (dex-aput-wide %array-1 1 (dex-int-to-long a1))
        %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      (let
        ((%array-2 (dex-new-array "[Ljava/lang/Object;" 1)))
        (dex-aput-object %array-2 0
          (dex-invoke-static "Lsnx/android/opengl/Gles;" "base" "(Ljava/nio/Buffer;)Ljava/lang/Object;" a2))
        %array-2)
      (let
        ((%array-3 (dex-new-array "[I" 1)))
        (dex-aput %array-3 0
          (dex-invoke-static "Lsnx/android/opengl/Gles;" "offset" "(Ljava/nio/Buffer;)I" a2))
        %array-3))))
(defjava "Landroid/opengl/GLES20;" "glTexParameteri" "(III)V" :ret :void :args
  ((a0 :jint) (a1 :jint) (a2 :jint))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glTexParameteri")
      (dex-const-string "iii")
      (let
        ((%array-1 (dex-new-array "[J" 3)))
        (dex-aput-wide %array-1 0 (dex-int-to-long a0))
        (dex-aput-wide %array-1 1 (dex-int-to-long a1))
        (dex-aput-wide %array-1 2 (dex-int-to-long a2))
        %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      0
      0)))
(defjava "Landroid/opengl/GLES20;" "glTexParameteriv" "(IILjava/nio/IntBuffer;)V" :ret :void :args
  ((a0 :jint) (a1 :jint) (a2 :jobject))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glTexParameteriv")
      (dex-const-string "iip")
      (let
        ((%array-1 (dex-new-array "[J" 2)))
        (dex-aput-wide %array-1 0 (dex-int-to-long a0))
        (dex-aput-wide %array-1 1 (dex-int-to-long a1))
        %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      (let
        ((%array-2 (dex-new-array "[Ljava/lang/Object;" 1)))
        (dex-aput-object %array-2 0
          (dex-invoke-static "Lsnx/android/opengl/Gles;" "base" "(Ljava/nio/Buffer;)Ljava/lang/Object;" a2))
        %array-2)
      (let
        ((%array-3 (dex-new-array "[I" 1)))
        (dex-aput %array-3 0
          (dex-invoke-static "Lsnx/android/opengl/Gles;" "offset" "(Ljava/nio/Buffer;)I" a2))
        %array-3))))
(defjava "Landroid/opengl/GLES20;" "glTexSubImage2D" "(IIIIIIIILjava/nio/Buffer;)V" :ret :void :args
  ((a0 :jint) (a1 :jint) (a2 :jint) (a3 :jint) (a4 :jint) (a5 :jint) (a6 :jint) (a7 :jint) (a8 :jobject))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glTexSubImage2D")
      (dex-const-string "iiiiiiiip")
      (let
        ((%array-1 (dex-new-array "[J" 8)))
        (dex-aput-wide %array-1 0 (dex-int-to-long a0))
        (dex-aput-wide %array-1 1 (dex-int-to-long a1))
        (dex-aput-wide %array-1 2 (dex-int-to-long a2))
        (dex-aput-wide %array-1 3 (dex-int-to-long a3))
        (dex-aput-wide %array-1 4 (dex-int-to-long a4))
        (dex-aput-wide %array-1 5 (dex-int-to-long a5))
        (dex-aput-wide %array-1 6 (dex-int-to-long a6))
        (dex-aput-wide %array-1 7 (dex-int-to-long a7))
        %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      (let
        ((%array-2 (dex-new-array "[Ljava/lang/Object;" 1)))
        (dex-aput-object %array-2 0
          (dex-invoke-static "Lsnx/android/opengl/Gles;" "base" "(Ljava/nio/Buffer;)Ljava/lang/Object;" a8))
        %array-2)
      (let
        ((%array-3 (dex-new-array "[I" 1)))
        (dex-aput %array-3 0
          (dex-invoke-static "Lsnx/android/opengl/Gles;" "offset" "(Ljava/nio/Buffer;)I" a8))
        %array-3))))
(defjava "Landroid/opengl/GLES20;" "glUniform1f" "(IF)V" :ret :void :args
  ((a0 :jint) (a1 :jfloat))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glUniform1f")
      (dex-const-string "if")
      (let ((%array-1 (dex-new-array "[J" 1))) (dex-aput-wide %array-1 0 (dex-int-to-long a0)) %array-1)
      (let ((%array-2 (dex-new-array "[F" 1))) (dex-aput %array-2 0 a1) %array-2)
      0
      0)))
(defjava "Landroid/opengl/GLES20;" "glUniform1fv" "(IILjava/nio/FloatBuffer;)V" :ret :void :args
  ((a0 :jint) (a1 :jint) (a2 :jobject))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glUniform1fv")
      (dex-const-string "iip")
      (let
        ((%array-1 (dex-new-array "[J" 2)))
        (dex-aput-wide %array-1 0 (dex-int-to-long a0))
        (dex-aput-wide %array-1 1 (dex-int-to-long a1))
        %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      (let
        ((%array-2 (dex-new-array "[Ljava/lang/Object;" 1)))
        (dex-aput-object %array-2 0
          (dex-invoke-static "Lsnx/android/opengl/Gles;" "base" "(Ljava/nio/Buffer;)Ljava/lang/Object;" a2))
        %array-2)
      (let
        ((%array-3 (dex-new-array "[I" 1)))
        (dex-aput %array-3 0
          (dex-invoke-static "Lsnx/android/opengl/Gles;" "offset" "(Ljava/nio/Buffer;)I" a2))
        %array-3))))
(defjava "Landroid/opengl/GLES20;" "glUniform1fv" "(II[FI)V" :ret :void :args
  ((a0 :jint) (a1 :jint) (a2 :jarray) (a3 :jint))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "checkArray" "(Ljava/lang/Object;I)V" a2 a3)
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glUniform1fv")
      (dex-const-string "iip")
      (let
        ((%array-1 (dex-new-array "[J" 2)))
        (dex-aput-wide %array-1 0 (dex-int-to-long a0))
        (dex-aput-wide %array-1 1 (dex-int-to-long a1))
        %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      (let ((%array-2 (dex-new-array "[Ljava/lang/Object;" 1))) (dex-aput-object %array-2 0 a2) %array-2)
      (let ((%array-3 (dex-new-array "[I" 1))) (dex-aput %array-3 0 (dex-shl-int a3 2)) %array-3))))
(defjava "Landroid/opengl/GLES20;" "glUniform1i" "(II)V" :ret :void :args
  ((a0 :jint) (a1 :jint))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glUniform1i")
      (dex-const-string "ii")
      (let
        ((%array-1 (dex-new-array "[J" 2)))
        (dex-aput-wide %array-1 0 (dex-int-to-long a0))
        (dex-aput-wide %array-1 1 (dex-int-to-long a1))
        %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      0
      0)))
(defjava "Landroid/opengl/GLES20;" "glUniform1iv" "(IILjava/nio/IntBuffer;)V" :ret :void :args
  ((a0 :jint) (a1 :jint) (a2 :jobject))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glUniform1iv")
      (dex-const-string "iip")
      (let
        ((%array-1 (dex-new-array "[J" 2)))
        (dex-aput-wide %array-1 0 (dex-int-to-long a0))
        (dex-aput-wide %array-1 1 (dex-int-to-long a1))
        %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      (let
        ((%array-2 (dex-new-array "[Ljava/lang/Object;" 1)))
        (dex-aput-object %array-2 0
          (dex-invoke-static "Lsnx/android/opengl/Gles;" "base" "(Ljava/nio/Buffer;)Ljava/lang/Object;" a2))
        %array-2)
      (let
        ((%array-3 (dex-new-array "[I" 1)))
        (dex-aput %array-3 0
          (dex-invoke-static "Lsnx/android/opengl/Gles;" "offset" "(Ljava/nio/Buffer;)I" a2))
        %array-3))))
(defjava "Landroid/opengl/GLES20;" "glUniform1iv" "(II[II)V" :ret :void :args
  ((a0 :jint) (a1 :jint) (a2 :jarray) (a3 :jint))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "checkArray" "(Ljava/lang/Object;I)V" a2 a3)
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glUniform1iv")
      (dex-const-string "iip")
      (let
        ((%array-1 (dex-new-array "[J" 2)))
        (dex-aput-wide %array-1 0 (dex-int-to-long a0))
        (dex-aput-wide %array-1 1 (dex-int-to-long a1))
        %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      (let ((%array-2 (dex-new-array "[Ljava/lang/Object;" 1))) (dex-aput-object %array-2 0 a2) %array-2)
      (let ((%array-3 (dex-new-array "[I" 1))) (dex-aput %array-3 0 (dex-shl-int a3 2)) %array-3))))
(defjava "Landroid/opengl/GLES20;" "glUniform2f" "(IFF)V" :ret :void :args
  ((a0 :jint) (a1 :jfloat) (a2 :jfloat))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glUniform2f")
      (dex-const-string "iff")
      (let ((%array-1 (dex-new-array "[J" 1))) (dex-aput-wide %array-1 0 (dex-int-to-long a0)) %array-1)
      (let ((%array-2 (dex-new-array "[F" 2))) (dex-aput %array-2 0 a1) (dex-aput %array-2 1 a2) %array-2)
      0
      0)))
(defjava "Landroid/opengl/GLES20;" "glUniform2fv" "(IILjava/nio/FloatBuffer;)V" :ret :void :args
  ((a0 :jint) (a1 :jint) (a2 :jobject))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glUniform2fv")
      (dex-const-string "iip")
      (let
        ((%array-1 (dex-new-array "[J" 2)))
        (dex-aput-wide %array-1 0 (dex-int-to-long a0))
        (dex-aput-wide %array-1 1 (dex-int-to-long a1))
        %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      (let
        ((%array-2 (dex-new-array "[Ljava/lang/Object;" 1)))
        (dex-aput-object %array-2 0
          (dex-invoke-static "Lsnx/android/opengl/Gles;" "base" "(Ljava/nio/Buffer;)Ljava/lang/Object;" a2))
        %array-2)
      (let
        ((%array-3 (dex-new-array "[I" 1)))
        (dex-aput %array-3 0
          (dex-invoke-static "Lsnx/android/opengl/Gles;" "offset" "(Ljava/nio/Buffer;)I" a2))
        %array-3))))
(defjava "Landroid/opengl/GLES20;" "glUniform2fv" "(II[FI)V" :ret :void :args
  ((a0 :jint) (a1 :jint) (a2 :jarray) (a3 :jint))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "checkArray" "(Ljava/lang/Object;I)V" a2 a3)
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glUniform2fv")
      (dex-const-string "iip")
      (let
        ((%array-1 (dex-new-array "[J" 2)))
        (dex-aput-wide %array-1 0 (dex-int-to-long a0))
        (dex-aput-wide %array-1 1 (dex-int-to-long a1))
        %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      (let ((%array-2 (dex-new-array "[Ljava/lang/Object;" 1))) (dex-aput-object %array-2 0 a2) %array-2)
      (let ((%array-3 (dex-new-array "[I" 1))) (dex-aput %array-3 0 (dex-shl-int a3 2)) %array-3))))
(defjava "Landroid/opengl/GLES20;" "glUniform2i" "(III)V" :ret :void :args
  ((a0 :jint) (a1 :jint) (a2 :jint))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glUniform2i")
      (dex-const-string "iii")
      (let
        ((%array-1 (dex-new-array "[J" 3)))
        (dex-aput-wide %array-1 0 (dex-int-to-long a0))
        (dex-aput-wide %array-1 1 (dex-int-to-long a1))
        (dex-aput-wide %array-1 2 (dex-int-to-long a2))
        %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      0
      0)))
(defjava "Landroid/opengl/GLES20;" "glUniform2iv" "(IILjava/nio/IntBuffer;)V" :ret :void :args
  ((a0 :jint) (a1 :jint) (a2 :jobject))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glUniform2iv")
      (dex-const-string "iip")
      (let
        ((%array-1 (dex-new-array "[J" 2)))
        (dex-aput-wide %array-1 0 (dex-int-to-long a0))
        (dex-aput-wide %array-1 1 (dex-int-to-long a1))
        %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      (let
        ((%array-2 (dex-new-array "[Ljava/lang/Object;" 1)))
        (dex-aput-object %array-2 0
          (dex-invoke-static "Lsnx/android/opengl/Gles;" "base" "(Ljava/nio/Buffer;)Ljava/lang/Object;" a2))
        %array-2)
      (let
        ((%array-3 (dex-new-array "[I" 1)))
        (dex-aput %array-3 0
          (dex-invoke-static "Lsnx/android/opengl/Gles;" "offset" "(Ljava/nio/Buffer;)I" a2))
        %array-3))))
(defjava "Landroid/opengl/GLES20;" "glUniform2iv" "(II[II)V" :ret :void :args
  ((a0 :jint) (a1 :jint) (a2 :jarray) (a3 :jint))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "checkArray" "(Ljava/lang/Object;I)V" a2 a3)
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glUniform2iv")
      (dex-const-string "iip")
      (let
        ((%array-1 (dex-new-array "[J" 2)))
        (dex-aput-wide %array-1 0 (dex-int-to-long a0))
        (dex-aput-wide %array-1 1 (dex-int-to-long a1))
        %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      (let ((%array-2 (dex-new-array "[Ljava/lang/Object;" 1))) (dex-aput-object %array-2 0 a2) %array-2)
      (let ((%array-3 (dex-new-array "[I" 1))) (dex-aput %array-3 0 (dex-shl-int a3 2)) %array-3))))
(defjava "Landroid/opengl/GLES20;" "glUniform3f" "(IFFF)V" :ret :void :args
  ((a0 :jint) (a1 :jfloat) (a2 :jfloat) (a3 :jfloat))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glUniform3f")
      (dex-const-string "ifff")
      (let ((%array-1 (dex-new-array "[J" 1))) (dex-aput-wide %array-1 0 (dex-int-to-long a0)) %array-1)
      (let
        ((%array-2 (dex-new-array "[F" 3)))
        (dex-aput %array-2 0 a1)
        (dex-aput %array-2 1 a2)
        (dex-aput %array-2 2 a3)
        %array-2)
      0
      0)))
(defjava "Landroid/opengl/GLES20;" "glUniform3fv" "(IILjava/nio/FloatBuffer;)V" :ret :void :args
  ((a0 :jint) (a1 :jint) (a2 :jobject))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glUniform3fv")
      (dex-const-string "iip")
      (let
        ((%array-1 (dex-new-array "[J" 2)))
        (dex-aput-wide %array-1 0 (dex-int-to-long a0))
        (dex-aput-wide %array-1 1 (dex-int-to-long a1))
        %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      (let
        ((%array-2 (dex-new-array "[Ljava/lang/Object;" 1)))
        (dex-aput-object %array-2 0
          (dex-invoke-static "Lsnx/android/opengl/Gles;" "base" "(Ljava/nio/Buffer;)Ljava/lang/Object;" a2))
        %array-2)
      (let
        ((%array-3 (dex-new-array "[I" 1)))
        (dex-aput %array-3 0
          (dex-invoke-static "Lsnx/android/opengl/Gles;" "offset" "(Ljava/nio/Buffer;)I" a2))
        %array-3))))
(defjava "Landroid/opengl/GLES20;" "glUniform3fv" "(II[FI)V" :ret :void :args
  ((a0 :jint) (a1 :jint) (a2 :jarray) (a3 :jint))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "checkArray" "(Ljava/lang/Object;I)V" a2 a3)
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glUniform3fv")
      (dex-const-string "iip")
      (let
        ((%array-1 (dex-new-array "[J" 2)))
        (dex-aput-wide %array-1 0 (dex-int-to-long a0))
        (dex-aput-wide %array-1 1 (dex-int-to-long a1))
        %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      (let ((%array-2 (dex-new-array "[Ljava/lang/Object;" 1))) (dex-aput-object %array-2 0 a2) %array-2)
      (let ((%array-3 (dex-new-array "[I" 1))) (dex-aput %array-3 0 (dex-shl-int a3 2)) %array-3))))
(defjava "Landroid/opengl/GLES20;" "glUniform3i" "(IIII)V" :ret :void :args
  ((a0 :jint) (a1 :jint) (a2 :jint) (a3 :jint))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glUniform3i")
      (dex-const-string "iiii")
      (let
        ((%array-1 (dex-new-array "[J" 4)))
        (dex-aput-wide %array-1 0 (dex-int-to-long a0))
        (dex-aput-wide %array-1 1 (dex-int-to-long a1))
        (dex-aput-wide %array-1 2 (dex-int-to-long a2))
        (dex-aput-wide %array-1 3 (dex-int-to-long a3))
        %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      0
      0)))
(defjava "Landroid/opengl/GLES20;" "glUniform3iv" "(IILjava/nio/IntBuffer;)V" :ret :void :args
  ((a0 :jint) (a1 :jint) (a2 :jobject))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glUniform3iv")
      (dex-const-string "iip")
      (let
        ((%array-1 (dex-new-array "[J" 2)))
        (dex-aput-wide %array-1 0 (dex-int-to-long a0))
        (dex-aput-wide %array-1 1 (dex-int-to-long a1))
        %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      (let
        ((%array-2 (dex-new-array "[Ljava/lang/Object;" 1)))
        (dex-aput-object %array-2 0
          (dex-invoke-static "Lsnx/android/opengl/Gles;" "base" "(Ljava/nio/Buffer;)Ljava/lang/Object;" a2))
        %array-2)
      (let
        ((%array-3 (dex-new-array "[I" 1)))
        (dex-aput %array-3 0
          (dex-invoke-static "Lsnx/android/opengl/Gles;" "offset" "(Ljava/nio/Buffer;)I" a2))
        %array-3))))
(defjava "Landroid/opengl/GLES20;" "glUniform3iv" "(II[II)V" :ret :void :args
  ((a0 :jint) (a1 :jint) (a2 :jarray) (a3 :jint))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "checkArray" "(Ljava/lang/Object;I)V" a2 a3)
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glUniform3iv")
      (dex-const-string "iip")
      (let
        ((%array-1 (dex-new-array "[J" 2)))
        (dex-aput-wide %array-1 0 (dex-int-to-long a0))
        (dex-aput-wide %array-1 1 (dex-int-to-long a1))
        %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      (let ((%array-2 (dex-new-array "[Ljava/lang/Object;" 1))) (dex-aput-object %array-2 0 a2) %array-2)
      (let ((%array-3 (dex-new-array "[I" 1))) (dex-aput %array-3 0 (dex-shl-int a3 2)) %array-3))))
(defjava "Landroid/opengl/GLES20;" "glUniform4f" "(IFFFF)V" :ret :void :args
  ((a0 :jint) (a1 :jfloat) (a2 :jfloat) (a3 :jfloat) (a4 :jfloat))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glUniform4f")
      (dex-const-string "iffff")
      (let ((%array-1 (dex-new-array "[J" 1))) (dex-aput-wide %array-1 0 (dex-int-to-long a0)) %array-1)
      (let
        ((%array-2 (dex-new-array "[F" 4)))
        (dex-aput %array-2 0 a1)
        (dex-aput %array-2 1 a2)
        (dex-aput %array-2 2 a3)
        (dex-aput %array-2 3 a4)
        %array-2)
      0
      0)))
(defjava "Landroid/opengl/GLES20;" "glUniform4fv" "(IILjava/nio/FloatBuffer;)V" :ret :void :args
  ((a0 :jint) (a1 :jint) (a2 :jobject))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glUniform4fv")
      (dex-const-string "iip")
      (let
        ((%array-1 (dex-new-array "[J" 2)))
        (dex-aput-wide %array-1 0 (dex-int-to-long a0))
        (dex-aput-wide %array-1 1 (dex-int-to-long a1))
        %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      (let
        ((%array-2 (dex-new-array "[Ljava/lang/Object;" 1)))
        (dex-aput-object %array-2 0
          (dex-invoke-static "Lsnx/android/opengl/Gles;" "base" "(Ljava/nio/Buffer;)Ljava/lang/Object;" a2))
        %array-2)
      (let
        ((%array-3 (dex-new-array "[I" 1)))
        (dex-aput %array-3 0
          (dex-invoke-static "Lsnx/android/opengl/Gles;" "offset" "(Ljava/nio/Buffer;)I" a2))
        %array-3))))
(defjava "Landroid/opengl/GLES20;" "glUniform4fv" "(II[FI)V" :ret :void :args
  ((a0 :jint) (a1 :jint) (a2 :jarray) (a3 :jint))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "checkArray" "(Ljava/lang/Object;I)V" a2 a3)
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glUniform4fv")
      (dex-const-string "iip")
      (let
        ((%array-1 (dex-new-array "[J" 2)))
        (dex-aput-wide %array-1 0 (dex-int-to-long a0))
        (dex-aput-wide %array-1 1 (dex-int-to-long a1))
        %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      (let ((%array-2 (dex-new-array "[Ljava/lang/Object;" 1))) (dex-aput-object %array-2 0 a2) %array-2)
      (let ((%array-3 (dex-new-array "[I" 1))) (dex-aput %array-3 0 (dex-shl-int a3 2)) %array-3))))
(defjava "Landroid/opengl/GLES20;" "glUniform4i" "(IIIII)V" :ret :void :args
  ((a0 :jint) (a1 :jint) (a2 :jint) (a3 :jint) (a4 :jint))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glUniform4i")
      (dex-const-string "iiiii")
      (let
        ((%array-1 (dex-new-array "[J" 5)))
        (dex-aput-wide %array-1 0 (dex-int-to-long a0))
        (dex-aput-wide %array-1 1 (dex-int-to-long a1))
        (dex-aput-wide %array-1 2 (dex-int-to-long a2))
        (dex-aput-wide %array-1 3 (dex-int-to-long a3))
        (dex-aput-wide %array-1 4 (dex-int-to-long a4))
        %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      0
      0)))
(defjava "Landroid/opengl/GLES20;" "glUniform4iv" "(IILjava/nio/IntBuffer;)V" :ret :void :args
  ((a0 :jint) (a1 :jint) (a2 :jobject))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glUniform4iv")
      (dex-const-string "iip")
      (let
        ((%array-1 (dex-new-array "[J" 2)))
        (dex-aput-wide %array-1 0 (dex-int-to-long a0))
        (dex-aput-wide %array-1 1 (dex-int-to-long a1))
        %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      (let
        ((%array-2 (dex-new-array "[Ljava/lang/Object;" 1)))
        (dex-aput-object %array-2 0
          (dex-invoke-static "Lsnx/android/opengl/Gles;" "base" "(Ljava/nio/Buffer;)Ljava/lang/Object;" a2))
        %array-2)
      (let
        ((%array-3 (dex-new-array "[I" 1)))
        (dex-aput %array-3 0
          (dex-invoke-static "Lsnx/android/opengl/Gles;" "offset" "(Ljava/nio/Buffer;)I" a2))
        %array-3))))
(defjava "Landroid/opengl/GLES20;" "glUniform4iv" "(II[II)V" :ret :void :args
  ((a0 :jint) (a1 :jint) (a2 :jarray) (a3 :jint))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "checkArray" "(Ljava/lang/Object;I)V" a2 a3)
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glUniform4iv")
      (dex-const-string "iip")
      (let
        ((%array-1 (dex-new-array "[J" 2)))
        (dex-aput-wide %array-1 0 (dex-int-to-long a0))
        (dex-aput-wide %array-1 1 (dex-int-to-long a1))
        %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      (let ((%array-2 (dex-new-array "[Ljava/lang/Object;" 1))) (dex-aput-object %array-2 0 a2) %array-2)
      (let ((%array-3 (dex-new-array "[I" 1))) (dex-aput %array-3 0 (dex-shl-int a3 2)) %array-3))))
(defjava "Landroid/opengl/GLES20;" "glUniformMatrix2fv" "(IIZLjava/nio/FloatBuffer;)V" :ret :void :args
  ((a0 :jint) (a1 :jint) (a2 :jboolean) (a3 :jobject))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glUniformMatrix2fv")
      (dex-const-string "iiip")
      (let
        ((%array-1 (dex-new-array "[J" 3)))
        (dex-aput-wide %array-1 0 (dex-int-to-long a0))
        (dex-aput-wide %array-1 1 (dex-int-to-long a1))
        (dex-aput-wide %array-1 2 (dex-int-to-long (if (dex-if-nez a2) 1 0)))
        %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      (let
        ((%array-2 (dex-new-array "[Ljava/lang/Object;" 1)))
        (dex-aput-object %array-2 0
          (dex-invoke-static "Lsnx/android/opengl/Gles;" "base" "(Ljava/nio/Buffer;)Ljava/lang/Object;" a3))
        %array-2)
      (let
        ((%array-3 (dex-new-array "[I" 1)))
        (dex-aput %array-3 0
          (dex-invoke-static "Lsnx/android/opengl/Gles;" "offset" "(Ljava/nio/Buffer;)I" a3))
        %array-3))))
(defjava "Landroid/opengl/GLES20;" "glUniformMatrix2fv" "(IIZ[FI)V" :ret :void :args
  ((a0 :jint) (a1 :jint) (a2 :jboolean) (a3 :jarray) (a4 :jint))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "checkArray" "(Ljava/lang/Object;I)V" a3 a4)
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glUniformMatrix2fv")
      (dex-const-string "iiip")
      (let
        ((%array-1 (dex-new-array "[J" 3)))
        (dex-aput-wide %array-1 0 (dex-int-to-long a0))
        (dex-aput-wide %array-1 1 (dex-int-to-long a1))
        (dex-aput-wide %array-1 2 (dex-int-to-long (if (dex-if-nez a2) 1 0)))
        %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      (let ((%array-2 (dex-new-array "[Ljava/lang/Object;" 1))) (dex-aput-object %array-2 0 a3) %array-2)
      (let ((%array-3 (dex-new-array "[I" 1))) (dex-aput %array-3 0 (dex-shl-int a4 2)) %array-3))))
(defjava "Landroid/opengl/GLES20;" "glUniformMatrix3fv" "(IIZLjava/nio/FloatBuffer;)V" :ret :void :args
  ((a0 :jint) (a1 :jint) (a2 :jboolean) (a3 :jobject))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glUniformMatrix3fv")
      (dex-const-string "iiip")
      (let
        ((%array-1 (dex-new-array "[J" 3)))
        (dex-aput-wide %array-1 0 (dex-int-to-long a0))
        (dex-aput-wide %array-1 1 (dex-int-to-long a1))
        (dex-aput-wide %array-1 2 (dex-int-to-long (if (dex-if-nez a2) 1 0)))
        %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      (let
        ((%array-2 (dex-new-array "[Ljava/lang/Object;" 1)))
        (dex-aput-object %array-2 0
          (dex-invoke-static "Lsnx/android/opengl/Gles;" "base" "(Ljava/nio/Buffer;)Ljava/lang/Object;" a3))
        %array-2)
      (let
        ((%array-3 (dex-new-array "[I" 1)))
        (dex-aput %array-3 0
          (dex-invoke-static "Lsnx/android/opengl/Gles;" "offset" "(Ljava/nio/Buffer;)I" a3))
        %array-3))))
(defjava "Landroid/opengl/GLES20;" "glUniformMatrix3fv" "(IIZ[FI)V" :ret :void :args
  ((a0 :jint) (a1 :jint) (a2 :jboolean) (a3 :jarray) (a4 :jint))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "checkArray" "(Ljava/lang/Object;I)V" a3 a4)
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glUniformMatrix3fv")
      (dex-const-string "iiip")
      (let
        ((%array-1 (dex-new-array "[J" 3)))
        (dex-aput-wide %array-1 0 (dex-int-to-long a0))
        (dex-aput-wide %array-1 1 (dex-int-to-long a1))
        (dex-aput-wide %array-1 2 (dex-int-to-long (if (dex-if-nez a2) 1 0)))
        %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      (let ((%array-2 (dex-new-array "[Ljava/lang/Object;" 1))) (dex-aput-object %array-2 0 a3) %array-2)
      (let ((%array-3 (dex-new-array "[I" 1))) (dex-aput %array-3 0 (dex-shl-int a4 2)) %array-3))))
(defjava "Landroid/opengl/GLES20;" "glUniformMatrix4fv" "(IIZLjava/nio/FloatBuffer;)V" :ret :void :args
  ((a0 :jint) (a1 :jint) (a2 :jboolean) (a3 :jobject))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glUniformMatrix4fv")
      (dex-const-string "iiip")
      (let
        ((%array-1 (dex-new-array "[J" 3)))
        (dex-aput-wide %array-1 0 (dex-int-to-long a0))
        (dex-aput-wide %array-1 1 (dex-int-to-long a1))
        (dex-aput-wide %array-1 2 (dex-int-to-long (if (dex-if-nez a2) 1 0)))
        %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      (let
        ((%array-2 (dex-new-array "[Ljava/lang/Object;" 1)))
        (dex-aput-object %array-2 0
          (dex-invoke-static "Lsnx/android/opengl/Gles;" "base" "(Ljava/nio/Buffer;)Ljava/lang/Object;" a3))
        %array-2)
      (let
        ((%array-3 (dex-new-array "[I" 1)))
        (dex-aput %array-3 0
          (dex-invoke-static "Lsnx/android/opengl/Gles;" "offset" "(Ljava/nio/Buffer;)I" a3))
        %array-3))))
(defjava "Landroid/opengl/GLES20;" "glUniformMatrix4fv" "(IIZ[FI)V" :ret :void :args
  ((a0 :jint) (a1 :jint) (a2 :jboolean) (a3 :jarray) (a4 :jint))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "checkArray" "(Ljava/lang/Object;I)V" a3 a4)
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glUniformMatrix4fv")
      (dex-const-string "iiip")
      (let
        ((%array-1 (dex-new-array "[J" 3)))
        (dex-aput-wide %array-1 0 (dex-int-to-long a0))
        (dex-aput-wide %array-1 1 (dex-int-to-long a1))
        (dex-aput-wide %array-1 2 (dex-int-to-long (if (dex-if-nez a2) 1 0)))
        %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      (let ((%array-2 (dex-new-array "[Ljava/lang/Object;" 1))) (dex-aput-object %array-2 0 a3) %array-2)
      (let ((%array-3 (dex-new-array "[I" 1))) (dex-aput %array-3 0 (dex-shl-int a4 2)) %array-3))))
(defjava "Landroid/opengl/GLES20;" "glUseProgram" "(I)V" :ret :void :args
  ((a0 :jint))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glUseProgram")
      (dex-const-string "i")
      (let ((%array-1 (dex-new-array "[J" 1))) (dex-aput-wide %array-1 0 (dex-int-to-long a0)) %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      0
      0)))
(defjava "Landroid/opengl/GLES20;" "glValidateProgram" "(I)V" :ret :void :args
  ((a0 :jint))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glValidateProgram")
      (dex-const-string "i")
      (let ((%array-1 (dex-new-array "[J" 1))) (dex-aput-wide %array-1 0 (dex-int-to-long a0)) %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      0
      0)))
(defjava "Landroid/opengl/GLES20;" "glVertexAttrib1f" "(IF)V" :ret :void :args
  ((a0 :jint) (a1 :jfloat))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glVertexAttrib1f")
      (dex-const-string "if")
      (let ((%array-1 (dex-new-array "[J" 1))) (dex-aput-wide %array-1 0 (dex-int-to-long a0)) %array-1)
      (let ((%array-2 (dex-new-array "[F" 1))) (dex-aput %array-2 0 a1) %array-2)
      0
      0)))
(defjava "Landroid/opengl/GLES20;" "glVertexAttrib1fv" "(ILjava/nio/FloatBuffer;)V" :ret :void :args
  ((a0 :jint) (a1 :jobject))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glVertexAttrib1fv")
      (dex-const-string "ip")
      (let ((%array-1 (dex-new-array "[J" 1))) (dex-aput-wide %array-1 0 (dex-int-to-long a0)) %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      (let
        ((%array-2 (dex-new-array "[Ljava/lang/Object;" 1)))
        (dex-aput-object %array-2 0
          (dex-invoke-static "Lsnx/android/opengl/Gles;" "base" "(Ljava/nio/Buffer;)Ljava/lang/Object;" a1))
        %array-2)
      (let
        ((%array-3 (dex-new-array "[I" 1)))
        (dex-aput %array-3 0
          (dex-invoke-static "Lsnx/android/opengl/Gles;" "offset" "(Ljava/nio/Buffer;)I" a1))
        %array-3))))
(defjava "Landroid/opengl/GLES20;" "glVertexAttrib2f" "(IFF)V" :ret :void :args
  ((a0 :jint) (a1 :jfloat) (a2 :jfloat))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glVertexAttrib2f")
      (dex-const-string "iff")
      (let ((%array-1 (dex-new-array "[J" 1))) (dex-aput-wide %array-1 0 (dex-int-to-long a0)) %array-1)
      (let ((%array-2 (dex-new-array "[F" 2))) (dex-aput %array-2 0 a1) (dex-aput %array-2 1 a2) %array-2)
      0
      0)))
(defjava "Landroid/opengl/GLES20;" "glVertexAttrib2fv" "(ILjava/nio/FloatBuffer;)V" :ret :void :args
  ((a0 :jint) (a1 :jobject))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glVertexAttrib2fv")
      (dex-const-string "ip")
      (let ((%array-1 (dex-new-array "[J" 1))) (dex-aput-wide %array-1 0 (dex-int-to-long a0)) %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      (let
        ((%array-2 (dex-new-array "[Ljava/lang/Object;" 1)))
        (dex-aput-object %array-2 0
          (dex-invoke-static "Lsnx/android/opengl/Gles;" "base" "(Ljava/nio/Buffer;)Ljava/lang/Object;" a1))
        %array-2)
      (let
        ((%array-3 (dex-new-array "[I" 1)))
        (dex-aput %array-3 0
          (dex-invoke-static "Lsnx/android/opengl/Gles;" "offset" "(Ljava/nio/Buffer;)I" a1))
        %array-3))))
(defjava "Landroid/opengl/GLES20;" "glVertexAttrib3f" "(IFFF)V" :ret :void :args
  ((a0 :jint) (a1 :jfloat) (a2 :jfloat) (a3 :jfloat))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glVertexAttrib3f")
      (dex-const-string "ifff")
      (let ((%array-1 (dex-new-array "[J" 1))) (dex-aput-wide %array-1 0 (dex-int-to-long a0)) %array-1)
      (let
        ((%array-2 (dex-new-array "[F" 3)))
        (dex-aput %array-2 0 a1)
        (dex-aput %array-2 1 a2)
        (dex-aput %array-2 2 a3)
        %array-2)
      0
      0)))
(defjava "Landroid/opengl/GLES20;" "glVertexAttrib3fv" "(ILjava/nio/FloatBuffer;)V" :ret :void :args
  ((a0 :jint) (a1 :jobject))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glVertexAttrib3fv")
      (dex-const-string "ip")
      (let ((%array-1 (dex-new-array "[J" 1))) (dex-aput-wide %array-1 0 (dex-int-to-long a0)) %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      (let
        ((%array-2 (dex-new-array "[Ljava/lang/Object;" 1)))
        (dex-aput-object %array-2 0
          (dex-invoke-static "Lsnx/android/opengl/Gles;" "base" "(Ljava/nio/Buffer;)Ljava/lang/Object;" a1))
        %array-2)
      (let
        ((%array-3 (dex-new-array "[I" 1)))
        (dex-aput %array-3 0
          (dex-invoke-static "Lsnx/android/opengl/Gles;" "offset" "(Ljava/nio/Buffer;)I" a1))
        %array-3))))
(defjava "Landroid/opengl/GLES20;" "glVertexAttrib4f" "(IFFFF)V" :ret :void :args
  ((a0 :jint) (a1 :jfloat) (a2 :jfloat) (a3 :jfloat) (a4 :jfloat))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glVertexAttrib4f")
      (dex-const-string "iffff")
      (let ((%array-1 (dex-new-array "[J" 1))) (dex-aput-wide %array-1 0 (dex-int-to-long a0)) %array-1)
      (let
        ((%array-2 (dex-new-array "[F" 4)))
        (dex-aput %array-2 0 a1)
        (dex-aput %array-2 1 a2)
        (dex-aput %array-2 2 a3)
        (dex-aput %array-2 3 a4)
        %array-2)
      0
      0)))
(defjava "Landroid/opengl/GLES20;" "glVertexAttrib4fv" "(ILjava/nio/FloatBuffer;)V" :ret :void :args
  ((a0 :jint) (a1 :jobject))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glVertexAttrib4fv")
      (dex-const-string "ip")
      (let ((%array-1 (dex-new-array "[J" 1))) (dex-aput-wide %array-1 0 (dex-int-to-long a0)) %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      (let
        ((%array-2 (dex-new-array "[Ljava/lang/Object;" 1)))
        (dex-aput-object %array-2 0
          (dex-invoke-static "Lsnx/android/opengl/Gles;" "base" "(Ljava/nio/Buffer;)Ljava/lang/Object;" a1))
        %array-2)
      (let
        ((%array-3 (dex-new-array "[I" 1)))
        (dex-aput %array-3 0
          (dex-invoke-static "Lsnx/android/opengl/Gles;" "offset" "(Ljava/nio/Buffer;)I" a1))
        %array-3))))
(defjava "Landroid/opengl/GLES20;" "glVertexAttribPointer" "(IIIZII)V" :ret :void :args
  ((a0 :jint) (a1 :jint) (a2 :jint) (a3 :jboolean) (a4 :jint) (a5 :jint))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glVertexAttribPointer")
      (dex-const-string "iiiiii")
      (let
        ((%array-1 (dex-new-array "[J" 6)))
        (dex-aput-wide %array-1 0 (dex-int-to-long a0))
        (dex-aput-wide %array-1 1 (dex-int-to-long a1))
        (dex-aput-wide %array-1 2 (dex-int-to-long a2))
        (dex-aput-wide %array-1 3 (dex-int-to-long (if (dex-if-nez a3) 1 0)))
        (dex-aput-wide %array-1 4 (dex-int-to-long a4))
        (dex-aput-wide %array-1 5 (dex-int-to-long a5))
        %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      0
      0)))
(defjava "Landroid/opengl/GLES20;" "glVertexAttribPointer" "(IIIZILjava/nio/Buffer;)V" :ret :void :args
  ((a0 :jint) (a1 :jint) (a2 :jint) (a3 :jboolean) (a4 :jint) (a5 :jobject))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glVertexAttribPointer")
      (dex-const-string "iiiiip")
      (let
        ((%array-1 (dex-new-array "[J" 5)))
        (dex-aput-wide %array-1 0 (dex-int-to-long a0))
        (dex-aput-wide %array-1 1 (dex-int-to-long a1))
        (dex-aput-wide %array-1 2 (dex-int-to-long a2))
        (dex-aput-wide %array-1 3 (dex-int-to-long (if (dex-if-nez a3) 1 0)))
        (dex-aput-wide %array-1 4 (dex-int-to-long a4))
        %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      (let
        ((%array-2 (dex-new-array "[Ljava/lang/Object;" 1)))
        (dex-aput-object %array-2 0
          (dex-invoke-static "Lsnx/android/opengl/Gles;" "base" "(Ljava/nio/Buffer;)Ljava/lang/Object;" a5))
        %array-2)
      (let
        ((%array-3 (dex-new-array "[I" 1)))
        (dex-aput %array-3 0
          (dex-invoke-static "Lsnx/android/opengl/Gles;" "offset" "(Ljava/nio/Buffer;)I" a5))
        %array-3))))
(defjava "Landroid/opengl/GLES20;" "glViewport" "(IIII)V" :ret :void :args
  ((a0 :jint) (a1 :jint) (a2 :jint) (a3 :jint))
  :access (:public :static)
  (block method
    (dex-invoke-static "Lsnx/android/opengl/Gles;" "call"
      "(Ljava/lang/String;Ljava/lang/String;[J[F[Ljava/lang/Object;[I)J"
      (dex-const-string "glViewport")
      (dex-const-string "iiii")
      (let
        ((%array-1 (dex-new-array "[J" 4)))
        (dex-aput-wide %array-1 0 (dex-int-to-long a0))
        (dex-aput-wide %array-1 1 (dex-int-to-long a1))
        (dex-aput-wide %array-1 2 (dex-int-to-long a2))
        (dex-aput-wide %array-1 3 (dex-int-to-long a3))
        %array-1)
      (dex-sget-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F")
      0
      0)))
(defjava "Landroid/opengl/GLES20;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/opengl/GLES20;" "NO_INTS" "[J"
      (let ((%array-1 (dex-new-array "[J" 0))) %array-1))
    (dex-sput-object "Landroid/opengl/GLES20;" "NO_FLOATS" "[F"
      (let ((%array-2 (dex-new-array "[F" 0))) %array-2))))
(defjava-class "Landroid/opengl/GLSurfaceView;" :super "Landroid/view/SurfaceView;" :interfaces
  ("Landroid/view/SurfaceHolder$Callback2;")
  :access (:public)
  :source "android/opengl/GLSurfaceView.java")
(defjava-field "Landroid/opengl/GLSurfaceView;" "RENDERMODE_WHEN_DIRTY" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/opengl/GLSurfaceView;" "RENDERMODE_CONTINUOUSLY" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/opengl/GLSurfaceView;" "DEBUG_CHECK_GL_ERROR" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/opengl/GLSurfaceView;" "DEBUG_LOG_GL_CALLS" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/opengl/GLSurfaceView;" "EGL_CONTEXT_CLIENT_VERSION" "I" :type :jint :access
  (:private :static :final)
  :value 12440)
(defjava-field "Landroid/opengl/GLSurfaceView;" "EGL_OPENGL_ES2_BIT" "I" :type :jint :access
  (:private :static :final)
  :value 4)
(defjava-field "Landroid/opengl/GLSurfaceView;" "EGL_OPENGL_ES3_BIT_KHR" "I" :type :jint :access
  (:private :static :final)
  :value 64)
(defjava-field "Landroid/opengl/GLSurfaceView;" "lock" "Ljava/lang/Object;" :type :jobject :access
  (:private :final))
(defjava-field "Landroid/opengl/GLSurfaceView;" "events" "Ljava/util/ArrayList;" :type :jobject :access
  (:private :final))
(defjava-field "Landroid/opengl/GLSurfaceView;" "renderer" "Landroid/opengl/GLSurfaceView$Renderer;" :type
  :jobject :access
  (:private))
(defjava-field "Landroid/opengl/GLSurfaceView;" "configChooser"
  "Landroid/opengl/GLSurfaceView$EGLConfigChooser;"
  :type :jobject
  :access (:private))
(defjava-field "Landroid/opengl/GLSurfaceView;" "contextFactory"
  "Landroid/opengl/GLSurfaceView$EGLContextFactory;"
  :type :jobject
  :access (:private))
(defjava-field "Landroid/opengl/GLSurfaceView;" "surfaceFactory"
  "Landroid/opengl/GLSurfaceView$EGLWindowSurfaceFactory;"
  :type :jobject
  :access (:private))
(defjava-field "Landroid/opengl/GLSurfaceView;" "wrapper" "Landroid/opengl/GLSurfaceView$GLWrapper;" :type
  :jobject :access
  (:private))
(defjava-field "Landroid/opengl/GLSurfaceView;" "thread" "Landroid/opengl/GLSurfaceView$GLThread;" :type
  :jobject :access
  (:private))
(defjava-field "Landroid/opengl/GLSurfaceView;" "clientVersion" "I" :type :jint :access (:private))
(defjava-field "Landroid/opengl/GLSurfaceView;" "debugFlags" "I" :type :jint :access (:private))
(defjava-field "Landroid/opengl/GLSurfaceView;" "renderMode" "I" :type :jint :access (:private))
(defjava-field "Landroid/opengl/GLSurfaceView;" "width" "I" :type :jint :access (:private))
(defjava-field "Landroid/opengl/GLSurfaceView;" "height" "I" :type :jint :access (:private))
(defjava-field "Landroid/opengl/GLSurfaceView;" "preserveContext" "Z" :type :jboolean :access (:private))
(defjava-field "Landroid/opengl/GLSurfaceView;" "hasSurface" "Z" :type :jboolean :access (:private))
(defjava-field "Landroid/opengl/GLSurfaceView;" "paused" "Z" :type :jboolean :access (:private))
(defjava-field "Landroid/opengl/GLSurfaceView;" "sizeChanged" "Z" :type :jboolean :access (:private))
(defjava-field "Landroid/opengl/GLSurfaceView;" "renderRequested" "Z" :type :jboolean :access (:private))
(defjava-field "Landroid/opengl/GLSurfaceView;" "exiting" "Z" :type :jboolean :access (:private))
(defjava "Landroid/opengl/GLSurfaceView;" "<init>" "(Landroid/content/Context;)V" :ret :void :args
  ((context :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/view/SurfaceView;" "<init>" "(Landroid/content/Context;)V" context)
    (dex-iput-object this "Landroid/opengl/GLSurfaceView;" "lock" "Ljava/lang/Object;"
      (let
        ((%new-1 (dex-new-instance "Ljava/lang/Object;")))
        (dex-invoke-direct %new-1 "Ljava/lang/Object;" "<init>" "()V")
        %new-1))
    (dex-iput-object this "Landroid/opengl/GLSurfaceView;" "events" "Ljava/util/ArrayList;"
      (let
        ((%new-2 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-2 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-2))
    (dex-iput this "Landroid/opengl/GLSurfaceView;" "renderMode" "I"
      (dex-sget "Landroid/opengl/GLSurfaceView;" "RENDERMODE_CONTINUOUSLY" "I"))
    (dex-iput-boolean this "Landroid/opengl/GLSurfaceView;" "sizeChanged" "Z" 1)
    (dex-iput-boolean this "Landroid/opengl/GLSurfaceView;" "renderRequested" "Z" 1)
    (dex-invoke-interface
      (dex-invoke-virtual this "Landroid/opengl/GLSurfaceView;" "getHolder" "()Landroid/view/SurfaceHolder;")
      "Landroid/view/SurfaceHolder;"
      "addCallback"
      "(Landroid/view/SurfaceHolder$Callback;)V"
      this)))
(defjava "Landroid/opengl/GLSurfaceView;" "<init>" "(Landroid/content/Context;Landroid/util/AttributeSet;)V"
  :ret :void
  :args ((context :jobject) (attrs :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/view/SurfaceView;" "<init>"
      "(Landroid/content/Context;Landroid/util/AttributeSet;)V"
      context
      attrs)
    (dex-iput-object this "Landroid/opengl/GLSurfaceView;" "lock" "Ljava/lang/Object;"
      (let
        ((%new-1 (dex-new-instance "Ljava/lang/Object;")))
        (dex-invoke-direct %new-1 "Ljava/lang/Object;" "<init>" "()V")
        %new-1))
    (dex-iput-object this "Landroid/opengl/GLSurfaceView;" "events" "Ljava/util/ArrayList;"
      (let
        ((%new-2 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-2 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-2))
    (dex-iput this "Landroid/opengl/GLSurfaceView;" "renderMode" "I"
      (dex-sget "Landroid/opengl/GLSurfaceView;" "RENDERMODE_CONTINUOUSLY" "I"))
    (dex-iput-boolean this "Landroid/opengl/GLSurfaceView;" "sizeChanged" "Z" 1)
    (dex-iput-boolean this "Landroid/opengl/GLSurfaceView;" "renderRequested" "Z" 1)
    (dex-invoke-interface
      (dex-invoke-virtual this "Landroid/opengl/GLSurfaceView;" "getHolder" "()Landroid/view/SurfaceHolder;")
      "Landroid/view/SurfaceHolder;"
      "addCallback"
      "(Landroid/view/SurfaceHolder$Callback;)V"
      this)))
(defjava "Landroid/opengl/GLSurfaceView;" "checkRenderThreadState" "()V" :ret :void :args
  ()
  :access (:private)
  (block method
    (when
      (dex-if-nez
        (dex-iget-object this "Landroid/opengl/GLSurfaceView;" "thread"
          "Landroid/opengl/GLSurfaceView$GLThread;"))
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalStateException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalStateException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "setRenderer has already been called for this instance."))
          %new-1)))))
(defjava "Landroid/opengl/GLSurfaceView;" "setGLWrapper" "(Landroid/opengl/GLSurfaceView$GLWrapper;)V" :ret
  :void :args
  ((gl-wrapper :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/opengl/GLSurfaceView;" "wrapper" "Landroid/opengl/GLSurfaceView$GLWrapper;"
      gl-wrapper)))
(defjava "Landroid/opengl/GLSurfaceView;" "setDebugFlags" "(I)V" :ret :void :args
  ((debug-flags :jint))
  :access (:public)
  (block method (dex-iput this "Landroid/opengl/GLSurfaceView;" "debugFlags" "I" debug-flags)))
(defjava "Landroid/opengl/GLSurfaceView;" "getDebugFlags" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/opengl/GLSurfaceView;" "debugFlags" "I"))))
(defjava "Landroid/opengl/GLSurfaceView;" "setPreserveEGLContextOnPause" "(Z)V" :ret :void :args
  ((preserve-on-pause :jboolean))
  :access (:public)
  (block method
    (dex-iput-boolean this "Landroid/opengl/GLSurfaceView;" "preserveContext" "Z" preserve-on-pause)))
(defjava "Landroid/opengl/GLSurfaceView;" "getPreserveEGLContextOnPause" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-boolean this "Landroid/opengl/GLSurfaceView;" "preserveContext" "Z"))))
(defjava "Landroid/opengl/GLSurfaceView;" "setRenderer" "(Landroid/opengl/GLSurfaceView$Renderer;)V" :ret :void
  :args ((renderer :jobject))
  :access (:public)
  (block method
    (dex-invoke-direct this "Landroid/opengl/GLSurfaceView;" "checkRenderThreadState" "()V")
    (when
      (dex-if-eqz
        (dex-iget-object this "Landroid/opengl/GLSurfaceView;" "configChooser"
          "Landroid/opengl/GLSurfaceView$EGLConfigChooser;"))
      (dex-iput-object this "Landroid/opengl/GLSurfaceView;" "configChooser"
        "Landroid/opengl/GLSurfaceView$EGLConfigChooser;"
        (let
          ((%new-1 (dex-new-instance "Landroid/opengl/GLSurfaceView$ComponentSizeChooser;")))
          (dex-invoke-direct %new-1 "Landroid/opengl/GLSurfaceView$ComponentSizeChooser;" "<init>"
            "(Landroid/opengl/GLSurfaceView;IIIIII)V"
            this
            8
            8
            8
            0
            16
            0)
          %new-1)))
    (when
      (dex-if-eqz
        (dex-iget-object this "Landroid/opengl/GLSurfaceView;" "contextFactory"
          "Landroid/opengl/GLSurfaceView$EGLContextFactory;"))
      (dex-iput-object this "Landroid/opengl/GLSurfaceView;" "contextFactory"
        "Landroid/opengl/GLSurfaceView$EGLContextFactory;"
        (let
          ((%new-2 (dex-new-instance "Landroid/opengl/GLSurfaceView$DefaultContextFactory;")))
          (dex-invoke-direct %new-2 "Landroid/opengl/GLSurfaceView$DefaultContextFactory;" "<init>"
            "(Landroid/opengl/GLSurfaceView;)V"
            this)
          %new-2)))
    (when
      (dex-if-eqz
        (dex-iget-object this "Landroid/opengl/GLSurfaceView;" "surfaceFactory"
          "Landroid/opengl/GLSurfaceView$EGLWindowSurfaceFactory;"))
      (dex-iput-object this "Landroid/opengl/GLSurfaceView;" "surfaceFactory"
        "Landroid/opengl/GLSurfaceView$EGLWindowSurfaceFactory;"
        (let
          ((%new-3 (dex-new-instance "Landroid/opengl/GLSurfaceView$DefaultWindowSurfaceFactory;")))
          (dex-invoke-direct %new-3 "Landroid/opengl/GLSurfaceView$DefaultWindowSurfaceFactory;" "<init>" "()V")
          %new-3)))
    (dex-iput-object this "Landroid/opengl/GLSurfaceView;" "renderer" "Landroid/opengl/GLSurfaceView$Renderer;"
      renderer)
    (dex-iput-object this "Landroid/opengl/GLSurfaceView;" "thread" "Landroid/opengl/GLSurfaceView$GLThread;"
      (let
        ((%new-4 (dex-new-instance "Landroid/opengl/GLSurfaceView$GLThread;")))
        (dex-invoke-direct %new-4 "Landroid/opengl/GLSurfaceView$GLThread;" "<init>"
          "(Landroid/opengl/GLSurfaceView;)V"
          this)
        %new-4))
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/opengl/GLSurfaceView;" "thread" "Landroid/opengl/GLSurfaceView$GLThread;")
      "Landroid/opengl/GLSurfaceView$GLThread;"
      "start"
      "()V")))
(defjava "Landroid/opengl/GLSurfaceView;" "setEGLContextFactory"
  "(Landroid/opengl/GLSurfaceView$EGLContextFactory;)V"
  :ret :void
  :args ((factory :jobject))
  :access (:public)
  (block method
    (dex-invoke-direct this "Landroid/opengl/GLSurfaceView;" "checkRenderThreadState" "()V")
    (dex-iput-object this "Landroid/opengl/GLSurfaceView;" "contextFactory"
      "Landroid/opengl/GLSurfaceView$EGLContextFactory;"
      factory)))
(defjava "Landroid/opengl/GLSurfaceView;" "setEGLWindowSurfaceFactory"
  "(Landroid/opengl/GLSurfaceView$EGLWindowSurfaceFactory;)V"
  :ret :void
  :args ((factory :jobject))
  :access (:public)
  (block method
    (dex-invoke-direct this "Landroid/opengl/GLSurfaceView;" "checkRenderThreadState" "()V")
    (dex-iput-object this "Landroid/opengl/GLSurfaceView;" "surfaceFactory"
      "Landroid/opengl/GLSurfaceView$EGLWindowSurfaceFactory;"
      factory)))
(defjava "Landroid/opengl/GLSurfaceView;" "setEGLConfigChooser"
  "(Landroid/opengl/GLSurfaceView$EGLConfigChooser;)V"
  :ret :void
  :args ((config-chooser :jobject))
  :access (:public)
  (block method
    (dex-invoke-direct this "Landroid/opengl/GLSurfaceView;" "checkRenderThreadState" "()V")
    (dex-iput-object this "Landroid/opengl/GLSurfaceView;" "configChooser"
      "Landroid/opengl/GLSurfaceView$EGLConfigChooser;"
      config-chooser)))
(defjava "Landroid/opengl/GLSurfaceView;" "setEGLConfigChooser" "(Z)V" :ret :void :args
  ((need-depth :jboolean))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/opengl/GLSurfaceView;" "setEGLConfigChooser"
      "(Landroid/opengl/GLSurfaceView$EGLConfigChooser;)V"
      (let
        ((%new-1 (dex-new-instance "Landroid/opengl/GLSurfaceView$ComponentSizeChooser;")))
        (dex-invoke-direct %new-1 "Landroid/opengl/GLSurfaceView$ComponentSizeChooser;" "<init>"
          "(Landroid/opengl/GLSurfaceView;IIIIII)V"
          this
          8
          8
          8
          0
          (if (dex-if-nez need-depth) 16 0)
          0)
        %new-1))))
(defjava "Landroid/opengl/GLSurfaceView;" "setEGLConfigChooser" "(IIIIII)V" :ret :void :args
  ((red-size :jint)
    (green-size :jint)
    (blue-size :jint)
    (alpha-size :jint)
    (depth-size :jint)
    (stencil-size :jint))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/opengl/GLSurfaceView;" "setEGLConfigChooser"
      "(Landroid/opengl/GLSurfaceView$EGLConfigChooser;)V"
      (let
        ((%new-1 (dex-new-instance "Landroid/opengl/GLSurfaceView$ComponentSizeChooser;")))
        (dex-invoke-direct %new-1 "Landroid/opengl/GLSurfaceView$ComponentSizeChooser;" "<init>"
          "(Landroid/opengl/GLSurfaceView;IIIIII)V"
          this
          red-size
          green-size
          blue-size
          alpha-size
          depth-size
          stencil-size)
        %new-1))))
(defjava "Landroid/opengl/GLSurfaceView;" "setEGLContextClientVersion" "(I)V" :ret :void :args
  ((version :jint))
  :access (:public)
  (block method
    (dex-invoke-direct this "Landroid/opengl/GLSurfaceView;" "checkRenderThreadState" "()V")
    (dex-iput this "Landroid/opengl/GLSurfaceView;" "clientVersion" "I" version)))
(defjava "Landroid/opengl/GLSurfaceView;" "setRenderMode" "(I)V" :ret :void :args
  ((render-mode :jint))
  :access (:public)
  (block method
    (when
      (and
        (dex-if-ne render-mode (dex-sget "Landroid/opengl/GLSurfaceView;" "RENDERMODE_WHEN_DIRTY" "I"))
        (dex-if-ne render-mode (dex-sget "Landroid/opengl/GLSurfaceView;" "RENDERMODE_CONTINUOUSLY" "I")))
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "renderMode"))
          %new-1)))
    (let
      ((%monitor-2 (dex-iget-object this "Landroid/opengl/GLSurfaceView;" "lock" "Ljava/lang/Object;")))
      (dex-monitor-enter %monitor-2)
      (unwind-protect
        (progn
          (dex-iput this "Landroid/opengl/GLSurfaceView;" "renderMode" "I" render-mode)
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/opengl/GLSurfaceView;" "lock" "Ljava/lang/Object;")
            "Ljava/lang/Object;"
            "notifyAll"
            "()V"))
        (dex-monitor-exit %monitor-2)))))
(defjava "Landroid/opengl/GLSurfaceView;" "getRenderMode" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (let
      ((%monitor-1 (dex-iget-object this "Landroid/opengl/GLSurfaceView;" "lock" "Ljava/lang/Object;")))
      (dex-monitor-enter %monitor-1)
      (unwind-protect
        (return-from method (dex-iget this "Landroid/opengl/GLSurfaceView;" "renderMode" "I"))
        (dex-monitor-exit %monitor-1)))))
(defjava "Landroid/opengl/GLSurfaceView;" "requestRender" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (let
      ((%monitor-1 (dex-iget-object this "Landroid/opengl/GLSurfaceView;" "lock" "Ljava/lang/Object;")))
      (dex-monitor-enter %monitor-1)
      (unwind-protect
        (progn
          (dex-iput-boolean this "Landroid/opengl/GLSurfaceView;" "renderRequested" "Z" 1)
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/opengl/GLSurfaceView;" "lock" "Ljava/lang/Object;")
            "Ljava/lang/Object;"
            "notifyAll"
            "()V"))
        (dex-monitor-exit %monitor-1)))))
(defjava "Landroid/opengl/GLSurfaceView;" "queueEvent" "(Ljava/lang/Runnable;)V" :ret :void :args
  ((r :jobject))
  :access (:public)
  (block method
    (when
      (dex-if-eqz r)
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "r must not be null"))
          %new-1)))
    (let
      ((%monitor-2 (dex-iget-object this "Landroid/opengl/GLSurfaceView;" "lock" "Ljava/lang/Object;")))
      (dex-monitor-enter %monitor-2)
      (unwind-protect
        (progn
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/opengl/GLSurfaceView;" "events" "Ljava/util/ArrayList;")
            "Ljava/util/ArrayList;"
            "add"
            "(Ljava/lang/Object;)Z"
            r)
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/opengl/GLSurfaceView;" "lock" "Ljava/lang/Object;")
            "Ljava/lang/Object;"
            "notifyAll"
            "()V"))
        (dex-monitor-exit %monitor-2)))))
(defjava "Landroid/opengl/GLSurfaceView;" "onPause" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (let
      ((%monitor-1 (dex-iget-object this "Landroid/opengl/GLSurfaceView;" "lock" "Ljava/lang/Object;")))
      (dex-monitor-enter %monitor-1)
      (unwind-protect
        (progn
          (dex-iput-boolean this "Landroid/opengl/GLSurfaceView;" "paused" "Z" 1)
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/opengl/GLSurfaceView;" "lock" "Ljava/lang/Object;")
            "Ljava/lang/Object;"
            "notifyAll"
            "()V"))
        (dex-monitor-exit %monitor-1)))))
(defjava "Landroid/opengl/GLSurfaceView;" "onResume" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (let
      ((%monitor-1 (dex-iget-object this "Landroid/opengl/GLSurfaceView;" "lock" "Ljava/lang/Object;")))
      (dex-monitor-enter %monitor-1)
      (unwind-protect
        (progn
          (dex-iput-boolean this "Landroid/opengl/GLSurfaceView;" "paused" "Z" 0)
          (dex-iput-boolean this "Landroid/opengl/GLSurfaceView;" "renderRequested" "Z" 1)
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/opengl/GLSurfaceView;" "lock" "Ljava/lang/Object;")
            "Ljava/lang/Object;"
            "notifyAll"
            "()V"))
        (dex-monitor-exit %monitor-1)))))
(defjava "Landroid/opengl/GLSurfaceView;" "surfaceCreated" "(Landroid/view/SurfaceHolder;)V" :ret :void :args
  ((holder :jobject))
  :access (:public)
  (block method
    (let
      ((%monitor-1 (dex-iget-object this "Landroid/opengl/GLSurfaceView;" "lock" "Ljava/lang/Object;")))
      (dex-monitor-enter %monitor-1)
      (unwind-protect
        (progn
          (dex-iput-boolean this "Landroid/opengl/GLSurfaceView;" "hasSurface" "Z" 1)
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/opengl/GLSurfaceView;" "lock" "Ljava/lang/Object;")
            "Ljava/lang/Object;"
            "notifyAll"
            "()V"))
        (dex-monitor-exit %monitor-1)))))
(defjava "Landroid/opengl/GLSurfaceView;" "surfaceDestroyed" "(Landroid/view/SurfaceHolder;)V" :ret :void :args
  ((holder :jobject))
  :access (:public)
  (block method
    (let
      ((%monitor-1 (dex-iget-object this "Landroid/opengl/GLSurfaceView;" "lock" "Ljava/lang/Object;")))
      (dex-monitor-enter %monitor-1)
      (unwind-protect
        (progn
          (dex-iput-boolean this "Landroid/opengl/GLSurfaceView;" "hasSurface" "Z" 0)
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/opengl/GLSurfaceView;" "lock" "Ljava/lang/Object;")
            "Ljava/lang/Object;"
            "notifyAll"
            "()V"))
        (dex-monitor-exit %monitor-1)))))
(defjava "Landroid/opengl/GLSurfaceView;" "surfaceChanged" "(Landroid/view/SurfaceHolder;III)V" :ret :void
  :args ((holder :jobject) (format :jint) (w :jint) (h :jint))
  :access (:public)
  (block method
    (let
      ((%monitor-1 (dex-iget-object this "Landroid/opengl/GLSurfaceView;" "lock" "Ljava/lang/Object;")))
      (dex-monitor-enter %monitor-1)
      (unwind-protect
        (progn
          (dex-iput this "Landroid/opengl/GLSurfaceView;" "width" "I" w)
          (dex-iput this "Landroid/opengl/GLSurfaceView;" "height" "I" h)
          (dex-iput-boolean this "Landroid/opengl/GLSurfaceView;" "sizeChanged" "Z" 1)
          (dex-iput-boolean this "Landroid/opengl/GLSurfaceView;" "renderRequested" "Z" 1)
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/opengl/GLSurfaceView;" "lock" "Ljava/lang/Object;")
            "Ljava/lang/Object;"
            "notifyAll"
            "()V"))
        (dex-monitor-exit %monitor-1)))))
(defjava "Landroid/opengl/GLSurfaceView;" "surfaceRedrawNeeded" "(Landroid/view/SurfaceHolder;)V" :ret :void
  :args ((holder :jobject))
  :access (:public)
  (block method (dex-invoke-virtual this "Landroid/opengl/GLSurfaceView;" "requestRender" "()V")))
(defjava "Landroid/opengl/GLSurfaceView;" "onDetachedFromWindow" "()V" :ret :void :args
  ()
  :access (:protected)
  (block method (dex-invoke-super this "Landroid/view/SurfaceView;" "onDetachedFromWindow" "()V")))
(defjava-class "Landroid/opengl/GLSurfaceView$Renderer;" :super "Ljava/lang/Object;" :access
  (:public :static :abstract :interface)
  :source "android/opengl/GLSurfaceView.java"
  :outer "Landroid/opengl/GLSurfaceView;")
(defjava "Landroid/opengl/GLSurfaceView$Renderer;" "onSurfaceCreated"
  "(Ljavax/microedition/khronos/opengles/GL10;Ljavax/microedition/khronos/egl/EGLConfig;)V"
  :ret :void
  :args ((gl :jobject) (config :jobject))
  :access (:public :abstract))
(defjava "Landroid/opengl/GLSurfaceView$Renderer;" "onSurfaceChanged"
  "(Ljavax/microedition/khronos/opengles/GL10;II)V"
  :ret :void
  :args ((gl :jobject) (width :jint) (height :jint))
  :access (:public :abstract))
(defjava "Landroid/opengl/GLSurfaceView$Renderer;" "onDrawFrame"
  "(Ljavax/microedition/khronos/opengles/GL10;)V"
  :ret :void
  :args ((gl :jobject))
  :access (:public :abstract))
(defjava-class "Landroid/opengl/GLSurfaceView$EGLConfigChooser;" :super "Ljava/lang/Object;" :access
  (:public :static :abstract :interface)
  :source "android/opengl/GLSurfaceView.java"
  :outer "Landroid/opengl/GLSurfaceView;")
(defjava "Landroid/opengl/GLSurfaceView$EGLConfigChooser;" "chooseConfig"
  "(Ljavax/microedition/khronos/egl/EGL10;Ljavax/microedition/khronos/egl/EGLDisplay;)Ljavax/microedition/khronos/egl/EGLConfig;"
  :ret :jobject
  :args ((egl :jobject) (display :jobject))
  :access (:public :abstract))
(defjava-class "Landroid/opengl/GLSurfaceView$EGLContextFactory;" :super "Ljava/lang/Object;" :access
  (:public :static :abstract :interface)
  :source "android/opengl/GLSurfaceView.java"
  :outer "Landroid/opengl/GLSurfaceView;")
(defjava "Landroid/opengl/GLSurfaceView$EGLContextFactory;" "createContext"
  "(Ljavax/microedition/khronos/egl/EGL10;Ljavax/microedition/khronos/egl/EGLDisplay;Ljavax/microedition/khronos/egl/EGLConfig;)Ljavax/microedition/khronos/egl/EGLContext;"
  :ret :jobject
  :args ((egl :jobject) (display :jobject) (egl-config :jobject))
  :access (:public :abstract))
(defjava "Landroid/opengl/GLSurfaceView$EGLContextFactory;" "destroyContext"
  "(Ljavax/microedition/khronos/egl/EGL10;Ljavax/microedition/khronos/egl/EGLDisplay;Ljavax/microedition/khronos/egl/EGLContext;)V"
  :ret :void
  :args ((egl :jobject) (display :jobject) (context :jobject))
  :access (:public :abstract))
(defjava-class "Landroid/opengl/GLSurfaceView$EGLWindowSurfaceFactory;" :super "Ljava/lang/Object;" :access
  (:public :static :abstract :interface)
  :source "android/opengl/GLSurfaceView.java"
  :outer "Landroid/opengl/GLSurfaceView;")
(defjava "Landroid/opengl/GLSurfaceView$EGLWindowSurfaceFactory;" "createWindowSurface"
  "(Ljavax/microedition/khronos/egl/EGL10;Ljavax/microedition/khronos/egl/EGLDisplay;Ljavax/microedition/khronos/egl/EGLConfig;Ljava/lang/Object;)Ljavax/microedition/khronos/egl/EGLSurface;"
  :ret :jobject
  :args ((egl :jobject) (display :jobject) (config :jobject) (native-window :jobject))
  :access (:public :abstract))
(defjava "Landroid/opengl/GLSurfaceView$EGLWindowSurfaceFactory;" "destroySurface"
  "(Ljavax/microedition/khronos/egl/EGL10;Ljavax/microedition/khronos/egl/EGLDisplay;Ljavax/microedition/khronos/egl/EGLSurface;)V"
  :ret :void
  :args ((egl :jobject) (display :jobject) (surface :jobject))
  :access (:public :abstract))
(defjava-class "Landroid/opengl/GLSurfaceView$GLWrapper;" :super "Ljava/lang/Object;" :access
  (:public :static :abstract :interface)
  :source "android/opengl/GLSurfaceView.java"
  :outer "Landroid/opengl/GLSurfaceView;")
(defjava "Landroid/opengl/GLSurfaceView$GLWrapper;" "wrap"
  "(Ljavax/microedition/khronos/opengles/GL;)Ljavax/microedition/khronos/opengles/GL;"
  :ret :jobject
  :args ((gl :jobject))
  :access (:public :abstract))
(defjava-class "Landroid/opengl/GLSurfaceView$ComponentSizeChooser;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/opengl/GLSurfaceView$EGLConfigChooser;")
  :access (:private)
  :source "android/opengl/GLSurfaceView.java"
  :outer "Landroid/opengl/GLSurfaceView;")
(defjava-field "Landroid/opengl/GLSurfaceView$ComponentSizeChooser;" "this$0" "Landroid/opengl/GLSurfaceView;"
  :type :jobject
  :access (:final :synthetic))
(defjava-field "Landroid/opengl/GLSurfaceView$ComponentSizeChooser;" "red" "I" :type :jint :access
  (:private :final))
(defjava-field "Landroid/opengl/GLSurfaceView$ComponentSizeChooser;" "green" "I" :type :jint :access
  (:private :final))
(defjava-field "Landroid/opengl/GLSurfaceView$ComponentSizeChooser;" "blue" "I" :type :jint :access
  (:private :final))
(defjava-field "Landroid/opengl/GLSurfaceView$ComponentSizeChooser;" "alpha" "I" :type :jint :access
  (:private :final))
(defjava-field "Landroid/opengl/GLSurfaceView$ComponentSizeChooser;" "depth" "I" :type :jint :access
  (:private :final))
(defjava-field "Landroid/opengl/GLSurfaceView$ComponentSizeChooser;" "stencil" "I" :type :jint :access
  (:private :final))
(defjava "Landroid/opengl/GLSurfaceView$ComponentSizeChooser;" "<init>"
  "(Landroid/opengl/GLSurfaceView;IIIIII)V"
  :ret :void
  :args ((%outer :jobject) (red :jint) (green :jint) (blue :jint) (alpha :jint) (depth :jint) (stencil :jint))
  :access (:constructor)
  (block method
    (dex-iput-object this "Landroid/opengl/GLSurfaceView$ComponentSizeChooser;" "this$0"
      "Landroid/opengl/GLSurfaceView;"
      %outer)
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput this "Landroid/opengl/GLSurfaceView$ComponentSizeChooser;" "red" "I" red)
    (dex-iput this "Landroid/opengl/GLSurfaceView$ComponentSizeChooser;" "green" "I" green)
    (dex-iput this "Landroid/opengl/GLSurfaceView$ComponentSizeChooser;" "blue" "I" blue)
    (dex-iput this "Landroid/opengl/GLSurfaceView$ComponentSizeChooser;" "alpha" "I" alpha)
    (dex-iput this "Landroid/opengl/GLSurfaceView$ComponentSizeChooser;" "depth" "I" depth)
    (dex-iput this "Landroid/opengl/GLSurfaceView$ComponentSizeChooser;" "stencil" "I" stencil)))
(defjava "Landroid/opengl/GLSurfaceView$ComponentSizeChooser;" "chooseConfig"
  "(Ljavax/microedition/khronos/egl/EGL10;Ljavax/microedition/khronos/egl/EGLDisplay;)Ljavax/microedition/khronos/egl/EGLConfig;"
  :ret :jobject
  :args ((egl :jobject) (display :jobject))
  :access (:public)
  (block method
    (let
      ((spec (let ((%array-1 (dex-new-array "[I" 15))) (dex-aput %array-1 0 (dex-sget "Ljavax/microedition/khronos/egl/EGL10;" "EGL_RED_SIZE" "I")) (dex-aput %array-1 1 (dex-iget this "Landroid/opengl/GLSurfaceView$ComponentSizeChooser;" "red" "I")) (dex-aput %array-1 2 (dex-sget "Ljavax/microedition/khronos/egl/EGL10;" "EGL_GREEN_SIZE" "I")) (dex-aput %array-1 3 (dex-iget this "Landroid/opengl/GLSurfaceView$ComponentSizeChooser;" "green" "I")) (dex-aput %array-1 4 (dex-sget "Ljavax/microedition/khronos/egl/EGL10;" "EGL_BLUE_SIZE" "I")) (dex-aput %array-1 5 (dex-iget this "Landroid/opengl/GLSurfaceView$ComponentSizeChooser;" "blue" "I")) (dex-aput %array-1 6 (dex-sget "Ljavax/microedition/khronos/egl/EGL10;" "EGL_ALPHA_SIZE" "I")) (dex-aput %array-1 7 (dex-iget this "Landroid/opengl/GLSurfaceView$ComponentSizeChooser;" "alpha" "I")) (dex-aput %array-1 8 (dex-sget "Ljavax/microedition/khronos/egl/EGL10;" "EGL_DEPTH_SIZE" "I")) (dex-aput %array-1 9 (dex-iget this "Landroid/opengl/GLSurfaceView$ComponentSizeChooser;" "depth" "I")) (dex-aput %array-1 10 (dex-sget "Ljavax/microedition/khronos/egl/EGL10;" "EGL_STENCIL_SIZE" "I")) (dex-aput %array-1 11 (dex-iget this "Landroid/opengl/GLSurfaceView$ComponentSizeChooser;" "stencil" "I")) (dex-aput %array-1 12 (dex-sget "Ljavax/microedition/khronos/egl/EGL10;" "EGL_RENDERABLE_TYPE" "I")) (dex-aput %array-1 13 (if (dex-if-ge (dex-iget (dex-iget-object this "Landroid/opengl/GLSurfaceView$ComponentSizeChooser;" "this$0" "Landroid/opengl/GLSurfaceView;") "Landroid/opengl/GLSurfaceView;" "clientVersion" "I") 3) (dex-sget "Landroid/opengl/GLSurfaceView;" "EGL_OPENGL_ES3_BIT_KHR" "I") (if (dex-if-eq (dex-iget (dex-iget-object this "Landroid/opengl/GLSurfaceView$ComponentSizeChooser;" "this$0" "Landroid/opengl/GLSurfaceView;") "Landroid/opengl/GLSurfaceView;" "clientVersion" "I") 2) (dex-sget "Landroid/opengl/GLSurfaceView;" "EGL_OPENGL_ES2_BIT" "I") 1))) (dex-aput %array-1 14 (dex-sget "Ljavax/microedition/khronos/egl/EGL10;" "EGL_NONE" "I")) %array-1)))
      (let
        ((count (dex-new-array "[I" 1)))
        (when
          (or
            (not
              (dex-if-nez
                (dex-invoke-interface egl "Ljavax/microedition/khronos/egl/EGL10;" "eglChooseConfig"
                  "(Ljavax/microedition/khronos/egl/EGLDisplay;[I[Ljavax/microedition/khronos/egl/EGLConfig;I[I)Z"
                  display
                  spec
                  0
                  0
                  count)))
            (dex-if-lez (dex-aget count 0)))
          (dex-throw
            (let
              ((%new-2 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
              (dex-invoke-direct %new-2 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
                (dex-const-string "No configs match configSpec"))
              %new-2)))
        (let
          ((configs (dex-new-array "[Ljavax/microedition/khronos/egl/EGLConfig;" (dex-aget count 0))))
          (dex-invoke-interface egl "Ljavax/microedition/khronos/egl/EGL10;" "eglChooseConfig"
            "(Ljavax/microedition/khronos/egl/EGLDisplay;[I[Ljavax/microedition/khronos/egl/EGLConfig;I[I)Z"
            display
            spec
            configs
            (dex-array-length configs)
            count)
          (let
            ((%array-5 configs) (%i-6 0) (config 0))
            (block break-3
              (loop
                (unless (dex-if-lt %i-6 (dex-array-length %array-5)) (return-from break-3))
                (setq config (dex-aget-object %array-5 %i-6))
                (block continue-4
                  (progn
                    (when
                      (or
                        (dex-if-lt
                          (dex-invoke-direct this "Landroid/opengl/GLSurfaceView$ComponentSizeChooser;"
                            "attribute"
                            "(Ljavax/microedition/khronos/egl/EGL10;Ljavax/microedition/khronos/egl/EGLDisplay;Ljavax/microedition/khronos/egl/EGLConfig;I)I"
                            egl
                            display
                            config
                            (dex-sget "Ljavax/microedition/khronos/egl/EGL10;" "EGL_DEPTH_SIZE" "I"))
                          (dex-iget this "Landroid/opengl/GLSurfaceView$ComponentSizeChooser;" "depth" "I"))
                        (dex-if-lt
                          (dex-invoke-direct this "Landroid/opengl/GLSurfaceView$ComponentSizeChooser;"
                            "attribute"
                            "(Ljavax/microedition/khronos/egl/EGL10;Ljavax/microedition/khronos/egl/EGLDisplay;Ljavax/microedition/khronos/egl/EGLConfig;I)I"
                            egl
                            display
                            config
                            (dex-sget "Ljavax/microedition/khronos/egl/EGL10;" "EGL_STENCIL_SIZE" "I"))
                          (dex-iget this "Landroid/opengl/GLSurfaceView$ComponentSizeChooser;" "stencil" "I")))
                      (return-from continue-4))
                    (when
                      (and
                        (and
                          (and
                            (dex-if-eq
                              (dex-invoke-direct this "Landroid/opengl/GLSurfaceView$ComponentSizeChooser;"
                                "attribute"
                                "(Ljavax/microedition/khronos/egl/EGL10;Ljavax/microedition/khronos/egl/EGLDisplay;Ljavax/microedition/khronos/egl/EGLConfig;I)I"
                                egl
                                display
                                config
                                (dex-sget "Ljavax/microedition/khronos/egl/EGL10;" "EGL_RED_SIZE" "I"))
                              (dex-iget this "Landroid/opengl/GLSurfaceView$ComponentSizeChooser;" "red" "I"))
                            (dex-if-eq
                              (dex-invoke-direct this "Landroid/opengl/GLSurfaceView$ComponentSizeChooser;"
                                "attribute"
                                "(Ljavax/microedition/khronos/egl/EGL10;Ljavax/microedition/khronos/egl/EGLDisplay;Ljavax/microedition/khronos/egl/EGLConfig;I)I"
                                egl
                                display
                                config
                                (dex-sget "Ljavax/microedition/khronos/egl/EGL10;" "EGL_GREEN_SIZE" "I"))
                              (dex-iget this "Landroid/opengl/GLSurfaceView$ComponentSizeChooser;" "green" "I")))
                          (dex-if-eq
                            (dex-invoke-direct this "Landroid/opengl/GLSurfaceView$ComponentSizeChooser;"
                              "attribute"
                              "(Ljavax/microedition/khronos/egl/EGL10;Ljavax/microedition/khronos/egl/EGLDisplay;Ljavax/microedition/khronos/egl/EGLConfig;I)I"
                              egl
                              display
                              config
                              (dex-sget "Ljavax/microedition/khronos/egl/EGL10;" "EGL_BLUE_SIZE" "I"))
                            (dex-iget this "Landroid/opengl/GLSurfaceView$ComponentSizeChooser;" "blue" "I")))
                        (dex-if-eq
                          (dex-invoke-direct this "Landroid/opengl/GLSurfaceView$ComponentSizeChooser;"
                            "attribute"
                            "(Ljavax/microedition/khronos/egl/EGL10;Ljavax/microedition/khronos/egl/EGLDisplay;Ljavax/microedition/khronos/egl/EGLConfig;I)I"
                            egl
                            display
                            config
                            (dex-sget "Ljavax/microedition/khronos/egl/EGL10;" "EGL_ALPHA_SIZE" "I"))
                          (dex-iget this "Landroid/opengl/GLSurfaceView$ComponentSizeChooser;" "alpha" "I")))
                      (return-from method config))))
                (setq %i-6 (dex-add-int %i-6 1)))))
          (return-from method (dex-aget-object configs 0)))))))
(defjava "Landroid/opengl/GLSurfaceView$ComponentSizeChooser;" "attribute"
  "(Ljavax/microedition/khronos/egl/EGL10;Ljavax/microedition/khronos/egl/EGLDisplay;Ljavax/microedition/khronos/egl/EGLConfig;I)I"
  :ret :jint
  :args ((egl :jobject) (display :jobject) (config :jobject) (name :jint))
  :access (:private)
  (block method
    (let
      ((value (dex-new-array "[I" 1)))
      (return-from method
        (if
          (dex-if-nez
            (dex-invoke-interface egl "Ljavax/microedition/khronos/egl/EGL10;" "eglGetConfigAttrib"
              "(Ljavax/microedition/khronos/egl/EGLDisplay;Ljavax/microedition/khronos/egl/EGLConfig;I[I)Z"
              display
              config
              name
              value))
          (dex-aget value 0)
          0)))))
(defjava-class "Landroid/opengl/GLSurfaceView$DefaultContextFactory;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/opengl/GLSurfaceView$EGLContextFactory;")
  :access (:private)
  :source "android/opengl/GLSurfaceView.java"
  :outer "Landroid/opengl/GLSurfaceView;")
(defjava-field "Landroid/opengl/GLSurfaceView$DefaultContextFactory;" "this$0" "Landroid/opengl/GLSurfaceView;"
  :type :jobject
  :access (:final :synthetic))
(defjava "Landroid/opengl/GLSurfaceView$DefaultContextFactory;" "<init>" "(Landroid/opengl/GLSurfaceView;)V"
  :ret :void
  :args ((%outer :jobject))
  :access (:private :constructor)
  (block method
    (dex-iput-object this "Landroid/opengl/GLSurfaceView$DefaultContextFactory;" "this$0"
      "Landroid/opengl/GLSurfaceView;"
      %outer)
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/opengl/GLSurfaceView$DefaultContextFactory;" "createContext"
  "(Ljavax/microedition/khronos/egl/EGL10;Ljavax/microedition/khronos/egl/EGLDisplay;Ljavax/microedition/khronos/egl/EGLConfig;)Ljavax/microedition/khronos/egl/EGLContext;"
  :ret :jobject
  :args ((egl :jobject) (display :jobject) (config :jobject))
  :access (:public)
  (block method
    (let
      ((attributes (if (dex-if-nez (dex-iget (dex-iget-object this "Landroid/opengl/GLSurfaceView$DefaultContextFactory;" "this$0" "Landroid/opengl/GLSurfaceView;") "Landroid/opengl/GLSurfaceView;" "clientVersion" "I")) (let ((%array-1 (dex-new-array "[I" 3))) (dex-aput %array-1 0 (dex-sget "Landroid/opengl/GLSurfaceView;" "EGL_CONTEXT_CLIENT_VERSION" "I")) (dex-aput %array-1 1 (dex-iget (dex-iget-object this "Landroid/opengl/GLSurfaceView$DefaultContextFactory;" "this$0" "Landroid/opengl/GLSurfaceView;") "Landroid/opengl/GLSurfaceView;" "clientVersion" "I")) (dex-aput %array-1 2 (dex-sget "Ljavax/microedition/khronos/egl/EGL10;" "EGL_NONE" "I")) %array-1) 0)))
      (return-from method
        (dex-invoke-interface egl "Ljavax/microedition/khronos/egl/EGL10;" "eglCreateContext"
          "(Ljavax/microedition/khronos/egl/EGLDisplay;Ljavax/microedition/khronos/egl/EGLConfig;Ljavax/microedition/khronos/egl/EGLContext;[I)Ljavax/microedition/khronos/egl/EGLContext;"
          display
          config
          (dex-sget-object "Ljavax/microedition/khronos/egl/EGL10;" "EGL_NO_CONTEXT"
            "Ljavax/microedition/khronos/egl/EGLContext;")
          attributes)))))
(defjava "Landroid/opengl/GLSurfaceView$DefaultContextFactory;" "destroyContext"
  "(Ljavax/microedition/khronos/egl/EGL10;Ljavax/microedition/khronos/egl/EGLDisplay;Ljavax/microedition/khronos/egl/EGLContext;)V"
  :ret :void
  :args ((egl :jobject) (display :jobject) (context :jobject))
  :access (:public)
  (block method
    (dex-invoke-interface egl "Ljavax/microedition/khronos/egl/EGL10;" "eglDestroyContext"
      "(Ljavax/microedition/khronos/egl/EGLDisplay;Ljavax/microedition/khronos/egl/EGLContext;)Z"
      display
      context)))
(defjava-class "Landroid/opengl/GLSurfaceView$DefaultWindowSurfaceFactory;" :super "Ljava/lang/Object;"
  :interfaces ("Landroid/opengl/GLSurfaceView$EGLWindowSurfaceFactory;")
  :access (:private :static)
  :source "android/opengl/GLSurfaceView.java"
  :outer "Landroid/opengl/GLSurfaceView;")
(defjava "Landroid/opengl/GLSurfaceView$DefaultWindowSurfaceFactory;" "<init>" "()V" :ret :void :args
  ()
  :access (:private :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/opengl/GLSurfaceView$DefaultWindowSurfaceFactory;" "createWindowSurface"
  "(Ljavax/microedition/khronos/egl/EGL10;Ljavax/microedition/khronos/egl/EGLDisplay;Ljavax/microedition/khronos/egl/EGLConfig;Ljava/lang/Object;)Ljavax/microedition/khronos/egl/EGLSurface;"
  :ret :jobject
  :args ((egl :jobject) (display :jobject) (config :jobject) (native-window :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-interface egl "Ljavax/microedition/khronos/egl/EGL10;" "eglCreateWindowSurface"
        "(Ljavax/microedition/khronos/egl/EGLDisplay;Ljavax/microedition/khronos/egl/EGLConfig;Ljava/lang/Object;[I)Ljavax/microedition/khronos/egl/EGLSurface;"
        display
        config
        native-window
        0))))
(defjava "Landroid/opengl/GLSurfaceView$DefaultWindowSurfaceFactory;" "destroySurface"
  "(Ljavax/microedition/khronos/egl/EGL10;Ljavax/microedition/khronos/egl/EGLDisplay;Ljavax/microedition/khronos/egl/EGLSurface;)V"
  :ret :void
  :args ((egl :jobject) (display :jobject) (surface :jobject))
  :access (:public)
  (block method
    (dex-invoke-interface egl "Ljavax/microedition/khronos/egl/EGL10;" "eglDestroySurface"
      "(Ljavax/microedition/khronos/egl/EGLDisplay;Ljavax/microedition/khronos/egl/EGLSurface;)Z"
      display
      surface)))
(defjava-class "Landroid/opengl/GLSurfaceView$GLThread;" :super "Ljava/lang/Thread;" :access
  (:private)
  :source "android/opengl/GLSurfaceView.java"
  :outer "Landroid/opengl/GLSurfaceView;")
(defjava-field "Landroid/opengl/GLSurfaceView$GLThread;" "this$0" "Landroid/opengl/GLSurfaceView;" :type
  :jobject :access
  (:final :synthetic))
(defjava-field "Landroid/opengl/GLSurfaceView$GLThread;" "egl" "Ljavax/microedition/khronos/egl/EGL10;" :type
  :jobject :access
  (:private))
(defjava-field "Landroid/opengl/GLSurfaceView$GLThread;" "display"
  "Ljavax/microedition/khronos/egl/EGLDisplay;"
  :type :jobject
  :access (:private))
(defjava-field "Landroid/opengl/GLSurfaceView$GLThread;" "config" "Ljavax/microedition/khronos/egl/EGLConfig;"
  :type :jobject
  :access (:private))
(defjava-field "Landroid/opengl/GLSurfaceView$GLThread;" "context"
  "Ljavax/microedition/khronos/egl/EGLContext;"
  :type :jobject
  :access (:private))
(defjava-field "Landroid/opengl/GLSurfaceView$GLThread;" "surface"
  "Ljavax/microedition/khronos/egl/EGLSurface;"
  :type :jobject
  :access (:private))
(defjava-field "Landroid/opengl/GLSurfaceView$GLThread;" "gl" "Ljavax/microedition/khronos/opengles/GL10;"
  :type :jobject
  :access (:private))
(defjava "Landroid/opengl/GLSurfaceView$GLThread;" "<init>" "(Landroid/opengl/GLSurfaceView;)V" :ret :void
  :args ((%outer :jobject))
  :access (:constructor)
  (block method
    (dex-iput-object this "Landroid/opengl/GLSurfaceView$GLThread;" "this$0" "Landroid/opengl/GLSurfaceView;"
      %outer)
    (dex-invoke-direct this "Ljava/lang/Thread;" "<init>" "(Ljava/lang/String;)V"
      (dex-const-string "GLThread"))))
(defjava "Landroid/opengl/GLSurfaceView$GLThread;" "run" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (dex-try
      (dex-invoke-direct this "Landroid/opengl/GLSurfaceView$GLThread;" "loop" "()V")
      (:catch ("Ljava/lang/InterruptedException;") e)
      (:finally
        (dex-invoke-direct this "Landroid/opengl/GLSurfaceView$GLThread;" "releaseSurface" "()V")
        (dex-invoke-direct this "Landroid/opengl/GLSurfaceView$GLThread;" "releaseContext" "()V")))))
(defjava "Landroid/opengl/GLSurfaceView$GLThread;" "releaseSurface" "()V" :ret :void :args
  ()
  :access (:private)
  (block method
    (when
      (dex-if-nez
        (dex-iget-object this "Landroid/opengl/GLSurfaceView$GLThread;" "surface"
          "Ljavax/microedition/khronos/egl/EGLSurface;"))
      (progn
        (dex-invoke-interface
          (dex-iget-object this "Landroid/opengl/GLSurfaceView$GLThread;" "egl"
            "Ljavax/microedition/khronos/egl/EGL10;")
          "Ljavax/microedition/khronos/egl/EGL10;"
          "eglMakeCurrent"
          "(Ljavax/microedition/khronos/egl/EGLDisplay;Ljavax/microedition/khronos/egl/EGLSurface;Ljavax/microedition/khronos/egl/EGLSurface;Ljavax/microedition/khronos/egl/EGLContext;)Z"
          (dex-iget-object this "Landroid/opengl/GLSurfaceView$GLThread;" "display"
            "Ljavax/microedition/khronos/egl/EGLDisplay;")
          (dex-sget-object "Ljavax/microedition/khronos/egl/EGL10;" "EGL_NO_SURFACE"
            "Ljavax/microedition/khronos/egl/EGLSurface;")
          (dex-sget-object "Ljavax/microedition/khronos/egl/EGL10;" "EGL_NO_SURFACE"
            "Ljavax/microedition/khronos/egl/EGLSurface;")
          (dex-sget-object "Ljavax/microedition/khronos/egl/EGL10;" "EGL_NO_CONTEXT"
            "Ljavax/microedition/khronos/egl/EGLContext;"))
        (dex-invoke-interface
          (dex-iget-object
            (dex-iget-object this "Landroid/opengl/GLSurfaceView$GLThread;" "this$0"
              "Landroid/opengl/GLSurfaceView;")
            "Landroid/opengl/GLSurfaceView;"
            "surfaceFactory"
            "Landroid/opengl/GLSurfaceView$EGLWindowSurfaceFactory;")
          "Landroid/opengl/GLSurfaceView$EGLWindowSurfaceFactory;"
          "destroySurface"
          "(Ljavax/microedition/khronos/egl/EGL10;Ljavax/microedition/khronos/egl/EGLDisplay;Ljavax/microedition/khronos/egl/EGLSurface;)V"
          (dex-iget-object this "Landroid/opengl/GLSurfaceView$GLThread;" "egl"
            "Ljavax/microedition/khronos/egl/EGL10;")
          (dex-iget-object this "Landroid/opengl/GLSurfaceView$GLThread;" "display"
            "Ljavax/microedition/khronos/egl/EGLDisplay;")
          (dex-iget-object this "Landroid/opengl/GLSurfaceView$GLThread;" "surface"
            "Ljavax/microedition/khronos/egl/EGLSurface;"))
        (dex-iput-object this "Landroid/opengl/GLSurfaceView$GLThread;" "surface"
          "Ljavax/microedition/khronos/egl/EGLSurface;"
          0)))))
(defjava "Landroid/opengl/GLSurfaceView$GLThread;" "releaseContext" "()V" :ret :void :args
  ()
  :access (:private)
  (block method
    (when
      (dex-if-nez
        (dex-iget-object this "Landroid/opengl/GLSurfaceView$GLThread;" "context"
          "Ljavax/microedition/khronos/egl/EGLContext;"))
      (progn
        (dex-invoke-interface
          (dex-iget-object
            (dex-iget-object this "Landroid/opengl/GLSurfaceView$GLThread;" "this$0"
              "Landroid/opengl/GLSurfaceView;")
            "Landroid/opengl/GLSurfaceView;"
            "contextFactory"
            "Landroid/opengl/GLSurfaceView$EGLContextFactory;")
          "Landroid/opengl/GLSurfaceView$EGLContextFactory;"
          "destroyContext"
          "(Ljavax/microedition/khronos/egl/EGL10;Ljavax/microedition/khronos/egl/EGLDisplay;Ljavax/microedition/khronos/egl/EGLContext;)V"
          (dex-iget-object this "Landroid/opengl/GLSurfaceView$GLThread;" "egl"
            "Ljavax/microedition/khronos/egl/EGL10;")
          (dex-iget-object this "Landroid/opengl/GLSurfaceView$GLThread;" "display"
            "Ljavax/microedition/khronos/egl/EGLDisplay;")
          (dex-iget-object this "Landroid/opengl/GLSurfaceView$GLThread;" "context"
            "Ljavax/microedition/khronos/egl/EGLContext;"))
        (dex-iput-object this "Landroid/opengl/GLSurfaceView$GLThread;" "context"
          "Ljavax/microedition/khronos/egl/EGLContext;"
          0)))))
(defjava "Landroid/opengl/GLSurfaceView$GLThread;" "loop" "()V" :ret :void :args
  ()
  :access (:private)
  (let
    ((gl10 0))
    (block method
      (let
        ((created-context 0))
        (block break-1
          (loop
            (unless t (return-from break-1))
            (block continue-2
              (let
                ((event 0))
                (let
                  ((draw 0))
                  (let
                    ((changed 0))
                    (let
                      ((w 0))
                      (let
                        ((h 0))
                        (let
                          ((%monitor-3 (dex-iget-object (dex-iget-object this "Landroid/opengl/GLSurfaceView$GLThread;" "this$0" "Landroid/opengl/GLSurfaceView;") "Landroid/opengl/GLSurfaceView;" "lock" "Ljava/lang/Object;")))
                          (dex-monitor-enter %monitor-3)
                          (unwind-protect
                            (progn
                              (block break-4
                                (loop
                                  (unless t (return-from break-4))
                                  (block continue-5
                                    (progn
                                      (when
                                        (dex-if-nez
                                          (dex-iget-boolean
                                            (dex-iget-object this "Landroid/opengl/GLSurfaceView$GLThread;"
                                              "this$0"
                                              "Landroid/opengl/GLSurfaceView;")
                                            "Landroid/opengl/GLSurfaceView;"
                                            "exiting"
                                            "Z"))
                                        (return-from method))
                                      (when
                                        (not
                                          (dex-if-nez
                                            (dex-invoke-virtual
                                              (dex-iget-object
                                                (dex-iget-object this "Landroid/opengl/GLSurfaceView$GLThread;"
                                                  "this$0"
                                                  "Landroid/opengl/GLSurfaceView;")
                                                "Landroid/opengl/GLSurfaceView;"
                                                "events"
                                                "Ljava/util/ArrayList;")
                                              "Ljava/util/ArrayList;"
                                              "isEmpty"
                                              "()Z")))
                                        (progn
                                          (setq event
                                            (dex-check-cast "Ljava/lang/Runnable;"
                                              (dex-invoke-virtual
                                                (dex-iget-object
                                                  (dex-iget-object this
                                                    "Landroid/opengl/GLSurfaceView$GLThread;"
                                                    "this$0"
                                                    "Landroid/opengl/GLSurfaceView;")
                                                  "Landroid/opengl/GLSurfaceView;"
                                                  "events"
                                                  "Ljava/util/ArrayList;")
                                                "Ljava/util/ArrayList;"
                                                "remove"
                                                "(I)Ljava/lang/Object;"
                                                0)))
                                          (return-from break-4)))
                                      (let
                                        ((ready (b2i (and (and (and (dex-if-nez (dex-iget-boolean (dex-iget-object this "Landroid/opengl/GLSurfaceView$GLThread;" "this$0" "Landroid/opengl/GLSurfaceView;") "Landroid/opengl/GLSurfaceView;" "hasSurface" "Z")) (not (dex-if-nez (dex-iget-boolean (dex-iget-object this "Landroid/opengl/GLSurfaceView$GLThread;" "this$0" "Landroid/opengl/GLSurfaceView;") "Landroid/opengl/GLSurfaceView;" "paused" "Z")))) (dex-if-gtz (dex-iget (dex-iget-object this "Landroid/opengl/GLSurfaceView$GLThread;" "this$0" "Landroid/opengl/GLSurfaceView;") "Landroid/opengl/GLSurfaceView;" "width" "I"))) (dex-if-gtz (dex-iget (dex-iget-object this "Landroid/opengl/GLSurfaceView$GLThread;" "this$0" "Landroid/opengl/GLSurfaceView;") "Landroid/opengl/GLSurfaceView;" "height" "I"))))))
                                        (when
                                          (and
                                            (not (dex-if-nez ready))
                                            (dex-if-nez
                                              (dex-iget-object this "Landroid/opengl/GLSurfaceView$GLThread;"
                                                "surface"
                                                "Ljavax/microedition/khronos/egl/EGLSurface;")))
                                          (dex-invoke-direct this "Landroid/opengl/GLSurfaceView$GLThread;"
                                            "releaseSurface"
                                            "()V"))
                                        (when
                                          (and
                                            (and
                                              (dex-if-nez
                                                (dex-iget-boolean
                                                  (dex-iget-object this
                                                    "Landroid/opengl/GLSurfaceView$GLThread;"
                                                    "this$0"
                                                    "Landroid/opengl/GLSurfaceView;")
                                                  "Landroid/opengl/GLSurfaceView;"
                                                  "paused"
                                                  "Z"))
                                              (not
                                                (dex-if-nez
                                                  (dex-iget-boolean
                                                    (dex-iget-object this
                                                      "Landroid/opengl/GLSurfaceView$GLThread;"
                                                      "this$0"
                                                      "Landroid/opengl/GLSurfaceView;")
                                                    "Landroid/opengl/GLSurfaceView;"
                                                    "preserveContext"
                                                    "Z"))))
                                            (dex-if-nez
                                              (dex-iget-object this "Landroid/opengl/GLSurfaceView$GLThread;"
                                                "context"
                                                "Ljavax/microedition/khronos/egl/EGLContext;")))
                                          (progn
                                            (dex-invoke-direct this "Landroid/opengl/GLSurfaceView$GLThread;"
                                              "releaseContext"
                                              "()V")
                                            (setq created-context 0)))
                                        (when
                                          (and
                                            (dex-if-nez ready)
                                            (or
                                              (or
                                                (dex-if-eq
                                                  (dex-iget
                                                    (dex-iget-object this
                                                      "Landroid/opengl/GLSurfaceView$GLThread;"
                                                      "this$0"
                                                      "Landroid/opengl/GLSurfaceView;")
                                                    "Landroid/opengl/GLSurfaceView;"
                                                    "renderMode"
                                                    "I")
                                                  (dex-sget "Landroid/opengl/GLSurfaceView;"
                                                    "RENDERMODE_CONTINUOUSLY"
                                                    "I"))
                                                (dex-if-nez
                                                  (dex-iget-boolean
                                                    (dex-iget-object this
                                                      "Landroid/opengl/GLSurfaceView$GLThread;"
                                                      "this$0"
                                                      "Landroid/opengl/GLSurfaceView;")
                                                    "Landroid/opengl/GLSurfaceView;"
                                                    "renderRequested"
                                                    "Z")))
                                              (dex-if-nez
                                                (dex-iget-boolean
                                                  (dex-iget-object this
                                                    "Landroid/opengl/GLSurfaceView$GLThread;"
                                                    "this$0"
                                                    "Landroid/opengl/GLSurfaceView;")
                                                  "Landroid/opengl/GLSurfaceView;"
                                                  "sizeChanged"
                                                  "Z"))))
                                          (progn
                                            (setq draw 1)
                                            (setq changed
                                              (dex-iget-boolean
                                                (dex-iget-object this "Landroid/opengl/GLSurfaceView$GLThread;"
                                                  "this$0"
                                                  "Landroid/opengl/GLSurfaceView;")
                                                "Landroid/opengl/GLSurfaceView;"
                                                "sizeChanged"
                                                "Z"))
                                            (let*
                                              ((%object-6 (dex-iget-object this "Landroid/opengl/GLSurfaceView$GLThread;" "this$0" "Landroid/opengl/GLSurfaceView;")))
                                              (dex-iput-boolean %object-6 "Landroid/opengl/GLSurfaceView;"
                                                "sizeChanged"
                                                "Z"
                                                0))
                                            (let*
                                              ((%object-7 (dex-iget-object this "Landroid/opengl/GLSurfaceView$GLThread;" "this$0" "Landroid/opengl/GLSurfaceView;")))
                                              (dex-iput-boolean %object-7 "Landroid/opengl/GLSurfaceView;"
                                                "renderRequested"
                                                "Z"
                                                0))
                                            (return-from break-4)))
                                        (dex-invoke-virtual
                                          (dex-iget-object
                                            (dex-iget-object this "Landroid/opengl/GLSurfaceView$GLThread;"
                                              "this$0"
                                              "Landroid/opengl/GLSurfaceView;")
                                            "Landroid/opengl/GLSurfaceView;"
                                            "lock"
                                            "Ljava/lang/Object;")
                                          "Ljava/lang/Object;"
                                          "wait"
                                          "()V"))))))
                              (setq w
                                (dex-iget
                                  (dex-iget-object this "Landroid/opengl/GLSurfaceView$GLThread;" "this$0"
                                    "Landroid/opengl/GLSurfaceView;")
                                  "Landroid/opengl/GLSurfaceView;"
                                  "width"
                                  "I"))
                              (setq h
                                (dex-iget
                                  (dex-iget-object this "Landroid/opengl/GLSurfaceView$GLThread;" "this$0"
                                    "Landroid/opengl/GLSurfaceView;")
                                  "Landroid/opengl/GLSurfaceView;"
                                  "height"
                                  "I")))
                            (dex-monitor-exit %monitor-3)))
                        (when
                          (dex-if-nez event)
                          (progn
                            (dex-invoke-interface event "Ljava/lang/Runnable;" "run" "()V")
                            (return-from continue-2)))
                        (when
                          (dex-if-eqz
                            (dex-iget-object this "Landroid/opengl/GLSurfaceView$GLThread;" "egl"
                              "Ljavax/microedition/khronos/egl/EGL10;"))
                          (progn
                            (dex-iput-object this "Landroid/opengl/GLSurfaceView$GLThread;" "egl"
                              "Ljavax/microedition/khronos/egl/EGL10;"
                              (dex-check-cast "Ljavax/microedition/khronos/egl/EGL10;"
                                (dex-invoke-static "Ljavax/microedition/khronos/egl/EGLContext;" "getEGL"
                                  "()Ljavax/microedition/khronos/egl/EGL;")))
                            (dex-iput-object this "Landroid/opengl/GLSurfaceView$GLThread;" "display"
                              "Ljavax/microedition/khronos/egl/EGLDisplay;"
                              (dex-invoke-interface
                                (dex-iget-object this "Landroid/opengl/GLSurfaceView$GLThread;" "egl"
                                  "Ljavax/microedition/khronos/egl/EGL10;")
                                "Ljavax/microedition/khronos/egl/EGL10;"
                                "eglGetDisplay"
                                "(Ljava/lang/Object;)Ljavax/microedition/khronos/egl/EGLDisplay;"
                                (dex-sget-object "Ljavax/microedition/khronos/egl/EGL10;" "EGL_DEFAULT_DISPLAY"
                                  "Ljava/lang/Object;")))
                            (when
                              (not
                                (dex-if-nez
                                  (dex-invoke-interface
                                    (dex-iget-object this "Landroid/opengl/GLSurfaceView$GLThread;" "egl"
                                      "Ljavax/microedition/khronos/egl/EGL10;")
                                    "Ljavax/microedition/khronos/egl/EGL10;"
                                    "eglInitialize"
                                    "(Ljavax/microedition/khronos/egl/EGLDisplay;[I)Z"
                                    (dex-iget-object this "Landroid/opengl/GLSurfaceView$GLThread;" "display"
                                      "Ljavax/microedition/khronos/egl/EGLDisplay;")
                                    (dex-new-array "[I" 2))))
                              (dex-throw
                                (let
                                  ((%new-8 (dex-new-instance "Ljava/lang/RuntimeException;")))
                                  (dex-invoke-direct %new-8 "Ljava/lang/RuntimeException;" "<init>"
                                    "(Ljava/lang/String;)V"
                                    (dex-const-string "eglInitialize failed"))
                                  %new-8)))
                            (dex-iput-object this "Landroid/opengl/GLSurfaceView$GLThread;" "config"
                              "Ljavax/microedition/khronos/egl/EGLConfig;"
                              (dex-invoke-interface
                                (dex-iget-object
                                  (dex-iget-object this "Landroid/opengl/GLSurfaceView$GLThread;" "this$0"
                                    "Landroid/opengl/GLSurfaceView;")
                                  "Landroid/opengl/GLSurfaceView;"
                                  "configChooser"
                                  "Landroid/opengl/GLSurfaceView$EGLConfigChooser;")
                                "Landroid/opengl/GLSurfaceView$EGLConfigChooser;"
                                "chooseConfig"
                                "(Ljavax/microedition/khronos/egl/EGL10;Ljavax/microedition/khronos/egl/EGLDisplay;)Ljavax/microedition/khronos/egl/EGLConfig;"
                                (dex-iget-object this "Landroid/opengl/GLSurfaceView$GLThread;" "egl"
                                  "Ljavax/microedition/khronos/egl/EGL10;")
                                (dex-iget-object this "Landroid/opengl/GLSurfaceView$GLThread;" "display"
                                  "Ljavax/microedition/khronos/egl/EGLDisplay;")))))
                        (when
                          (dex-if-eqz
                            (dex-iget-object this "Landroid/opengl/GLSurfaceView$GLThread;" "context"
                              "Ljavax/microedition/khronos/egl/EGLContext;"))
                          (progn
                            (dex-iput-object this "Landroid/opengl/GLSurfaceView$GLThread;" "context"
                              "Ljavax/microedition/khronos/egl/EGLContext;"
                              (dex-invoke-interface
                                (dex-iget-object
                                  (dex-iget-object this "Landroid/opengl/GLSurfaceView$GLThread;" "this$0"
                                    "Landroid/opengl/GLSurfaceView;")
                                  "Landroid/opengl/GLSurfaceView;"
                                  "contextFactory"
                                  "Landroid/opengl/GLSurfaceView$EGLContextFactory;")
                                "Landroid/opengl/GLSurfaceView$EGLContextFactory;"
                                "createContext"
                                "(Ljavax/microedition/khronos/egl/EGL10;Ljavax/microedition/khronos/egl/EGLDisplay;Ljavax/microedition/khronos/egl/EGLConfig;)Ljavax/microedition/khronos/egl/EGLContext;"
                                (dex-iget-object this "Landroid/opengl/GLSurfaceView$GLThread;" "egl"
                                  "Ljavax/microedition/khronos/egl/EGL10;")
                                (dex-iget-object this "Landroid/opengl/GLSurfaceView$GLThread;" "display"
                                  "Ljavax/microedition/khronos/egl/EGLDisplay;")
                                (dex-iget-object this "Landroid/opengl/GLSurfaceView$GLThread;" "config"
                                  "Ljavax/microedition/khronos/egl/EGLConfig;")))
                            (when
                              (dex-if-eqz
                                (dex-iget-object this "Landroid/opengl/GLSurfaceView$GLThread;" "context"
                                  "Ljavax/microedition/khronos/egl/EGLContext;"))
                              (dex-throw
                                (let
                                  ((%new-10 (dex-new-instance "Ljava/lang/RuntimeException;")))
                                  (dex-invoke-direct %new-10 "Ljava/lang/RuntimeException;" "<init>"
                                    "(Ljava/lang/String;)V"
                                    (let
                                      ((%builder-9 (dex-new-instance "Ljava/lang/StringBuilder;")))
                                      (dex-invoke-direct %builder-9 "Ljava/lang/StringBuilder;" "<init>" "()V")
                                      (dex-invoke-virtual %builder-9 "Ljava/lang/StringBuilder;" "append"
                                        "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                                        (dex-const-string "createContext failed: "))
                                      (dex-invoke-virtual %builder-9 "Ljava/lang/StringBuilder;" "append"
                                        "(I)Ljava/lang/StringBuilder;"
                                        (dex-invoke-interface
                                          (dex-iget-object this "Landroid/opengl/GLSurfaceView$GLThread;" "egl"
                                            "Ljavax/microedition/khronos/egl/EGL10;")
                                          "Ljavax/microedition/khronos/egl/EGL10;"
                                          "eglGetError"
                                          "()I"))
                                      (dex-invoke-virtual %builder-9 "Ljava/lang/StringBuilder;" "toString"
                                        "()Ljava/lang/String;")))
                                  %new-10)))
                            (let
                              ((g (dex-invoke-virtual (dex-iget-object this "Landroid/opengl/GLSurfaceView$GLThread;" "context" "Ljavax/microedition/khronos/egl/EGLContext;") "Ljavax/microedition/khronos/egl/EGLContext;" "getGL" "()Ljavax/microedition/khronos/opengles/GL;")))
                              (when
                                (dex-if-nez
                                  (dex-iget-object
                                    (dex-iget-object this "Landroid/opengl/GLSurfaceView$GLThread;" "this$0"
                                      "Landroid/opengl/GLSurfaceView;")
                                    "Landroid/opengl/GLSurfaceView;"
                                    "wrapper"
                                    "Landroid/opengl/GLSurfaceView$GLWrapper;"))
                                (setq g
                                  (dex-invoke-interface
                                    (dex-iget-object
                                      (dex-iget-object this "Landroid/opengl/GLSurfaceView$GLThread;" "this$0"
                                        "Landroid/opengl/GLSurfaceView;")
                                      "Landroid/opengl/GLSurfaceView;"
                                      "wrapper"
                                      "Landroid/opengl/GLSurfaceView$GLWrapper;")
                                    "Landroid/opengl/GLSurfaceView$GLWrapper;"
                                    "wrap"
                                    "(Ljavax/microedition/khronos/opengles/GL;)Ljavax/microedition/khronos/opengles/GL;"
                                    g)))
                              (dex-iput-object this "Landroid/opengl/GLSurfaceView$GLThread;" "gl"
                                "Ljavax/microedition/khronos/opengles/GL10;"
                                (if
                                  (let
                                    ((%object-11 g))
                                    (and
                                      (dex-if-nez
                                        (dex-instance-of %object-11
                                          "Ljavax/microedition/khronos/opengles/GL10;"))
                                      (progn
                                        (setq gl10
                                          (dex-check-cast "Ljavax/microedition/khronos/opengles/GL10;"
                                            %object-11))
                                        t)))
                                  gl10
                                  0))
                              (setq created-context 1))))
                        (when
                          (dex-if-eqz
                            (dex-iget-object this "Landroid/opengl/GLSurfaceView$GLThread;" "surface"
                              "Ljavax/microedition/khronos/egl/EGLSurface;"))
                          (progn
                            (dex-iput-object this "Landroid/opengl/GLSurfaceView$GLThread;" "surface"
                              "Ljavax/microedition/khronos/egl/EGLSurface;"
                              (dex-invoke-interface
                                (dex-iget-object
                                  (dex-iget-object this "Landroid/opengl/GLSurfaceView$GLThread;" "this$0"
                                    "Landroid/opengl/GLSurfaceView;")
                                  "Landroid/opengl/GLSurfaceView;"
                                  "surfaceFactory"
                                  "Landroid/opengl/GLSurfaceView$EGLWindowSurfaceFactory;")
                                "Landroid/opengl/GLSurfaceView$EGLWindowSurfaceFactory;"
                                "createWindowSurface"
                                "(Ljavax/microedition/khronos/egl/EGL10;Ljavax/microedition/khronos/egl/EGLDisplay;Ljavax/microedition/khronos/egl/EGLConfig;Ljava/lang/Object;)Ljavax/microedition/khronos/egl/EGLSurface;"
                                (dex-iget-object this "Landroid/opengl/GLSurfaceView$GLThread;" "egl"
                                  "Ljavax/microedition/khronos/egl/EGL10;")
                                (dex-iget-object this "Landroid/opengl/GLSurfaceView$GLThread;" "display"
                                  "Ljavax/microedition/khronos/egl/EGLDisplay;")
                                (dex-iget-object this "Landroid/opengl/GLSurfaceView$GLThread;" "config"
                                  "Ljavax/microedition/khronos/egl/EGLConfig;")
                                (dex-invoke-virtual
                                  (dex-iget-object this "Landroid/opengl/GLSurfaceView$GLThread;" "this$0"
                                    "Landroid/opengl/GLSurfaceView;")
                                  "Landroid/opengl/GLSurfaceView;"
                                  "getHolder"
                                  "()Landroid/view/SurfaceHolder;")))
                            (when
                              (dex-if-eqz
                                (dex-iget-object this "Landroid/opengl/GLSurfaceView$GLThread;" "surface"
                                  "Ljavax/microedition/khronos/egl/EGLSurface;"))
                              (dex-throw
                                (let
                                  ((%new-13 (dex-new-instance "Ljava/lang/RuntimeException;")))
                                  (dex-invoke-direct %new-13 "Ljava/lang/RuntimeException;" "<init>"
                                    "(Ljava/lang/String;)V"
                                    (let
                                      ((%builder-12 (dex-new-instance "Ljava/lang/StringBuilder;")))
                                      (dex-invoke-direct %builder-12 "Ljava/lang/StringBuilder;" "<init>" "()V")
                                      (dex-invoke-virtual %builder-12 "Ljava/lang/StringBuilder;" "append"
                                        "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                                        (dex-const-string "createWindowSurface failed: "))
                                      (dex-invoke-virtual %builder-12 "Ljava/lang/StringBuilder;" "append"
                                        "(I)Ljava/lang/StringBuilder;"
                                        (dex-invoke-interface
                                          (dex-iget-object this "Landroid/opengl/GLSurfaceView$GLThread;" "egl"
                                            "Ljavax/microedition/khronos/egl/EGL10;")
                                          "Ljavax/microedition/khronos/egl/EGL10;"
                                          "eglGetError"
                                          "()I"))
                                      (dex-invoke-virtual %builder-12 "Ljava/lang/StringBuilder;" "toString"
                                        "()Ljava/lang/String;")))
                                  %new-13)))
                            (setq changed 1)))
                        (when
                          (not
                            (dex-if-nez
                              (dex-invoke-interface
                                (dex-iget-object this "Landroid/opengl/GLSurfaceView$GLThread;" "egl"
                                  "Ljavax/microedition/khronos/egl/EGL10;")
                                "Ljavax/microedition/khronos/egl/EGL10;"
                                "eglMakeCurrent"
                                "(Ljavax/microedition/khronos/egl/EGLDisplay;Ljavax/microedition/khronos/egl/EGLSurface;Ljavax/microedition/khronos/egl/EGLSurface;Ljavax/microedition/khronos/egl/EGLContext;)Z"
                                (dex-iget-object this "Landroid/opengl/GLSurfaceView$GLThread;" "display"
                                  "Ljavax/microedition/khronos/egl/EGLDisplay;")
                                (dex-iget-object this "Landroid/opengl/GLSurfaceView$GLThread;" "surface"
                                  "Ljavax/microedition/khronos/egl/EGLSurface;")
                                (dex-iget-object this "Landroid/opengl/GLSurfaceView$GLThread;" "surface"
                                  "Ljavax/microedition/khronos/egl/EGLSurface;")
                                (dex-iget-object this "Landroid/opengl/GLSurfaceView$GLThread;" "context"
                                  "Ljavax/microedition/khronos/egl/EGLContext;"))))
                          (dex-throw
                            (let
                              ((%new-15 (dex-new-instance "Ljava/lang/RuntimeException;")))
                              (dex-invoke-direct %new-15 "Ljava/lang/RuntimeException;" "<init>"
                                "(Ljava/lang/String;)V"
                                (let
                                  ((%builder-14 (dex-new-instance "Ljava/lang/StringBuilder;")))
                                  (dex-invoke-direct %builder-14 "Ljava/lang/StringBuilder;" "<init>" "()V")
                                  (dex-invoke-virtual %builder-14 "Ljava/lang/StringBuilder;" "append"
                                    "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                                    (dex-const-string "eglMakeCurrent failed: "))
                                  (dex-invoke-virtual %builder-14 "Ljava/lang/StringBuilder;" "append"
                                    "(I)Ljava/lang/StringBuilder;"
                                    (dex-invoke-interface
                                      (dex-iget-object this "Landroid/opengl/GLSurfaceView$GLThread;" "egl"
                                        "Ljavax/microedition/khronos/egl/EGL10;")
                                      "Ljavax/microedition/khronos/egl/EGL10;"
                                      "eglGetError"
                                      "()I"))
                                  (dex-invoke-virtual %builder-14 "Ljava/lang/StringBuilder;" "toString"
                                    "()Ljava/lang/String;")))
                              %new-15)))
                        (when
                          (dex-if-nez created-context)
                          (progn
                            (dex-invoke-interface
                              (dex-iget-object
                                (dex-iget-object this "Landroid/opengl/GLSurfaceView$GLThread;" "this$0"
                                  "Landroid/opengl/GLSurfaceView;")
                                "Landroid/opengl/GLSurfaceView;"
                                "renderer"
                                "Landroid/opengl/GLSurfaceView$Renderer;")
                              "Landroid/opengl/GLSurfaceView$Renderer;"
                              "onSurfaceCreated"
                              "(Ljavax/microedition/khronos/opengles/GL10;Ljavax/microedition/khronos/egl/EGLConfig;)V"
                              (dex-iget-object this "Landroid/opengl/GLSurfaceView$GLThread;" "gl"
                                "Ljavax/microedition/khronos/opengles/GL10;")
                              (dex-iget-object this "Landroid/opengl/GLSurfaceView$GLThread;" "config"
                                "Ljavax/microedition/khronos/egl/EGLConfig;"))
                            (setq created-context 0)
                            (setq changed 1)))
                        (when
                          (dex-if-nez changed)
                          (dex-invoke-interface
                            (dex-iget-object
                              (dex-iget-object this "Landroid/opengl/GLSurfaceView$GLThread;" "this$0"
                                "Landroid/opengl/GLSurfaceView;")
                              "Landroid/opengl/GLSurfaceView;"
                              "renderer"
                              "Landroid/opengl/GLSurfaceView$Renderer;")
                            "Landroid/opengl/GLSurfaceView$Renderer;"
                            "onSurfaceChanged"
                            "(Ljavax/microedition/khronos/opengles/GL10;II)V"
                            (dex-iget-object this "Landroid/opengl/GLSurfaceView$GLThread;" "gl"
                              "Ljavax/microedition/khronos/opengles/GL10;")
                            w
                            h))
                        (when
                          (dex-if-nez draw)
                          (progn
                            (dex-invoke-interface
                              (dex-iget-object
                                (dex-iget-object this "Landroid/opengl/GLSurfaceView$GLThread;" "this$0"
                                  "Landroid/opengl/GLSurfaceView;")
                                "Landroid/opengl/GLSurfaceView;"
                                "renderer"
                                "Landroid/opengl/GLSurfaceView$Renderer;")
                              "Landroid/opengl/GLSurfaceView$Renderer;"
                              "onDrawFrame"
                              "(Ljavax/microedition/khronos/opengles/GL10;)V"
                              (dex-iget-object this "Landroid/opengl/GLSurfaceView$GLThread;" "gl"
                                "Ljavax/microedition/khronos/opengles/GL10;"))
                            (dex-invoke-interface
                              (dex-iget-object this "Landroid/opengl/GLSurfaceView$GLThread;" "egl"
                                "Ljavax/microedition/khronos/egl/EGL10;")
                              "Ljavax/microedition/khronos/egl/EGL10;"
                              "eglSwapBuffers"
                              "(Ljavax/microedition/khronos/egl/EGLDisplay;Ljavax/microedition/khronos/egl/EGLSurface;)Z"
                              (dex-iget-object this "Landroid/opengl/GLSurfaceView$GLThread;" "display"
                                "Ljavax/microedition/khronos/egl/EGLDisplay;")
                              (dex-iget-object this "Landroid/opengl/GLSurfaceView$GLThread;" "surface"
                                "Ljavax/microedition/khronos/egl/EGLSurface;"))))))))))))))))
