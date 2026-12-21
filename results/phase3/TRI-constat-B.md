# Phase 3 — Tri du constat B sur HQC v5.1.1 (2026-12-21)

> **NON ENVOYÉ, NON PUBLIÉ.** Détection + correctif proposé dans une copie de travail. Aucune mesure de temps, aucune exploitation.

## 1. Cible, environnement, reproducteurs

- **Code** : HQC v5.1.1, `0b97cb0c70eed06fe1763eeb9b9ef301574b9e8f` (2026-12-16), `src/x86_64/avx256/reed_muller.c`, fonction `find_peaks` (`static`, intégrée dans `reed_muller_decode`). `reed_muller.c` sha256 `8d6e6768…e2c7`.
- **Compilateurs** : Ubuntu clang 18.1.3 (1ubuntu1), Ubuntu clang 20.1.2 (0ubuntu1~24.04.3) ; pour le proxy statique aussi gcc 13.3.0, 15.2.0, 16.2.0.
- **Machine** : AMD Ryzen 7 5700X, WSL2 (`results/phase3/env.txt` : `uname -a`, `lscpu`).
- **Outil dynamique** : Valgrind 3.22.0 + patch KyberSlash 20240730 (mode TIMECOP), harnais `tools/harness/ct_kem_harness.c`, bloc `TARGET_HQC_V51` (API inchangée entre v5.1.0 et v5.1.1 : `results/phase3/api_diff_v510_v511.txt`).
- **Commandes** :
  ```
  bash tools/phase3_api_diff.sh > results/phase3/api_diff_v510_v511.txt
  bash tools/phase3_ct_run.sh hqcv5.1.1-avx-hqc1 clang-20 O1      # une configuration (contrôle positif)
  bash tools/phase3_bench.sh witness|negative|v511|lane            # matrices -> results/phase3/bench/, bench_runs.log
  bash tools/phase3_table.sh > results/phase3/table.txt
  bash tools/phase3_recheck_lane.sh ~/hqc_build/src/hqc-v5.1.1 v511 > results/phase3/static_v5.1.1.txt
  bash tools/phase3_recheck_lane.sh ~/hqc_build/work/hqc-v5.1.1-lane-opaque v511lane > results/phase3/static_v511lane.txt
  bash tools/phase3_kat.sh > results/phase3/kat_and_diff.txt
  bash tools/phase3_archive_asm.sh                                 # results/phase3/asm/
  ```
- Copie corrigée : `~/hqc_build/work/hqc-v5.1.1-lane-opaque/` = v5.1.1 + `results/phase3/lane_ct_opaque.patch` (seul `reed_muller.c` diffère, vérifié par `diff -rq`).

## 2. Résultats

### 2.1 Contrôle positif (hqc-1, clang-20, O1)
`taint_reached` : sk = 32 (keygen), ct = 4417/4433 et ss_enc = 32 (encaps ; les 16 octets non marqués = le sel, public), ss_dec = 32 (decaps) ; `shared_secrets_match=1` dans les 4 modes. Conforme à l'attendu : le marquage atteint les sorties, une absence d'alerte a donc un sens.

### 2.2 Tableau (Valgrind, mode `decaps`, alerte B = `branch` à la ligne de voie)

| config | B v5.1.1 (l. 235) | B copie corrigée | ss_match (v5.1.1 / copie) | KAT (v5.1.1 / copie) |
|---|---|---|---|---|
| hqc-1 clang-18 O1 | **oui, 736** | 0 | 1 / 1 | identique / identique |
| hqc-1 clang-18 Oz | **oui, 736** | 0 | 1 / 1 | identique / identique |
| hqc-1 clang-18 spec | 0 | 0 | 1 / 1 | identique / identique |
| hqc-1 clang-20 O1 | **oui, 736** | 0 | 1 / 1 | identique / identique |
| hqc-1 clang-20 Oz | **oui, 736** | 0 | 1 / 1 | identique / identique |
| hqc-1 clang-20 spec | 0 | 0 | 1 / 1 | identique / identique |
| hqc-3 clang-18 O1 | **oui, 896** | 0 | 1 / 1 | identique / identique |
| hqc-3 clang-18 Oz | **oui, 896** | 0 | 1 / 1 | identique / identique |
| hqc-3 clang-18 spec | 0 | 0 | 1 / 1 | identique / identique |
| hqc-3 clang-20 O1 | **oui, 896** | 0 | 1 / 1 | identique / identique |
| hqc-3 clang-20 Oz | **oui, 896** | 0 | 1 / 1 | identique / identique |
| hqc-3 clang-20 spec | 0 | 0 | 1 / 1 | identique / identique |
| hqc-5 clang-18 O1 | **oui, 1440** | 0 | 1 / 1 | identique / identique |
| hqc-5 clang-18 Oz | **oui, 1440** | 0 | 1 / 1 | identique / identique |
| hqc-5 clang-18 spec | 0 | 0 | 1 / 1 | identique / identique |
| hqc-5 clang-20 O1 | **oui, 1440** | 0 | 1 / 1 | identique / identique |
| hqc-5 clang-20 Oz | **oui, 1440** | 0 | 1 / 1 | identique / identique |
| hqc-5 clang-20 spec | 0 | 0 | 1 / 1 | identique / identique |

