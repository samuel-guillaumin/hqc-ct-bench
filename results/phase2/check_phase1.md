# Phase 2 — non-regression check against the Phase 1 table

Reference: `/mnt/c/Users/user/Desktop/hqc_crypto/results/phase1/repro/table.md`. Regenerated from `/mnt/c/Users/user/Desktop/hqc_crypto/results/phase2/bench` with the unchanged `tools/phase1_table.py`.

- hqcv5.0.0-ref-hqc1: identical (16 lines)
- kyber512-272125f: identical (30 lines)
- kyber512-4ecce06: identical (30 lines)
- **pqclean-hqc128: DIFFERENT**

```diff
- - clang-18 -O1 decaps: branch compute_error_values reed_solomon.c:232
- - clang-18 -O1 decaps: branch compute_error_values reed_solomon.c:264
```
- **r4opt-2023-04-30: DIFFERENT**

```diff
+ - clang-18 -Os keygen: branch crypto_kem_dec kem.c:153
+ - clang-18 -Os keygen: memidx crypto_kem_dec kem.c:153
```
- **r4opt-2024-02-23: DIFFERENT**

```diff
- - clang-18 -Os CONTROL(none, not secret): branch crypto_kem_dec kem.c:153 [other]
- - clang-18 -Os CONTROL(none, not secret): memidx crypto_kem_dec kem.c:153 [other]
+ - clang-18 -Os decaps: branch crypto_kem_dec kem.c:153
+ - clang-18 -Os decaps: memidx crypto_kem_dec kem.c:153
```
- **r4ref-2023-04-30: DIFFERENT**

```diff
- - clang-18 -O3 decaps: branch memset vg_replace_strmem.c:1386
- - clang-18 -O3 decaps: memidx memset vg_replace_strmem.c:1386
+ - clang-18 -Os decaps: branch memset vg_replace_strmem.c:1386
+ - clang-18 -Os decaps: memidx memset vg_replace_strmem.c:1386
```

**Result: DIFFERENCES FOUND**
