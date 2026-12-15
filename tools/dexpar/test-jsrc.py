#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""test-jsrc: jsrc.java on Java sources this test writes (a field, a constant, a constructor, a for-each with continue,
a compound assignment, a switch, a lambda, an inner class, an enum, a widening and a native method), its forms checked;
then ctil reads every file it wrote.

Usage: test-jsrc.py JAVA [CTIL]   (JAVA: a JDK 21 or later's java; CTIL: ctil, for the read)"""
import pathlib
import re
import subprocess
import sys
import tempfile

HERE = pathlib.Path(__file__).resolve().parent

SOURCE = """package p;
public class Shapes {
    static final int K = 3;
    int count;
    public Shapes(int c) { count = c; }
    public int sum(int[] xs) {
        int s = 0;
        for (int x : xs) { if (x < 0) continue; s += x; }
        return s;
    }
    public String label(int k) {
        switch (k) { case 1: return "one"; case 2: return "two"; default: return "many"; }
    }
    public Runnable task(int n) { return () -> count = n; }
    public native long open(String path);
    class Inner { int get() { return count; } }
    enum Mode { A, B }
    long widen(int a) { return a + 1L; }
}
"""

EXPECT = [
    '(defjava-class "Lp/Shapes;" :super "Ljava/lang/Object;" :access (:public) :source "p/Shapes.java")',
    '(defjava-field "Lp/Shapes;" "K" "I" :type :jint :access (:static :final) :value 3)',
    '(defjava-todo "Lp/Shapes;" "open" "(Ljava/lang/String;)J" :ret :jlong :args ((path :jstring)) '
    ':access (:public :native))',
    '(defjava "Lp/Shapes;" "<init>" "(I)V" :ret :void :args ((c :jint)) :access (:public :constructor) '
    '(block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V") '
    '(dex-iput this "Lp/Shapes;" "count" "I" c)))',
    '(setq s (dex-add-int s x))',
    '(unless (dex-if-lt %i-4 (dex-array-length %array-3)) (return-from break-1))',
    '(when (dex-if-ltz x) (return-from continue-',
    '(dex-sparse-switch %switch-2 ((1) case-3) ((2) case-4) (:default case-5))',
    '(dex-invoke-custom "Ljava/lang/Runnable;" "run" "()V" (:invoke-direct "Lp/Shapes;" "lambda$task$0" "(I)V") this n)',
    '(defjava "Lp/Shapes;" "lambda$task$0" "(I)V" :ret :void :args ((n :jint)) :access (:private :synthetic)',
    '(return-from method (dex-add-long (dex-int-to-long a) 1))',
    '(defjava-field "Lp/Shapes$Inner;" "this$0" "Lp/Shapes;" :type :jobject :access (:final :synthetic))',
    '(dex-iget (dex-iget-object this "Lp/Shapes$Inner;" "this$0" "Lp/Shapes;") "Lp/Shapes;" "count" "I")',
    '"<init>" "(Lp/Shapes;)V"',
    '(defjava "Lp/Shapes$Mode;" "values" "()[Lp/Shapes$Mode;"',
    '"<init>" "(Ljava/lang/String;I)V"',
    '(defjava-todo "Ljava/lang/Object;" "<init>" "()V" :ret :void :args ())',
]


def main():
    if len(sys.argv) < 2:
        print(__doc__)
        return 2
    java, ctil = sys.argv[1], (sys.argv[2] if len(sys.argv) > 2 else None)
    fails = []
    with tempfile.TemporaryDirectory() as tmp:
        tmp = pathlib.Path(tmp)
        (tmp / "src/p").mkdir(parents=True)
        (tmp / "src/p/Shapes.java").write_text(SOURCE)
        r = subprocess.run([java, str(HERE / "jsrc.java"), "--out", str(tmp / "out"), "--source", "a test",
                            str(tmp / "src")], capture_output=True, text=True)
        if r.returncode:
            fails.append(f"jsrc failed ({r.returncode}): {r.stdout[-500:]} {r.stderr[-1500:]}")
        else:
            text = " ".join(f.read_text() for f in sorted((tmp / "out").glob("*.lisp")))
            flat = re.sub(r"\s+", " ", text).replace("( ", "(").replace(" )", ")")
            for e in EXPECT:
                if e not in flat:
                    fails.append(f"no {e}")
            if "dex-todo" in flat:
                fails.append("a dex-todo: " + flat[flat.index("dex-todo") - 200:flat.index("dex-todo") + 60])
            if ctil:
                files = [str(f) for f in sorted((tmp / "out").glob("*.lisp"))]
                r = subprocess.run([ctil, "--read", *files], capture_output=True, text=True)
                if r.returncode:
                    fails.append(f"ctil --read: {r.stderr.strip()[:500]}")
        (tmp / "bad/q").mkdir(parents=True)
        (tmp / "bad/q/Bad.java").write_text("package q; class Bad { int f() { return undefined; } }\n")
        r = subprocess.run([java, str(HERE / "jsrc.java"), "--out", str(tmp / "bad-out"), str(tmp / "bad")],
                           capture_output=True, text=True)
        if r.returncode != 1 or "the sources must compile" not in r.stderr:
            fails.append(f"a source that does not compile: rc {r.returncode}, stderr {r.stderr.strip()[-300:]!r}")
    for f in fails:
        print("FAIL:", f)
    print("PASS" if not fails else f"{len(fails)} failures")
    return 1 if fails else 0


if __name__ == "__main__":
    sys.exit(main())
