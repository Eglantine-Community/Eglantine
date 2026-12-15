;;;; android-service.lisp - Java classes of android-service, their methods' bodies in DEX constructs (tools/dexpar/jsrc.java).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; From ScarletNX's src/android/framework, commit 0f2475458 [SCARLETNX-ANDROID] [DEXFMT] [DEX039].
;;;; The forms are tools/dexpar's; dex-* names the Dalvik instruction each operation is. An initial
;;;; import: nothing reads these forms yet; the test android_java_read reads them as Lisp.

(in-package :os.android)

(defjava-class "Landroid/service/autofill/AutofillService;" :super "Landroid/app/Service;" :access
  (:public :abstract)
  :source "android/service/autofill/AutofillService.java")
(defjava-field "Landroid/service/autofill/AutofillService;" "SERVICE_INTERFACE" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.service.autofill.AutofillService"))
(defjava-field "Landroid/service/autofill/AutofillService;" "SERVICE_META_DATA" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.autofill"))
(defjava "Landroid/service/autofill/AutofillService;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Landroid/app/Service;" "<init>" "()V")))
(defjava "Landroid/service/autofill/AutofillService;" "onBind" "(Landroid/content/Intent;)Landroid/os/IBinder;"
  :ret :jobject
  :args ((intent :jobject))
  :access (:public :final)
  (block method (return-from method 0)))
(defjava "Landroid/service/autofill/AutofillService;" "onConnected" "()V" :ret :void :args
  ()
  :access (:public)
  (block method))
(defjava "Landroid/service/autofill/AutofillService;" "onFillRequest"
  "(Landroid/service/autofill/FillRequest;Landroid/os/CancellationSignal;Landroid/service/autofill/FillCallback;)V"
  :ret :void
  :args ((request :jobject) (cancellation-signal :jobject) (callback :jobject))
  :access (:public :abstract))
(defjava "Landroid/service/autofill/AutofillService;" "onSaveRequest"
  "(Landroid/service/autofill/SaveRequest;Landroid/service/autofill/SaveCallback;)V"
  :ret :void
  :args ((request :jobject) (callback :jobject))
  :access (:public :abstract))
(defjava "Landroid/service/autofill/AutofillService;" "onSavedDatasetsInfoRequest"
  "(Landroid/service/autofill/SavedDatasetsInfoCallback;)V"
  :ret :void
  :args ((callback :jobject))
  :access (:public)
  (block method
    (dex-invoke-interface callback "Landroid/service/autofill/SavedDatasetsInfoCallback;" "onError" "(I)V"
      (dex-sget "Landroid/service/autofill/SavedDatasetsInfoCallback;" "ERROR_UNSUPPORTED" "I"))))
(defjava "Landroid/service/autofill/AutofillService;" "onDisconnected" "()V" :ret :void :args
  ()
  :access (:public)
  (block method))
(defjava "Landroid/service/autofill/AutofillService;" "getFillEventHistory"
  "()Landroid/service/autofill/FillEventHistory;"
  :ret :jobject
  :args ()
  :access (:public :final)
  (block method (return-from method 0)))
(defjava-class "Landroid/service/autofill/Dataset;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable;")
  :access (:public :final)
  :source "android/service/autofill/Dataset.java")
(defjava-field "Landroid/service/autofill/Dataset;" "ids" "Ljava/util/ArrayList;" :type :jobject :access
  (:private :final))
(defjava-field "Landroid/service/autofill/Dataset;" "values" "Ljava/util/ArrayList;" :type :jobject :access
  (:private :final))
(defjava-field "Landroid/service/autofill/Dataset;" "authentication" "Landroid/content/IntentSender;" :type
  :jobject :access
  (:private :final))
(defjava-field "Landroid/service/autofill/Dataset;" "id" "Ljava/lang/String;" :type :jstring :access
  (:private :final))
(defjava "Landroid/service/autofill/Dataset;" "<init>" "(Landroid/service/autofill/Dataset$Builder;)V" :ret
  :void :args
  ((b :jobject))
  :access (:private :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/service/autofill/Dataset;" "ids" "Ljava/util/ArrayList;"
      (let
        ((%new-1 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "(Ljava/util/Collection;)V"
          (dex-iget-object b "Landroid/service/autofill/Dataset$Builder;" "ids" "Ljava/util/ArrayList;"))
        %new-1))
    (dex-iput-object this "Landroid/service/autofill/Dataset;" "values" "Ljava/util/ArrayList;"
      (let
        ((%new-2 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-2 "Ljava/util/ArrayList;" "<init>" "(Ljava/util/Collection;)V"
          (dex-iget-object b "Landroid/service/autofill/Dataset$Builder;" "values" "Ljava/util/ArrayList;"))
        %new-2))
    (dex-iput-object this "Landroid/service/autofill/Dataset;" "authentication"
      "Landroid/content/IntentSender;"
      (dex-iget-object b "Landroid/service/autofill/Dataset$Builder;" "authentication"
        "Landroid/content/IntentSender;"))
    (dex-iput-object this "Landroid/service/autofill/Dataset;" "id" "Ljava/lang/String;"
      (dex-iget-object b "Landroid/service/autofill/Dataset$Builder;" "id" "Ljava/lang/String;"))))
(defjava "Landroid/service/autofill/Dataset;" "getId" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-object this "Landroid/service/autofill/Dataset;" "id" "Ljava/lang/String;"))))
(defjava "Landroid/service/autofill/Dataset;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/service/autofill/Dataset;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret :void :args
  ((dest :jobject) (flags :jint))
  :access (:public)
  (block method (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeValue" "(Ljava/lang/Object;)V" this)))
(defjava-class "Landroid/service/autofill/Dataset$Builder;" :super "Ljava/lang/Object;" :access
  (:public :static :final)
  :source "android/service/autofill/Dataset.java"
  :outer "Landroid/service/autofill/Dataset;")
(defjava-field "Landroid/service/autofill/Dataset$Builder;" "ids" "Ljava/util/ArrayList;" :type :jobject
  :access (:private :final))
(defjava-field "Landroid/service/autofill/Dataset$Builder;" "values" "Ljava/util/ArrayList;" :type :jobject
  :access (:private :final))
(defjava-field "Landroid/service/autofill/Dataset$Builder;" "authentication" "Landroid/content/IntentSender;"
  :type :jobject
  :access (:private))
(defjava-field "Landroid/service/autofill/Dataset$Builder;" "id" "Ljava/lang/String;" :type :jstring :access
  (:private))
(defjava-field "Landroid/service/autofill/Dataset$Builder;" "built" "Z" :type :jboolean :access (:private))
(defjava "Landroid/service/autofill/Dataset$Builder;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/service/autofill/Dataset$Builder;" "ids" "Ljava/util/ArrayList;"
      (let
        ((%new-1 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-1))
    (dex-iput-object this "Landroid/service/autofill/Dataset$Builder;" "values" "Ljava/util/ArrayList;"
      (let
        ((%new-2 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-2 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-2))))
(defjava "Landroid/service/autofill/Dataset$Builder;" "<init>" "(Landroid/widget/RemoteViews;)V" :ret :void
  :args ((presentation :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/service/autofill/Dataset$Builder;" "ids" "Ljava/util/ArrayList;"
      (let
        ((%new-1 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-1))
    (dex-iput-object this "Landroid/service/autofill/Dataset$Builder;" "values" "Ljava/util/ArrayList;"
      (let
        ((%new-2 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-2 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-2))))
(defjava "Landroid/service/autofill/Dataset$Builder;" "<init>" "(Landroid/service/autofill/Presentations;)V"
  :ret :void
  :args ((presentations :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/service/autofill/Dataset$Builder;" "ids" "Ljava/util/ArrayList;"
      (let
        ((%new-1 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-1))
    (dex-iput-object this "Landroid/service/autofill/Dataset$Builder;" "values" "Ljava/util/ArrayList;"
      (let
        ((%new-2 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-2 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-2))))
(defjava "Landroid/service/autofill/Dataset$Builder;" "setAuthentication"
  "(Landroid/content/IntentSender;)Landroid/service/autofill/Dataset$Builder;"
  :ret :jobject
  :args ((authentication :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/service/autofill/Dataset$Builder;" "authentication"
      "Landroid/content/IntentSender;"
      authentication)
    (return-from method this)))
(defjava "Landroid/service/autofill/Dataset$Builder;" "setId"
  "(Ljava/lang/String;)Landroid/service/autofill/Dataset$Builder;"
  :ret :jobject
  :args ((id :jstring))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/service/autofill/Dataset$Builder;" "id" "Ljava/lang/String;" id)
    (return-from method this)))
(defjava "Landroid/service/autofill/Dataset$Builder;" "setInlinePresentation"
  "(Landroid/service/autofill/InlinePresentation;)Landroid/service/autofill/Dataset$Builder;"
  :ret :jobject
  :args ((inline-presentation :jobject))
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/service/autofill/Dataset$Builder;" "setValue"
  "(Landroid/view/autofill/AutofillId;Landroid/view/autofill/AutofillValue;)Landroid/service/autofill/Dataset$Builder;"
  :ret :jobject
  :args ((id :jobject) (value :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/service/autofill/Dataset$Builder;" "ids" "Ljava/util/ArrayList;")
      "Ljava/util/ArrayList;"
      "add"
      "(Ljava/lang/Object;)Z"
      id)
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/service/autofill/Dataset$Builder;" "values" "Ljava/util/ArrayList;")
      "Ljava/util/ArrayList;"
      "add"
      "(Ljava/lang/Object;)Z"
      value)
    (return-from method this)))
(defjava "Landroid/service/autofill/Dataset$Builder;" "setValue"
  "(Landroid/view/autofill/AutofillId;Landroid/view/autofill/AutofillValue;Landroid/widget/RemoteViews;)Landroid/service/autofill/Dataset$Builder;"
  :ret :jobject
  :args ((id :jobject) (value :jobject) (presentation :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/service/autofill/Dataset$Builder;" "setValue"
        "(Landroid/view/autofill/AutofillId;Landroid/view/autofill/AutofillValue;)Landroid/service/autofill/Dataset$Builder;"
        id
        value))))
(defjava "Landroid/service/autofill/Dataset$Builder;" "setValue"
  "(Landroid/view/autofill/AutofillId;Landroid/view/autofill/AutofillValue;Landroid/widget/RemoteViews;Landroid/service/autofill/InlinePresentation;)Landroid/service/autofill/Dataset$Builder;"
  :ret :jobject
  :args ((id :jobject) (value :jobject) (presentation :jobject) (inline-presentation :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/service/autofill/Dataset$Builder;" "setValue"
        "(Landroid/view/autofill/AutofillId;Landroid/view/autofill/AutofillValue;)Landroid/service/autofill/Dataset$Builder;"
        id
        value))))
(defjava "Landroid/service/autofill/Dataset$Builder;" "setField"
  "(Landroid/view/autofill/AutofillId;Landroid/service/autofill/Field;)Landroid/service/autofill/Dataset$Builder;"
  :ret :jobject
  :args ((id :jobject) (field :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/service/autofill/Dataset$Builder;" "ids" "Ljava/util/ArrayList;")
      "Ljava/util/ArrayList;"
      "add"
      "(Ljava/lang/Object;)Z"
      id)
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/service/autofill/Dataset$Builder;" "values" "Ljava/util/ArrayList;")
      "Ljava/util/ArrayList;"
      "add"
      "(Ljava/lang/Object;)Z"
      0)
    (return-from method this)))
(defjava "Landroid/service/autofill/Dataset$Builder;" "build" "()Landroid/service/autofill/Dataset;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method
    (when
      (dex-if-nez (dex-iget-boolean this "Landroid/service/autofill/Dataset$Builder;" "built" "Z"))
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalStateException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalStateException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "already built"))
          %new-1)))
    (when
      (dex-if-nez
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/service/autofill/Dataset$Builder;" "ids" "Ljava/util/ArrayList;")
          "Ljava/util/ArrayList;"
          "isEmpty"
          "()Z"))
      (dex-throw
        (let
          ((%new-2 (dex-new-instance "Ljava/lang/IllegalStateException;")))
          (dex-invoke-direct %new-2 "Ljava/lang/IllegalStateException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "at least one value must be set"))
          %new-2)))
    (dex-iput-boolean this "Landroid/service/autofill/Dataset$Builder;" "built" "Z" 1)
    (return-from method
      (let
        ((%new-3 (dex-new-instance "Landroid/service/autofill/Dataset;")))
        (dex-invoke-direct %new-3 "Landroid/service/autofill/Dataset;" "<init>"
          "(Landroid/service/autofill/Dataset$Builder;)V"
          this)
        %new-3))))
(defjava-class "Landroid/service/autofill/Field;" :super "Ljava/lang/Object;" :access
  (:public :final)
  :source "android/service/autofill/Field.java")
(defjava "Landroid/service/autofill/Field;" "<init>" "()V" :ret :void :args
  ()
  :access (:private :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava-class "Landroid/service/autofill/Field$Builder;" :super "Ljava/lang/Object;" :access
  (:public :static :final)
  :source "android/service/autofill/Field.java"
  :outer "Landroid/service/autofill/Field;")
(defjava "Landroid/service/autofill/Field$Builder;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/service/autofill/Field$Builder;" "setValue"
  "(Landroid/view/autofill/AutofillValue;)Landroid/service/autofill/Field$Builder;"
  :ret :jobject
  :args ((value :jobject))
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/service/autofill/Field$Builder;" "setPresentations"
  "(Landroid/service/autofill/Presentations;)Landroid/service/autofill/Field$Builder;"
  :ret :jobject
  :args ((presentations :jobject))
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/service/autofill/Field$Builder;" "build" "()Landroid/service/autofill/Field;" :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/service/autofill/Field;")))
        (dex-invoke-direct %new-1 "Landroid/service/autofill/Field;" "<init>" "()V")
        %new-1))))
