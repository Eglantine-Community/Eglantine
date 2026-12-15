;;;; javax.lisp - Java classes of javax, their methods' bodies in DEX constructs (tools/dexpar/jsrc.java).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; From ScarletNX's src/android/framework, commit 0f2475458 [SCARLETNX-ANDROID] [DEXFMT] [DEX039].
;;;; The forms are tools/dexpar's; dex-* names the Dalvik instruction each operation is. An initial
;;;; import: nothing reads these forms yet; the test android_java_read reads them as Lisp.

(in-package :os.android)

(defjava-class "Ljavax/microedition/khronos/egl/EGL;" :super "Ljava/lang/Object;" :access
  (:public :abstract :interface)
  :source "javax/microedition/khronos/egl/EGL.java")
(defjava-class "Ljavax/microedition/khronos/egl/EGL10;" :super "Ljava/lang/Object;" :interfaces
  ("Ljavax/microedition/khronos/egl/EGL;")
  :access (:public :abstract :interface)
  :source "javax/microedition/khronos/egl/EGL10.java")
(defjava-field "Ljavax/microedition/khronos/egl/EGL10;" "EGL_DEFAULT_DISPLAY" "Ljava/lang/Object;" :type
  :jobject :access
  (:public :static :final))
(defjava-field "Ljavax/microedition/khronos/egl/EGL10;" "EGL_NO_CONTEXT"
  "Ljavax/microedition/khronos/egl/EGLContext;"
  :type :jobject
  :access (:public :static :final))
(defjava-field "Ljavax/microedition/khronos/egl/EGL10;" "EGL_NO_DISPLAY"
  "Ljavax/microedition/khronos/egl/EGLDisplay;"
  :type :jobject
  :access (:public :static :final))
(defjava-field "Ljavax/microedition/khronos/egl/EGL10;" "EGL_NO_SURFACE"
  "Ljavax/microedition/khronos/egl/EGLSurface;"
  :type :jobject
  :access (:public :static :final))
(defjava-field "Ljavax/microedition/khronos/egl/EGL10;" "EGL_SUCCESS" "I" :type :jint :access
  (:public :static :final)
  :value 12288)
(defjava-field "Ljavax/microedition/khronos/egl/EGL10;" "EGL_NOT_INITIALIZED" "I" :type :jint :access
  (:public :static :final)
  :value 12289)
(defjava-field "Ljavax/microedition/khronos/egl/EGL10;" "EGL_BAD_ACCESS" "I" :type :jint :access
  (:public :static :final)
  :value 12290)
(defjava-field "Ljavax/microedition/khronos/egl/EGL10;" "EGL_BAD_ALLOC" "I" :type :jint :access
  (:public :static :final)
  :value 12291)
(defjava-field "Ljavax/microedition/khronos/egl/EGL10;" "EGL_BAD_ATTRIBUTE" "I" :type :jint :access
  (:public :static :final)
  :value 12292)
(defjava-field "Ljavax/microedition/khronos/egl/EGL10;" "EGL_BAD_CONFIG" "I" :type :jint :access
  (:public :static :final)
  :value 12293)
(defjava-field "Ljavax/microedition/khronos/egl/EGL10;" "EGL_BAD_CONTEXT" "I" :type :jint :access
  (:public :static :final)
  :value 12294)
(defjava-field "Ljavax/microedition/khronos/egl/EGL10;" "EGL_BAD_CURRENT_SURFACE" "I" :type :jint :access
  (:public :static :final)
  :value 12295)
(defjava-field "Ljavax/microedition/khronos/egl/EGL10;" "EGL_BAD_DISPLAY" "I" :type :jint :access
  (:public :static :final)
  :value 12296)
(defjava-field "Ljavax/microedition/khronos/egl/EGL10;" "EGL_BAD_MATCH" "I" :type :jint :access
  (:public :static :final)
  :value 12297)
(defjava-field "Ljavax/microedition/khronos/egl/EGL10;" "EGL_BAD_NATIVE_PIXMAP" "I" :type :jint :access
  (:public :static :final)
  :value 12298)
(defjava-field "Ljavax/microedition/khronos/egl/EGL10;" "EGL_BAD_NATIVE_WINDOW" "I" :type :jint :access
  (:public :static :final)
  :value 12299)
(defjava-field "Ljavax/microedition/khronos/egl/EGL10;" "EGL_BAD_PARAMETER" "I" :type :jint :access
  (:public :static :final)
  :value 12300)
(defjava-field "Ljavax/microedition/khronos/egl/EGL10;" "EGL_BAD_SURFACE" "I" :type :jint :access
  (:public :static :final)
  :value 12301)
(defjava-field "Ljavax/microedition/khronos/egl/EGL10;" "EGL_BUFFER_SIZE" "I" :type :jint :access
  (:public :static :final)
  :value 12320)
(defjava-field "Ljavax/microedition/khronos/egl/EGL10;" "EGL_ALPHA_SIZE" "I" :type :jint :access
  (:public :static :final)
  :value 12321)
(defjava-field "Ljavax/microedition/khronos/egl/EGL10;" "EGL_BLUE_SIZE" "I" :type :jint :access
  (:public :static :final)
  :value 12322)
(defjava-field "Ljavax/microedition/khronos/egl/EGL10;" "EGL_GREEN_SIZE" "I" :type :jint :access
  (:public :static :final)
  :value 12323)
(defjava-field "Ljavax/microedition/khronos/egl/EGL10;" "EGL_RED_SIZE" "I" :type :jint :access
  (:public :static :final)
  :value 12324)
(defjava-field "Ljavax/microedition/khronos/egl/EGL10;" "EGL_DEPTH_SIZE" "I" :type :jint :access
  (:public :static :final)
  :value 12325)
(defjava-field "Ljavax/microedition/khronos/egl/EGL10;" "EGL_STENCIL_SIZE" "I" :type :jint :access
  (:public :static :final)
  :value 12326)
(defjava-field "Ljavax/microedition/khronos/egl/EGL10;" "EGL_CONFIG_CAVEAT" "I" :type :jint :access
  (:public :static :final)
  :value 12327)
(defjava-field "Ljavax/microedition/khronos/egl/EGL10;" "EGL_CONFIG_ID" "I" :type :jint :access
  (:public :static :final)
  :value 12328)
(defjava-field "Ljavax/microedition/khronos/egl/EGL10;" "EGL_LEVEL" "I" :type :jint :access
  (:public :static :final)
  :value 12329)
(defjava-field "Ljavax/microedition/khronos/egl/EGL10;" "EGL_MAX_PBUFFER_HEIGHT" "I" :type :jint :access
  (:public :static :final)
  :value 12330)
