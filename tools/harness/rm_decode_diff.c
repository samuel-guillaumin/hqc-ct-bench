/*
 * Phase 3: functional differential test of reed_muller_decode (x86_64/avx256).
 * Feeds N pseudo-random codewords (fixed xorshift seed, so every build sees the same inputs) to the decoder and
 * prints an FNV-1a hash of all decoded messages. Built once against upstream v5.1.1 and once against the patched copy:
 * equal hashes = identical decoder output on all inputs. Random words make the decoded byte of each block (and hence
 * the lane index message % 16 and the bit 7) uniformly spread, which exercises every branch of the selection.
 * Not a constant-time test, not a KAT.
 */
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include "parameters.h"
#include "reed_muller.h"

static uint64_t st = 0x9E3779B97F4A7C15ULL;
static uint64_t xs(void) { st ^= st << 13; st ^= st >> 7; st ^= st << 17; return st; }

int main(int argc, char **argv) {
    long n = argc > 1 ? atol(argv[1]) : 100000;
    static uint64_t cdw[VEC_N1N2_SIZE_64];
    static uint8_t msg[PARAM_N1];
    uint64_t h = 1469598103934665603ULL;
    unsigned long hist7[2] = {0, 0};
    for (long t = 0; t < n; t++) {
        for (size_t i = 0; i < VEC_N1N2_SIZE_64; i++) cdw[i] = xs();
        reed_muller_decode(msg, cdw);
        for (size_t i = 0; i < PARAM_N1; i++) { h = (h ^ msg[i]) * 1099511628211ULL; hist7[msg[i] >> 7]++; }
    }
    printf("trials=%ld blocks=%ld fnv1a=%016llx bit7: 0=%lu 1=%lu\n", n, n * (long)PARAM_N1,
           (unsigned long long)h, hist7[0], hist7[1]);
    return 0;
}
