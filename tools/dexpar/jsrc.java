// SPDX-License-Identifier: GPL-3.0-or-later
// jsrc.java - Java sources (ScarletNX's Android framework) as Lisp: each class, field and method, and each method's
// body in the DEX constructs that run it (tools/dexpar).
//
// Usage: java tools/dexpar/jsrc.java [--out DIR] [--source TEXT] [--release N] SRCDIR
//
// javac (the JDK's own parser and attribution: com.sun.source, javax.lang.model) reads every .java under SRCDIR, so
// each name resolves to its class and each type to its DEX descriptor [DEXFMT]. The output is one Lisp file for each
// top-level library (javax, org-apache, snx, ...; android by its second package: android-app, android-view, ...):
//
//   (defjava-class "Lp/C;" :super "Lp/S;" :interfaces (...) :access (...) :source "p/C.java")
//   (defjava-field "Lp/C;" "name" "I" :type :jint :access (...) [:value N])
//   (defjava "Lp/C;" "name" "(I)V" :ret :void :args ((x :jint)) :access (...) BODY...)
//   (defjava-todo "Lp/C;" "name" "(J)V" :ret :void :args ((a0 :jlong)) [:access (:native ...)])
//
// A defjava's BODY runs the method as the Dalvik instructions of its compiled form would [DEX039]: values are DEX
// register values (an int, a long, the bits of a float or a double, a reference whose 0 is null, a boolean as 0 or
// 1), and each operation is the instruction that javac and d8 make of it, written (dex-MNEMONIC ...): dex-add-int,
// dex-iget-object, dex-invoke-virtual, dex-new-instance, dex-check-cast, dex-monitor-enter, dex-throw,
// dex-invoke-custom (a lambda, made a synthetic method as javac makes it), and so on. Control flow is Lisp's
// (if, loop, block, tagbody); a condition is a dex-if-* test. A method that the sources only call (the JDK's, a
// library's) and a native one are defjava-todo stubs, left for the hooks. What this does not translate yet is a
// (dex-todo "WHAT") form, counted on stderr.
import com.sun.source.tree.*;
import com.sun.source.util.*;
import java.io.*;
import java.nio.charset.StandardCharsets;
import java.nio.file.*;
import java.util.*;
import java.util.stream.*;
import javax.lang.model.element.*;
import javax.lang.model.type.*;
import javax.lang.model.util.*;
import javax.tools.*;

class JSrc {
    // ---- S-expressions: a String is an atom (already Lisp text), a List a form ----
    static List<Object> L(Object... xs) { return new ArrayList<>(Arrays.asList(xs)); }

    static String q(String s) {
        StringBuilder b = new StringBuilder("\"");
        for (char c : s.toCharArray()) {
            if (c == '"' || c == '\\') b.append('\\');
            b.append(c);
        }
        return b.append('"').toString();
    }

    static String flat(Object x) {
        if (x instanceof String s) return s;
        StringBuilder b = new StringBuilder("(");
        boolean first = true;
        for (Object e : (List<?>) x) {
            if (!first) b.append(' ');
            first = false;
            b.append(flat(e));
        }
        return b.append(')').toString();
    }

    static void print(Object x, int indent, StringBuilder out) {
        String f = flat(x);
        if (x instanceof String || f.length() + indent <= 110) { out.append(f); return; }
        List<?> l = (List<?>) x;
        out.append('(');
        // the head and the atoms right after it stay on the first line
        int i = 0, col = indent + 1;
        for (; i < l.size(); i++) {
            Object e = l.get(i);
            if (i > 0 && (!(e instanceof String) || col + flat(e).length() > 110)) break;
            if (i > 0) { out.append(' '); col++; }
            String s = flat(e);
            out.append(s);
            col += s.length();
        }
        for (; i < l.size(); i++) {
            out.append('\n').append(" ".repeat(indent + 2));
            Object e = l.get(i);
            if (e instanceof String k && k.startsWith(":") && i + 1 < l.size()) {
                out.append(k).append(' ');
                print(l.get(++i), indent + 3 + k.length(), out);
            } else print(e, indent + 2, out);
        }
        out.append(')');
    }

    // ---- the run ----
    Trees trees;
    Elements els;
    Types types;
    final Map<Tree, TreePath> paths = new IdentityHashMap<>();
    final Map<TypeElement, ClassTree> sourceClasses = new LinkedHashMap<>();
    final Map<TypeElement, String> sourceFile = new HashMap<>();
    final Map<TypeElement, ClassInfo> infos = new HashMap<>();
    final Map<String, List<Object>> libs = new TreeMap<>();       // library -> forms (class by class)
    final Map<String, Map<String, Object>> foreign = new TreeMap<>(); // class desc -> member key -> form
    final Map<String, Integer> todo = new TreeMap<>();
    int nMethods, nBodies;

    static class ClassInfo {
        TypeElement el;
        String desc;
        TypeElement outer;          // the class of this$0, or null
        List<VariableElement> captures = new ArrayList<>();
        List<Object> extraMethods = new ArrayList<>();  // lambdas' synthetic methods
        int lambdas;
    }

    public static void main(String[] args) throws Exception {
        String out = null, source = null, release = "21";
        List<String> dirs = new ArrayList<>();
        for (int i = 0; i < args.length; i++) {
            switch (args[i]) {
                case "--out" -> out = args[++i];
                case "--source" -> source = args[++i];
                case "--release" -> release = args[++i];
                default -> dirs.add(args[i]);
            }
        }
        if (dirs.size() != 1 || out == null) {
            System.err.println("usage: java jsrc.java --out DIR [--source TEXT] [--release N] SRCDIR");
            System.exit(2);
        }
        System.exit(new JSrc().run(Path.of(dirs.get(0)), Path.of(out), source == null ? dirs.get(0) : source, release));
    }

    int run(Path src, Path out, String source, String release) throws IOException {
        src = src.toAbsolutePath().normalize();
        JavaCompiler jc = ToolProvider.getSystemJavaCompiler();
        DiagnosticCollector<JavaFileObject> diags = new DiagnosticCollector<>();
        StandardJavaFileManager fm = jc.getStandardFileManager(diags, null, StandardCharsets.UTF_8);
        List<Path> files;
        try (Stream<Path> s = Files.walk(src)) {
            files = s.filter(p -> p.toString().endsWith(".java")).sorted().collect(Collectors.toList());
        }
        if (files.isEmpty()) { System.err.println("jsrc: no .java under " + src); return 1; }
        List<String> opts = List.of("--release", release, "-encoding", "UTF-8", "-proc:none", "-implicit:none",
                                    "-nowarn", "-Xlint:none", "-sourcepath", src.toString());
        JavacTask task = (JavacTask) jc.getTask(null, fm, diags, opts, null, fm.getJavaFileObjectsFromPaths(files));
        List<CompilationUnitTree> cus = new ArrayList<>();
        task.parse().forEach(cus::add);
        task.analyze();
        int errors = 0;
        for (Diagnostic<? extends JavaFileObject> d : diags.getDiagnostics()) {
            if (d.getKind() == Diagnostic.Kind.ERROR) {
                if (errors++ < 20) System.err.println("jsrc: " + d);
            }
        }
        if (errors > 0) { System.err.println("jsrc: " + errors + " errors: the sources must compile"); return 1; }
        trees = Trees.instance(task);
        els = task.getElements();
        types = task.getTypes();
        final Path root0 = src;
        for (CompilationUnitTree cu : cus) {
            TreePath root = new TreePath(cu);
            paths.put(cu, root);
            new TreePathScanner<Void, Void>() {
                @Override public Void scan(Tree t, Void p) {
                    if (t != null) paths.put(t, new TreePath(getCurrentPath(), t));
                    return super.scan(t, p);
                }
                @Override public Void visitClass(ClassTree t, Void p) {
                    Element e = trees.getElement(paths.get(t));
                    if (e instanceof TypeElement te) {
                        sourceClasses.put(te, t);
                        sourceFile.put(te, root0.relativize(Path.of(cu.getSourceFile().toUri())).toString());
                    }
                    return super.visitClass(t, p);
                }
            }.scan(root, null);
        }
        for (TypeElement te : sourceClasses.keySet()) infos.put(te, classInfo(te));
        for (TypeElement te : sourceClasses.keySet()) emitClass(te);
        Files.createDirectories(out);
        for (Map.Entry<String, Map<String, Object>> e : foreign.entrySet()) {
            List<Object> forms = libs.computeIfAbsent(library(e.getKey()), k -> new ArrayList<>());
            forms.add(L("defjava-class", q(e.getKey()), ":foreign", "1"));
            forms.addAll(e.getValue().values());
        }
        for (Map.Entry<String, List<Object>> e : libs.entrySet()) {
            StringBuilder b = new StringBuilder();
            b.append(";;;; ").append(e.getKey()).append(".lisp - Java classes of ").append(e.getKey())
             .append(", their methods' bodies in DEX constructs (tools/dexpar/jsrc.java).\n")
             .append(";;;; SPDX-License-Identifier: GPL-3.0-or-later\n;;;;\n")
             .append(";;;; From ").append(source).append(" [DEXFMT] [DEX039].\n")
             .append(";;;; The forms are tools/dexpar's; dex-* names the Dalvik instruction each operation is. An initial\n")
             .append(";;;; import: nothing reads these forms yet; the test android_java_read reads them as Lisp.\n\n")
             .append("(in-package :os.android)\n");
            for (Object f : e.getValue()) {
                b.append('\n');
                print(f, 0, b);
            }
            b.append('\n');
            Files.writeString(out.resolve(e.getKey() + ".lisp"), b.toString(), StandardCharsets.UTF_8);
            System.out.println("jsrc: " + e.getKey() + ".lisp");
        }
        System.out.println("jsrc: " + files.size() + " files, " + sourceClasses.size() + " classes, " + nMethods
                           + " methods (" + nBodies + " bodies), " + foreign.size() + " foreign classes");
        for (Map.Entry<String, Integer> e : todo.entrySet())
            System.err.println("jsrc: not translated yet: " + e.getKey() + " x" + e.getValue());
        return 0;
    }

    // ---- names and types ----
    static final Set<String> DOMAINS = Set.of("com", "org", "net", "io", "dev", "me", "de", "uk", "fr", "jp", "cn",
            "ru", "app", "co", "edu", "gov", "info", "xyz", "nl", "se", "ch", "it", "br", "kr", "au", "us", "eu");

    static String library(String desc) {
        String d = desc.replaceFirst("^\\[+", "");
        if (!d.startsWith("L")) return "java";
        String[] parts = d.substring(1, d.length() - 1).split("/");
        if (parts.length == 1) return "default";
        if (DOMAINS.contains(parts[0]) && parts.length > 2) return (parts[0] + "-" + parts[1]).toLowerCase();
        // android.* is most of the framework: one file for each of its second packages (android-app, ...)
        if (parts[0].equals("android") && parts.length > 2) return ("android-" + parts[1]).toLowerCase();
        return parts[0].toLowerCase();
    }

    String binary(TypeElement te) { return els.getBinaryName(te).toString().replace('.', '/'); }

    String desc(TypeMirror t) {
        t = types.erasure(t);
        return switch (t.getKind()) {
            case BOOLEAN -> "Z"; case BYTE -> "B"; case CHAR -> "C"; case SHORT -> "S"; case INT -> "I";
            case LONG -> "J"; case FLOAT -> "F"; case DOUBLE -> "D"; case VOID -> "V";
            case ARRAY -> "[" + desc(((ArrayType) t).getComponentType());
            case DECLARED -> "L" + binary((TypeElement) ((DeclaredType) t).asElement()) + ";";
            default -> "Ljava/lang/Object;";
        };
    }

    static String jtype(String d) {
        return switch (d.charAt(0)) {
            case 'V' -> ":void"; case 'Z' -> ":jboolean"; case 'B' -> ":jbyte"; case 'C' -> ":jchar";
            case 'S' -> ":jshort"; case 'I' -> ":jint"; case 'J' -> ":jlong"; case 'F' -> ":jfloat";
            case 'D' -> ":jdouble"; case '[' -> ":jarray";
            default -> d.equals("Ljava/lang/String;") ? ":jstring" : d.equals("Ljava/lang/Class;") ? ":jclass" : ":jobject";
        };
    }

