# SPDX-License-Identifier: GPL-3.0-or-later
# make check: cmake_path(SET [NORMALIZE]), cmake_path(GET PARENT_PATH|FILENAME) and cmake_path(ABSOLUTE_PATH) of the
# GUI's reader (cmk.c) against what cmake prints (cmakepath.txt).
foreach(p "/a/./b/../c" "/a/b/" "a/./b/.." "../x/../../y" "/.." "/a/b/." "a//b///c" "." "./" "/a/b/../../.." "a/.."
        "a/b/../" "/" "..")
    cmake_path(SET n NORMALIZE "${p}")
    message("normalize [${p}] [${n}]")
endforeach()
cmake_path(SET n "a/./b")
message("set [a/./b] [${n}]")
foreach(p "/a/b/c" "/a" "a" "a/b/" "/" "a//b" "/a/b.c")
    set(v "${p}")
    cmake_path(GET v PARENT_PATH up)
    cmake_path(GET v FILENAME f)
    message("get [${p}] [${up}] [${f}]")
endforeach()
foreach(p "x/../y" "/abs/./z" "w/")
    set(v "${p}")
    cmake_path(ABSOLUTE_PATH v BASE_DIRECTORY /base/dir NORMALIZE OUTPUT_VARIABLE o)
    set(w "${p}")
    cmake_path(ABSOLUTE_PATH w BASE_DIRECTORY /base/dir)
    message("absolute [${p}] [${o}] [${w}] [${v}]")
endforeach()