(defjava-class "Landroid/service/autofill/FillCallback;" :super "Ljava/lang/Object;" :access
  (:public :final)
  :source "android/service/autofill/FillCallback.java")
(defjava "Landroid/service/autofill/FillCallback;" "<init>" "()V" :ret :void :args
  ()
  :access (:constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/service/autofill/FillCallback;" "onSuccess" "(Landroid/service/autofill/FillResponse;)V"
  :ret :void
  :args ((response :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/service/autofill/FillCallback;" "onFailure" "(Ljava/lang/CharSequence;)V" :ret :void :args
  ((message :jobject))
  :access (:public)
  (block method))
(defjava-class "Landroid/service/autofill/FillContext;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable;")
  :access (:public :final)
  :source "android/service/autofill/FillContext.java")
(defjava-field "Landroid/service/autofill/FillContext;" "requestId" "I" :type :jint :access (:private :final))
(defjava-field "Landroid/service/autofill/FillContext;" "structure" "Landroid/app/assist/AssistStructure;"
  :type :jobject
  :access (:private :final))
(defjava "Landroid/service/autofill/FillContext;" "<init>" "(ILandroid/app/assist/AssistStructure;)V" :ret
  :void :args
  ((request-id :jint) (structure :jobject))
  :access (:constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput this "Landroid/service/autofill/FillContext;" "requestId" "I" request-id)
    (dex-iput-object this "Landroid/service/autofill/FillContext;" "structure"
      "Landroid/app/assist/AssistStructure;"
      structure)))
(defjava "Landroid/service/autofill/FillContext;" "getRequestId" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/service/autofill/FillContext;" "requestId" "I"))))
(defjava "Landroid/service/autofill/FillContext;" "getStructure" "()Landroid/app/assist/AssistStructure;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/service/autofill/FillContext;" "structure"
        "Landroid/app/assist/AssistStructure;"))))
(defjava "Landroid/service/autofill/FillContext;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/service/autofill/FillContext;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret :void :args
  ((dest :jobject) (flags :jint))
  :access (:public)
  (block method (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeValue" "(Ljava/lang/Object;)V" this)))
(defjava-class "Landroid/service/autofill/FillEventHistory;" :super "Ljava/lang/Object;" :access
  (:public :final)
  :source "android/service/autofill/FillEventHistory.java")
(defjava "Landroid/service/autofill/FillEventHistory;" "<init>" "()V" :ret :void :args
  ()
  :access (:constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/service/autofill/FillEventHistory;" "getEvents" "()Ljava/util/List;" :ret :jobject :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava-class "Landroid/service/autofill/FillRequest;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable;")
  :access (:public :final)
  :source "android/service/autofill/FillRequest.java")
(defjava-field "Landroid/service/autofill/FillRequest;" "FLAG_MANUAL_REQUEST" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/service/autofill/FillRequest;" "FLAG_COMPATIBILITY_MODE_REQUEST" "I" :type :jint
  :access (:public :static :final)
  :value 2)
(defjava-field "Landroid/service/autofill/FillRequest;" "id" "I" :type :jint :access (:private :final))
(defjava-field "Landroid/service/autofill/FillRequest;" "flags" "I" :type :jint :access (:private :final))
(defjava-field "Landroid/service/autofill/FillRequest;" "contexts" "Ljava/util/List;" :type :jobject :access
  (:private :final))
(defjava "Landroid/service/autofill/FillRequest;" "<init>" "(ILjava/util/List;I)V" :ret :void :args
  ((id :jint) (contexts :jobject) (flags :jint))
  :access (:constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput this "Landroid/service/autofill/FillRequest;" "id" "I" id)
    (dex-iput-object this "Landroid/service/autofill/FillRequest;" "contexts" "Ljava/util/List;" contexts)
    (dex-iput this "Landroid/service/autofill/FillRequest;" "flags" "I" flags)))
(defjava "Landroid/service/autofill/FillRequest;" "getId" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/service/autofill/FillRequest;" "id" "I"))))
(defjava "Landroid/service/autofill/FillRequest;" "getFillContexts" "()Ljava/util/List;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/service/autofill/FillRequest;" "contexts" "Ljava/util/List;"))))
(defjava "Landroid/service/autofill/FillRequest;" "getClientState" "()Landroid/os/Bundle;" :ret :jobject :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/service/autofill/FillRequest;" "getFlags" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/service/autofill/FillRequest;" "flags" "I"))))
(defjava "Landroid/service/autofill/FillRequest;" "getInlineSuggestionsRequest"
  "()Landroid/view/inputmethod/InlineSuggestionsRequest;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/service/autofill/FillRequest;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/service/autofill/FillRequest;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret :void :args
  ((dest :jobject) (flags :jint))
  :access (:public)
  (block method (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeValue" "(Ljava/lang/Object;)V" this)))
(defjava-class "Landroid/service/autofill/FillResponse;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable;")
  :access (:public :final)
  :source "android/service/autofill/FillResponse.java")
(defjava-field "Landroid/service/autofill/FillResponse;" "datasets" "Ljava/util/ArrayList;" :type :jobject
  :access (:private :final))
(defjava "Landroid/service/autofill/FillResponse;" "<init>"
  "(Landroid/service/autofill/FillResponse$Builder;)V"
  :ret :void
  :args ((b :jobject))
  :access (:private :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/service/autofill/FillResponse;" "datasets" "Ljava/util/ArrayList;"
      (let
        ((%new-1 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "(Ljava/util/Collection;)V"
          (dex-iget-object b "Landroid/service/autofill/FillResponse$Builder;" "datasets"
            "Ljava/util/ArrayList;"))
        %new-1))))
(defjava "Landroid/service/autofill/FillResponse;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/service/autofill/FillResponse;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret :void :args
  ((dest :jobject) (flags :jint))
  :access (:public)
  (block method (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeValue" "(Ljava/lang/Object;)V" this)))
(defjava-class "Landroid/service/autofill/FillResponse$Builder;" :super "Ljava/lang/Object;" :access
  (:public :static :final)
  :source "android/service/autofill/FillResponse.java"
  :outer "Landroid/service/autofill/FillResponse;")
(defjava-field "Landroid/service/autofill/FillResponse$Builder;" "datasets" "Ljava/util/ArrayList;" :type
  :jobject :access
  (:private :final))
(defjava "Landroid/service/autofill/FillResponse$Builder;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/service/autofill/FillResponse$Builder;" "datasets" "Ljava/util/ArrayList;"
      (let
        ((%new-1 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-1))))
(defjava "Landroid/service/autofill/FillResponse$Builder;" "addDataset"
  "(Landroid/service/autofill/Dataset;)Landroid/service/autofill/FillResponse$Builder;"
  :ret :jobject
  :args ((dataset :jobject))
  :access (:public)
  (block method
    (when
      (dex-if-nez dataset)
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/service/autofill/FillResponse$Builder;" "datasets"
          "Ljava/util/ArrayList;")
        "Ljava/util/ArrayList;"
        "add"
        "(Ljava/lang/Object;)Z"
        dataset))
    (return-from method this)))
(defjava "Landroid/service/autofill/FillResponse$Builder;" "setIgnoredIds"
  "([Landroid/view/autofill/AutofillId;)Landroid/service/autofill/FillResponse$Builder;"
  :ret :jobject
  :args ((ids :jarray))
  :access (:public :varargs)
  (block method (return-from method this)))
(defjava "Landroid/service/autofill/FillResponse$Builder;" "setClientState"
  "(Landroid/os/Bundle;)Landroid/service/autofill/FillResponse$Builder;"
  :ret :jobject
  :args ((client-state :jobject))
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/service/autofill/FillResponse$Builder;" "setAuthentication"
  "([Landroid/view/autofill/AutofillId;Landroid/content/IntentSender;Landroid/widget/RemoteViews;)Landroid/service/autofill/FillResponse$Builder;"
  :ret :jobject
  :args ((ids :jarray) (authentication :jobject) (presentation :jobject))
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/service/autofill/FillResponse$Builder;" "setFlags"
  "(I)Landroid/service/autofill/FillResponse$Builder;"
  :ret :jobject
  :args ((flags :jint))
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/service/autofill/FillResponse$Builder;" "build" "()Landroid/service/autofill/FillResponse;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/service/autofill/FillResponse;")))
        (dex-invoke-direct %new-1 "Landroid/service/autofill/FillResponse;" "<init>"
          "(Landroid/service/autofill/FillResponse$Builder;)V"
          this)
        %new-1))))
(defjava-class "Landroid/service/autofill/InlinePresentation;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable;")
  :access (:public :final)
  :source "android/service/autofill/InlinePresentation.java")
(defjava-field "Landroid/service/autofill/InlinePresentation;" "slice" "Landroid/app/slice/Slice;" :type
  :jobject :access
  (:private :final))
(defjava-field "Landroid/service/autofill/InlinePresentation;" "spec"
  "Landroid/widget/inline/InlinePresentationSpec;"
  :type :jobject
  :access (:private :final))
(defjava-field "Landroid/service/autofill/InlinePresentation;" "pinned" "Z" :type :jboolean :access
  (:private :final))
(defjava "Landroid/service/autofill/InlinePresentation;" "<init>"
  "(Landroid/app/slice/Slice;Landroid/widget/inline/InlinePresentationSpec;Z)V"
  :ret :void
  :args ((slice :jobject) (inline-presentation-spec :jobject) (pinned :jboolean))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/service/autofill/InlinePresentation;" "slice" "Landroid/app/slice/Slice;"
      slice)
    (dex-iput-object this "Landroid/service/autofill/InlinePresentation;" "spec"
      "Landroid/widget/inline/InlinePresentationSpec;"
      inline-presentation-spec)
    (dex-iput-boolean this "Landroid/service/autofill/InlinePresentation;" "pinned" "Z" pinned)))
(defjava "Landroid/service/autofill/InlinePresentation;" "getSlice" "()Landroid/app/slice/Slice;" :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/service/autofill/InlinePresentation;" "slice" "Landroid/app/slice/Slice;"))))
(defjava "Landroid/service/autofill/InlinePresentation;" "getInlinePresentationSpec"
  "()Landroid/widget/inline/InlinePresentationSpec;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/service/autofill/InlinePresentation;" "spec"
        "Landroid/widget/inline/InlinePresentationSpec;"))))
(defjava "Landroid/service/autofill/InlinePresentation;" "isPinned" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-boolean this "Landroid/service/autofill/InlinePresentation;" "pinned" "Z"))))
(defjava "Landroid/service/autofill/InlinePresentation;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/service/autofill/InlinePresentation;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret :void
  :args ((dest :jobject) (flags :jint))
  :access (:public)
  (block method (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeValue" "(Ljava/lang/Object;)V" this)))
(defjava-class "Landroid/service/autofill/Presentations;" :super "Ljava/lang/Object;" :access
  (:public :final)
  :source "android/service/autofill/Presentations.java")
(defjava "Landroid/service/autofill/Presentations;" "<init>" "()V" :ret :void :args
  ()
  :access (:private :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava-class "Landroid/service/autofill/Presentations$Builder;" :super "Ljava/lang/Object;" :access
  (:public :static :final)
  :source "android/service/autofill/Presentations.java"
  :outer "Landroid/service/autofill/Presentations;")
(defjava "Landroid/service/autofill/Presentations$Builder;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/service/autofill/Presentations$Builder;" "setMenuPresentation"
  "(Landroid/widget/RemoteViews;)Landroid/service/autofill/Presentations$Builder;"
  :ret :jobject
  :args ((menu-presentation :jobject))
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/service/autofill/Presentations$Builder;" "setInlinePresentation"
  "(Landroid/service/autofill/InlinePresentation;)Landroid/service/autofill/Presentations$Builder;"
  :ret :jobject
  :args ((inline-presentation :jobject))
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/service/autofill/Presentations$Builder;" "setDialogPresentation"
  "(Landroid/widget/RemoteViews;)Landroid/service/autofill/Presentations$Builder;"
  :ret :jobject
  :args ((dialog-presentation :jobject))
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/service/autofill/Presentations$Builder;" "build"
  "()Landroid/service/autofill/Presentations;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/service/autofill/Presentations;")))
        (dex-invoke-direct %new-1 "Landroid/service/autofill/Presentations;" "<init>" "()V")
        %new-1))))
(defjava-class "Landroid/service/autofill/SaveCallback;" :super "Ljava/lang/Object;" :access
  (:public :final)
  :source "android/service/autofill/SaveCallback.java")
