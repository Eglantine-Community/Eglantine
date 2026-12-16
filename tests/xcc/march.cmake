# SPDX-License-Identifier: GPL-3.0-or-later
# -march, -mtune, -mcpu, -m32 and -m64 of xcc (tools/xcc/README.md, "The CPU of the link"):
# - each level's macros after -E are those GCC 16.2.1 defines for it ([GCC16]; the table below is what gcc -E
#   gave for march.c), and -mcpu= is -march=;
# - -march=native gives the macros of a level or a core (when xcc can read CPUID);
# - -march=CORE gives the features its cost model lists over the x86-64 baseline (#1895): a subset of GCC's, which
#   adds the features no model lists (znver4: __LAHF_SAHF__ and __XSAVE__; core2: __LAHF_SAHF__);
# - -mtune, -mcpu and -march=CORE name the tree's cost model (src/isa/x86/cost, src/isa/a64/cost.lisp, generic-cpu),
#   GCC's other core names through cmake/costauto.cmake, and each model of the tree is found by its own core's name;
# - a CPU without long mode for a target of 64 bits, a core whose model is another core's, an unknown name, a CPU
#   for a target that is not x86, and an unknown -mtune are refused by name, with the names xcc takes;
# - -Q --help=target gives -march= and -mtune= as cmake/hostcpu.cmake reads them; -### writes the step and runs none;
# - the object's head keeps -march and -mtune, and the link gives cbcaot the objects' CPU (cbcstub.sh writes it);
#   two objects of two levels are refused at the link.
# cmake -DXCC=... -DSTUB=<tests/xcc/cbcstub.sh> -DSRC=<the source tree> -DOUT=<a directory> -P march.cmake
cmake_minimum_required(VERSION 3.28)
set(t ${SRC}/tests/xcc)
file(REMOVE_RECURSE ${OUT})
file(MAKE_DIRECTORY ${OUT})
set(bad)

