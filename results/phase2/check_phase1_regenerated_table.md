
### hqcfix85777a69-avx-hqc1

| Compiler | Key re-sampling | Division | Error re-sampling | Multiplication |
|---|---|---|---|---|
| gcc-13 | ✓ ✓ ✓ ✓ ✓ | ○ ○ ○ ○ ○ | ○ ○ ○ ○ ○ | ○ ○ ○ ○ ○ |
| clang-18 | ✓ ✓ ✓ ✓ ✓ | ○ ○ ○ ○ ○ | ○ ○ ○ ○ ○ | ○ ○ ○ ○ ○ |

Columns are -O0 -O1 -O2 -O3 -Os. ✓ = alert reported, ○ = nothing reported.

Other alerts (not mapped to a column, to triage):

- clang-18 -O0 decaps: branch keccak_inc_squeeze fips202.c:491
- clang-18 -O0 decaps: branch keccak_inc_squeeze fips202.c:501
- clang-18 -O1 decaps: branch find_peaks reed_muller.c:235
- clang-18 -O1 keygen: branch keccak_inc_squeeze fips202.c:491
- clang-18 -O1 keygen: branch keccak_inc_squeeze fips202.c:501
- clang-18 -O1 keygen: memidx keccak_inc_squeeze fips202.c:494
- clang-18 -O3 decaps: branch keccak_inc_squeeze fips202.c:491
- clang-18 -O3 decaps: branch keccak_inc_squeeze fips202.c:501
- gcc-13 -O0 keygen: branch keccak_inc_squeeze fips202.c:491
- gcc-13 -O0 keygen: branch keccak_inc_squeeze fips202.c:501
- gcc-13 -O1 decaps: branch keccak_inc_squeeze fips202.c:491
- gcc-13 -O1 decaps: memidx keccak_inc_squeeze fips202.c:494
- gcc-13 -O2 keygen: branch keccak_inc_squeeze fips202.c:491
- gcc-13 -O3 decaps: branch keccak_inc_squeeze fips202.c:491
- gcc-13 -O3 decaps: branch keccak_inc_squeeze fips202.c:501
- gcc-13 -O3 decaps: branch keccak_inc_squeeze fips202.c:504
- gcc-13 -O3 decaps: memidx is_equal vector.c:34
- gcc-13 -O3 decaps: memidx keccak_inc_squeeze fips202.c:494
- gcc-13 -O3 keygen: memidx is_equal vector.c:34

### hqcv5.0.0-ref-hqc1

| Compiler | Key re-sampling | Division | Error re-sampling | Multiplication |
|---|---|---|---|---|
| gcc-13 | ✓ ✓ ✓ ✓ ✓ **≠ Lai (○ ○ ○ ○ ○)** | ○ ○ ○ ○ ○ | ○ ○ ○ ○ ○ | ○ ○ ○ ○ ○ |
| clang-18 | ✓ ✓ ✓ ✓ ✓ **≠ Lai (○ ✓ ✓ ✓ ✓)** | ○ ○ ○ ○ ○ | ○ ✓ ✓ ✓ ✓ | ○ ✓ ○ ○ ○ |

Columns are -O0 -O1 -O2 -O3 -Os. ✓ = alert reported, ○ = nothing reported.

Other alerts (not mapped to a column, to triage):

- clang-18 -O0 decaps: branch find_peaks reed_muller.c:156
- clang-18 -O0 decaps: branch find_peaks reed_muller.c:157
- clang-18 -O0 decaps: branch find_peaks reed_muller.c:158
- clang-18 -O2 decaps: branch compute_error_values reed_solomon.c:285
- clang-18 -O3 decaps: branch compute_error_values reed_solomon.c:0
- clang-18 -Os decaps: branch compute_error_values reed_solomon.c:285
- clang-18 -Os decaps: branch compute_error_values reed_solomon.c:317
- gcc-13 -O0 decaps: branch find_peaks reed_muller.c:156
- gcc-13 -O0 decaps: branch find_peaks reed_muller.c:157
- gcc-13 -O0 decaps: branch find_peaks reed_muller.c:161

### hqcv5.1-avx-hqc1

| Compiler | Key re-sampling | Division | Error re-sampling | Multiplication |
|---|---|---|---|---|
| gcc-13 | ✓ ✓ ✓ ✓ ✓ | ○ ○ ○ ○ ○ | ○ ○ ○ ○ ○ | ○ ○ ○ ○ ○ |
| clang-18 | ✓ ✓ ✓ ✓ ✓ | ○ ○ ○ ○ ○ | ○ ○ ○ ○ ○ | ○ ○ ○ ○ ○ |