    // the operand kind of a Dalvik instruction for a descriptor: int, long, float, double, object
    static String kind(String d) {
        return switch (d.charAt(0)) {
            case 'J' -> "long"; case 'F' -> "float"; case 'D' -> "double";
            case 'L', '[' -> "object"; default -> "int";
        };
    }

    // the iget/aget/sget suffix for a descriptor
    static String slot(String d) {
        return switch (d.charAt(0)) {
            case 'Z' -> "-boolean"; case 'B' -> "-byte"; case 'C' -> "-char"; case 'S' -> "-short";
            case 'J', 'D' -> "-wide"; case 'L', '[' -> "-object"; default -> "";
        };
    }

    static String lispName(String java) {
        StringBuilder b = new StringBuilder();
        for (int i = 0; i < java.length(); i++) {
            char c = java.charAt(i);
            if (Character.isUpperCase(c) && i > 0 && (Character.isLowerCase(java.charAt(i - 1))
                                                      || Character.isDigit(java.charAt(i - 1)))) b.append('-');
            b.append(Character.toLowerCase(c));
        }
        String s = b.toString();
        return switch (s) { case "t", "nil", "pi" -> s + "%"; default -> s; };
    }

    static List<String> access(Set<Modifier> mods, boolean method) {
        List<String> a = new ArrayList<>();
        for (Modifier m : List.of(Modifier.PUBLIC, Modifier.PRIVATE, Modifier.PROTECTED, Modifier.STATIC,
                                  Modifier.FINAL, Modifier.SYNCHRONIZED, Modifier.VOLATILE, Modifier.TRANSIENT,
                                  Modifier.NATIVE, Modifier.ABSTRACT, Modifier.STRICTFP)) {
            if (mods.contains(m)) a.add(":" + m.toString());
        }
        return a;
    }

    void todo(String what) { todo.merge(what, 1, Integer::sum); }

    Object todoForm(String what) { todo(what); return L("dex-todo", q(what)); }

    // ---- classes ----
    boolean staticContext(TreePath p) {
        for (TreePath x = p.getParentPath(); x != null; x = x.getParentPath()) {
            Tree t = x.getLeaf();
            if (t instanceof MethodTree m) return m.getModifiers().getFlags().contains(Modifier.STATIC);
            if (t instanceof BlockTree b && x.getParentPath() != null && x.getParentPath().getLeaf() instanceof ClassTree)
                return b.isStatic();
            if (t instanceof VariableTree v && x.getParentPath() != null && x.getParentPath().getLeaf() instanceof ClassTree)
                return v.getModifiers().getFlags().contains(Modifier.STATIC)
                       || ((ClassTree) x.getParentPath().getLeaf()).getKind() == Tree.Kind.INTERFACE;
            if (t instanceof ClassTree) return false;
        }
        return true;
    }

    TypeElement enclosingClass(TreePath p) {
        for (TreePath x = p.getParentPath(); x != null; x = x.getParentPath())
            if (x.getLeaf() instanceof ClassTree c) return (TypeElement) trees.getElement(x);
        return null;
    }

    ClassInfo classInfo(TypeElement te) {
        ClassInfo ci = new ClassInfo();
        ci.el = te;
        ci.desc = "L" + binary(te) + ";";
        ClassTree ct = sourceClasses.get(te);
        TreePath p = paths.get(ct);
        NestingKind nk = te.getNestingKind();
        if (nk == NestingKind.MEMBER && !te.getModifiers().contains(Modifier.STATIC)
            && te.getKind() == ElementKind.CLASS && ((TypeElement) te.getEnclosingElement()).getKind().isClass()
            && !((TypeElement) te.getEnclosingElement()).getKind().isInterface()) {
            ci.outer = (TypeElement) te.getEnclosingElement();
        } else if ((nk == NestingKind.LOCAL || nk == NestingKind.ANONYMOUS) && !staticContext(p)) {
            ci.outer = enclosingClass(p);
        }
        if (nk == NestingKind.LOCAL || nk == NestingKind.ANONYMOUS) ci.captures = freeLocals(ct);
        return ci;
    }

    // local variables a tree reads that it does not declare (a local or anonymous class's or a lambda's captures)
    List<VariableElement> freeLocals(Tree body) {
        Set<Element> declared = new HashSet<>();
        LinkedHashSet<VariableElement> used = new LinkedHashSet<>();
        new TreeScanner<Void, Void>() {
            @Override public Void visitVariable(VariableTree v, Void p) {
                Element e = trees.getElement(paths.get(v));
                if (e != null) declared.add(e);
                return super.visitVariable(v, p);
            }
            @Override public Void visitIdentifier(IdentifierTree id, Void p) {
                TreePath ip = paths.get(id);
                Element e = ip == null ? null : trees.getElement(ip);
                if (e instanceof VariableElement ve && isLocal(ve)) used.add(ve);
                return null;
            }
        }.scan(body, null);
        used.removeAll(declared);
        return new ArrayList<>(used);
    }

    static boolean isLocal(Element e) {
        ElementKind k = e.getKind();
        return k == ElementKind.LOCAL_VARIABLE || k == ElementKind.PARAMETER || k == ElementKind.EXCEPTION_PARAMETER
               || k == ElementKind.RESOURCE_VARIABLE || k == ElementKind.BINDING_VARIABLE;
    }

    void emitClass(TypeElement te) {
        ClassInfo ci = infos.get(te);
        ClassTree ct = sourceClasses.get(te);
        List<Object> forms = libs.computeIfAbsent(library(ci.desc), k -> new ArrayList<>());
        List<Object> cls = L("defjava-class", q(ci.desc));
        TypeMirror sup = te.getSuperclass();
        if (sup.getKind() == TypeKind.DECLARED) cls.addAll(List.of(":super", q(desc(sup))));
        else if (te.getKind().isInterface()) cls.addAll(List.of(":super", q("Ljava/lang/Object;")));
        if (!te.getInterfaces().isEmpty()) {
            List<Object> is = L();
            for (TypeMirror i : te.getInterfaces()) is.add(q(desc(i)));
            cls.addAll(List.of(":interfaces", is));
        }
        List<String> acc = access(te.getModifiers(), false);
        switch (te.getKind()) {
            case INTERFACE -> { acc.add(":interface"); if (!acc.contains(":abstract")) acc.add(":abstract"); }
            case ANNOTATION_TYPE -> { acc.add(":interface"); acc.add(":annotation"); }
            case ENUM -> acc.add(":enum");
            default -> {}
        }
        if (!acc.isEmpty()) cls.addAll(List.of(":access", new ArrayList<Object>(acc)));
        cls.addAll(List.of(":source", q(sourceFile.get(te))));
        if (te.getEnclosingElement() instanceof TypeElement o) cls.addAll(List.of(":outer", q("L" + binary(o) + ";")));
        forms.add(cls);
        // fields
        List<Object> clinit = new ArrayList<>();
        List<Object> enumConsts = L();
        List<StatementTree> instanceInit = new ArrayList<>();
        if (ci.outer != null)
            forms.add(L("defjava-field", q(ci.desc), q("this$0"), q("L" + binary(ci.outer) + ";"), ":type", ":jobject",
                        ":access", L(":final", ":synthetic")));
        for (VariableElement cap : ci.captures)
            forms.add(L("defjava-field", q(ci.desc), q("val$" + cap.getSimpleName()), q(desc(cap.asType())), ":type",
                        jtype(desc(cap.asType())), ":access", L(":final", ":synthetic")));
        for (Tree m : ct.getMembers()) {
            if (!(m instanceof VariableTree v)) continue;
            VariableElement ve = (VariableElement) trees.getElement(paths.get(v));
            String fd = desc(ve.asType());
            List<Object> f = L("defjava-field", q(ci.desc), q(ve.getSimpleName().toString()), q(fd), ":type", jtype(fd));
            List<String> fa = access(ve.getModifiers(), false);
            if (ve.getKind() == ElementKind.ENUM_CONSTANT) fa.add(":enum");
            if (!fa.isEmpty()) f.addAll(List.of(":access", new ArrayList<Object>(fa)));
            Object cv = ve.getConstantValue();
            boolean isStatic = ve.getModifiers().contains(Modifier.STATIC);
            if (cv != null && isStatic) f.addAll(List.of(":value", constant(cv, fd)));
            forms.add(f);
            if (v.getInitializer() == null || (cv != null && isStatic)) continue;
            if (ve.getKind() == ElementKind.ENUM_CONSTANT) enumConsts.add(ve);
            if (isStatic) clinit.add(v);
            else instanceInit.add(v);
        }
        for (Tree m : ct.getMembers()) {
            if (m instanceof BlockTree b) {
                if (b.isStatic()) clinit.add(b);
                else instanceInit.add(b);
            }
        }
        boolean isEnum = te.getKind() == ElementKind.ENUM;
        if (isEnum)
            forms.add(L("defjava-field", q(ci.desc), q("$VALUES"), q("[" + ci.desc), ":type", ":jarray", ":access",
                        L(":private", ":static", ":final", ":synthetic")));
        // methods
        for (Tree m : ct.getMembers()) {
            if (m instanceof MethodTree mt) forms.add(method(ci, mt, instanceInit));
        }
        if (isEnum) {
            forms.add(L("defjava", q(ci.desc), q("values"), q("()[" + ci.desc), ":ret", ":jarray", ":args", L(),
                        ":access", L(":public", ":static"),
                        L("dex-check-cast", q("[" + ci.desc),
                          L("dex-invoke-virtual", L("dex-sget-object", q(ci.desc), q("$VALUES"), q("[" + ci.desc)),
                            q("[" + ci.desc), q("clone"), q("()Ljava/lang/Object;")))));
            forms.add(L("defjava", q(ci.desc), q("valueOf"), q("(Ljava/lang/String;)" + ci.desc), ":ret", ":jobject",
                        ":args", L(L("name", ":jstring")), ":access", L(":public", ":static"),
                        L("dex-check-cast", q(ci.desc),
                          L("dex-invoke-static", q("Ljava/lang/Enum;"), q("valueOf"),
                            q("(Ljava/lang/Class;Ljava/lang/String;)Ljava/lang/Enum;"),
                            L("dex-const-class", q(ci.desc)), "name"))));
            foreignMethod("Ljava/lang/Enum;", "valueOf", "(Ljava/lang/Class;Ljava/lang/String;)Ljava/lang/Enum;");
            nMethods += 2;
        }
        if (!clinit.isEmpty() || isEnum) {
            Body b = new Body(ci, null, true);
            List<Object> body = new ArrayList<>();
            int ordinal = 0;
            List<Object> all = L();
            for (Object o : clinit) {
                if (o instanceof VariableTree v) {
                    VariableElement ve = (VariableElement) trees.getElement(paths.get(v));
                    String fd = desc(ve.asType());
                    Object value;
                    if (ve.getKind() == ElementKind.ENUM_CONSTANT) {
                        value = b.enumConstant(ci, (NewClassTree) v.getInitializer(), ve.getSimpleName().toString(), ordinal++);
                        all.add(ve.getSimpleName().toString());
                    } else value = b.value(v.getInitializer(), ve.asType());
                    body.add(L("dex-sput" + slot(fd), q(ci.desc), q(ve.getSimpleName().toString()), q(fd), value));
                } else body.addAll(b.block(((BlockTree) o).getStatements()));
            }
            if (isEnum) {
                List<Object> arr = L("let", L(L("%values", L("dex-new-array", q("[" + ci.desc), String.valueOf(all.size())))));
                for (int i = 0; i < all.size(); i++)
                    arr.add(L("dex-aput-object", "%values", String.valueOf(i),
                              L("dex-sget-object", q(ci.desc), q((String) all.get(i)), q(ci.desc))));
                arr.add(L("dex-sput-object", q(ci.desc), q("$VALUES"), q("[" + ci.desc), "%values"));
                body.add(arr);
            }
            List<Object> f = L("defjava", q(ci.desc), q("<clinit>"), q("()V"), ":ret", ":void", ":args", L(),
                               ":access", L(":static", ":constructor"));
            f.add(b.wrap(body));
            forms.add(f);
            nMethods++;
            nBodies++;
        }
        forms.addAll(ci.extraMethods);
    }

    Object constant(Object cv, String fd) {
        return switch (fd.charAt(0)) {
            case 'F' -> L("dex-const-float", "#x" + Integer.toHexString(Float.floatToRawIntBits((Float) cv)).toUpperCase());
            case 'D' -> L("dex-const-double", "#x" + Long.toHexString(Double.doubleToRawLongBits((Double) cv)).toUpperCase());
            case 'Z' -> ((Boolean) cv) ? "1" : "0";
            case 'C' -> String.valueOf((int) (Character) cv);
            case 'L' -> L("dex-const-string", strLit((String) cv));
            default -> String.valueOf(((Number) cv).longValue());
        };
    }

