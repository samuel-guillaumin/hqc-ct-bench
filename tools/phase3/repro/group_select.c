/* Minimal reproducer of finding A: the group-selection loop of find_peaks (HQC v5.1.0,
   src/x86_64/avx256/reed_muller.c:185-189), isolated. Same expression, same types.
   Expected: gcc 13-16 at -O3 (spec flags) and clang-18 at -O3 turn the mask into test + je (branches on the
   group of the peak, bits 4-6 of the decoded byte). Build with -DOPAQUE for the CT_OPAQUE fix of v5.1.1. */
#include <immintrin.h>
#include <stddef.h>
#include <stdint.h>

#ifdef OPAQUE
#define CT_OPAQUE(var) __asm__("" : "+r"(var) :)
#else
#define CT_OPAQUE(var)
#endif

size_t group_select(const __m256i abs_rows[8], __m256i bound) {
    size_t message = 0x70;
    for (int32_t i = 7; i >= 0; i--) {
        __m256i bitmap = _mm256_cmpgt_epi16(abs_rows[i], bound);
        int message_mask = (-(int16_t)(_mm256_testz_si256(bitmap, bitmap) == 0)) >> 15;
        CT_OPAQUE(message_mask);
        message ^= message_mask & (message ^ (unsigned)i << 4);
    }
    return message;
}