Columns are -O0 -O1 -O2 -O3 -Os. ✓ = alert reported, ○ = nothing reported.

Other alerts (not mapped to a column, to triage):

- clang-18 -O1 decaps: branch find_peaks reed_muller.c:232
- clang-18 -O1 decaps: branch keccak_inc_squeeze fips202.c:491
- clang-18 -O1 decaps: branch keccak_inc_squeeze fips202.c:501
- clang-18 -O1 keygen: branch keccak_inc_squeeze fips202.c:491
- clang-18 -O1 keygen: branch keccak_inc_squeeze fips202.c:501
- clang-18 -O3 decaps: branch find_peaks reed_muller.c:188
- gcc-13 -O1 keygen: branch keccak_inc_squeeze fips202.c:491
- gcc-13 -O1 keygen: memidx keccak_inc_squeeze fips202.c:494
- gcc-13 -O3 decaps: branch find_peaks reed_muller.c:188
- gcc-13 -O3 decaps: memidx is_equal vector.c:34
- gcc-13 -O3 keygen: memidx is_equal vector.c:34

### hqcv5.1-ref-hqc1

| Compiler | Key re-sampling | Division | Error re-sampling | Multiplication |
|---|---|---|---|---|
| gcc-13 | ✓ ✓ ✓ ✓ ✓ | ○ ○ ○ ○ ○ | ○ ○ ○ ○ ○ | ○ ○ ○ ○ ○ |
| clang-18 | ✓ ✓ ✓ ✓ ✓ | ○ ○ ○ ○ ○ | ○ ✓ ✓ ✓ ✓ | ○ ✓ ○ ○ ○ |

Columns are -O0 -O1 -O2 -O3 -Os. ✓ = alert reported, ○ = nothing reported.

Other alerts (not mapped to a column, to triage):

- clang-18 -O0 decaps: branch find_peaks reed_muller.c:155
- clang-18 -O0 decaps: branch find_peaks reed_muller.c:156
- clang-18 -O0 decaps: branch find_peaks reed_muller.c:157
- gcc-13 -O0 decaps: branch find_peaks reed_muller.c:155
- gcc-13 -O0 decaps: branch find_peaks reed_muller.c:156
- gcc-13 -O0 decaps: branch find_peaks reed_muller.c:160

### kyber512-272125f

| Compiler | Key re-sampling | Division | Error re-sampling | Multiplication |
|---|---|---|---|---|
| gcc-13 | ○ ○ ○ ○ ○ | ○ ○ ○ ○ ○ | ○ ○ ○ ○ ○ | ○ ○ ○ ○ ○ |
| clang-18 | ○ ○ ○ ○ ○ | ○ ○ ○ ○ ○ | ○ ○ ○ ○ ○ | ○ ○ ○ ○ ○ |

Columns are -O0 -O1 -O2 -O3 -Os. ✓ = alert reported, ○ = nothing reported.

Other alerts (not mapped to a column, to triage):

- clang-18 -O0 keygen: branch rej_uniform indcpa.c:138
- clang-18 -O0 keygen: branch rej_uniform indcpa.c:140
- clang-18 -O1 decaps: branch pqcrystals_kyber512_ref_poly_frommsg poly.c:178
- clang-18 -O1 encaps: branch pqcrystals_kyber512_ref_poly_frommsg poly.c:178
- clang-18 -O1 keygen: branch rej_uniform indcpa.c:138
- clang-18 -O1 keygen: branch rej_uniform indcpa.c:140
- clang-18 -O2 keygen: branch rej_uniform indcpa.c:138
- clang-18 -O2 keygen: branch rej_uniform indcpa.c:140
- clang-18 -O3 keygen: branch rej_uniform indcpa.c:138
- clang-18 -O3 keygen: branch rej_uniform indcpa.c:140
- clang-18 -Os decaps: branch pqcrystals_kyber512_ref_poly_frommsg poly.c:178
- clang-18 -Os encaps: branch pqcrystals_kyber512_ref_poly_frommsg poly.c:178
- clang-18 -Os keygen: branch rej_uniform indcpa.c:138
- clang-18 -Os keygen: branch rej_uniform indcpa.c:140
- gcc-13 -O0 keygen: branch rej_uniform indcpa.c:138
- gcc-13 -O0 keygen: branch rej_uniform indcpa.c:140
- gcc-13 -O1 keygen: branch rej_uniform indcpa.c:138
- gcc-13 -O1 keygen: branch rej_uniform indcpa.c:140
- gcc-13 -O2 keygen: branch rej_uniform indcpa.c:138
- gcc-13 -O2 keygen: branch rej_uniform indcpa.c:140
- gcc-13 -O3 keygen: branch rej_uniform indcpa.c:138
- gcc-13 -O3 keygen: branch rej_uniform indcpa.c:140
- gcc-13 -Os keygen: branch rej_uniform indcpa.c:138
- gcc-13 -Os keygen: branch rej_uniform indcpa.c:140

