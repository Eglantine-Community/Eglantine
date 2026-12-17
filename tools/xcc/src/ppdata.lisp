;;;; ppdata.lisp - the built-in headers of xcc's preprocessor, and the declarations of every unit
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; pp.c's preludes[] and builtins_text, with their comments: a known system header (#include <name>) is
;;;; read as this text, once a unit; an unknown one gives nothing. The <stdint.h>, <stddef.h> and
;;;; <limits.h> texts are written with the macros the target defines (pp.lisp, TARGET-PREDEFINES), so one
;;;; text serves every target. The texts become one byte table at compile time (PRELUDE-...).
;;;;
;;;; <inttypes.h>: printf's conversions of <stdint.h>'s types (C11 7.8.1); no scanf in tools/xcc/libc, so
;;;; none of its. <errno.h>, <xcc/sys.h>: the bitcode's system calls (src/isa/cbc/sys.lisp), for xcc's C
;;;; library (tools/xcc/libc), a result or minus an errno. <math.h>: the quiet comparisons (C23 7.12.17),
;;;; each operand worked out once, lower.c's floating comparisons, which raise nothing. <setjmp.h>,
;;;; <signal.h>, <sys/stat.h> and the others of POSIX: x86-64 glibc's layouts and values, the sizes the
;;;; code may take and the calls it may make ([POSIX]). <stdarg.h>: xcc's convention (lower.c), the variable
;;;; arguments in an area of the caller's frame, each in a multiple of 8 bytes. <pthread.h>: the sizes are
;;;; x86-64 glibc's, for a program of --native; without --native, xcc's library
;;;; (tools/xcc/libc/pthread.c) has one thread. <sys/prctl.h>: prctl takes variable arguments; a call by
;;;; name passes its five words in registers, where the host's reads them, so it is declared with them.
;;;;
;;;; The declarations of every unit (*BUILTINS-TEXT*): GNU's builtins that C code calls without a header;
;;;; the type-generic overflow checks take any arguments; GCC's atomics, on the bitcode's (lower.c's
;;;; atomic_call), the type of a value the one the pointer points to (parse.c).

(in-package :xcc)

