# Phase 1, étape 4 : lectures intégrales qui conditionnent le banc

Date : 2026-12-04. Texte extrait avec `pdftotext -layout` (`tools/phase1_text.sh`) depuis les PDF de `docs/sources/` (SHA-256 dans `SHA256SUMS.txt`). Les figures des passages lus avaient déjà été vues en image en Phase 0 (voir `LOG.md`) ; ici, lecture du texte complet des sections demandées.

## 1. CTGREP (eprint 2026/2653), §3 et §4 (p. 3-6)

**Ce que l'outil fait**
- Il instrumente **LLVM uniquement** : une passe enregistrée au point `PipelineStartEP`, plus un patch de 988 lignes dans l'arrière-plan, compatible avec LLVM 14 et suivants.
- Il essaie de nombreuses configurations du compilateur (tests par paires des options `-O`, `-f…` et `-mllvm …`) et compare le code avant et après optimisation, avec deux critères :
  - **contrôle** : un branchement conditionnel présent dans le code machine final et absent du LLVM IR non optimisé ;
  - **données** : un accès mémoire dont l'adresse est fixée par un `cmov`, apparu après optimisation.
- Il compare ensuite l'entrée et la sortie de chaque passe pour désigner **la passe coupable** (§4.4).

**Ce qu'il ne couvre pas, explicitement**
- **Les divisions sont exclues** (§4.2) : elles existent déjà dans le source, donc ne sont pas « induites par le compilateur ». Un critère pour les instructions à latence variable est seulement esquissé, pas réalisé.
- **GCC n'est pas couvert.** Le seul travail cité qui touche GCC est celui de Geimer & Maurice [25], une analyse manuelle des chaînes LLVM et GCC qui propose de désactiver des passes par options (§3.3.2).
- **La présence d'un secret n'est pas vérifiée.** Il faut une confirmation séparée (§4.3.5), avec BINSEC, CT-grind, DATA ou Microwalk, ou par lecture du source. L'outil ne produit que des violations « potentielles ».
- Les faux positifs sont filtrés quand le branchement existe déjà dans le source (`if`, `for`, `switch`, …).
- Validation (§4.5) : il retrouve les 19 violations induites par LLVM et déjà publiées, sans faux positif.

**Conséquence pour le trou 1'.** CTGREP ne dit rien de GCC ni de la division, et ne vérifie pas la présence d'un secret. Un banc CT-grind (vérification du secret) avec GCC 14/15/16 reste **complémentaire, pas redondant**. Son attribution à une passe est un apport que notre banc n'aura pas pour GCC. Il faudrait bisecter les options à la main (`-fno-…`) : à décider en Phase 2.

## 2. Lai et al. (eprint 2025/2162), annexe (p. 18)

L'annexe ne contient que deux choses : les algorithmes simplifiés de « Latest » (Alg. 7-9) et le Tableau 2 (« CT-grind Results »). **Il n'y a pas de détail de montage** : ni version mineure du compilateur, ni options exactes, ni version de NTL. Ces points restent NON VÉRIFIÉS.

- **Alg. 7-9** (« Latest » = implémentation du 22 août 2025) :
  - Keygen tire **`y` avant `x`** ;
  - Decaps ne re-tire **que `y`** ;
  - Encaps tire `r2`, `e`, `r1` ;
  - `x` et `y` passent par `SampleFixedWeight$` (avec rejet).

  **Notre v5.0.0 suit exactement cet ordre** (`src/ref/hqc.c:47-48` et `:113-115`, `parsing.c:22`). Elle correspond donc bien au « Latest » de Lai.
- **Tableau 2** : les valeurs du texte extrait concordent avec la transcription faite en image en Phase 0 (`etat-de-l-art.md`).

**Explication proposée de notre écart v5.0.0 (colonne « clé »)**
- Nos alertes viennent de `vect_generate_random_support1` : la boucle de rejet et la recherche de doublons.
- La spécification v5.1 (p. 18, `SampleSupport1`, d'après la numérotation imprimée) prévoit elle-même ce rejet (`candidate ≥ rejection_threshold_n` → `continue`) et une recherche de doublons qui s'arrête dès le premier trouvé (`break`).
- C'est donc un comportement **voulu par la spécification**. La colonne de Lai, « Key Re-sampling (This Work) », désigne sa propre fuite (le poids de Hamming à l'écriture du vecteur creux), pas ce rejet.
- Hypothèse : Lai n'a pas compté les alertes du rejet dans cette colonne. Cela expliquerait ○ avec GCC et à `-O0` avec Clang. **NON VÉRIFIÉ** : l'article ne décrit pas son tri.
- La spécification affirme seulement que l'implémentation optimisée est à temps constant sur la plateforme et avec les options de référence (paragraphe « Constant time » de la partie performances ; page non relevée). Elle ne dit pas explicitement pourquoi la fuite du rejet serait acceptable. **À ne pas présenter comme un fait.**