(defjava "Landroid/service/autofill/SaveCallback;" "<init>" "()V" :ret :void :args
  ()
  :access (:constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/service/autofill/SaveCallback;" "onSuccess" "()V" :ret :void :args
  ()
  :access (:public)
  (block method))
(defjava "Landroid/service/autofill/SaveCallback;" "onSuccess" "(Landroid/content/IntentSender;)V" :ret :void
  :args ((intent-sender :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/service/autofill/SaveCallback;" "onFailure" "(Ljava/lang/CharSequence;)V" :ret :void :args
  ((message :jobject))
  :access (:public)
  (block method))
(defjava-class "Landroid/service/autofill/SaveRequest;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable;")
  :access (:public :final)
  :source "android/service/autofill/SaveRequest.java")
(defjava-field "Landroid/service/autofill/SaveRequest;" "contexts" "Ljava/util/List;" :type :jobject :access
  (:private :final))
(defjava "Landroid/service/autofill/SaveRequest;" "<init>" "(Ljava/util/List;)V" :ret :void :args
  ((contexts :jobject))
  :access (:constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/service/autofill/SaveRequest;" "contexts" "Ljava/util/List;" contexts)))
(defjava "Landroid/service/autofill/SaveRequest;" "getFillContexts" "()Ljava/util/List;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/service/autofill/SaveRequest;" "contexts" "Ljava/util/List;"))))
(defjava "Landroid/service/autofill/SaveRequest;" "getClientState" "()Landroid/os/Bundle;" :ret :jobject :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/service/autofill/SaveRequest;" "getDatasetIds" "()Ljava/util/List;" :ret :jobject :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/service/autofill/SaveRequest;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/service/autofill/SaveRequest;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret :void :args
  ((dest :jobject) (flags :jint))
  :access (:public)
  (block method (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeValue" "(Ljava/lang/Object;)V" this)))
(defjava-class "Landroid/service/autofill/SavedDatasetsInfo;" :super "Ljava/lang/Object;" :access
  (:public :final)
  :source "android/service/autofill/SavedDatasetsInfo.java")
(defjava-field "Landroid/service/autofill/SavedDatasetsInfo;" "TYPE_OTHER" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "other"))
(defjava-field "Landroid/service/autofill/SavedDatasetsInfo;" "TYPE_PASSWORDS" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "passwords"))
(defjava-field "Landroid/service/autofill/SavedDatasetsInfo;" "type" "Ljava/lang/String;" :type :jstring
  :access (:private :final))
(defjava-field "Landroid/service/autofill/SavedDatasetsInfo;" "count" "I" :type :jint :access
  (:private :final))
(defjava "Landroid/service/autofill/SavedDatasetsInfo;" "<init>" "(Ljava/lang/String;I)V" :ret :void :args
  ((type :jstring) (count :jint))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/service/autofill/SavedDatasetsInfo;" "type" "Ljava/lang/String;" type)
    (dex-iput this "Landroid/service/autofill/SavedDatasetsInfo;" "count" "I" count)))
(defjava "Landroid/service/autofill/SavedDatasetsInfo;" "getType" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/service/autofill/SavedDatasetsInfo;" "type" "Ljava/lang/String;"))))
(defjava "Landroid/service/autofill/SavedDatasetsInfo;" "getCount" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget this "Landroid/service/autofill/SavedDatasetsInfo;" "count" "I"))))
(defjava-class "Landroid/service/autofill/SavedDatasetsInfoCallback;" :super "Ljava/lang/Object;" :access
  (:public :abstract :interface)
  :source "android/service/autofill/SavedDatasetsInfoCallback.java")
(defjava-field "Landroid/service/autofill/SavedDatasetsInfoCallback;" "ERROR_OTHER" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/service/autofill/SavedDatasetsInfoCallback;" "ERROR_UNSUPPORTED" "I" :type :jint
  :access (:public :static :final)
  :value 1)
(defjava-field "Landroid/service/autofill/SavedDatasetsInfoCallback;" "ERROR_NEEDS_USER_ACTION" "I" :type :jint
  :access (:public :static :final)
  :value 2)
(defjava "Landroid/service/autofill/SavedDatasetsInfoCallback;" "onSuccess" "(Ljava/util/Set;)V" :ret :void
  :args ((results :jobject))
  :access (:public :abstract))
(defjava "Landroid/service/autofill/SavedDatasetsInfoCallback;" "onError" "(I)V" :ret :void :args
  ((error :jint))
  :access (:public :abstract))
(defjava-class "Landroid/service/credentials/Action;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable;")
  :access (:public :final)
  :source "android/service/credentials/Action.java")
(defjava-field "Landroid/service/credentials/Action;" "slice" "Landroid/app/slice/Slice;" :type :jobject
  :access (:private :final))
(defjava-field "Landroid/service/credentials/Action;" "CREATOR" "Landroid/os/Parcelable$Creator;" :type
  :jobject :access
  (:public :static :final))
(defjava "Landroid/service/credentials/Action;" "<init>" "(Landroid/app/slice/Slice;)V" :ret :void :args
  ((slice :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/service/credentials/Action;" "slice" "Landroid/app/slice/Slice;" slice)))
(defjava "Landroid/service/credentials/Action;" "getSlice" "()Landroid/app/slice/Slice;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/service/credentials/Action;" "slice" "Landroid/app/slice/Slice;"))))
(defjava "Landroid/service/credentials/Action;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/service/credentials/Action;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret :void :args
  ((dest :jobject) (flags :jint))
  :access (:public)
  (block method (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeValue" "(Ljava/lang/Object;)V" this)))
(defjava "Landroid/service/credentials/Action;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/service/credentials/Action;" "CREATOR" "Landroid/os/Parcelable$Creator;"
      (let
        ((%new-1 (dex-new-instance "Landroid/service/credentials/Action$1;")))
        (dex-invoke-direct %new-1 "Landroid/service/credentials/Action$1;" "<init>" "()V")
        %new-1))))
(defjava-class "Landroid/service/credentials/Action$1;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable$Creator;")
  :source "android/service/credentials/Action.java")
(defjava "Landroid/service/credentials/Action$1;" "<init>" "()V" :ret :void :args
  ()
  :access (:constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/service/credentials/Action$1;" "createFromParcel"
  "(Landroid/os/Parcel;)Landroid/service/credentials/Action;"
  :ret :jobject
  :args ((in :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "Landroid/service/credentials/Action;"
        (dex-invoke-virtual in "Landroid/os/Parcel;" "readValue" "(Ljava/lang/ClassLoader;)Ljava/lang/Object;"
          0)))))
(defjava "Landroid/service/credentials/Action$1;" "newArray" "(I)[Landroid/service/credentials/Action;" :ret
  :jarray :args
  ((size :jint))
  :access (:public)
  (block method (return-from method (dex-new-array "[Landroid/service/credentials/Action;" size))))
(defjava-class "Landroid/service/credentials/BeginCreateCredentialRequest;" :super "Ljava/lang/Object;"
  :interfaces ("Landroid/os/Parcelable;")
  :access (:public)
  :source "android/service/credentials/BeginCreateCredentialRequest.java")
(defjava-field "Landroid/service/credentials/BeginCreateCredentialRequest;" "type" "Ljava/lang/String;" :type
  :jstring :access
  (:private :final))
(defjava-field "Landroid/service/credentials/BeginCreateCredentialRequest;" "data" "Landroid/os/Bundle;" :type
  :jobject :access
  (:private :final))
(defjava-field "Landroid/service/credentials/BeginCreateCredentialRequest;" "callingAppInfo"
  "Landroid/service/credentials/CallingAppInfo;"
  :type :jobject
  :access (:private :final))
(defjava-field "Landroid/service/credentials/BeginCreateCredentialRequest;" "CREATOR"
  "Landroid/os/Parcelable$Creator;"
  :type :jobject
  :access (:public :static :final))
(defjava "Landroid/service/credentials/BeginCreateCredentialRequest;" "<init>"
  "(Ljava/lang/String;Landroid/os/Bundle;Landroid/service/credentials/CallingAppInfo;)V"
  :ret :void
  :args ((type :jstring) (data :jobject) (calling-app-info :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/service/credentials/BeginCreateCredentialRequest;" "type"
      "Ljava/lang/String;"
      type)
    (dex-iput-object this "Landroid/service/credentials/BeginCreateCredentialRequest;" "data"
      "Landroid/os/Bundle;"
      data)
    (dex-iput-object this "Landroid/service/credentials/BeginCreateCredentialRequest;" "callingAppInfo"
      "Landroid/service/credentials/CallingAppInfo;"
      calling-app-info)))
(defjava "Landroid/service/credentials/BeginCreateCredentialRequest;" "<init>"
  "(Ljava/lang/String;Landroid/os/Bundle;)V"
  :ret :void
  :args ((type :jstring) (data :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/service/credentials/BeginCreateCredentialRequest;" "<init>"
      "(Ljava/lang/String;Landroid/os/Bundle;Landroid/service/credentials/CallingAppInfo;)V"
      type
      data
      0)))
(defjava "Landroid/service/credentials/BeginCreateCredentialRequest;" "getCallingAppInfo"
  "()Landroid/service/credentials/CallingAppInfo;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/service/credentials/BeginCreateCredentialRequest;" "callingAppInfo"
        "Landroid/service/credentials/CallingAppInfo;"))))
(defjava "Landroid/service/credentials/BeginCreateCredentialRequest;" "getType" "()Ljava/lang/String;" :ret
  :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/service/credentials/BeginCreateCredentialRequest;" "type"
        "Ljava/lang/String;"))))
(defjava "Landroid/service/credentials/BeginCreateCredentialRequest;" "getData" "()Landroid/os/Bundle;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/service/credentials/BeginCreateCredentialRequest;" "data"
        "Landroid/os/Bundle;"))))
(defjava "Landroid/service/credentials/BeginCreateCredentialRequest;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/service/credentials/BeginCreateCredentialRequest;" "writeToParcel" "(Landroid/os/Parcel;I)V"
  :ret :void
  :args ((dest :jobject) (flags :jint))
  :access (:public)
  (block method (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeValue" "(Ljava/lang/Object;)V" this)))
(defjava "Landroid/service/credentials/BeginCreateCredentialRequest;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/service/credentials/BeginCreateCredentialRequest;" "CREATOR"
      "Landroid/os/Parcelable$Creator;"
      (let
        ((%new-1 (dex-new-instance "Landroid/service/credentials/BeginCreateCredentialRequest$1;")))
        (dex-invoke-direct %new-1 "Landroid/service/credentials/BeginCreateCredentialRequest$1;" "<init>" "()V")
        %new-1))))
(defjava-class "Landroid/service/credentials/BeginCreateCredentialRequest$1;" :super "Ljava/lang/Object;"
  :interfaces ("Landroid/os/Parcelable$Creator;")
  :source "android/service/credentials/BeginCreateCredentialRequest.java")
(defjava "Landroid/service/credentials/BeginCreateCredentialRequest$1;" "<init>" "()V" :ret :void :args
  ()
  :access (:constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/service/credentials/BeginCreateCredentialRequest$1;" "createFromParcel"
  "(Landroid/os/Parcel;)Landroid/service/credentials/BeginCreateCredentialRequest;"
  :ret :jobject
  :args ((in :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "Landroid/service/credentials/BeginCreateCredentialRequest;"
        (dex-invoke-virtual in "Landroid/os/Parcel;" "readValue" "(Ljava/lang/ClassLoader;)Ljava/lang/Object;"
          0)))))
(defjava "Landroid/service/credentials/BeginCreateCredentialRequest$1;" "newArray"
  "(I)[Landroid/service/credentials/BeginCreateCredentialRequest;"
  :ret :jarray
  :args ((size :jint))
  :access (:public)
  (block method
    (return-from method (dex-new-array "[Landroid/service/credentials/BeginCreateCredentialRequest;" size))))
(defjava-class "Landroid/service/credentials/BeginCreateCredentialResponse;" :super "Ljava/lang/Object;"
  :interfaces ("Landroid/os/Parcelable;")
  :access (:public :final)
  :source "android/service/credentials/BeginCreateCredentialResponse.java")
(defjava-field "Landroid/service/credentials/BeginCreateCredentialResponse;" "createEntries" "Ljava/util/List;"
  :type :jobject
  :access (:private :final))
(defjava-field "Landroid/service/credentials/BeginCreateCredentialResponse;" "remoteCreateEntry"
  "Landroid/service/credentials/RemoteEntry;"
  :type :jobject
  :access (:private :final))
(defjava-field "Landroid/service/credentials/BeginCreateCredentialResponse;" "CREATOR"
  "Landroid/os/Parcelable$Creator;"
  :type :jobject
  :access (:public :static :final))
(defjava "Landroid/service/credentials/BeginCreateCredentialResponse;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/service/credentials/BeginCreateCredentialResponse;" "<init>"
      "(Ljava/util/List;Landroid/service/credentials/RemoteEntry;)V"
      (dex-invoke-static "Ljava/util/List;" "of" "()Ljava/util/List;")
      0)))
(defjava "Landroid/service/credentials/BeginCreateCredentialResponse;" "<init>"
  "(Ljava/util/List;Landroid/service/credentials/RemoteEntry;)V"
  :ret :void
  :args ((entries :jobject) (remote :jobject))
  :access (:private :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/service/credentials/BeginCreateCredentialResponse;" "createEntries"
      "Ljava/util/List;"
      entries)
    (dex-iput-object this "Landroid/service/credentials/BeginCreateCredentialResponse;" "remoteCreateEntry"
      "Landroid/service/credentials/RemoteEntry;"
      remote)))
(defjava "Landroid/service/credentials/BeginCreateCredentialResponse;" "getCreateEntries" "()Ljava/util/List;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/service/credentials/BeginCreateCredentialResponse;" "createEntries"
        "Ljava/util/List;"))))
(defjava "Landroid/service/credentials/BeginCreateCredentialResponse;" "getRemoteCreateEntry"
  "()Landroid/service/credentials/RemoteEntry;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/service/credentials/BeginCreateCredentialResponse;" "remoteCreateEntry"
        "Landroid/service/credentials/RemoteEntry;"))))
