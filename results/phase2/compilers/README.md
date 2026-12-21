# Phase 2, étape 2 : compilateurs (2026-12-04)

## 1. Installés par Samuel (apt, Ubuntu 24.04 noble-updates)

| Paquet | Version (`dpkg-query`) | Rôle |
|---|---|---|
| clang-20 | 1:20.1.2-0ubuntu1~24.04.3 (« Ubuntu clang version 20.1.2 ») | comparaison Clang |
| libmpfr-dev | 4.2.1-1build1.1 | dépendance de construction de GCC |
| libmpc-dev | 1.3.1-1build1.1 | dépendance de construction de GCC |

L'état d'avant l'installation est dans `../compilers_probe.txt`.

## 2. GCC 15.2.0 et 16.2.0 depuis les sources GNU

**Choix des versions** (pages lues le 2026-12-04) :
- d'après gcc.gnu.org/releases.html, GCC 16.2 est sorti le 7 août 2026 et GCC 16.1 le 30 avril 2026 ;
- il n'existe pas de 16.3 sur gcc.gnu.org/pub/gcc/releases ni sur ftp.gnu.org/gnu/gcc ;
- **16.2.0 est donc la dernière 16.x publiée** ;
- il existe une 15.3.0 (12 juin 2026), mais **15.2.0 est la version que nomme la spécification v5.1**, c'est donc elle qu'on garde.

**Téléchargement et vérification** : script `tools/phase2_fetch_gcc.sh`, journal complet dans `gcc_downloads.txt`.

| Archive (ftp.gnu.org/gnu/gcc/gcc-X/) | Octets | SHA-256 (calculée) | SHA-512 |
|---|---|---|---|
| gcc-15.2.0.tar.xz | 101 056 276 | `438fd996826b0c82485a29da03a72d71d6e3541a83ec702df4271f6fe025d24e` | égale à `sha512.sum` de gcc.gnu.org |
| gcc-16.2.0.tar.xz | 107 200 820 | `e6738e29597f733270731aa90600f37ffdc045079dfc27ec7e8192cc81085c3e` | égale à `sha512.sum` de gcc.gnu.org |

**Signature GPG : bonne pour les deux archives.**
- Signataire : sous-clé RSA `7F74 F97C 1034 68EE 5D75 0B58 3AB0 0996 FC26 A641`, de « Richard Guenther ». La clé primaire est `1397 5A70 E63C 361C 73AE 69EF 6EEB 81F8 981C 74C7`. La clé a été récupérée sur keyserver.ubuntu.com, dans un trousseau dédié : `~/hqc_build/gnupg-gcc`.
- Cette empreinte est **exactement** l'une des 7 listées sur gcc.gnu.org/mirrors.html (« 2048R/FC26A641 2005-09-13 Richard Guenther »). Le script refuse un signataire hors de cette liste.
- Signatures datées du 2025-08-08 (15.2.0) et du 2026-08-07 (16.2.0), cohérentes avec les dates de sortie.
- **Limites** :
  - la clé n'est certifiée par aucune clé de confiance ; c'est l'avertissement gpg normal, déjà rencontré avec Valgrind en Phase 1 ;
  - la confiance repose sur la page mirrors.html, servie en HTTPS par gcc.gnu.org ;
  - ftp.gnu.org ne sert pas de `sha512.sum` : la somme vient de gcc.gnu.org.

**Construction** : script `tools/phase2_build_gcc.sh`, journaux `gcc-X.{build.txt,configure.log,make.log,install.log}`.
- Options : `configure --prefix=~/opt/gcc-X --enable-languages=c,c++ --disable-multilib --program-suffix=-15|-16 --with-pkgversion=hqc-bench-from-gnu-source`.
- Bootstrap en 3 étapes (le défaut amont) avec `make -j16` ; compilateur hôte : gcc-13 13.3.0.
- Rien n'est installé hors de `~/opt/` : le système n'est pas touché, et clang ne voit pas ces GCC, car il ne cherche que dans `/usr/lib/gcc`.

(Résultat de la construction : section 3.)

## 3. Résultat de la construction

| Version | Durée (construction et installation, `-j16`) | Fin (UTC) | Comparaison du bootstrap | `gcc -v` |
|---|---|---|---|---|
| 15.2.0 | 2 224 s (37 min) | 2026-12-04 23:27 | « Comparing stages 2 and 3 … Comparison successful. » | `gcc version 15.2.0 (hqc-bench-from-gnu-source)` |
| 16.2.0 | 2 719 s (45 min ; la matrice tournait en même temps) | 2026-12-05 00:13 | « Comparing stages 2 and 3 … Comparison successful. » | `gcc version 16.2.0 (hqc-bench-from-gnu-source)` |

Les deux sont installés dans `~/opt/gcc-15.2.0` et `~/opt/gcc-16.2.0` (pilotes `gcc-15`, `g++-15`, `gcc-16`, `g++-16`).

**Contrôles complémentaires** :
- **`-g` ne change pas le code machine** (`../g_check_*.txt`). Pour chacun des 6 compilateurs, la section `.text` est identique avec et sans `-g` sur les 12 objets de la v5.1 hqc-1, en ref (`-O3 -funroll-all-loops`) comme en avx (plus `-mavx -mavx2 -mpclmul`).
- **Clang ignore `-funroll-all-loops`** (`../clang_unroll_check.txt`) : il affiche « optimization flag '-funroll-all-loops' is not supported », et le code est identique à celui de `-O3`. Avec GCC, l'option change le code de 10 objets sur 12.

## 4. Auto-test (`tools/phase2_selftest.sh`, sorties dans `selftest/`)

Le programme est `tools/selftest/varlat_selftest.c` (Phase 1), compilé en `-O2 -g -std=c99` puis passé au Valgrind patché.

Résultats attendus :
- `div` : alerte « Variable-latency », code de sortie 1 ;
- `public` : rien, code de sortie 0 ;
- `branch` : alerte « Conditional jump », code de sortie 1.

On vérifie aussi qu'un vrai `div` est présent dans `do_div` (objdump).

| Compilateur | div | public | branch | `div` dans l'asm | Conforme |
|---|---|---|---|---|---|
| gcc-13 13.3.0 | exit 1, varlat | exit 0 | exit 1, branch | 1 | oui |
| gcc-14 14.2.0 | exit 1, varlat | exit 0 | exit 1, branch | 1 | oui |
| clang-18 18.1.3 | exit 1, varlat | exit 0 | exit 1, branch | 1 | oui |
| clang-20 20.1.2 | exit 1, varlat | exit 0 | exit 1, branch | 1 | oui |
| gcc-15.2.0 | exit 1, varlat | exit 0 | exit 1, branch | 1 | oui |
| gcc-16.2.0 | exit 1, varlat | exit 0 | exit 1, branch | 1 | oui |