(defjava-field "Ljavax/microedition/khronos/egl/EGL10;" "EGL_MAX_PBUFFER_PIXELS" "I" :type :jint :access
  (:public :static :final)
  :value 12331)
(defjava-field "Ljavax/microedition/khronos/egl/EGL10;" "EGL_MAX_PBUFFER_WIDTH" "I" :type :jint :access
  (:public :static :final)
  :value 12332)
(defjava-field "Ljavax/microedition/khronos/egl/EGL10;" "EGL_NATIVE_RENDERABLE" "I" :type :jint :access
  (:public :static :final)
  :value 12333)
(defjava-field "Ljavax/microedition/khronos/egl/EGL10;" "EGL_NATIVE_VISUAL_ID" "I" :type :jint :access
  (:public :static :final)
  :value 12334)
(defjava-field "Ljavax/microedition/khronos/egl/EGL10;" "EGL_NATIVE_VISUAL_TYPE" "I" :type :jint :access
  (:public :static :final)
  :value 12335)
(defjava-field "Ljavax/microedition/khronos/egl/EGL10;" "EGL_SAMPLES" "I" :type :jint :access
  (:public :static :final)
  :value 12337)
(defjava-field "Ljavax/microedition/khronos/egl/EGL10;" "EGL_SAMPLE_BUFFERS" "I" :type :jint :access
  (:public :static :final)
  :value 12338)
(defjava-field "Ljavax/microedition/khronos/egl/EGL10;" "EGL_SURFACE_TYPE" "I" :type :jint :access
  (:public :static :final)
  :value 12339)
(defjava-field "Ljavax/microedition/khronos/egl/EGL10;" "EGL_TRANSPARENT_TYPE" "I" :type :jint :access
  (:public :static :final)
  :value 12340)
(defjava-field "Ljavax/microedition/khronos/egl/EGL10;" "EGL_TRANSPARENT_BLUE_VALUE" "I" :type :jint :access
  (:public :static :final)
  :value 12341)
(defjava-field "Ljavax/microedition/khronos/egl/EGL10;" "EGL_TRANSPARENT_GREEN_VALUE" "I" :type :jint :access
  (:public :static :final)
  :value 12342)
(defjava-field "Ljavax/microedition/khronos/egl/EGL10;" "EGL_TRANSPARENT_RED_VALUE" "I" :type :jint :access
  (:public :static :final)
  :value 12343)
(defjava-field "Ljavax/microedition/khronos/egl/EGL10;" "EGL_NONE" "I" :type :jint :access
  (:public :static :final)
  :value 12344)
(defjava-field "Ljavax/microedition/khronos/egl/EGL10;" "EGL_LUMINANCE_SIZE" "I" :type :jint :access
  (:public :static :final)
  :value 12349)
(defjava-field "Ljavax/microedition/khronos/egl/EGL10;" "EGL_ALPHA_MASK_SIZE" "I" :type :jint :access
  (:public :static :final)
  :value 12350)
(defjava-field "Ljavax/microedition/khronos/egl/EGL10;" "EGL_COLOR_BUFFER_TYPE" "I" :type :jint :access
  (:public :static :final)
  :value 12351)
(defjava-field "Ljavax/microedition/khronos/egl/EGL10;" "EGL_RENDERABLE_TYPE" "I" :type :jint :access
  (:public :static :final)
  :value 12352)
(defjava-field "Ljavax/microedition/khronos/egl/EGL10;" "EGL_SLOW_CONFIG" "I" :type :jint :access
  (:public :static :final)
  :value 12368)
(defjava-field "Ljavax/microedition/khronos/egl/EGL10;" "EGL_NON_CONFORMANT_CONFIG" "I" :type :jint :access
  (:public :static :final)
  :value 12369)
(defjava-field "Ljavax/microedition/khronos/egl/EGL10;" "EGL_TRANSPARENT_RGB" "I" :type :jint :access
  (:public :static :final)
  :value 12370)
(defjava-field "Ljavax/microedition/khronos/egl/EGL10;" "EGL_RGB_BUFFER" "I" :type :jint :access
  (:public :static :final)
  :value 12430)
(defjava-field "Ljavax/microedition/khronos/egl/EGL10;" "EGL_LUMINANCE_BUFFER" "I" :type :jint :access
  (:public :static :final)
  :value 12431)
(defjava-field "Ljavax/microedition/khronos/egl/EGL10;" "EGL_VENDOR" "I" :type :jint :access
  (:public :static :final)
  :value 12371)
(defjava-field "Ljavax/microedition/khronos/egl/EGL10;" "EGL_VERSION" "I" :type :jint :access
  (:public :static :final)
  :value 12372)
(defjava-field "Ljavax/microedition/khronos/egl/EGL10;" "EGL_EXTENSIONS" "I" :type :jint :access
  (:public :static :final)
  :value 12373)
(defjava-field "Ljavax/microedition/khronos/egl/EGL10;" "EGL_HEIGHT" "I" :type :jint :access
  (:public :static :final)
  :value 12374)
(defjava-field "Ljavax/microedition/khronos/egl/EGL10;" "EGL_WIDTH" "I" :type :jint :access
  (:public :static :final)
  :value 12375)
(defjava-field "Ljavax/microedition/khronos/egl/EGL10;" "EGL_LARGEST_PBUFFER" "I" :type :jint :access
  (:public :static :final)
  :value 12376)
(defjava-field "Ljavax/microedition/khronos/egl/EGL10;" "EGL_RENDER_BUFFER" "I" :type :jint :access
  (:public :static :final)
  :value 12422)
(defjava-field "Ljavax/microedition/khronos/egl/EGL10;" "EGL_COLORSPACE" "I" :type :jint :access
  (:public :static :final)
  :value 12423)
(defjava-field "Ljavax/microedition/khronos/egl/EGL10;" "EGL_ALPHA_FORMAT" "I" :type :jint :access
  (:public :static :final)
  :value 12424)
(defjava-field "Ljavax/microedition/khronos/egl/EGL10;" "EGL_HORIZONTAL_RESOLUTION" "I" :type :jint :access
  (:public :static :final)
  :value 12432)
(defjava-field "Ljavax/microedition/khronos/egl/EGL10;" "EGL_VERTICAL_RESOLUTION" "I" :type :jint :access
  (:public :static :final)
  :value 12433)
(defjava-field "Ljavax/microedition/khronos/egl/EGL10;" "EGL_PIXEL_ASPECT_RATIO" "I" :type :jint :access
  (:public :static :final)
  :value 12434)