(defjava "Landroid/service/credentials/BeginCreateCredentialResponse;" "describeContents" "()I" :ret :jint
  :args ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/service/credentials/BeginCreateCredentialResponse;" "writeToParcel"
  "(Landroid/os/Parcel;I)V"
  :ret :void
  :args ((dest :jobject) (flags :jint))
  :access (:public)
  (block method (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeValue" "(Ljava/lang/Object;)V" this)))
(defjava "Landroid/service/credentials/BeginCreateCredentialResponse;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/service/credentials/BeginCreateCredentialResponse;" "CREATOR"
      "Landroid/os/Parcelable$Creator;"
      (let
        ((%new-1 (dex-new-instance "Landroid/service/credentials/BeginCreateCredentialResponse$1;")))
        (dex-invoke-direct %new-1 "Landroid/service/credentials/BeginCreateCredentialResponse$1;" "<init>"
          "()V")
        %new-1))))
(defjava-class "Landroid/service/credentials/BeginCreateCredentialResponse$1;" :super "Ljava/lang/Object;"
  :interfaces ("Landroid/os/Parcelable$Creator;")
  :source "android/service/credentials/BeginCreateCredentialResponse.java")
(defjava "Landroid/service/credentials/BeginCreateCredentialResponse$1;" "<init>" "()V" :ret :void :args
  ()
  :access (:constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/service/credentials/BeginCreateCredentialResponse$1;" "createFromParcel"
  "(Landroid/os/Parcel;)Landroid/service/credentials/BeginCreateCredentialResponse;"
  :ret :jobject
  :args ((in :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "Landroid/service/credentials/BeginCreateCredentialResponse;"
        (dex-invoke-virtual in "Landroid/os/Parcel;" "readValue" "(Ljava/lang/ClassLoader;)Ljava/lang/Object;"
          0)))))
(defjava "Landroid/service/credentials/BeginCreateCredentialResponse$1;" "newArray"
  "(I)[Landroid/service/credentials/BeginCreateCredentialResponse;"
  :ret :jarray
  :args ((size :jint))
  :access (:public)
  (block method
    (return-from method (dex-new-array "[Landroid/service/credentials/BeginCreateCredentialResponse;" size))))
(defjava-class "Landroid/service/credentials/BeginCreateCredentialResponse$Builder;" :super
  "Ljava/lang/Object;"
  :access (:public :static :final)
  :source "android/service/credentials/BeginCreateCredentialResponse.java"
  :outer "Landroid/service/credentials/BeginCreateCredentialResponse;")
(defjava-field "Landroid/service/credentials/BeginCreateCredentialResponse$Builder;" "entries"
  "Ljava/util/List;"
  :type :jobject
  :access (:private :final))
(defjava-field "Landroid/service/credentials/BeginCreateCredentialResponse$Builder;" "remote"
  "Landroid/service/credentials/RemoteEntry;"
  :type :jobject
  :access (:private))
(defjava "Landroid/service/credentials/BeginCreateCredentialResponse$Builder;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/service/credentials/BeginCreateCredentialResponse$Builder;" "entries"
      "Ljava/util/List;"
      (let
        ((%new-1 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-1))))
(defjava "Landroid/service/credentials/BeginCreateCredentialResponse$Builder;" "addCreateEntry"
  "(Landroid/service/credentials/CreateEntry;)Landroid/service/credentials/BeginCreateCredentialResponse$Builder;"
  :ret :jobject
  :args ((create-entry :jobject))
  :access (:public)
  (block method
    (dex-invoke-interface
      (dex-iget-object this "Landroid/service/credentials/BeginCreateCredentialResponse$Builder;" "entries"
        "Ljava/util/List;")
      "Ljava/util/List;"
      "add"
      "(Ljava/lang/Object;)Z"
      create-entry)
    (return-from method this)))
(defjava "Landroid/service/credentials/BeginCreateCredentialResponse$Builder;" "setCreateEntries"
  "(Ljava/util/List;)Landroid/service/credentials/BeginCreateCredentialResponse$Builder;"
  :ret :jobject
  :args ((create-entries :jobject))
  :access (:public)
  (block method
    (dex-invoke-interface
      (dex-iget-object this "Landroid/service/credentials/BeginCreateCredentialResponse$Builder;" "entries"
        "Ljava/util/List;")
      "Ljava/util/List;"
      "clear"
      "()V")
    (dex-invoke-interface
      (dex-iget-object this "Landroid/service/credentials/BeginCreateCredentialResponse$Builder;" "entries"
        "Ljava/util/List;")
      "Ljava/util/List;"
      "addAll"
      "(Ljava/util/Collection;)Z"
      create-entries)
    (return-from method this)))
(defjava "Landroid/service/credentials/BeginCreateCredentialResponse$Builder;" "setRemoteCreateEntry"
  "(Landroid/service/credentials/RemoteEntry;)Landroid/service/credentials/BeginCreateCredentialResponse$Builder;"
  :ret :jobject
  :args ((remote-create-entry :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/service/credentials/BeginCreateCredentialResponse$Builder;" "remote"
      "Landroid/service/credentials/RemoteEntry;"
      remote-create-entry)
    (return-from method this)))
(defjava "Landroid/service/credentials/BeginCreateCredentialResponse$Builder;" "build"
  "()Landroid/service/credentials/BeginCreateCredentialResponse;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/service/credentials/BeginCreateCredentialResponse;")))
        (dex-invoke-direct %new-1 "Landroid/service/credentials/BeginCreateCredentialResponse;" "<init>"
          "(Ljava/util/List;Landroid/service/credentials/RemoteEntry;)V"
          (dex-invoke-static "Ljava/util/List;" "copyOf" "(Ljava/util/Collection;)Ljava/util/List;"
            (dex-iget-object this "Landroid/service/credentials/BeginCreateCredentialResponse$Builder;"
              "entries"
              "Ljava/util/List;"))
          (dex-iget-object this "Landroid/service/credentials/BeginCreateCredentialResponse$Builder;" "remote"
            "Landroid/service/credentials/RemoteEntry;"))
        %new-1))))
(defjava-class "Landroid/service/credentials/BeginGetCredentialOption;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable;")
  :access (:public)
  :source "android/service/credentials/BeginGetCredentialOption.java")
(defjava-field "Landroid/service/credentials/BeginGetCredentialOption;" "id" "Ljava/lang/String;" :type
  :jstring :access
  (:private :final))
(defjava-field "Landroid/service/credentials/BeginGetCredentialOption;" "type" "Ljava/lang/String;" :type
  :jstring :access
  (:private :final))
(defjava-field "Landroid/service/credentials/BeginGetCredentialOption;" "candidateQueryData"
  "Landroid/os/Bundle;"
  :type :jobject
  :access (:private :final))
(defjava-field "Landroid/service/credentials/BeginGetCredentialOption;" "CREATOR"
  "Landroid/os/Parcelable$Creator;"
  :type :jobject
  :access (:public :static :final))
(defjava "Landroid/service/credentials/BeginGetCredentialOption;" "<init>"
  "(Ljava/lang/String;Ljava/lang/String;Landroid/os/Bundle;)V"
  :ret :void
  :args ((id :jstring) (type :jstring) (candidate-query-data :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/service/credentials/BeginGetCredentialOption;" "id" "Ljava/lang/String;" id)
    (dex-iput-object this "Landroid/service/credentials/BeginGetCredentialOption;" "type" "Ljava/lang/String;"
      type)
    (dex-iput-object this "Landroid/service/credentials/BeginGetCredentialOption;" "candidateQueryData"
      "Landroid/os/Bundle;"
      candidate-query-data)))
(defjava "Landroid/service/credentials/BeginGetCredentialOption;" "getId" "()Ljava/lang/String;" :ret :jstring
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/service/credentials/BeginGetCredentialOption;" "id" "Ljava/lang/String;"))))
(defjava "Landroid/service/credentials/BeginGetCredentialOption;" "getType" "()Ljava/lang/String;" :ret
  :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/service/credentials/BeginGetCredentialOption;" "type"
        "Ljava/lang/String;"))))
(defjava "Landroid/service/credentials/BeginGetCredentialOption;" "getCandidateQueryData"
  "()Landroid/os/Bundle;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/service/credentials/BeginGetCredentialOption;" "candidateQueryData"
        "Landroid/os/Bundle;"))))
(defjava "Landroid/service/credentials/BeginGetCredentialOption;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/service/credentials/BeginGetCredentialOption;" "writeToParcel" "(Landroid/os/Parcel;I)V"
  :ret :void
  :args ((dest :jobject) (flags :jint))
  :access (:public)
  (block method (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeValue" "(Ljava/lang/Object;)V" this)))
(defjava "Landroid/service/credentials/BeginGetCredentialOption;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/service/credentials/BeginGetCredentialOption;" "CREATOR"
      "Landroid/os/Parcelable$Creator;"
      (let
        ((%new-1 (dex-new-instance "Landroid/service/credentials/BeginGetCredentialOption$1;")))
        (dex-invoke-direct %new-1 "Landroid/service/credentials/BeginGetCredentialOption$1;" "<init>" "()V")
        %new-1))))
(defjava-class "Landroid/service/credentials/BeginGetCredentialOption$1;" :super "Ljava/lang/Object;"
  :interfaces ("Landroid/os/Parcelable$Creator;")
  :source "android/service/credentials/BeginGetCredentialOption.java")
(defjava "Landroid/service/credentials/BeginGetCredentialOption$1;" "<init>" "()V" :ret :void :args
  ()
  :access (:constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/service/credentials/BeginGetCredentialOption$1;" "createFromParcel"
  "(Landroid/os/Parcel;)Landroid/service/credentials/BeginGetCredentialOption;"
  :ret :jobject
  :args ((in :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "Landroid/service/credentials/BeginGetCredentialOption;"
        (dex-invoke-virtual in "Landroid/os/Parcel;" "readValue" "(Ljava/lang/ClassLoader;)Ljava/lang/Object;"
          0)))))
(defjava "Landroid/service/credentials/BeginGetCredentialOption$1;" "newArray"
  "(I)[Landroid/service/credentials/BeginGetCredentialOption;"
  :ret :jarray
  :args ((size :jint))
  :access (:public)
  (block method
    (return-from method (dex-new-array "[Landroid/service/credentials/BeginGetCredentialOption;" size))))
(defjava-class "Landroid/service/credentials/BeginGetCredentialRequest;" :super "Ljava/lang/Object;"
  :interfaces ("Landroid/os/Parcelable;")
  :access (:public :final)
  :source "android/service/credentials/BeginGetCredentialRequest.java")
(defjava-field "Landroid/service/credentials/BeginGetCredentialRequest;" "options" "Ljava/util/List;" :type
  :jobject :access
  (:private :final))
(defjava-field "Landroid/service/credentials/BeginGetCredentialRequest;" "callingAppInfo"
  "Landroid/service/credentials/CallingAppInfo;"
  :type :jobject
  :access (:private :final))
(defjava-field "Landroid/service/credentials/BeginGetCredentialRequest;" "CREATOR"
  "Landroid/os/Parcelable$Creator;"
  :type :jobject
  :access (:public :static :final))
(defjava "Landroid/service/credentials/BeginGetCredentialRequest;" "<init>"
  "(Ljava/util/List;Landroid/service/credentials/CallingAppInfo;)V"
  :ret :void
  :args ((options :jobject) (info :jobject))
  :access (:private :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/service/credentials/BeginGetCredentialRequest;" "options"
      "Ljava/util/List;"
      options)
    (dex-iput-object this "Landroid/service/credentials/BeginGetCredentialRequest;" "callingAppInfo"
      "Landroid/service/credentials/CallingAppInfo;"
      info)))
(defjava "Landroid/service/credentials/BeginGetCredentialRequest;" "getBeginGetCredentialOptions"
  "()Ljava/util/List;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/service/credentials/BeginGetCredentialRequest;" "options"
        "Ljava/util/List;"))))
(defjava "Landroid/service/credentials/BeginGetCredentialRequest;" "getCallingAppInfo"
  "()Landroid/service/credentials/CallingAppInfo;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/service/credentials/BeginGetCredentialRequest;" "callingAppInfo"
        "Landroid/service/credentials/CallingAppInfo;"))))
