/* Minimal reproducer of finding B: the lane-selection loop of find_peaks (HQC v5.1.1,
   src/x86_64/avx256/reed_muller.c:233-236), isolated. Same expression, same types.
   Expected: clang 18/20 at -O1/-Oz turn the mask into cmp + je (secret-dependent branch on message % 16).
   Build with -DOPAQUE to apply the CT_OPAQUE barrier of HQC's ct_opaque.h (proposed fix). */
#include <stdint.h>

#ifdef OPAQUE
#define CT_OPAQUE(var) __asm__("" : "+r"(var) :)
#else
#define CT_OPAQUE(var)
#endif

uint16_t lane_select(const uint16_t lanes[16], uint32_t message) {
    uint16_t result = 0;
    for (uint32_t i = 0; i < 16; i++) {
        int32_t message_mask = (-(int32_t)(i == message % 16)) >> (sizeof(int32_t) * 8 - 1);
        CT_OPAQUE(message_mask);
        result |= message_mask & lanes[i];
    }
    return result;
}