(eval-when (:compile-toplevel :load-toplevel :execute)
  ;; (name text): the order is pp.c's, which the bits of a unit's known headers follow
  (defparameter *preludes*
      '(("stdint.h"
         "typedef __INT8_TYPE__ int8_t; typedef __UINT8_TYPE__ uint8_t; typedef __INT8_TYPE__ int_least8_t; typedef __UINT8_TYPE__ uint_least8_t; typedef __INT8_TYPE__ int_fast8_t; typedef __UINT8_TYPE__ uint_fast8_t; typedef __INT16_TYPE__ int16_t; typedef __UINT16_TYPE__ uint16_t; typedef __INT16_TYPE__ int_least16_t; typedef __UINT16_TYPE__ uint_least16_t; typedef __INTPTR_TYPE__ int_fast16_t; typedef __UINTPTR_TYPE__ uint_fast16_t; typedef __INT32_TYPE__ int32_t; typedef __UINT32_TYPE__ uint32_t; typedef __INT32_TYPE__ int_least32_t; typedef __UINT32_TYPE__ uint_least32_t; typedef __INTPTR_TYPE__ int_fast32_t; typedef __UINTPTR_TYPE__ uint_fast32_t; typedef __INT64_TYPE__ int64_t; typedef __UINT64_TYPE__ uint64_t; typedef __INT64_TYPE__ int_least64_t; typedef __UINT64_TYPE__ uint_least64_t; typedef __INT64_TYPE__ int_fast64_t; typedef __UINT64_TYPE__ uint_fast64_t; typedef __INTPTR_TYPE__ intptr_t; typedef __UINTPTR_TYPE__ uintptr_t; typedef __INT64_TYPE__ intmax_t; typedef __UINT64_TYPE__ uintmax_t;
  #define INT8_MIN (-128)
  #define INT8_MAX 127
  #define UINT8_MAX 255
  #define INT16_MIN (-32767-1)
  #define INT16_MAX 32767
  #define UINT16_MAX 65535
  #define INT32_MIN (-INT32_MAX-1)
  #define INT32_MAX __INT32_MAX__
  #define UINT32_MAX __UINT32_MAX__
  #define INT64_MIN (-INT64_MAX-1)
  #define INT64_MAX __INT64_MAX__
  #define UINT64_MAX __UINT64_MAX__
  #define SIZE_MAX __SIZE_MAX__
  #define INTPTR_MAX __INTPTR_MAX__
  #define UINTPTR_MAX __UINTPTR_MAX__
  #define INT8_C(x) x
  #define INT16_C(x) x
  #define INT32_C(x) __INT32_C(x)
  #define INT64_C(x) __INT64_C(x)
  #define UINT8_C(x) x
  #define UINT16_C(x) x
  #define UINT32_C(x) __UINT32_C(x)
  #define UINT64_C(x) __UINT64_C(x)
  ")
        ("inttypes.h"
         "#include <stdint.h>
  #define PRId8 \"d\"
  #define PRIi8 \"i\"
  #define PRIu8 \"u\"
  #define PRIo8 \"o\"
  #define PRIx8 \"x\"
  #define PRIX8 \"X\"
  #define PRId16 \"d\"
  #define PRIi16 \"i\"
  #define PRIu16 \"u\"
  #define PRIo16 \"o\"
  #define PRIx16 \"x\"
  #define PRIX16 \"X\"
  #define PRId32 __PRI32 \"d\"
  #define PRIi32 __PRI32 \"i\"
  #define PRIu32 __PRI32 \"u\"
  #define PRIo32 __PRI32 \"o\"
  #define PRIx32 __PRI32 \"x\"
  #define PRIX32 __PRI32 \"X\"
  #define PRId64 __PRI64 \"d\"
  #define PRIi64 __PRI64 \"i\"
  #define PRIu64 __PRI64 \"u\"
  #define PRIo64 __PRI64 \"o\"
  #define PRIx64 __PRI64 \"x\"
  #define PRIX64 __PRI64 \"X\"
  #define PRIdMAX PRId64
  #define PRIiMAX PRIi64
  #define PRIuMAX PRIu64
  #define PRIoMAX PRIo64
  #define PRIxMAX PRIx64
  #define PRIXMAX PRIX64
  #define PRIdPTR __PRIPTR \"d\"
  #define PRIiPTR __PRIPTR \"i\"
  #define PRIuPTR __PRIPTR \"u\"
  #define PRIoPTR __PRIPTR \"o\"
  #define PRIxPTR __PRIPTR \"x\"
  #define PRIXPTR __PRIPTR \"X\"
  ")
        ("stddef.h"
         "typedef __SIZE_TYPE__ size_t; typedef __PTRDIFF_TYPE__ ptrdiff_t; typedef int wchar_t; typedef void *nullptr_t;
  #define NULL ((void*)0)
  #define offsetof(t, m) ((size_t)&((t*)0)->m)
  ")
        ("stdbool.h"
         "#define bool _Bool
  #define true 1
  #define false 0
  #define __bool_true_false_are_defined 1
  ")
        ("limits.h"
         "#define CHAR_BIT 8
  #define SCHAR_MIN (-128)
  #define SCHAR_MAX 127
  #define UCHAR_MAX 255
  #define CHAR_MIN __CHAR_MIN__
  #define CHAR_MAX __CHAR_MAX__
  #define SHRT_MIN (-SHRT_MAX-1)
  #define SHRT_MAX __SHRT_MAX__
  #define USHRT_MAX __USHRT_MAX__
  #define INT_MIN (-INT_MAX-1)
  #define INT_MAX __INT_MAX__
  #define UINT_MAX __UINT_MAX__
  #define LONG_MIN (-LONG_MAX-1)
  #define LONG_MAX __LONG_MAX__
  #define ULONG_MAX __ULONG_MAX__
  #define LLONG_MIN (-LLONG_MAX-1)
  #define LLONG_MAX __LONG_LONG_MAX__
  #define ULLONG_MAX __ULLONG_MAX__
  #define PATH_MAX 4096
  ")
        ("string.h"
         "#include <stddef.h>
  void *memcpy(void *restrict d, const void *restrict s, size_t n); void *memmove(void *d, const void *s, size_t n); void *memset(void *d, int c, size_t n); int memcmp(const void *a, const void *b, size_t n); size_t strlen(const char *s); int strcmp(const char *a, const char *b); char *strcpy(char *restrict d, const char *restrict s); void *memchr(const void *s, int c, size_t n); char *strchr(const char *s, int c); int strncmp(const char *a, const char *b, size_t n); char *strncpy(char *restrict d, const char *restrict s, size_t n); char *strcat(char *restrict d, const char *restrict s); char *strrchr(const char *s, int c); char *strncat(char *restrict d, const char *restrict s, size_t n); char *strstr(const char *h, const char *n); size_t strspn(const char *s, const char *a); size_t strcspn(const char *s, const char *r); char *strpbrk(const char *s, const char *a); char *strtok(char *restrict s, const char *restrict d); char *strtok_r(char *restrict s, const char *restrict d, char **restrict save); char *strerror(int e); int strcoll(const char *a, const char *b); char *strdup(const char *s); char *strndup(const char *s, size_t n); size_t strnlen(const char *s, size_t n); void *memmem(const void *h, size_t hn, const void *n, size_t nn); char *strcasestr(const char *h, const char *n);
  ")
        ("stdlib.h"
         "#include <stddef.h>
  void *malloc(size_t n); void *calloc(size_t n, size_t m); void *realloc(void *p, size_t n); void free(void *p); void abort(void); void exit(int s); void _Exit(int s); int atexit(void (*f)(void)); int abs(int x); long labs(long x); long long llabs(long long x); int rand(void); void srand(unsigned s); int atoi(const char *s); long atol(const char *s); long long atoll(const char *s); double atof(const char *s); long strtol(const char *restrict s, char **restrict e, int b); unsigned long strtoul(const char *restrict s, char **restrict e, int b); long long strtoll(const char *restrict s, char **restrict e, int b); unsigned long long strtoull(const char *restrict s, char **restrict e, int b); double strtod(const char *restrict s, char **restrict e); float strtof(const char *restrict s, char **restrict e); long double strtold(const char *restrict s, char **restrict e); void qsort(void *b, size_t n, size_t sz, int (*cmp)(const void *, const void *)); void *bsearch(const void *k, const void *b, size_t n, size_t sz, int (*cmp)(const void *, const void *)); char *getenv(const char *name); int setenv(const char *name, const char *v, int over); int unsetenv(const char *name); int system(const char *cmd); char *realpath(const char *restrict p, char *restrict r); char *mkdtemp(char *t); int mkstemp(char *t); int mkstemps(char *t, int suffixlen);
  #define EXIT_SUCCESS 0
  #define EXIT_FAILURE 1
  #define RAND_MAX 2147483647
  ")
        ("ctype.h"
         "int isdigit(int c); int isalpha(int c); int isalnum(int c); int isspace(int c); int isupper(int c); int islower(int c); int isxdigit(int c); int isprint(int c); int ispunct(int c); int iscntrl(int c); int isgraph(int c); int isblank(int c); int toupper(int c); int tolower(int c);
  ")
        ("errno.h"
         "#ifdef __xspe_cc_native__
  int *__xcc_errno(void);
  #define errno (*__xcc_errno())
  #else
  extern int errno;
  #endif
  #define EDOM 33
  #define ERANGE 34
  #define EINVAL 22
  #define ENOMEM 12
  #define EINTR 4
  #define EAGAIN 11
  #define ENOENT 2
  #define EEXIST 17
  #define EPIPE 32
  #define EACCES 13
  #define EIO 5
  #define EBADF 9
  #define ENOTDIR 20
  #define EISDIR 21
  #define EMFILE 24
  #define ENOSPC 28
  #define ESPIPE 29
  #define EROFS 30
  #define ENAMETOOLONG 36
  #define ENOSYS 38
  #define EOVERFLOW 75
  #define EFAULT 14
  #define EPERM 1
  #define ESRCH 3
  #define E2BIG 7
  #define ECHILD 10
  #define EBUSY 16
  ")
        ("stdio.h"
         "#include <stddef.h>
  #include <stdarg.h>
  #include <sys/types.h>
  typedef struct __FILE FILE; typedef long fpos_t; extern FILE *stdin, *stdout, *stderr; int printf(const char *restrict f, ...); int fprintf(FILE *restrict o, const char *restrict f, ...); int puts(const char *s); int putchar(int c); int fputs(const char *restrict s, FILE *restrict o); int fputc(int c, FILE *o); int putc(int c, FILE *o); size_t fwrite(const void *restrict p, size_t s, size_t n, FILE *restrict o); int sprintf(char *restrict d, const char *restrict f, ...); int snprintf(char *restrict d, size_t n, const char *restrict f, ...); int vprintf(const char *restrict f, va_list a); int vfprintf(FILE *restrict o, const char *restrict f, va_list a); int vsprintf(char *restrict d, const char *restrict f, va_list a); int vsnprintf(char *restrict d, size_t n, const char *restrict f, va_list a); int scanf(const char *restrict f, ...); int fscanf(FILE *restrict i, const char *restrict f, ...); int sscanf(const char *restrict s, const char *restrict f, ...); FILE *fopen(const char *restrict p, const char *restrict m); FILE *freopen(const char *restrict p, const char *restrict m, FILE *restrict f); FILE *fdopen(int fd, const char *m); int fclose(FILE *f); int fflush(FILE *f); size_t fread(void *restrict p, size_t s, size_t n, FILE *restrict f); int fgetc(FILE *f); int getc(FILE *f); int getchar(void); int ungetc(int c, FILE *f); char *fgets(char *restrict s, int n, FILE *restrict f); int fseek(FILE *f, long o, int w); long ftell(FILE *f); int fseeko(FILE *f, off_t o, int w); off_t ftello(FILE *f); void rewind(FILE *f); int feof(FILE *f); int ferror(FILE *f); void clearerr(FILE *f); int fileno(FILE *f); void perror(const char *s); int setvbuf(FILE *restrict f, char *restrict b, int m, size_t n); FILE *tmpfile(void); int remove(const char *p); int rename(const char *a, const char *b); FILE *popen(const char *c, const char *m); int pclose(FILE *f); FILE *open_memstream(char **p, size_t *n); FILE *fmemopen(void *restrict b, size_t n, const char *restrict m);
  #define EOF (-1)
  #define BUFSIZ 8192
  #define SEEK_SET 0
  #define SEEK_CUR 1
  #define SEEK_END 2
  #define _IOFBF 0
  #define _IOLBF 1
  #define _IONBF 2
  ")
        ("math.h"
         "double sqrt(double x); float sqrtf(float x); long double sqrtl(long double x); double fabs(double x); float fabsf(float x); long double fabsl(long double x); double floor(double x); float floorf(float x); long double floorl(long double x); double ceil(double x); float ceilf(float x); long double ceill(long double x); double sin(double x); float sinf(float x); long double sinl(long double x); double cos(double x); float cosf(float x); long double cosl(long double x); double tan(double x); float tanf(float x); long double tanl(long double x); double asin(double x); float asinf(float x); long double asinl(long double x); double acos(double x); float acosf(float x); long double acosl(long double x); double atan(double x); float atanf(float x); long double atanl(long double x); double sinh(double x); float sinhf(float x); long double sinhl(long double x); double cosh(double x); float coshf(float x); long double coshl(long double x); double tanh(double x); float tanhf(float x); long double tanhl(long double x); double asinh(double x); float asinhf(float x); long double asinhl(long double x); double acosh(double x); float acoshf(float x); long double acoshl(long double x); double atanh(double x); float atanhf(float x); long double atanhl(long double x); double exp(double x); float expf(float x); long double expl(long double x); double exp2(double x); float exp2f(float x); long double exp2l(long double x); double expm1(double x); float expm1f(float x); long double expm1l(long double x); double log(double x); float logf(float x); long double logl(long double x); double log10(double x); float log10f(float x); long double log10l(long double x); double log2(double x); float log2f(float x); long double log2l(long double x); double log1p(double x); float log1pf(float x); long double log1pl(long double x); double logb(double x); float logbf(float x); long double logbl(long double x); double cbrt(double x); float cbrtf(float x); long double cbrtl(long double x); double round(double x); float roundf(float x); long double roundl(long double x); double trunc(double x); float truncf(float x); long double truncl(long double x); double rint(double x); float rintf(float x); long double rintl(long double x); double nearbyint(double x); float nearbyintf(float x); long double nearbyintl(long double x); double erf(double x); float erff(float x); long double erfl(long double x); double erfc(double x); float erfcf(float x); long double erfcl(long double x); double tgamma(double x); float tgammaf(float x); long double tgammal(long double x); double lgamma(double x); float lgammaf(float x); long double lgammal(long double x); double pow(double x, double y); float powf(float x, float y); long double powl(long double x, long double y); double fmin(double x, double y); float fminf(float x, float y); long double fminl(long double x, long double y); double fmax(double x, double y); float fmaxf(float x, float y); long double fmaxl(long double x, long double y); double fmod(double x, double y); float fmodf(float x, float y); long double fmodl(long double x, long double y); double atan2(double x, double y); float atan2f(float x, float y); long double atan2l(long double x, long double y); double hypot(double x, double y); float hypotf(float x, float y); long double hypotl(long double x, long double y); double copysign(double x, double y); float copysignf(float x, float y); long double copysignl(long double x, long double y); double nextafter(double x, double y); float nextafterf(float x, float y); long double nextafterl(long double x, long double y); double remainder(double x, double y); float remainderf(float x, float y); long double remainderl(long double x, long double y); double fdim(double x, double y); float fdimf(float x, float y); long double fdiml(long double x, long double y); double fma(double x, double y, double z); float fmaf(float x, float y, float z); long double fmal(long double x, long double y, long double z); double frexp(double x, int *e); float frexpf(float x, int *e); long double frexpl(long double x, int *e); double ldexp(double x, int e); float ldexpf(float x, int e); long double ldexpl(long double x, int e); double scalbn(double x, int e); float scalbnf(float x, int e); long double scalbnl(long double x, int e); double modf(double x, double *i); float modff(float x, float *i); long double modfl(long double x, long double *i); int ilogb(double x); int ilogbf(float x); int ilogbl(long double x); long lround(double x); long lroundf(float x); long lroundl(long double x); long long llround(double x); long long llroundf(float x); long long llroundl(long double x); long lrint(double x); long lrintf(float x); long lrintl(long double x); long long llrint(double x); long long llrintf(float x); long long llrintl(long double x); double nan(const char *t); float nanf(const char *t); long double nanl(const char *t); 
  #define INFINITY (1e300 * 1e300)
  #define NAN (0.0 / 0.0)
  #define HUGE_VAL INFINITY
  #define HUGE_VALF ((float)INFINITY)
  #define M_E 2.7182818284590452354
  #define M_LN2 0.69314718055994530942
  #define M_LN10 2.30258509299404568402
  #define M_PI 3.14159265358979323846
  #define M_PI_2 1.57079632679489661923
  #define M_SQRT2 1.41421356237309504880
  #define isnan(x) ((x) != (x))
  #define isinf(x) ((x) == INFINITY || (x) == -INFINITY)
  #define isfinite(x) (!isnan(x) && !isinf(x))
  #define signbit(x) __cf_signbit((double)(x))
  int __cf_signbit(double x);
  #define isgreater(x, y) __builtin_isgreater(x, y)
  #define isgreaterequal(x, y) __builtin_isgreaterequal(x, y)
  #define isless(x, y) __builtin_isless(x, y)
  #define islessequal(x, y) __builtin_islessequal(x, y)
  #define islessgreater(x, y) __builtin_islessgreater(x, y)
  #define isunordered(x, y) __builtin_isunordered(x, y)
  ")
        ("assert.h"
         "#define assert(e) ((void)0)
  #ifndef static_assert
  #define static_assert _Static_assert
  #endif
  ")
        ("immintrin.h"
         "typedef struct __cf_m128i { long __v[2]; } __m128i; typedef struct __cf_m256i { long __v[4]; } __m256i; typedef struct __cf_m512i { long __v[8]; } __m512i; typedef struct __cf_m128 { float __v[4]; } __m128; typedef struct __cf_m256 { float __v[8]; } __m256; typedef struct __cf_m512 { float __v[16]; } __m512; typedef struct __cf_m128d { double __v[2]; } __m128d; typedef struct __cf_m256d { double __v[4]; } __m256d; typedef struct __cf_m512d { double __v[8]; } __m512d;
  ")
        ("x86intrin.h"
         "#include <immintrin.h>
  ")
        ("emmintrin.h"
         "#include <immintrin.h>
  ")
        ("smmintrin.h"
         "#include <immintrin.h>
  ")
        ("nmmintrin.h"
         "#include <immintrin.h>
  ")
        ("tmmintrin.h"
         "#include <immintrin.h>
  ")
        ("xmmintrin.h"
         "#include <immintrin.h>
  ")
        ("float.h"
         "#define FLT_MAX 3.40282347e+38F
  #define DBL_MAX 1.7976931348623157e+308
  #define FLT_EPSILON 1.19209290e-7F
  #define DBL_EPSILON 2.2204460492503131e-16
  #define FLT_MIN 1.17549435e-38F
  #define DBL_MIN 2.2250738585072014e-308
  #define FLT_MANT_DIG 24
  #define DBL_MANT_DIG 53
  #define LDBL_MANT_DIG 64
  #define FLT_DIG 6
  #define DBL_DIG 15
  #define LDBL_MAX 1.18973149535723176502e+4932L
  #define LDBL_MIN 3.36210314311209350626e-4932L
  #define LDBL_EPSILON 1.08420217248550443401e-19L
  #define FLT_RADIX 2
  #define FLT_EVAL_METHOD 0
  ")
        ("setjmp.h"
         "typedef long jmp_buf[25]; typedef long sigjmp_buf[25]; int setjmp(jmp_buf e); _Noreturn void longjmp(jmp_buf e, int v); int _setjmp(jmp_buf e); _Noreturn void _longjmp(jmp_buf e, int v); int sigsetjmp(sigjmp_buf e, int m); _Noreturn void siglongjmp(sigjmp_buf e, int v);
  ")
        ("xcc/sys.h"
         "long long __xcc_sys(int k, long long a0, long long a1, long long a2, long long a3, long long a4, long long a5);
  #define XCC_SYS_EXIT 0
  #define XCC_SYS_READ 1
  #define XCC_SYS_WRITE 2
  #define XCC_SYS_OPEN 3
  #define XCC_SYS_CLOSE 4
  #define XCC_SYS_SEEK 5
  #define XCC_SYS_UNLINK 6
  #define XCC_SYS_RENAME 7
  #define XCC_SYS_CLOCK 8
  #define XCC_SYS_GETPID 9
  #define XCC_SYS_MAP 10
  #define XCC_SYS_UNMAP 11
  #define XCC_SYS_ARG 12
  #define XCC_SYS_ENV 13
  #define XCC_SYS_FORK 14
  #define XCC_SYS_WAIT 15
  #define XCC_SYS_PIPE 16
  #define XCC_SYS_DUP 17
  #define XCC_SYS_DUP2 18
  #define XCC_SYS_KILL 19
  #define XCC_SYS_GETPPID 20
  #define XCC_SYS_POLL 21
  #define XCC_SYS_SIGNAL 22
  #define XCC_SYS_ALARM 23
  #define XCC_SYS_PARENT_DEATH 24
  #define XCC_SYS_CPUS 25
  #define XCC_SYS_STAT 26
  #define XCC_SYS_DIR 27
  #define XCC_SYS_TOUCH 28
  #define XCC_SYS_EXEC 29
  #define XCC_SYS_UMASK 30
  #define XCC_SYS_CHMOD 31
  #define XCC_SYS_GETCWD 32
  ")
        ("stdarg.h"
         "typedef char *va_list; char *__xcc_va_area(void);
  #define __xcc_va_slot(t) ((sizeof(t) + 7) / 8 * 8)
  #define va_start(a, ...) ((void)((a) = __xcc_va_area()))
  #define va_arg(a, t) (*(t *)(((a) += __xcc_va_slot(t)) - __xcc_va_slot(t)))
  #define va_end(a) ((void)(a))
  #define va_copy(d, s) ((void)((d) = (s)))
  ")
        ("strings.h"
         "#include <stddef.h>
  int strcasecmp(const char *a, const char *b); int strncasecmp(const char *a, const char *b, size_t n); int ffs(int i);
  ")
        ("sys/types.h"
         "#include <stddef.h>
  typedef long ssize_t; typedef long off_t; typedef int pid_t; typedef unsigned mode_t; typedef unsigned uid_t; typedef unsigned gid_t; typedef long time_t; typedef long clock_t; typedef int clockid_t; typedef long suseconds_t; typedef unsigned long dev_t; typedef unsigned long ino_t; typedef unsigned long nlink_t; typedef long blksize_t; typedef long blkcnt_t;
  ")
        ("unistd.h"
         "#include <sys/types.h>
  ssize_t read(int fd, void *b, size_t n); ssize_t write(int fd, const void *b, size_t n); int close(int fd); off_t lseek(int fd, off_t o, int w); int pipe(int fd[2]); int dup(int fd); int dup2(int a, int b); pid_t fork(void); int execv(const char *p, char *const a[]); int execvp(const char *f, char *const a[]); _Noreturn void _exit(int s); pid_t getpid(void); pid_t getppid(void); int isatty(int fd); int access(const char *p, int m); int unlink(const char *p); int rmdir(const char *p); int chdir(const char *p); char *getcwd(char *b, size_t n); ssize_t readlink(const char *restrict p, char *restrict b, size_t n); unsigned sleep(unsigned s); long sysconf(int n); unsigned alarm(unsigned s);
  #define _SC_NPROCESSORS_ONLN 84
  #define STDIN_FILENO 0
  #define STDOUT_FILENO 1
  #define STDERR_FILENO 2
  #define F_OK 0
  #define X_OK 1
  #define W_OK 2
  #define R_OK 4
  ")
        ("time.h"
         "#include <sys/types.h>
  struct timespec { time_t tv_sec; long tv_nsec; }; struct tm { int tm_sec, tm_min, tm_hour, tm_mday, tm_mon, tm_year, tm_wday, tm_yday, tm_isdst; long tm_gmtoff; const char *tm_zone; }; clock_t clock(void); time_t time(time_t *t); int clock_gettime(clockid_t c, struct timespec *t); double difftime(time_t a, time_t b); int nanosleep(const struct timespec *r, struct timespec *rem); struct tm *localtime(const time_t *t); struct tm *gmtime(const time_t *t); size_t strftime(char *restrict s, size_t n, const char *restrict f, const struct tm *restrict t);
  #define CLOCKS_PER_SEC 1000000L
  #define CLOCK_REALTIME 0
  #define CLOCK_MONOTONIC 1
  #define CLOCK_PROCESS_CPUTIME_ID 2
  #define CLOCK_THREAD_CPUTIME_ID 3
  ")
        ("signal.h"
         "#include <sys/types.h>
  typedef int sig_atomic_t; typedef void (*sighandler_t)(int); sighandler_t signal(int s, sighandler_t h); int raise(int s); int kill(pid_t p, int s);
  #define SIG_DFL ((sighandler_t)0)
  #define SIG_IGN ((sighandler_t)1)
  #define SIG_ERR ((sighandler_t)-1)
  #define SIGHUP 1
  #define SIGINT 2
  #define SIGQUIT 3
  #define SIGILL 4
  #define SIGTRAP 5
  #define SIGABRT 6
  #define SIGBUS 7
  #define SIGFPE 8
  #define SIGKILL 9
  #define SIGUSR1 10
  #define SIGSEGV 11
  #define SIGUSR2 12
  #define SIGPIPE 13
  #define SIGALRM 14
  #define SIGTERM 15
  #define SIGCHLD 17
  #define SIGXCPU 24
  #define SIGXFSZ 25
  #define SIGPROF 27
  typedef struct { unsigned long __val[16]; } sigset_t; struct sigaction { union { sighandler_t sa_handler; void (*sa_sigaction)(int, void *, void *); } __sa_handler; sigset_t sa_mask; int sa_flags; void (*sa_restorer)(void); }; int sigaction(int s, const struct sigaction *restrict a, struct sigaction *restrict o); int sigemptyset(sigset_t *m); int sigfillset(sigset_t *m); int sigaddset(sigset_t *m, int s); int sigdelset(sigset_t *m, int s); int sigismember(const sigset_t *m, int s);
  #define SA_SIGINFO 4
  #define SA_ONSTACK 0x08000000
  #define SA_RESTART 0x10000000
  #define SA_NODEFER 0x40000000
  #define SA_RESETHAND 0x80000000
  #define sa_handler __sa_handler.sa_handler
  #define sa_sigaction __sa_handler.sa_sigaction
  ")
        ("sys/time.h"
         "#include <sys/types.h>
  struct timeval { time_t tv_sec; suseconds_t tv_usec; }; struct itimerval { struct timeval it_interval, it_value; }; int setitimer(int w, const struct itimerval *restrict v, struct itimerval *restrict o);
  #define ITIMER_REAL 0
  #define ITIMER_VIRTUAL 1
  #define ITIMER_PROF 2
  ")
        ("pthread.h"
         "#include <time.h>
  typedef unsigned long pthread_t; typedef union { char __size[56]; long __align; } pthread_attr_t; typedef union { char __size[40]; long __align; } pthread_mutex_t; typedef union { char __size[48]; long long __align; } pthread_cond_t; typedef union { char __size[4]; int __align; } pthread_mutexattr_t; typedef union { char __size[4]; int __align; } pthread_condattr_t; typedef int pthread_once_t; typedef unsigned pthread_key_t; int pthread_create(pthread_t *restrict t, const pthread_attr_t *restrict a, void *(*f)(void *), void *restrict arg); int pthread_join(pthread_t t, void **r); int pthread_detach(pthread_t t); pthread_t pthread_self(void); int pthread_equal(pthread_t a, pthread_t b); int pthread_attr_init(pthread_attr_t *a); int pthread_attr_destroy(pthread_attr_t *a); int pthread_attr_setdetachstate(pthread_attr_t *a, int s); int pthread_attr_setstacksize(pthread_attr_t *a, size_t n); int pthread_mutex_init(pthread_mutex_t *restrict m, const pthread_mutexattr_t *restrict a); int pthread_mutex_destroy(pthread_mutex_t *m); int pthread_mutex_lock(pthread_mutex_t *m); int pthread_mutex_trylock(pthread_mutex_t *m); int pthread_mutex_unlock(pthread_mutex_t *m); int pthread_cond_init(pthread_cond_t *restrict c, const pthread_condattr_t *restrict a); int pthread_cond_destroy(pthread_cond_t *c); int pthread_cond_wait(pthread_cond_t *restrict c, pthread_mutex_t *restrict m); int pthread_cond_timedwait(pthread_cond_t *restrict c, pthread_mutex_t *restrict m, const struct timespec *restrict t); int pthread_cond_signal(pthread_cond_t *c); int pthread_cond_broadcast(pthread_cond_t *c); int pthread_once(pthread_once_t *o, void (*f)(void)); int pthread_atfork(void (*prepare)(void), void (*parent)(void), void (*child)(void));
  #define PTHREAD_MUTEX_INITIALIZER {{0}}
  #define PTHREAD_COND_INITIALIZER {{0}}
  #define PTHREAD_ONCE_INIT 0
  #define PTHREAD_CREATE_JOINABLE 0
  #define PTHREAD_CREATE_DETACHED 1
  ")
        ("fcntl.h"
         "#include <sys/types.h>
  int open(const char *p, int f, ...); int fcntl(int fd, int c, ...);
  #define O_RDONLY 0
  #define O_WRONLY 1
  #define O_RDWR 2
  #define O_ACCMODE 3
  #define O_CREAT 0100
  #define O_EXCL 0200
  #define O_TRUNC 01000
  #define O_APPEND 02000
  #define O_NONBLOCK 04000
  #define O_CLOEXEC 02000000
  ")
        ("sys/stat.h"
         "#include <time.h>
  struct stat { dev_t st_dev; ino_t st_ino; nlink_t st_nlink; mode_t st_mode; uid_t st_uid; gid_t st_gid; int __pad0; dev_t st_rdev; off_t st_size; blksize_t st_blksize; blkcnt_t st_blocks; struct timespec st_atim, st_mtim, st_ctim; long __unused[3]; }; int stat(const char *restrict p, struct stat *restrict b); int fstat(int fd, struct stat *b); int mkdir(const char *p, mode_t m); mode_t umask(mode_t m); int chmod(const char *p, mode_t m); int futimens(int fd, const struct timespec t[2]);
  #define st_atime st_atim.tv_sec
  #define st_mtime st_mtim.tv_sec
  #define st_ctime st_ctim.tv_sec
  #define S_IFMT 0170000
  #define S_IFDIR 0040000
  #define S_IFREG 0100000
  #define S_ISDIR(m) (((m) & S_IFMT) == S_IFDIR)
  #define S_ISREG(m) (((m) & S_IFMT) == S_IFREG)
  #define S_IRWXU 0700
  #define S_IRUSR 0400
  #define S_IWUSR 0200
  #define S_IXUSR 0100
  ")
        ("dirent.h"
         "#include <sys/types.h>
  typedef struct __dirstream DIR; struct dirent { ino_t d_ino; off_t d_off; unsigned short d_reclen; unsigned char d_type; char d_name[256]; }; DIR *opendir(const char *p); struct dirent *readdir(DIR *d); int closedir(DIR *d);
  ")
        ("sys/prctl.h"
         "int prctl(int o, unsigned long a, unsigned long b, unsigned long c, unsigned long d);
  #define PR_SET_PDEATHSIG 1
  ")
        ("sys/wait.h"
         "#include <sys/types.h>
  pid_t wait(int *s); pid_t waitpid(pid_t p, int *s, int o);
  #define WNOHANG 1
  #define WEXITSTATUS(s) (((s) & 0xff00) >> 8)
  #define WTERMSIG(s) ((s) & 0x7f)
  #define WIFEXITED(s) (WTERMSIG(s) == 0)
  #define WIFSIGNALED(s) (((signed char)(((s) & 0x7f) + 1) >> 1) > 0)
  ")
        ("sys/mman.h"
         "#include <sys/types.h>
  void *mmap(void *a, size_t n, int p, int f, int fd, off_t o); int munmap(void *a, size_t n); int mprotect(void *a, size_t n, int p);
  #define PROT_NONE 0
  #define PROT_READ 1
  #define PROT_WRITE 2
  #define PROT_EXEC 4
  #define MAP_SHARED 1
  #define MAP_PRIVATE 2
  #define MAP_ANONYMOUS 0x20
  #define MAP_ANON MAP_ANONYMOUS
  #define MAP_FAILED ((void *)-1)
  ")
        ("sys/resource.h"
         "#include <sys/types.h>
  typedef unsigned long rlim_t; struct rlimit { rlim_t rlim_cur, rlim_max; }; int getrlimit(int r, struct rlimit *l); int setrlimit(int r, const struct rlimit *l);
  #define RLIMIT_CPU 0
  #define RLIMIT_FSIZE 1
  #define RLIMIT_DATA 2
  #define RLIMIT_STACK 3
  #define RLIMIT_CORE 4
  #define RLIMIT_AS 9
  #define RLIM_INFINITY (~0UL)
  ")
        ("poll.h"
         "struct pollfd { int fd; short events, revents; }; typedef unsigned long nfds_t; int poll(struct pollfd *f, nfds_t n, int t);
  #define POLLIN 1
  #define POLLPRI 2
  #define POLLOUT 4
  #define POLLERR 8
  #define POLLHUP 16
  #define POLLNVAL 32
  ")
        ("dlfcn.h"
         "void *dlopen(const char *f, int m); void *dlsym(void *restrict h, const char *restrict s); int dlclose(void *h); char *dlerror(void);
  #define RTLD_LAZY 1
  #define RTLD_NOW 2
  #define RTLD_GLOBAL 0x100
  #define RTLD_NEXT ((void *)-1L)
  #define RTLD_DEFAULT ((void *)0)
  ")
        ("sys/sysctl.h"
         "#include <stddef.h>
  ")
        ("complex.h"
         "#define complex _Complex
  #define _Complex_I ((double _Complex)1.0)
  #define I _Complex_I
  double creal(double _Complex z); double cimag(double _Complex z); double cabs(double _Complex z); double carg(double _Complex z); double _Complex conj(double _Complex z); double _Complex cexp(double _Complex z); double _Complex clog(double _Complex z); double _Complex cpow(double _Complex a, double _Complex b); double _Complex csqrt(double _Complex z); double _Complex csin(double _Complex z); double _Complex ccos(double _Complex z); double _Complex ctan(double _Complex z); double _Complex csinh(double _Complex z); double _Complex ccosh(double _Complex z); double _Complex ctanh(double _Complex z); double _Complex casin(double _Complex z); double _Complex cacos(double _Complex z); double _Complex catan(double _Complex z); float crealf(float _Complex z); float cimagf(float _Complex z); float cabsf(float _Complex z); float _Complex conjf(float _Complex z);
  ")))
  
    (defparameter *builtins-text*
      "int __builtin_popcount(unsigned x); int __builtin_popcountl(unsigned long x); int __builtin_popcountll(unsigned long long x); int __builtin_clz(unsigned x); int __builtin_clzl(unsigned long x); int __builtin_clzll(unsigned long long x); int __builtin_ctz(unsigned x); int __builtin_ctzl(unsigned long x); int __builtin_ctzll(unsigned long long x); int __builtin_parity(unsigned x); int __builtin_parityll(unsigned long long x); int __builtin_ffs(int x); int __builtin_ffsll(long long x); unsigned short __builtin_bswap16(unsigned short x); unsigned __builtin_bswap32(unsigned x); unsigned long long __builtin_bswap64(unsigned long long x); _Bool __builtin_add_overflow(); _Bool __builtin_sub_overflow(); _Bool __builtin_mul_overflow(); void __builtin_prefetch(const void *p, ...); int __builtin_isgreater(); int __builtin_isgreaterequal(); int __builtin_isless(); int __builtin_islessequal(); int __builtin_islessgreater(); int __builtin_isunordered(); typedef __int128 __int128_t; typedef unsigned __int128 __uint128_t;
  void __atomic_thread_fence(); void __atomic_signal_fence(); _Bool __atomic_always_lock_free(); _Bool __atomic_is_lock_free(); _Bool __atomic_test_and_set(); void __atomic_clear(); int __atomic_load_n(); void __atomic_load(); void __atomic_store_n(); void __atomic_store(); int __atomic_exchange_n(); void __atomic_exchange(); _Bool __atomic_compare_exchange_n(); _Bool __atomic_compare_exchange(); int __atomic_fetch_add(); int __atomic_fetch_sub(); int __atomic_fetch_and(); int __atomic_fetch_or(); int __atomic_fetch_xor(); int __atomic_fetch_nand(); int __atomic_add_fetch(); int __atomic_sub_fetch(); int __atomic_and_fetch(); int __atomic_or_fetch(); int __atomic_xor_fetch(); int __atomic_nand_fetch();
  #define __ATOMIC_RELAXED 0
  #define __ATOMIC_CONSUME 1
  #define __ATOMIC_ACQUIRE 2
  #define __ATOMIC_RELEASE 3
  #define __ATOMIC_ACQ_REL 4
  #define __ATOMIC_SEQ_CST 5
  #define __builtin_expect(e, c) (e)
  "))

(defconstant +npreludes+ #.(length *preludes*))

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defun text-codes (s) (map 'list #'char-code s))
  (defparameter *prelude-table*
    ;; every prelude's bytes, then the builtins' text: (bytes . offsets), offset k the start of prelude k,
    ;; offset +npreludes+ the builtins' start, and one more the end
    (let ((bytes nil) (offs nil) (at 0))
      (dolist (p *preludes*)
        (push at offs)
        (dolist (c (text-codes (second p))) (push c bytes))
        (setq at (+ at (length (second p)))))
      (push at offs)
      (dolist (c (text-codes *builtins-text*)) (push c bytes))
      (setq at (+ at (length *builtins-text*)))
      (push at offs)
      (cons (nreverse bytes) (nreverse offs)))))

(defconstant +prelude-bytes+ #.(length (car *prelude-table*)))
(declaim (type (simple-array (unsigned-byte 8) (#.(length (car *prelude-table*)))) *prelude-bytes*))
(defvar *prelude-bytes*
  (make-array #.(length (car *prelude-table*)) :element-type '(unsigned-byte 8)
              :initial-contents '#.(car *prelude-table*)))
(declaim (type (simple-array (unsigned-byte 32) (#.(+ 2 (length *preludes*)))) *prelude-off*))
(defvar *prelude-off*
  (make-array #.(+ 2 (length *preludes*)) :element-type '(unsigned-byte 32)
              :initial-contents '#.(cdr *prelude-table*)))

(defun prelude-start (k) (declare (type (unsigned-byte 32) k)) (aref *prelude-off* k))
(defun prelude-len (k)
  "the bytes of prelude K, +npreludes+ for the builtins' text"
  (declare (type (unsigned-byte 32) k))
  (- (aref *prelude-off* (+ k 1)) (aref *prelude-off* k)))

(defun prelude-find-scr (off len)
  "the prelude of the header named by the scratch's LEN bytes at OFF, or #xFFFFFFFF"
  (declare (type (unsigned-byte 32) off len))
  (let ((r #xFFFFFFFF))
    (declare (type (unsigned-byte 32) r))
    (macrolet ((tries ()
                 `(progn
                    ,@(loop for p in *preludes* for i from 0
                            collect `(when (and (= r #xFFFFFFFF) (= len ,(length (first p)))
                                                ,@(loop for c across (first p) for j from 0
                                                        collect `(= (tx scr (+ off ,j)) ,(char-code c))))
                                       (setq r ,i))))))
      (tries))
    r))