foreach(c
        "-march=x86-64|__MMX__ __FXSR__ __SSE__ __SSE2__ __SSE_MATH__ __SSE2_MATH__ __k8 __x86_64__"
        "-march=x86-64-v2|__MMX__ __FXSR__ __SSE__ __SSE2__ __SSE3__ __SSSE3__ __SSE4_1__ __SSE4_2__ __CRC32__ __POPCNT__ __LAHF_SAHF__ __SSE_MATH__ __SSE2_MATH__ __k8 __x86_64__"
        "-march=x86-64-v3|__MMX__ __FXSR__ __SSE__ __SSE2__ __SSE3__ __SSSE3__ __SSE4_1__ __SSE4_2__ __CRC32__ __POPCNT__ __LAHF_SAHF__ __AVX__ __AVX2__ __BMI__ __BMI2__ __F16C__ __FMA__ __LZCNT__ __MOVBE__ __XSAVE__ __SSE_MATH__ __SSE2_MATH__ __k8 __x86_64__"
        "-march=x86-64-v4|__MMX__ __FXSR__ __SSE__ __SSE2__ __SSE3__ __SSSE3__ __SSE4_1__ __SSE4_2__ __CRC32__ __POPCNT__ __LAHF_SAHF__ __AVX__ __AVX2__ __BMI__ __BMI2__ __F16C__ __FMA__ __LZCNT__ __MOVBE__ __XSAVE__ __AVX512F__ __AVX512BW__ __AVX512CD__ __AVX512DQ__ __AVX512VL__ __SSE_MATH__ __SSE2_MATH__ __k8 __x86_64__"
        "-march=k8-sse3|__MMX__ __FXSR__ __SSE__ __SSE2__ __SSE3__ __3dNOW__ __3dNOW_A__ __SSE_MATH__ __SSE2_MATH__ __k8 __x86_64__"
        "-m32 -march=i386|__LAHF_SAHF__ __i386__"
        "-m32 -march=i486|__LAHF_SAHF__ __i486__ __i386__"
        "-m32 -march=pentium|__LAHF_SAHF__ __i586__ __i386__"
        "-m32 -march=pentium-mmx|__MMX__ __LAHF_SAHF__ __i586__ __pentium_mmx__ __i386__"
        "-m32 -march=pentiumpro|__LAHF_SAHF__ __i686__ __pentiumpro__ __i386__"
        "-m32 -march=pentium2|__MMX__ __FXSR__ __LAHF_SAHF__ __i686__ __pentiumpro__ __i386__"
        "-m32 -march=pentium3|__MMX__ __FXSR__ __SSE__ __LAHF_SAHF__ __i686__ __pentiumpro__ __i386__"
        "-m32 -march=k8-sse3|__MMX__ __FXSR__ __SSE__ __SSE2__ __SSE3__ __LAHF_SAHF__ __3dNOW__ __3dNOW_A__ __k8 __i386__"
        "-m32 -march=x86-64-v2|__MMX__ __FXSR__ __SSE__ __SSE2__ __SSE3__ __SSSE3__ __SSE4_1__ __SSE4_2__ __CRC32__ __POPCNT__ __LAHF_SAHF__ __k8 __i386__"
        "-pthread -march=x86-64|__MMX__ __FXSR__ __SSE__ __SSE2__ __SSE_MATH__ __SSE2_MATH__ __k8 __x86_64__ _REENTRANT"
        "-march=znver4|__MMX__ __FXSR__ __SSE__ __SSE2__ __SSE3__ __SSSE3__ __SSE4_1__ __SSE4_2__ __CRC32__ __POPCNT__ __AVX__ __AVX2__ __BMI__ __BMI2__ __F16C__ __FMA__ __LZCNT__ __MOVBE__ __AVX512F__ __AVX512BW__ __AVX512CD__ __AVX512DQ__ __AVX512VL__ __SSE_MATH__ __SSE2_MATH__ __x86_64__"
        "-mcpu=core2|__MMX__ __FXSR__ __SSE__ __SSE2__ __SSE3__ __SSSE3__ __SSE_MATH__ __SSE2_MATH__ __x86_64__"
        "-mcpu=x86-64-v2|__MMX__ __FXSR__ __SSE__ __SSE2__ __SSE3__ __SSSE3__ __SSE4_1__ __SSE4_2__ __CRC32__ __POPCNT__ __LAHF_SAHF__ __SSE_MATH__ __SSE2_MATH__ __k8 __x86_64__"
        "|__MMX__ __FXSR__ __SSE__ __SSE2__ __SSE_MATH__ __SSE2_MATH__ __k8 __x86_64__")
    string(REPLACE "|" ";" c "${c}")
    list(GET c 0 flags)
    list(GET c 1 want)
    separate_arguments(flags)
    execute_process(COMMAND ${XCC} ${flags} -E ${t}/march.c OUTPUT_VARIABLE o ERROR_VARIABLE e RESULT_VARIABLE rc)
    string(REGEX MATCHALL "has_[A-Za-z0-9_]+" got "${o}")
    list(TRANSFORM got REPLACE "^has" "")
    list(JOIN got " " got)
    if(NOT rc EQUAL 0 OR NOT got STREQUAL want)
        string(APPEND bad "${flags} -E (${rc}) gave\n  ${got}\nnot\n  ${want}\n${e}\n")
    endif()
endforeach()

# native: a level's or a core's macros, or a refusal by name where this xcc cannot read CPUID
execute_process(COMMAND ${XCC} -march=native -E ${t}/march.c OUTPUT_VARIABLE o ERROR_VARIABLE e RESULT_VARIABLE rc)
if(rc EQUAL 0)
    if(NOT o MATCHES "has__SSE2__")
        string(APPEND bad "-march=native gave no __SSE2__ on an x86-64 CPU:\n${o}\n")
    endif()
elseif(NOT e MATCHES "cannot read CPUID")
    string(APPEND bad "-march=native gave ${rc}:\n${e}\n")
endif()