    // a string with only printable ASCII is a Lisp string; another is its UTF-16 code units
    static Object strLit(String s) {
        for (char c : s.toCharArray())
            if (c < 0x20 || c > 0x7e) {
                List<Object> codes = L("dex-utf16");
                for (char d : s.toCharArray()) codes.add(String.valueOf((int) d));
                return codes;
            }
        return q(s);
    }

    String ctorDesc(ExecutableElement ctor) {
        TypeElement owner = (TypeElement) ctor.getEnclosingElement();
        StringBuilder b = new StringBuilder("(");
        ClassInfo ci = infos.get(owner);
        if (owner.getKind() == ElementKind.ENUM) b.append("Ljava/lang/String;I");
        if (ci != null && ci.outer != null) b.append("L").append(binary(ci.outer)).append(";");
        else if (ci == null && owner.getNestingKind() == NestingKind.MEMBER && !owner.getModifiers().contains(Modifier.STATIC)
                 && owner.getEnclosingElement() instanceof TypeElement o && !o.getKind().isInterface())
            b.append("L").append(binary(o)).append(";");
        for (VariableElement p : ctor.getParameters()) b.append(desc(p.asType()));
        if (ci != null) for (VariableElement c : ci.captures) b.append(desc(c.asType()));
        return b.append(")V").toString();
    }

    String mdesc(ExecutableElement m) {
        if (m.getKind() == ElementKind.CONSTRUCTOR) return ctorDesc(m);
        StringBuilder b = new StringBuilder("(");
        for (VariableElement p : m.getParameters()) b.append(desc(p.asType()));
        return b.append(")").append(desc(m.getReturnType())).toString();
    }

    Object method(ClassInfo ci, MethodTree mt, List<StatementTree> instanceInit) {
        nMethods++;
        ExecutableElement me = (ExecutableElement) trees.getElement(paths.get(mt));
        boolean ctor = me.getKind() == ElementKind.CONSTRUCTOR;
        String name = ctor ? "<init>" : me.getSimpleName().toString();
        String md = mdesc(me);
        List<String> acc = access(me.getModifiers(), true);
        if (ci.el.getKind().isInterface() && !me.getModifiers().contains(Modifier.STATIC)
            && !me.getModifiers().contains(Modifier.PRIVATE) && mt.getBody() == null) {
            if (!acc.contains(":public")) acc.add(0, ":public");
            if (!acc.contains(":abstract")) acc.add(":abstract");
        }
        if (me.isVarArgs()) acc.add(":varargs");
        if (ctor) acc.add(":constructor");
        Body b = new Body(ci, me, me.getModifiers().contains(Modifier.STATIC));
        List<Object> args = L();
        if (ctor && ci.el.getKind() == ElementKind.ENUM) {
            args.add(L("%name", ":jstring"));
            args.add(L("%ordinal", ":jint"));
        }
        if (ctor && ci.outer != null) args.add(L("%outer", ":jobject"));
        for (VariableElement p : me.getParameters()) args.add(L(b.name(p), jtype(desc(p.asType()))));
        if (ctor) for (VariableElement c : ci.captures) args.add(L(b.name(c), jtype(desc(c.asType()))));
        String ret = ctor ? "V" : desc(me.getReturnType());
        boolean nativ = me.getModifiers().contains(Modifier.NATIVE);
        List<Object> f = L(nativ ? "defjava-todo" : "defjava", q(ci.desc), q(name), q(md), ":ret", jtype(ret), ":args", args);
        if (!acc.isEmpty()) f.addAll(List.of(":access", new ArrayList<Object>(acc)));
        if (mt.getBody() == null || nativ) return f;
        nBodies++;
        List<Object> body = new ArrayList<>();
        List<? extends StatementTree> stmts = mt.getBody().getStatements();
        if (ctor) {
            // this$0 and the captures are stored before the super call, as javac does
            if (ci.outer != null)
                body.add(L("dex-iput-object", "this", q(ci.desc), q("this$0"), q("L" + binary(ci.outer) + ";"), "%outer"));
            for (VariableElement c : ci.captures)
                body.add(L("dex-iput" + slot(desc(c.asType())), "this", q(ci.desc), q("val$" + c.getSimpleName()),
                           q(desc(c.asType())), b.name(c)));
            boolean callsThis = false;
            int start = 0;
            if (!stmts.isEmpty() && stmts.get(0) instanceof ExpressionStatementTree es
                && es.getExpression() instanceof MethodInvocationTree mi) {
                String callee = mi.getMethodSelect().toString();
                if (callee.equals("this") || callee.equals("super") || callee.endsWith(".super")) {
                    body.add(b.value(mi, null));
                    callsThis = callee.equals("this");
                    start = 1;
                }
            }
            if (start == 0 && ci.el.getSuperclass().getKind() == TypeKind.DECLARED) {
                String sd = desc(ci.el.getSuperclass());
                String superDesc = ci.el.getKind() == ElementKind.ENUM ? "(Ljava/lang/String;I)V" : "()V";
                List<Object> call = L("dex-invoke-direct", "this", q(sd), q("<init>"), q(superDesc));
                if (ci.el.getKind() == ElementKind.ENUM) { call.add("%name"); call.add("%ordinal"); }
                body.add(call);
                if (!sourceClasses.containsKey((TypeElement) ((DeclaredType) ci.el.getSuperclass()).asElement()))
                    foreignMethod(sd, "<init>", superDesc);
            }
            if (!callsThis) {
                for (StatementTree s : instanceInit) {
                    if (s instanceof VariableTree v) {
                        VariableElement ve = (VariableElement) trees.getElement(paths.get(v));
                        String fd = desc(ve.asType());
                        body.add(L("dex-iput" + slot(fd), "this", q(ci.desc), q(ve.getSimpleName().toString()), q(fd),
                                   b.value(v.getInitializer(), ve.asType())));
                    } else body.addAll(b.block(((BlockTree) s).getStatements()));
                }
            }
            body.addAll(b.block(stmts.subList(start, stmts.size())));
        } else body.addAll(b.block(stmts));
        f.add(b.wrap(body));
        return f;
    }

    void foreignMethod(String cls, String name, String md) {
        if (cls.startsWith("[")) return;
        Map<String, Object> m = foreign.computeIfAbsent(cls, k -> new TreeMap<>());
        String key = "m " + name + md;
        if (m.containsKey(key)) return;
        String ret = md.substring(md.indexOf(')') + 1);
        List<Object> args = L();
        int i = 0;
        for (String p : splitParams(md)) args.add(L("a" + i++, jtype(p)));
        m.put(key, L("defjava-todo", q(cls), q(name), q(md), ":ret", jtype(ret), ":args", args));
    }

    void foreignField(String cls, String name, String fd) {
        if (cls.startsWith("[")) return;
        Map<String, Object> m = foreign.computeIfAbsent(cls, k -> new TreeMap<>());
        m.putIfAbsent("f " + name, L("defjava-field", q(cls), q(name), q(fd), ":type", jtype(fd)));
    }

    static List<String> splitParams(String md) {
        List<String> out = new ArrayList<>();
        int i = 1;
        while (md.charAt(i) != ')') {
            int j = i;
            while (md.charAt(j) == '[') j++;
            if (md.charAt(j) == 'L') j = md.indexOf(';', j);
            out.add(md.substring(i, j + 1));
            i = j + 1;
        }
        return out;
    }

    boolean isSource(TypeElement te) { return sourceClasses.containsKey(te); }

    // ---- a method body ----
    class Body {
        final ClassInfo ci;
        final ExecutableElement me;
        final boolean isStatic;
        final Map<Element, String> names = new HashMap<>();
        final Set<String> used = new HashSet<>();
        final Set<Element> locals = new HashSet<>();   // declared in this method (or lambda)
        final List<String> bindings = new ArrayList<>(); // pattern variables, declared at the top
        final Deque<String[]> loops = new ArrayDeque<>(); // {label, break block, continue block}
        String retBlock = "method";
        int n;

        Body(ClassInfo ci, ExecutableElement me, boolean isStatic) {
            this.ci = ci;
            this.me = me;
            this.isStatic = isStatic;
            used.add("this");
            if (me != null) for (VariableElement p : me.getParameters()) locals.add(p);
            if (me != null && me.getKind() == ElementKind.CONSTRUCTOR) locals.addAll(ci.captures);
        }

        String name(Element e) {
            String s = names.get(e);
            if (s != null) return s;
            String base = lispName(e.getSimpleName().toString());
            s = base;
            for (int i = 2; used.contains(s); i++) s = base + "-" + i;
            used.add(s);
            names.put(e, s);
            return s;
        }

        String fresh(String base) { return base + "-" + (++n); }

        Object wrap(List<Object> body) {
            List<Object> blk = L("block", retBlock);
            blk.addAll(body);
            if (bindings.isEmpty()) return blk;
            List<Object> vars = L();
            for (String b : bindings) vars.add(L(b, "0"));
            return L("let", vars, blk);
        }

        // ---- statements ----
        List<Object> block(List<? extends StatementTree> stmts) {
            List<Object> out = new ArrayList<>();
            for (int i = 0; i < stmts.size(); i++) {
                StatementTree s = stmts.get(i);
                if (s instanceof VariableTree v) {
                    VariableElement ve = (VariableElement) trees.getElement(paths.get(v));
                    locals.add(ve);
                    Object init = v.getInitializer() == null ? zero(desc(ve.asType())) : value(v.getInitializer(), ve.asType());
                    List<Object> let = L("let", L(L(name(ve), init)));
                    let.addAll(block(stmts.subList(i + 1, stmts.size())));
                    out.add(let);
                    return out;
                }
                if (s instanceof ClassTree) continue;   // a local class: its own defjava-class
                Object f = stmt(s);
                if (f != null) out.add(f);
            }
            return out;
        }

        Object zero(String d) { return "0"; }

        Object progn(List<Object> forms) {
            if (forms.size() == 1) return forms.get(0);
            List<Object> p = L("progn");
            p.addAll(forms);
            return p;
        }

