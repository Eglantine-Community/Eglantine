;;;; org-w3c.lisp - Java classes of org-w3c, their methods' bodies in DEX constructs (tools/dexpar/jsrc.java).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; From ScarletNX's src/android/framework, commit 0f2475458 [SCARLETNX-ANDROID] [DEXFMT] [DEX039].
;;;; The forms are tools/dexpar's; dex-* names the Dalvik instruction each operation is. An initial
;;;; import: nothing reads these forms yet; the test android_java_read reads them as Lisp.

(in-package :os.android)

(defjava-class "Lorg/w3c/dom/Document;" :foreign 1)
(defjava-todo "Lorg/w3c/dom/Document;" "getDocumentElement" "()Lorg/w3c/dom/Element;" :ret :jobject :args ())
(defjava-class "Lorg/w3c/dom/Element;" :foreign 1)
(defjava-todo "Lorg/w3c/dom/Element;" "getAttribute" "(Ljava/lang/String;)Ljava/lang/String;" :ret :jstring
  :args ((a0 :jstring)))
(defjava-todo "Lorg/w3c/dom/Element;" "getFirstChild" "()Lorg/w3c/dom/Node;" :ret :jobject :args ())
(defjava-todo "Lorg/w3c/dom/Element;" "getTagName" "()Ljava/lang/String;" :ret :jstring :args ())
(defjava-todo "Lorg/w3c/dom/Element;" "getTextContent" "()Ljava/lang/String;" :ret :jstring :args ())
(defjava-class "Lorg/w3c/dom/Node;" :foreign 1)
(defjava-todo "Lorg/w3c/dom/Node;" "getNextSibling" "()Lorg/w3c/dom/Node;" :ret :jobject :args ())