# FLAGS|WORDS: refused, by a message with WORDS
foreach(c
        "-march=pentium3|-march=pentium3: that CPU has no long mode"
        "-march=alderlake|-march=alderlake: its cost model is glc (cmake/costauto.cmake), which does not give this core's features"
        "-march=haswell|-march=haswell: its cost model is generic-cpu"
        "-m32 -march=znver4|-march=znver4: a core of long mode, and the target i386-sysv is of 32 bits"
        "-march=x86-64-v9|-march=x86-64-v9: xcc does not know this CPU. It takes native, x86-64"
        "-march=x86-64-v9|cores of the cost models (src/isa/x86/cost): core2, glc (goldencove)"
        "-t mipsel-o32 -march=x86-64|xcc knows the CPUs of the x86 targets only, and the target is mipsel-o32"
        "-t mipsel-o32 -mtune=znver4|xcc knows the cost models of the x86 and AArch64 targets only"
        "-mtune=x86-64-v3|-mtune=x86-64-v3: no cost model's core of that name"
        "-mtune=bogus|-mtune=bogus: no cost model's core of that name. xcc takes native, generic, core2"
        "-t aarch64-aapcs -mtune=cortex-a99|-mtune=cortex-a99: no cost model's core of that name. xcc takes native, generic, a64-a53 (cortex-a53)"
        "-mfpmath=sse|-mfpmath=sse is not taken: a machine option")
    string(REPLACE "|" ";" c "${c}")
    list(GET c 0 flags)
    list(GET c 1 want)
    separate_arguments(flags)
    execute_process(COMMAND ${XCC} ${flags} -E ${t}/march.c OUTPUT_QUIET ERROR_VARIABLE e RESULT_VARIABLE rc)
    string(FIND "${e}" "${want}" at)
    if(rc EQUAL 0 OR at EQUAL -1)
        string(APPEND bad "${flags} gave ${rc}, not '${want}':\n${e}\n")
    endif()
endforeach()

# FLAGS|MODEL: the cost model of -mtune, -mcpu or -march=CORE, as -Q --help=target says it
foreach(c
        "-mtune=znver4|znver4" "-mtune=kabylake|skl" "-mtune=skylake-avx512|skx" "-mtune=alderlake|glc"
        "-mtune=haswell|generic-cpu" "-mtune=generic|generic-cpu" "-mtune=skl|skl" "-march=znver3|znver3"
        "-march=x86-64-v3|generic-cpu" "-march=znver3 -mtune=raptorlake|rpl" "-m32 -mtune=pentium3|generic-cpu"
        "-t aarch64-aapcs -mcpu=cortex-a53|a64-a53" "-t aarch64-aapcs -mtune=cortex-a73|a64-a73"
        "-t aarch64-aapcs -mcpu=a64-oryon-prime|a64-oryon-prime")
    string(REPLACE "|" ";" c "${c}")
    list(GET c 0 flags)
    list(GET c 1 want)
    separate_arguments(flags)
    execute_process(COMMAND ${XCC} ${flags} -Q --help=target OUTPUT_VARIABLE o ERROR_VARIABLE e RESULT_VARIABLE rc)
    if(NOT rc EQUAL 0 OR NOT o MATCHES "  cost model[ \t]+${want}\n")
        string(APPEND bad "${flags} -Q --help=target (${rc}): not the cost model ${want}:\n${o}${e}\n")
    endif()