        Object stmt(StatementTree s) {
            switch (s.getKind()) {
                case BLOCK: return progn(block(((BlockTree) s).getStatements()));
                case EMPTY_STATEMENT: return null;
                case EXPRESSION_STATEMENT: {
                    ExpressionTree x = strip(((ExpressionStatementTree) s).getExpression());
                    if (x instanceof AssignmentTree a) {
                        Place p = place(a.getVariable());
                        return withBinds(p, p.set.apply(value(a.getExpression(), type(a.getVariable()))));
                    }
                    if (x instanceof CompoundAssignmentTree c) return compound(c, true);
                    if (x instanceof UnaryTree u && (x.getKind() == Tree.Kind.PREFIX_INCREMENT || x.getKind() == Tree.Kind.PREFIX_DECREMENT
                        || x.getKind() == Tree.Kind.POSTFIX_INCREMENT || x.getKind() == Tree.Kind.POSTFIX_DECREMENT))
                        return increment(u, true);
                    return value(x, null);
                }
                case IF: {
                    IfTree t = (IfTree) s;
                    Object c = cond(t.getCondition());
                    Object a = stmt(t.getThenStatement());
                    if (t.getElseStatement() == null) return L("when", c, a == null ? "nil" : a);
                    Object e = stmt(t.getElseStatement());
                    return L("if", c, a == null ? "nil" : a, e == null ? "nil" : e);
                }
                case WHILE_LOOP: {
                    WhileLoopTree t = (WhileLoopTree) s;
                    return loop(null, t.getCondition(), t.getStatement(), List.of(), false);
                }
                case DO_WHILE_LOOP: {
                    DoWhileLoopTree t = (DoWhileLoopTree) s;
                    return loop(null, t.getCondition(), t.getStatement(), List.of(), true);
                }
                case FOR_LOOP: return forLoop(null, (ForLoopTree) s);
                case ENHANCED_FOR_LOOP: return forEach(null, (EnhancedForLoopTree) s);
                case LABELED_STATEMENT: {
                    LabeledStatementTree t = (LabeledStatementTree) s;
                    String label = t.getLabel().toString();
                    StatementTree inner = t.getStatement();
                    if (inner instanceof WhileLoopTree w) return loop(label, w.getCondition(), w.getStatement(), List.of(), false);
                    if (inner instanceof DoWhileLoopTree d) return loop(label, d.getCondition(), d.getStatement(), List.of(), true);
                    if (inner instanceof ForLoopTree fl) return forLoop(label, fl);
                    if (inner instanceof EnhancedForLoopTree ef) return forEach(label, ef);
                    String blk = fresh("break");
                    loops.push(new String[] {label, blk, null});
                    Object body = stmt(inner);
                    loops.pop();
                    return L("block", blk, body == null ? "nil" : body);
                }
                case BREAK: {
                    BreakTree t = (BreakTree) s;
                    for (String[] l : loops)
                        if (t.getLabel() == null ? l[0] == null || l[2] != null || l[0].startsWith("%switch")
                                                 : t.getLabel().contentEquals(l[0] == null ? "" : l[0]))
                            return L("return-from", l[1]);
                    return todoForm("break");
                }
                case CONTINUE: {
                    ContinueTree t = (ContinueTree) s;
                    for (String[] l : loops)
                        if (l[2] != null && (t.getLabel() == null || t.getLabel().contentEquals(l[0] == null ? "" : l[0])))
                            return L("return-from", l[2]);
                    return todoForm("continue");
                }
                case RETURN: {
                    ReturnTree t = (ReturnTree) s;
                    if (t.getExpression() == null) return L("return-from", retBlock);
                    return L("return-from", retBlock, value(t.getExpression(), returnType()));
                }
                case THROW: return L("dex-throw", value(((ThrowTree) s).getExpression(), null));
                case SYNCHRONIZED: {
                    SynchronizedTree t = (SynchronizedTree) s;
                    String m = fresh("%monitor");
                    List<Object> prot = L("unwind-protect", progn(block(t.getBlock().getStatements())), L("dex-monitor-exit", m));
                    return L("let", L(L(m, value(t.getExpression(), null))), L("dex-monitor-enter", m), prot);
                }
                case TRY: return tryStmt((TryTree) s);
                case SWITCH: return switchStmt((SwitchTree) s);
                case ASSERT: {
                    AssertTree t = (AssertTree) s;
                    List<Object> f = L("dex-assert", cond(t.getCondition()));
                    if (t.getDetail() != null) f.add(value(t.getDetail(), null));
                    return f;
                }
                case YIELD: {
                    YieldTree t = (YieldTree) s;
                    for (String[] l : loops)
                        if (l[0] != null && l[0].startsWith("%switch-expr")) return L("return-from", l[1], value(t.getValue(), null));
                    return todoForm("yield");
                }
                case VARIABLE: return progn(block(List.of(s)));
                case CLASS: return null;
                default: return todoForm("statement " + s.getKind());
            }
        }

        TypeMirror returnType() {
            if (lambdaRet != null) return lambdaRet;
            return me == null ? null : me.getReturnType();
        }

        TypeMirror lambdaRet;

        Object loop(String label, ExpressionTree c, StatementTree body, List<? extends ExpressionStatementTree> update, boolean post) {
            String brk = fresh("break"), cont = fresh("continue");
            loops.push(new String[] {label, brk, cont});
            Object b = stmt(body);
            loops.pop();
            List<Object> lp = L("loop");
            Object test = c == null ? null : L("unless", cond(c), L("return-from", brk));
            if (test != null && !post) lp.add(test);
            lp.add(L("block", cont, b == null ? "nil" : b));
            for (ExpressionStatementTree u : update) lp.add(value(u.getExpression(), null));
            if (test != null && post) lp.add(test);
            return L("block", brk, lp);
        }

        Object forLoop(String label, ForLoopTree t) {
            List<Object> inits = new ArrayList<>();
            List<Object[]> vars = new ArrayList<>();
            for (StatementTree s : t.getInitializer()) {
                if (s instanceof VariableTree v) {
                    VariableElement ve = (VariableElement) trees.getElement(paths.get(v));
                    locals.add(ve);
                    vars.add(new Object[] {name(ve), v.getInitializer() == null ? "0" : value(v.getInitializer(), ve.asType())});
                } else inits.add(stmt(s));
            }
            Object lp = loop(label, t.getCondition(), t.getStatement(), t.getUpdate(), false);
            if (vars.isEmpty() && inits.isEmpty()) return lp;
            if (vars.isEmpty()) { inits.add(lp); return progn(inits); }
            List<Object> bind = L();
            for (Object[] v : vars) bind.add(L(v[0], v[1]));
            List<Object> let = L("let*", bind);
            let.addAll(inits);
            let.add(lp);
            return let;
        }

        Object forEach(String label, EnhancedForLoopTree t) {
            VariableElement ve = (VariableElement) trees.getElement(paths.get(t.getVariable()));
            locals.add(ve);
            TypeMirror et = trees.getTypeMirror(paths.get(t.getExpression()));
            String brk = fresh("break"), cont = fresh("continue");
            loops.push(new String[] {label, brk, cont});
            Object b = stmt(t.getStatement());
            loops.pop();
            String v = name(ve);
            String vd = desc(ve.asType());
            if (et.getKind() == TypeKind.ARRAY) {
                String ad = desc(et);
                String arr = fresh("%array"), i = fresh("%i");
                String cd = ad.substring(1);
                return L("let", L(L(arr, value(t.getExpression(), null)), L(i, "0"), L(v, "0")),
                         L("block", brk,
                           L("loop", L("unless", L("dex-if-lt", i, L("dex-array-length", arr)), L("return-from", brk)),
                             L("setq", v, coerce(L("dex-aget" + slot(cd), arr, i), cd, vd)),
                             L("block", cont, b == null ? "nil" : b),
                             L("setq", i, L("dex-add-int", i, "1")))));
            }
            String it = fresh("%iterator");
            String itd = "Ljava/util/Iterator;";
            String owner = desc(et);
            TypeElement ote = (TypeElement) ((DeclaredType) types.erasure(et)).asElement();
            String inv = ote.getKind().isInterface() ? "dex-invoke-interface" : "dex-invoke-virtual";
            foreignMethod(owner, "iterator", "()Ljava/util/Iterator;");
            foreignMethod(itd, "hasNext", "()Z");
            foreignMethod(itd, "next", "()Ljava/lang/Object;");
            return L("let", L(L(it, L(inv, value(t.getExpression(), null), q(owner), q("iterator"), q("()Ljava/util/Iterator;"))),
                             L(v, "0")),
                     L("block", brk,
                       L("loop", L("unless", L("dex-if-nez", L("dex-invoke-interface", it, q(itd), q("hasNext"), q("()Z"))),
                                   L("return-from", brk)),
                         L("setq", v, coerce(L("dex-invoke-interface", it, q(itd), q("next"), q("()Ljava/lang/Object;")),
                                             "Ljava/lang/Object;", vd)),
                         L("block", cont, b == null ? "nil" : b))));
        }

        Object tryStmt(TryTree t) {
            List<Object> f = L(t.getResources().isEmpty() ? "dex-try" : "dex-try-with");
            if (!t.getResources().isEmpty()) {
                List<Object> res = L();
                for (Tree r : t.getResources()) {
                    if (r instanceof VariableTree v) {
                        VariableElement ve = (VariableElement) trees.getElement(paths.get(v));
                        locals.add(ve);
                        res.add(L(name(ve), value(v.getInitializer(), ve.asType())));
                    } else res.add(L(fresh("%resource"), value((ExpressionTree) r, null)));
                }
                f.add(res);
            }
            f.add(progn(block(t.getBlock().getStatements())));
            for (CatchTree c : t.getCatches()) {
                VariableElement ve = (VariableElement) trees.getElement(paths.get(c.getParameter()));
                locals.add(ve);
                List<Object> types_ = L();
                Tree ty = c.getParameter().getType();
                if (ty instanceof UnionTypeTree u) {
                    for (Tree a : u.getTypeAlternatives()) types_.add(q(desc(trees.getTypeMirror(paths.get(a)))));
                } else types_.add(q(desc(ve.asType())));
                List<Object> h = L(":catch", types_, name(ve));
                h.addAll(block(c.getBlock().getStatements()));
                f.add(h);
            }
            if (t.getFinallyBlock() != null) {
                List<Object> fin = L(":finally");
                fin.addAll(block(t.getFinallyBlock().getStatements()));
                f.add(fin);
            }
            return f;
        }

        // A switch statement: a tagbody whose cases are its tags, entered by dex-sparse-switch (an int, a char,
        // an enum's ordinal) or by String.equals tests, falling through as Java's does.
        Object switchStmt(SwitchTree t) {
            return switchCommon(t.getExpression(), t.getCases(), false);
        }

        Object switchCommon(ExpressionTree sel, List<? extends CaseTree> cases, boolean isExpr) {
            String brk = fresh(isExpr ? "switch" : "break");
            loops.push(new String[] {isExpr ? "%switch-expr" : "%switch", brk, null});
            TypeMirror st = trees.getTypeMirror(paths.get(sel));
            String sd = desc(st);
            boolean isString = sd.equals("Ljava/lang/String;");
            boolean isEnum = st.getKind() == TypeKind.DECLARED && ((DeclaredType) st).asElement().getKind() == ElementKind.ENUM;
            boolean boxed = st.getKind() == TypeKind.DECLARED && !isString && !isEnum;
            String v = fresh("%switch");
            Object selector = value(sel, null);
            if (isEnum) {
                selector = L("dex-invoke-virtual", selector, q(sd), q("ordinal"), q("()I"));
                foreignIfNeeded(sd, "ordinal", "()I");
            } else if (boxed) selector = unbox(selector, sd);
            List<Object> dispatch = L(isString ? "dex-string-switch" : "dex-sparse-switch", v);
            List<Object> tags = new ArrayList<>();
            String defTag = null;
            boolean rules = !cases.isEmpty() && cases.get(0).getCaseKind() == CaseTree.CaseKind.RULE;
            int k = 0;
            for (CaseTree c : cases) {
                String tag = fresh("case");
                List<Object> keys = L();
                boolean isDefault = false;
                for (CaseLabelTree lab : c.getLabels()) {
                    if (lab instanceof DefaultCaseLabelTree) { isDefault = true; continue; }
                    if (lab instanceof ConstantCaseLabelTree cl) {
                        ExpressionTree e = cl.getConstantExpression();
                        if (e.getKind() == Tree.Kind.NULL_LITERAL) { keys.add(":null"); continue; }
                        if (isEnum) {
                            Element ec = trees.getElement(paths.get(e));
                            keys.add(String.valueOf(ordinal((TypeElement) ec.getEnclosingElement(), ec)));
                        } else if (isString) {
                            Object sv = e instanceof LiteralTree lt ? lt.getValue() : null;
                            if (sv == null && trees.getElement(paths.get(e)) instanceof VariableElement cve) sv = cve.getConstantValue();
                            keys.add(sv instanceof String str ? strLit(str) : value(e, null));
                        }
                        else {
                            Object cv = constValue(e);
                            keys.add(cv == null ? value(e, null) : cv);
                        }
                    } else keys.add(todoForm("case pattern"));
                }
                if (isDefault) defTag = tag;
                if (!keys.isEmpty()) dispatch.add(L(keys, tag));
                tags.add(tag);
                List<Object> body = new ArrayList<>();
                if (c.getBody() != null) {
                    Tree b = c.getBody();
                    if (b instanceof BlockTree bt) body.addAll(block(bt.getStatements()));
                    else if (b instanceof ExpressionTree et) {
                        body.add(isExpr ? L("return-from", brk, value(et, null)) : value(et, null));
                    } else if (b instanceof StatementTree s) {
                        Object x = stmt(s);
                        if (x != null) body.add(x);
                    }
                } else body.addAll(block(c.getStatements()));
                if (rules && !isExpr) body.add(L("return-from", brk));
                tags.addAll(body);
                k++;
            }
            dispatch.add(L(":default", defTag == null ? fresh("end") : defTag));
            String end = defTag == null ? (String) ((List<?>) dispatch.get(dispatch.size() - 1)).get(1) : null;
            List<Object> tb = L("tagbody", dispatch);
            tb.addAll(tags);
            if (end != null) tb.add(end);
            loops.pop();
            return L("block", brk, L("let", L(L(v, selector)), tb));
        }

