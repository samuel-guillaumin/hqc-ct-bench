# Phase 1, étape 1 — relevé des versions (2026-12-04)

Clones faits par `tools/phase1_clone.sh` (WSL2 Ubuntu 24.04.5, git 2.43.0), avec `--no-checkout` : aucun arbre de travail extrait, rien de modifié dans `impls/`. Sorties brutes à côté de ce fichier.

## HQC officiel — `impls/hqc-official` (https://gitlab.com/pqc-hqc/hqc.git)

Sortie brute : `hqc-official_inspect.txt`, `hqc-official_changelog_readme.txt`.

| Objet | Commit complet | Date du commit | Remarque |
|---|---|---|---|
| **tag v5.1.0** = `main` = `next-release` | `06567ccbad10580d78dd7863b15d23f41076d57f` | 2026-10-26 | **Version figée pour le projet.** Même hash que liboqs (`06567cc`) |
| tag v5.0.0 | `f46e54222ffb76706678a9ec8a43cd2188a12ab1` | 2025-08-22 | hash `f46e5422` des articles 2026/1491 et 2026/1906 : **VÉRIFIÉ** |
| branche `56-fix-defects-in-rm-find_peaks` | `85777a6933af6884a89e9dae318de55997d59784` | 2026-11-09 | **Postérieur à la v5.1, pas dans `main`** |
| branche `4-make-portable-…-macos` | `1197d4ac1f7a102af5992bce593731bfdf17b485` | 2026-09-26 | compilation sur ARM, sans lien avec le temps constant |

