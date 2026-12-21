/*
 * Constant-time harness (ctgrind / TIMECOP style) for KEM implementations.
 *
 * Follows the workflow of Lai et al. (eprint 2025/2162, Sec. 8): taint the secret randomness
 * of KEM.Keygen and KEM.Encaps, taint the secret key for KEM.Decaps, keep the ciphertext public.
 * One phase is tainted per run (argv[1] = keygen | encaps | decaps) so that each alert can be
 * attributed to one phase.
 *
 * Third-party sources are NOT modified. Randomness is tainted by:
 *   - providing the randomness function ourselves (PQClean: PQCLEAN_randombytes, Kyber: randombytes), or
 *   - intercepting it at link time with -Wl,--wrap=SYMBOL (HQC R4 optimized: shake_prng,
 *     HQC v5.0.0: prng_get_bytes). This works because every caller is in another translation unit
 *     and we do not use -flto.
 *
 * Select the target with -DTARGET_xxx. Must be compiled against the PATCHED memcheck.h so that
 * VALGRIND_ENABLE_TIMECOP_MODE exists; it is called first thing in main() because the patch decides
 * at translation time whether to instrument a division.
 */
#ifndef _GNU_SOURCE
#define _GNU_SOURCE
#endif
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/random.h>
#include <valgrind/memcheck.h>

static int taint_rng = 0;

static void os_random(void *buf, size_t n) {
    uint8_t *p = (uint8_t *)buf;   /* explicit cast: this file is also compiled as C++ (R4 reference) */
    while (n > 0) {
        ssize_t r = getrandom(p, n, 0);
        if (r <= 0) { perror("getrandom"); exit(3); }
        p += r; n -= (size_t)r;
    }
}

static void maybe_taint(void *buf, size_t n) {
    if (taint_rng) VALGRIND_MAKE_MEM_UNDEFINED(buf, n);
}

/* ------------------------------------------------------------------ targets */
#if defined(TARGET_PQCLEAN_HQC128)
#include "api.h"
#define KEYPAIR PQCLEAN_HQC128_CLEAN_crypto_kem_keypair
#define ENC     PQCLEAN_HQC128_CLEAN_crypto_kem_enc
#define DEC     PQCLEAN_HQC128_CLEAN_crypto_kem_dec
#define PKB  PQCLEAN_HQC128_CLEAN_CRYPTO_PUBLICKEYBYTES
#define SKB  PQCLEAN_HQC128_CLEAN_CRYPTO_SECRETKEYBYTES
#define CTB  PQCLEAN_HQC128_CLEAN_CRYPTO_CIPHERTEXTBYTES
#define SSB  PQCLEAN_HQC128_CLEAN_CRYPTO_BYTES
/* sk = sk_seed (40) || sigma (16) || pk : secret part = first 56 bytes */
#define SK_SECRET_OFF 0
#define SK_SECRET_LEN (40 + 16)
int PQCLEAN_randombytes(uint8_t *out, size_t n);
int PQCLEAN_randombytes(uint8_t *out, size_t n) { os_random(out, n); maybe_taint(out, n); return 0; }
static void target_init(void) {}

#elif defined(TARGET_HQC_R4_OPT128)
#include "api.h"
#include "shake_prng.h"
#define KEYPAIR crypto_kem_keypair
#define ENC     crypto_kem_enc
#define DEC     crypto_kem_dec
#define PKB CRYPTO_PUBLICKEYBYTES
#define SKB CRYPTO_SECRETKEYBYTES
#define CTB CRYPTO_CIPHERTEXTBYTES
#define SSB CRYPTO_BYTES
/* sk = sk_seed (40) || sigma (16) || pk */
#define SK_SECRET_OFF 0
#define SK_SECRET_LEN (40 + 16)
void __real_shake_prng(uint8_t *output, uint32_t outlen);
void __wrap_shake_prng(uint8_t *output, uint32_t outlen);
void __wrap_shake_prng(uint8_t *output, uint32_t outlen) { __real_shake_prng(output, outlen); maybe_taint(output, outlen); }
static void target_init(void) {
    uint8_t entropy[48];
    os_random(entropy, sizeof entropy);
    shake_prng_init(entropy, NULL, 48, 0);
}