### kyber512-4ecce06

| Compiler | Key re-sampling | Division | Error re-sampling | Multiplication |
|---|---|---|---|---|
| gcc-13 | ○ ○ ○ ○ ○ | ○ ○ ○ ○ ✓ | ○ ○ ○ ○ ○ | ○ ○ ○ ○ ○ |
| clang-18 | ○ ○ ○ ○ ○ | ✓ ○ ○ ○ ○ | ○ ○ ○ ○ ○ | ○ ○ ○ ○ ○ |

Columns are -O0 -O1 -O2 -O3 -Os. ✓ = alert reported, ○ = nothing reported.

Other alerts (not mapped to a column, to triage):

- clang-18 -O0 keygen: branch rej_uniform indcpa.c:135
- clang-18 -O0 keygen: branch rej_uniform indcpa.c:137
- clang-18 -O1 decaps: branch pqcrystals_kyber512_ref_poly_frommsg poly.c:167
- clang-18 -O1 encaps: branch pqcrystals_kyber512_ref_poly_frommsg poly.c:167
- clang-18 -O1 keygen: branch rej_uniform indcpa.c:135
- clang-18 -O1 keygen: branch rej_uniform indcpa.c:137
- clang-18 -O2 keygen: branch rej_uniform indcpa.c:135
- clang-18 -O2 keygen: branch rej_uniform indcpa.c:137
- clang-18 -O3 keygen: branch rej_uniform indcpa.c:135
- clang-18 -O3 keygen: branch rej_uniform indcpa.c:137
- clang-18 -Os decaps: branch pqcrystals_kyber512_ref_poly_frommsg poly.c:167
- clang-18 -Os encaps: branch pqcrystals_kyber512_ref_poly_frommsg poly.c:167
- clang-18 -Os keygen: branch rej_uniform indcpa.c:135
- clang-18 -Os keygen: branch rej_uniform indcpa.c:137
- gcc-13 -O0 keygen: branch rej_uniform indcpa.c:135
- gcc-13 -O0 keygen: branch rej_uniform indcpa.c:137
- gcc-13 -O1 keygen: branch rej_uniform indcpa.c:135
- gcc-13 -O1 keygen: branch rej_uniform indcpa.c:137
- gcc-13 -O2 keygen: branch rej_uniform indcpa.c:135
- gcc-13 -O2 keygen: branch rej_uniform indcpa.c:137
- gcc-13 -O3 keygen: branch rej_uniform indcpa.c:135
- gcc-13 -O3 keygen: branch rej_uniform indcpa.c:137
- gcc-13 -Os keygen: branch rej_uniform indcpa.c:135
- gcc-13 -Os keygen: branch rej_uniform indcpa.c:137

### pqclean-hqc128

| Compiler | Key re-sampling | Division | Error re-sampling | Multiplication |
|---|---|---|---|---|
| gcc-13 | ○ ✓ ✓ ✓ ✓ **≠ Lai (○ ○ ○ ○ ○)** | ○ ○ ○ ○ ○ | ○ ✓ ✓ ✓ ✓ **≠ Lai (○ ○ ○ ○ ○)** | ○ ✓ ✓ ○ ○ **≠ Lai (○ ○ ○ ○ ○)** |
| clang-18 | ○ ✓ ✓ ✓ ✓ | ○ ○ ○ ○ ○ | ○ ✓ ✓ ✓ ✓ | ○ ✓ ✓ ✓ ○ |

Columns are -O0 -O1 -O2 -O3 -Os. ✓ = alert reported, ○ = nothing reported.

Other alerts (not mapped to a column, to triage):

- clang-18 -O1 decaps: branch compute_elp reed_solomon.c:132
- clang-18 -O2 decaps: branch compute_elp reed_solomon.c:132
- clang-18 -O2 decaps: branch compute_error_values reed_solomon.c:232
- clang-18 -O3 decaps: branch compute_elp reed_solomon.c:132
- clang-18 -O3 decaps: branch compute_error_values reed_solomon.c:0
- clang-18 -Os decaps: branch compute_elp reed_solomon.c:132
- clang-18 -Os decaps: branch compute_error_values reed_solomon.c:232
- clang-18 -Os decaps: branch compute_error_values reed_solomon.c:264