(defjava-field "Ljavax/microedition/khronos/egl/EGL10;" "EGL_SINGLE_BUFFER" "I" :type :jint :access
  (:public :static :final)
  :value 12421)
(defjava-field "Ljavax/microedition/khronos/egl/EGL10;" "EGL_CORE_NATIVE_ENGINE" "I" :type :jint :access
  (:public :static :final)
  :value 12379)
(defjava-field "Ljavax/microedition/khronos/egl/EGL10;" "EGL_DRAW" "I" :type :jint :access
  (:public :static :final)
  :value 12377)
(defjava-field "Ljavax/microedition/khronos/egl/EGL10;" "EGL_READ" "I" :type :jint :access
  (:public :static :final)
  :value 12378)
(defjava-field "Ljavax/microedition/khronos/egl/EGL10;" "EGL_DONT_CARE" "I" :type :jint :access
  (:public :static :final)
  :value -1)
(defjava-field "Ljavax/microedition/khronos/egl/EGL10;" "EGL_PBUFFER_BIT" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Ljavax/microedition/khronos/egl/EGL10;" "EGL_PIXMAP_BIT" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Ljavax/microedition/khronos/egl/EGL10;" "EGL_WINDOW_BIT" "I" :type :jint :access
  (:public :static :final)
  :value 4)
(defjava "Ljavax/microedition/khronos/egl/EGL10;" "eglChooseConfig"
  "(Ljavax/microedition/khronos/egl/EGLDisplay;[I[Ljavax/microedition/khronos/egl/EGLConfig;I[I)Z"
  :ret :jboolean
  :args ((display :jobject) (attrib_list :jarray) (configs :jarray) (config_size :jint) (num_config :jarray))
  :access (:public :abstract))
(defjava "Ljavax/microedition/khronos/egl/EGL10;" "eglCopyBuffers"
  "(Ljavax/microedition/khronos/egl/EGLDisplay;Ljavax/microedition/khronos/egl/EGLSurface;Ljava/lang/Object;)Z"
  :ret :jboolean
  :args ((display :jobject) (surface :jobject) (native_pixmap :jobject))
  :access (:public :abstract))
(defjava "Ljavax/microedition/khronos/egl/EGL10;" "eglCreateContext"
  "(Ljavax/microedition/khronos/egl/EGLDisplay;Ljavax/microedition/khronos/egl/EGLConfig;Ljavax/microedition/khronos/egl/EGLContext;[I)Ljavax/microedition/khronos/egl/EGLContext;"
  :ret :jobject
  :args ((display :jobject) (config :jobject) (share_context :jobject) (attrib_list :jarray))
  :access (:public :abstract))
(defjava "Ljavax/microedition/khronos/egl/EGL10;" "eglCreatePbufferSurface"
  "(Ljavax/microedition/khronos/egl/EGLDisplay;Ljavax/microedition/khronos/egl/EGLConfig;[I)Ljavax/microedition/khronos/egl/EGLSurface;"
  :ret :jobject
  :args ((display :jobject) (config :jobject) (attrib_list :jarray))
  :access (:public :abstract))
(defjava "Ljavax/microedition/khronos/egl/EGL10;" "eglCreatePixmapSurface"
  "(Ljavax/microedition/khronos/egl/EGLDisplay;Ljavax/microedition/khronos/egl/EGLConfig;Ljava/lang/Object;[I)Ljavax/microedition/khronos/egl/EGLSurface;"
  :ret :jobject
  :args ((display :jobject) (config :jobject) (native_pixmap :jobject) (attrib_list :jarray))
  :access (:public :abstract))
(defjava "Ljavax/microedition/khronos/egl/EGL10;" "eglCreateWindowSurface"
  "(Ljavax/microedition/khronos/egl/EGLDisplay;Ljavax/microedition/khronos/egl/EGLConfig;Ljava/lang/Object;[I)Ljavax/microedition/khronos/egl/EGLSurface;"
  :ret :jobject
  :args ((display :jobject) (config :jobject) (native_window :jobject) (attrib_list :jarray))
  :access (:public :abstract))
(defjava "Ljavax/microedition/khronos/egl/EGL10;" "eglDestroyContext"
  "(Ljavax/microedition/khronos/egl/EGLDisplay;Ljavax/microedition/khronos/egl/EGLContext;)Z"
  :ret :jboolean
  :args ((display :jobject) (context :jobject))
  :access (:public :abstract))
(defjava "Ljavax/microedition/khronos/egl/EGL10;" "eglDestroySurface"
  "(Ljavax/microedition/khronos/egl/EGLDisplay;Ljavax/microedition/khronos/egl/EGLSurface;)Z"
  :ret :jboolean
  :args ((display :jobject) (surface :jobject))
  :access (:public :abstract))
(defjava "Ljavax/microedition/khronos/egl/EGL10;" "eglGetConfigAttrib"
  "(Ljavax/microedition/khronos/egl/EGLDisplay;Ljavax/microedition/khronos/egl/EGLConfig;I[I)Z"
  :ret :jboolean
  :args ((display :jobject) (config :jobject) (attribute :jint) (value :jarray))
  :access (:public :abstract))
(defjava "Ljavax/microedition/khronos/egl/EGL10;" "eglGetConfigs"
  "(Ljavax/microedition/khronos/egl/EGLDisplay;[Ljavax/microedition/khronos/egl/EGLConfig;I[I)Z"
  :ret :jboolean
  :args ((display :jobject) (configs :jarray) (config_size :jint) (num_config :jarray))
  :access (:public :abstract))
(defjava "Ljavax/microedition/khronos/egl/EGL10;" "eglGetCurrentContext"
  "()Ljavax/microedition/khronos/egl/EGLContext;"
  :ret :jobject
  :args ()
  :access (:public :abstract))
(defjava "Ljavax/microedition/khronos/egl/EGL10;" "eglGetCurrentDisplay"
  "()Ljavax/microedition/khronos/egl/EGLDisplay;"
  :ret :jobject
  :args ()
  :access (:public :abstract))
(defjava "Ljavax/microedition/khronos/egl/EGL10;" "eglGetCurrentSurface"
  "(I)Ljavax/microedition/khronos/egl/EGLSurface;"
  :ret :jobject
  :args ((readdraw :jint))
  :access (:public :abstract))
(defjava "Ljavax/microedition/khronos/egl/EGL10;" "eglGetDisplay"
  "(Ljava/lang/Object;)Ljavax/microedition/khronos/egl/EGLDisplay;"
  :ret :jobject
  :args ((native_display :jobject))
  :access (:public :abstract))
(defjava "Ljavax/microedition/khronos/egl/EGL10;" "eglGetError" "()I" :ret :jint :args
  ()
  :access (:public :abstract))