#elif defined(TARGET_HQC_R4_REF128)
/* HQC R4 reference implementation (C++ with NTL). This file is compiled as C++ (-x c++) for this target,
   so shake_prng has C++ linkage: its symbol is _Z10shake_prngPhj (shake_prng(unsigned char*, unsigned int)).
   The link uses -Wl,--wrap=_Z10shake_prngPhj, hence the extern "C" wrapper names below. */
#include "api.h"
#include "shake_prng.h"
#define KEYPAIR crypto_kem_keypair
#define ENC     crypto_kem_enc
#define DEC     crypto_kem_dec
#define PKB CRYPTO_PUBLICKEYBYTES
#define SKB CRYPTO_SECRETKEYBYTES
#define CTB CRYPTO_CIPHERTEXTBYTES
#define SSB CRYPTO_BYTES
/* sk = sk_seed (40) || sigma (16) || pk  (parsing.cpp, hqc_secret_key_to_string) */
#define SK_SECRET_OFF 0
#define SK_SECRET_LEN (40 + 16)
extern "C" void __real__Z10shake_prngPhj(uint8_t *output, uint32_t outlen);
extern "C" void __wrap__Z10shake_prngPhj(uint8_t *output, uint32_t outlen);
extern "C" void __wrap__Z10shake_prngPhj(uint8_t *output, uint32_t outlen) { __real__Z10shake_prngPhj(output, outlen); maybe_taint(output, outlen); }
static void target_init(void) {
    uint8_t entropy[48];
    os_random(entropy, sizeof entropy);
    shake_prng_init(entropy, NULL, 48, 0);
}

#elif defined(TARGET_HQC_V5_REF1)
#include "api.h"
#include "symmetric.h"
#define KEYPAIR crypto_kem_keypair
#define ENC     crypto_kem_enc
#define DEC     crypto_kem_dec
#define PKB CRYPTO_PUBLICKEYBYTES
#define SKB CRYPTO_SECRETKEYBYTES
#define CTB CRYPTO_CIPHERTEXTBYTES
#define SSB CRYPTO_BYTES
/* dk_kem = ek (PKB) || seed_pke (32) || sigma (16) || seed_kem (32) : secret part = after ek */
#define SK_SECRET_OFF CRYPTO_PUBLICKEYBYTES
#define SK_SECRET_LEN (CRYPTO_SECRETKEYBYTES - CRYPTO_PUBLICKEYBYTES)
void __real_prng_get_bytes(uint8_t *output, uint32_t outlen);
void __wrap_prng_get_bytes(uint8_t *output, uint32_t outlen);
void __wrap_prng_get_bytes(uint8_t *output, uint32_t outlen) { __real_prng_get_bytes(output, outlen); maybe_taint(output, outlen); }
static void target_init(void) {
    uint8_t entropy[32];
    os_random(entropy, sizeof entropy);
    prng_init(entropy, NULL, 32, 0);
}

#elif defined(TARGET_HQC_V51)
/* HQC v5.1.0 (tag 06567ccb), ref or x86_64/avx256, any of hqc-1/3/5 (chosen by include paths).
   API (src/common/hqc-kem.c): randombytes() is provided by the integrator, so we provide it here.
   dk_kem = seed_kem (32 bytes, all secret); ek_kem = ek_pke = seed_ek (32) || s.
   Public values derived from secrets are declassified (Phase 1 lesson: Kyber rho), via link-time wrappers
   (callers are in other translation units, no -flto):
     - hash_i (symmetric.c, called from hqc.c): output = seed_dk (32, secret) || seed_ek (32, PUBLIC: it is
       copied into ek and only seeds the public vector h);
     - hqc_pke_keygen (hqc.c, called from hqc-kem.c): ek_pke output is public (it is the public key; in
       Decaps it is recomputed from the secret seed, but its value is the public key);
     - Encaps calls randombytes twice: m (PARAM_K bytes, secret) then salt (SALT_BYTES, PUBLIC: sent in the
       ciphertext). Only the first call of the encaps phase is tainted.
   Build with -DHARNESS_NO_DECLASSIFY to switch these declassifications off (comparison run). */
