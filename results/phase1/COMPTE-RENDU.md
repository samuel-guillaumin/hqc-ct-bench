# Phase 1 : compte rendu (environnement et reproduction)

Date : 2026-12-04. Machine : Ryzen 7 5700X, WSL2 Ubuntu 24.04. Détails et sorties brutes :

| Étape | Document |
|---|---|
| 1, versions | `results/phase1/versions.md` |
| 2, outillage | `results/phase1/tooling/README.md` |
| 3, reproduction | `results/phase1/repro/README.md` et `table.md` |
| 4, lectures | `docs/lectures-phase1.md` |
| Journal | `docs/LOG.md` |

## 1. Ce qui est en place

- **Versions figées** :
  - HQC v5.1.0 = `06567ccb…`, v5.0.0 = `f46e5422…` ;
  - PQClean `2cc64716…` ;
  - Kyber `4ecce06` (vulnérable) et `272125f` (corrigé) ;
  - R4 avant et après le patch, tirées de l'archive officielle (SHA-256 `c7a15641…`).

  `161cd4fd` et `296425bd` restent NON VÉRIFIÉS : ils sont absents de l'historique public.
- **Outils** :
  - gcc-13 13.3.0, gcc-14 14.2.0, clang-18 18.1.3, cmake 3.28.3 ;
  - Valgrind 3.22.0 avec le patch KyberSlash 20240730, compilé dans `~/opt/` (signature GPG vérifiée, auto-test réussi) ;
  - NTL 11.5.1 et GMP 6.3.0 pour la référence R4.
- **Harnais réutilisable pour la Phase 2** :
  - `tools/harness/ct_kem_harness.c` : quatre modes, dont le témoin `none` ;
  - `tools/phase1_ct_run.sh` : compilation et passage sous Valgrind ;
  - `tools/vg_summarize.py` : résumé des rapports ;
  - `tools/phase1_table.py` : tableau à la manière de Lai, avec filtre témoin qui tient compte des contextes d'appel.
- **Pas installé** (prévu par `PROJET.md` pour la Phase 1, non demandé par le prompt de Phase 1) : Rust, dudect, Binsec. **Pas de gcc-15 ni de gcc-16.**

## 2. Critères de réussite

| Critère (prompt de Phase 1) | Résultat |
|---|---|
| 1. Division signalée sur R4 avant le patch (GCC-13, Clang-18, tous les `-O`) ; rien sur PQClean ni « Latest » avec GCC-13 | **Atteint.** Sur la référence C++/NTL, **la ligne R4 complète du Tableau 2 de Lai est reproduite à l'identique (40 cases sur 40)**. Même résultat sur la R4 optimisée, qui n'est pas la ligne de Lai |
| 2. Réécriture de clé signalée sur PQClean avec Clang-18 `-O1` à `-Os` ; rien avec GCC-13 | **Clang-18 : atteint, à l'identique** (et aussi les colonnes « erreur » et « multiplication »). **GCC-13 : pas atteint au sens strict.** L'outil signale des alertes de `-O1` à `-Os`. Après lecture du code machine (`base_mul`, `single_bit_mask`), je les classe en **faux positifs de l'outil** : le compteur de boucle est décalé par le secret, mais ni le nombre de tours ni les adresses n'en dépendent. Je ne sais pas expliquer pourquoi Lai n'a rien eu |
| 3. KyberSlash sur la référence Kyber | **Atteint.** `div` signalé sur `4ecce06` (gcc-13 `-Os`, clang-18 `-O0`), rien sur `272125f` |