(defjava "Ljavax/microedition/khronos/egl/EGL10;" "eglInitialize"
  "(Ljavax/microedition/khronos/egl/EGLDisplay;[I)Z"
  :ret :jboolean
  :args ((display :jobject) (major_minor :jarray))
  :access (:public :abstract))
(defjava "Ljavax/microedition/khronos/egl/EGL10;" "eglMakeCurrent"
  "(Ljavax/microedition/khronos/egl/EGLDisplay;Ljavax/microedition/khronos/egl/EGLSurface;Ljavax/microedition/khronos/egl/EGLSurface;Ljavax/microedition/khronos/egl/EGLContext;)Z"
  :ret :jboolean
  :args ((display :jobject) (draw :jobject) (read :jobject) (context :jobject))
  :access (:public :abstract))
(defjava "Ljavax/microedition/khronos/egl/EGL10;" "eglQueryContext"
  "(Ljavax/microedition/khronos/egl/EGLDisplay;Ljavax/microedition/khronos/egl/EGLContext;I[I)Z"
  :ret :jboolean
  :args ((display :jobject) (context :jobject) (attribute :jint) (value :jarray))
  :access (:public :abstract))
(defjava "Ljavax/microedition/khronos/egl/EGL10;" "eglQueryString"
  "(Ljavax/microedition/khronos/egl/EGLDisplay;I)Ljava/lang/String;"
  :ret :jstring
  :args ((display :jobject) (name :jint))
  :access (:public :abstract))
(defjava "Ljavax/microedition/khronos/egl/EGL10;" "eglQuerySurface"
  "(Ljavax/microedition/khronos/egl/EGLDisplay;Ljavax/microedition/khronos/egl/EGLSurface;I[I)Z"
  :ret :jboolean
  :args ((display :jobject) (surface :jobject) (attribute :jint) (value :jarray))
  :access (:public :abstract))
(defjava "Ljavax/microedition/khronos/egl/EGL10;" "eglSwapBuffers"
  "(Ljavax/microedition/khronos/egl/EGLDisplay;Ljavax/microedition/khronos/egl/EGLSurface;)Z"
  :ret :jboolean
  :args ((display :jobject) (surface :jobject))
  :access (:public :abstract))
(defjava "Ljavax/microedition/khronos/egl/EGL10;" "eglTerminate"
  "(Ljavax/microedition/khronos/egl/EGLDisplay;)Z"
  :ret :jboolean
  :args ((display :jobject))
  :access (:public :abstract))
(defjava "Ljavax/microedition/khronos/egl/EGL10;" "eglWaitGL" "()Z" :ret :jboolean :args
  ()
  :access (:public :abstract))
(defjava "Ljavax/microedition/khronos/egl/EGL10;" "eglWaitNative" "(ILjava/lang/Object;)Z" :ret :jboolean :args
  ((engine :jint) (bind-target :jobject))
  :access (:public :abstract))
(defjava "Ljavax/microedition/khronos/egl/EGL10;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Ljavax/microedition/khronos/egl/EGL10;" "EGL_DEFAULT_DISPLAY" "Ljava/lang/Object;" 0)
    (dex-sput-object "Ljavax/microedition/khronos/egl/EGL10;" "EGL_NO_CONTEXT"
      "Ljavax/microedition/khronos/egl/EGLContext;"
      0)
    (dex-sput-object "Ljavax/microedition/khronos/egl/EGL10;" "EGL_NO_DISPLAY"
      "Ljavax/microedition/khronos/egl/EGLDisplay;"
      0)
    (dex-sput-object "Ljavax/microedition/khronos/egl/EGL10;" "EGL_NO_SURFACE"
      "Ljavax/microedition/khronos/egl/EGLSurface;"
      0)))
(defjava-class "Ljavax/microedition/khronos/egl/EGL11;" :super "Ljava/lang/Object;" :interfaces
  ("Ljavax/microedition/khronos/egl/EGL10;")
  :access (:public :abstract :interface)
  :source "javax/microedition/khronos/egl/EGL11.java")
(defjava-field "Ljavax/microedition/khronos/egl/EGL11;" "EGL_CONTEXT_LOST" "I" :type :jint :access
  (:public :static :final)
  :value 12302)
(defjava-class "Ljavax/microedition/khronos/egl/EGLConfig;" :super "Ljava/lang/Object;" :access
  (:public :abstract)
  :source "javax/microedition/khronos/egl/EGLConfig.java")
(defjava "Ljavax/microedition/khronos/egl/EGLConfig;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava-class "Ljavax/microedition/khronos/egl/EGLContext;" :super "Ljava/lang/Object;" :access
  (:public :abstract)
  :source "javax/microedition/khronos/egl/EGLContext.java")
(defjava-field "Ljavax/microedition/khronos/egl/EGLContext;" "EGL_INSTANCE"
  "Ljavax/microedition/khronos/egl/EGL;"
  :type :jobject
  :access (:private :static :final))
(defjava "Ljavax/microedition/khronos/egl/EGLContext;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Ljavax/microedition/khronos/egl/EGLContext;" "getEGL" "()Ljavax/microedition/khronos/egl/EGL;" :ret
  :jobject :args
  ()
  :access (:public :static)
  (block method
    (return-from method
      (dex-sget-object "Ljavax/microedition/khronos/egl/EGLContext;" "EGL_INSTANCE"
        "Ljavax/microedition/khronos/egl/EGL;"))))
(defjava "Ljavax/microedition/khronos/egl/EGLContext;" "getGL" "()Ljavax/microedition/khronos/opengles/GL;"
  :ret :jobject
  :args ()
  :access (:public :abstract))
(defjava "Ljavax/microedition/khronos/egl/EGLContext;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Ljavax/microedition/khronos/egl/EGLContext;" "EGL_INSTANCE"
      "Ljavax/microedition/khronos/egl/EGL;"
      (let
        ((%new-1 (dex-new-instance "Lsnx/android/opengl/Egl10;")))
        (dex-invoke-direct %new-1 "Lsnx/android/opengl/Egl10;" "<init>" "()V")
        %new-1))))
(defjava-class "Ljavax/microedition/khronos/egl/EGLDisplay;" :super "Ljava/lang/Object;" :access
  (:public :abstract)
  :source "javax/microedition/khronos/egl/EGLDisplay.java")
(defjava "Ljavax/microedition/khronos/egl/EGLDisplay;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava-class "Ljavax/microedition/khronos/egl/EGLSurface;" :super "Ljava/lang/Object;" :access
  (:public :abstract)
  :source "javax/microedition/khronos/egl/EGLSurface.java")