#include "hqc-kem.h"
#include "parameters.h"
#define KEYPAIR(pk, sk) hqc_kem_keygen((pk), (sk))
#define ENC(ct, ss, pk) hqc_kem_encaps((ss), (ct), (pk))
#define DEC(ss, ct, sk) hqc_kem_decaps((ss), (sk), (ct))
#define PKB CRYPTO_PUBLICKEYBYTES
#define SKB CRYPTO_SECRETKEYBYTES
#define CTB CRYPTO_CIPHERTEXTBYTES
#define SSB CRYPTO_BYTES
#define SK_SECRET_OFF 0
#define SK_SECRET_LEN CRYPTO_SECRETKEYBYTES
static int rb_calls_in_phase = 0;   /* reset by main() at each phase */
#define HARNESS_PHASE_RESET() (rb_calls_in_phase = 0)
int randombytes(uint8_t *out, size_t n);
int randombytes(uint8_t *out, size_t n) {
    os_random(out, n);
#ifdef HARNESS_NO_DECLASSIFY
    maybe_taint(out, n);
#else
    if (rb_calls_in_phase == 0) maybe_taint(out, n);   /* keygen: seed_kem ; encaps: m (salt stays public) */
#endif
    rb_calls_in_phase++;
    return 0;
}
void __real_hash_i(uint8_t *output, const uint8_t *seed);
void __wrap_hash_i(uint8_t *output, const uint8_t *seed);
void __wrap_hash_i(uint8_t *output, const uint8_t *seed) {
    __real_hash_i(output, seed);
#ifndef HARNESS_NO_DECLASSIFY
    VALGRIND_MAKE_MEM_DEFINED(output + SEED_BYTES, SEED_BYTES);   /* seed_ek is public */
#endif
}
void __real_hqc_pke_keygen(uint8_t *ek_pke, uint8_t *dk_pke, uint8_t *seed);
void __wrap_hqc_pke_keygen(uint8_t *ek_pke, uint8_t *dk_pke, uint8_t *seed);
void __wrap_hqc_pke_keygen(uint8_t *ek_pke, uint8_t *dk_pke, uint8_t *seed) {
    __real_hqc_pke_keygen(ek_pke, dk_pke, seed);
#ifndef HARNESS_NO_DECLASSIFY
    VALGRIND_MAKE_MEM_DEFINED(ek_pke, PUBLIC_KEY_BYTES_PKE);      /* the public key */
#endif
}
static void target_init(void) {}

#elif defined(TARGET_KYBER512_REF)
#include "kem.h"
#include "params.h"
#define KEYPAIR crypto_kem_keypair
#define ENC     crypto_kem_enc
#define DEC     crypto_kem_dec
#define PKB CRYPTO_PUBLICKEYBYTES
#define SKB CRYPTO_SECRETKEYBYTES
#define CTB CRYPTO_CIPHERTEXTBYTES
#define SSB CRYPTO_BYTES
/* sk = indcpa_sk || pk || H(pk) || z : taint indcpa_sk here, z below */
#define SK_SECRET_OFF 0
#define SK_SECRET_LEN KYBER_INDCPA_SECRETKEYBYTES
#define SK_SECRET2_OFF (KYBER_SECRETKEYBYTES - KYBER_SYMBYTES)
#define SK_SECRET2_LEN KYBER_SYMBYTES
void randombytes(uint8_t *out, size_t n);
void randombytes(uint8_t *out, size_t n) { os_random(out, n); maybe_taint(out, n); }
static void target_init(void) {}

