# SPDX-License-Identifier: GPL-3.0-or-later
# The resolute C that a GPU test's presenter links (tools/ctil/resolute: the platform's and vulkan's), and how it is
# compiled: one place for gpu.cmake (at test time) and for the build (xspe_vk_resolute_objs, a step of the build).
# _xspe_res_vars(): from RT (the resolute dir), VKINC and cc_prefix (tests/prefix.cmake), sets res_plat (ctil's -R
# name of the platform), res_src (the C files), res_flags, res_incs and res_libs (the presenter's link libraries,
# without VKLIB) in the caller's scope.
# Each object is <dir>/<dir name of its source>_<stem>.o with its depfile <obj>.d (-MD -MF): the C file and every
# header it includes, so a change to any of them compiles it again. It is compiled in the parent of <dir>, and ccache
# (CCACHE_BASEDIR) writes the depfile's paths relative to that directory.
macro(_xspe_res_vars)
    if(WIN32)
        set(res_plat win32)
        set(res_plat_inc -I${RT}/unix -I${RT}/win32)
        set(res_src ${RT}/win32/win32.c)
        set(res_libs -lpthread)
        set(res_plat_cflags)
    else()
        set(res_plat unix)
        set(res_plat_inc -I${RT}/unix)
        set(res_src ${RT}/unix/unix.c ${RT}/unix/media.c ${RT}/unix/oss.c)
        set(res_libs -lm -pthread)
        # -pthread at each compile too, as the one compile-and-link before the objects were shared: it defines
        # _REENTRANT, which glibc reads as _POSIX_C_SOURCE 199506L under -std=c99 (present.c's clock_gettime)
        set(res_plat_cflags -pthread)
    endif()
    list(APPEND res_src ${RT}/vulkan/vulkan.c ${RT}/vulkan/present.c)
    set(res_flags -std=c99 -ffp-contract=off -O2 -Wall -Wextra -Werror -Wno-unused-variable -Wno-unused-label
        -Wno-unused-parameter -Wno-unused-function -Wno-unused-but-set-variable ${res_plat_cflags} ${cc_prefix})
    set(res_incs -I${RT}/common ${res_plat_inc} -I${RT}/vulkan -I${VKINC})
endmacro()

# _xspe_res_obj(OUT_VAR DIR SRC): the object of the resolute file SRC in DIR
function(_xspe_res_obj out_var dir src)
    get_filename_component(sdir ${src} DIRECTORY)
    get_filename_component(sdir_name ${sdir} NAME)
    get_filename_component(stem ${src} NAME_WE)
    set(${out_var} ${dir}/${sdir_name}_${stem}.o PARENT_SCOPE)
endfunction()

# _xspe_res_stale(OUT_VAR OBJ): TRUE when OBJ or its depfile is missing, or a file the depfile names (the C file and
# its headers; a relative path is from the parent of OBJ's directory) is newer than OBJ or gone
function(_xspe_res_stale out_var obj)
    set(${out_var} TRUE PARENT_SCOPE)
    get_filename_component(obj_dir ${obj} DIRECTORY)
    get_filename_component(base ${obj_dir} DIRECTORY)
    if(NOT EXISTS ${obj} OR NOT EXISTS ${obj}.d)
        return()
    endif()
    file(READ ${obj}.d d)
    string(REPLACE "\\\n" " " d "${d}")
    string(REPLACE "\\ " "__XSPE_SPACE__" d "${d}")
    # the rule's target ends at the first ": " (a Windows drive's "C:" has no space after it)
    string(FIND "${d}" ": " at)
    if(at LESS 0)
        return()
    endif()
    math(EXPR at "${at} + 2")
    string(SUBSTRING "${d}" ${at} -1 d)
    string(STRIP "${d}" d)
    string(REGEX REPLACE "[ \t\r\n]+" ";" deps "${d}")
    foreach(dep IN LISTS deps)
        string(REPLACE "__XSPE_SPACE__" " " dep "${dep}")
        cmake_path(ABSOLUTE_PATH dep BASE_DIRECTORY ${base})
        if(NOT EXISTS "${dep}" OR "${dep}" IS_NEWER_THAN ${obj})
            return()
        endif()
    endforeach()
    set(${out_var} FALSE PARENT_SCOPE)
endfunction()

# xspe_vk_resolute_objs(TARGET DIR CC_ARG): the build compiles each resolute file into DIR with the compiler of CC_ARG
# (XSPE_CC_ARG, XSPE_VK_PINNED_CC_ARG: "-DCC=<list>"), each object a build output that depends on its C file and the
# headers its depfile names; TARGET (in ALL) builds them; a test gives gpu.cmake -DRES_DIR=DIR. DIR is a directory of
# CMAKE_CURRENT_BINARY_DIR, where the commands run (CMP0116 reads the depfile's relative paths from there).
function(xspe_vk_resolute_objs target dir cc_arg)
    get_filename_component(parent ${dir} DIRECTORY)
    if(NOT parent STREQUAL CMAKE_CURRENT_BINARY_DIR)
        message(FATAL_ERROR "xspe_vk_resolute_objs: ${dir} is not a directory of ${CMAKE_CURRENT_BINARY_DIR}")
    endif()
    set(PREFIX ${XSPE_PREFIX})
    set(RT ${PROJECT_SOURCE_DIR}/tools/ctil/resolute)
    set(VKINC ${XSPE_VULKAN_INCLUDE})
    include(${CMAKE_CURRENT_FUNCTION_LIST_DIR}/../prefix.cmake)
    _xspe_res_vars()
    string(REGEX REPLACE "^-DCC=" "" cc "${cc_arg}")
    string(REPLACE "\\;" ";" cc "${cc}")
    file(MAKE_DIRECTORY ${dir})
    set(objs)
    foreach(src IN LISTS res_src)
        _xspe_res_obj(obj ${dir} ${src})
        file(RELATIVE_PATH rel ${PROJECT_BINARY_DIR} ${obj})
        add_custom_command(OUTPUT ${obj}
            COMMAND ${CMAKE_C_COMPILER_LAUNCHER} ${cc} ${res_flags} ${res_incs} -MD -MF ${obj}.d -c ${src} -o ${obj}
            DEPENDS ${src}
            DEPFILE ${obj}.d
            COMMENT "Building the GPU tests' resolute object ${rel}"
            VERBATIM)
        list(APPEND objs ${obj})
    endforeach()
    add_custom_target(${target} ALL DEPENDS ${objs})
endfunction()