(defjava "Ljavax/microedition/khronos/egl/EGLSurface;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava-class "Ljavax/microedition/khronos/opengles/GL;" :super "Ljava/lang/Object;" :access
  (:public :abstract :interface)
  :source "javax/microedition/khronos/opengles/GL.java")
(defjava-class "Ljavax/microedition/khronos/opengles/GL10;" :super "Ljava/lang/Object;" :interfaces
  ("Ljavax/microedition/khronos/opengles/GL;")
  :access (:public :abstract :interface)
  :source "javax/microedition/khronos/opengles/GL10.java")
(defjava "Ljavax/microedition/khronos/opengles/GL10;" "glActiveTexture" "(I)V" :ret :void :args
  ((texture :jint))
  :access (:public :abstract))
(defjava "Ljavax/microedition/khronos/opengles/GL10;" "glAlphaFunc" "(IF)V" :ret :void :args
  ((func :jint) (ref :jfloat))
  :access (:public :abstract))
(defjava "Ljavax/microedition/khronos/opengles/GL10;" "glBindTexture" "(II)V" :ret :void :args
  ((target :jint) (texture :jint))
  :access (:public :abstract))
(defjava "Ljavax/microedition/khronos/opengles/GL10;" "glBlendFunc" "(II)V" :ret :void :args
  ((sfactor :jint) (dfactor :jint))
  :access (:public :abstract))
(defjava "Ljavax/microedition/khronos/opengles/GL10;" "glClear" "(I)V" :ret :void :args
  ((mask :jint))
  :access (:public :abstract))
(defjava "Ljavax/microedition/khronos/opengles/GL10;" "glClearColor" "(FFFF)V" :ret :void :args
  ((red :jfloat) (green :jfloat) (blue :jfloat) (alpha :jfloat))
  :access (:public :abstract))
(defjava "Ljavax/microedition/khronos/opengles/GL10;" "glClientActiveTexture" "(I)V" :ret :void :args
  ((texture :jint))
  :access (:public :abstract))
(defjava "Ljavax/microedition/khronos/opengles/GL10;" "glColor4f" "(FFFF)V" :ret :void :args
  ((red :jfloat) (green :jfloat) (blue :jfloat) (alpha :jfloat))
  :access (:public :abstract))
(defjava "Ljavax/microedition/khronos/opengles/GL10;" "glColor4x" "(IIII)V" :ret :void :args
  ((red :jint) (green :jint) (blue :jint) (alpha :jint))
  :access (:public :abstract))
(defjava "Ljavax/microedition/khronos/opengles/GL10;" "glColorMask" "(ZZZZ)V" :ret :void :args
  ((red :jboolean) (green :jboolean) (blue :jboolean) (alpha :jboolean))
  :access (:public :abstract))
(defjava "Ljavax/microedition/khronos/opengles/GL10;" "glColorPointer" "(IIILjava/nio/Buffer;)V" :ret :void
  :args ((size :jint) (type :jint) (stride :jint) (pointer :jobject))
  :access (:public :abstract))
(defjava "Ljavax/microedition/khronos/opengles/GL10;" "glCullFace" "(I)V" :ret :void :args
  ((mode :jint))
  :access (:public :abstract))
(defjava "Ljavax/microedition/khronos/opengles/GL10;" "glDeleteTextures" "(I[II)V" :ret :void :args
  ((n :jint) (textures :jarray) (offset :jint))
  :access (:public :abstract))
(defjava "Ljavax/microedition/khronos/opengles/GL10;" "glDeleteTextures" "(ILjava/nio/IntBuffer;)V" :ret :void
  :args ((n :jint) (textures :jobject))
  :access (:public :abstract))
(defjava "Ljavax/microedition/khronos/opengles/GL10;" "glDepthFunc" "(I)V" :ret :void :args
  ((func :jint))
  :access (:public :abstract))
(defjava "Ljavax/microedition/khronos/opengles/GL10;" "glDepthMask" "(Z)V" :ret :void :args
  ((flag :jboolean))
  :access (:public :abstract))
(defjava "Ljavax/microedition/khronos/opengles/GL10;" "glDisable" "(I)V" :ret :void :args
  ((cap :jint))
  :access (:public :abstract))
(defjava "Ljavax/microedition/khronos/opengles/GL10;" "glDisableClientState" "(I)V" :ret :void :args
  ((array :jint))
  :access (:public :abstract))
(defjava "Ljavax/microedition/khronos/opengles/GL10;" "glDrawArrays" "(III)V" :ret :void :args
  ((mode :jint) (first :jint) (count :jint))
  :access (:public :abstract))
(defjava "Ljavax/microedition/khronos/opengles/GL10;" "glDrawElements" "(IIILjava/nio/Buffer;)V" :ret :void
  :args ((mode :jint) (count :jint) (type :jint) (indices :jobject))
  :access (:public :abstract))
(defjava "Ljavax/microedition/khronos/opengles/GL10;" "glEnable" "(I)V" :ret :void :args
  ((cap :jint))
  :access (:public :abstract))
(defjava "Ljavax/microedition/khronos/opengles/GL10;" "glEnableClientState" "(I)V" :ret :void :args
  ((array :jint))
  :access (:public :abstract))
(defjava "Ljavax/microedition/khronos/opengles/GL10;" "glFinish" "()V" :ret :void :args
  ()
  :access (:public :abstract))
(defjava "Ljavax/microedition/khronos/opengles/GL10;" "glFlush" "()V" :ret :void :args
  ()
  :access (:public :abstract))
(defjava "Ljavax/microedition/khronos/opengles/GL10;" "glFrontFace" "(I)V" :ret :void :args
  ((mode :jint))
  :access (:public :abstract))
(defjava "Ljavax/microedition/khronos/opengles/GL10;" "glGenTextures" "(I[II)V" :ret :void :args
  ((n :jint) (textures :jarray) (offset :jint))
  :access (:public :abstract))
(defjava "Ljavax/microedition/khronos/opengles/GL10;" "glGenTextures" "(ILjava/nio/IntBuffer;)V" :ret :void
  :args ((n :jint) (textures :jobject))
  :access (:public :abstract))
(defjava "Ljavax/microedition/khronos/opengles/GL10;" "glGetError" "()I" :ret :jint :args
  ()
  :access (:public :abstract))
(defjava "Ljavax/microedition/khronos/opengles/GL10;" "glGetIntegerv" "(I[II)V" :ret :void :args
  ((pname :jint) (params :jarray) (offset :jint))
  :access (:public :abstract))
