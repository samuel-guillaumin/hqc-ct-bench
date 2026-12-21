/*
 * Self-test for the KyberSlash variable-latency Valgrind patch (TIMECOP mode).
 *
 * mode "div"    : 32-bit unsigned division whose dividend is secret (marked undefined)
 *                 -> expected: "Variable-latency instruction operand ... is secret/uninitialised"
 *                    with the patched Valgrind; nothing with the distro Valgrind.
 * mode "public" : same division on a public (defined) dividend -> expected: no report.
 * mode "branch" : branch on a secret -> expected: "Conditional jump or move depends on
 *                 uninitialised value(s)" with both Valgrinds (classic ctgrind behaviour).
 *                 (First version used `if (s&1) r=1; else r=2;`, which gcc -O2 compiled
 *                 without a branch: no report from either Valgrind. Kept as a lesson.)
 *
 * The divisor is read from argv so the compiler must emit a real div instruction.
 * TIMECOP mode is enabled first thing in main(): the patch decides at translation time
 * whether to instrument a division, so code translated before the request is not checked.
 */
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <valgrind/memcheck.h>

__attribute__((noinline)) static uint32_t do_div(uint32_t x, uint32_t d) { return x / d; }

int main(int argc, char **argv) {
#ifdef VALGRIND_ENABLE_TIMECOP_MODE
    VALGRIND_ENABLE_TIMECOP_MODE;
#endif
    if (argc < 3) {
        fprintf(stderr, "usage: %s div|public|branch DIVISOR\n", argv[0]);
        return 2;
    }
    uint32_t d = (uint32_t)strtoul(argv[2], NULL, 10);
    uint32_t secret = 0x12345678u;
    uint32_t r = 0;

    if (strcmp(argv[1], "div") == 0) {
        VALGRIND_MAKE_MEM_UNDEFINED(&secret, sizeof secret);
        r = do_div(secret, d);
        VALGRIND_MAKE_MEM_DEFINED(&r, sizeof r); /* stop propagation: only the div should be reported */
    } else if (strcmp(argv[1], "public") == 0) {
        r = do_div(secret, d);
    } else if (strcmp(argv[1], "branch") == 0) {
        /* A real branch with a side effect on each side, so the compiler cannot turn it into cmov. */
        VALGRIND_MAKE_MEM_UNDEFINED(&secret, sizeof secret);
        if (secret & 1)
            puts("odd");
        else
            puts("even");
    }
    printf("r=%u\n", r);
    return 0;
}
