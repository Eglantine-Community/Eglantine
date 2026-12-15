# SPDX-License-Identifier: GPL-3.0-or-later
# The loader tests' game, made from this directory's assembly: llvm-mc assembles (Thumb and A32 for ARMv7-A), ld.lld
# links with module.ld, vitapack (vitapack.c) makes the Vita modules. -DMC= -DLD= -DCC= -DSRC= -DOUT=. The game's
# folder is OUT/app/TEST00001, holding an empty eboot.bin (the update's is the one to load) and sce_module/libc.suprx
# (lib.s, a relocatable module as a plain ELF); its update OUT/patch/TEST00001 holds the eboot.bin (main.s, a
# fixed-address module in a SELF with its text segment zlib-compressed). The HLE's tests' game, OUT/app/TEST00002,
# holds the eboot.bin of sys.s (a SELF), sce_module/mod.suprx (mod.s, a SELF that sys.s loads itself) and the
# files under its sce_sys/ that the HLE reads.
# OUT/app/TEST00003 holds vita_gxm's program (gxm.s), with no update. OUT/vpk/TEST00004.vpk is the loader tests' game
# as a VPK (its update's eboot.bin, sce_module/libc.suprx, a deflated sce_sys/param.sfo with the title ID TEST00004);
# OUT/vpk/out.vpk the same with a member ../evil.bin, OUT/vpk/crc.vpk with eboot.bin's CRC-32 written wrong.
cmake_minimum_required(VERSION 3.28)
function(run)
    execute_process(COMMAND ${ARGN} RESULT_VARIABLE rc OUTPUT_VARIABLE out ERROR_VARIABLE err)
    if(NOT rc EQUAL 0)
        message(FATAL_ERROR "${ARGN}: ${rc}\n${out}${err}")
    endif()
endfunction()
file(MAKE_DIRECTORY ${OUT}/app/TEST00001/sce_module ${OUT}/patch/TEST00001 ${OUT}/app/TEST00002 ${OUT}/app/TEST00003)
foreach(m lib main sys mod gxm)
    run(${MC} --triple=thumbv7a -filetype=obj -o ${OUT}/${m}.o ${SRC}/${m}.s)
endforeach()
run(${LD} -T ${SRC}/module.ld --defsym=BASE=0 -o ${OUT}/lib.elf ${OUT}/lib.o)
run(${LD} -T ${SRC}/module.ld --defsym=BASE=0x81000000 -o ${OUT}/main.elf ${OUT}/main.o)
run(${LD} -T ${SRC}/module.ld --defsym=BASE=0x81000000 -o ${OUT}/sys.elf ${OUT}/sys.o)
run(${LD} -T ${SRC}/module.ld --defsym=BASE=0 -o ${OUT}/mod.elf ${OUT}/mod.o)
run(${CC} -std=c99 -Wall -Wextra -Werror -O1 -o ${OUT}/vitapack ${SRC}/vitapack.c)
run(${OUT}/vitapack exec selfz ${OUT}/main.elf ${OUT}/patch/TEST00001/eboot.bin)
# vita_gxm's game: gxm.s alone, at the game's place (no update)
run(${LD} -T ${SRC}/module.ld --defsym=BASE=0x81000000 -o ${OUT}/gxm.elf ${OUT}/gxm.o)
run(${OUT}/vitapack exec selfz ${OUT}/gxm.elf ${OUT}/app/TEST00003/eboot.bin)
run(${OUT}/vitapack relexec elf ${OUT}/lib.elf ${OUT}/app/TEST00001/sce_module/libc.suprx)
file(WRITE ${OUT}/app/TEST00001/eboot.bin "")
run(${OUT}/vitapack exec self ${OUT}/sys.elf ${OUT}/app/TEST00002/eboot.bin)
file(MAKE_DIRECTORY ${OUT}/app/TEST00002/sce_sys/trophy/NPWR00000_00 ${OUT}/app/TEST00002/sce_module)
run(${OUT}/vitapack relexec self ${OUT}/mod.elf ${OUT}/app/TEST00002/sce_module/mod.suprx)
run(${OUT}/vitapack trp ${SRC}/tropconf.sfm ${OUT}/app/TEST00002/sce_sys/trophy/NPWR00000_00/TROPHY.TRP)
# the VPKs, and vita_vpk's memory card: empty at each run
file(MAKE_DIRECTORY ${OUT}/vpk)
run(${OUT}/vitapack sfo TEST00004 ${OUT}/vpk/param.sfo)
set(vpk_members -:eboot.bin=${OUT}/patch/TEST00001/eboot.bin -:sce_module/
    -:sce_module/libc.suprx=${OUT}/app/TEST00001/sce_module/libc.suprx d:sce_sys/param.sfo=${OUT}/vpk/param.sfo)
run(${OUT}/vitapack vpk ${OUT}/vpk/TEST00004.vpk ${vpk_members})
run(${OUT}/vitapack vpk ${OUT}/vpk/out.vpk ${vpk_members} -:../evil.bin=${OUT}/vpk/param.sfo)
run(${OUT}/vitapack vpk ${OUT}/vpk/crc.vpk x:eboot.bin=${OUT}/patch/TEST00001/eboot.bin
    d:sce_sys/param.sfo=${OUT}/vpk/param.sfo)
file(REMOVE_RECURSE ${OUT}/vpkfs ${OUT}/vpkfs-out ${OUT}/vpkfs-crc)
file(MAKE_DIRECTORY ${OUT}/vpkfs ${OUT}/vpkfs-out ${OUT}/vpkfs-crc)
# vita_sys's memory card (--fs-root): empty at each run
file(REMOVE_RECURSE ${OUT}/fs)
file(MAKE_DIRECTORY ${OUT}/fs)