(defjava "Ljavax/microedition/khronos/opengles/GL10;" "glGetIntegerv" "(ILjava/nio/IntBuffer;)V" :ret :void
  :args ((pname :jint) (params :jobject))
  :access (:public :abstract))
(defjava "Ljavax/microedition/khronos/opengles/GL10;" "glGetString" "(I)Ljava/lang/String;" :ret :jstring :args
  ((name :jint))
  :access (:public :abstract))
(defjava "Ljavax/microedition/khronos/opengles/GL10;" "glHint" "(II)V" :ret :void :args
  ((target :jint) (mode :jint))
  :access (:public :abstract))
(defjava "Ljavax/microedition/khronos/opengles/GL10;" "glLoadIdentity" "()V" :ret :void :args
  ()
  :access (:public :abstract))
(defjava "Ljavax/microedition/khronos/opengles/GL10;" "glLoadMatrixf" "([FI)V" :ret :void :args
  ((m :jarray) (offset :jint))
  :access (:public :abstract))
(defjava "Ljavax/microedition/khronos/opengles/GL10;" "glLoadMatrixf" "(Ljava/nio/FloatBuffer;)V" :ret :void
  :args ((m :jobject))
  :access (:public :abstract))
(defjava "Ljavax/microedition/khronos/opengles/GL10;" "glMatrixMode" "(I)V" :ret :void :args
  ((mode :jint))
  :access (:public :abstract))
(defjava "Ljavax/microedition/khronos/opengles/GL10;" "glMultMatrixf" "([FI)V" :ret :void :args
  ((m :jarray) (offset :jint))
  :access (:public :abstract))
(defjava "Ljavax/microedition/khronos/opengles/GL10;" "glMultMatrixf" "(Ljava/nio/FloatBuffer;)V" :ret :void
  :args ((m :jobject))
  :access (:public :abstract))
(defjava "Ljavax/microedition/khronos/opengles/GL10;" "glOrthof" "(FFFFFF)V" :ret :void :args
  ((left :jfloat) (right :jfloat) (bottom :jfloat) (top :jfloat) (z-near :jfloat) (z-far :jfloat))
  :access (:public :abstract))
(defjava "Ljavax/microedition/khronos/opengles/GL10;" "glOrthox" "(IIIIII)V" :ret :void :args
  ((left :jint) (right :jint) (bottom :jint) (top :jint) (z-near :jint) (z-far :jint))
  :access (:public :abstract))
(defjava "Ljavax/microedition/khronos/opengles/GL10;" "glPixelStorei" "(II)V" :ret :void :args
  ((pname :jint) (param :jint))
  :access (:public :abstract))
(defjava "Ljavax/microedition/khronos/opengles/GL10;" "glPopMatrix" "()V" :ret :void :args
  ()
  :access (:public :abstract))
(defjava "Ljavax/microedition/khronos/opengles/GL10;" "glPushMatrix" "()V" :ret :void :args
  ()
  :access (:public :abstract))
(defjava "Ljavax/microedition/khronos/opengles/GL10;" "glReadPixels" "(IIIIIILjava/nio/Buffer;)V" :ret :void
  :args ((x :jint) (y :jint) (width :jint) (height :jint) (format :jint) (type :jint) (pixels :jobject))
  :access (:public :abstract))
(defjava "Ljavax/microedition/khronos/opengles/GL10;" "glRotatef" "(FFFF)V" :ret :void :args
  ((angle :jfloat) (x :jfloat) (y :jfloat) (z :jfloat))
  :access (:public :abstract))
(defjava "Ljavax/microedition/khronos/opengles/GL10;" "glScalef" "(FFF)V" :ret :void :args
  ((x :jfloat) (y :jfloat) (z :jfloat))
  :access (:public :abstract))
(defjava "Ljavax/microedition/khronos/opengles/GL10;" "glScissor" "(IIII)V" :ret :void :args
  ((x :jint) (y :jint) (width :jint) (height :jint))
  :access (:public :abstract))
(defjava "Ljavax/microedition/khronos/opengles/GL10;" "glShadeModel" "(I)V" :ret :void :args
  ((mode :jint))
  :access (:public :abstract))
(defjava "Ljavax/microedition/khronos/opengles/GL10;" "glTexCoordPointer" "(IIILjava/nio/Buffer;)V" :ret :void
  :args ((size :jint) (type :jint) (stride :jint) (pointer :jobject))
  :access (:public :abstract))
(defjava "Ljavax/microedition/khronos/opengles/GL10;" "glTexEnvf" "(IIF)V" :ret :void :args
  ((target :jint) (pname :jint) (param :jfloat))
  :access (:public :abstract))
(defjava "Ljavax/microedition/khronos/opengles/GL10;" "glTexImage2D" "(IIIIIIIILjava/nio/Buffer;)V" :ret :void
  :args ((target :jint)
          (level :jint)
          (internalformat :jint)
          (width :jint)
          (height :jint)
          (border :jint)
          (format :jint)
          (type :jint)
          (pixels :jobject))
  :access (:public :abstract))
(defjava "Ljavax/microedition/khronos/opengles/GL10;" "glTexParameterf" "(IIF)V" :ret :void :args
  ((target :jint) (pname :jint) (param :jfloat))
  :access (:public :abstract))
(defjava "Ljavax/microedition/khronos/opengles/GL10;" "glTexSubImage2D" "(IIIIIIIILjava/nio/Buffer;)V" :ret
  :void :args
  ((target :jint)
    (level :jint)
    (xoffset :jint)
    (yoffset :jint)
    (width :jint)
    (height :jint)
    (format :jint)
    (type :jint)
    (pixels :jobject))
  :access (:public :abstract))
(defjava "Ljavax/microedition/khronos/opengles/GL10;" "glTranslatef" "(FFF)V" :ret :void :args
  ((x :jfloat) (y :jfloat) (z :jfloat))
  :access (:public :abstract))
(defjava "Ljavax/microedition/khronos/opengles/GL10;" "glVertexPointer" "(IIILjava/nio/Buffer;)V" :ret :void
  :args ((size :jint) (type :jint) (stride :jint) (pointer :jobject))
  :access (:public :abstract))
(defjava "Ljavax/microedition/khronos/opengles/GL10;" "glViewport" "(IIII)V" :ret :void :args
  ((x :jint) (y :jint) (width :jint) (height :jint))
  :access (:public :abstract))
(defjava-class "Ljavax/microedition/khronos/opengles/GL11;" :super "Ljava/lang/Object;" :interfaces
  ("Ljavax/microedition/khronos/opengles/GL10;")
  :access (:public :abstract :interface)
  :source "javax/microedition/khronos/opengles/GL11.java")
