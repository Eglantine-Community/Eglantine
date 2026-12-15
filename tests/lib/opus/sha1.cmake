# SPDX-License-Identifier: GPL-3.0-or-later
# The Opus test vectors against the SHA-1s that [RFC8251] section 11 lists for them: the twelve bitstreams, their
# outputs with the 180-degree phase shift of CELT's intensity stereo (testvectorNN.dec) and without it (NNm.dec).
#   cmake -DDIR=<the vectors> -P sha1.cmake
cmake_minimum_required(VERSION 3.28)
set(sums
    01.bit e49b2862ceec7324790ed8019eb9744596d5be01  02.bit b809795ae1bcd606049d76de4ad24236257135e0
    03.bit e0c4ecaeab44d35a2f5b6575cd996848e5ee2acc  04.bit a0f870cbe14ebb71fa9066ef3ee96e59c9a75187
    05.bit 9b3d92b48b965dfe9edf7b8a85edd4309f8cf7c8  06.bit 28e66769ab17e17f72875283c14b19690cbc4e57
    07.bit bacf467be3215fc7ec288f29e2477de1192947a6  08.bit ddbe08b688bbf934071f3893cd0030ce48dba12f
    09.bit 3932d9d61944dab1201645b8eeaad595d5705ecb  10.bit 521eb2a1e0cc9c31b8b740673307c2d3b10c1900
    11.bit 6bc8f3146fcb96450c901b16c3d464ccdf4d5d96  12.bit 338c3f1b4b97226bc60bc41038becbc6de06b28f
    01.dec f5ef93884da6a814d311027918e9afc6f2e5c2c8  02.dec 48ac1ff1995250a756e1e17bd32acefa8cd2b820
    03.dec d15567e919db2d0e818727092c0af8dd9df23c95  04.dec 1249dd28f5bd1e39a66fd6d99449dca7a8316342
    05.dec b85675d81deef84a112c466cdff3b7aaa1d2fc76  06.dec 55f0b191e90bfa6f98b50d01a64b44255cb4813e
    07.dec 61e8b357ab090b1801eeb578a28a6ae935e25b7b  08.dec a58539ee5321453b2ddf4c0f2500e856b3966862
    09.dec bb96aad2cde188555862b7bbb3af6133851ef8f4  10.dec 1b6cdf0413ac9965b16184b1bea129b5c0b2a37a
    11.dec b1fff72b74666e3027801b29dbc48b31f80dee0d  12.dec 98e09bbafed329e341c3b4052e9c4ba5fc83f9b1
    01m.dec 1e7d984ea3fbb16ba998aea761f4893fbdb30157  02m.dec 48ac1ff1995250a756e1e17bd32acefa8cd2b820
    03m.dec d15567e919db2d0e818727092c0af8dd9df23c95  04m.dec 1249dd28f5bd1e39a66fd6d99449dca7a8316342
    05m.dec d70b0bad431e7d463bc3da49bd2d49f1c6d0a530  06m.dec 6ac1648c3174c95fada565161a6c78bdbe59c77d
    07m.dec fc5e2f709693738324fb4c8bdc0dad6dda04e713  08m.dec aad2ba397bf1b6a18e8e09b50e4b19627d479f00
    09m.dec 6feb7a7b9d7cdc1383baf8d5739e2a514bd0ba08  10m.dec 1b6cdf0413ac9965b16184b1bea129b5c0b2a37a
    11m.dec fd3d3a7b0dfbdab98d37ed9aa04b659b9fefbd18  12m.dec 98e09bbafed329e341c3b4052e9c4ba5fc83f9b1)
set(bad 0)
set(n 0)
while(sums)
    list(POP_FRONT sums name want)
    file(SHA1 ${DIR}/testvector${name} got)
    math(EXPR n "${n} + 1")
    if(NOT got STREQUAL want)
        message("testvector${name}: SHA-1 ${got}, not ${want}")
        math(EXPR bad "${bad} + 1")
    endif()
endwhile()
if(bad GREATER 0)
    message(FATAL_ERROR "${bad} of the ${n} Opus test vectors differ from RFC 8251 section 11")
endif()
message("the ${n} Opus test vectors are those of RFC 8251 section 11")