## 3. Dong & Guo (eprint 2026/693), §2-3 et §4.2-4.4 (§4.1 relu au passage)

**§2 : rappels sans résultat nouveau**
- HQC et paramètres (Tableau 1) ; décodage concaténé RM/RS (Fig. 1).
- L'oracle FD de [9] : chiffrés choisis avec `(r1, r2) = (0, 1)` ou `(1, 0)` pour isoler `x` ou `y`, un motif d'erreur répété par bloc, des gabarits hors ligne, puis ISD.
- Flush+Reload.

**§3 : modèle de menace**
- Attaquant non privilégié, sur la même machine physique, qui partage le dernier niveau de cache (LLC). L'attaque traverse les cœurs **sans SMT**.
- HQC est une **bibliothèque partagée**, ce qui fournit l'adresse de `find_peaks`. Attaque à chiffrés choisis.

**§4.1, le site vulnérable**
- `find_peaks` du **décodeur RM AVX2** (`reed_muller.c`, avx256, lignes 229-235) :

  ```c
  message_mask = -(i == message % 16) >> 31;
  result |= message_mask & ptr[i];
  ```

- Clang-14 et clang-15 avec `-mavx2` et `-O3`, `-Os` ou `-Oz` transforment cette sélection en une chaîne `cmp rdi, i` / `je`/`jne` sur les 4 bits de poids faible de l'octet décodé.
- Cible : commit `296425bd`, branche *next-release*, compilé avec clang-14 14.0.0-4ubuntu1. L'article dit seulement « vérifié sur plusieurs versions suivantes », sans liste. **GCC n'est pas étudié.**

**§4.2** : la ligne de cache 0xb600 contient les blocs « vrais » pour `rdi ∈ {3, 4, 5, 6}`. L'ensemble H des valeurs qui la touchent est `{x : x mod 16 ∈ {3, 4, 5, 6}}`, `|H| = 64`. L'oracle donne donc 1 bit par bloc, au lieu de l'octet entier dans [9]. Les motifs d'erreur sont choisis pour qu'environ 50 % des sorties tombent dans H.

**§4.3** : sur un i7-9750H (Ubuntu 22.04), seuil succès/défaut de cache à 110 cycles. Un bloc RM se décode en 483 cycles en moyenne : c'est trop court pour un relevé par bloc dans une seule trace.

**§4.4** : deux constructions.
- Méthode 1 : un bloc visé par chiffré, soit `2 × n1 × τ` chiffrés.
- Méthode 2 : trois blocs visés par chiffré (classes modulo 13, marqueur de synchronisation, les 7 premiers blocs sont sacrifiés).

**Rapprochement avec nos résultats de l'étape 3**
- Dans la R4 optimisée, la même construction se trouve à `reed_muller.c:247` (`result |= message_mask & ptr[i]`). Notre série l'a signalée **avec clang-18 `-O1` seulement**, pas à `-O2`, `-O3` ni `-Os`, contrairement à ce que Dong & Guo décrivent pour clang-14 et 15.
- Avec gcc-13 `-O3`, une autre ligne de `find_peaks` (`:202`) est signalée.

Ce sont deux sites différents, et le comportement dépend de la version de Clang. **C'est exactement le genre de point qu'un banc GCC 14/15/16 et Clang sur la v5.1 doit couvrir.** Rappel de l'étape 1 : le correctif `ct_opaque.h` de `find_peaks` AVX2 est sur une branche postérieure à la v5.1, **non fusionnée**.

## 4. Ce qui est déjà testé par d'autres, et le trou 1'

| Travail | Compilateurs | Implémentations HQC | Outil | Couvre GCC 14/15/16 ? | Couvre la v5.1 ? |
|---|---|---|---|---|---|
| Lai et al. | GCC-13, Clang-18 | 4 **références** (R3, R4, PQClean, 22 août 2025) | CT-grind | non | non |
| CTGREP | LLVM seulement | (bibliothèques générales ; HQC absent de leur Tableau 3 des corrections, d'après la lecture en image de Phase 0) | IR différentiel + confirmation séparée | non (pas de GCC) | NON VÉRIFIÉ, peu probable |
| Dong & Guo | clang-14, clang-15 | **optimisée AVX2**, commit `296425bd` | désassemblage + Flush+Reload | non | non explicitement |

**Conclusion : le trou 1' est confirmé.** Aucun des trois travaux ne combine :
- GCC 14, 15 ou 16 ;
- la v5.1 publiée, avec les options officielles de la spécification (gcc 15.2.0, `-O3 -std=c99 -funroll-all-loops`, avec et sans AVX2) ;
- une vérification du secret.

Lai ne teste pas l'optimisée AVX2. Dong & Guo ne testent ni GCC ni CT-grind. CTGREP ne fait ni GCC ni division. Le risque déjà noté demeure : contribution **incrémentale**, et des résultats négatifs probables.

Rien ici ne justifie d'abandonner le trou. La décision reste à Samuel, à l'étape 5.