(defjava "Landroid/service/credentials/BeginGetCredentialRequest;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/service/credentials/BeginGetCredentialRequest;" "writeToParcel" "(Landroid/os/Parcel;I)V"
  :ret :void
  :args ((dest :jobject) (flags :jint))
  :access (:public)
  (block method (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeValue" "(Ljava/lang/Object;)V" this)))
(defjava "Landroid/service/credentials/BeginGetCredentialRequest;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/service/credentials/BeginGetCredentialRequest;" "CREATOR"
      "Landroid/os/Parcelable$Creator;"
      (let
        ((%new-1 (dex-new-instance "Landroid/service/credentials/BeginGetCredentialRequest$1;")))
        (dex-invoke-direct %new-1 "Landroid/service/credentials/BeginGetCredentialRequest$1;" "<init>" "()V")
        %new-1))))
(defjava-class "Landroid/service/credentials/BeginGetCredentialRequest$1;" :super "Ljava/lang/Object;"
  :interfaces ("Landroid/os/Parcelable$Creator;")
  :source "android/service/credentials/BeginGetCredentialRequest.java")
(defjava "Landroid/service/credentials/BeginGetCredentialRequest$1;" "<init>" "()V" :ret :void :args
  ()
  :access (:constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/service/credentials/BeginGetCredentialRequest$1;" "createFromParcel"
  "(Landroid/os/Parcel;)Landroid/service/credentials/BeginGetCredentialRequest;"
  :ret :jobject
  :args ((in :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "Landroid/service/credentials/BeginGetCredentialRequest;"
        (dex-invoke-virtual in "Landroid/os/Parcel;" "readValue" "(Ljava/lang/ClassLoader;)Ljava/lang/Object;"
          0)))))
(defjava "Landroid/service/credentials/BeginGetCredentialRequest$1;" "newArray"
  "(I)[Landroid/service/credentials/BeginGetCredentialRequest;"
  :ret :jarray
  :args ((size :jint))
  :access (:public)
  (block method
    (return-from method (dex-new-array "[Landroid/service/credentials/BeginGetCredentialRequest;" size))))
(defjava-class "Landroid/service/credentials/BeginGetCredentialRequest$Builder;" :super "Ljava/lang/Object;"
  :access (:public :static :final)
  :source "android/service/credentials/BeginGetCredentialRequest.java"
  :outer "Landroid/service/credentials/BeginGetCredentialRequest;")
(defjava-field "Landroid/service/credentials/BeginGetCredentialRequest$Builder;" "options" "Ljava/util/List;"
  :type :jobject
  :access (:private :final))
(defjava-field "Landroid/service/credentials/BeginGetCredentialRequest$Builder;" "callingAppInfo"
  "Landroid/service/credentials/CallingAppInfo;"
  :type :jobject
  :access (:private))
(defjava "Landroid/service/credentials/BeginGetCredentialRequest$Builder;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/service/credentials/BeginGetCredentialRequest$Builder;" "options"
      "Ljava/util/List;"
      (let
        ((%new-1 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-1))))
(defjava "Landroid/service/credentials/BeginGetCredentialRequest$Builder;" "setCallingAppInfo"
  "(Landroid/service/credentials/CallingAppInfo;)Landroid/service/credentials/BeginGetCredentialRequest$Builder;"
  :ret :jobject
  :args ((calling-app-info :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/service/credentials/BeginGetCredentialRequest$Builder;" "callingAppInfo"
      "Landroid/service/credentials/CallingAppInfo;"
      calling-app-info)
    (return-from method this)))
(defjava "Landroid/service/credentials/BeginGetCredentialRequest$Builder;" "addBeginGetCredentialOption"
  "(Landroid/service/credentials/BeginGetCredentialOption;)Landroid/service/credentials/BeginGetCredentialRequest$Builder;"
  :ret :jobject
  :args ((option :jobject))
  :access (:public)
  (block method
    (dex-invoke-interface
      (dex-iget-object this "Landroid/service/credentials/BeginGetCredentialRequest$Builder;" "options"
        "Ljava/util/List;")
      "Ljava/util/List;"
      "add"
      "(Ljava/lang/Object;)Z"
      option)
    (return-from method this)))
(defjava "Landroid/service/credentials/BeginGetCredentialRequest$Builder;" "setBeginGetCredentialOptions"
  "(Ljava/util/List;)Landroid/service/credentials/BeginGetCredentialRequest$Builder;"
  :ret :jobject
  :args ((get-begin-credential-options :jobject))
  :access (:public)
  (block method
    (dex-invoke-interface
      (dex-iget-object this "Landroid/service/credentials/BeginGetCredentialRequest$Builder;" "options"
        "Ljava/util/List;")
      "Ljava/util/List;"
      "clear"
      "()V")
    (dex-invoke-interface
      (dex-iget-object this "Landroid/service/credentials/BeginGetCredentialRequest$Builder;" "options"
        "Ljava/util/List;")
      "Ljava/util/List;"
      "addAll"
      "(Ljava/util/Collection;)Z"
      get-begin-credential-options)
    (return-from method this)))
(defjava "Landroid/service/credentials/BeginGetCredentialRequest$Builder;" "build"
  "()Landroid/service/credentials/BeginGetCredentialRequest;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/service/credentials/BeginGetCredentialRequest;")))
        (dex-invoke-direct %new-1 "Landroid/service/credentials/BeginGetCredentialRequest;" "<init>"
          "(Ljava/util/List;Landroid/service/credentials/CallingAppInfo;)V"
          (dex-invoke-static "Ljava/util/List;" "copyOf" "(Ljava/util/Collection;)Ljava/util/List;"
            (dex-iget-object this "Landroid/service/credentials/BeginGetCredentialRequest$Builder;" "options"
              "Ljava/util/List;"))
          (dex-iget-object this "Landroid/service/credentials/BeginGetCredentialRequest$Builder;"
            "callingAppInfo"
            "Landroid/service/credentials/CallingAppInfo;"))
        %new-1))))
(defjava-class "Landroid/service/credentials/BeginGetCredentialResponse;" :super "Ljava/lang/Object;"
  :interfaces ("Landroid/os/Parcelable;")
  :access (:public :final)
  :source "android/service/credentials/BeginGetCredentialResponse.java")
(defjava-field "Landroid/service/credentials/BeginGetCredentialResponse;" "credentialEntries"
  "Ljava/util/List;"
  :type :jobject
  :access (:private :final))
(defjava-field "Landroid/service/credentials/BeginGetCredentialResponse;" "actions" "Ljava/util/List;" :type
  :jobject :access
  (:private :final))
(defjava-field "Landroid/service/credentials/BeginGetCredentialResponse;" "authenticationActions"
  "Ljava/util/List;"
  :type :jobject
  :access (:private :final))
(defjava-field "Landroid/service/credentials/BeginGetCredentialResponse;" "remoteCredentialEntry"
  "Landroid/service/credentials/RemoteEntry;"
  :type :jobject
  :access (:private :final))
(defjava-field "Landroid/service/credentials/BeginGetCredentialResponse;" "CREATOR"
  "Landroid/os/Parcelable$Creator;"
  :type :jobject
  :access (:public :static :final))
(defjava "Landroid/service/credentials/BeginGetCredentialResponse;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/service/credentials/BeginGetCredentialResponse;" "<init>"
      "(Ljava/util/List;Ljava/util/List;Ljava/util/List;Landroid/service/credentials/RemoteEntry;)V"
      (dex-invoke-static "Ljava/util/List;" "of" "()Ljava/util/List;")
      (dex-invoke-static "Ljava/util/List;" "of" "()Ljava/util/List;")
      (dex-invoke-static "Ljava/util/List;" "of" "()Ljava/util/List;")
      0)))
(defjava "Landroid/service/credentials/BeginGetCredentialResponse;" "<init>"
  "(Ljava/util/List;Ljava/util/List;Ljava/util/List;Landroid/service/credentials/RemoteEntry;)V"
  :ret :void
  :args ((entries :jobject) (actions :jobject) (authentication-actions :jobject) (remote :jobject))
  :access (:private :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/service/credentials/BeginGetCredentialResponse;" "credentialEntries"
      "Ljava/util/List;"
      entries)
    (dex-iput-object this "Landroid/service/credentials/BeginGetCredentialResponse;" "actions"
      "Ljava/util/List;"
      actions)
    (dex-iput-object this "Landroid/service/credentials/BeginGetCredentialResponse;" "authenticationActions"
      "Ljava/util/List;"
      authentication-actions)
    (dex-iput-object this "Landroid/service/credentials/BeginGetCredentialResponse;" "remoteCredentialEntry"
      "Landroid/service/credentials/RemoteEntry;"
      remote)))
(defjava "Landroid/service/credentials/BeginGetCredentialResponse;" "getCredentialEntries" "()Ljava/util/List;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/service/credentials/BeginGetCredentialResponse;" "credentialEntries"
        "Ljava/util/List;"))))
(defjava "Landroid/service/credentials/BeginGetCredentialResponse;" "getActions" "()Ljava/util/List;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/service/credentials/BeginGetCredentialResponse;" "actions"
        "Ljava/util/List;"))))
(defjava "Landroid/service/credentials/BeginGetCredentialResponse;" "getAuthenticationActions"
  "()Ljava/util/List;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/service/credentials/BeginGetCredentialResponse;" "authenticationActions"
        "Ljava/util/List;"))))
(defjava "Landroid/service/credentials/BeginGetCredentialResponse;" "getRemoteCredentialEntry"
  "()Landroid/service/credentials/RemoteEntry;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/service/credentials/BeginGetCredentialResponse;" "remoteCredentialEntry"
        "Landroid/service/credentials/RemoteEntry;"))))
(defjava "Landroid/service/credentials/BeginGetCredentialResponse;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/service/credentials/BeginGetCredentialResponse;" "writeToParcel" "(Landroid/os/Parcel;I)V"
  :ret :void
  :args ((dest :jobject) (flags :jint))
  :access (:public)
  (block method (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeValue" "(Ljava/lang/Object;)V" this)))
(defjava "Landroid/service/credentials/BeginGetCredentialResponse;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/service/credentials/BeginGetCredentialResponse;" "CREATOR"
      "Landroid/os/Parcelable$Creator;"
      (let
        ((%new-1 (dex-new-instance "Landroid/service/credentials/BeginGetCredentialResponse$1;")))
        (dex-invoke-direct %new-1 "Landroid/service/credentials/BeginGetCredentialResponse$1;" "<init>" "()V")
        %new-1))))
(defjava-class "Landroid/service/credentials/BeginGetCredentialResponse$1;" :super "Ljava/lang/Object;"
  :interfaces ("Landroid/os/Parcelable$Creator;")
  :source "android/service/credentials/BeginGetCredentialResponse.java")
(defjava "Landroid/service/credentials/BeginGetCredentialResponse$1;" "<init>" "()V" :ret :void :args
  ()
  :access (:constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/service/credentials/BeginGetCredentialResponse$1;" "createFromParcel"
  "(Landroid/os/Parcel;)Landroid/service/credentials/BeginGetCredentialResponse;"
  :ret :jobject
  :args ((in :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "Landroid/service/credentials/BeginGetCredentialResponse;"
        (dex-invoke-virtual in "Landroid/os/Parcel;" "readValue" "(Ljava/lang/ClassLoader;)Ljava/lang/Object;"
          0)))))
(defjava "Landroid/service/credentials/BeginGetCredentialResponse$1;" "newArray"
  "(I)[Landroid/service/credentials/BeginGetCredentialResponse;"
  :ret :jarray
  :args ((size :jint))
  :access (:public)
  (block method
    (return-from method (dex-new-array "[Landroid/service/credentials/BeginGetCredentialResponse;" size))))
(defjava-class "Landroid/service/credentials/BeginGetCredentialResponse$Builder;" :super "Ljava/lang/Object;"
  :access (:public :static :final)
  :source "android/service/credentials/BeginGetCredentialResponse.java"
  :outer "Landroid/service/credentials/BeginGetCredentialResponse;")
(defjava-field "Landroid/service/credentials/BeginGetCredentialResponse$Builder;" "entries" "Ljava/util/List;"
  :type :jobject
  :access (:private :final))
(defjava-field "Landroid/service/credentials/BeginGetCredentialResponse$Builder;" "actions" "Ljava/util/List;"
  :type :jobject
  :access (:private :final))
(defjava-field "Landroid/service/credentials/BeginGetCredentialResponse$Builder;" "authenticationActions"
  "Ljava/util/List;"
  :type :jobject
  :access (:private :final))
(defjava-field "Landroid/service/credentials/BeginGetCredentialResponse$Builder;" "remote"
  "Landroid/service/credentials/RemoteEntry;"
  :type :jobject
  :access (:private))
(defjava "Landroid/service/credentials/BeginGetCredentialResponse$Builder;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/service/credentials/BeginGetCredentialResponse$Builder;" "entries"
      "Ljava/util/List;"
      (let
        ((%new-1 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-1))
    (dex-iput-object this "Landroid/service/credentials/BeginGetCredentialResponse$Builder;" "actions"
      "Ljava/util/List;"
      (let
        ((%new-2 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-2 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-2))
    (dex-iput-object this "Landroid/service/credentials/BeginGetCredentialResponse$Builder;"
      "authenticationActions"
      "Ljava/util/List;"
      (let
        ((%new-3 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-3 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-3))))
(defjava "Landroid/service/credentials/BeginGetCredentialResponse$Builder;" "addCredentialEntry"
  "(Landroid/service/credentials/CredentialEntry;)Landroid/service/credentials/BeginGetCredentialResponse$Builder;"
  :ret :jobject
  :args ((credential-entry :jobject))
  :access (:public)
  (block method
    (dex-invoke-interface
      (dex-iget-object this "Landroid/service/credentials/BeginGetCredentialResponse$Builder;" "entries"
        "Ljava/util/List;")
      "Ljava/util/List;"
      "add"
      "(Ljava/lang/Object;)Z"
      credential-entry)
    (return-from method this)))
(defjava "Landroid/service/credentials/BeginGetCredentialResponse$Builder;" "addAction"
  "(Landroid/service/credentials/Action;)Landroid/service/credentials/BeginGetCredentialResponse$Builder;"
  :ret :jobject
  :args ((action :jobject))
  :access (:public)
  (block method
    (dex-invoke-interface
      (dex-iget-object this "Landroid/service/credentials/BeginGetCredentialResponse$Builder;" "actions"
        "Ljava/util/List;")
      "Ljava/util/List;"
      "add"
      "(Ljava/lang/Object;)Z"
      action)
    (return-from method this)))
(defjava "Landroid/service/credentials/BeginGetCredentialResponse$Builder;" "addAuthenticationAction"
  "(Landroid/service/credentials/Action;)Landroid/service/credentials/BeginGetCredentialResponse$Builder;"
  :ret :jobject
  :args ((authentication-action :jobject))
  :access (:public)
  (block method
    (dex-invoke-interface
      (dex-iget-object this "Landroid/service/credentials/BeginGetCredentialResponse$Builder;"
        "authenticationActions"
        "Ljava/util/List;")
      "Ljava/util/List;"
      "add"
      "(Ljava/lang/Object;)Z"
      authentication-action)
    (return-from method this)))
(defjava "Landroid/service/credentials/BeginGetCredentialResponse$Builder;" "setRemoteCredentialEntry"
  "(Landroid/service/credentials/RemoteEntry;)Landroid/service/credentials/BeginGetCredentialResponse$Builder;"
  :ret :jobject
  :args ((remote-credential-entry :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/service/credentials/BeginGetCredentialResponse$Builder;" "remote"
      "Landroid/service/credentials/RemoteEntry;"
      remote-credential-entry)
    (return-from method this)))
(defjava "Landroid/service/credentials/BeginGetCredentialResponse$Builder;" "build"
  "()Landroid/service/credentials/BeginGetCredentialResponse;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/service/credentials/BeginGetCredentialResponse;")))
        (dex-invoke-direct %new-1 "Landroid/service/credentials/BeginGetCredentialResponse;" "<init>"
          "(Ljava/util/List;Ljava/util/List;Ljava/util/List;Landroid/service/credentials/RemoteEntry;)V"
          (dex-invoke-static "Ljava/util/List;" "copyOf" "(Ljava/util/Collection;)Ljava/util/List;"
            (dex-iget-object this "Landroid/service/credentials/BeginGetCredentialResponse$Builder;" "entries"
              "Ljava/util/List;"))
          (dex-invoke-static "Ljava/util/List;" "copyOf" "(Ljava/util/Collection;)Ljava/util/List;"
            (dex-iget-object this "Landroid/service/credentials/BeginGetCredentialResponse$Builder;" "actions"
              "Ljava/util/List;"))
          (dex-invoke-static "Ljava/util/List;" "copyOf" "(Ljava/util/Collection;)Ljava/util/List;"
            (dex-iget-object this "Landroid/service/credentials/BeginGetCredentialResponse$Builder;"
              "authenticationActions"
              "Ljava/util/List;"))
          (dex-iget-object this "Landroid/service/credentials/BeginGetCredentialResponse$Builder;" "remote"
            "Landroid/service/credentials/RemoteEntry;"))
        %new-1))))
