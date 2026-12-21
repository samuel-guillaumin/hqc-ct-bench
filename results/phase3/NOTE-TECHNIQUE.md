# Quand le compilateur défait le temps constant : audit reproductible de l'implémentation AVX2 d'HQC

*Note technique — Samuel Guillaumin — décembre 2026. Le constat B (section 5.2) a été signalé aux mainteneurs le 2026-12-21 : https://gitlab.com/pqc-hqc/hqc/-/work_items/76.*

## Résumé

Le code source d'une implémentation « en temps constant » peut être irréprochable et le binaire fuir quand même : le compilateur peut transformer une sélection à masque en saut conditionnel. Nous avons construit un banc reproductible qui le détecte sur HQC, le KEM à base de codes retenu par le NIST en 2025. Le banc combine 6 compilateurs (gcc 13 à 16, clang 18 et 20), 8 jeux d'options, l'implémentation de référence et l'implémentation AVX2, avec un harnais de type ctgrind sous Valgrind patché (mode TIMECOP).

Sur HQC v5.1.0, nous retrouvons **avec les options officielles de la spécification** (gcc 15.2.0, `-O3`) des sauts dépendant du secret dans le décodeur Reed-Muller (constat A), et un comportement indéfini qui rend la décapsulation fausse avec GCC en `-O2`/`-Os` (constat C). La v5.1.1 corrige les deux. En revanche, la sélection de voie du même décodeur produit encore un saut sous clang 18 et 20 en `-O1`/`-Oz` (constat B), alors que les mainteneurs considèrent ce point corrigé.

Nous identifions la passe responsable dans chaque cas :
- B : passe « X86 cmov Conversion » de LLVM ;
- A : `forwprop2` après déroulage complet chez GCC.

Pour B, nous proposons un correctif de deux lignes, validé par le banc, par les KAT officiels et par un test différentiel. Aucune mesure de temps n'a été faite : aucune exploitabilité n'est revendiquée.

## 1. Problème

Une implémentation est dite en temps constant quand son flot de contrôle et ses adresses mémoire ne dépendent pas des secrets. Pour cela, on remplace `if (c) x = a;` par une sélection à masque : `m = -(c); x ^= m & (x ^ a);`. Mais le compilateur voit que `m` ne vaut que 0 ou -1, et il est libre de réintroduire un branchement s'il le juge plus rapide. Les cas publiés concernent :
- la division (KyberSlash) ;
- la réécriture de masques en sauts dans HQC (Lai et al., eprint 2025/2162) ;
- l'attaque de bout en bout de Dong & Guo (eprint 2026/693) sur la boucle de sélection de voie du décodeur Reed-Muller AVX2 d'HQC, compilée par clang 14/15.

La question de ce travail : **sur le code officiel actuel, avec les compilateurs actuels et les options annoncées ou voisines, reste-t-il des sauts, accès indexés ou divisions qui dépendent du secret ?**

## 2. Méthode

### 2.1 Banc
- **Cibles** :
  - HQC v5.1.0 (`06567ccb`) et v5.1.1 (`0b97cb0c`), implémentations `ref` et `x86_64/avx256`, hqc-1/3/5 ;
  - témoins : HQC Round 4 (réf. et opt.), v5.0.0, PQClean, Kyber512 (deux commits, avant et après KyberSlash).
- **Compilateurs** : gcc 13.3.0, 14.2.0 (Ubuntu), 15.2.0 et 16.2.0 (compilés depuis les sources GNU, signatures vérifiées), clang 18.1.3 et 20.1.2. Options `-O0` à `-O3`, `-Os`, `-Oz` (clang), `spec` (`-O3 -funroll-all-loops -mavx -mavx2 -mpclmul`, spécification v5.1 §5) et `cmake`.
- **Une commande par résultat** : `tools/phase2_bench.sh`, `tools/phase3_bench.sh`. Sorties brutes Valgrind (XML), résumé par site, environnement (`lscpu`, `uname`, version exacte du compilateur, commande) archivés dans `results/`.