Bilan : **le critère de `PROJET.md` (« mêmes détections que dans l'article, documentées pas à pas ») est atteint, avec une réserve écrite.** La réserve porte sur les alertes GCC-13 de PQClean, triées en faux positifs.

## 3. Écarts avec les articles et points non résolus

1. **PQClean avec GCC-13** : alertes classées faux positifs (§2), écart avec Lai non expliqué. Hypothèses NON VÉRIFIÉES : une autre version mineure de GCC, ou un tri manuel chez Lai.
2. **v5.0.0, colonne « clé »** : ✓ avec GCC et à `-O0`, contre ○ chez Lai. La cause probable est l'échantillonneur par rejet `SampleSupport1`, que la spécification prévoit (rejet et recherche de doublons). Lai désigne une autre fuite. Son tri n'est pas décrit : NON VÉRIFIÉ.
3. **R4 optimisée, `shared_secrets_match=0`** : non expliqué. Mon explication par le bogue de copie de `pk` est infirmée, puisque la référence contient le même code et réussit. C'est un problème fonctionnel, hors périmètre « temps ».
4. **Sites signalés à garder pour la Phase 2** :
   - `find_peaks` AVX2 de la R4 optimisée : `:247` (clang-18 `-O1` seulement ; c'est la construction de Dong & Guo, qu'ils voient en `-O3` avec clang-14 et 15) et `:202` (gcc-13 `-O3`).
   - Le correctif `ct_opaque.h` n'est **pas fusionné** dans la v5.1.
5. **Limites de méthode** :
   - une seule exécution par configuration ;
   - le rattachement aux colonnes de Lai est mon interprétation ;
   - les 60 configurations C n'ont pas été relancées après deux retouches du harnais, qui ne devraient rien changer ;
   - aucune mesure de temps : sur Zen 3, dudect ne verrait pas la division de 32 bits (Schröder, Fig. 5).

## 4. Ce que disent les lectures sur le trou 1'

- **Lai** : GCC-13 et Clang-18 seulement, quatre implémentations de **référence**, la v5.0 au plus récent.
- **CTGREP** : LLVM seulement, sans les divisions, et sans vérifier qu'un secret est en jeu.
- **Dong & Guo** : clang-14 et 15 seulement, une fonction AVX2, un commit antérieur à la v5.1, pas de GCC.

**Personne ne teste GCC 14/15/16 sur la v5.1 publiée avec les options officielles, ref et AVX2, en vérifiant qu'un secret est en jeu.** Le trou 1' tient. Le risque reste le même : contribution incrémentale, et résultats négatifs probables, qui ont la même valeur.

## 5. Décisions à prendre par Samuel pour la Phase 2

Je ne lance rien sans ton accord. Les points à trancher :

1. **Confirmer le trou 1'** comme sujet de la Phase 2. **Ma recommandation : oui.**
2. **Cibles** :
   - v5.1 ref et v5.1 AVX2 (hqc-1 au minimum, hqc-3 et hqc-5 si le temps le permet) ;
   - en témoins de non-régression : R4 référence, R4 optimisée, PQClean et v5.0.0, puisque leurs résultats sont déjà connus.

   Je recommande d'inclure l'AVX2, car c'est là que se trouve la fuite de Dong & Guo.
3. **Compilateurs** : gcc-14 est déjà installé. **gcc-15 et gcc-16 sont absents des sources apt configurées** (vérifié : `results/phase1/apt_newer_compilers.txt`). Les solutions possibles :
   - le PPA `ubuntu-toolchain-r/test`, ce qui ajoute une source apt tierce ;
   - une compilation depuis les sources GNU signées ;
   - un conteneur ou une distribution qui les fournit.

   La spécification nomme gcc 15.2.0 : il faut cette version exacte. **À toi de choisir.** Je préférerais les sources GNU signées pour pouvoir épingler la version exacte, mais c'est plus long.
4. **Clang en comparaison** : clang-18 seulement, ou aussi des versions plus récentes. **clang-19 (19.1.1) et clang-20 (20.1.2) sont disponibles directement dans apt Ubuntu** (noble-updates), sans source tierce.
5. **Outils en plus de CT-grind** : Binsec ou dudect maintenant, ou plus tard ? Je recommande de **reporter** : d'abord un banc CT-grind en une seule commande, qui est le critère de la Phase 2.
6. **Règle de tri des alertes du rejet** (`SampleSupport1`) : je propose de les marquer « voulues par la spécification » dans une catégorie à part, et de ne pas les compter comme des fuites induites par le compilateur.
