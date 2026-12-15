# SPDX-License-Identifier: GPL-3.0-or-later
# the test tools_emummc: mkfw make DIR; emummc --sd DIR/sd.img -o DIR/out.simg; mkfw check DIR DIR/out.simg
cmake_minimum_required(VERSION 3.28)
file(REMOVE_RECURSE ${DIR})
execute_process(COMMAND ${MKFW} make ${DIR} RESULT_VARIABLE rc)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "mkfw make failed")
endif()
execute_process(COMMAND ${EMUMMC} --fw ${DIR}/fw --keys ${DIR}/test.keys --sd ${DIR}/sd.img -o ${DIR}/out.simg
    RESULT_VARIABLE rc)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "emummc failed")
endif()
execute_process(COMMAND ${MKFW} check ${DIR} ${DIR}/out.simg RESULT_VARIABLE rc)
file(REMOVE_RECURSE ${DIR})
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "mkfw check failed")
endif()
