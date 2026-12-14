/* SPDX-License-Identifier: GPL-3.0-or-later */
/* tools/xcc's -march (tests/xcc/march.cmake): each macro of a CPU that
 * xcc defines gives a line "has" and its name, as one word, after -E */
#ifdef __MMX__
has__MMX__
#endif
#ifdef __FXSR__
has__FXSR__
#endif
#ifdef __SSE__
has__SSE__
#endif
#ifdef __SSE2__
has__SSE2__
#endif
#ifdef __SSE3__
has__SSE3__
#endif
#ifdef __SSSE3__
has__SSSE3__
#endif
#ifdef __SSE4_1__
has__SSE4_1__
#endif
#ifdef __SSE4_2__
has__SSE4_2__
#endif
#ifdef __CRC32__
has__CRC32__
#endif
#ifdef __POPCNT__
has__POPCNT__
#endif
#ifdef __LAHF_SAHF__
has__LAHF_SAHF__
#endif
#ifdef __AVX__
has__AVX__
#endif
#ifdef __AVX2__
has__AVX2__
#endif
#ifdef __BMI__
has__BMI__
#endif
#ifdef __BMI2__
has__BMI2__
#endif
#ifdef __F16C__
has__F16C__
#endif
#ifdef __FMA__
has__FMA__
#endif
#ifdef __LZCNT__
has__LZCNT__
#endif
#ifdef __MOVBE__
has__MOVBE__
#endif
#ifdef __XSAVE__
has__XSAVE__
#endif
#ifdef __AVX512F__
has__AVX512F__
#endif
#ifdef __AVX512BW__
has__AVX512BW__
#endif
#ifdef __AVX512CD__
has__AVX512CD__
#endif
#ifdef __AVX512DQ__
has__AVX512DQ__
#endif
#ifdef __AVX512VL__
has__AVX512VL__
#endif
#ifdef __3dNOW__
has__3dNOW__
#endif
#ifdef __3dNOW_A__
has__3dNOW_A__
#endif
#ifdef __SSE_MATH__
has__SSE_MATH__
#endif
#ifdef __SSE2_MATH__
has__SSE2_MATH__
#endif
#ifdef __k8
has__k8
#endif
#ifdef __i486__
has__i486__
#endif
#ifdef __i586__
has__i586__
#endif
#ifdef __pentium_mmx__
has__pentium_mmx__
#endif
#ifdef __i686__
has__i686__
#endif
#ifdef __pentiumpro__
has__pentiumpro__
#endif
#ifdef __i386__
has__i386__
#endif
#ifdef __x86_64__
has__x86_64__
#endif
#ifdef _REENTRANT
has_REENTRANT
#endif