#else
#error "define one TARGET_xxx"
#endif

#ifndef HARNESS_PHASE_RESET
#define HARNESS_PHASE_RESET() ((void)0)
#endif

static void declassify(void *p, size_t n) { VALGRIND_MAKE_MEM_DEFINED(p, n); }

/* Positive control (Phase 2): number of bytes of buf that carry taint, read without raising a Memcheck error.
   Proves that the taint of the phase really propagates to its outputs (an empty report is then meaningful).
   Returns -1 when not running under Valgrind. */
static long tainted_bytes(const void *buf, size_t n) {
    static uint8_t vb[1 << 16];
    long cnt = 0;
    for (size_t off = 0; off < n; off += sizeof vb) {
        size_t len = (n - off < sizeof vb) ? n - off : sizeof vb;
        if (VALGRIND_GET_VBITS((const uint8_t *)buf + off, vb, len) != 1) return -1;
        for (size_t i = 0; i < len; i++) cnt += (vb[i] != 0);
    }
    return cnt;
}

int main(int argc, char **argv) {
    VALGRIND_ENABLE_TIMECOP_MODE;   /* must come first: see file header */

    /* "none" taints nothing: any Memcheck report in that run comes from genuinely uninitialised
       memory (or a tool artefact), not from a secret. It is the control run. */
    if (argc != 2 || (strcmp(argv[1], "keygen") && strcmp(argv[1], "encaps") && strcmp(argv[1], "decaps")
                      && strcmp(argv[1], "none"))) {
        fprintf(stderr, "usage: %s keygen|encaps|decaps|none\n", argv[0]);
        return 2;
    }
    const char *mode = argv[1];
    static uint8_t pk[PKB], sk[SKB], ct[CTB], ss1[SSB], ss2[SSB];

    target_init();

    /* KEM.Keygen: taint its randomness if mode == keygen */
    taint_rng = (strcmp(mode, "keygen") == 0);
    HARNESS_PHASE_RESET();
    KEYPAIR(pk, sk);
    taint_rng = 0;
    long t_pk = tainted_bytes(pk, sizeof pk), t_sk = tainted_bytes(sk, sizeof sk);
    declassify(pk, sizeof pk);
    declassify(sk, sizeof sk);   /* re-tainted precisely below for decaps */

    /* KEM.Encaps: taint its randomness if mode == encaps; the ciphertext is public */
    taint_rng = (strcmp(mode, "encaps") == 0);
    HARNESS_PHASE_RESET();
    ENC(ct, ss1, pk);
    taint_rng = 0;
    long t_ct = tainted_bytes(ct, sizeof ct), t_ss1 = tainted_bytes(ss1, sizeof ss1);
    declassify(ct, sizeof ct);
    declassify(ss1, sizeof ss1);

    /* KEM.Decaps: taint the secret part of the secret key if mode == decaps */
    if (strcmp(mode, "decaps") == 0) {
        VALGRIND_MAKE_MEM_UNDEFINED(sk + SK_SECRET_OFF, SK_SECRET_LEN);
#ifdef SK_SECRET2_OFF
        VALGRIND_MAKE_MEM_UNDEFINED(sk + SK_SECRET2_OFF, SK_SECRET2_LEN);
#endif
    }
    int ret = DEC(ss2, ct, sk);
    long t_ss2 = tainted_bytes(ss2, sizeof ss2);
    declassify(&ret, sizeof ret);
    declassify(ss2, sizeof ss2);

    int ok = (memcmp(ss1, ss2, SSB) == 0);
    printf("mode=%s dec_ret=%d shared_secrets_match=%d\n", mode, ret, ok);
    /* separate line so that the Phase 1 one-line summary is unchanged */
    fprintf(stderr, "taint_reached: pk=%ld sk=%ld ct=%ld ss_enc=%ld ss_dec=%ld\n", t_pk, t_sk, t_ct, t_ss1, t_ss2);
    return 0;
}