endforeach()
# each CPU model of the tree, by the core it is named for (:alias): xcc's table is written from the files
file(GLOB models ${SRC}/src/isa/x86/cost/*.lisp)
foreach(f IN LISTS models)
    file(READ ${f} text)
    if(text MATCHES "\\(defcostmodel ([a-z0-9-]+) :isa :x86" AND text MATCHES ":alias \"([^\"]+)\"")
        set(alias ${CMAKE_MATCH_1})
        string(REGEX MATCH "\\(defcostmodel ([a-z0-9-]+)" m "${text}")
        set(model ${CMAKE_MATCH_1})
        # a level is no core of -mtune (GCC's refuses it): its model is found by its own name
        if(alias MATCHES "^x86-64")
            set(flags -mtune=${model})
        else()
            set(flags -mtune=${alias})
        endif()
        execute_process(COMMAND ${XCC} ${flags} -Q --help=target OUTPUT_VARIABLE o ERROR_VARIABLE e RESULT_VARIABLE rc)
        if(NOT rc EQUAL 0 OR NOT o MATCHES "  cost model[ \t]+${model}\n")
            string(APPEND bad "${f}: ${flags} (${rc}) is not the model ${model}:\n${o}${e}\n")
        endif()
    endif()
endforeach()

# the queries of cmake/hostcpu.cmake: -Q --help=target in GCC's form, which its regular expression reads
execute_process(COMMAND ${XCC} -march=x86-64-v3 -mtune=znver4 -Q --help=target OUTPUT_VARIABLE o RESULT_VARIABLE rc)
if(NOT rc EQUAL 0 OR NOT o MATCHES "-march=[ \t]+x86-64-v3\n" OR NOT o MATCHES "-mtune=[ \t]+znver4\n")
    string(APPEND bad "-Q --help=target (${rc}):\n${o}\n")
endif()
execute_process(COMMAND ${XCC} -march=x86-64-v2 "-###" -x c -c /dev/null -o ${OUT}/none.o
    OUTPUT_VARIABLE o ERROR_VARIABLE e RESULT_VARIABLE rc)
if(NOT rc EQUAL 0 OR NOT e MATCHES "\"-march=x86-64-v2\" \"-x\" \"c\" \"-c\" \"/dev/null\"" OR EXISTS ${OUT}/none.o)
    string(APPEND bad "-### (${rc}) wrote:\n${e}\n")
endif()

# the object's head, and the CPU that the link gives cbcaot
execute_process(COMMAND ${XCC} -march=x86-64-v3 -mtune=znver4 -c ${t}/hello.c -o ${OUT}/v3.o RESULT_VARIABLE r1)
execute_process(COMMAND ${XCC} -march=x86-64-v2 -c ${t}/hello.c -o ${OUT}/v2.o RESULT_VARIABLE r2)
file(STRINGS ${OUT}/v3.o h LIMIT_COUNT 1)
if(NOT r1 EQUAL 0 OR NOT r2 EQUAL 0 OR NOT h STREQUAL "#pragma xcc object 1 x86_64-sysv march=x86-64-v3 mtune=znver4")
    string(APPEND bad "the head of v3.o (${r1}, ${r2}): ${h}\n")
endif()
execute_process(COMMAND ${CMAKE_COMMAND} -E env XCC_CBCAOT=${STUB} ${XCC} ${OUT}/v3.o -o ${OUT}/v3
    ERROR_VARIABLE e RESULT_VARIABLE rc)
if(EXISTS ${OUT}/v3.cpu)
    file(READ ${OUT}/v3.cpu cpu)
else()
    set(cpu "")
endif()
if(NOT rc EQUAL 0 OR NOT cpu MATCHES "^--march=x86-64-v3\n--features=[a-z0-9,-]*avx2[a-z0-9,-]*\n--mtune=znver4\n$")
    string(APPEND bad "the link of v3.o (${rc}) gave cbcaot:\n${cpu}${e}\n")
endif()
execute_process(COMMAND ${CMAKE_COMMAND} -E env XCC_CBCAOT=${STUB} ${XCC} ${OUT}/v3.o ${OUT}/v2.o -o ${OUT}/two
    ERROR_VARIABLE e RESULT_VARIABLE rc)
if(rc EQUAL 0 OR NOT e MATCHES "is for -march=x86-64-v3 and .*v2.o for -march=x86-64-v2")
    string(APPEND bad "the link of two levels gave ${rc}:\n${e}\n")
endif()
# -m32: the target i386-sysv, whose link cbcaot cannot make yet (N2)
execute_process(COMMAND ${CMAKE_COMMAND} -E env XCC_CBCAOT=${STUB} ${XCC} -m32 -march=pentium3 ${t}/hello.c -o ${OUT}/m32
    ERROR_VARIABLE e RESULT_VARIABLE rc)
if(rc EQUAL 0 OR NOT e MATCHES "the link of a program for i386-sysv: cbcaot writes executables for x86-64 and AArch64 only")
    string(APPEND bad "the link with -m32 gave ${rc}:\n${e}\n")
endif()

if(bad)
    message(FATAL_ERROR "${bad}")
endif()