### 2.2 Harnais
`tools/harness/ct_kem_harness.c` exécute la génération de clés, l'encapsulation et la décapsulation, et ne marque comme secrètes que les entrées secrètes d'**une** phase par exécution. En génération de clés et en encapsulation, c'est l'aléa : le harnais fournit `randombytes()` et ne marque que le premier tirage, puisque le sel est public. En décapsulation, c'est la graine `dk`. Les valeurs publiques dérivées d'un secret (graine de la clé publique, clé publique recalculée) sont déclassifiées par interception à l'édition de liens (`-Wl,--wrap`), sans toucher au code tiers. Valgrind 3.22.0 avec le patch KyberSlash signale tout saut conditionnel, toute adresse et tout opérande d'instruction à latence variable qui dépend d'une valeur marquée.

### 2.3 Contrôles
- **Positif** : `VALGRIND_GET_VBITS` compte les octets marqués en sortie de chaque phase. Pour hqc-1 : 4417 octets sur 4433 du chiffré (tout sauf le sel, public), 32/32 du secret partagé, 32/32 de la clé. Le marquage se propage, donc une absence d'alerte a un sens (`results/phase3/table.txt`).
- **Négatif** : le mode `none` ne marque rien ; un site qu'il signale aussi n'est pas retenu. Dans toutes les configurations v5.1.1, il est vide.
- **Fonctionnel** : `shared_secrets_match`, KAT officiels comparés octet par octet, test différentiel du décodeur.
- **Témoins** : le tableau de la Phase 1 (fuites de Lai, KyberSlash) est retrouvé ; les écarts restants dépendent du tirage, ce qui a été démontré par des relances (`results/phase2/COMPTE-RENDU.md` §3).

### 2.4 Tri
Chaque alerte est rangée, après lecture de l'assembleur, dans une catégorie : faux positif d'outil, fuite présente dans le source, fuite induite par le compilateur, ou comportement voulu par la spécification (tirage par rejet de SampleSupport1, que nous ne comptons pas). Elle est classée « exploitable » seulement si une mesure le démontre ; aucune ne l'est ici.

## 3. Résultats sur HQC v5.1.0

Tableau complet : `results/phase2/tables/table.md`, image `table_v51.svg`. Les trois niveaux de sécurité donnent le même résultat, car le décodeur est commun.