### r4opt-2023-04-30

| Compiler | Key re-sampling | Division | Error re-sampling | Multiplication |
|---|---|---|---|---|
| gcc-13 | ○ ○ ○ ○ ○ | ✓ ✓ ✓ ✓ ✓ | ○ ○ ○ ○ ○ | ○ ○ ○ ○ ○ |
| clang-18 | ○ ○ ✓ ✓ ○ | ✓ ✓ ✓ ✓ ✓ | ○ ○ ✓ ✓ ○ | ○ ○ ○ ○ ○ |

Columns are -O0 -O1 -O2 -O3 -Os. ✓ = alert reported, ○ = nothing reported.

Other alerts (not mapped to a column, to triage):

- clang-18 -O1 decaps: branch compute_elp reed_solomon.c:330
- clang-18 -O1 decaps: branch compute_error_values reed_solomon.c:430
- clang-18 -O1 decaps: branch compute_error_values reed_solomon.c:462
- clang-18 -O1 decaps: branch find_peaks reed_muller.c:247
- clang-18 -O2 decaps: branch compute_elp reed_solomon.c:330
- clang-18 -O2 decaps: branch compute_error_values reed_solomon.c:430
- clang-18 -O3 decaps: branch compute_elp reed_solomon.c:330
- clang-18 -O3 decaps: branch compute_error_values reed_solomon.c:0
- clang-18 -Os CONTROL(none, not secret): branch compute_elp reed_solomon.c:330 [decrypt]
- clang-18 -Os CONTROL(none, not secret): branch compute_error_values reed_solomon.c:430 [decrypt]
- clang-18 -Os CONTROL(none, not secret): branch compute_error_values reed_solomon.c:462 [decrypt]
- clang-18 -Os decaps: branch crypto_kem_dec kem.c:153
- clang-18 -Os decaps: memidx crypto_kem_dec kem.c:153
- clang-18 -Os keygen: branch crypto_kem_dec kem.c:153
- clang-18 -Os keygen: memidx crypto_kem_dec kem.c:153
- gcc-13 -O3 decaps: branch find_peaks reed_muller.c:202
- gcc-13 -Os CONTROL(none, not secret): varlat vect_set_random_fixed_weight vector.c:50 [encrypt]
- gcc-13 -Os CONTROL(none, not secret): varlat vect_set_random_fixed_weight vector.c:51 [encrypt]

### r4opt-2024-02-23

| Compiler | Key re-sampling | Division | Error re-sampling | Multiplication |
|---|---|---|---|---|
| gcc-13 | ○ ○ ○ ○ ○ | ○ ○ ○ ○ ○ | ○ ○ ○ ○ ○ | ○ ○ ○ ○ ○ |
| clang-18 | ○ ○ ○ ○ ○ | ○ ○ ○ ○ ○ | ○ ○ ○ ○ ○ | ○ ○ ○ ○ ○ |

Columns are -O0 -O1 -O2 -O3 -Os. ✓ = alert reported, ○ = nothing reported.

Other alerts (not mapped to a column, to triage):

- clang-18 -O1 decaps: branch compute_elp reed_solomon.c:330
- clang-18 -O1 decaps: branch compute_error_values reed_solomon.c:430
- clang-18 -O1 decaps: branch compute_error_values reed_solomon.c:462
- clang-18 -O1 decaps: branch find_peaks reed_muller.c:247
- clang-18 -O2 decaps: branch compute_elp reed_solomon.c:330
- clang-18 -O2 decaps: branch compute_error_values reed_solomon.c:430
- clang-18 -O3 decaps: branch compute_elp reed_solomon.c:330
- clang-18 -O3 decaps: branch compute_error_values reed_solomon.c:0
- clang-18 -Os CONTROL(none, not secret): branch compute_elp reed_solomon.c:330 [decrypt]
- clang-18 -Os CONTROL(none, not secret): branch compute_error_values reed_solomon.c:430 [decrypt]
- clang-18 -Os CONTROL(none, not secret): branch compute_error_values reed_solomon.c:462 [decrypt]
- clang-18 -Os decaps: branch crypto_kem_dec kem.c:153
- clang-18 -Os decaps: memidx crypto_kem_dec kem.c:153
- gcc-13 -O3 decaps: branch find_peaks reed_muller.c:202

### r4ref-2023-04-30