        int ordinal(TypeElement e, Element constant) {
            int i = 0;
            for (Element x : e.getEnclosedElements()) {
                if (x.getKind() == ElementKind.ENUM_CONSTANT) {
                    if (x.equals(constant)) return i;
                    i++;
                }
            }
            return -1;
        }

        Object constValue(ExpressionTree e) {
            if (e instanceof LiteralTree l) {
                Object v = l.getValue();
                if (v instanceof Character c) return String.valueOf((int) c);
                if (v instanceof Number n && !(v instanceof Float) && !(v instanceof Double)) return String.valueOf(n.longValue());
            }
            Element el = trees.getElement(paths.get(e));
            if (el instanceof VariableElement ve && ve.getConstantValue() != null) {
                Object cv = ve.getConstantValue();
                if (cv instanceof Character c) return String.valueOf((int) c);
                if (cv instanceof Number n) return String.valueOf(n.longValue());
            }
            return null;
        }

        // ---- expressions ----
        TypeMirror type(ExpressionTree e) { return trees.getTypeMirror(paths.get(e)); }

        boolean isBool(TypeMirror t) {
            return t != null && (t.getKind() == TypeKind.BOOLEAN
                                 || (t.getKind() == TypeKind.DECLARED && desc(t).equals("Ljava/lang/Boolean;")));
        }

        // a test: a Lisp predicate over DEX values
        Object cond(ExpressionTree e) {
            e = strip(e);
            switch (e.getKind()) {
                case CONDITIONAL_AND: {
                    BinaryTree b = (BinaryTree) e;
                    return L("and", cond(b.getLeftOperand()), cond(b.getRightOperand()));
                }
                case CONDITIONAL_OR: {
                    BinaryTree b = (BinaryTree) e;
                    return L("or", cond(b.getLeftOperand()), cond(b.getRightOperand()));
                }
                case LOGICAL_COMPLEMENT: return L("not", cond(((UnaryTree) e).getExpression()));
                case BOOLEAN_LITERAL: return Boolean.TRUE.equals(((LiteralTree) e).getValue()) ? "t" : "nil";
                case LESS_THAN: case GREATER_THAN: case LESS_THAN_EQUAL: case GREATER_THAN_EQUAL:
                case EQUAL_TO: case NOT_EQUAL_TO: return compare((BinaryTree) e);
                case INSTANCE_OF: return instanceOf((InstanceOfTree) e);
                default: return L("dex-if-nez", value(e, null));
            }
        }

        ExpressionTree strip(ExpressionTree e) {
            while (e instanceof ParenthesizedTree p) e = p.getExpression();
            return e;
        }

        Object instanceOf(InstanceOfTree t) {
            Tree pat = t.getPattern();
            String td;
            String bind = null;
            if (pat instanceof BindingPatternTree bp) {
                VariableElement ve = (VariableElement) trees.getElement(paths.get(bp.getVariable()));
                locals.add(ve);
                bind = name(ve);
                if (!bindings.contains(bind)) bindings.add(bind);
                td = desc(ve.asType());
            } else if (pat != null) {
                return todoForm("instanceof pattern");
            } else td = desc(trees.getTypeMirror(paths.get(t.getType())));
            if (bind == null) return L("dex-if-nez", L("dex-instance-of", value(t.getExpression(), null), q(td)));
            String tmp = fresh("%object");
            return L("let", L(L(tmp, value(t.getExpression(), null))),
                     L("and", L("dex-if-nez", L("dex-instance-of", tmp, q(td))),
                       L("progn", L("setq", bind, L("dex-check-cast", q(td), tmp)), "t")));
        }

        Object compare(BinaryTree b) {
            String op = switch (b.getKind()) {
                case LESS_THAN -> "lt"; case GREATER_THAN -> "gt"; case LESS_THAN_EQUAL -> "le";
                case GREATER_THAN_EQUAL -> "ge"; case EQUAL_TO -> "eq"; default -> "ne";
            };
            ExpressionTree l = strip(b.getLeftOperand()), r = strip(b.getRightOperand());
            TypeMirror lt = type(l), rt = type(r);
            if (l.getKind() == Tree.Kind.NULL_LITERAL) return L("dex-if-" + op + "z", value(r, null));
            if (r.getKind() == Tree.Kind.NULL_LITERAL) return L("dex-if-" + op + "z", value(l, null));
            boolean lp = lt.getKind().isPrimitive(), rp = rt.getKind().isPrimitive();
            if (!lp && !rp) return L("dex-if-" + op, value(l, null), value(r, null));   // references
            String k = promote(lt, rt);
            Object a = numeric(l, k), c = numeric(r, k);
            if (k.equals("int")) {
                if (c.equals("0")) return L("dex-if-" + op + "z", a);
                return L("dex-if-" + op, a, c);
            }
            // long: cmp-long; float and double: cmpg for < and <=, cmpl for the rest (javac's choice for NaN)
            String cmp = k.equals("long") ? "dex-cmp-long"
                         : (op.equals("lt") || op.equals("le")) ? "dex-cmpg-" + k : "dex-cmpl-" + k;
            return L("dex-if-" + op + "z", L(cmp, a, c));
        }

        // the binary numeric promotion of two operand types, as an operand kind
        String promote(TypeMirror a, TypeMirror b) {
            String x = prim(a), y = prim(b);
            if (x.equals("double") || y.equals("double")) return "double";
            if (x.equals("float") || y.equals("float")) return "float";
            if (x.equals("long") || y.equals("long")) return "long";
            return "int";
        }

        String prim(TypeMirror t) {
            if (!t.getKind().isPrimitive()) {
                try { t = types.unboxedType(t); } catch (IllegalArgumentException e) { return "object"; }
            }
            return kind(desc(t));
        }

        // an operand converted to the kind K (unboxed and widened as Java's promotion does)
        Object numeric(ExpressionTree e, String k) {
            TypeMirror t = type(e);
            String d = desc(t);
            Object v = value(e, null);
            if (!t.getKind().isPrimitive()) {
                TypeMirror u = types.unboxedType(t);
                v = unbox(v, d);
                d = desc(u);
            }
            return convert(v, kind(d), k);
        }

        Object convert(Object v, String from, String to) {
            if (from.equals(to)) return v;
            if (from.equals("object") || to.equals("object")) return v;
            return L("dex-" + from + "-to-" + to, v);
        }

        Object unbox(Object v, String boxDesc) {
            String prim = switch (boxDesc) {
                case "Ljava/lang/Integer;" -> "int:I"; case "Ljava/lang/Long;" -> "long:J";
                case "Ljava/lang/Float;" -> "float:F"; case "Ljava/lang/Double;" -> "double:D";
                case "Ljava/lang/Boolean;" -> "boolean:Z"; case "Ljava/lang/Character;" -> "char:C";
                case "Ljava/lang/Byte;" -> "byte:B"; case "Ljava/lang/Short;" -> "short:S";
                default -> null;
            };
            if (prim == null) return v;
            String[] p = prim.split(":");
            foreignMethod(boxDesc, p[0] + "Value", "()" + p[1]);
            return L("dex-invoke-virtual", v, q(boxDesc), q(p[0] + "Value"), q("()" + p[1]));
        }

        Object box(Object v, String primDesc) {
            String box = switch (primDesc) {
                case "I" -> "Ljava/lang/Integer;"; case "J" -> "Ljava/lang/Long;"; case "F" -> "Ljava/lang/Float;";
                case "D" -> "Ljava/lang/Double;"; case "Z" -> "Ljava/lang/Boolean;"; case "C" -> "Ljava/lang/Character;";
                case "B" -> "Ljava/lang/Byte;"; case "S" -> "Ljava/lang/Short;"; default -> null;
            };
            if (box == null) return v;
            String md = "(" + primDesc + ")" + box;
            foreignMethod(box, "valueOf", md);
            return L("dex-invoke-static", q(box), q("valueOf"), q(md), v);
        }

        // a value of type FROM (descriptor) made one of type TO: boxing, unboxing, widening, narrowing constants
        Object coerce(Object v, String from, String to) {
            if (to == null || from.equals(to)) return v;
            boolean fp = from.length() == 1, tp = to.length() == 1;
            if (fp && !tp) {
                String target = switch (to) {
                    case "Ljava/lang/Integer;", "Ljava/lang/Long;", "Ljava/lang/Float;", "Ljava/lang/Double;",
                         "Ljava/lang/Boolean;", "Ljava/lang/Character;", "Ljava/lang/Byte;", "Ljava/lang/Short;" -> to;
                    default -> null;
                };
                String pd = target == null ? from : primOf(target);
                return box(convert(v, kind(from), kind(pd)), pd);
            }
            if (!fp && tp) {
                Object u = unbox(v, from);
                String fromPrim = primOf(from);
                return convert(u, kind(fromPrim == null ? to : fromPrim), kind(to));
            }
            if (fp && tp) return convert(v, kind(from), kind(to));
            return v;
        }

        String primOf(String box) {
            return switch (box) {
                case "Ljava/lang/Integer;" -> "I"; case "Ljava/lang/Long;" -> "J"; case "Ljava/lang/Float;" -> "F";
                case "Ljava/lang/Double;" -> "D"; case "Ljava/lang/Boolean;" -> "Z"; case "Ljava/lang/Character;" -> "C";
                case "Ljava/lang/Byte;" -> "B"; case "Ljava/lang/Short;" -> "S"; default -> null;
            };
        }

        Object value(ExpressionTree e, TypeMirror target) {
            Object v = valueRaw(e);
            if (target == null) return v;
            TypeMirror t = type(e);
            if (t == null || t.getKind() == TypeKind.NULL || t.getKind() == TypeKind.VOID) return v;
            return coerce(v, desc(t), desc(target));
        }

        Object valueRaw(ExpressionTree e) {
            switch (e.getKind()) {
                case PARENTHESIZED: return value(((ParenthesizedTree) e).getExpression(), null);
                case INT_LITERAL: case LONG_LITERAL: return String.valueOf(((Number) ((LiteralTree) e).getValue()).longValue());
                case CHAR_LITERAL: return String.valueOf((int) (Character) ((LiteralTree) e).getValue());
                case BOOLEAN_LITERAL: return Boolean.TRUE.equals(((LiteralTree) e).getValue()) ? "1" : "0";
                case NULL_LITERAL: return "0";
                case FLOAT_LITERAL: return constant(((LiteralTree) e).getValue(), "F");
                case DOUBLE_LITERAL: return constant(((LiteralTree) e).getValue(), "D");
                case STRING_LITERAL: return L("dex-const-string", strLit((String) ((LiteralTree) e).getValue()));
                case IDENTIFIER: return ident((IdentifierTree) e);
                case MEMBER_SELECT: return select((MemberSelectTree) e);
                case METHOD_INVOCATION: return invoke((MethodInvocationTree) e);
                case NEW_CLASS: return newClass((NewClassTree) e);
                case NEW_ARRAY: return newArray((NewArrayTree) e, type(e));
                case ARRAY_ACCESS: {
                    ArrayAccessTree a = (ArrayAccessTree) e;
                    return L("dex-aget" + slot(desc(type(e))), value(a.getExpression(), null),
                             numeric(a.getIndex(), "int"));
                }
                case ASSIGNMENT: {
                    AssignmentTree a = (AssignmentTree) e;
                    return assign(a.getVariable(), value(a.getExpression(), type(a.getVariable())));
                }
                case PLUS_ASSIGNMENT: case MINUS_ASSIGNMENT: case MULTIPLY_ASSIGNMENT: case DIVIDE_ASSIGNMENT:
                case REMAINDER_ASSIGNMENT: case AND_ASSIGNMENT: case OR_ASSIGNMENT: case XOR_ASSIGNMENT:
                case LEFT_SHIFT_ASSIGNMENT: case RIGHT_SHIFT_ASSIGNMENT: case UNSIGNED_RIGHT_SHIFT_ASSIGNMENT:
                    return compound((CompoundAssignmentTree) e, false);
                case PREFIX_INCREMENT: case PREFIX_DECREMENT: case POSTFIX_INCREMENT: case POSTFIX_DECREMENT:
                    return increment((UnaryTree) e, false);
                case UNARY_MINUS: {
                    UnaryTree u = (UnaryTree) e;
                    String k = prim(type(e));
                    return L("dex-neg-" + k, numeric(u.getExpression(), k));
                }
                case UNARY_PLUS: return numeric(((UnaryTree) e).getExpression(), prim(type(e)));
                case BITWISE_COMPLEMENT: {
                    UnaryTree u = (UnaryTree) e;
                    String k = prim(type(e));
                    return L("dex-not-" + k, numeric(u.getExpression(), k));
                }
                case LOGICAL_COMPLEMENT: case CONDITIONAL_AND: case CONDITIONAL_OR: case LESS_THAN: case GREATER_THAN:
                case LESS_THAN_EQUAL: case GREATER_THAN_EQUAL: case EQUAL_TO: case NOT_EQUAL_TO: case INSTANCE_OF:
                    return L("b2i", cond(e));
                case CONDITIONAL_EXPRESSION: {
                    ConditionalExpressionTree c = (ConditionalExpressionTree) e;
                    TypeMirror t = type(e);
                    return L("if", cond(c.getCondition()), value(c.getTrueExpression(), t), value(c.getFalseExpression(), t));
                }
                case TYPE_CAST: return cast((TypeCastTree) e);
                case LAMBDA_EXPRESSION: return lambda((LambdaExpressionTree) e);
                case MEMBER_REFERENCE: return memberRef((MemberReferenceTree) e);
                case SWITCH_EXPRESSION: {
                    SwitchExpressionTree s = (SwitchExpressionTree) e;
                    return switchCommon(s.getExpression(), s.getCases(), true);
                }
                default:
                    if (e instanceof BinaryTree b) return binaryOp(b);
                    return todoForm("expression " + e.getKind());
            }
        }