- **Témoins** : positif v5.1.0 hqc-1 clang-20 Oz → alerte à `reed_muller.c:232` (736), comme en Phase 2 ; négatifs v5.1.1 hqc-1 clang-20 O2 et O3 → 0.
- **Compte** : 736 = 16 × 46, 896 = 16 × 56, 1440 = 16 × 90 = 16 tours de boucle × n1 blocs Reed-Muller (n1 = 46/56/90 pour hqc-1/3/5). Chaque comparaison de chaque bloc est signalée.
- **Sélection de groupe (l. 188-190) et de ligne (l. 226-228)** : 0 alerte Valgrind et 0 saut statique partout (amont et copie).
- **Autres alertes `decaps`**, identiques en amont et dans la copie : `vect_generate_random_support1` (+ `keccak_inc_squeeze` selon le tirage) = rejet de SampleSupport1, voulu par la spécification, déjà classé en Phase 2 (pas compté). Run `none` : 0 alerte partout.
- **39 lancements Valgrind**, tous `rc=0` (`bench_runs.log`). Tableau brut : `results/phase3/table.txt`.

### 2.3 Proxy statique (5 compilateurs × 7 jeux d'options, hqc-1)
`static_v5.1.1.txt` reproduit la mesure du 21/12 (`results/phase2/recheck_v5.1.1_2026-12-21.txt`) : 1 saut sur la voie avec clang-18/20 en `-O1` et `-Oz`, 0 ailleurs. `static_v511lane.txt` : **0 saut** sur groupe, ligne et voie pour les 33 combinaisons.

### 2.4 Fonctionnel
- **KAT** (`kat_and_diff.txt` §1) : `main_kat.c` (générateur NIST du dépôt) recompilé contre l'amont et contre la copie, hqc-1/3/5 × clang-18/20 × O1/Oz/spec = 36 builds ; les 36 `.rsp` sont **identiques octet par octet** aux KAT officiels `kats/x86_64/avx256/hqc-P/PQCkemKAT_32.rsp`, `rc=0`.
  - *Portée* : le `.rsp` contient pk, sk, ct et ss d'encapsulation, que le correctif ne touche pas. La décapsulation n'est vérifiée que par le `memcmp(ss, ss1)` interne de `main_kat.c` (100 vecteurs). C'est un vrai test de la décapsulation sur chiffrés valides, pas sur chiffrés invalides.
  - *Écart d'outillage* : `libssl-dev` absent de WSL ; `tools/harness/openssl_shim/` déclare les 6 prototypes OpenSSL 3 utilisés par `lib/nist-rng/rng.c`, liés à `libcrypto.so.3` (3.0.13). Auto-validé : l'amont régénère les KAT officiels à l'identique. Premier essai sans en-têtes archivé (`kat_and_diff_run1_no_openssl_headers.txt`).
- **Test différentiel du décodeur** (`kat_and_diff.txt` §2, `tools/harness/rm_decode_diff.c`) : 100 000 mots aléatoires (4,6 M à 9 M blocs) → empreinte des messages décodés **identique** entre amont et copie, dans les 18 configurations. Il couvre aussi des mots très bruités (cas de rejet), que les KAT ne couvrent pas.

### 2.5 Coût (taille de `.text` de `reed_muller.o`, octets, hqc-1 ; pas de benchmark de vitesse sous WSL2)