- **`161cd4fd` (2026/1491) et `296425bd` (Dong & Guo, `next-release`) : INTROUVABLES** dans le dépôt public (toutes branches et tous tags). L'historique public ne compte que 17 commits, du « Initial commit » du 2025-08-22 jusqu'aux branches actuelles. Les 12 commits de la v5.1 portent tous une date de commit entre 16:18:20 et 16:18:21 le 2026-10-26 : **cela suggère une réécriture d'historique (rebase) au moment de la publication** (interprétation de ma part, non confirmée). Ces deux hash restent **NON VÉRIFIÉS** : le code exact attaqué par Dong & Guo n'est pas récupérable depuis ce dépôt.
- **CHANGELOG** : la v5.1.0 n'annonce aucun correctif de temps constant (API, `dk_kem` compressé, paramètres w, polynôme de GF(2⁸), échantillonnage, RS, matrice RM(1,7), XOF). Le CHANGELOG d'avant la v5.0 (`packaging/utils/CHANGELOG.md`) confirme : 2024-02-23 Barrett au lieu de `%` (Schröder) ; 2025-08-22 « branchement introduit par le compilateur dans `compute_elp` » corrigé, signalé par Lai et Zhang ; 2025-02-19 bug `kem.c` (Quarkslab).
- **README v5.1 (§ Security)** : la portée est limitée aux attaques par mesure du temps. Le durcissement contre les fuites introduites par le compilateur est « en cours ». Seules les fuites obtenues **avec leurs instructions de compilation et sur les architectures visées** sont prises en compte (renvoi aux tickets #11 et #12, non ouverts).
- **Commit `85777a69` (après la v5.1)** : il ajoute `src/common/ct_opaque.h` (barrière `__asm__("" : "+r"(var))`, avec repli sur `volatile`) et l'applique à `message_mask` dans `find_peaks` (AVX2, `reed_muller.c`). C'est **le motif de Dong & Guo** (sélection de pic RM, AVX2). Il change aussi `width` (borne de la recherche binaire : `5+M/2` devient `6+M/2`), ce qui ressemble à une **correction fonctionnelle** et non à une simple correction de temps (interprétation à vérifier). **Ce correctif n'est pas dans la v5.1 publiée** : la v5.1 telle que publiée reste une cible pertinente.
- **Écart d'options** entre la spécification v5.1 §5 et le `CMakeLists.txt` :

  | | Spécification v5.1 §5 | `CMakeLists.txt` de la v5.1 |
  |---|---|---|
  | Build x86_64 avec GCC | `-O3 -std=c99 -funroll-all-loops -mavx -mavx2 -mpclmul` | **ajoute `-mbmi`** |
  | Build x86_64 avec Clang | pas d'options données | `-funroll-loops` au lieu de `-funroll-all-loops` |
  | Build ref | `-O3 -std=c99 -funroll-all-loops` | `-funroll-all-loops` **absent** |
  | Build Debug (CMake) | — | `-O0` |

  Le banc devra donc tester les deux jeux d'options (spécification et CMake).

## PQClean — `impls/PQClean` (https://github.com/PQClean/PQClean.git)

Sortie brute : `pqclean_inspect.txt`.

- `2cc6471` = `2cc64716044832eea747234ddbffc06746ab815d` (fusion de la PR #592, 2025-04-14, sur `master`) : **VÉRIFIÉ**. Contient `crypto_kem/hqc-{128,192,256}` (variante `clean` seulement).
- Dernier commit du dépôt : `0586a824…` (2026-08-04, avis de retrait). Dernière modification d'HQC : `99630892` (2024-12-10, correctif du bug de décapsulation). **Le code HQC de `2cc6471` est donc identique à celui du dernier commit, et antérieur au signalement de Lai (9 juin 2025).** C'est la bonne version pour comparer avec le Tableau 2 de Lai.
- L'HQC de PQClean vient de la soumission du 2023-04-30, **avant** le patch Barrett officiel. Pourtant `vector.c` réduit **sans `%`** : il utilise une fonction `reduce()` de type Barrett (table `m_val`, puis `cond_sub`). C'est cohérent avec le ○ de Lai dans la colonne « division ». On y trouve aussi le motif de masquage `mask64 = 0 - tmp; val |= bit_tab[j] & mask64`, celui que Lai décrit comme la fuite 1 (réécriture de clé) sous Clang-18.

## Kyber (référence) — `impls/kyber` (https://github.com/pq-crystals/kyber.git)

Sortie brute : `kyber_log.txt`.

- **Version vulnérable retenue : `4ecce06d584a4e7cecc42f141aadae39b8431b06`** (2023-07-26), parent du premier correctif `bc8e640` (2023-12-01). Elle contient des divisions `/KYBER_Q` dans `ref/poly.c` : `poly_compress`, lignes 30 et 45 (KyberSlash2), et `poly_tomsg`, ligne 190 (KyberSlash1) ; ainsi que dans `ref/polyvec.c` (`polyvec_compress`).
- Version corrigée (témoin négatif) : `272125f6acc8e8b6850fd68ceb901a660ff48196` (2023-12-30), où ces divisions sont en commentaire.
- **Écart possible** avec l'article KyberSlash : je n'ai pas lu quel commit l'article utilise exactement (son §7.1 lu porte sur AArch64 avec gcc 11.2.1, en `-Os`). À vérifier pendant la reproduction.

## Code HQC R4 d'avant le patch du 2024-02-23

- **Absent de git** : le dépôt officiel commence le 2025-08-22, et PQClean n'a jamais contenu la version avec `%`.
- Source désignée par le CHANGELOG officiel : `https://pqc-hqc.org/doc/archive_submissions.zip`.
- **Téléchargée le 2026-12-04** avec l'accord de Samuel (`tools/phase1_fetch_archive.sh`), dans `impls/hqc-archive-submissions/archive_submissions.zip`. Elle est stockée telle quelle, **sans extraction**.
  - Taille : 301 896 604 octets, égale à la taille annoncée par la requête HEAD (Last-Modified 2025-08-28).
  - SHA-256 : `c7a156416cce979763cdf8a1b29dbdf7edbc9cd43fd17a10ea64d9ed6aead886`.
  - Sorties : `archive_submissions_fetch.txt`, `archive_submissions_list.txt` (listing, avec un niveau de zip imbriqué).
- Contenu : 13 paquets internes `hqc-submission_<date>.zip`, de 2017-11-30 à 2025-08-22.
- **Recherche du motif de Schröder** (`tools/phase1_find_r4.sh` ; lecture en mémoire avec `tools/zip_grep.py` ; sortie `archive_r4_modulo.txt`), sur hqc-128 :

  | Paquet | `Optimized_Implementation` (C, AVX2) | `Reference_Implementation` | `Additional_Implementation` |
  |---|---|---|---|
  | 2023-04-30 | **`vector.c:51` : `tmp[i] = i + rand_u32[i] % (PARAM_N - i);`** | `vector.cpp:49`, **C++** (NTL), même `%` | `vector.c:54` : `support[i] % PARAM_N` |
  | 2024-02-23 | `barrett_reduce` (l. 29, 72) : **patché** | `vector.cpp:49` : **`%` toujours présent** | `vector.c:54` : inchangé |

- **Conclusion : la cible « R4 d'avant le patch DaS » = `hqc-submission_2023-04-30.zip!/Optimized_Implementation/`**. C'est le motif exact décrit par Schröder, et le paquet du 2024-02-23 l'enlève. Le témoin patché est `hqc-submission_2024-02-23.zip!/Optimized_Implementation/`.
- **Points ouverts** :
  1. Le Tableau 2 de Lai ne dit pas (dans ce que j'ai lu) **quelle implémentation** de la R4 a été testée : l'optimisée, ou la référence C++/NTL qui garde le `%` jusqu'en 2025. **NON VÉRIFIÉ.**
  2. Le patch du 2024-02-23 ne touche que l'optimisée : la référence C++ n'est devenue « constant-time » que le 2025-08-22 (CHANGELOG).
  3. Le rôle d'`Additional_Implementation` n'est pas identifié (fichiers non lus).
  4. Il n'y a pas de paquet `2022-10-01` dans l'archive, alors que le CHANGELOG cite cette date.
- Autre source possible, non ouverte : l'artefact de Schröder (`github.com/hqc-attack/divide-and-surrender`).