(defjava-class "Landroid/service/credentials/CallingAppInfo;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable;")
  :access (:public :final)
  :source "android/service/credentials/CallingAppInfo.java")
(defjava-field "Landroid/service/credentials/CallingAppInfo;" "packageName" "Ljava/lang/String;" :type :jstring
  :access (:private :final))
(defjava-field "Landroid/service/credentials/CallingAppInfo;" "origin" "Ljava/lang/String;" :type :jstring
  :access (:private :final))
(defjava-field "Landroid/service/credentials/CallingAppInfo;" "signingInfo" "Landroid/content/pm/SigningInfo;"
  :type :jobject
  :access (:private :final))
(defjava-field "Landroid/service/credentials/CallingAppInfo;" "CREATOR" "Landroid/os/Parcelable$Creator;" :type
  :jobject :access
  (:public :static :final))
(defjava "Landroid/service/credentials/CallingAppInfo;" "<init>"
  "(Ljava/lang/String;Landroid/content/pm/SigningInfo;)V"
  :ret :void
  :args ((package-name :jstring) (signing-info :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/service/credentials/CallingAppInfo;" "<init>"
      "(Ljava/lang/String;Landroid/content/pm/SigningInfo;Ljava/lang/String;)V"
      package-name
      signing-info
      0)))
(defjava "Landroid/service/credentials/CallingAppInfo;" "<init>"
  "(Ljava/lang/String;Landroid/content/pm/SigningInfo;Ljava/lang/String;)V"
  :ret :void
  :args ((package-name :jstring) (signing-info :jobject) (origin :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/service/credentials/CallingAppInfo;" "packageName" "Ljava/lang/String;"
      package-name)
    (dex-iput-object this "Landroid/service/credentials/CallingAppInfo;" "signingInfo"
      "Landroid/content/pm/SigningInfo;"
      signing-info)
    (dex-iput-object this "Landroid/service/credentials/CallingAppInfo;" "origin" "Ljava/lang/String;" origin)))
(defjava "Landroid/service/credentials/CallingAppInfo;" "getPackageName" "()Ljava/lang/String;" :ret :jstring
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/service/credentials/CallingAppInfo;" "packageName" "Ljava/lang/String;"))))
(defjava "Landroid/service/credentials/CallingAppInfo;" "getSigningInfo" "()Landroid/content/pm/SigningInfo;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/service/credentials/CallingAppInfo;" "signingInfo"
        "Landroid/content/pm/SigningInfo;"))))
(defjava "Landroid/service/credentials/CallingAppInfo;" "getOrigin" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/service/credentials/CallingAppInfo;" "origin" "Ljava/lang/String;"))))
(defjava "Landroid/service/credentials/CallingAppInfo;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/service/credentials/CallingAppInfo;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret :void
  :args ((dest :jobject) (flags :jint))
  :access (:public)
  (block method (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeValue" "(Ljava/lang/Object;)V" this)))
(defjava "Landroid/service/credentials/CallingAppInfo;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/service/credentials/CallingAppInfo;" "CREATOR" "Landroid/os/Parcelable$Creator;"
      (let
        ((%new-1 (dex-new-instance "Landroid/service/credentials/CallingAppInfo$1;")))
        (dex-invoke-direct %new-1 "Landroid/service/credentials/CallingAppInfo$1;" "<init>" "()V")
        %new-1))))
(defjava-class "Landroid/service/credentials/CallingAppInfo$1;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable$Creator;")
  :source "android/service/credentials/CallingAppInfo.java")
(defjava "Landroid/service/credentials/CallingAppInfo$1;" "<init>" "()V" :ret :void :args
  ()
  :access (:constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/service/credentials/CallingAppInfo$1;" "createFromParcel"
  "(Landroid/os/Parcel;)Landroid/service/credentials/CallingAppInfo;"
  :ret :jobject
  :args ((in :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "Landroid/service/credentials/CallingAppInfo;"
        (dex-invoke-virtual in "Landroid/os/Parcel;" "readValue" "(Ljava/lang/ClassLoader;)Ljava/lang/Object;"
          0)))))
(defjava "Landroid/service/credentials/CallingAppInfo$1;" "newArray"
  "(I)[Landroid/service/credentials/CallingAppInfo;"
  :ret :jarray
  :args ((size :jint))
  :access (:public)
  (block method (return-from method (dex-new-array "[Landroid/service/credentials/CallingAppInfo;" size))))
(defjava-class "Landroid/service/credentials/ClearCredentialStateRequest;" :super "Ljava/lang/Object;"
  :interfaces ("Landroid/os/Parcelable;")
  :access (:public :final)
  :source "android/service/credentials/ClearCredentialStateRequest.java")
(defjava-field "Landroid/service/credentials/ClearCredentialStateRequest;" "callingAppInfo"
  "Landroid/service/credentials/CallingAppInfo;"
  :type :jobject
  :access (:private :final))
(defjava-field "Landroid/service/credentials/ClearCredentialStateRequest;" "data" "Landroid/os/Bundle;" :type
  :jobject :access
  (:private :final))
(defjava-field "Landroid/service/credentials/ClearCredentialStateRequest;" "CREATOR"
  "Landroid/os/Parcelable$Creator;"
  :type :jobject
  :access (:public :static :final))
(defjava "Landroid/service/credentials/ClearCredentialStateRequest;" "<init>"
  "(Landroid/service/credentials/CallingAppInfo;Landroid/os/Bundle;)V"
  :ret :void
  :args ((calling-app-info :jobject) (data :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/service/credentials/ClearCredentialStateRequest;" "callingAppInfo"
      "Landroid/service/credentials/CallingAppInfo;"
      calling-app-info)
    (dex-iput-object this "Landroid/service/credentials/ClearCredentialStateRequest;" "data"
      "Landroid/os/Bundle;"
      data)))
(defjava "Landroid/service/credentials/ClearCredentialStateRequest;" "getCallingAppInfo"
  "()Landroid/service/credentials/CallingAppInfo;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/service/credentials/ClearCredentialStateRequest;" "callingAppInfo"
        "Landroid/service/credentials/CallingAppInfo;"))))
(defjava "Landroid/service/credentials/ClearCredentialStateRequest;" "getData" "()Landroid/os/Bundle;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/service/credentials/ClearCredentialStateRequest;" "data"
        "Landroid/os/Bundle;"))))
(defjava "Landroid/service/credentials/ClearCredentialStateRequest;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/service/credentials/ClearCredentialStateRequest;" "writeToParcel" "(Landroid/os/Parcel;I)V"
  :ret :void
  :args ((dest :jobject) (flags :jint))
  :access (:public)
  (block method (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeValue" "(Ljava/lang/Object;)V" this)))
(defjava "Landroid/service/credentials/ClearCredentialStateRequest;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/service/credentials/ClearCredentialStateRequest;" "CREATOR"
      "Landroid/os/Parcelable$Creator;"
      (let
        ((%new-1 (dex-new-instance "Landroid/service/credentials/ClearCredentialStateRequest$1;")))
        (dex-invoke-direct %new-1 "Landroid/service/credentials/ClearCredentialStateRequest$1;" "<init>" "()V")
        %new-1))))
(defjava-class "Landroid/service/credentials/ClearCredentialStateRequest$1;" :super "Ljava/lang/Object;"
  :interfaces ("Landroid/os/Parcelable$Creator;")
  :source "android/service/credentials/ClearCredentialStateRequest.java")
(defjava "Landroid/service/credentials/ClearCredentialStateRequest$1;" "<init>" "()V" :ret :void :args
  ()
  :access (:constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/service/credentials/ClearCredentialStateRequest$1;" "createFromParcel"
  "(Landroid/os/Parcel;)Landroid/service/credentials/ClearCredentialStateRequest;"
  :ret :jobject
  :args ((in :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "Landroid/service/credentials/ClearCredentialStateRequest;"
        (dex-invoke-virtual in "Landroid/os/Parcel;" "readValue" "(Ljava/lang/ClassLoader;)Ljava/lang/Object;"
          0)))))
(defjava "Landroid/service/credentials/ClearCredentialStateRequest$1;" "newArray"
  "(I)[Landroid/service/credentials/ClearCredentialStateRequest;"
  :ret :jarray
  :args ((size :jint))
  :access (:public)
  (block method
    (return-from method (dex-new-array "[Landroid/service/credentials/ClearCredentialStateRequest;" size))))
(defjava-class "Landroid/service/credentials/CreateCredentialRequest;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable;")
  :access (:public :final)
  :source "android/service/credentials/CreateCredentialRequest.java")
(defjava-field "Landroid/service/credentials/CreateCredentialRequest;" "callingAppInfo"
  "Landroid/service/credentials/CallingAppInfo;"
  :type :jobject
  :access (:private :final))
(defjava-field "Landroid/service/credentials/CreateCredentialRequest;" "type" "Ljava/lang/String;" :type
  :jstring :access
  (:private :final))
(defjava-field "Landroid/service/credentials/CreateCredentialRequest;" "data" "Landroid/os/Bundle;" :type
  :jobject :access
  (:private :final))
(defjava-field "Landroid/service/credentials/CreateCredentialRequest;" "CREATOR"
  "Landroid/os/Parcelable$Creator;"
  :type :jobject
  :access (:public :static :final))
(defjava "Landroid/service/credentials/CreateCredentialRequest;" "<init>"
  "(Landroid/service/credentials/CallingAppInfo;Ljava/lang/String;Landroid/os/Bundle;)V"
  :ret :void
  :args ((calling-app-info :jobject) (type :jstring) (data :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/service/credentials/CreateCredentialRequest;" "callingAppInfo"
      "Landroid/service/credentials/CallingAppInfo;"
      calling-app-info)
    (dex-iput-object this "Landroid/service/credentials/CreateCredentialRequest;" "type" "Ljava/lang/String;"
      type)
    (dex-iput-object this "Landroid/service/credentials/CreateCredentialRequest;" "data" "Landroid/os/Bundle;"
      data)))
(defjava "Landroid/service/credentials/CreateCredentialRequest;" "getCallingAppInfo"
  "()Landroid/service/credentials/CallingAppInfo;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/service/credentials/CreateCredentialRequest;" "callingAppInfo"
        "Landroid/service/credentials/CallingAppInfo;"))))
(defjava "Landroid/service/credentials/CreateCredentialRequest;" "getType" "()Ljava/lang/String;" :ret :jstring
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/service/credentials/CreateCredentialRequest;" "type" "Ljava/lang/String;"))))
(defjava "Landroid/service/credentials/CreateCredentialRequest;" "getData" "()Landroid/os/Bundle;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/service/credentials/CreateCredentialRequest;" "data"
        "Landroid/os/Bundle;"))))
(defjava "Landroid/service/credentials/CreateCredentialRequest;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/service/credentials/CreateCredentialRequest;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret
  :void :args
  ((dest :jobject) (flags :jint))
  :access (:public)
  (block method (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeValue" "(Ljava/lang/Object;)V" this)))
(defjava "Landroid/service/credentials/CreateCredentialRequest;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/service/credentials/CreateCredentialRequest;" "CREATOR"
      "Landroid/os/Parcelable$Creator;"
      (let
        ((%new-1 (dex-new-instance "Landroid/service/credentials/CreateCredentialRequest$1;")))
        (dex-invoke-direct %new-1 "Landroid/service/credentials/CreateCredentialRequest$1;" "<init>" "()V")
        %new-1))))
(defjava-class "Landroid/service/credentials/CreateCredentialRequest$1;" :super "Ljava/lang/Object;"
  :interfaces ("Landroid/os/Parcelable$Creator;")
  :source "android/service/credentials/CreateCredentialRequest.java")
(defjava "Landroid/service/credentials/CreateCredentialRequest$1;" "<init>" "()V" :ret :void :args
  ()
  :access (:constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/service/credentials/CreateCredentialRequest$1;" "createFromParcel"
  "(Landroid/os/Parcel;)Landroid/service/credentials/CreateCredentialRequest;"
  :ret :jobject
  :args ((in :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "Landroid/service/credentials/CreateCredentialRequest;"
        (dex-invoke-virtual in "Landroid/os/Parcel;" "readValue" "(Ljava/lang/ClassLoader;)Ljava/lang/Object;"
          0)))))
(defjava "Landroid/service/credentials/CreateCredentialRequest$1;" "newArray"
  "(I)[Landroid/service/credentials/CreateCredentialRequest;"
  :ret :jarray
  :args ((size :jint))
  :access (:public)
  (block method
    (return-from method (dex-new-array "[Landroid/service/credentials/CreateCredentialRequest;" size))))
(defjava-class "Landroid/service/credentials/CreateEntry;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable;")
  :access (:public :final)
  :source "android/service/credentials/CreateEntry.java")
(defjava-field "Landroid/service/credentials/CreateEntry;" "slice" "Landroid/app/slice/Slice;" :type :jobject
  :access (:private :final))
(defjava-field "Landroid/service/credentials/CreateEntry;" "CREATOR" "Landroid/os/Parcelable$Creator;" :type
  :jobject :access
  (:public :static :final))
