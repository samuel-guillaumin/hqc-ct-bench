# Phase 2, étape 1 : jeux d'options de compilation (2026-12-04)

Les sorties brutes sont dans ce dossier :
- `spec_v5.1.txt` (texte de la spécification, `pdftotext -layout`) et `spec_hits.txt` (lignes contenant compilateur, options ou plateforme, avec leur page) ;
- `v5.1_cmake_all.txt` (tous les fichiers de construction du tag v5.1.0) et `v5.1_buildfiles.txt` ;
- `phase1_durations.tsv` (durée de chaque configuration de Phase 1).

Scripts : `tools/phase2_read_options.sh`, `tools/phase2_v51_grep.sh` et `tools/phase2_phase1_durations.sh`. Ils ne font que lire ; `impls/` n'est pas modifié, puisque tout passe par `git show` et `git grep` sur le commit `06567ccb`.

## 1. Ce que dit la spécification v5.1 (§5, p. 45 du PDF, numérotée 45)

- **Plateforme** : Ubuntu 22.04.2, Intel Core i7-11850H, Hyper-Threading et Turbo Boost désactivés, **gcc 15.2.0**.
- **Paragraphe « Constant time »** : je le résume, je ne le traduis pas mot à mot. L'implémentation **optimisée** est écrite en temps constant. Elle ne devrait donc rien laisser fuir *lorsqu'elle est compilée sur cette plateforme, avec ce compilateur et les options qui suivent*.
  - **La revendication ne porte que sur l'implémentation optimisée.** Rien de tel n'est dit pour la référence.
  - Elle est **conditionnée** à gcc 15.2.0 et aux options du §5.2.
- **§5.1, référence** : `-O3 -std=c99 -funroll-all-loops -pedantic -Wall -Wextra`.
- **§5.2, optimisée** : `-O3 -std=c99 -funroll-all-loops -mavx -mavx2 -mpclmul -pedantic -Wall -Wextra`.
- Pour Clang, la spécification ne donne aucune option.

## 2. Ce que fait le dépôt v5.1.0

| Source | ref | x86_64 / avx256 |
|---|---|---|
| `packaging/utils/make/Makefile_ref` et `Makefile_x86_64`, livrés dans le paquet NIST | `-O3 -std=c99 -funroll-all-loops -pedantic -Wall -Wextra` | `… -mavx -mavx2 -mpclmul …`, **identique à la spécification** |
| `CMakeLists.txt` avec GCC | `-O3`, `-std=c99`, avertissements, et en plus `-O3 -DNDEBUG` en Release. **Pas de `-funroll-all-loops`** | `-funroll-all-loops -mavx -mavx2 -mbmi -mpclmul -O3` |
| `CMakeLists.txt` avec Clang | idem | **`-funroll-loops`** `-mavx -mavx2 -mbmi -mpclmul -O3` |
| `CMakeLists.txt` en Debug | `-O0` | `-O0` |

Constats :
- **`NDEBUG` ne change rien** : le source v5.1 ne contient aucun `assert` (`git grep` vide).
- **La configuration CMake de la référence revient donc à `-O3 -std=c99`**, ce qui est déjà une case du balayage.
- **`-mbmi` change la configuration** : le source n'utilise aucune fonction intrinsèque BMI (`git grep` vide), mais `-mbmi` autorise le compilateur à émettre lui-même `andn`, `tzcnt`, `blsr`… La génération de code peut donc différer. La configuration CMake de l'avx256 est donc distincte de celle de la spécification.
- Les avertissements (`-Wall`, `-pedantic`, …) ne changent pas le code généré ; je les omets.
- CMake avec `CMAKE_C_STANDARD 99` et `CMAKE_C_EXTENSIONS OFF` donne `-std=c99`. **Je l'ai déduit, je ne l'ai pas observé sur une ligne de commande réelle** : à confirmer à l'étape 4 avec `compile_commands.json` si on le juge utile.

## 3. Jeux d'options proposés

Toutes les configurations reçoivent en plus `-g` (pour avoir les lignes source dans Valgrind) et `-I` vers le `memcheck.h` patché.