- **Constat A** — `find_peaks`, sélection du groupe (`reed_muller.c:188`, bits 4 à 6 de l'octet décodé) : sauts conditionnels avec gcc 13, 14, 15.2.0 et 16.2.0 en `-O3`, **dont les options de la spécification et le compilateur qu'elle cite**, et avec clang-18 en `-O3`. Clang-20 produit des `cmov` (négatif).
- **Constat B** — sélection de voie (`reed_muller.c:232`) : `cmp`/`je` avec clang 18 et 20 en `-O1` et `-Oz`.
- **Constat C** — `uint16_t *ptr = (uint16_t *)&tmp` sur un `__m256i` viole l'aliasing strict. Avec GCC en `-O2`/`-Os`, la décapsulation donne toujours un mauvais secret (0 ou 1 réussite sur 20 en natif) ; `-fno-strict-aliasing` rétablit 20/20. Même défaut dans la Round 4 optimisée : il explique un échec resté inexpliqué en Phase 1.
- **Référence** (non revendiquée en temps constant) : la fuite de Lai dans `vect_write_support_to_vector` est toujours présente sous Clang ; `gf_carryless_mul` sous clang `-O1` ; les ternaires de `find_peaks` en `-O0` et avec gcc-14 `-Os`.
- **GCC 13 → 16** : aucun changement sur l'AVX2.

## 4. Causes racines jusqu'à la passe du compilateur

Détail et sorties brutes : `results/phase3/root-cause/`.

### 4.1 B : la passe « X86 cmov Conversion » de LLVM
Un reproducteur minimal (la boucle isolée, `tools/phase3/repro/lane_select.c`) se comporte comme le vrai fichier. Une bissection linéaire sur `-mllvm -opt-bisect-limit=N` montre que le saut apparaît exactement à la passe « X86 cmov Conversion », avec clang-18 et clang-20, en `-O1` et en `-Oz`. La chaîne observée :
1. à la fin de l'optimiseur générique, `mask & lanes[i]` est devenu `select i1 (i == m), lanes[i], 0` ;
2. la sélection d'instructions produit `cmove dx, WORD PTR [rdi+rcx*2]`, encore sans saut ;
3. la passe le reconvertit en `cmp`/`je`, avec un chargement de `lanes[i]` dans une seule branche.

*Figure 2 (`figures/fig2_bisect.svg`, produite par `tools/phase3_figures.py`) : nombre de sauts en fonction du nombre de passes exécutées ; la marche se situe sur la passe de conversion des cmov dans les quatre cas.*

Avec `-mllvm -x86-cmov-converter=false`, le saut disparaît du vrai `reed_muller.c`. En `-O2`/`-O3`, la boucle est vectorisée et il n'y a pas de `cmov` à convertir, d'où l'absence du constat avec les options officielles. L'heuristique interne de la passe n'a pas été lue dans le source de LLVM.

### 4.2 A : `forwprop2` après déroulage complet chez GCC
Le reproducteur minimal de A **ne reproduit pas** le saut (résultat négatif) : il faut le contexte de `find_peaks`. Sur le vrai fichier (gcc 15.2.0, options spec), désactiver `forwprop2` ou `cunrolli` supprime les trois sauts ; aucune des 20 autres passes testées n'a cet effet. Les dumps montrent que, une fois la boucle complètement déroulée (`i << 4` devient constant), `forwprop2` réécrit `message ^= mask & (message ^ (i << 4))` en `message = c ? (i << 4) : message`. Cette sélection est ensuite traduite en saut. La règle de simplification exacte n'a pas été identifiée.

### 4.3 Pourquoi `CT_OPAQUE` corrige
`CT_OPAQUE(x)` est `__asm__("" : "+r"(x))` : aucune instruction, mais le compilateur doit supposer que `x` a été modifié de façon inconnue. Il ne peut plus prouver que le masque vaut 0 ou -1. Sans cette preuve, InstCombine ne forme pas le `select` et `forwprop` ne forme pas le `?:` ; le `and` reste un `and`.

## 5. HQC v5.1.1

### 5.1 A et C corrigés
La v5.1.1 (16 décembre 2026) ajoute `CT_OPAQUE` au masque de groupe et remplace la lecture par pointeur par `_mm256_storeu_si256`. Le banc le confirme : 0 saut sur la sélection de groupe et sur la sélection de ligne, pour 5 compilateurs et 7 jeux d'options (`static_v5.1.1.txt`), et 0 alerte Valgrind sur ces lignes.

### 5.2 B subsiste (signalé : work item #76)
- **Positif** : la sélection de voie produit toujours un saut. Valgrind signale `reed_muller.c:235` en décapsulation avec clang-18 et clang-20, en `-O1` et `-Oz`, pour hqc-1/3/5 : 12 configurations sur 12. Les comptes valent exactement 16 × n1 (736, 896, 1440) : chaque tour de boucle de chaque bloc.
- *Figure 1 (`figures/fig1_b_matrix.svg`) : alertes par configuration, amont v5.1.1 et copie corrigée.*
- **Témoins** : positif sur v5.1.0 ; négatifs en `spec` (6/6) et en clang-20 `-O2`/`-O3`.
- **Information révélée** : le tour où le saut est pris donne `message % 16`, c'est-à-dire les 4 bits de poids faible de l'octet décodé de chaque bloc de `v − u·y`, où `y` est la clé secrète. C'est l'information exploitée par Dong & Guo (avec une autre forme de code machine).
- **Statut amont** : #61 (liboqs, Clang 18 `-O1`) avait signalé ce point sur v5.1.0. Les mainteneurs l'ont confirmé et rattaché à #71, fermé pour v5.1.1, et l'item est coché dans #11. Mais le commit de correction ne protège que la boucle de groupe.
- **Correctif** : le même motif que les mainteneurs, deux lignes (`lane_ct_opaque.patch`). Résultats :
  - 0 alerte (18/18) ;
  - 0 saut sur ces lignes pour 5 compilateurs × 7 options ;
  - KAT avx256 identiques octet par octet (36/36 builds, amont et copie) ;
  - sortie du décodeur identique sur 10⁵ mots aléatoires (18 configurations).
- **Coût** : de +2 à +12 octets de `.text` en `-O1`/`-Oz`, environ +200 octets en `spec`, car la boucle n'est plus vectorisée. Vitesse non mesurée.

## 6. Résultats négatifs
- Aucune alerte en génération de clés et en encapsulation pour l'AVX2, hors tirage par rejet voulu.
- Aucune division sur un secret dans la v5.1 ; aucune alerte dans la comparaison finale du KEM.
- Clang-20 avec les options de la spécification ne produit aucune fuite dans l'AVX2 v5.1.0.
- Le reproducteur minimal de A ne reproduit pas : le motif seul ne suffit pas, le contexte compte.
- Le proxy statique (compter les sauts sous la ligne source) n'a donné aucun faux positif sur B : Valgrind a confirmé chaque configuration signalée.

## 7. Limites
- **Pas de mesure de temps** (WSL2, bruité) : une alerte signifie « dépend du secret », pas « mesurable ». L'exploitabilité de A et B n'est pas évaluée ; la forme de B (boucle non déroulée) diffère de celle attaquée par Dong & Guo.
- **Analyse dynamique** : seuls les chemins exécutés sont couverts, avec un tirage par configuration (mais 16 × n1 occurrences par tirage pour B).
- **Valgrind** ne voit pas les fuites micro-architecturales sans saut ni accès indexé.
- **Une plateforme** (AMD Zen 3) ; les constats sur le code machine ne dépendent que du compilateur et des options.
- **Couverture de B** : mesurée en dynamique pour clang-18/20 × `-O1`/`-Oz`/`spec` (+ `-O2`/`-O3` témoins), le reste par le proxy statique.
- **KAT** : la décapsulation n'y est testée que sur des chiffrés valides (complété par le test différentiel).

## 8. Leçons
1. Un masque n'est pas une garantie : le compilateur peut prouver qu'il vaut 0 ou -1 et en faire une sélection, puis un saut. Il faut vérifier le **binaire**, pour chaque compilateur et chaque option qu'un intégrateur peut choisir.
2. Le risque ne se situe pas qu'aux options agressives : ici il apparaît en `-O1`/`-Oz` et disparaît en `-O2`/`-O3`. Une liste d'options « supportées » (#54) devrait être accompagnée d'un test CT en CI (#53).
3. Corriger un motif à un endroit ne corrige pas ses jumeaux : les boucles de groupe et de voie ont la même structure, une seule a reçu la barrière.
4. Une barrière d'optimisation comme `CT_OPAQUE` est efficace et peu coûteuse, mais elle reste dépendante des chaînes d'outils (Dong & Guo, §7) : elle doit être couplée à une vérification du binaire.

## Références (toutes ouvertes et lues pour ce travail, sauf mention)
- Dong, Guo, *Breaking Optimized HQC: The First Cache-Timing Full Decryption Oracle Key-Recovery Attack in Post-Quantum Cryptography*, eprint 2026/693 (lu : pp. 1, 11, 25-27, 44-46).
- Lai, Zhang, Zhang, Hermelink, Schwarz, Pham, Parampalli, *You Only Decapsulate Once*, eprint 2025/2162 (lu en Phase 0, `docs/etat-de-l-art.md` §1.2).
- KyberSlash, TCHES 2025 (PDF dans `docs/sources/`, §7.1 lu en Phase 0). DOI 10.46586/tches.v2025.i2.209-234, repris de `PROJET.md` et non revérifié dans cette phase. Patch Valgrind utilisé.
- HQC, https://gitlab.com/pqc-hqc/hqc : v5.1.0, v5.1.1, work items #11, #54, #61, #63, #66, #71 (lus le 2026-12-21).