(defjava "Ljavax/microedition/khronos/opengles/GL11;" "glColor4ub" "(BBBB)V" :ret :void :args
  ((red :jbyte) (green :jbyte) (blue :jbyte) (alpha :jbyte))
  :access (:public :abstract))
(defjava "Ljavax/microedition/khronos/opengles/GL11;" "glTexEnvi" "(III)V" :ret :void :args
  ((target :jint) (pname :jint) (param :jint))
  :access (:public :abstract))
(defjava "Ljavax/microedition/khronos/opengles/GL11;" "glTexParameteri" "(III)V" :ret :void :args
  ((target :jint) (pname :jint) (param :jint))
  :access (:public :abstract))
(defjava "Ljavax/microedition/khronos/opengles/GL11;" "glTexParameteriv" "(II[II)V" :ret :void :args
  ((target :jint) (pname :jint) (params :jarray) (offset :jint))
  :access (:public :abstract))
(defjava-class "Ljavax/net/ssl/HttpsURLConnection;" :foreign 1)
(defjava-todo "Ljavax/net/ssl/HttpsURLConnection;" "setHostnameVerifier" "(Ljavax/net/ssl/HostnameVerifier;)V"
  :ret :void
  :args ((a0 :jobject)))
(defjava-class "Ljavax/net/ssl/KeyManagerFactory;" :foreign 1)
(defjava-todo "Ljavax/net/ssl/KeyManagerFactory;" "getDefaultAlgorithm" "()Ljava/lang/String;" :ret :jstring
  :args ())
(defjava-todo "Ljavax/net/ssl/KeyManagerFactory;" "getInstance"
  "(Ljava/lang/String;)Ljavax/net/ssl/KeyManagerFactory;"
  :ret :jobject
  :args ((a0 :jstring)))
(defjava-todo "Ljavax/net/ssl/KeyManagerFactory;" "getKeyManagers" "()[Ljavax/net/ssl/KeyManager;" :ret :jarray
  :args ())
(defjava-todo "Ljavax/net/ssl/KeyManagerFactory;" "init" "(Ljava/security/KeyStore;[C)V" :ret :void :args
  ((a0 :jobject) (a1 :jarray)))
(defjava-class "Ljavax/net/ssl/SSLContext;" :foreign 1)
(defjava-todo "Ljavax/net/ssl/SSLContext;" "getInstance" "(Ljava/lang/String;)Ljavax/net/ssl/SSLContext;" :ret
  :jobject :args
  ((a0 :jstring)))
(defjava-todo "Ljavax/net/ssl/SSLContext;" "getSocketFactory" "()Ljavax/net/ssl/SSLSocketFactory;" :ret
  :jobject :args
  ())
(defjava-todo "Ljavax/net/ssl/SSLContext;" "init"
  "([Ljavax/net/ssl/KeyManager;[Ljavax/net/ssl/TrustManager;Ljava/security/SecureRandom;)V"
  :ret :void
  :args ((a0 :jarray) (a1 :jarray) (a2 :jobject)))
(defjava-class "Ljavax/net/ssl/SSLException;" :foreign 1)
(defjava-todo "Ljavax/net/ssl/SSLException;" "<init>" "(Ljava/lang/String;)V" :ret :void :args
  ((a0 :jstring)))
(defjava-class "Ljavax/net/ssl/SSLSession;" :foreign 1)
(defjava-todo "Ljavax/net/ssl/SSLSession;" "getPeerCertificates" "()[Ljava/security/cert/Certificate;" :ret
  :jarray :args
  ())
(defjava-class "Ljavax/net/ssl/SSLSocket;" :foreign 1)
(defjava-todo "Ljavax/net/ssl/SSLSocket;" "bind" "(Ljava/net/SocketAddress;)V" :ret :void :args
  ((a0 :jobject)))
(defjava-todo "Ljavax/net/ssl/SSLSocket;" "connect" "(Ljava/net/SocketAddress;I)V" :ret :void :args
  ((a0 :jobject) (a1 :jint)))
(defjava-todo "Ljavax/net/ssl/SSLSocket;" "getSession" "()Ljavax/net/ssl/SSLSession;" :ret :jobject :args ())
(defjava-todo "Ljavax/net/ssl/SSLSocket;" "setSoTimeout" "(I)V" :ret :void :args ((a0 :jint)))
(defjava-class "Ljavax/net/ssl/SSLSocketFactory;" :foreign 1)
(defjava-todo "Ljavax/net/ssl/SSLSocketFactory;" "createSocket" "()Ljava/net/Socket;" :ret :jobject :args ())
(defjava-todo "Ljavax/net/ssl/SSLSocketFactory;" "createSocket"
  "(Ljava/net/Socket;Ljava/lang/String;IZ)Ljava/net/Socket;"
  :ret :jobject
  :args ((a0 :jobject) (a1 :jstring) (a2 :jint) (a3 :jboolean)))
(defjava-todo "Ljavax/net/ssl/SSLSocketFactory;" "getDefault" "()Ljavax/net/SocketFactory;" :ret :jobject :args
  ())
(defjava-class "Ljavax/net/ssl/TrustManagerFactory;" :foreign 1)
(defjava-todo "Ljavax/net/ssl/TrustManagerFactory;" "getDefaultAlgorithm" "()Ljava/lang/String;" :ret :jstring
  :args ())
(defjava-todo "Ljavax/net/ssl/TrustManagerFactory;" "getInstance"
  "(Ljava/lang/String;)Ljavax/net/ssl/TrustManagerFactory;"
  :ret :jobject
  :args ((a0 :jstring)))
(defjava-todo "Ljavax/net/ssl/TrustManagerFactory;" "getTrustManagers" "()[Ljavax/net/ssl/TrustManager;" :ret
  :jarray :args
  ())
(defjava-todo "Ljavax/net/ssl/TrustManagerFactory;" "init" "(Ljava/security/KeyStore;)V" :ret :void :args
  ((a0 :jobject)))
(defjava-class "Ljavax/net/ssl/X509TrustManager;" :foreign 1)
(defjava-todo "Ljavax/net/ssl/X509TrustManager;" "checkServerTrusted"
  "([Ljava/security/cert/X509Certificate;Ljava/lang/String;)V"
  :ret :void
  :args ((a0 :jarray) (a1 :jstring)))
(defjava-class "Ljavax/security/auth/x500/X500Principal;" :foreign 1)
(defjava-todo "Ljavax/security/auth/x500/X500Principal;" "<init>" "(Ljava/lang/String;)V" :ret :void :args
  ((a0 :jstring)))
(defjava-todo "Ljavax/security/auth/x500/X500Principal;" "getName" "()Ljava/lang/String;" :ret :jstring :args
  ())