| compilateur | O1 | Oz | Os | O2 | O3 | spec |
|---|---|---|---|---|---|---|
| clang-18 | 1518 → 1530 | 1021 → 1023 | 1449 → 1331 | 3554 → 3823 | 3238 → 3446 | 3234 → 3465 |
| clang-20 | 1518 → 1530 | 1021 → 1023 | 1407 → 1285 | 3705 → 3936 | 3128 → 3295 | 3092 → 3291 |
| gcc-15 | 1613 → 1608 | — | 966 → 969 | 1746 → 1615 | 7951 → 8180 | 8126 → 8353 |

Dans les configurations visées (O1/Oz), le surcoût est de +2 à +12 octets. Avec les options officielles, `.text` augmente d'environ 200 à 230 octets (+6 à 7 %) : la barrière empêche clang de vectoriser la boucle de voie, qu'il compilait en `vpcmpeqq`/`vpblendvb` sans saut. **Effet sur la vitesse non mesuré.** C'est un coût sur la configuration officielle pour corriger une configuration non officielle : un argument que les mainteneurs pèseront.

## 3. Cause racine (`results/phase3/asm/`)

Source (v5.1.1, l. 233-237) :
```c
for (uint32_t i = 0; i < 16; i++) {
    int32_t message_mask = (-(int32_t)(i == message % 16)) >> (sizeof(int32_t) * 8 - 1);
    result |= message_mask & lanes[i];
}
message |= (0x8000 & ~result) >> 8;
```
L'intention : `message_mask` vaut 0 ou -1 ; on garde `lanes[message % 16]` sans jamais sauter.