| Nom | Cible | Options | Compilateurs | Raison |
|---|---|---|---|---|
| `O0` `O1` `O2` `O3` `Os` | ref | `-Ox -std=c99` | tous | balayage comparable à Lai ; `O3` = CMake |
| `spec` | ref | `-O3 -std=c99 -funroll-all-loops` | tous | spéc. §5.1 = `Makefile_ref` |
| `O0` `O1` `O2` `O3` `Os` | avx256 | `-Ox -std=c99 -mavx -mavx2 -mbmi -mpclmul` | tous | balayage ; mêmes drapeaux que la R4 optimisée de Phase 1 |
| `spec` | avx256 | `-O3 -std=c99 -funroll-all-loops -mavx -mavx2 -mpclmul` | tous | **spéc. §5.2 = `Makefile_x86_64` : la configuration de la revendication** |
| `cmake` | avx256 | GCC : `-O3 -std=c99 -funroll-all-loops -mavx -mavx2 -mbmi -mpclmul` ; Clang : `-funroll-loops` à la place | tous | ce que construit réellement le dépôt |
| `Oz` | avx256 | `-Oz -std=c99 -mavx -mavx2 -mbmi -mpclmul` | clang seulement | Dong & Guo voient la fuite en `-Oz` |

**La configuration centrale** est `avx256 / spec / gcc-15.2.0`. C'est la seule pour laquelle la spécification revendique le temps constant. Toutes les autres configurations servent de comparaison.

**Option `-funroll-all-loops` avec Clang** : Clang l'accepte-t-il, l'ignore-t-il ou la refuse-t-il ? NON VÉRIFIÉ, je le verrai à la première compilation. S'il l'ignore, `spec` sous Clang revient au même que `O3`, plus `-mpclmul` sans `-mbmi`. Je le noterai.

**`-g` change-t-il le code ?** GCC est conçu pour que non (`-fcompare-debug`). Pour Clang, NON VÉRIFIÉ. Contrôle proposé à l'étape 4 : pour chaque compilateur, compiler `spec` avec et sans `-g` et comparer `objdump -d` sur les sections de code. Cela fait 12 compilations, sans passer par Valgrind.

## 4. Taille de la matrice et durée

**v5.1, hqc-1** :
- par compilateur GCC (13, 14, 15.2.0, 16) : 6 configurations ref + 7 avx256 = 13. Soit 4 × 13 = **52**.
- par compilateur Clang (18, 20) : 6 configurations ref + 8 avx256 = 14. Soit 2 × 14 = **28**.
- **Total : 80 configurations**, chacune avec 4 exécutions sous Valgrind.

**Durée mesurée en Phase 1** (`phase1_durations.tsv`) :
- Il s'agit du temps écoulé entre la fin de la compilation et le dernier résumé, soit les 4 passages sous Valgrind, mesuré par les dates de modification des fichiers.
- Valeurs : **2 à 8 s** pour la plupart des cibles C, **jusqu'à 24 s** pour PQClean clang `-O3`, **20 à 29 s** pour la référence C++/NTL.
- **Le « 1 à 2 minutes par configuration » du prompt est donc surestimé d'un facteur 5 à 30.** Il incluait peut-être la compilation, qui n'est pas mesurée ici, ou un souvenir approximatif. Je corrige le chiffre.
- Estimation pour la v5.1 hqc-1 : 80 × (environ 10 s de compilation + 5 à 30 s de Valgrind) ≈ **20 à 55 minutes en série**. C'est à confirmer, car le décodeur de la v5.1 peut être plus lourd.

**Conséquences** :
- **Pas besoin de parallélisme.** Je propose une exécution en série, plus simple et plus déterministe. Le parallélisme reste possible plus tard si nécessaire.
- **hqc-3 et hqc-5 deviennent abordables.** D'après les Tableaux 10 et 11 de la spécification, ils coûtent environ 3 fois et 7 à 7,5 fois les cycles de hqc-1. Ajouter les deux multiplie donc le temps par environ 11, soit **4 à 10 heures en série** : de quoi tourner une nuit.

**Témoins** :
- reproduction de Phase 1 : 5 cibles × {gcc-13, clang-18} × `O0` à `Os` = **50 configurations**, plus 20 si on ajoute Kyber. Moins de 30 minutes.
- extension facultative aux 4 nouveaux compilateurs : 100 configurations de plus (+40 pour Kyber), environ 1 heure.