(defjava "Landroid/service/credentials/CreateEntry;" "<init>" "(Landroid/app/slice/Slice;)V" :ret :void :args
  ((slice :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/service/credentials/CreateEntry;" "slice" "Landroid/app/slice/Slice;" slice)))
(defjava "Landroid/service/credentials/CreateEntry;" "getSlice" "()Landroid/app/slice/Slice;" :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/service/credentials/CreateEntry;" "slice" "Landroid/app/slice/Slice;"))))
(defjava "Landroid/service/credentials/CreateEntry;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/service/credentials/CreateEntry;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret :void :args
  ((dest :jobject) (flags :jint))
  :access (:public)
  (block method (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeValue" "(Ljava/lang/Object;)V" this)))
(defjava "Landroid/service/credentials/CreateEntry;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/service/credentials/CreateEntry;" "CREATOR" "Landroid/os/Parcelable$Creator;"
      (let
        ((%new-1 (dex-new-instance "Landroid/service/credentials/CreateEntry$1;")))
        (dex-invoke-direct %new-1 "Landroid/service/credentials/CreateEntry$1;" "<init>" "()V")
        %new-1))))
(defjava-class "Landroid/service/credentials/CreateEntry$1;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable$Creator;")
  :source "android/service/credentials/CreateEntry.java")
(defjava "Landroid/service/credentials/CreateEntry$1;" "<init>" "()V" :ret :void :args
  ()
  :access (:constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/service/credentials/CreateEntry$1;" "createFromParcel"
  "(Landroid/os/Parcel;)Landroid/service/credentials/CreateEntry;"
  :ret :jobject
  :args ((in :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "Landroid/service/credentials/CreateEntry;"
        (dex-invoke-virtual in "Landroid/os/Parcel;" "readValue" "(Ljava/lang/ClassLoader;)Ljava/lang/Object;"
          0)))))
(defjava "Landroid/service/credentials/CreateEntry$1;" "newArray"
  "(I)[Landroid/service/credentials/CreateEntry;"
  :ret :jarray
  :args ((size :jint))
  :access (:public)
  (block method (return-from method (dex-new-array "[Landroid/service/credentials/CreateEntry;" size))))
(defjava-class "Landroid/service/credentials/CredentialEntry;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable;")
  :access (:public :final)
  :source "android/service/credentials/CredentialEntry.java")
(defjava-field "Landroid/service/credentials/CredentialEntry;" "optionId" "Ljava/lang/String;" :type :jstring
  :access (:private :final))
(defjava-field "Landroid/service/credentials/CredentialEntry;" "type" "Ljava/lang/String;" :type :jstring
  :access (:private :final))
(defjava-field "Landroid/service/credentials/CredentialEntry;" "slice" "Landroid/app/slice/Slice;" :type
  :jobject :access
  (:private :final))
(defjava-field "Landroid/service/credentials/CredentialEntry;" "CREATOR" "Landroid/os/Parcelable$Creator;"
  :type :jobject
  :access (:public :static :final))
(defjava "Landroid/service/credentials/CredentialEntry;" "<init>"
  "(Ljava/lang/String;Ljava/lang/String;Landroid/app/slice/Slice;)V"
  :ret :void
  :args ((begin-get-credential-option-id :jstring) (type :jstring) (slice :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/service/credentials/CredentialEntry;" "optionId" "Ljava/lang/String;"
      begin-get-credential-option-id)
    (dex-iput-object this "Landroid/service/credentials/CredentialEntry;" "type" "Ljava/lang/String;" type)
    (dex-iput-object this "Landroid/service/credentials/CredentialEntry;" "slice" "Landroid/app/slice/Slice;"
      slice)))
(defjava "Landroid/service/credentials/CredentialEntry;" "<init>"
  "(Landroid/service/credentials/BeginGetCredentialOption;Landroid/app/slice/Slice;)V"
  :ret :void
  :args ((begin-get-credential-option :jobject) (slice :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/service/credentials/CredentialEntry;" "<init>"
      "(Ljava/lang/String;Ljava/lang/String;Landroid/app/slice/Slice;)V"
      (dex-invoke-virtual begin-get-credential-option "Landroid/service/credentials/BeginGetCredentialOption;"
        "getId"
        "()Ljava/lang/String;")
      (dex-invoke-virtual begin-get-credential-option "Landroid/service/credentials/BeginGetCredentialOption;"
        "getType"
        "()Ljava/lang/String;")
      slice)))
(defjava "Landroid/service/credentials/CredentialEntry;" "getBeginGetCredentialOptionId" "()Ljava/lang/String;"
  :ret :jstring
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/service/credentials/CredentialEntry;" "optionId" "Ljava/lang/String;"))))
(defjava "Landroid/service/credentials/CredentialEntry;" "getType" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/service/credentials/CredentialEntry;" "type" "Ljava/lang/String;"))))
(defjava "Landroid/service/credentials/CredentialEntry;" "getSlice" "()Landroid/app/slice/Slice;" :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/service/credentials/CredentialEntry;" "slice" "Landroid/app/slice/Slice;"))))
(defjava "Landroid/service/credentials/CredentialEntry;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/service/credentials/CredentialEntry;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret :void
  :args ((dest :jobject) (flags :jint))
  :access (:public)
  (block method (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeValue" "(Ljava/lang/Object;)V" this)))
(defjava "Landroid/service/credentials/CredentialEntry;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/service/credentials/CredentialEntry;" "CREATOR"
      "Landroid/os/Parcelable$Creator;"
      (let
        ((%new-1 (dex-new-instance "Landroid/service/credentials/CredentialEntry$1;")))
        (dex-invoke-direct %new-1 "Landroid/service/credentials/CredentialEntry$1;" "<init>" "()V")
        %new-1))))
(defjava-class "Landroid/service/credentials/CredentialEntry$1;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable$Creator;")
  :source "android/service/credentials/CredentialEntry.java")
(defjava "Landroid/service/credentials/CredentialEntry$1;" "<init>" "()V" :ret :void :args
  ()
  :access (:constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/service/credentials/CredentialEntry$1;" "createFromParcel"
  "(Landroid/os/Parcel;)Landroid/service/credentials/CredentialEntry;"
  :ret :jobject
  :args ((in :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "Landroid/service/credentials/CredentialEntry;"
        (dex-invoke-virtual in "Landroid/os/Parcel;" "readValue" "(Ljava/lang/ClassLoader;)Ljava/lang/Object;"
          0)))))
(defjava "Landroid/service/credentials/CredentialEntry$1;" "newArray"
  "(I)[Landroid/service/credentials/CredentialEntry;"
  :ret :jarray
  :args ((size :jint))
  :access (:public)
  (block method (return-from method (dex-new-array "[Landroid/service/credentials/CredentialEntry;" size))))
(defjava-class "Landroid/service/credentials/CredentialProviderService;" :super "Landroid/app/Service;" :access
  (:public :abstract)
  :source "android/service/credentials/CredentialProviderService.java")
(defjava-field "Landroid/service/credentials/CredentialProviderService;" "SERVICE_INTERFACE"
  "Ljava/lang/String;"
  :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "android.service.credentials.CredentialProviderService"))
(defjava-field "Landroid/service/credentials/CredentialProviderService;" "SERVICE_META_DATA"
  "Ljava/lang/String;"
  :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "android.credentials.provider"))
(defjava-field "Landroid/service/credentials/CredentialProviderService;" "EXTRA_GET_CREDENTIAL_REQUEST"
  "Ljava/lang/String;"
  :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "android.service.credentials.extra.GET_CREDENTIAL_REQUEST"))
(defjava-field "Landroid/service/credentials/CredentialProviderService;" "EXTRA_CREATE_CREDENTIAL_REQUEST"
  "Ljava/lang/String;"
  :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "android.service.credentials.extra.CREATE_CREDENTIAL_REQUEST"))
(defjava "Landroid/service/credentials/CredentialProviderService;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Landroid/app/Service;" "<init>" "()V")))
(defjava "Landroid/service/credentials/CredentialProviderService;" "onCreate" "()V" :ret :void :args
  ()
  :access (:public)
  (block method (dex-invoke-super this "Landroid/app/Service;" "onCreate" "()V")))
(defjava "Landroid/service/credentials/CredentialProviderService;" "onBind"
  "(Landroid/content/Intent;)Landroid/os/IBinder;"
  :ret :jobject
  :args ((intent :jobject))
  :access (:public :final)
  (block method (return-from method 0)))
(defjava "Landroid/service/credentials/CredentialProviderService;" "onBeginGetCredential"
  "(Landroid/service/credentials/BeginGetCredentialRequest;Landroid/os/CancellationSignal;Landroid/os/OutcomeReceiver;)V"
  :ret :void
  :args ((request :jobject) (cancellation-signal :jobject) (callback :jobject))
  :access (:public :abstract))
(defjava "Landroid/service/credentials/CredentialProviderService;" "onBeginCreateCredential"
  "(Landroid/service/credentials/BeginCreateCredentialRequest;Landroid/os/CancellationSignal;Landroid/os/OutcomeReceiver;)V"
  :ret :void
  :args ((request :jobject) (cancellation-signal :jobject) (callback :jobject))
  :access (:public :abstract))
(defjava "Landroid/service/credentials/CredentialProviderService;" "onClearCredentialState"
  "(Landroid/service/credentials/ClearCredentialStateRequest;Landroid/os/CancellationSignal;Landroid/os/OutcomeReceiver;)V"
  :ret :void
  :args ((request :jobject) (cancellation-signal :jobject) (callback :jobject))
  :access (:public :abstract))
(defjava-class "Landroid/service/credentials/GetCredentialRequest;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable;")
  :access (:public :final)
  :source "android/service/credentials/GetCredentialRequest.java")
(defjava-field "Landroid/service/credentials/GetCredentialRequest;" "callingAppInfo"
  "Landroid/service/credentials/CallingAppInfo;"
  :type :jobject
  :access (:private :final))
(defjava-field "Landroid/service/credentials/GetCredentialRequest;" "options" "Ljava/util/List;" :type :jobject
  :access (:private :final))
(defjava-field "Landroid/service/credentials/GetCredentialRequest;" "CREATOR" "Landroid/os/Parcelable$Creator;"
  :type :jobject
  :access (:public :static :final))
(defjava "Landroid/service/credentials/GetCredentialRequest;" "<init>"
  "(Landroid/service/credentials/CallingAppInfo;Ljava/util/List;)V"
  :ret :void
  :args ((calling-app-info :jobject) (credential-options :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/service/credentials/GetCredentialRequest;" "callingAppInfo"
      "Landroid/service/credentials/CallingAppInfo;"
      calling-app-info)
    (dex-iput-object this "Landroid/service/credentials/GetCredentialRequest;" "options" "Ljava/util/List;"
      credential-options)))
(defjava "Landroid/service/credentials/GetCredentialRequest;" "getCallingAppInfo"
  "()Landroid/service/credentials/CallingAppInfo;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/service/credentials/GetCredentialRequest;" "callingAppInfo"
        "Landroid/service/credentials/CallingAppInfo;"))))
(defjava "Landroid/service/credentials/GetCredentialRequest;" "getCredentialOptions" "()Ljava/util/List;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/service/credentials/GetCredentialRequest;" "options" "Ljava/util/List;"))))
(defjava "Landroid/service/credentials/GetCredentialRequest;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/service/credentials/GetCredentialRequest;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret
  :void :args
  ((dest :jobject) (flags :jint))
  :access (:public)
  (block method (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeValue" "(Ljava/lang/Object;)V" this)))
(defjava "Landroid/service/credentials/GetCredentialRequest;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/service/credentials/GetCredentialRequest;" "CREATOR"
      "Landroid/os/Parcelable$Creator;"
      (let
        ((%new-1 (dex-new-instance "Landroid/service/credentials/GetCredentialRequest$1;")))
        (dex-invoke-direct %new-1 "Landroid/service/credentials/GetCredentialRequest$1;" "<init>" "()V")
        %new-1))))
(defjava-class "Landroid/service/credentials/GetCredentialRequest$1;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable$Creator;")
  :source "android/service/credentials/GetCredentialRequest.java")
(defjava "Landroid/service/credentials/GetCredentialRequest$1;" "<init>" "()V" :ret :void :args
  ()
  :access (:constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/service/credentials/GetCredentialRequest$1;" "createFromParcel"
  "(Landroid/os/Parcel;)Landroid/service/credentials/GetCredentialRequest;"
  :ret :jobject
  :args ((in :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "Landroid/service/credentials/GetCredentialRequest;"
        (dex-invoke-virtual in "Landroid/os/Parcel;" "readValue" "(Ljava/lang/ClassLoader;)Ljava/lang/Object;"
          0)))))
(defjava "Landroid/service/credentials/GetCredentialRequest$1;" "newArray"
  "(I)[Landroid/service/credentials/GetCredentialRequest;"
  :ret :jarray
  :args ((size :jint))
  :access (:public)
  (block method
    (return-from method (dex-new-array "[Landroid/service/credentials/GetCredentialRequest;" size))))
(defjava-class "Landroid/service/credentials/RemoteEntry;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable;")
  :access (:public :final)
  :source "android/service/credentials/RemoteEntry.java")
(defjava-field "Landroid/service/credentials/RemoteEntry;" "slice" "Landroid/app/slice/Slice;" :type :jobject
  :access (:private :final))
(defjava-field "Landroid/service/credentials/RemoteEntry;" "CREATOR" "Landroid/os/Parcelable$Creator;" :type
  :jobject :access
  (:public :static :final))
