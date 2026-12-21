# Phase 1, étape 2 — outillage (2026-12-04)

Machine : AMD Ryzen 7 5700X, Windows 11, WSL2 Ubuntu 24.04.5, noyau 6.6.87.2-microsoft-standard-WSL2. Versions exactes : `toolchain_versions.txt`.

## État des paquets validés par Samuel

| Paquet | État au 2026-12-04 (fin de session) |
|---|---|
| gcc-13 | 13.3.0-6ubuntu2~24.04.1 (déjà présent) |
| bzip2 | 1.0.8-5.1ubuntu0.1 (déjà présent ; ma première sonde l'avait affiché vide à tort) |
| **clang-18, gcc-14, cmake, autoconf, automake** | **PAS INSTALLÉS** : `sudo` demande un mot de passe, la commande apt est à lancer par Samuel |
| autoconf, automake | **inutiles** finalement : le patch 20240730 ne touche pas au système de construction |

## Valgrind patché (variable-latency, KyberSlash)

- Source : `valgrind-3.22.0.tar.bz2` (sourceware.org), 16 565 502 octets, SHA-256 `c811db5a…d6d2d4c` (`downloads.txt`).
  - **Signature GPG bonne** (`gpg_verify.txt`) : sous-clé `12768A96…ACD99A78` de « Mark Wielaard » (clé primaire `EC3C FE88 … 49DE 760A`), récupérée sur keyserver.ubuntu.com.
  - **Limite** : clé non certifiée par une clé de confiance (avertissement gpg normal). Que Mark Wielaard soit bien le mainteneur des versions de Valgrind, je le sais de mémoire : non revérifié ici.
  - Premier essai sur keys.openpgp.org : clé sans identité, inutilisable.
- Patch : `valgrind-varlat-patch-20240730.tar.gz` (kyberslash.cr.yp.to), 12 264 octets, SHA-256 `612193f7…57ea7740`.
  - **Aucune signature ni empreinte publiée** par les auteurs.
  - Les deux fichiers ont été **lus en entier** avant application : `valgrind-3.22.0-varlat.patch` (24 341 octets, SHA-256 `4b684f1b…1bc612`) et `…-memcheck-h-only.patch` (sous-ensemble du précédent, limité à `memcheck.h`).
  - Le patch ne modifie que Memcheck : `mc_errors.c`, `mc_include.h`, `mc_main.c`, `mc_translate.c`, `memcheck.h`.
- Construction : `tools/phase1_build_valgrind.sh`. Sources dans `~/hqc_build/valgrind-3.22.0`, installation dans **`~/opt/valgrind-3.22.0-varlat/`**. Le patch s'est appliqué sans rejet (sortie de `patch`). Journaux : `valgrind_configure.log`, `valgrind_make.log`, `valgrind_install.log`.
- Témoin non patché : `/usr/bin/valgrind`, paquet Ubuntu 1:3.22.0-0ubuntu3.

## Ce que fait le patch (lu dans le code)

- Il **n'ajoute pas un nouvel outil** : il ajoute à Memcheck un « mode TIMECOP ». Dans ce mode, si un opérand d'une opération à latence variable est non défini (c'est ainsi qu'on marque un secret), Memcheck émet l'erreur `Variable-latency instruction operand of size N is secret/uninitialised`.
- Opérations couvertes (IR de Valgrind) :
  - divisions entières : `DivModU64to32` et `DivModS64to32` (le `div r32` de x86-64), `DivModU128to64` / `S128to64`, `DivModU64to64` / `S64to64`, `DivModU32to32` / `S32to32`, `DivS32`, `DivU32`, `DivS64E`, `DivU64E` ;
  - divisions et racines carrées flottantes (scalaires et vectorielles) ;
  - `PRem`, `ModS128`.
- **Activation** : la macro `VALGRIND_ENABLE_TIMECOP_MODE` du `memcheck.h` patché (requête client `VG_USERREQ__TIMECOP_MODE`), comme dit l'article. Il n'y a pas de variable d'environnement.
- **Piège important pour le harnais (lu dans `mc_translate.c`)** : le test `MC_(timecop_mode)` a lieu **au moment où Valgrind traduit un bloc de code**, pas à son exécution. Un code déjà traduit avant l'appel de `VALGRIND_ENABLE_TIMECOP_MODE` n'est pas instrumenté pour les divisions. Le harnais doit donc activer le mode **au tout début de `main`**, avant tout appel à la bibliothèque testée.
- La taille signalée est celle de l'opérande dans l'IR : un `div %esi` (32 bits) apparaît comme « size 8 », parce que le dividende est la paire `edx:eax` (64 bits, opération `DivModU64to32`).
- Les branchements sur secret sont signalés **par Memcheck normal**, patché ou non (`Conditional jump or move depends on uninitialised value(s)`) : c'est le principe de ctgrind/TIMECOP.

## Auto-test (`tools/selftest/varlat_selftest.c`, `tools/phase1_selftest.sh`)

- Compilation : `gcc-13 -O2 -g -std=c99`, avec `memcheck.h` du Valgrind patché.
- `objdump` confirme un vrai `div %esi` dans `do_div`, et un vrai `testb $0x1` puis `je` pour le branchement.
- Diviseur : 17669 (la valeur citée par Schröder), passé en argument pour forcer un vrai `div`.

| Valgrind | division sur secret | division publique | branchement sur secret |
|---|---|---|---|
| patché (TIMECOP actif) | **signalée** (exit 1) | rien (exit 0) | signalé (exit 1) |
| Ubuntu (non patché) | **rien** (exit 0) | rien | signalé (exit 1) |

Sorties brutes : `selftest/*.txt`. **Conclusion : l'outil fait ce que l'article décrit.** Il détecte une division dont le dividende est secret, ce que le Valgrind normal ne fait pas.

**Erreur de ma part, consignée** : mon premier témoin de branchement (`if (s&1) r=1; else r=2;`) a été compilé **sans branchement** par gcc 13 en `-O2`, donc aucun des deux Valgrind ne signalait rien. Sorties gardées dans `selftest_run1_bad_branch_control/`. C'était un témoin mal construit, pas un défaut de l'outil. Mais c'est aussi, en petit, le phénomène étudié par ce projet : le compilateur décide s'il y a un branchement ou non.
