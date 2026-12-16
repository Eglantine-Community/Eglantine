# SPDX-License-Identifier: GPL-3.0-or-later
# Universal peripheral-generic cost-probe manifest test (tools/cost-manifest.lisp).
# Runs ctil --eval twice over representative CPU, GPU, NPU/DSP, coprocessor, buffer/memory,
# pass-planner, media, storage/io_uring, window/display, input, timer/wait, network, and
# shared-bus contention registries; verifies byte-for-byte determinism, strict JSON validity,
# coverage across every peripheral domain, unmeasured-gap tracking, and zero local paths.
cmake_minimum_required(VERSION 3.28)
include(${CMAKE_CURRENT_LIST_DIR}/../caches.cmake)

file(MAKE_DIRECTORY "${OUT}")
set(run1 "${OUT}/cost-manifest-1.json")
set(run2 "${OUT}/cost-manifest-2.json")

separate_arguments(inputs NATIVE_COMMAND "${INPUT}")
if(NOT inputs)
    set(inputs ${INPUT})
endif()

foreach(idx 1 2)
    execute_process(
        COMMAND "${CTIL}" "${CTIL_OPTS}" --eval ${ctil_cache_args} ${INPUT}
        RESULT_VARIABLE rc
        OUTPUT_VARIABLE json_${idx}
        ERROR_VARIABLE err_${idx}
    )
    if(NOT rc EQUAL 0)
        message(FATAL_ERROR "cost_manifest run ${idx} failed (rc=${rc}):\n${err_${idx}}")
    endif()
    file(WRITE "${OUT}/cost-manifest-${idx}.json" "${json_${idx}}")
endforeach()

if(NOT json_1 STREQUAL json_2)
    message(FATAL_ERROR "cost_manifest: output is not deterministic across identical runs")
endif()

# Zero local paths / zero PII check
if(json_1 MATCHES "/home/|/Users/|C:\\\\")
    message(FATAL_ERROR "cost_manifest: emitted JSON must not contain local filesystem paths")
endif()
string(FIND "${json_1}" "${SRC}" src_pos)
if(NOT src_pos EQUAL -1)
    message(FATAL_ERROR "cost_manifest: emitted JSON leaks source tree path")
endif()
string(FIND "${json_1}" "${OUT}" out_pos)
if(NOT out_pos EQUAL -1)
    message(FATAL_ERROR "cost_manifest: emitted JSON leaks build tree path")
endif()

# Strict RFC-8259 JSON parsing and structural assertions
string(JSON schema ERROR_VARIABLE jerr GET "${json_1}" "schema")
if(jerr)
    message(FATAL_ERROR "cost_manifest: invalid JSON (${jerr})")
endif()
if(NOT schema STREQUAL "xspe-cost-manifest-v1")
    message(FATAL_ERROR "cost_manifest: expected schema xspe-cost-manifest-v1, got '${schema}'")
endif()

string(JSON pkg GET "${json_1}" "export_schema" "package")
if(NOT pkg STREQUAL "core")
    message(FATAL_ERROR "cost_manifest: expected export_schema.package 'core', got '${pkg}'")
endif()

string(JSON total GET "${json_1}" "summary" "total_probes")
string(JSON measured GET "${json_1}" "summary" "measured_probes")
string(JSON unmeasured GET "${json_1}" "summary" "unmeasured_probes")
string(JSON n_models GET "${json_1}" "summary" "cost_models")
string(JSON n_bufplan GET "${json_1}" "summary" "bufplan_hosts")
string(JSON n_passplan GET "${json_1}" "summary" "passplan_hosts")
string(JSON n_hostisas GET "${json_1}" "summary" "hostisas")
string(JSON n_contend GET "${json_1}" "summary" "contend_models")
string(JSON probes_len LENGTH "${json_1}" "probes")

math(EXPR sum_m "${measured} + ${unmeasured}")
if(NOT total EQUAL probes_len OR NOT total EQUAL sum_m)
    message(FATAL_ERROR "cost_manifest: summary mismatch total=${total} probes_len=${probes_len} measured=${measured} unmeasured=${unmeasured}")
endif()
if(total LESS 100 OR measured LESS 50 OR unmeasured LESS 3)
    message(FATAL_ERROR "cost_manifest: unexpected counts total=${total} measured=${measured} unmeasured=${unmeasured}")
endif()
if(n_models LESS 4 OR n_bufplan LESS 1 OR n_passplan LESS 4 OR n_hostisas LESS 5 OR n_contend LESS 1)
    message(FATAL_ERROR "cost_manifest: missing registries models=${n_models} bufplan=${n_bufplan} passplan=${n_passplan} hostisas=${n_hostisas} contend=${n_contend}")
endif()

# Verify every structurally-derived domain from the loaded registries has at least one probe
foreach(dom cpu gpu spu fastrpc passplan transfer contend media wait input window platform network storage)
    string(JSON cnt ERROR_VARIABLE derr GET "${json_1}" "summary" "by_domain" "${dom}")
    if(derr OR cnt LESS 1)
        message(FATAL_ERROR "cost_manifest: domain '${dom}' has no probes (${derr}, cnt='${cnt}')")
    endif()
    message(STATUS "cost_manifest domain ${dom}: ${cnt} probes")
endforeach()

# Verify synthetic peripheral probes and unmeasured gaps appear in probes array
string(FIND "${json_1}" "\"apicall:network:udp_loopback_rtt:cpu\"" p_net)
string(FIND "${json_1}" "\"apicall:storage:nvme_rand_read_4k:cpu\"" p_sto)
string(FIND "${json_1}" "\"bufplan:manifest-test-gpu:rate:gpu.read.device\"" p_buf)
string(FIND "${json_1}" "\"contend:manifest-bus:resource:pcie-gen4:mbps\"" p_bus)
string(FIND "${json_1}" "\"apicall:fastrpc:FASTRPC_IOCTL_INVOKE:cpu\"" p_npu)
if(p_net EQUAL -1 OR p_sto EQUAL -1 OR p_buf EQUAL -1 OR p_bus EQUAL -1 OR p_npu EQUAL -1)
    message(FATAL_ERROR "cost_manifest: missing expected probe IDs (net=${p_net} sto=${p_sto} buf=${p_buf} bus=${p_bus} npu=${p_npu})")
endif()

message(STATUS "cost_manifest OK: ${total} total probes (${measured} measured, ${unmeasured} unmeasured) across 14 live domains")