clang-20 `-O1` (`lane_235_v511_clang-20-O1.txt`, syntaxe Intel) :
```
5ab: and  r10d,0xf            ; r10 = message % 16   (secret)
5d5: cmp  r10,r11             ; l.234 : i == message % 16 ?
5d8: je   5c0                 ; l.235 : SAUT DÉPENDANT DU SECRET
5da: xor  ebx,ebx             ;   faux : ebx = 0
5dc: jmp  5c6
5c0: movzx ebx,WORD PTR [rsp+r11*2+0x20]   ;   vrai : charge lanes[i] (une seule branche)
5c6: or   ecx,ebx
5c8: inc r11 ; cmp r11,0x10 ; je 260       ; l.233 : test de boucle, PUBLIC (i va de 0 à 15)
```
Le compilateur a vu que `message_mask` ne peut valoir que 0 ou -1 : il a remplacé `mask & lanes[i]` par « si égal, charger `lanes[i]`, sinon 0 ». clang-18 `-Oz` fait la même chose avec `jne` (`lane_235_v511_clang-18-Oz.txt`). Le saut de la ligne 233 est le test de fin de boucle : il est public (c'est le faux positif possible du proxy statique). Valgrind ne le signale d'ailleurs pas ; il signale la ligne 235.

- **Secret en jeu** : en décapsulation, `find_peaks` décode chaque bloc Reed-Muller de `v − u·y`, où `y` dérive de la clé secrète (`dk_kem` = graine, seule marquée secrète en mode `decaps`). `message % 16` est l'indice de voie du pic, c'est-à-dire les **4 bits de poids faible** de l'octet décodé. Le motif de sauts (le tour où le `je` est pris) révèle cet indice, pour chacun des n1 blocs.
- **Correctif** (copie, `lane_ct_opaque.patch`) : même motif que les mainteneurs à la l. 188-189 (`CT_VOLATILE` + `CT_OPAQUE`). Après le correctif, clang-20 `-O1` produit (`lane_236_fix_clang-20-O1.txt`) :
  ```
  5b2: cmp r10,r11 ; sete bl ; neg ebx           ; masque calculé sans saut
  5ba: and bx,WORD PTR [rsp+r11*2+0x20]          ; lanes[i] toujours chargé
  5c0: or ecx,ebx ; inc r11 ; cmp r11,0x10 ; jne  ; seul saut : le test de boucle
  ```
  `CT_OPAQUE(x)` est un `asm` vide avec la contrainte `"+r"` : il n'émet rien, mais le compilateur doit supposer que `x` a été modifié de façon inconnue. Il ne sait donc plus que le masque vaut 0 ou -1, et la réécriture en saut devient impossible.
- **Avec les options officielles** (`lane_235_v511_clang-20-spec_negative.txt`) : clang vectorise la boucle (`vpcmpeqq` + `vpblendvb`), sans saut. C'est pour cela que B n'apparaît pas en `spec`.

## 4. Classement

**Fuite réelle induite par le compilateur, hors périmètre déclaré, déjà signalée dans #61 (fermé) mais toujours présente dans la v5.1.1** (clang-18 et clang-20 en `-O1` et `-Oz`, sur hqc-1/3/5). Pas un faux positif d'outil : Valgrind confirme le saut sur une valeur dérivée de la clé, et l'assembleur montre le `cmp`/`je` sur `message % 16`. **Exploitabilité non démontrée** : aucune mesure de temps n'a été faite. Hors périmètre parce que le README v5.1.1 ne considère que les fuites reproductibles avec leurs instructions de compilation (lu le 21/12, LOG).

**Lien avec Dong & Guo, eprint 2026/693** (relu ce jour dans `docs/sources/2026-693.pdf`, sha256 vérifiée ; pp. 1, 11, 25-27, 44-46) :
- même ligne de code (leur l. 232-233, commit `296425bd`), même construction (`cmp rdi, i` + `je`/`jne`), même information (4 bits de poids faible), avec clang-14/15 en `-O3`/`-Os`/`-Oz` ; ils en tirent une récupération de clé de bout en bout (Flush+Reload, attaquant non privilégié sur la même machine, hqc-1) ;
- leur §7 indique que clang-16 à 18 éliminent ce chemin précis (en gardant des dépendances sur les bits 4-6), sans détailler par option. Nous observons le chemin avec clang-18 et clang-20 en `-O1` et `-Oz` sur un code différent (v5.1.1 : `lanes[]` via `_mm256_storeu_si256`). Il s'agit de configurations différentes, pas d'une contradiction démontrée ;
- chez nous la forme est une boucle non déroulée (un `je` par tour) et non leur chaîne déroulée : **rien ne dit que leur attaque s'applique telle quelle** ;
- leur §7 rapporte que des barrières de compilation ont supprimé le motif dans leurs tests, tout en les jugeant fragiles face à l'évolution des chaînes d'outils. Notre correctif est de ce type et hérite de cette réserve.

**Ce qui est nouveau par rapport aux tickets** (révisé après lecture de #61, #63, #71 et des diffs de v5.1.1 : `upstream_state_2026-12-21.md`) :
- **Pas nouveau** : le saut de sélection de voie sous **Clang 18.1.8 `-O1`** est signalé dans **#61** (liboqs, sur v5.1.0, hqc-1/3/5). Clang 14 `-O1` y produit un `cmovne`.
- **Nouveau** : #61 est **fermé (jalon v5.1.1)**, mais le correctif v5.1.1 (`99a0cf80`) ne met `CT_OPAQUE` que dans la boucle de groupe, et le saut de voie **subsiste dans la v5.1.1** (mesuré ici, Valgrind + assembleur). Il est étendu à clang-20 et à `-Oz`. Le correctif de deux lignes est vérifié (KAT, différentiel).
- Le classement devient : **fuite réelle induite par le compilateur, signalée dans un ticket fermé et incomplètement corrigée ; hors options officielles** (#54 en discussion) ; exploitabilité non démontrée.
- Pages web de #61, #11, #71 et #66 lues ensuite directement : le mainteneur a **confirmé** #61 et l'a rattaché à #71 (fermé) ; l'item correspondant de #11 est **coché**. Le point est donc accepté et considéré comme réglé, ce qui rend le reliquat v5.1.1 plus pertinent encore. #56 reste inaccessible (404).

## 5. Limites
- Pas de mesure de temps (WSL2) ; exploitabilité non évaluée.
- Couverture dynamique = un tirage par configuration (mais 16 × n1 alertes par tirage, et la branche dépend de chaque bloc).
- Seuls clang-18/20 en O1/Oz/spec sont mesurés en dynamique ; les autres combinaisons ne sont couvertes que par le proxy statique (hqc-1) ou par les témoins O2/O3.
- Constat C (aliasing) non remesuré en exécution sur v5.1.1 (hors mission).
- KAT : décapsulation vérifiée sur chiffrés valides uniquement (complétée par le test différentiel du décodeur).