        Object binaryOp(BinaryTree b) {
            TypeMirror t = type(b);
            String rd = desc(t);
            if (b.getKind() == Tree.Kind.PLUS && rd.equals("Ljava/lang/String;")) return concat(b);
            String k = prim(t);
            String op = switch (b.getKind()) {
                case PLUS -> "add"; case MINUS -> "sub"; case MULTIPLY -> "mul"; case DIVIDE -> "div";
                case REMAINDER -> "rem"; case AND -> "and"; case OR -> "or"; case XOR -> "xor";
                case LEFT_SHIFT -> "shl"; case RIGHT_SHIFT -> "shr"; case UNSIGNED_RIGHT_SHIFT -> "ushr";
                default -> null;
            };
            if (op == null) return todoForm("binary " + b.getKind());
            if (k.equals("boolean")) k = "int";
            boolean shift = op.equals("shl") || op.equals("shr") || op.equals("ushr");
            Object l = numeric(b.getLeftOperand(), k);
            Object r = numeric(b.getRightOperand(), shift ? "int" : k);
            if (isBool(t)) return L("dex-" + op + "-int", l, r);
            return L("dex-" + op + "-" + k, l, r);
        }

        // string concatenation as d8 makes it for an API level below 26: a StringBuilder
        Object concat(BinaryTree b) {
            List<ExpressionTree> parts = new ArrayList<>();
            flatten(b, parts);
            String sb = fresh("%builder"), sbd = "Ljava/lang/StringBuilder;";
            List<Object> let = L("let", L(L(sb, L("dex-new-instance", q(sbd)))));
            let.add(L("dex-invoke-direct", sb, q(sbd), q("<init>"), q("()V")));
            foreignMethod(sbd, "<init>", "()V");
            for (ExpressionTree p : parts) {
                String pd = desc(type(p));
                String ad = switch (pd) {
                    case "I", "B", "S" -> "I"; case "J", "F", "D", "C", "Z" -> pd;
                    case "Ljava/lang/String;", "Ljava/lang/CharSequence;" -> pd;
                    default -> pd.startsWith("[C") ? "[C" : "Ljava/lang/Object;";
                };
                String md = "(" + ad + ")" + sbd;
                foreignMethod(sbd, "append", md);
                let.add(L("dex-invoke-virtual", sb, q(sbd), q("append"), q(md), value(p, null)));
            }
            foreignMethod(sbd, "toString", "()Ljava/lang/String;");
            let.add(L("dex-invoke-virtual", sb, q(sbd), q("toString"), q("()Ljava/lang/String;")));
            return let;
        }

        void flatten(ExpressionTree e, List<ExpressionTree> out) {
            e = strip(e);
            if (e instanceof BinaryTree b && e.getKind() == Tree.Kind.PLUS && desc(type(e)).equals("Ljava/lang/String;")) {
                flatten(b.getLeftOperand(), out);
                flatten(b.getRightOperand(), out);
            } else out.add(e);
        }

        Object cast(TypeCastTree c) {
            TypeMirror to = type(c), from = type(c.getExpression());
            String td = desc(to), fd = desc(from);
            if (to.getKind().isPrimitive()) {
                if (from.getKind().isPrimitive()) return narrow(value(c.getExpression(), null), fd, td);
                return coerce(value(c.getExpression(), null), fd, td);
            }
            if (from.getKind().isPrimitive()) return coerce(value(c.getExpression(), null), fd, td);
            if (types.isAssignable(types.erasure(from), types.erasure(to))) return value(c.getExpression(), null);
            return L("dex-check-cast", q(td), value(c.getExpression(), null));
        }

        // a primitive conversion: Dalvik's x-to-y, and int-to-byte/char/short for the narrow ones
        Object narrow(Object v, String fd, String td) {
            String fk = kind(fd), tk = kind(td);
            if (fd.equals(td)) return v;
            Object w = fk.equals(tk) ? v : L("dex-" + fk + "-to-" + tk, v);
            if (td.equals("B") || td.equals("C") || td.equals("S")) {
                if (fd.equals("B") && td.equals("S")) return v;
                String n = td.equals("B") ? "byte" : td.equals("C") ? "char" : "short";
                return L("dex-int-to-" + n, w);
            }
            return w;
        }

        // ---- names, fields and places ----
        Object ident(IdentifierTree id) {
            String n = id.getName().toString();
            if (n.equals("this")) return "this";
            Element e = trees.getElement(paths.get(id));
            if (e == null) return todoForm("identifier " + n);
            if (e instanceof VariableElement ve) {
                if (isLocal(ve)) {
                    if (locals.contains(ve) || names.containsKey(ve)) return name(ve);
                    return capturedLocal(ve);
                }
                if (ve.getKind() == ElementKind.FIELD || ve.getKind() == ElementKind.ENUM_CONSTANT)
                    return fieldGet(ve, null, id);
            }
            return todoForm("identifier kind " + e.getKind());
        }

        // a local of an enclosing method, read in a local or anonymous class through its val$ field
        Object capturedLocal(VariableElement ve) {
            Object obj = "this";
            ClassInfo c = ci;
            while (c != null) {
                if (c.captures.contains(ve)) {
                    String fd = desc(ve.asType());
                    return L("dex-iget" + slot(fd), obj, q(c.desc), q("val$" + ve.getSimpleName()), q(fd));
                }
                if (c.outer == null) break;
                obj = L("dex-iget-object", obj, q(c.desc), q("this$0"), q("L" + binary(c.outer) + ";"));
                c = infos.get(c.outer);
            }
            return name(ve);
        }

        // the object an unqualified instance member of OWNER is read on: this, or an outer instance
        Object receiverFor(TypeElement owner) {
            Object obj = "this";
            ClassInfo c = ci;
            while (c != null) {
                if (types.isSubtype(types.erasure(c.el.asType()), types.erasure(owner.asType()))) return obj;
                if (c.outer == null) break;
                obj = L("dex-iget-object", obj, q(c.desc), q("this$0"), q("L" + binary(c.outer) + ";"));
                c = infos.get(c.outer);
            }
            return "this";
        }

        TypeElement qualifier(TypeElement owner) {
            ClassInfo c = ci;
            while (c != null) {
                if (types.isSubtype(types.erasure(c.el.asType()), types.erasure(owner.asType()))) return c.el;
                if (c.outer == null) break;
                c = infos.get(c.outer);
            }
            return owner;
        }

        Object fieldGet(VariableElement ve, Object obj, ExpressionTree site) {
            TypeElement owner = (TypeElement) ve.getEnclosingElement();
            String fd = desc(ve.asType());
            String od = "L" + binary(owner) + ";";
            if (!isSource(owner)) foreignField(od, ve.getSimpleName().toString(), fd);
            if (ve.getModifiers().contains(Modifier.STATIC))
                return L("dex-sget" + slot(fd), q(od), q(ve.getSimpleName().toString()), q(fd));
            if (obj == null) obj = receiverFor(owner);
            return L("dex-iget" + slot(fd), obj, q(od), q(ve.getSimpleName().toString()), q(fd));
        }

        Object select(MemberSelectTree s) {
            String n = s.getIdentifier().toString();
            if (n.equals("class")) return L("dex-const-class", q(desc(trees.getTypeMirror(paths.get(s.getExpression())))));
            if (n.equals("this")) {
                TypeElement outer = (TypeElement) trees.getElement(paths.get(s.getExpression()));
                return receiverFor(outer);
            }
            TypeMirror et = trees.getTypeMirror(paths.get(s.getExpression()));
            if (n.equals("length") && et != null && et.getKind() == TypeKind.ARRAY)
                return L("dex-array-length", value(s.getExpression(), null));
            Element e = trees.getElement(paths.get(s));
            if (e instanceof VariableElement ve && (ve.getKind() == ElementKind.FIELD || ve.getKind() == ElementKind.ENUM_CONSTANT)) {
                if (ve.getModifiers().contains(Modifier.STATIC)) return fieldGet(ve, null, s);
                return fieldGet(ve, value(s.getExpression(), null), s);
            }
            return todoForm("select " + (e == null ? "?" : e.getKind()));
        }

        // a place: its read and its write, with what must be computed once before both
        class Place {
            List<Object> binds = L();
            Object get;
            java.util.function.Function<Object, Object> set;
            String desc;
        }

        Place place(ExpressionTree t) {
            t = strip(t);
            Place p = new Place();
            p.desc = desc(type(t));
            Element e = t instanceof IdentifierTree || t instanceof MemberSelectTree ? trees.getElement(paths.get(t)) : null;
            if (t instanceof IdentifierTree && e instanceof VariableElement ve && isLocal(ve)) {
                String n = name(ve);
                p.get = n;
                p.set = v -> L("setq", n, v);
                return p;
            }
            if (e instanceof VariableElement ve && ve.getKind() == ElementKind.FIELD) {
                TypeElement owner = (TypeElement) ve.getEnclosingElement();
                String od = "L" + binary(owner) + ";", fn = ve.getSimpleName().toString(), fd = desc(ve.asType());
                if (!isSource(owner)) foreignField(od, fn, fd);
                if (ve.getModifiers().contains(Modifier.STATIC)) {
                    p.get = L("dex-sget" + slot(fd), q(od), q(fn), q(fd));
                    p.set = v -> L("dex-sput" + slot(fd), q(od), q(fn), q(fd), v);
                    return p;
                }
                Object obj = t instanceof MemberSelectTree ms ? value(ms.getExpression(), null) : receiverFor(owner);
                if (!(obj instanceof String)) {
                    String tmp = fresh("%object");
                    p.binds.add(L(tmp, obj));
                    obj = tmp;
                }
                Object o = obj;
                p.get = L("dex-iget" + slot(fd), o, q(od), q(fn), q(fd));
                p.set = v -> L("dex-iput" + slot(fd), o, q(od), q(fn), q(fd), v);
                return p;
            }
            if (t instanceof ArrayAccessTree a) {
                String arr = fresh("%array"), idx = fresh("%index");
                p.binds.add(L(arr, value(a.getExpression(), null)));
                p.binds.add(L(idx, numeric(a.getIndex(), "int")));
                String sl = slot(p.desc);
                p.get = L("dex-aget" + sl, arr, idx);
                p.set = v -> L("dex-aput" + sl, arr, idx, v);
                return p;
            }
            String what = "place " + t.getKind();
            p.get = todoForm(what);
            p.set = v -> todoForm(what);
            return p;
        }

        Object withBinds(Place p, Object form) {
            if (p.binds.isEmpty()) return form;
            return L("let*", p.binds, form);
        }

        Object assign(ExpressionTree var, Object value) {
            Place p = place(var);
            if (p.get instanceof String) return L("setq", p.get, value);   // a local: setq's value is the value
            String tmp = fresh("%value");
            return withBinds(p, L("let", L(L(tmp, value)), p.set.apply(tmp), tmp));
        }

