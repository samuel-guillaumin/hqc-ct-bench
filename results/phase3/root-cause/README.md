# Causes racines jusqu'à la passe du compilateur (Phase 3, 2026-12-21)

Reproducteurs : `tools/phase3/repro/lane_select.c` (B), `tools/phase3/repro/group_select.c` (A) ; scripts `tools/phase3_repro_min.sh`, `tools/phase3_bisect_clang.sh`, `tools/phase3_cmov_evidence.sh`, `tools/phase3_gcc_dumps.sh`. Sorties brutes dans ce dossier.

## B — sélection de voie, clang 18.1.3 / 20.1.2, `-O1` et `-Oz`

**Reproducteur minimal** (`repro_min.txt`) : même comportement que le vrai `reed_muller.c`. 2 sauts conditionnels (le test de boucle + 1 saut sur le secret) avec clang-18/20 en `-O1`/`-Oz` ; 1 saut avec `-DOPAQUE` ; 0 en `-O2`/`-O3`/spec (boucle vectorisée). GCC 13-16 : jamais de saut supplémentaire.

**Passe responsable : « X86 cmov Conversion »** (back-end x86 de LLVM). Bissection linéaire avec `-mllvm -opt-bisect-limit=N` (`bisect_clang-{18,20}_{O1,Oz}.txt`) : le nombre de sauts passe de 1 à 2 exactement à cette passe, dans les 4 cas (passe n° 107/108 en `-O1`, 123/124 en `-Oz`).

Chaîne observée (`cmov_conversion_evidence.txt`) :
1. **Fin de l'optimiseur générique (IR LLVM)** : `mask & lanes[i]` est devenu `%12 = select i1 %9, i16 %11, i16 0`, avec `%9 = icmp eq i64 %i, %m` (`m = message & 15`). Le masque a disparu ; il n'y a pas encore de saut (InstCombine reconnaît `(-(x)>>31) & y` avec `x` booléen comme un `select`).
2. **Juste avant « X86 cmov Conversion »** : `cmove dx, WORD PTR [rdi+rcx*2]`. Sélection sans saut, avec un opérande en mémoire.
3. **Après** : `cmp rsi,rcx ; je` → `movzx edx, WORD PTR [rdi+rcx*2]` dans une seule branche, sinon `xor edx,edx`. Le `cmov` a été reconverti en branchement.
4. **Contre-épreuve** : avec `-mllvm -x86-cmov-converter=false`, le reproducteur n'a plus que le saut de boucle, et le vrai `reed_muller.c` v5.1.1 passe de 1 à **0** saut sur la ligne de voie, en `-O1` comme en `-Oz`, pour clang-18 et clang-20.

**Lien avec la littérature** : `docs/etat-de-l-art.md` (Phase 0) relevait déjà `-mllvm --x86-cmov-converter=false` parmi les options de mitigation, ainsi que `--x86-cmov-converter-force-all` parmi les options qui produisent le plus de violations du temps constant. La source est Geimer et al., cités par un sous-agent : NON VÉRIFIÉ par moi. Notre constat est cohérent avec cela : cette passe est une source connue de sauts induits.

**Pourquoi la passe fait ce choix** : son heuristique de rentabilité (boucle interne, `cmov` avec chargement) n'a **pas** été lue dans le code source de LLVM : NON VÉRIFIÉ. Le constat ci-dessus est empirique : nom de la passe donné par le compilateur, bissection et désactivation.

**Pourquoi `CT_OPAQUE` corrige** : l'`asm` vide rend le masque opaque pour l'optimiseur. InstCombine ne peut plus prouver qu'il vaut 0 ou -1, donc il ne forme pas de `select`. Il n'y a alors pas de `cmov` à reconvertir : on garde `and`, qui est sans saut.

**Pourquoi rien en `-O2`/`-O3`** : la boucle est vectorisée (`vpcmpeqq`/`vpblendvb`), donc il n'existe pas de `cmov` scalaire.

**Contournement côté intégrateur** (constat, pas une recommandation officielle) : `-mllvm -x86-cmov-converter=false` supprime ce saut, mais il touche tout le code compilé. Le correctif source reste préférable.

## A — sélection de groupe, GCC (v5.1.0 ; corrigé dans v5.1.1)

**Reproducteur minimal : ÉCHEC (résultat négatif).** `group_select.c` isolé ne produit aucun saut avec GCC 13-16 en `-O3`/spec, ni avec clang-18 en `-O3`, alors que le vrai fichier en produit 3. Le saut dépend donc du contexte (déroulage complet de la boucle dans `find_peaks`, constantes propagées depuis le code voisin). Le travail a été fait sur le vrai fichier.

**Passes responsables (gcc 15.2.0, options spec, `gcc15_dumps.txt`)** :
- `-fdisable-tree-forwprop2` → **0** saut ; `-fdisable-tree-cunrolli` → **0** saut ; toutes les autres passes testées (phiopt1-4, ifcombine, ifcvt, forwprop1/3/4, vrp1/2, dom2/3, threadfull1/2, cunroll, rtl-ce1/3) → 3 ; `rtl-ce2` désactivée → 4.
- Dumps : juste avant `forwprop2`, la mise à jour est `message = message ^ (mask & (message ^ (i<<4)))`. Après `forwprop2`, elle est devenue **`message = c ? (i<<4) : message`** (4 `COND_EXPR`, par exemple `_2300 = _1073 ? 64 : _2358`, où `_1073` vient du `ptestz`). Le déroulage complet (`cunrolli`) est la condition préalable : il rend `i<<4` constant.
- Ces sélections ternaires sont traduites en sauts à la génération du code machine. Les passes d'if-conversion RTL (`ce1`-`ce3`) ne les ramènent pas toutes en `cmov`. Je n'ai pas identifié la règle `match.pd` exacte : NON VÉRIFIÉ.
- **clang-18 `-O3` pour A** : non analysé (A est corrigé dans v5.1.1).

## Non fait
- `compute_z_poly` (clang-20, v5.0.0 réf.) : non analysé (fonction absente de v5.1, implémentation non revendiquée).
- Comparaison clang-18 / clang-20 pour A (`cmov` chez clang-20) : non faite.