(defjava "Landroid/service/credentials/RemoteEntry;" "<init>" "(Landroid/app/slice/Slice;)V" :ret :void :args
  ((slice :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/service/credentials/RemoteEntry;" "slice" "Landroid/app/slice/Slice;" slice)))
(defjava "Landroid/service/credentials/RemoteEntry;" "getSlice" "()Landroid/app/slice/Slice;" :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/service/credentials/RemoteEntry;" "slice" "Landroid/app/slice/Slice;"))))
(defjava "Landroid/service/credentials/RemoteEntry;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/service/credentials/RemoteEntry;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret :void :args
  ((dest :jobject) (flags :jint))
  :access (:public)
  (block method (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeValue" "(Ljava/lang/Object;)V" this)))
(defjava "Landroid/service/credentials/RemoteEntry;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/service/credentials/RemoteEntry;" "CREATOR" "Landroid/os/Parcelable$Creator;"
      (let
        ((%new-1 (dex-new-instance "Landroid/service/credentials/RemoteEntry$1;")))
        (dex-invoke-direct %new-1 "Landroid/service/credentials/RemoteEntry$1;" "<init>" "()V")
        %new-1))))
(defjava-class "Landroid/service/credentials/RemoteEntry$1;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable$Creator;")
  :source "android/service/credentials/RemoteEntry.java")
(defjava "Landroid/service/credentials/RemoteEntry$1;" "<init>" "()V" :ret :void :args
  ()
  :access (:constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/service/credentials/RemoteEntry$1;" "createFromParcel"
  "(Landroid/os/Parcel;)Landroid/service/credentials/RemoteEntry;"
  :ret :jobject
  :args ((in :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "Landroid/service/credentials/RemoteEntry;"
        (dex-invoke-virtual in "Landroid/os/Parcel;" "readValue" "(Ljava/lang/ClassLoader;)Ljava/lang/Object;"
          0)))))
(defjava "Landroid/service/credentials/RemoteEntry$1;" "newArray"
  "(I)[Landroid/service/credentials/RemoteEntry;"
  :ret :jarray
  :args ((size :jint))
  :access (:public)
  (block method (return-from method (dex-new-array "[Landroid/service/credentials/RemoteEntry;" size))))
(defjava-class "Landroid/service/media/MediaBrowserService;" :super "Landroid/app/Service;" :access
  (:public :abstract)
  :source "android/service/media/MediaBrowserService.java")
(defjava-field "Landroid/service/media/MediaBrowserService;" "SERVICE_INTERFACE" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.media.browse.MediaBrowserService"))
(defjava-field "Landroid/service/media/MediaBrowserService;" "sessionToken"
  "Landroid/media/session/MediaSession$Token;"
  :type :jobject
  :access (:private))
(defjava "Landroid/service/media/MediaBrowserService;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Landroid/app/Service;" "<init>" "()V")))
(defjava "Landroid/service/media/MediaBrowserService;" "onCreate" "()V" :ret :void :args
  ()
  :access (:public)
  (block method (dex-invoke-super this "Landroid/app/Service;" "onCreate" "()V")))
(defjava "Landroid/service/media/MediaBrowserService;" "onBind"
  "(Landroid/content/Intent;)Landroid/os/IBinder;"
  :ret :jobject
  :args ((intent :jobject))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/service/media/MediaBrowserService;" "onGetRoot"
  "(Ljava/lang/String;ILandroid/os/Bundle;)Landroid/service/media/MediaBrowserService$BrowserRoot;"
  :ret :jobject
  :args ((client-package-name :jstring) (client-uid :jint) (root-hints :jobject))
  :access (:public :abstract))
(defjava "Landroid/service/media/MediaBrowserService;" "onLoadChildren"
  "(Ljava/lang/String;Landroid/service/media/MediaBrowserService$Result;)V"
  :ret :void
  :args ((parent-id :jstring) (result :jobject))
  :access (:public :abstract))
(defjava "Landroid/service/media/MediaBrowserService;" "onLoadChildren"
  "(Ljava/lang/String;Landroid/service/media/MediaBrowserService$Result;Landroid/os/Bundle;)V"
  :ret :void
  :args ((parent-id :jstring) (result :jobject) (options :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/service/media/MediaBrowserService;" "onLoadChildren"
      "(Ljava/lang/String;Landroid/service/media/MediaBrowserService$Result;)V"
      parent-id
      result)))
(defjava "Landroid/service/media/MediaBrowserService;" "onLoadItem"
  "(Ljava/lang/String;Landroid/service/media/MediaBrowserService$Result;)V"
  :ret :void
  :args ((item-id :jstring) (result :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual result "Landroid/service/media/MediaBrowserService$Result;" "sendResult"
      "(Ljava/lang/Object;)V"
      0)))
(defjava "Landroid/service/media/MediaBrowserService;" "setSessionToken"
  "(Landroid/media/session/MediaSession$Token;)V"
  :ret :void
  :args ((token :jobject))
  :access (:public)
  (block method
    (when
      (dex-if-eqz token)
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "Session token may not be null."))
          %new-1)))
    (when
      (dex-if-nez
        (dex-iget-object this "Landroid/service/media/MediaBrowserService;" "sessionToken"
          "Landroid/media/session/MediaSession$Token;"))
      (dex-throw
        (let
          ((%new-2 (dex-new-instance "Ljava/lang/IllegalStateException;")))
          (dex-invoke-direct %new-2 "Ljava/lang/IllegalStateException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "The session token has already been set."))
          %new-2)))
    (dex-iput-object this "Landroid/service/media/MediaBrowserService;" "sessionToken"
      "Landroid/media/session/MediaSession$Token;"
      token)))
(defjava "Landroid/service/media/MediaBrowserService;" "getSessionToken"
  "()Landroid/media/session/MediaSession$Token;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/service/media/MediaBrowserService;" "sessionToken"
        "Landroid/media/session/MediaSession$Token;"))))
(defjava "Landroid/service/media/MediaBrowserService;" "getBrowserRootHints" "()Landroid/os/Bundle;" :ret
  :jobject :args
  ()
  :access (:public :final)
  (block method
    (dex-throw
      (let
        ((%new-1 (dex-new-instance "Ljava/lang/IllegalStateException;")))
        (dex-invoke-direct %new-1 "Ljava/lang/IllegalStateException;" "<init>" "(Ljava/lang/String;)V"
          (dex-const-string "This should be called inside of onGetRoot or onLoadChildren or onLoadItem methods"))
        %new-1))))
(defjava "Landroid/service/media/MediaBrowserService;" "getCurrentBrowserInfo"
  "()Landroid/media/session/MediaSessionManager$RemoteUserInfo;"
  :ret :jobject
  :args ()
  :access (:public :final)
  (block method
    (dex-throw
      (let
        ((%new-1 (dex-new-instance "Ljava/lang/IllegalStateException;")))
        (dex-invoke-direct %new-1 "Ljava/lang/IllegalStateException;" "<init>" "(Ljava/lang/String;)V"
          (dex-const-string "This should be called inside of onGetRoot or onLoadChildren or onLoadItem methods"))
        %new-1))))
(defjava "Landroid/service/media/MediaBrowserService;" "notifyChildrenChanged" "(Ljava/lang/String;)V" :ret
  :void :args
  ((parent-id :jstring))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/service/media/MediaBrowserService;" "notifyChildrenChanged"
      "(Ljava/lang/String;Landroid/os/Bundle;)V"
      parent-id
      0)))
(defjava "Landroid/service/media/MediaBrowserService;" "notifyChildrenChanged"
  "(Ljava/lang/String;Landroid/os/Bundle;)V"
  :ret :void
  :args ((parent-id :jstring) (options :jobject))
  :access (:public)
  (block method
    (when
      (dex-if-eqz parent-id)
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "parentId cannot be null in notifyChildrenChanged"))
          %new-1)))))
(defjava-class "Landroid/service/media/MediaBrowserService$BrowserRoot;" :super "Ljava/lang/Object;" :access
  (:public :static :final)
  :source "android/service/media/MediaBrowserService.java"
  :outer "Landroid/service/media/MediaBrowserService;")
(defjava-field "Landroid/service/media/MediaBrowserService$BrowserRoot;" "EXTRA_RECENT" "Ljava/lang/String;"
  :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "android.service.media.extra.RECENT"))
(defjava-field "Landroid/service/media/MediaBrowserService$BrowserRoot;" "EXTRA_OFFLINE" "Ljava/lang/String;"
  :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "android.service.media.extra.OFFLINE"))
(defjava-field "Landroid/service/media/MediaBrowserService$BrowserRoot;" "EXTRA_SUGGESTED" "Ljava/lang/String;"
  :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "android.service.media.extra.SUGGESTED"))
(defjava-field "Landroid/service/media/MediaBrowserService$BrowserRoot;" "rootId" "Ljava/lang/String;" :type
  :jstring :access
  (:private :final))
(defjava-field "Landroid/service/media/MediaBrowserService$BrowserRoot;" "extras" "Landroid/os/Bundle;" :type
  :jobject :access
  (:private :final))
(defjava "Landroid/service/media/MediaBrowserService$BrowserRoot;" "<init>"
  "(Ljava/lang/String;Landroid/os/Bundle;)V"
  :ret :void
  :args ((root-id :jstring) (extras :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (when
      (dex-if-eqz root-id)
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "The root id in BrowserRoot cannot be null. Use null for BrowserRoot instead."))
          %new-1)))
    (dex-iput-object this "Landroid/service/media/MediaBrowserService$BrowserRoot;" "rootId"
      "Ljava/lang/String;"
      root-id)
    (dex-iput-object this "Landroid/service/media/MediaBrowserService$BrowserRoot;" "extras"
      "Landroid/os/Bundle;"
      extras)))
(defjava "Landroid/service/media/MediaBrowserService$BrowserRoot;" "getRootId" "()Ljava/lang/String;" :ret
  :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/service/media/MediaBrowserService$BrowserRoot;" "rootId"
        "Ljava/lang/String;"))))
(defjava "Landroid/service/media/MediaBrowserService$BrowserRoot;" "getExtras" "()Landroid/os/Bundle;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/service/media/MediaBrowserService$BrowserRoot;" "extras"
        "Landroid/os/Bundle;"))))
(defjava-class "Landroid/service/media/MediaBrowserService$Result;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/service/media/MediaBrowserService.java"
  :outer "Landroid/service/media/MediaBrowserService;")
(defjava-field "Landroid/service/media/MediaBrowserService$Result;" "this$0"
  "Landroid/service/media/MediaBrowserService;"
  :type :jobject
  :access (:final :synthetic))
(defjava-field "Landroid/service/media/MediaBrowserService$Result;" "debug" "Ljava/lang/Object;" :type :jobject
  :access (:private :final))
(defjava-field "Landroid/service/media/MediaBrowserService$Result;" "detached" "Z" :type :jboolean :access
  (:private))
(defjava-field "Landroid/service/media/MediaBrowserService$Result;" "sent" "Z" :type :jboolean :access
  (:private))
(defjava "Landroid/service/media/MediaBrowserService$Result;" "<init>"
  "(Landroid/service/media/MediaBrowserService;Ljava/lang/Object;)V"
  :ret :void
  :args ((%outer :jobject) (debug :jobject))
  :access (:constructor)
  (block method
    (dex-iput-object this "Landroid/service/media/MediaBrowserService$Result;" "this$0"
      "Landroid/service/media/MediaBrowserService;"
      %outer)
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/service/media/MediaBrowserService$Result;" "debug" "Ljava/lang/Object;"
      debug)))
(defjava "Landroid/service/media/MediaBrowserService$Result;" "sendResult" "(Ljava/lang/Object;)V" :ret :void
  :args ((result :jobject))
  :access (:public)
  (block method
    (when
      (dex-if-nez (dex-iget-boolean this "Landroid/service/media/MediaBrowserService$Result;" "sent" "Z"))
      (dex-throw
        (let
          ((%new-2 (dex-new-instance "Ljava/lang/IllegalStateException;")))
          (dex-invoke-direct %new-2 "Ljava/lang/IllegalStateException;" "<init>" "(Ljava/lang/String;)V"
            (let
              ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
              (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string "sendResult() called twice for: "))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/Object;)Ljava/lang/StringBuilder;"
                (dex-iget-object this "Landroid/service/media/MediaBrowserService$Result;" "debug"
                  "Ljava/lang/Object;"))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
          %new-2)))
    (dex-iput-boolean this "Landroid/service/media/MediaBrowserService$Result;" "sent" "Z" 1)))
(defjava "Landroid/service/media/MediaBrowserService$Result;" "detach" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (when
      (dex-if-nez (dex-iget-boolean this "Landroid/service/media/MediaBrowserService$Result;" "detached" "Z"))
      (dex-throw
        (let
          ((%new-2 (dex-new-instance "Ljava/lang/IllegalStateException;")))
          (dex-invoke-direct %new-2 "Ljava/lang/IllegalStateException;" "<init>" "(Ljava/lang/String;)V"
            (let
              ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
              (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string "detach() called when detach() had already been called for: "))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/Object;)Ljava/lang/StringBuilder;"
                (dex-iget-object this "Landroid/service/media/MediaBrowserService$Result;" "debug"
                  "Ljava/lang/Object;"))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
          %new-2)))
    (when
      (dex-if-nez (dex-iget-boolean this "Landroid/service/media/MediaBrowserService$Result;" "sent" "Z"))
      (dex-throw
        (let
          ((%new-4 (dex-new-instance "Ljava/lang/IllegalStateException;")))
          (dex-invoke-direct %new-4 "Ljava/lang/IllegalStateException;" "<init>" "(Ljava/lang/String;)V"
            (let
              ((%builder-3 (dex-new-instance "Ljava/lang/StringBuilder;")))
              (dex-invoke-direct %builder-3 "Ljava/lang/StringBuilder;" "<init>" "()V")
              (dex-invoke-virtual %builder-3 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string "detach() called when sendResult() had already been called for: "))
              (dex-invoke-virtual %builder-3 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/Object;)Ljava/lang/StringBuilder;"
                (dex-iget-object this "Landroid/service/media/MediaBrowserService$Result;" "debug"
                  "Ljava/lang/Object;"))
              (dex-invoke-virtual %builder-3 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
          %new-4)))
    (dex-iput-boolean this "Landroid/service/media/MediaBrowserService$Result;" "detached" "Z" 1)))
(defjava-class "Landroid/service/notification/StatusBarNotification;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/service/notification/StatusBarNotification.java")
(defjava "Landroid/service/notification/StatusBarNotification;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/service/notification/StatusBarNotification;" "getId" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
