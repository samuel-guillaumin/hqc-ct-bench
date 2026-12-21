# hqc-ct-bench — reproducible constant-time audit of HQC implementations

A small, reproducible bench that checks whether compiled HQC binaries keep the constant-time behaviour their C sources were written for. It builds HQC with several compilers and optimisation levels. Then it runs a ctgrind/TIMECOP-style harness under a patched Valgrind and reports every conditional branch, secret-indexed memory access or variable-latency instruction that depends on secret data.

HQC is the code-based KEM selected by NIST in March 2025. Target: the official implementation, https://gitlab.com/pqc-hqc/hqc (v5.1.0, v5.1.1), plus older reference points (Round 4, v5.0.0, PQClean) and Kyber512 as a calibration target.

> Status (December 2026): finding B (below) is still present in HQC v5.1.1 and was reported to the maintainers in https://gitlab.com/pqc-hqc/hqc/-/work_items/76.

## What it does

- **Build matrix**: gcc 13.3.0, 14.2.0, 15.2.0, 16.2.0 and clang 18.1.3, 20.1.2. Options `-O0`…`-O3`, `-Os`, `-Oz` (clang), the flags of the HQC v5.1 specification (`spec`) and those of its CMake build (`cmake`). Reference and AVX2 (`avx256`) implementations, hqc-1/3/5.
- **Harness** (`tools/harness/ct_kem_harness.c`): one KEM phase per run (`keygen`, `encaps`, `decaps`, plus a `none` control).
  - The phase's secret inputs are marked undefined; the harness defines `randombytes()` and declassifies public values through `-Wl,--wrap`.
  - Valgrind 3.22.0 with the KyberSlash patch (TIMECOP mode) reports any branch, address or variable-latency operand that depends on them.
- **Controls**:
  - positive: `VALGRIND_GET_VBITS` proves the taint reaches the outputs, e.g. 4417/4433 ciphertext bytes (all but the public salt) and 32/32 shared-secret bytes;
  - negative: the `none` mode taints nothing;
  - functional: `shared_secrets_match`.
- **Triage**: every alert is classified, from the assembly, as tool false positive / real leak present in the source / real compiler-induced leak / intended by the specification (rejection sampling in SampleSupport1).

## Quick start

Requirements: Linux x86-64 (tested on WSL2 Ubuntu 24.04), the compilers above, Valgrind 3.22.0 patched with the KyberSlash varlat patch, installed in `~/opt/valgrind-3.22.0-varlat`, and the HQC sources unpacked in `~/hqc_build/src` (`tools/phase2_extract_sources.sh`).

```
bash tools/phase2_bench.sh all            # whole matrix -> results/phase2/bench, tables in results/phase2/tables
bash tools/phase2_ct_run.sh hqcv5.1-avx-hqc1 gcc-15 spec   # one configuration
python3 tools/phase2_table.py results/phase2/bench results/phase2/tables
```

## Results

