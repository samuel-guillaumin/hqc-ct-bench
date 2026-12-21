# Nouveauté du constat B (étape 1 de `prompt-phase3.md`) — 2026-12-21

**Conclusion franche : B n'est pas nouveau en tant que motif. Ce qui est nouveau, c'est qu'il subsiste dans la v5.1.1 alors que les mainteneurs le considèrent corrigé.**

- **Déjà connu** :
  - Dong & Guo (eprint 2026/693, relu : pp. 1, 11, 25-27, 44-46) exploitent la même boucle (clang-14/15, `-O3`/`-Os`/`-Oz`, commit `296425bd`) ;
  - #61 (liboqs, sur v5.1.0) la signale sous Clang 18.1.8 `-O1` ; le mainteneur a confirmé ce signalement et l'a rattaché à #71 ;
  - #11 liste « row selection and lane selection becomes branches (avx2) », case **cochée**.
- **Nouveau** :
  - le correctif v5.1.1 (`99a0cf80`, diff lu) ne met `CT_OPAQUE` que dans la boucle de groupe ;
  - la sélection de voie produit toujours un saut dans v5.1.1 sous clang 18.1.3 / 20.1.2 en `-O1`/`-Oz` (Valgrind + assembleur, `TRI-constat-B.md`) ;
  - la passe responsable est identifiée (« X86 cmov Conversion », `root-cause/README.md`) ;
  - un correctif de deux lignes est vérifié.
- **Lu** : description et commentaires (page web) de #61, #11, #71, #66 ; descriptions de #54 et #63 ; diffs de `99a0cf80` et `7c83fa37` ; tags et commits de `main`. Détail : `upstream_state_2026-12-21.md`.
- **Non lu (NON VÉRIFIÉ)** : #56 (404) ; merge requests et autres branches du dépôt (non parcourues) ; #41, #65.
