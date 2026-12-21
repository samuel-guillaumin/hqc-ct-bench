# État amont HQC lu le 2026-12-21 (lecture seule, API REST publique GitLab, sans authentification)

Lecture faite via l'agent de récupération web de la session ; **paraphrase**, pas de copie. URLs : `https://gitlab.com/api/v4/projects/pqc-hqc%2Fhqc/…` (`repository/tags`, `repository/commits?ref_name=main`, `issues/{11,54,56,61,63,71}`, `issues?search=lane`, `issues?search=Oz`, `repository/commits/{7c83fa37,99a0cf80}` + `/diff`).

## Version
- Dernier tag : **v5.1.1** = `0b97cb0c70eed06fe1763eeb9b9ef301574b9e8f`, qui est aussi le dernier commit de `main`. Rien de plus récent.

## Tickets
- **#11** « Tracking: Constant Time Issues » : ouvert, jalon v5.2.0, mis à jour le 16/12. La liste des problèmes connus contient « find_peaks row and lane selection becoming branches (AVX2) », rattaché à #71 et #61. On ne sait pas si cette case est cochée (6 cases sur 9 le sont).
- **#54** « Discuss which compilation flags to officially support » : ouvert, jalon v5.2.0, description vide, 0 commentaire.
- **#61** « CT issues detected in the liboqs integration » (auteur basil.hess), **fermé le 09/12, jalon v5.1.1**, label security. Résultats de tests CT de liboqs (commit b7c0cd3, CMake Debug, Valgrind 3.18.1) sur **HQC v5.1.0**.
  - **Sélection de voie Reed-Muller AVX2** (`result |= message_mask & lanes[i]`, chemin liboqs `…/pqc-hqc_hqc_avx256_common/reed_muller.c` L221-235), x86-64 AVX2, **Clang 18.1.8 `-O1 -gdwarf-4`** : `and $0xf` / `cmp` / `je`, sur HQC-1/3/5. Clang 14.0.0 `-O1` produit `cmovne` (pas de saut).
  - Autres points : `gf_carryless_mul` portable sous Clang 14 `-Os` ; échantillonneur de support de référence (AArch64).
  - **Aucun correctif proposé dans la description.** Il y a 1 commentaire, non lisible sans connexion (401).
- **#63** (ternaires de find_peaks, version portable) : fermé, jalon v5.1.1, description vide.
- **#71** « Compiler induced constant time issue in RM find_peaks » : fermé le 15/12, jalon v5.1.1. Deux points : aliasing strict (avx2), et « row selection and lane selection » qui deviennent des sauts (avx2).
- **#56** : 404 (ticket confidentiel ou supprimé). **Contenu inconnu.**
- Commentaires de tous les tickets : **401, non lus**.
- Recherche « Oz » : aucun ticket. Recherche « lane » : #71, #61, #49, #22, #11.

## Commits v5.1.1 sur reed_muller.c (diffs lus)
- `99a0cf80` « Fix compiler induced constant-time issue in reed_muller.c » : crée `src/common/ct_opaque.h` et, dans `src/x86_64/avx256/reed_muller.c`, ajoute `CT_VOLATILE` + `CT_OPAQUE` **uniquement dans la boucle de groupe** (`for (i = 7; i >= 0; i--)`, l. 185-192). **La boucle `lanes[i]` / `i == message % 16` n'est pas modifiée.**
- `7c83fa37` « Fix constant time issue in reed_muller.c » : ne touche que `src/ref/reed_muller.c` (version portable).

## Complément : pages web lues directement (2026-12-21, navigateur intégré, sans connexion, lecture seule)
- **#61** (gitlab.com/pqc-hqc/hqc/-/work_items/61) : description conforme à ce qui précède (Intel Xeon Gold 6338, Ubuntu 22.04.5, Clang 18.1.8, `-O1 -gdwarf-4`, `and $0xf` / `cmp` / `je`, les trois jeux de paramètres). **Commentaire du mainteneur (L. Bidoux)** : problèmes confirmés par leur propre chaîne d'outils, répartis dans #41, #71 (fermé) et #65 (fermé) ; suivi dans #11 et #66, jalons 5.1.1/5.2.0. Pas de « wontfix », pas de « hors périmètre ».
- **#11** : l'item « Compiler-induced - find_peaks row selection and lane selection becomes branches (avx2) - #71, #61 » est **coché** (état lu dans les cases du DOM). Cases non cochées : #54 (options), #53 (CI), #41/#61 (échantillonneur). La description dit que les résultats viennent d'une analyse assistée par IA, et en partie de signalements indépendants.
- **#71** : fermé, jalon v5.1.1, deux points (aliasing ; sélection de ligne et de voie), aucun commentaire visible.
- **#66** « Tracking: Design Updates » : tie-breaking RM (#62) et échantillonneur alternatif (#41), sans rapport avec la sélection de voie.

## Conséquence pour le constat B
Le saut de sélection de voie sous Clang 18 `-O1` était **signalé dans #61** (v5.1.0), ticket **fermé** avec le jalon v5.1.1. Il est **toujours présent dans la v5.1.1** : mesuré avec clang 18.1.3 et 20.1.2 en `-O1`/`-Oz`, Valgrind et assembleur (`TRI-constat-B.md`).

Réserves :
- versions différentes (18.1.8 chez liboqs, 18.1.3 ici) ;
- code liboqs dérivé de v5.1.0, et non de l'amont v5.1.1 ;
- ~~commentaire de #61 et état de la case de #11 inconnus~~ → levé par le complément ci-dessus : les mainteneurs ont **confirmé** le point et le considèrent **réglé** (#71 fermé, case de #11 cochée). Le reliquat v5.1.1 est donc un **correctif incomplet d'un problème accepté**, et non un défaut jugé hors périmètre.
