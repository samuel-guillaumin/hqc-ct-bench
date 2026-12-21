# Phase 2 — banc d'audit : compte rendu (2026-12-05)

> **Note de mise à jour (2026-12-21)** : le constat B sur v5.1.0, dit « probablement nouveau » ci-dessous, avait en fait déjà été signalé en amont (work item #61 du dépôt HQC) et étudié par Dong & Guo (eprint 2026/693).

> Périmètre : banc CT-grind/TIMECOP (Valgrind patché), sans mesure de temps, sans Binsec ni dudect (décision de Samuel). Aucune exploitation tentée. **Rien n'a été signalé ni publié** : le brouillon de divulgation (`DIVULGATION-elements.md`) attend la décision de Samuel en Phase 3.

## 0. En une page

- **La commande unique existe** : `bash tools/phase2_bench.sh all` (ou `witness`, `v51-hqc1`, `v51-hqc3`, `v51-hqc5`). Elle compile, passe chaque binaire sous Valgrind dans les 4 modes du harnais (`none`, `keygen`, `encaps`, `decaps`), puis produit `tables/table.md`, un fichier de sites par configuration (`tables/sites/CIBLE/CONFIG.tsv`), le pivot `tables/sites_pivot.tsv`, et garde les sorties brutes dans `bench/`.
- **Témoins** : les marques à la Lai du tableau de Phase 1 sont retrouvées à l'identique pour les 7 témoins. Il reste des différences sur des alertes « autres », qui ne sont pas des erreurs du banc : elles dépendent du tirage (§3).
- **v5.1, implémentation optimisée (avx256), seule revendiquée en temps constant** :
  - **constat A** : avec gcc 13, 14, **15.2.0** (le compilateur de la spécification) et 16.2.0 en `-O3`, avec les **options officielles** (spécification et CMake), `find_peaks` (`reed_muller.c:188`) est compilé en sauts conditionnels sur des bits du message décodé en décapsulation. Même chose avec clang-18 en `-O3`. Le correctif non publié `85777a69` le supprime avec les 6 compilateurs.
  - **constat B** (probablement nouveau) : la sélection de voie (`reed_muller.c:231-232`) est compilée en `cmp/jne` par clang 18 et 20 en `-O1` et `-Oz`, **y compris dans la version corrigée `85777a69`**. Hors options officielles.
  - **constat C** (bogue fonctionnel, pas une fuite) : comportement indéfini d'aliasing strict ; avec GCC en `-O2`/`-Os`, la décapsulation rate toujours. Même cause dans la R4 optimisée : **question ouverte de Phase 1 résolue**.
- **GCC 13 → 16** : aucun changement sur l'avx256 ; sur la référence, seul gcc-14 `-Os` diffère.
- **hqc-3 et hqc-5** : résultats identiques à hqc-1 (même code `find_peaks`), pas de fuite nouvelle (§5).

## 1. Environnement et reproductibilité

| Élément | Valeur |
|---|---|
| Machine | AMD Ryzen 7 5700X, WSL2 Ubuntu 24.04.5 |
| Outil | Valgrind 3.22.0 + patch KyberSlash 20240730 (`~/opt/valgrind-3.22.0-varlat`), auto-test conforme avec les 6 compilateurs (`compilers/README.md` §4) |
| Compilateurs | gcc 13.3.0, gcc 14.2.0, clang 18.1.3, clang 20.1.2 (Ubuntu) ; gcc 15.2.0 et 16.2.0 compilés depuis les sources GNU, SHA-512 et GPG vérifiés (`compilers/README.md`) |
| HQC v5.1 | tag `v5.1.0` = `06567ccb…` ; correctif `85777a69` (branche `56-fix-defects-in-rm-find_peaks`, non fusionnée) |
| Témoins | R4 réf. et opt. (2023-04-30), R4 opt. 2024-02-23, PQClean `2cc6471`, v5.0.0 réf., Kyber512 `272125f` et `4ecce06` (Phase 1) |
| Harnais | `tools/harness/ct_kem_harness.c`, cible `TARGET_HQC_V51` (§2) |

Jeux d'options (`options/README.md`) : `O0` à `Os` ; avx256 avec `-mavx -mavx2 -mbmi -mpclmul` ; `spec` = options de la spécification v5.1 §5 (`-O3 -std=c99 -funroll-all-loops`, plus `-mavx -mavx2 -mpclmul` en avx) ; `cmake` = options du `CMakeLists.txt` (avx seulement) ; `Oz` pour Clang en avx. `-g` ne change pas le code machine (vérifié, `g_check_*.txt`). Clang ignore `-funroll-all-loops` : sous Clang, `spec` = `-O3`.

## 2. Harnais v5.1 et contrôles

- `dk_kem` est une graine de 32 octets, entièrement marquée secrète en mode `decaps`.
- L'aléa passe par `randombytes()`, que le harnais définit. Seul le premier tirage de chaque phase est marqué (graine de clé, message `m`) ; le sel d'Encaps et les valeurs publiques (`seed_ek` via `hash_i`, `ek_pke` via `hqc_pke_keygen`) sont déclassifiés par `-Wl,--wrap`.
- **Contrôle positif** (`VALGRIND_GET_VBITS`, `harness_check/`) : le marquage atteint 4417 octets du chiffré sur 4433 (tout sauf le sel), 32/32 octets du secret partagé et 32/32 de `sk`. Un mode sans alerte a donc un sens.
- **Contrôle négatif `none`** : une alerte n'est gardée que si le mode `none` (rien de secret) ne signale pas le même site avec les mêmes contextes.
- `shared_secrets_match=1` dans toutes les configurations, sauf les `!m` (constat C).

## 3. Témoins : non-régression contre la Phase 1

`check_phase1.md` régénère le tableau de Phase 1 avec `tools/phase1_table.py` **inchangé** à partir des mesures de Phase 2, et le compare.

- Identiques : v5.0.0 réf., Kyber512 (les deux commits).
- Différences, toutes sur des sites « autres » ou de chemin rare :
  - PQClean : `compute_error_values` (RS) sous clang-18 `-O1` absent cette fois ;
  - R4 opt. : `crypto_kem_dec kem.c:153` change de mode ou de statut de contrôle sous clang-18 `-Os` ;
  - R4 réf. : `memset` (via NTL) passe de clang-18 `-O3` à `-Os`.
- **Cause** : relances répétées (`repeat_witness_diffs*.txt`) — ces sites apparaissent ou non selon le tirage : mémoire non initialisée lue par la R4, chemins différents dans NTL, chemin d'erreur Reed-Solomon rare. Les marques de type Lai (échantillonneurs, multiplication, décodeur) sont stables.
- **Conclusion honnête** : le banc ne retrouve pas le tableau de Phase 1 « sans aucune différence », mais toutes les différences ont une cause identifiée, qui est une limite de l'analyse dynamique (couverture dépendante des entrées), pas une erreur du banc.

**Témoins avec les compilateurs nouveaux en Phase 2** (gcc 14/15/16, clang-20 ; `tables/table_witnesses.svg`). Comparés à gcc-13 et clang-18, ils donnent les mêmes cases, sauf 4 écarts, tous examinés (`tools/phase2_witness_diff_check.sh`, sortie `witness_diff_check.txt`, 3 relances chacun) :

| Écart | Cause | Catégorie |
|---|---|---|
| v5.0.0 réf., **clang-20** `-O1` à `-Os` : `compute_z_poly reed_solomon.c:240` (R), absent avec clang-18 | clang-20 compile `z[i] = mask & sigma[i]` (masque tiré du degré du polynôme localisateur, donc du nombre d'erreurs, en décapsulation) en `dec %ax ; js` et un `movzwl` conditionnel ; clang-18 garde le masque (`sar/and`). Stable sur 3 tirages. **La fonction n'existe plus dans la v5.1** (décodeur RS réécrit) ; la v5.1 réf. n'a aucune alerte RS avec clang-20. | fuite réelle induite par le compilateur, dans une **version remplacée** et une implémentation de référence non revendiquée ; ne touche pas la cible |
| v5.0.0 réf., gcc-14 `-Os` : `find_peaks` (R) | mêmes ternaires qu'en v5.1 réf. (§6) | fuite présente dans le source |
| PQClean, gcc-14 `-O2` : plus de M (`base_mul gf2x.c:50-64`) | stable sur 3 tirages, et gcc-13 `-O2` le garde sur 3 tirages : gcc-14 `-O2` ne produit pas ce saut, gcc-15 et 16 le reproduisent | résultat négatif : différence de code machine selon la version de GCC |
| r4ref, gcc-16 `-O1` : un site O (`vect_mul gf2x.cpp:45`) | le même site est déjà compté en M ; seul le contexte attribué (« other ») varie d'un tirage à l'autre | effet du tirage, pas de nouveau site |

r4ref avec gcc-14 n'est pas testé (pas de `g++-14` installé ; NTL est en C++).

## 4. Tableau (hqc-1)

Source : `tables/table.md`, régénérable par `python3 tools/phase2_table.py results/phase2/bench results/phase2/tables`. Rendu en image (SVG, `tools/phase2_table_svg.py`, sans dépendance) : `tables/table_v51.svg` (v5.1 hqc-1/3/5 et correctif) et `tables/table_witnesses.svg` (témoins). Les deux ont été ouverts et relus : ils correspondent à `table.md`.

Légende : **S** rejet de SampleSupport1 (voulu par la spécification) · **D** division sur secret · **K** échantillonneur de clé · **E** échantillonneur d'erreur · **M** multiplication · **R** décodeur (RM/RS) · **C** comparaison/sélection du KEM · **O** autre · `·` rien · `!m` décapsulation fonctionnellement fausse.

### v5.1 avx256 (implémentation optimisée)

| compilateur | O0 | O1 | O2 | O3 | Os | Oz | spec | cmake |
|---|---|---|---|---|---|---|---|---|
| gcc-13 | S | S | S !m | R S | S !m | — | R S | R S |
| gcc-14 | S | S | S !m | R S | S !m | — | R S | R S |
| gcc-15 | S | S | S !m | R S | S !m | — | **R S** | R S |
| gcc-16 | S | S | S !m | R S | S !m | — | R S | R S |
| clang-18 | S | R S | S | R S | S | R S | R S | R S |
| clang-20 | S | R S | S | S | S | R S | S | S |

### v5.1 avx256 + correctif `85777a69`

| compilateur | O0 | O1 | O2 | O3 | Os | Oz | spec | cmake |
|---|---|---|---|---|---|---|---|---|
| gcc-13 à gcc-16 | S | S | S | S | S | — | S | S |
| clang-18, clang-20 | S | **R S** | S | S | S | **R S** | S | S |

### v5.1 référence

| compilateur | O0 | O1 | O2 | O3 | Os | spec |
|---|---|---|---|---|---|---|
| gcc-13 | R S | S | S | S | S | S |
| gcc-14 | R S | S | S | S | R S | S |
| gcc-15 | R S | S | S | S | S | S |
| gcc-16 | R S | S | S | S | S | S |
| clang-18 | R S | E K M S | E K S | E K S | E K S | E K S |
| clang-20 | R S | E K M S | E K S | E K S | E K S | E K S |

## 5. hqc-3 et hqc-5

Commandes : `bash tools/phase2_bench.sh v51-hqc3` puis `v51-hqc5` (2026-12-05, environ 8 s par configuration). 80 configurations chacune, aucun échec de compilation.

- **Résultat : identique à hqc-1**, case par case, pour la réf. et l'avx256 (`tables/table.md`, `tables/table_v51.svg`).
- **Mêmes sites, mêmes lignes** (`tables/sites_pivot.tsv`) : `find_peaks reed_muller.c:188` (A) et `:232` (B) en avx256 ; `find_peaks:155-160`, `vect_write_support_to_vector:144/156` et `gf_carryless_mul:118/129` en réf., avec les mêmes compilateurs et options.
- **Pourquoi** : `reed_muller.c`, `vector.c` et `gf.c` sont communs aux trois variantes ; seuls les paramètres changent (`src/*/hqc-N/`). Les constats A, B et C ne dépendent donc pas du niveau de sécurité.
- `!m` (constat C) aussi en hqc-3 et hqc-5 avec gcc 13 à 16 en `-O2` et `-Os`.
- Seule différence de détail : en hqc-5 réf., le site `K branch vector.c:156` est vu dans 4 configurations au lieu de 10 ; le même saut reste signalé par `K memidx vector.c:144` et `E branch vector.c:156`. Variation de couverture d'une exécution dynamique, sans changement de catégorie.
- **Pas de fuite nouvelle** en hqc-3 et hqc-5.
- **Non fait** : la cible du correctif `85777a69` n'a été passée qu'en hqc-1 (le pilote ne l'ajoute qu'à hqc-1). Comme le code de `find_peaks` est commun, on s'attend au même résultat, mais ce n'est **pas mesuré**.

## 6. Tri des alertes (hqc-1 ; valable tel quel pour hqc-3 et hqc-5, §5)

Chaque site est rangé dans l'une des 5 catégories demandées. Cause racine : ligne source et instruction (extraits d'assembleur dans `asm/`, produits par `tools/phase2_archive_asm.sh`).

| Site | Où (configurations) | Catégorie | Cause racine |
|---|---|---|---|
| `vect_generate_random_support1` (`vector.c:93,94,108,109,113` avx ; `80,88,89,93` réf.), ainsi que `is_equal`, `keccak_inc_squeeze`, `shake256_inc_squeeze` appelés depuis elle | partout | **voulue par la spécification** | tirage par rejet et recherche de doublons de SampleSupport1 (spéc. v5.1 p. 18) : le nombre de tours et les lectures d'aléa dépendent de la graine secrète. Rangé à part (décision 6). |
| `find_peaks reed_muller.c:188` (avx) | gcc 13-16 en O3/spec/cmake ; clang-18 O3/spec/cmake | **fuite réelle induite par le compilateur** (constat A) | source à masque (`message ^= message_mask & …`) ; le compilateur produit `test %ecx,%ecx ; je` sur le test `_mm256_testz_si256` (bits 4-6 du message décodé). `asm/find_peaks_188_*.txt`. Connu des mainteneurs (corrigé par `85777a69`). |
| `find_peaks reed_muller.c:232` (avx), `:235` dans `85777a69` | clang 18/20 en O1 et Oz | **fuite réelle induite par le compilateur** (constat B) | source à masque (`result |= message_mask & lanes[i]`) ; Clang produit `cmp/jne` avec un `movzwl` dans une seule branche. Non couvert par le correctif. `asm/find_peaks_232_*`, `asm/find_peaks_235_fix_*`. |
| `vect_write_support_to_vector vector.c:144,156` (réf.) | clang 18/20 de O1 à spec | **fuite réelle induite par le compilateur**, dans une implémentation **non revendiquée** en temps constant | `val |= bit_tab[j] & mask` réécrit en saut ou en accès indexé (fuite décrite par Lai, toujours présente en v5.1 réf.). `asm/ref_write_support_*`. |
| `gf_carryless_mul gf.c:118,129` (réf.) | clang 18/20 en O1 | **fuite réelle induite par le compilateur**, non revendiquée | sélection à masque `u[i] & -(…)` transformée en saut. `asm/ref_carryless_118_clang-18-O1.txt`. |
| `find_peaks reed_muller.c:155-160` (réf.) | tous en O0 ; gcc-14 Os | **fuite présente dans le source**, non revendiquée | opérateurs ternaires `absolute > peak_abs_value ? … : …` sur des valeurs secrètes : le C exprime une condition, que l'optimiseur transforme d'habitude en `cmov`, mais pas en O0 ni avec gcc-14 Os. `asm/ref_find_peaks_155_*`. |
| faux positifs de l'outil | — | **aucun gardé** | les sites aussi signalés par le mode `none` sont filtrés ; aucun site restant n'a été jugé faux positif après lecture de l'assembleur. |
| non exploitable | — | **aucun classé** | faute de mesure, je ne range aucune fuite réelle dans « non exploitable ». L'exploitabilité n'est **pas démontrée** pour A et B non plus (§8). |
| `!m` (avx, GCC O2/Os) | gcc 13-16 | hors catégories : **bogue fonctionnel** (constat C) | `reed_muller.c:230` lit un `__m256i` par un `uint16_t*` (aliasing strict) ; `-fno-strict-aliasing` et `85777a69` rétablissent 20/20 (`match_isolate.txt`). |

## 7. Ce qui change d'une version de GCC à l'autre

- **avx256** : rien. Les colonnes gcc-13, 14, 15 et 16 sont identiques (lignes R à 188 en O3/spec/cmake, `!m` en O2/Os). Les sites S varient d'une ligne à l'autre (`vector.c:94`, `fips202.c:491`…), ce qui reflète le code produit et le tirage, pas un changement de catégorie.
- **référence** : seul gcc-14 `-Os` compile les ternaires de `find_peaks` en saut ; gcc-13, 15 et 16 non.
- **Clang 18 → 20** : clang-20 n'a plus la fuite du constat A (il produit des `cmov`) ; il garde B en O1/Oz et la fuite de Lai en réf. Sur les témoins, clang-20 ajoute en revanche un saut dans `compute_z_poly` de v5.0.0 réf. (§3) : un compilateur plus récent peut aussi bien retirer qu'ajouter une fuite.
- **Témoins, GCC** : gcc-14 `-O2` retire le saut de `base_mul` de PQClean, que gcc-15 et 16 remettent ; gcc-14 `-Os` ajoute les sauts des ternaires de `find_peaks` (v5.0.0 et v5.1 réf.). Les changements ne vont donc pas dans un seul sens au fil des versions.
- **Conclusion** : passer de GCC 13 à GCC 16 n'introduit ni ne supprime de fuite sur la v5.1 hqc-1 avx256. Le défaut A est présent avec le compilateur exact de la spécification (15.2.0) comme avec 16.2.0.

## 8. Résultats négatifs (même niveau que les positifs)

- Aucune alerte en **encapsulation** et en **génération de clés** hors S, pour l'avx256, avec tous les compilateurs et toutes les options.
- Aucune division sur secret (D) ni accès mémoire indexé par un secret hors S dans la v5.1 (réf. et avx).
- Aucune alerte dans la comparaison ou la sélection du KEM (C) dans la v5.1.
- Avec les options officielles, **clang-20** ne produit aucune fuite sur l'avx256.
- Le correctif `85777a69` supprime le constat A avec les 6 compilateurs et toutes les options.
- Les marques à la Lai des témoins sont stables entre Phase 1 et Phase 2 et entre compilateurs anciens et récents.

## 9. Limites

- **Analyse dynamique** : seuls les chemins exécutés sont vus ; la couverture dépend du tirage (démontré sur les témoins, §3). Un saut rare (chemin d'erreur RS) peut être manqué.
- **Pas de mesure de temps** : une alerte dit qu'un branchement ou une adresse dépend du secret, pas que la différence est mesurable. L'exploitabilité de A et B n'est **pas démontrée** ; elle est seulement plausible par analogie avec Dong & Guo (eprint 2026/693), qui exploitent la ligne 231-232 sous Clang. C'est mon interprétation.
- **Valgrind ne voit pas** les fuites micro-architecturales sans saut ni accès indexé (latence variable d'instructions autres que la division, effets de cache sur des accès non indexés).
- **`ss_dec=0`** dans le contrôle positif pour la réf. compilée par GCC en `-O0` : hypothèse non vérifiée — Memcheck marque une valeur comme définie après l'avoir signalée. Le mode `decaps` y signale bien des sites, donc le marquage est atteint ; seule la mesure du contrôle est affectée.
- **Plateforme** : AMD Zen 3 sous WSL2, pas l'i7-11850H de la spécification. Le code machine ne dépend que du compilateur et des options (pas de `-march=native`), donc les constats sur l'assembleur sont transposables ; une mesure de temps ne le serait pas.
- **Constat C en natif** : testé avec gcc-13 et gcc-15 seulement ; gcc-14 et 16 seulement sous Valgrind.
- **Nouveauté de B** : NON VÉRIFIÉ que les mainteneurs n'ont pas d'autre correctif en cours (tickets, autres branches non examinés).
- **r4ref gcc-14** : non testé (pas de `g++-14`).
- **Correctif `85777a69`** : mesuré en hqc-1 seulement.
- **Une seule exécution par configuration** : les variations d'un tirage à l'autre ont été mesurées sur les témoins (§3), pas sur chaque configuration v5.1.

## 10. Décisions à prendre par Samuel pour la Phase 3

1. **Divulgation** : signaler ou non le constat B (et confirmer A et C) aux mainteneurs, par quel canal et avec quel délai. Brouillon : `DIVULGATION-elements.md`.
2. **Vérifier la nouveauté de B** avant tout envoi : lire les tickets et les branches du dépôt GitLab.
3. **Proposer un correctif ?** (`CT_OPAQUE` sur le masque de voie, ou sélection vectorielle), à valider d'abord avec le banc.
4. **Mesure de temps** (dudect ou autre) pour qualifier l'exploitabilité de A et B : hors périmètre actuel, décision de Samuel.
5. **Publication du banc** (README public, en anglais) : après divulgation seulement.
