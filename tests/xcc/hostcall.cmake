# SPDX-License-Identifier: GPL-3.0-or-later
# Calls of the host (tools/xcc/README.md, "Calls of the host"): with --native,
# hostcall_a.c's calls of functions no file defines are hcall 0, 1, 2 and the
# listing names each entry with its signature; with hostcall_b.c too, the
# second signature of host_put is refused by name; without --native, a call of
# a function no file defines is refused as before. hostobj.c's object no file
# defines is the host's, an entry of signature *; a host thread-local and an
# initialiser with a host object's address are refused by name.
# cmake -DXCC=... -DSRC=<the source tree> -P hostcall.cmake
cmake_minimum_required(VERSION 3.28)
set(t ${SRC}/tests/xcc)
set(bad)
execute_process(COMMAND ${XCC} --native --bitcode ${t}/hostcall_a.c OUTPUT_VARIABLE o ERROR_VARIABLE e RESULT_VARIABLE rc)
foreach(want "hcall 0" "hcall 1" "hcall 2" "host 0 host_note v:," "host 1 host_put w:ii," "host 2 host_sqrt d:d,")
    if(NOT rc EQUAL 0 OR NOT o MATCHES "${want}")
        string(APPEND bad "--native --bitcode hostcall_a.c (${rc}): no '${want}' in\n${o}${e}\n")
    endif()
endforeach()
execute_process(COMMAND ${XCC} --native --bitcode ${t}/hostcall_a.c ${t}/hostcall_b.c
    OUTPUT_VARIABLE o ERROR_VARIABLE e RESULT_VARIABLE rc)
if(rc EQUAL 0 OR NOT e MATCHES "the host function host_put is called as i:i here and as w:ii before: one host function, one signature")
    string(APPEND bad "two signatures of host_put gave ${rc}:\n${o}${e}\n")
endif()
execute_process(COMMAND ${XCC} --bitcode ${t}/hostcall_a.c OUTPUT_VARIABLE o ERROR_VARIABLE e RESULT_VARIABLE rc)
if(rc EQUAL 0 OR NOT e MATCHES "the function host_note, which no file defines")
    string(APPEND bad "a call of the host without --native gave ${rc}:\n${o}${e}\n")
endif()
execute_process(COMMAND ${XCC} --native --bitcode ${t}/hostobj.c OUTPUT_VARIABLE o ERROR_VARIABLE e RESULT_VARIABLE rc)
if(NOT rc EQUAL 0 OR NOT o MATCHES "host 0 host_count \\*,")
    string(APPEND bad "--native --bitcode hostobj.c (${rc}): no 'host 0 host_count *' in\n${o}${e}\n")
endif()
execute_process(COMMAND ${XCC} --native --bitcode -DTLS ${t}/hostobj.c OUTPUT_VARIABLE o ERROR_VARIABLE e RESULT_VARIABLE rc)
if(rc EQUAL 0 OR NOT e MATCHES "the host's thread-local object host_tls: each host thread has its own")
    string(APPEND bad "a host thread-local gave ${rc}:\n${o}${e}\n")
endif()
execute_process(COMMAND ${XCC} --native --bitcode -DINIT ${t}/hostobj.c OUTPUT_VARIABLE o ERROR_VARIABLE e RESULT_VARIABLE rc)
if(rc EQUAL 0 OR NOT e MATCHES "the address of the host object host_count, which is known only when the program runs")
    string(APPEND bad "an initialiser with a host object's address gave ${rc}:\n${o}${e}\n")
endif()
if(bad)
    message(FATAL_ERROR "${bad}")
endif()