(defjava-class "Ljavax/xml/parsers/DocumentBuilder;" :foreign 1)
(defjava-todo "Ljavax/xml/parsers/DocumentBuilder;" "parse" "(Ljava/io/File;)Lorg/w3c/dom/Document;" :ret
  :jobject :args
  ((a0 :jobject)))
(defjava-class "Ljavax/xml/parsers/DocumentBuilderFactory;" :foreign 1)
(defjava-todo "Ljavax/xml/parsers/DocumentBuilderFactory;" "newDocumentBuilder"
  "()Ljavax/xml/parsers/DocumentBuilder;"
  :ret :jobject
  :args ())
(defjava-todo "Ljavax/xml/parsers/DocumentBuilderFactory;" "newInstance"
  "()Ljavax/xml/parsers/DocumentBuilderFactory;"
  :ret :jobject
  :args ())
(defjava-todo "Ljavax/xml/parsers/DocumentBuilderFactory;" "setExpandEntityReferences" "(Z)V" :ret :void :args
  ((a0 :jboolean)))
(defjava-class "Ljavax/xml/stream/Location;" :foreign 1)
(defjava-todo "Ljavax/xml/stream/Location;" "getColumnNumber" "()I" :ret :jint :args ())
(defjava-todo "Ljavax/xml/stream/Location;" "getLineNumber" "()I" :ret :jint :args ())
(defjava-class "Ljavax/xml/stream/XMLInputFactory;" :foreign 1)
(defjava-field "Ljavax/xml/stream/XMLInputFactory;" "IS_COALESCING" "Ljava/lang/String;" :type :jstring)
(defjava-field "Ljavax/xml/stream/XMLInputFactory;" "IS_NAMESPACE_AWARE" "Ljava/lang/String;" :type :jstring)
(defjava-field "Ljavax/xml/stream/XMLInputFactory;" "IS_REPLACING_ENTITY_REFERENCES" "Ljava/lang/String;" :type
  :jstring)
(defjava-field "Ljavax/xml/stream/XMLInputFactory;" "IS_SUPPORTING_EXTERNAL_ENTITIES" "Ljava/lang/String;"
  :type :jstring)
(defjava-todo "Ljavax/xml/stream/XMLInputFactory;" "createXMLStreamReader"
  "(Ljava/io/InputStream;)Ljavax/xml/stream/XMLStreamReader;"
  :ret :jobject
  :args ((a0 :jobject)))
(defjava-todo "Ljavax/xml/stream/XMLInputFactory;" "createXMLStreamReader"
  "(Ljava/io/InputStream;Ljava/lang/String;)Ljavax/xml/stream/XMLStreamReader;"
  :ret :jobject
  :args ((a0 :jobject) (a1 :jstring)))
(defjava-todo "Ljavax/xml/stream/XMLInputFactory;" "createXMLStreamReader"
  "(Ljava/io/Reader;)Ljavax/xml/stream/XMLStreamReader;"
  :ret :jobject
  :args ((a0 :jobject)))
(defjava-todo "Ljavax/xml/stream/XMLInputFactory;" "newFactory" "()Ljavax/xml/stream/XMLInputFactory;" :ret
  :jobject :args
  ())
(defjava-todo "Ljavax/xml/stream/XMLInputFactory;" "setProperty" "(Ljava/lang/String;Ljava/lang/Object;)V" :ret
  :void :args
  ((a0 :jstring) (a1 :jobject)))
(defjava-class "Ljavax/xml/stream/XMLStreamException;" :foreign 1)
(defjava-todo "Ljavax/xml/stream/XMLStreamException;" "getMessage" "()Ljava/lang/String;" :ret :jstring :args
  ())
(defjava-class "Ljavax/xml/stream/XMLStreamReader;" :foreign 1)
(defjava-todo "Ljavax/xml/stream/XMLStreamReader;" "getAttributeCount" "()I" :ret :jint :args ())
(defjava-todo "Ljavax/xml/stream/XMLStreamReader;" "getAttributeLocalName" "(I)Ljava/lang/String;" :ret
  :jstring :args
  ((a0 :jint)))
(defjava-todo "Ljavax/xml/stream/XMLStreamReader;" "getAttributeNamespace" "(I)Ljava/lang/String;" :ret
  :jstring :args
  ((a0 :jint)))
(defjava-todo "Ljavax/xml/stream/XMLStreamReader;" "getAttributePrefix" "(I)Ljava/lang/String;" :ret :jstring
  :args ((a0 :jint)))
(defjava-todo "Ljavax/xml/stream/XMLStreamReader;" "getAttributeValue" "(I)Ljava/lang/String;" :ret :jstring
  :args ((a0 :jint)))
(defjava-todo "Ljavax/xml/stream/XMLStreamReader;" "getEncoding" "()Ljava/lang/String;" :ret :jstring :args
  ())
(defjava-todo "Ljavax/xml/stream/XMLStreamReader;" "getLocalName" "()Ljava/lang/String;" :ret :jstring :args
  ())
(defjava-todo "Ljavax/xml/stream/XMLStreamReader;" "getLocation" "()Ljavax/xml/stream/Location;" :ret :jobject
  :args ())
(defjava-todo "Ljavax/xml/stream/XMLStreamReader;" "getNamespaceCount" "()I" :ret :jint :args ())
(defjava-todo "Ljavax/xml/stream/XMLStreamReader;" "getNamespacePrefix" "(I)Ljava/lang/String;" :ret :jstring
  :args ((a0 :jint)))
(defjava-todo "Ljavax/xml/stream/XMLStreamReader;" "getNamespaceURI" "()Ljava/lang/String;" :ret :jstring :args
  ())
(defjava-todo "Ljavax/xml/stream/XMLStreamReader;" "getNamespaceURI" "(I)Ljava/lang/String;" :ret :jstring
  :args ((a0 :jint)))
(defjava-todo "Ljavax/xml/stream/XMLStreamReader;" "getNamespaceURI" "(Ljava/lang/String;)Ljava/lang/String;"
  :ret :jstring
  :args ((a0 :jstring)))
(defjava-todo "Ljavax/xml/stream/XMLStreamReader;" "getPrefix" "()Ljava/lang/String;" :ret :jstring :args ())
(defjava-todo "Ljavax/xml/stream/XMLStreamReader;" "getText" "()Ljava/lang/String;" :ret :jstring :args ())
(defjava-todo "Ljavax/xml/stream/XMLStreamReader;" "hasNext" "()Z" :ret :jboolean :args ())
(defjava-todo "Ljavax/xml/stream/XMLStreamReader;" "next" "()I" :ret :jint :args ())