        Object compound(CompoundAssignmentTree c, boolean stmt) {
            Place p = place(c.getVariable());
            TypeMirror vt = type(c.getVariable());
            String vd = desc(vt);
            Object result;
            if (c.getKind() == Tree.Kind.PLUS_ASSIGNMENT && vd.equals("Ljava/lang/String;")) {
                String sbd = "Ljava/lang/StringBuilder;", sb = fresh("%builder");
                String ad = desc(type(c.getExpression()));
                ad = ad.length() == 1 ? (ad.equals("B") || ad.equals("S") ? "I" : ad)
                                      : ad.equals("Ljava/lang/String;") ? ad : "Ljava/lang/Object;";
                foreignMethod(sbd, "<init>", "()V");
                foreignMethod(sbd, "append", "(Ljava/lang/String;)" + sbd);
                foreignMethod(sbd, "append", "(" + ad + ")" + sbd);
                foreignMethod(sbd, "toString", "()Ljava/lang/String;");
                result = L("let", L(L(sb, L("dex-new-instance", q(sbd)))),
                           L("dex-invoke-direct", sb, q(sbd), q("<init>"), q("()V")),
                           L("dex-invoke-virtual", sb, q(sbd), q("append"), q("(Ljava/lang/String;)" + sbd), p.get),
                           L("dex-invoke-virtual", sb, q(sbd), q("append"), q("(" + ad + ")" + sbd), value(c.getExpression(), null)),
                           L("dex-invoke-virtual", sb, q(sbd), q("toString"), q("()Ljava/lang/String;")));
            } else {
                String op = switch (c.getKind()) {
                    case PLUS_ASSIGNMENT -> "add"; case MINUS_ASSIGNMENT -> "sub"; case MULTIPLY_ASSIGNMENT -> "mul";
                    case DIVIDE_ASSIGNMENT -> "div"; case REMAINDER_ASSIGNMENT -> "rem"; case AND_ASSIGNMENT -> "and";
                    case OR_ASSIGNMENT -> "or"; case XOR_ASSIGNMENT -> "xor"; case LEFT_SHIFT_ASSIGNMENT -> "shl";
                    case RIGHT_SHIFT_ASSIGNMENT -> "shr"; default -> "ushr";
                };
                boolean shift = op.startsWith("sh") || op.equals("ushr");
                String vk = prim(vt);
                String k = shift ? (vk.equals("long") ? "long" : "int") : promote(vt, type(c.getExpression()));
                if (k.equals("boolean")) k = "int";
                Object cur = vt.getKind().isPrimitive() ? convert(p.get, kind(vd), k) : convert(unbox(p.get, vd), vk, k);
                Object rhs = numeric(c.getExpression(), shift ? "int" : k);
                Object r = L("dex-" + op + "-" + k, cur, rhs);
                result = vt.getKind().isPrimitive() ? narrow(r, k.equals("int") ? "I" : k.equals("long") ? "J"
                                                                 : k.equals("float") ? "F" : "D", vd)
                                                    : box(narrow(r, k.equals("int") ? "I" : k.equals("long") ? "J"
                                                                    : k.equals("float") ? "F" : "D", primOf(vd)), primOf(vd));
            }
            if (p.get instanceof String n) return L("setq", n, result);
            if (stmt) return withBinds(p, p.set.apply(result));
            String tmp = fresh("%value");
            return withBinds(p, L("let", L(L(tmp, result)), p.set.apply(tmp), tmp));
        }

        Object increment(UnaryTree u, boolean stmt) {
            Place p = place(u.getExpression());
            TypeMirror vt = type(u.getExpression());
            String vd = desc(vt);
            boolean pre = u.getKind() == Tree.Kind.PREFIX_INCREMENT || u.getKind() == Tree.Kind.PREFIX_DECREMENT;
            String op = (u.getKind() == Tree.Kind.PREFIX_INCREMENT || u.getKind() == Tree.Kind.POSTFIX_INCREMENT) ? "add" : "sub";
            String pd = vt.getKind().isPrimitive() ? vd : primOf(vd);
            if (pd == null) return todoForm("increment of " + vd);
            String k = kind(pd);
            String old = fresh("%old");
            Object one = switch (k) {
                case "float" -> L("dex-const-float", "#x3F800000");
                case "double" -> L("dex-const-double", "#x3FF0000000000000");
                default -> "1";
            };
            Object oldv = vt.getKind().isPrimitive() ? old : unbox(old, vd);
            Object nv = narrow(L("dex-" + op + "-" + k, oldv, one), k.equals("int") ? "I" : pd, pd);
            if (!vt.getKind().isPrimitive()) nv = box(nv, pd);
            if (stmt || (pre && p.get instanceof String)) {
                Object direct = nv;
                // the old value read in place: (dex-add-int x 1) with no temporary
                direct = substitute(direct, old, p.get);
                return withBinds(p, p.set.apply(direct));
            }
            String nn = fresh("%new");
            return withBinds(p, L("let*", L(L(old, p.get), L(nn, nv)), p.set.apply(nn), pre ? nn : old));
        }

        Object substitute(Object form, String var, Object with) {
            if (form instanceof String a) return a.equals(var) ? with : a;
            List<Object> out = new ArrayList<>();
            for (Object x : (List<?>) form) out.add(substitute(x, var, with));
            return out;
        }

        // ---- calls ----
        List<Object> arguments(ExecutableElement m, List<? extends ExpressionTree> args) {
            List<Object> out = new ArrayList<>();
            List<? extends VariableElement> ps = m.getParameters();
            boolean varargsCall = false;
            if (m.isVarArgs()) {
                if (args.size() != ps.size()) varargsCall = true;
                else {
                    TypeMirror last = type(args.get(args.size() - 1));
                    TypeMirror pt = ps.get(ps.size() - 1).asType();
                    varargsCall = last.getKind() != TypeKind.NULL && !types.isAssignable(types.erasure(last), types.erasure(pt));
                }
            }
            int fixed = varargsCall ? ps.size() - 1 : ps.size();
            for (int i = 0; i < fixed && i < args.size(); i++) out.add(value(args.get(i), ps.get(i).asType()));
            if (varargsCall) {
                ArrayType at = (ArrayType) types.erasure(ps.get(ps.size() - 1).asType());
                String ad = desc(at), cd = ad.substring(1);
                String tmp = fresh("%varargs");
                List<Object> let = L("let", L(L(tmp, L("dex-new-array", q(ad), String.valueOf(args.size() - fixed)))));
                for (int i = fixed; i < args.size(); i++)
                    let.add(L("dex-aput" + slot(cd), tmp, String.valueOf(i - fixed), value(args.get(i), at.getComponentType())));
                let.add(tmp);
                out.add(let);
            }
            return out;
        }

        void foreignIfNeeded(String owner, String name, String md) {
            if (owner.startsWith("[")) return;
            TypeElement te = els.getTypeElement(owner.substring(1, owner.length() - 1).replace('/', '.').replace('$', '.'));
            if (te == null || !isSource(te)) foreignMethod(owner, name, md);
        }

        Object invoke(MethodInvocationTree mi) {
            ExecutableElement m = (ExecutableElement) trees.getElement(paths.get(mi));
            if (m == null) return todoForm("call of an unresolved method");
            ExpressionTree sel = mi.getMethodSelect();
            String selName = sel instanceof IdentifierTree id ? id.getName().toString()
                             : ((MemberSelectTree) sel).getIdentifier().toString();
            TypeElement owner = (TypeElement) m.getEnclosingElement();
            String md = mdesc(m);
            List<Object> args = arguments(m, mi.getArguments());
            if (m.getKind() == ElementKind.CONSTRUCTOR) {
                // this(...) or super(...)
                String od = "L" + binary(owner) + ";";
                List<Object> f = L("dex-invoke-direct", "this", q(od), q("<init>"), q(md));
                if (owner.getKind() == ElementKind.ENUM) { f.add("%name"); f.add("%ordinal"); }
                ClassInfo oi = infos.get(owner);
                if (oi != null && oi.outer != null) {
                    f.add(selName.equals("this") ? "%outer" : sel instanceof MemberSelectTree ms
                                                              ? value(ms.getExpression(), null) : receiverFor(oi.outer));
                } else if (oi == null && md.startsWith("(L") && owner.getNestingKind() == NestingKind.MEMBER
                           && !owner.getModifiers().contains(Modifier.STATIC)) {
                    f.add(L("dex-iget-object", "this", q(ci.desc), q("this$0"), q(ci.outer == null ? "Ljava/lang/Object;"
                                                                                       : "L" + binary(ci.outer) + ";")));
                }
                f.addAll(args);
                if (oi != null && !selName.equals("this")) for (VariableElement c : oi.captures) f.add(capturedLocal(c));
                else if (oi != null) for (VariableElement c : oi.captures) f.add(name(c));
                if (!isSource(owner)) foreignMethod(od, "<init>", md);
                return f;
            }
            boolean isStatic = m.getModifiers().contains(Modifier.STATIC);
            Object recv = null;
            TypeElement qual = owner;
            boolean isSuper = false;
            if (sel instanceof MemberSelectTree ms) {
                ExpressionTree r = ms.getExpression();
                Element re = trees.getElement(paths.get(r));
                boolean typeName = re instanceof TypeElement && !(r.toString().equals("this")) && !r.toString().endsWith(".this")
                                   && !r.toString().equals("super") && !r.toString().endsWith(".super");
                if (r.toString().equals("super") || r.toString().endsWith(".super")) {
                    isSuper = true;
                    recv = r.toString().equals("super") ? "this" : receiverFor((TypeElement) trees.getElement(paths.get(((MemberSelectTree) r).getExpression())));
                    if (owner.getKind().isInterface()) qual = owner;
                    else qual = (TypeElement) ((DeclaredType) ci.el.getSuperclass()).asElement();
                } else if (!typeName) {
                    TypeMirror rt = type(r);
                    if (!isStatic) recv = value(r, null);
                    if (rt != null && rt.getKind() == TypeKind.DECLARED) qual = (TypeElement) ((DeclaredType) types.erasure(rt)).asElement();
                    else if (rt != null && rt.getKind() == TypeKind.TYPEVAR)
                        qual = (TypeElement) ((DeclaredType) types.erasure(rt)).asElement();
                    if (isStatic) qual = owner;
                } else if (re instanceof TypeElement rte) qual = isStatic ? owner : rte;
            } else if (!isStatic) {
                recv = receiverFor(owner);
                qual = qualifier(owner);
            }
            if (qual.getKind().isInterface() && desc(qual.asType()).equals("Ljava/lang/Object;")) qual = owner;
            String qd = "L" + binary(qual) + ";";
            if (sel instanceof MemberSelectTree ms2 && type(ms2.getExpression()) != null
                && type(ms2.getExpression()).getKind() == TypeKind.ARRAY && !isStatic) qd = desc(type(ms2.getExpression()));
            String op;
            if (isStatic) op = "dex-invoke-static";
            else if (isSuper) op = "dex-invoke-super";
            else if (m.getModifiers().contains(Modifier.PRIVATE) && isSource(owner)) op = "dex-invoke-direct";
            else if (qual.getKind().isInterface()) op = "dex-invoke-interface";
            else op = "dex-invoke-virtual";
            if (!isSource(owner) || !isSource(qual)) foreignIfNeeded(qd, m.getSimpleName().toString(), md);
            List<Object> f = L(op);
            if (recv != null) f.add(recv);
            f.addAll(List.of(q(qd), q(m.getSimpleName().toString()), q(md)));
            f.addAll(args);
            // a generic method's result, erased, is cast back where javac casts it
            TypeMirror rt = type(mi);
            if (rt != null && !rt.getKind().isPrimitive() && rt.getKind() != TypeKind.VOID) {
                String erased = desc(m.getReturnType()), used = desc(rt);
                if (!erased.equals(used) && !types.isAssignable(types.erasure(m.getReturnType()), types.erasure(rt)))
                    return L("dex-check-cast", q(used), f);
            }
            return f;
        }

