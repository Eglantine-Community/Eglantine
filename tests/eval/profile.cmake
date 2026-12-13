# SPDX-License-Identifier: GPL-3.0-or-later
# eval_profile: ctil --profile FILE (tools/btil/src/prof.c). A function that runs in ctil and one that runs only
# in its workers are both in FILE, each with its CPU time; a function's total holds the time of what it calls;
# the workers' own files are added and removed.
#
#   cmake -DCTIL=<ctil> "-DCORE=files..." -DOUT=<dir> -P profile.cmake
cmake_minimum_required(VERSION 3.28)
# ctil's options from the test (-DCTIL_OPTS=@<file>, tests/CMakeLists.txt): ctil reads no environment variable
if(CTIL_OPTS)
    list(APPEND CTIL ${CTIL_OPTS})
endif()
foreach(v CTIL CORE OUT)
    if(NOT DEFINED ${v})
        message(FATAL_ERROR "profile.cmake: -D${v}=... is required")
    endif()
endforeach()
file(REMOVE_RECURSE "${OUT}")
file(MAKE_DIRECTORY "${OUT}")
file(WRITE "${OUT}/spin.lisp" "(in-package :core)
(defun spin-a (n) (let ((s 0)) (dotimes (i n) (setq s (logand (+ s i) 65535))) s))
(defun spin-main (n) (spin-a n))
(defun spin-worker (n) (spin-a n))
(format t \"~D~%\" (spin-main 2000000))
(format t \"~A~%\" (worker-map #'spin-worker '(2000000 2000000)))
")
# US: the interval asked (--profile-us). 10000 is what FreeBSD gives at kern.hz=100, where a sample is a tick:
# each must weigh its CPU time, not the 1 ms of the default
if(NOT DEFINED US)
    set(US 1000)
endif()
execute_process(COMMAND ${CTIL} --workers 2 --profile ${OUT}/prof.txt --profile-us ${US} --eval ${CORE} ${OUT}/spin.lisp
    OUTPUT_VARIABLE out ERROR_VARIABLE err RESULT_VARIABLE rc)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "ctil --profile failed (${rc}): ${err}")
endif()
if(NOT err MATCHES "ctil: profile in [^\n]*prof.txt \\(([0-9]+) samples, ([0-9]+) ms\\)")
    message(FATAL_ERROR "ctil --profile did not say where the profile is: ${err}")
endif()
set(samples ${CMAKE_MATCH_1})
set(ms ${CMAKE_MATCH_2})
# about 0.5 s of CPU: 50 samples of 10 ms at least, at 1 ms 50 too
math(EXPR least "500000 / ${US}")
if(least GREATER 50)
    set(least 50)
endif()
math(EXPR least "${least} / 2")
if(samples LESS least)
    message(FATAL_ERROR "ctil --profile: ${samples} samples, fewer than ${least} for about 0.5 s of CPU at ${US} us")
endif()
# the weight of the samples: their CPU time, about US each (half of it at least: the samples with no function
# under them, the first ones, weigh none). A weight of one interval of 1 ms a sample fails at 10000
math(EXPR low "${samples} * ${US} / 2000")
if(ms LESS low)
    message(FATAL_ERROR "ctil --profile: ${ms} ms in ${samples} samples of ${US} us: less than ${low} ms")
endif()
file(READ ${OUT}/prof.txt prof)
# "SELF TOTAL NAME"
function(row name var)
    if(NOT prof MATCHES "\n *([0-9]+) +([0-9]+)  [A-Z:]*${name}\n")
        message(FATAL_ERROR "ctil --profile: no row of ${name} in\n${prof}")
    endif()
    set(${var}_self ${CMAKE_MATCH_1} PARENT_SCOPE)
    set(${var}_total ${CMAKE_MATCH_2} PARENT_SCOPE)
endfunction()
row(SPIN-A a)
row(SPIN-MAIN m)
row(SPIN-WORKER w)
if(m_total LESS 20 OR w_total LESS 20)
    message(FATAL_ERROR "ctil --profile: SPIN-MAIN ${m_total} ms, SPIN-WORKER ${w_total} ms (in the workers): "
        "each should be 20 ms or more\n${prof}")
endif()
math(EXPR both "${m_total} + ${w_total}")
if(a_total LESS both)
    # SPIN-A runs under both: its total is theirs, less what they do themselves
    math(EXPR around "${m_self} + ${w_self}")
    math(EXPR low "${both} - ${around}")
    if(a_total LESS low)
        message(FATAL_ERROR "ctil --profile: SPIN-A's total ${a_total} ms is less than its callers' ${both} ms "
            "less their own ${around} ms\n${prof}")
    endif()
endif()
file(GLOB left "${OUT}/prof.txt.*")
if(left)
    message(FATAL_ERROR "ctil --profile left the workers' files: ${left}")
endif()
message(STATUS "eval_profile: ${samples} samples of ${US} us, ${ms} ms; SPIN-MAIN ${m_total} ms, SPIN-WORKER ${w_total} ms, SPIN-A ${a_total} ms")