| Finding | Where | Configurations | Status upstream |
|---|---|---|---|
| **A** — `find_peaks` group selection compiled into secret-dependent branches | `src/x86_64/avx256/reed_muller.c:188` (v5.1.0) | gcc 13–16 at `-O3`, **including the specification flags** (gcc 15.2.0); clang-18 `-O3` | fixed in v5.1.1 (`CT_OPAQUE`); verified by this bench with 5 compilers × 7 option sets |
| **C** — strict-aliasing undefined behaviour (`uint16_t*` on a `__m256i`): decapsulation always fails | `reed_muller.c:230` (v5.1.0) | gcc 13–16 at `-O2`/`-Os` | fixed in v5.1.1 |
| lane selection in `find_peaks` compiled into a branch on the 4 low bits of each decoded byte | `reed_muller.c:232` (v5.1.0) | clang 18/20 at `-O1`/`-Oz` (not with the official flags) | reported in [hqc#61](https://gitlab.com/pqc-hqc/hqc/-/work_items/61); **still present in v5.1.1** (finding B below, work item [hqc#76](https://gitlab.com/pqc-hqc/hqc/-/work_items/76)) |
| reference implementation: Lai et al.'s `vect_write_support_to_vector` leak; `gf_carryless_mul`; ternaries in `find_peaks` | `src/ref/` (v5.1.0) | clang 18/20; `-O0`; gcc-14 `-Os` | reference code is not claimed constant-time |

**Root cause of A (gcc 15.2.0)**: `forwprop2` rewrites `message ^= mask & (message ^ (i << 4))` into `message = c ? (i << 4) : message` once `cunrolli` has fully unrolled the loop. The conditional is then expanded as a branch. Disabling either pass removes the branches (`results/phase3/root-cause/`).

**Negative results** (reported at the same level):
- no alert in key generation or encapsulation for avx256 apart from the intended SampleSupport1 rejection sampling;
- no secret-dependent division;
- clang-20 with the specification flags produces no leak in avx256;
- GCC 13 → 16 changes nothing on avx256.

## Finding B — lane selection still branches in HQC v5.1.1 (clang `-O1`/`-Oz`)


- **Where**: `src/x86_64/avx256/reed_muller.c:233-236` (v5.1.1, `0b97cb0c`), the lane-selection loop of `find_peaks`: `result |= message_mask & lanes[i]` with `message_mask = -(i == message % 16) >> 31`.
- **What**: clang 18.1.3 and 20.1.2 at `-O1` and `-Oz` emit `cmp`/`je` on `message % 16`, the 4 low bits of each decoded byte, during decapsulation, for hqc-1/3/5. Valgrind/TIMECOP reports `reed_muller.c:235` 16 × n1 times per decapsulation (736/896/1440). Nothing is reported with the specification flags or at `-O2`/`-O3` (clang vectorises the loop).
- **Context**: this pattern was reported upstream in [hqc#61](https://gitlab.com/pqc-hqc/hqc/-/work_items/61) (liboqs, Clang 18 `-O1`), confirmed by the maintainers and tracked in [hqc#71](https://gitlab.com/pqc-hqc/hqc/-/work_items/71) / [hqc#11](https://gitlab.com/pqc-hqc/hqc/-/work_items/11) as fixed for v5.1.1. The v5.1.1 fix (`99a0cf80`) only covers the group mask. The same construction was exploited by Dong & Guo (eprint 2026/693) with clang 14/15.
- **Root cause**:
  1. InstCombine turns the mask into a `select`;
  2. instruction selection emits `cmove reg, word [mem]`;
  3. LLVM's **X86 cmov Conversion** pass rewrites it into a branch (found with `-mllvm -opt-bisect-limit`; `-mllvm -x86-cmov-converter=false` removes it).
- **Fix** (`results/phase3/lane_ct_opaque.patch`): `CT_VOLATILE` + `CT_OPAQUE(message_mask)`, as already done for the group mask. Checked with it:
  - 0 alerts (18 configurations);
  - 0 conditional jumps on these lines (5 compilers × 7 option sets);
  - avx256 KATs byte-identical;
  - decoder output identical on 10^5 random codewords.

  Cost: with the spec flags, the loop is no longer vectorised (`.text` +~200 bytes, speed not measured).
- Reproduce: `bash tools/phase3_bench.sh v511` and `bash tools/phase3_bench.sh lane`, `bash tools/phase3_kat.sh`, `bash tools/phase3_bisect_clang.sh clang-20 O1`.

## Limits

- Dynamic analysis only sees executed paths. Coverage depends on the random draw; this was measured on the calibration targets.
- No timing measurement. An alert means a branch or address depends on a secret, not that the difference is measurable or exploitable. No exploitability is claimed.
- Valgrind does not see micro-architectural leaks without a branch or indexed access.
- One platform (AMD Zen 3, WSL2). The machine code depends only on compiler and flags (no `-march=native`).

## Layout

`tools/` scripts and harness · `results/` raw Valgrind outputs, tables, assembly excerpts · `docs/` notes (French).

## Responsible disclosure

Findings are reported to the HQC maintainers through their GitLab work items before any publication. Nothing here is an exploit; the bench produces detections, minimal reproducers and fixes.

## Licence

Code: MIT. Documentation and results: CC BY 4.0. See `LICENSE`. HQC excerpts quoted in reports belong to the HQC authors (see the HQC repository's licence).