| Compiler | Key re-sampling | Division | Error re-sampling | Multiplication |
|---|---|---|---|---|
| gcc-13 | ○ ○ ○ ○ ○ | ✓ ✓ ✓ ✓ ✓ | ○ ○ ○ ○ ○ | ✓ ✓ ✓ ✓ ✓ |
| clang-18 | ○ ✓ ✓ ✓ ✓ | ✓ ✓ ✓ ✓ ✓ | ○ ✓ ✓ ✓ ✓ | ✓ ✓ ✓ ✓ ✓ |

Columns are -O0 -O1 -O2 -O3 -Os. ✓ = alert reported, ○ = nothing reported.

Other alerts (not mapped to a column, to triage):

- clang-18 -O0 CONTROL(none, not secret): other realloc vg_replace_malloc.c:1690 [keygen]
- clang-18 -O0 decaps: branch find_peaks(short (*) [128]) reed_muller.cpp:155
- clang-18 -O0 decaps: branch find_peaks(short (*) [128]) reed_muller.cpp:156
- clang-18 -O0 decaps: branch find_peaks(short (*) [128]) reed_muller.cpp:157
- clang-18 -O0 decaps: memidx ? :
- clang-18 -O0 encaps: memidx ? :
- clang-18 -O0 keygen: memidx ? :
- clang-18 -O1 CONTROL(none, not secret): other realloc vg_replace_malloc.c:1690 [keygen]
- clang-18 -O1 decaps: branch compute_elp reed_solomon.cpp:204
- clang-18 -O1 decaps: memidx ? :
- clang-18 -O1 encaps: memidx ? :
- clang-18 -O1 keygen: memidx ? :
- clang-18 -O2 CONTROL(none, not secret): other realloc vg_replace_malloc.c:1690 [keygen]
- clang-18 -O2 decaps: branch compute_elp reed_solomon.cpp:204
- clang-18 -O2 decaps: branch compute_error_values reed_solomon.cpp:304
- clang-18 -O2 decaps: memidx ? :
- clang-18 -O2 encaps: memidx ? :
- clang-18 -O2 keygen: memidx ? :
- clang-18 -O3 CONTROL(none, not secret): other realloc vg_replace_malloc.c:1690 [keygen]
- clang-18 -O3 decaps: branch compute_elp reed_solomon.cpp:204
- clang-18 -O3 decaps: branch compute_error_values reed_solomon.cpp:0
- clang-18 -O3 decaps: memidx ? :
- clang-18 -O3 encaps: memidx ? :
- clang-18 -O3 keygen: memidx ? :
- clang-18 -Os CONTROL(none, not secret): other realloc vg_replace_malloc.c:1690 [keygen]
- clang-18 -Os decaps: branch compute_elp reed_solomon.cpp:204
- clang-18 -Os decaps: branch compute_error_values reed_solomon.cpp:304
- clang-18 -Os decaps: branch compute_error_values reed_solomon.cpp:336
- clang-18 -Os decaps: branch crypto_kem_dec(unsigned char*, unsigned char const*, unsigned char const*) kem.cpp:151
- clang-18 -Os decaps: branch memset vg_replace_strmem.c:1386
- clang-18 -Os decaps: memidx ? :
- clang-18 -Os decaps: memidx crypto_kem_dec(unsigned char*, unsigned char const*, unsigned char const*) kem.cpp:151
- clang-18 -Os decaps: memidx memset vg_replace_strmem.c:1386
- clang-18 -Os encaps: memidx ? :
- clang-18 -Os keygen: memidx ? :
- gcc-13 -O0 CONTROL(none, not secret): other init_modulo() gf2x.cpp:21 [keygen]
- gcc-13 -O0 decaps: branch find_peaks(short (*) [128]) reed_muller.cpp:155
- gcc-13 -O0 decaps: branch find_peaks(short (*) [128]) reed_muller.cpp:156
- gcc-13 -O0 decaps: branch find_peaks(short (*) [128]) reed_muller.cpp:157
- gcc-13 -O0 decaps: branch find_peaks(short (*) [128]) reed_muller.cpp:160
- gcc-13 -O1 CONTROL(none, not secret): other init_modulo() gf2x.cpp:21 [keygen]
- gcc-13 -O2 CONTROL(none, not secret): other init_modulo() gf2x.cpp:21 [keygen]
- gcc-13 -O3 CONTROL(none, not secret): other init_modulo gf2x.cpp:21 [keygen]
- gcc-13 -Os CONTROL(none, not secret): other init_modulo() gf2x.cpp:21 [keygen]