        Object newClass(NewClassTree nc) {
            ExecutableElement ctor = (ExecutableElement) trees.getElement(paths.get(nc));
            if (ctor == null) return todoForm("new of an unresolved constructor");
            TypeElement cls;
            if (nc.getClassBody() != null) cls = (TypeElement) trees.getElement(paths.get(nc.getClassBody()));
            else cls = (TypeElement) ctor.getEnclosingElement();
            String cd = "L" + binary(cls) + ";";
            ClassInfo ci2 = infos.get(cls);
            String md;
            List<Object> args = new ArrayList<>();
            if (nc.getClassBody() != null) {
                // an anonymous class: its constructor takes the outer instance, the super constructor's arguments
                // and the captures
                StringBuilder b = new StringBuilder("(");
                if (ci2 != null && ci2.outer != null) { b.append("L").append(binary(ci2.outer)).append(";"); args.add(receiverFor(ci2.outer)); }
                for (VariableElement p : ctor.getParameters()) b.append(desc(p.asType()));
                args.addAll(arguments(ctor, nc.getArguments()));
                if (ci2 != null) for (VariableElement c : ci2.captures) { b.append(desc(c.asType())); args.add(capturedLocal(c)); }
                md = b.append(")V").toString();
            } else {
                md = ctorDesc(ctor);
                if (ci2 != null && ci2.outer != null)
                    args.add(nc.getEnclosingExpression() != null ? value(nc.getEnclosingExpression(), null) : receiverFor(ci2.outer));
                else if (ci2 == null && cls.getNestingKind() == NestingKind.MEMBER && !cls.getModifiers().contains(Modifier.STATIC)
                         && cls.getEnclosingElement() instanceof TypeElement o && !o.getKind().isInterface())
                    args.add(nc.getEnclosingExpression() != null ? value(nc.getEnclosingExpression(), null) : receiverFor(o));
                args.addAll(arguments(ctor, nc.getArguments()));
                if (ci2 != null) for (VariableElement c : ci2.captures) args.add(locals.contains(c) ? name(c) : capturedLocal(c));
            }
            if (!isSource(cls)) foreignMethod(cd, "<init>", md);
            String o = fresh("%new");
            List<Object> init = L("dex-invoke-direct", o, q(cd), q("<init>"), q(md));
            init.addAll(args);
            return L("let", L(L(o, L("dex-new-instance", q(cd)))), init, o);
        }

        Object newArray(NewArrayTree na, TypeMirror t) {
            String ad = desc(t);
            if (na.getInitializers() != null) {
                String cd = ad.substring(1);
                TypeMirror ct = ((ArrayType) types.erasure(t)).getComponentType();
                String tmp = fresh("%array");
                List<Object> let = L("let", L(L(tmp, L("dex-new-array", q(ad), String.valueOf(na.getInitializers().size())))));
                int i = 0;
                for (ExpressionTree e : na.getInitializers()) {
                    Object v = e instanceof NewArrayTree inner ? newArray(inner, ct) : value(e, ct);
                    let.add(L("dex-aput" + slot(cd), tmp, String.valueOf(i++), v));
                }
                let.add(tmp);
                return let;
            }
            List<? extends ExpressionTree> dims = na.getDimensions();
            if (dims.size() == 1) return L("dex-new-array", q(ad), numeric(dims.get(0), "int"));
            // several dimensions: java.lang.reflect.Array.newInstance over filled-new-array, as d8 does
            List<Object> filled = L("dex-filled-new-array", q("[I"));
            for (ExpressionTree d : dims) filled.add(numeric(d, "int"));
            String inner = ad.substring(dims.size());
            Object comp = inner.length() == 1 ? L("dex-sget-object", q(boxOfPrim(inner)), q("TYPE"), q("Ljava/lang/Class;"))
                                              : L("dex-const-class", q(inner));
            String md = "(Ljava/lang/Class;[I)Ljava/lang/Object;";
            foreignMethod("Ljava/lang/reflect/Array;", "newInstance", md);
            return L("dex-check-cast", q(ad), L("dex-invoke-static", q("Ljava/lang/reflect/Array;"), q("newInstance"), q(md), comp, filled));
        }

        String boxOfPrim(String p) {
            return switch (p) {
                case "I" -> "Ljava/lang/Integer;"; case "J" -> "Ljava/lang/Long;"; case "F" -> "Ljava/lang/Float;";
                case "D" -> "Ljava/lang/Double;"; case "Z" -> "Ljava/lang/Boolean;"; case "C" -> "Ljava/lang/Character;";
                case "B" -> "Ljava/lang/Byte;"; default -> "Ljava/lang/Short;";
            };
        }

        Object enumConstant(ClassInfo ci, NewClassTree nc, String constName, int ordinal) {
            ExecutableElement ctor = (ExecutableElement) trees.getElement(paths.get(nc));
            TypeElement cls = nc.getClassBody() != null ? (TypeElement) trees.getElement(paths.get(nc.getClassBody())) : ci.el;
            String cd = "L" + binary(cls) + ";";
            StringBuilder md = new StringBuilder("(Ljava/lang/String;I");
            for (VariableElement p : ctor.getParameters()) md.append(desc(p.asType()));
            md.append(")V");
            String o = fresh("%new");
            List<Object> init = L("dex-invoke-direct", o, q(cd), q("<init>"), q(md.toString()),
                                  L("dex-const-string", q(constName)), String.valueOf(ordinal));
            init.addAll(arguments(ctor, nc.getArguments()));
            return L("let", L(L(o, L("dex-new-instance", q(cd)))), init, o);
        }

        // ---- lambdas and method references: invoke-custom over a synthetic method, as javac makes them ----
        ExecutableElement samOf(TypeMirror fi) {
            TypeElement te = (TypeElement) ((DeclaredType) types.erasure(fi)).asElement();
            for (Element e : els.getAllMembers(te)) {
                if (e.getKind() == ElementKind.METHOD && e.getModifiers().contains(Modifier.ABSTRACT)) {
                    ExecutableElement m = (ExecutableElement) e;
                    TypeElement o = (TypeElement) m.getEnclosingElement();
                    if (o.getQualifiedName().contentEquals("java.lang.Object")) continue;
                    String n = m.getSimpleName().toString();
                    if ((n.equals("equals") && m.getParameters().size() == 1) || (n.equals("hashCode") && m.getParameters().isEmpty())
                        || (n.equals("toString") && m.getParameters().isEmpty())) continue;
                    return m;
                }
            }
            return null;
        }

        Object lambda(LambdaExpressionTree lt) {
            TypeMirror fi = type(lt);
            ExecutableElement sam = samOf(fi);
            if (sam == null) return todoForm("lambda without a functional interface");
            String fid = desc(fi);
            List<VariableElement> caps = freeLocals(lt.getBody());
            for (VariableTree p : lt.getParameters()) caps.remove(trees.getElement(paths.get(p)));
            // a lambda uses this when it names this, an instance member, or a capture of the class
            boolean usesThis = !isStatic && usesInstance(lt.getBody());
            String mname = "lambda$" + (me == null ? "static" : me.getKind() == ElementKind.CONSTRUCTOR ? "new"
                                                                : me.getSimpleName().toString()) + "$" + ci.lambdas++;
            Body lb = new Body(ci, null, !usesThis);
            lb.retBlock = "method";
            List<Object> args = L();
            StringBuilder md = new StringBuilder("(");
            List<Object> capVals = new ArrayList<>();
            for (VariableElement c : caps) {
                args.add(L(lb.name(c), jtype(desc(c.asType()))));
                lb.locals.add(c);
                md.append(desc(c.asType()));
                capVals.add(locals.contains(c) || names.containsKey(c) ? name(c) : capturedLocal(c));
            }
            ExecutableType st = (ExecutableType) types.asMemberOf((DeclaredType) fi, sam);
            for (VariableTree p : lt.getParameters()) {
                VariableElement ve = (VariableElement) trees.getElement(paths.get(p));
                lb.locals.add(ve);
                args.add(L(lb.name(ve), jtype(desc(ve.asType()))));
                md.append(desc(ve.asType()));
            }
            TypeMirror ret = st.getReturnType();
            md.append(")").append(desc(ret));
            lb.lambdaRet = ret;
            List<Object> body = new ArrayList<>();
            if (lt.getBodyKind() == LambdaExpressionTree.BodyKind.EXPRESSION) {
                ExpressionTree be = (ExpressionTree) lt.getBody();
                if (ret.getKind() == TypeKind.VOID) body.add(lb.value(be, null));
                else body.add(L("return-from", "method", lb.value(be, ret)));
            } else body.addAll(lb.block(((BlockTree) lt.getBody()).getStatements()));
            List<Object> access = usesThis ? L(":private", ":synthetic") : L(":private", ":static", ":synthetic");
            List<Object> f = L("defjava", q(ci.desc), q(mname), q(md.toString()), ":ret", jtype(desc(ret)), ":args", args,
                               ":access", access, lb.wrap(body));
            ci.extraMethods.add(f);
            nMethods++;
            nBodies++;
            String samd = mdesc(sam);
            List<Object> call = L("dex-invoke-custom", q(fid), q(sam.getSimpleName().toString()), q(samd),
                                  L(usesThis ? ":invoke-direct" : ":invoke-static", q(ci.desc), q(mname), q(md.toString())));
            if (usesThis) call.add("this");
            call.addAll(capVals);
            return call;
        }

        boolean usesInstance(Tree body) {
            boolean[] uses = {false};
            new TreeScanner<Void, Void>() {
                @Override public Void visitIdentifier(IdentifierTree id, Void p) {
                    String n = id.getName().toString();
                    if (n.equals("this") || n.equals("super")) { uses[0] = true; return null; }
                    Element e = trees.getElement(paths.get(id));
                    if (e != null && (e.getKind() == ElementKind.FIELD || e.getKind() == ElementKind.METHOD)
                        && !e.getModifiers().contains(Modifier.STATIC)) uses[0] = true;
                    if (e instanceof VariableElement ve && isLocal(ve) && !locals.contains(ve) && !names.containsKey(ve)) {
                        for (ClassInfo c = ci; c != null; c = c.outer == null ? null : infos.get(c.outer))
                            if (c.captures.contains(ve)) uses[0] = true;
                    }
                    return null;
                }
                @Override public Void visitMethodInvocation(MethodInvocationTree mi, Void p) {
                    if (mi.getMethodSelect() instanceof IdentifierTree id) {
                        Element e = trees.getElement(paths.get(mi));
                        if (e != null && !e.getModifiers().contains(Modifier.STATIC)) uses[0] = true;
                        if (id.getName().contentEquals("this") || id.getName().contentEquals("super")) uses[0] = true;
                    }
                    return super.visitMethodInvocation(mi, p);
                }
                @Override public Void visitNewClass(NewClassTree nc, Void p) {
                    TypeElement cls = nc.getClassBody() != null ? (TypeElement) trees.getElement(paths.get(nc.getClassBody())) : null;
                    if (cls == null) {
                        ExecutableElement c = (ExecutableElement) trees.getElement(paths.get(nc));
                        if (c != null) cls = (TypeElement) c.getEnclosingElement();
                    }
                    ClassInfo i = cls == null ? null : infos.get(cls);
                    if (i != null && i.outer != null && nc.getEnclosingExpression() == null) uses[0] = true;
                    return super.visitNewClass(nc, p);
                }
            }.scan(body, null);
            return uses[0];
        }

        Object memberRef(MemberReferenceTree mr) {
            TypeMirror fi = type(mr);
            ExecutableElement sam = samOf(fi);
            Element target = trees.getElement(paths.get(mr));
            if (sam == null || !(target instanceof ExecutableElement m)) return todoForm("method reference");
            TypeElement owner = (TypeElement) m.getEnclosingElement();
            String od = "L" + binary(owner) + ";";
            String md = mdesc(m);
            String name = m.getKind() == ElementKind.CONSTRUCTOR ? "<init>" : m.getSimpleName().toString();
            if (!isSource(owner)) foreignMethod(od, name, md);
            String kindName;
            List<Object> bound = new ArrayList<>();
            ExpressionTree qe = mr.getQualifierExpression();
            Element qel = trees.getElement(paths.get(qe));
            boolean typeQual = qel instanceof TypeElement && !qe.toString().equals("this") && !qe.toString().equals("super");
            if (m.getKind() == ElementKind.CONSTRUCTOR) kindName = ":new-instance";
            else if (m.getModifiers().contains(Modifier.STATIC)) kindName = ":invoke-static";
            else {
                kindName = owner.getKind().isInterface() ? ":invoke-interface" : ":invoke-virtual";
                if (qe.toString().equals("super")) { kindName = ":invoke-super"; bound.add("this"); }
                else if (!typeQual) bound.add(value(qe, null));
            }
            List<Object> call = L("dex-invoke-custom", q(desc(fi)), q(sam.getSimpleName().toString()), q(mdesc(sam)),
                                  L(kindName, q(od), q(name), q(md)));
            call.addAll(bound);
            return call;
        }
    }
}
