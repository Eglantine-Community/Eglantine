# SPDX-License-Identifier: GPL-3.0-or-later
# Compiles the Metal 4 resolute (metal.m, present.m), sdl3.c and the window state on its sdl3 back end
# (window.c, winsdl.c: CTIL_WINDOW_SDL3, the Metal layer's view) together and links a test binary on Apple
# platforms.
cmake_minimum_required(VERSION 3.28)
include(${CMAKE_CURRENT_LIST_DIR}/../prefix.cmake)
file(MAKE_DIRECTORY ${OUT})

foreach(src metal.m present.m)
    get_filename_component(name ${src} NAME_WE)
    execute_process(COMMAND ${CC} -x objective-c -fno-objc-arc -Wall -Wextra -Werror
            -DCTIL_HAVE_SDL3 -DCTIL_SDL3_METAL -DCTIL_WINDOW_SDL3 -DCTIL_WINDOW_SDL ${cc_prefix}
            -c ${RT}/metal/${src} -I${RT}/common -I${RT}/metal -I${RT}/sdl3 -I${RT}/window -I${SDLINC}
            -o ${OUT}/${name}_mtl_sdl3.o
        ERROR_VARIABLE err RESULT_VARIABLE rc)
    if(NOT rc EQUAL 0)
        message(FATAL_ERROR "${src} with SDL3: ${err}")
    endif()
endforeach()

foreach(src sdl3/sdl3.c window/winsdl.c window/window.c)
    get_filename_component(name ${src} NAME_WE)
    execute_process(COMMAND ${CC} -std=c99 -ffp-contract=off -Wall -Wextra -Werror
            -DCTIL_HAVE_SDL3 -DCTIL_SDL3_NO_VULKAN -DCTIL_WINDOW_NO_VULKAN -DCTIL_SDL3_METAL -DCTIL_WINDOW_SDL3
            -DCTIL_WINDOW_SDL ${cc_prefix} -c ${RT}/${src} -I${RT}/common -I${RT}/sdl3 -I${RT}/window -I${SDLINC}
            -o ${OUT}/${name}_mtl.o
        ERROR_VARIABLE err RESULT_VARIABLE rc)
    if(NOT rc EQUAL 0)
        message(FATAL_ERROR "${src} with Metal: ${err}")
    endif()
endforeach()

file(WRITE ${OUT}/mtl_sdl3_test.c
"#include <stdio.h>
#include \"metal.h\"
#include \"sdl3.h\"
#include \"window.h\"

uint64_t CTIL_N(host_real_usec)(void) { return 1; }

int main(void)
{
	void *layer = NULL;
	int (*open_fn)(uint32_t, uint32_t, uint32_t, uint32_t) = CTIL_N(win_open);
	uint32_t (*pump_fn)(void) = CTIL_N(win_pump);
	if (!open_fn || !pump_fn)
		return 1;
	(void)CTIL_N(win_available)();
	if (CTIL_N(win_metal_layer)(0, &layer) == 0)
		return 2;
	if (CTIL_N(host_mtlp_open)(32, 32, 2) != 0)
		return 3;
	CTIL_N(host_mtlp_close)();
	printf(\"present_mtl_sdl3 ok\\n\");
	return 0;
}
")

execute_process(COMMAND ${CC} -std=c99 -ffp-contract=off -Wall -Wextra -Werror
        -DCTIL_HAVE_SDL3 -DCTIL_SDL3_NO_VULKAN -DCTIL_WINDOW_NO_VULKAN -DCTIL_SDL3_METAL -DCTIL_WINDOW_SDL3
        -DCTIL_WINDOW_SDL ${cc_prefix} ${OUT}/mtl_sdl3_test.c ${OUT}/metal_mtl_sdl3.o ${OUT}/present_mtl_sdl3.o ${OUT}/sdl3_mtl.o
        ${OUT}/winsdl_mtl.o ${OUT}/window_mtl.o
        -I${RT}/common -I${RT}/metal -I${RT}/sdl3 -I${RT}/window -I${SDLINC}
        -framework Metal -framework QuartzCore -framework Foundation
        -L${SDLLIB} -lSDL3 -lm -Wl,-rpath,${SDLLIB}
        -o ${OUT}/mtl_sdl3_test
    ERROR_VARIABLE err RESULT_VARIABLE rc)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "mtl_sdl3_test link failed: ${err}")
endif()

execute_process(COMMAND ${OUT}/mtl_sdl3_test
    OUTPUT_VARIABLE out ERROR_VARIABLE err RESULT_VARIABLE rc)
if(NOT rc EQUAL 0 OR NOT out MATCHES "present_mtl_sdl3 ok")
    message(FATAL_ERROR "mtl_sdl3_test (${rc}): ${out} ${err}")
endif()
