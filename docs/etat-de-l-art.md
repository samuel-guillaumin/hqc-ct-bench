# État de l'art — audit « temps constant » des implémentations d'HQC

*Phase 0. Rédigé le 2026-12-04, **révisé le même jour après lecture des PDF** (copiés dans `docs/sources/`, empreintes SHA-256 dans `docs/sources/SHA256SUMS.txt`). Les sources viennent de `PROJET.md` §2, plus quelques-unes trouvées pendant la lecture (marquées « hors §2 »).*

## 0. Comment lire ce document (honnêteté sur la lecture)

Niveaux de lecture :

- **[L1]** texte intégral lu.
- **[L2]** lu en partie : les passages lus sont listés ; le reste est « NON VÉRIFIÉ ».
- **[L3]** résumé et métadonnées seulement.
- **[L4]** non lu.

Qui a lu quoi :

- **Lu directement par moi dans le texte extrait du PDF** (extraction `pypdf`, sans OCR, tableaux et figures souvent illisibles) : Schröder 2024, Lai et al. (2025/2162), Dong & Guo (2026/693), CT-KAT (2026/1418), CTGREP (2026/2653), spécification HQC v5.1, DOCC, KyberSlash (§7.1), mémoire d'Utrecht, et par recherches ciblées (mots-clés, puis lecture des passages trouvés) les quatre articles de puissance/EM (2025/1270, 2026/1462, 2026/1491, 2026/1906). Pour chacun, la fiche dit ce qui a été lu.
- **Lu par un sous-agent de lecture web, rapport de seconde main non relu par moi** : Quarkslab, `hqcr`, Breaking Bad, Fun with flags, 2509.04010, inventaire des dépôts. La mention « (via sous-agent) » les signale.
- **Tableaux et figures** : le texte extrait les lit mal. **Après remarque de Samuel, j'ai rendu en image les pages qui comptent** (PyMuPDF, 90-150 dpi) **et je les ai lues**. Vues en image : Lai p. 7, 8, 12, 17, 18 ; CTGREP p. 4, 9-13, 16, 17 ; Dong & Guo p. 6, 12, 18, 19, 24 ; 2026/1491 p. 7, 9, 11, 16, 19, 21 ; 2026/1906 p. 17, 18 ; 2026/1462 p. 4, 10 ; 2025/1270 p. 6, 20, 28. **Pas vues en image** (légendes et texte extrait seulement) : Dong & Guo p. 7, 14, 35, 41-44 (Fig. 1, 3, 4, B.1 à I.1) ; 2026/1491 p. 8, 10, 17 ; 2026/1906 p. 7-15 (Fig. 1 à 10) ; 2026/1462 p. 7, 9, 14, 15, 18 ; 2025/1270 p. 7, 11, 15, 19, 22, 23, 26, 29, 35 ; toutes les figures de Schröder (**son PDF n'est pas dans `docs/sources/`**, je n'ai que le texte extrait) ; KyberSlash (30 p.), spécification v5.1 (72 p.), mémoire d'Utrecht, DOCC, CT-KAT. Ces dernières pages sont surtout des courbes de traces ou des tableaux de paramètres ; chaque fiche dit ce qui manque. Pour Schröder §5, le texte était lisible et je ne l'avais pas lu : c'était une erreur de ma part, corrigée (voir §1.1).
- **Rien n'est reproduit** : aucune affirmation ci-dessous n'est vérifiée par une expérience. Ce sont des affirmations d'articles.

Correction par rapport à la première version de ce document : j'avais écrit qu'« aucune plateforme générale lue ne cite HQC ». **C'est faux pour CTGREP** (voir §2.6), maintenant lu en texte.

## 1. HQC : attaques et audits

### 1.1 Schröder, Gast, Guo — « Divide and Surrender » (USENIX Security 2024) [L1 sur le texte ; figures non vues en image]

Lu : résumé, §1 à §7 en entier (texte extrait, remarque : le texte de la §5 n'avait pas été lu dans la première version de cette fiche). **Mise à jour : PDF téléchargé sur accord de Samuel** (`https://www.usenix.org/system/files/usenixsecurity24-schroder.pdf`, 672 137 octets, 19 p., copié dans `docs/sources/usenixsecurity24-schroder.pdf`, SHA-256 ajouté à `SHA256SUMS.txt`). **Fig. 3-6 vues en image (p. 10)** : la Fig. 5 montre bien trois séries : Intel 8th Gen plat (≈ 25 cycles), Zen2/Zen+ croissant avec le nombre de bits du dividende (≈ 14 à 21), **Zen3 plat (≈ 8)**. Mesures sur Zen3 (Ryzen 9 5900X), Zen2 (Ryzen 9 3900X), Zen+ (Ryzen 7 3700U), Intel i7-8550U ; **restriction de la légende : numérateurs jusqu'à 32 bits seulement ; avec des numérateurs jusqu'à 64 bits, une variation existe sur toutes les architectures testées**. Mon affirmation « Zen3 plat » est donc confirmée, mais **pour 32 bits** et pour un 5900X, pas pour ton 5700X (même génération Zen3, non mesuré). **Fig. 9 à 12 (p. 12-14) vues en image (nouveau).** Les chiffres ci-dessous sont ceux des auteurs (légendes, tableau 3, texte) ; les lectures de courbes sont mes lectures visuelles et sont approximatives.

- **Fig. 9 : précision de l'oracle SMT selon le nombre de traces** (médiane de la précision de classification en fonction du nombre de traces servant à calculer le temps médian de division ; zone ombrée = percentiles 5-95). *Auteurs* : plus de 90 % de précision avec 100 traces (§4.2.3). *Ma lecture* : courbe croissante à rendements décroissants, large dispersion en dessous de ≈ 20 traces. *Conditions* : le seuil est calibré avec des chiffrés dont on sait si le décodage réussit (erreur choisie grande ou petite) ; **ni la légende ni le texte voisin ne nomment le CPU de cette figure : NON VÉRIFIÉ** (la §5.2 nomme un Ryzen 7 3700X pour l'attaque réelle).
- **Fig. 10 : distributions de temps SMT, chiffrés « rapides » contre « aléatoires »** (histogrammes ; les rapides sont ceux dont les numérateurs donnent une durée de division inférieure de 55 cycles à la médiane). *Ma lecture* : deux modes séparés, les rapides vers 12 450-12 500 cycles, les aléatoires vers 12 520-12 550, avec un recouvrement partiel. *Limites* : mesure par contention SMT sur un cœur partagé ; l'écart de 55 cycles est obtenu en **cherchant par force brute un sel** (le sel entre dans la dérivation de θ, §4.2.3) ; on suppose donc un attaquant qui choisit le sel, c'est-à-dire le chiffrement de l'attaque.
- **Fig. 11 : écart mesuré contre écart calculé** (temps de division moyen mesuré par le canal en fonction de l'estimation par le modèle de coût Zen2 : 8 + ⌊(⌊log₂(q+1)⌋ + 1)/2⌋ cycles, `q` quotient). *Ma lecture* : relation quasi linéaire de pente proche de 1 (0 → ≈ 60 cycles). *Auteurs* : le temps de division calculé d'un chiffré corrèle fortement avec le temps observé par DIV-SMT. *Limite* : le modèle vient du guide d'optimisation AMD, **pour Zen2**.
- **Fig. 12 et Tableau 3 : appels d'oracle pour HQC-128 en simulation** (1 000 attaques simulées par niveau de précision ; moustaches 5-95 %). *Auteurs, Tableau 3 (médianes)* : oracle parfait 1 094, « idéal » 1 142, 0,995 : 2 246, 0,95 : 4 922, 0,9 : 6 951, 0,515 : 5 728 728, avec 76,6 % à 78 % de réussite (réussite = n + 5 zéros retrouvés sans faux zéro) ; SCA-LDPC : 9 000, 10 000, 18 000, 35 250, 59 500, non disponible à 0,515. Le nouvel algorithme « Zero Tester » ne demande que 11 % à 13 % des appels de SCA-LDPC. Oracle « idéal » : parfait, avec un taux d'échec de décodage de 0,0058 simulé (pertinent pour la ronde 3, plus appliquée à la ronde 4 patchée). *Ma lecture* : les boîtes sont décalées d'environ 10³ à 10⁴ appels de « parfait » à 0,9 et vers 5·10⁶ à 0,515 ; longue traîne d'échecs.
- **Limites et hypothèses du modèle de menace (auteurs)** : attaquant sur le même cœur physique (SMT) avec cache et contention d'unités ; choix du sel ; CPU à latence de division variable (Zen2/Zen+, ou numérateurs 64 bits ailleurs, Fig. 5) ; compilateur gcc v13.1.1 ; HQC-128 (192 en partie). Le patch (Barrett à la main, ou multiplication-décalage comme BIKE) est décrit en §6.1.
- **Ce que je ne peux pas vérifier** : la configuration matérielle des Fig. 9 et 10 ; la façon exacte dont la précision de la Fig. 9 est calculée au-delà du texte ; le code de l'artefact (`hqc-attack/divide-and-surrender`, non ouvert).
- **Conséquences pour le trou 1' (mon interprétation)** : (a) **elles ne remettent pas en question le trou** ; (b) elles **confirment** qu'une division sur secret est une fuite **exploitable seulement avec SMT** et un CPU adéquat : le triage de la Phase 1 doit donc ranger ce type d'alerte en « exploitable sous conditions » et non « remote » ; (c) elles fournissent **le critère de non-régression le plus précis** : le motif `% (PARAM_N - i)` sur des nombres issus de la graine, compilé en `div`, avec gcc 13.1.1 ; (d) elles **ne disent rien de GCC 14/15/16** ni de la v5.1 : le vide du trou 1' est intact ; (e) l'originalité n'est pas touchée, puisque cette attaque est antérieure au patch du 2024-02-23. Pas d'annexe dans le PDF de 19 pages.

- **Mesure de temps brute insuffisante** (§4, §4.2) : sur la décapsulation entière, **même 100 000 mesures de temps ne donnent aucun avantage significatif** ; les divisions représentent moins de 2 % du temps de décapsulation. L'attaque repose sur la contention SMT (DIV-SMT), pas sur un chronométrage ordinaire. Sur le seul tirage de vecteur, un classifieur atteint jusqu'à 80 % de précision. **Cela compte pour le triage** : une fuite « `div` sur secret » détectée par Valgrind n'est pas exploitable par chronométrage à distance simple ; elle l'est avec un attaquant sur le même cœur (SMT).
- **Attaque réelle (§5.2)** : AMD Ryzen 7 3700X (Zen2), 1 000 attaques, 75,3 % de réussite (≥ n + 5 zéros retrouvés), médiane de 465 409 traces DIV-SMT dont 204 180 de calibration, 2 577 appels d'oracle, 111 s ; précision de l'oracle 98,8 %. En simulation : 1 142 appels (idéal) contre 9 000 à 10 000 pour SCA-LDPC (Tableau 3).
- **Modèle de coût Zen2** (§4.2.4) : 8 + ⌊(⌊log₂(q+1)⌋ + 1)/2⌋ cycles par division, dérivé du manuel d'optimisation AMD.

- **Ce qu'elle établit** : le tirage à poids fixe de l'implémentation optimisée « constant-time » du round 4 réduit des nombres issus de la graine θ avec `% (PARAM_N - i)`. gcc 13.1.1 le compile en instructions `div`, à latence dépendante du numérateur ; θ dérive du message, donc c'est un secret. Trouvé par analyse manuelle du désassemblage. Le compilateur ne passe pas à Barrett, même avec `-funroll-all-loops`.
- **Méthode** : canal DIV-SMT (contention entre threads frères d'un cœur) → oracle de vérification de texte clair ; méthode « Zero Tester » : 1 142 appels d'oracle idéalisé pour HQC-128 (contre 866 143 pour Guo et al.). Sur Zen2 : 1 000 attaques, trois quarts réussies, 111 s en médiane.
- **Sur ton CPU** (Fig. 5 vue en image : confirmé pour 32 bits sur Ryzen 9 5900X, pas mesuré sur 5700X) : Fig. 5 : les divisions 32 bits par 17669 ont un débit indépendant du numérateur sur Zen3 (Ryzen 7 5700X) ; variable sur Zen+/Zen2. DIV-SMT ne se reproduirait donc pas sur ta machine. Valgrind et Binsec n'en dépendent pas.
- **Contre-mesures** : Barrett écrit à la main (choix des concepteurs et de PQClean, patch du 2024-02-23), ou multiplication-décalage comme BIKE (recommandée) ; les auteurs demandent aussi une précision dans la spécification.
- **Divulgation** : concepteurs en février 2023, PQClean en mars 2023.
- **Ouvert** : HQC-192 (≈ 15 % des clés) ; attaquant sur le même cœur physique ; un seul compilateur testé (gcc 13.1.1). Artefact cité : `github.com/hqc-attack/divide-and-surrender` (non ouvert).

### 1.2 Lai, Zhang, Zhang, Hermelink, Schwarz, Pham, Parampalli — eprint 2025/2162 « You Only Decapsulate Once » [L2]

Preprint reçu le 2025-11-28. Lu : résumé, §1, §3, §4.1, début de §4.2, fin de §4.3, §6.1, début de §6.2, fin de §7, §8, §9. **Non lu : §2.2-2.3, le détail du §4.3, §5 (puissance), §6.2-6.3 (BIKE, McEliece), début du §7 ; le Tableau 2 (p. 18) et l'algorithme de la dernière version (p. 17) sont lus en image.** Le titre n'est pas celui du brief, mais le contenu correspond.

- **Cible** : l'implémentation **PQClean** d'HQC (basée sur le round 4 + patch contre Schröder), dont le **code source est constant-time**. Compilateurs supposés : GCC-13 ou Clang-18, `-O0` à `-Os`. Machine : AMD EPYC 9124, VM AMD SEV-SNP.
- **Fuite 1 (« Sparse Vector Hamming Weight »)** : dans `vect_set_random_fixed_weight` (réécriture de la clé `y` par graine à chaque décapsulation), **Clang-18 `-O1` transforme le masquage en branchement conditionnel** qui dépend de la valeur écrite (listing 2 de l'article). Le poids de Hamming de chaque mot de 64 bits de la clé fuit ; la clé est creuse, donc la plupart des mots sont nuls. Résultat : **GCC-13 ne génère pas de binaire vulnérable à aucun niveau ; Clang-18 en génère à tous les niveaux sauf `-O0`**, exploitable en pratique pour `-O1` et `-Os` ; avec `-O2`/`-O3` la vectorisation rend le motif peu exploitable. 100 attaques réussies sur 100 (10 clés), sur compteurs de performance (branches retirées) d'un invité SEV.
- **Fuite 2 (« Vector Multiplication »)** : dans la base de la multiplication de Karatsuba ; GCC-13 : aucun branchement dépendant de la clé ; **Clang-18 : exploitable en `-O1`, `-O2`, `-O3`**. Environ 94 % des bits de la clé directement retrouvés.
- **Nouvelle version d'HQC (22 août 2025)** : la fuite de multiplication est corrigée, **mais la fuite de réécriture de clé subsiste** : le même `vect_set_random_fixed_weight` écrit `y` ; sans `x`, la récupération passe par ISD (coût ≈ 2⁴⁰ à 2⁵¹ selon le niveau, d'après l'article).
- **Atelier de détection (§8)** : CT-grind (Valgrind), une ligne pour marquer le secret, test avec `-O0` puis plusieurs compilateurs et `-O1/-O2/-O3/-Os`. Appliqué à **trois implémentations de référence d'HQC et à PQClean** ; l'article affirme que tous les vecteurs de fuite connus (Schröder et les autres) sont détectés en moins de cinq secondes. **Sur la dernière référence** (v5.0, 22 août 2025), CT-grind trouve en plus des fuites induites par le compilateur dans `find_peaks` (Clang-18 / GCC-13 `-O0`), `gf_carryless_mul` (Clang-18 `-O1`) et `compute_error_values` (Clang-18 `-O2/-O3/-Os`). Correctif testé : `volatile`.
- **Tableau 2, lu en image (CT-grind, ✓ = fuite signalée, ○ = rien signalé ; GCC-13 et Clang-18 ; `-O0 -O1 -O2 -O3 -Os`)** :

  | Version | Compilateur | Réécriture de clé | Division (DaS) | Réécriture du vecteur d'erreur | Multiplication |
  |---|---|---|---|---|---|
  | NIST R3 | GCC / Clang | ✓ partout | GCC : `-Os` seulement ; Clang : `-O0` seulement | ✓ partout | ✓ partout |
  | NIST R4 (officielle avant le patch DaS) | GCC | ○ partout | ✓ partout | ○ partout | ✓ partout |
  | NIST R4 | Clang | `-O1` à `-Os` | ✓ partout | `-O1` à `-Os` | ✓ partout |
  | PQClean | GCC | ○ partout | ○ partout | ○ partout | ○ partout |
  | PQClean | Clang | `-O1` à `-Os` | ○ partout | `-O1` à `-Os` | `-O1`, `-O2`, `-O3` |
  | « Latest » (22 août 2025) | GCC | ○ partout | ○ partout | ○ partout | ○ partout |
  | « Latest » | Clang | `-O1` à `-Os` | ○ partout | `-O1` à `-Os` | `-O1` seulement |

  Lecture : **avec GCC-13, la dernière version et PQClean ne sont signalées nulle part dans ces quatre colonnes** ; tout vient de Clang-18. La fuite de division de Schröder est bien retrouvée par CT-grind dans la version R4 d'avant le patch, pour les deux compilateurs : **cela donne un test de non-régression concret pour la Phase 1** (retrouver ✓ sur R4, ○ sur le code patché). Attention : ce tableau ne contient pas les fuites `find_peaks`, `gf_carryless_mul`, `compute_error_values` citées dans le texte (§8), et la ligne « Latest » est la version du 22 août 2025, pas la v5.1.
- **Pages lues en image (p. 7, 8, 12)** :
  - **Modèle de menace privilégié** : fuite 1 observée par **single-stepping d'une VM SEV-SNP (FARFETCH'D)** avec trois compteurs de performance (instructions retirées, branches retirées, branches prises). Motif de 277 exécutions de la boucle interne ; le motif « mot nul » apparaît dans 77,98 % des cas (Fig. 1). 100 attaques sur 10 clés (taux 100 %). Sans SEV-SNP ni accès privilégié, l'attaque ne se transpose pas telle quelle : c'est un point que Dong & Guo reprennent (voir §1.3).
  - **Extension par puissance** (p. 8, Fig. 2-3) : carte ChipWhisperer-Lite-ARM avec STM32F303RCT7 à 7,37 MHz ; le `mask64` tout à 1 contre tout à 0 se distingue dans l'histogramme de 10 000 mesures (faible recouvrement). Le compilateur du côté puissance n'est pas relu.
  - **Fuite 2, motifs de Karatsuba** (p. 12, Fig. 4) : 16 motifs de branchement (un par valeur du bloc de 4 bits), 277 cas sur 9 857 exécutions de la base laissent fuiter les bits [63:4] de chaque mot de `y` ; le gabarit est appris en simulant la décapsulation ; 100 attaques sur 10 clés, sans erreur. Avec Clang-18, `-O1`/`-O2`/`-O3` exploitables, GCC-13 jamais.
  - **Limite pour notre projet** : ces fuites sont des **branchements dépendant du secret** ; Valgrind (CT-grind) les signale sans avoir besoin de SEV-SNP. L'exploitabilité réelle, elle, dépend de l'accès à ce canal.
- **Divulgation** : signalé à PQClean le 9 juin 2025 ; l'équipe HQC publie une nouvelle version le 22 août 2025 ; papier envoyé aux équipes le 13 novembre 2025.
- **Conséquence pour notre projet** : **c'est déjà le banc A+C que je proposais** (CT-grind × GCC-13/Clang-18 × `-O0…-Os` sur PQClean et la référence). Il est **occupé** pour ces deux compilateurs et ces cibles. Les liens GitHub de leur code ne sont pas lisibles dans mon extraction (NON VÉRIFIÉ).
- **Ouvert** : versions de compilateur autres que GCC-13 et Clang-18 ; options hors `-O` ; v5.1 (Nov. 2026) ; implémentation AVX2 (pas explicitement traitée dans les passages lus).

### 1.3 Dong & Guo — eprint 2026/693 « Breaking Optimized HQC » (CRYPTO 2026) [L2, annexes lues]

Reçu le 2026-04-08, révisé le 2026-07-30. Lu : résumé, §1 (contributions, divulgation), début du §4 (analyse binaire), **§5.2-5.3 (résultats), §6 (début et résultats), §7 (discussion), §8, annexes B à J (texte)** ; images : p. 6 (Tableau 1), 12 (Listing 2, Fig. 2), 18 (Fig. 5), 19 (Fig. 6), 24 (Fig. 7). **Non lu : §2, §3, le détail du §4.2-4.4, §6 (algorithme), Annexe A en détail ; Fig. 1, 3, 4, B.1, D.1, E.1, G.1, H.1-H.4, I.1 : légendes seulement.**

**Ajouts après lecture des figures et des annexes :**

- **Lecture du désassemblage (Listing 2, Fig. 2, Annexe J)** : pour `rdi` = `m̂ mod 16` (reed_muller.c, lignes 232-233 du code AVX2), le binaire fait, pour chaque `i` de 1 à 15, `cmp rdi, i` puis `je`/`jne`. Chaque `i` a **un bloc « comparaison vraie » et un bloc « comparaison fausse »** à des adresses distinctes (blocs dans des lignes de cache différentes). Un `Flush+Reload` sur l'une de ces lignes dit si `m̂ mod 16` est dans un sous-ensemble donné : c'est un oracle d'un bit par bloc. Cela confirme que **c'est un branchement sur une valeur dérivée du secret**, donc détectable par un test de type ctgrind (aucun test de ce genre n'a été exécuté ici).
- **Configurations** : MacBookPro16,1 (Intel i7-9750H), Ubuntu 22.04, clang-14 14.0.0-4ubuntu1, `-O3 -mavx2`, **LLC partagé, canal inter-cœurs** (le seuil « hit » est un temps de rechargement < 110 cycles) ; reproduit sur i7-10700K, Ubuntu 20.04, clang-14 14.0.6, décalage 0xbcc4 (Annexe H). Les décalages changent selon la version de clang-14/15, la structure reste (note de bas de page). Le test où attaquant et victime sont frères SMT (L1 partagé) est explicitement hors du modèle de menace (Annexe I).
- **Deux méthodes** (§5.1-5.3) : M1 : R₁ = 50 répétitions par chiffré, seuil de 80 % de R₁ (40 sur 50), 2·n₁·τ·R₁ traces, soit 23 000 traces et ≈ 4 s pour τ = 5 patrons ; M2 : R₂ = 11, 8 580 traces, ≈ 3 s, **une résolution d'environ 1 bloc sur 13**. Les valeurs aberrantes viennent du désalignement des traces (le temps de décodage RM varie), pas du modèle de fuite.
- **Résultats mesurés (Fig. 7, 30 clés par configuration)** : M1 : 60,0 % / 90,0 % / 96,7 % / 96,7 % pour 18 400 / 23 000 / 27 600 / 32 200 traces ; M2 : 70,0 % / 80,0 % / 86,7 % / 83,3 % pour 5 720 / 7 150 / 8 580 / 10 010 traces. Les échecs viennent des clés « difficiles » (bruit réel, DVFS non figé, pas d'isolation des cœurs).
- **Soft-ISD avec oracle sans bruit (simulation)** : 276 appels → 55 % (11/20), 368 → 75 % (15/20), 460 → 100 % (20/20), plafond de 30 min de post-traitement ; ils présentent 276 comme nouvelle base, contre ≈ 460 pour l'état de l'art antérieur qu'ils citent.
- **Limites de l'article lues dans l'Annexe/§7** : un seul compilateur actif (clang-14/15) ; clang-16 à 18 : le chemin des bits 0-3 disparaît, des dépendances analogues sur les bits 4-6 restent, **non exploitées**, donc **non vérifiées** par eux ; rien n'est dit de GCC ni de la v5.1.
- **Ce que cela change pour le trou 1'** : le critère « branchement sur secret dans `reed_muller.c`, AVX2, Clang » est directement testable en Phase 1 sans les canaux de l'article. Il vaut surtout comme **cas de test** pour Clang. Pour **GCC 14/15/16**, l'article ne dit rien : c'est le vide que le trou 1' vise.

- **Cible et configuration exactes** : l'implémentation **officielle AVX2** (`-mavx2`), **branche `next-release`, commit `296425bd`** de `gitlab.com/pqc-hqc/hqc`. Le décodeur Reed-Muller choisit le pic de corrélation avec des masques ; **clang-14 (14.0.0-4ubuntu1) et clang-15, avec `-O3`, `-Os` ou `-Oz`**, les réécrivent en une chaîne `cmp`/`je` qui dépend des 4 bits bas du message décodé (`m̂ mod 16`). La fuite subsiste dans les binaires strippés.
- **Versions de compilateur** : l'article affirme que clang-16 à clang-18 éliminent **ce** chemin de fuite, mais **conservent des dépendances de flot de contrôle analogues pour les bits 4 à 6** ; il n'extrait pas d'oracle de celles-ci.
- **Attaque** : Flush+Reload sur bibliothèque partagée, oracle de type « full-decryption » avec un prédicat d'un bit par bloc, Soft-ISD (CPU+GPU, Apple Silicon). Clé hqc-1 en moins de 10 s de collecte et moins de 30 min de post-traitement ; 30 clés testées, taux de succès inférieur à 100 % (bruit non éliminé).
- **Divulgation** : HQC et NIST notifiés en février 2026 ; l'équipe HQC dit travailler sur la robustesse contre les vulnérabilités induites par le compilateur. Code : `github.com/ot-pca/cache-timing`.
- **Contre-mesures de l'article** : barrières de compilateur, conversions `volatile`, attribut `optnone` : elles font disparaître le motif testé, mais les auteurs les jugent **fragiles** (« pas une garantie portable ») ; ils recommandent assembleur audité, épinglage du compilateur, inspection binaire et validation de type ctgrind. Ils recommandent aussi à la spécification d'imposer de l'assembleur ou des directives durcies.
- **Ouvert** : tout est lié à clang-14/15 ; l'article ne dit pas si la fuite subsiste dans la v5.1 officielle (Nov. 2026) ni avec GCC.
- **Remarque** : la fuite est détectable en principe par un test de type ctgrind (branchement sur valeur secrète) ; l'article le suggère sans l'avoir fait ici (passage lu).

### 1.4 Quarkslab — « Finding bugs in implementations of HQC… » [L1, via sous-agent]

Glénaz, Goudarzi, Loayza Meneses, 21 mars 2025. Page lue en entier selon le sous-agent ; non relue par moi.

- Deux bugs liés dans la décapsulation (`kem.c`), présents dans la référence, PQClean et liboqs ; corrigés par une version du 19 février 2025 ; le numéro cité est CVE-2024-54137 (NON VÉRIFIÉ sur NVD). Cause : la clé publique est lue au décalage `sk + SEED_BYTES`, soit au début de σ au lieu d'après σ ; la ré-encapsulation ne redonne jamais le chiffré. **L'explication « le rejet implicite est neutralisé » est une inférence du sous-agent, pas de l'article.**
- Méthode : fuzzing différentiel (DeltAFLy, outil fermé) et vecteurs de test (crypto-condor). Mentionne un problème de constance du temps dans « une bibliothèque PQC » sans détail, et des bugs dans Bouncy Castle (issue #1949, non ouverte).
- **Ouvert** : aucune fuite de temps précise sur la référence.

### 1.5 `hqcr` 0.1.0 (docs.rs) [L1 sur 4 pages docs.rs, via sous-agent]

Rust pur, MIT OU Apache-2.0, 0.1.0 du 2026-06-12 (docs.rs liste aussi une 0.3.0 du 2026-06-23). KAT officiels validés. Le README dit « projet d'apprentissage, pas prêt pour la production », développé avec des outils d'IA, sans audit ni vérification constant-time. Aucune URL de dépôt trouvée. **Mauvaise cible de revendication** ; `src/` non lu.

### 1.6 Attaques par puissance/EM (hors périmètre « temps ») [L2 par recherche ciblée, plus abstracts via sous-agent]

Chaque article a été lu par recherche de mots-clés puis lecture des passages ; **les analyses, tableaux et figures ne sont pas relus en entier.**

| eprint | Ce que j'ai vu dans le texte | Lien avec les compilateurs / versions |
|---|---|---|
| 2025/1270 (Maillet et al.) | Attaque par puissance sur la référence/optimisée du round 4 **sans SIMD** ; cibles ARM T32, RISC-V, x86-64 | gcc 10.3.1, 14.2.0, 14.2.1 en `-O2` ; niveaux `-O0, -O1, -O2, -O3, -Og, -Oz` examinés ; avec `-O3` le compilateur commence à générer du SIMD dans `expand_and_sum` ; `-O2` vectorise seulement les décalages |
| 2026/1462 (Hesse et al.) | Le texte dit que la fuite temporelle du tirage à poids fixe (CHES 2022) est corrigée dans la spécification actuelle, mais que la fuite de puissance subsiste ; implémentation masquée d'un tiers | `arm-none-eabi-gcc` 10.3.1 ; pas de fuite en `-Og`, fuite en `-O3` sur le masquage (dépôt tiers `Tchoupignouf/masked_HQC_implem`, commit 31e2254) |
| 2026/1491 (Banegas, Smith, Zahreddine) | Fuite load/store due au débordement de registres généré par GCC, Cortex-M4 ; analyse de `vect_add`, `schoolbook_mul`, `vect_write_support_to_vector` | **GCC 14.2.1 `-Os`**, tag **v5.0.0 (commit f46e5422)** ; le texte dit que le dernier commit (161cd4fd) ne change pas les trois fonctions ; avec `-O3` l'asymétrie diffère |
| 2026/1906 (Yap, Bhasin, Weissbart) | Multiplication scolaire bit à bit de la v5.0.0 : SPA en `-O0`, pas en `-Os` ; attaque profilante en `-Os` | `arm-none-eabi-gcc` 15.2.0, `-O0` et `-Os` |

Ces articles montrent aussi que **le choix du niveau d'optimisation modifie le résultat**, même pour des fuites non temporelles.

**Pages vues en image (nouveau)** :

- **2026/1491** (p. 7, 9, 11, 16, 19, 21) : Tableau 2 : charges et stockages des vecteurs creux selon la fonction C ; cible principale : `HQC-PKE.Decrypt`, avec `y` régénéré depuis la graine puis relu par `schoolbook_mul` (une charge et un stockage par décapsulation). Cible : Cortex-M4, **GCC 14.2.1 `-Os`**, tag v5.0.0 (`f46e5422`). Listing 3-4 : le motif `mask = -((ai >> bit) & 1ULL)` est celui qu'on voit en C « constant-time » ; en `-Os`, `ldr.w` bas, `str` (débordement de registre), `ldr.w` haut ; **en `-O3`, le compilateur ajoute un `str` pour la moitié haute** : le texte conclut que l'optimisation « double presque la fuite ». Fig. 1-2 : t-tests (TVLA) de 500 à 10 000 traces, la moitié basse fuit plus que la haute. Tableau 4 : avec `W` = 32 (demi-mots), HQC-1 se résout en ≈ 40 s (2⁴⁶ opérations binaires), `W` = 64 : ≈ 7,6 jours ; HQC-3 : ≈ 6 min / 228 jours ; HQC-5 : ≈ 26 min / 4,9 ans, sur 48 cœurs, ≈ 5 000 traces. **Tableau 5 : le banc de coût du masquage additif utilise GCC 16.1.1 `-O3` (Intel i7-1365U)** ; surcoût de la décapsulation ×1,32 pour HQC-1, taille de clé ×1 (par appel) ou ×2,9. **GCC 16.1.1 existe donc et est utilisé en 2026 par ces auteurs**, ce qui compte pour notre matrice 14/15/16.
- **2026/1906** (p. 17, 18) : Fig. 11 (réseau multi-bits) et Tableau 1 (hyperparamètres du MLP) ; Tableau 2 : sans contre-mesure, `-O0` : SPA ; `-Os` : attaque profilante (LDA) ; échange des rôles des opérandes, `-Os` : profilage MLP ; masquage : mêmes techniques à condition de retrouver chaque part. Les Fig. 1-10 (p. 7-15) : **non vues**.
- **2026/1462** (p. 4, 10) : Tableau 1 (paramètres), Algorithmes 1-3 avec le tirage à poids fixe surligné ; Fig. 4 (t-test à 2 000 traces, opérations factices) et Tableau 2 : taux de succès du distingueur selon la stratégie des opérations factices (aléatoire, début et fin, mixte) pour 10, 50, 100 traces, `N_dummy` de 10, 40, 75 ; il tombe à 0,51-0,72 avec 75 opérations factices et 10 traces, mais reste à 0,88-1,00 avec 50 à 100 traces en stratégie aléatoire. Autres figures : **non vues**.
- **2025/1270** (p. 6, 20, 28) : Tableau 1 : `expand_and_sum` en cycles (i7-11850H en bare metal, `-O3` : 471, SIMD `-O2` : 550, sans SIMD : 312, référence : 669, écarts-types 72, 239, 12, 58). Fig. 5 et Tableau 3 : GCC 14.2.1 `-O2`, x86-64 : le `shr %cl,%eax` s'applique sur le même registre ; variantes d'attaque V0/V1 (définition non relue) selon l'ISA et le niveau : sur x86-64, V0 et V1 en `-Og` et `-O0`, **V1 seulement de `-O1` à `-Oz`** ; RISC-V et AArch32 : V0 et V1 partout (`-Oz` absent pour RISC-V). Tableau 4 : effet du bruit ajouté pour masquer `mG + e'` sur le taux d'échec de décodage (DFR) : −132,856 → −132,237 pour la catégorie I. Autres figures : **non vues**.

Ces cinq articles sont hors du périmètre « temps » du trou 1' (attaques par puissance sur Cortex-M4/ARM/RISC-V) ; leur apport : (a) **le niveau `-O` et la version de GCC changent la fuite** (1491 : `-Os` contre `-O3`) ; (b) **GCC 16.1.1 est utilisé en 2026** ; (c) leur cible est le tag v5.0.0, pas la v5.1.

## 2. Méthodes et outils

### 2.1 KyberSlash [L2] — page projet et §7.1 de l'article lus par moi

Lu : page `papers.html` en entier ; article : résumé, introduction (extrait), §7.1 (« Dynamic scanning using Valgrind », 7.1.1 à 7.1.3). **Non lu : §1-6 (attaques), §7.2 (méthodes formelles), annexes.**

- Bernstein, Bhargavan, Bhasin, Chattopadhyay, Chia, Kannwischer, Kiefer, Paiva, Ravi, Tamvada. TCHES 2025(2), 209-234 (« CHES 2025 Best Paper Award » d'après la page projet).
- **Le patch Valgrind** : modifie Memcheck (base de TIMECOP, de ctgrind) pour signaler une instruction de division (`div`/`idiv` sur x86-64, `sdiv`/`udiv` sur AArch64) dont l'opérande est secret ou non initialisé ; « support préliminaire » pour d'autres instructions à latence variable. Développé pour **Valgrind 3.22.0**, fonctionne avec 3.23.0. Il est désactivé par défaut et **activé par une requête client `VALGRIND_ENABLE_TIMECOP_MODE`** — **correction** : ma première version citait une variable d'environnement, tirée d'une recherche web ; l'article parle d'une requête client.
- Patches publiés : 20240730 (sur 3.22.0), 20240808, 20250805 (deux patches séparés) ; URL sur la page projet.
- **Résultat de l'exemple Kyber** : détection de toutes les divisions KyberSlash avec `-Os` sur AArch64 (gcc 11.2.1, via QEMU) ; avec `-O0, -O1, -O2, -O3` : voir le texte, **je n'ai lu que les lignes détaillant `-Os`**.
- **Résultat SUPERCOP** : 1 283 implémentations, gcc 12.2.0 et clang 14.0.6 sur Debian 12 ; les divisions détectées de New Hope le sont **avec `gcc -Os` seulement, pas `clang -Os`**. Sur tous les KEM de SUPERCOP : 11 610 lignes « variable-latency », 556 lignes de code, 139 implémentations. **Je ne sais pas si HQC figure dans ces implémentations** (non lu).
- **Limites dites** : l'analyse binaire ne garantit rien pour un autre compilateur, une autre version, d'autres options ou un autre CPU ; détecter une division ne prouve pas l'exploitabilité.

### 2.2 « Breaking Bad » (arXiv 2410.13489) [L2, via sous-agent]

Schneider, Lain, Puddu, Dutly, Čapkun (ETH). ASIA CCS 2025 (selon le sous-agent). Traces d'adresses et de flot de contrôle en émulation (Qiling/Unicorn) sur 8 bibliothèques, 9 versions de GCC, 14 de LLVM, 7 niveaux d'optimisation, 6 architectures. **Exclut les instructions à latence variable (divisions)**, donc ne retrouve pas la classe DaS. Ne mentionne pas HQC. Lu par le sous-agent : §1 à 4.1 ; le reste est NON VÉRIFIÉ.

### 2.3 « Fun with flags » (arXiv 2507.06112) [L2, via sous-agent]

Geimer, Maurice. Microwalk (Intel Pin), LLVM 12 et 18, GCC 9 et 13, `-O3`/`-Os`. Liste d'options de mitigation citée par le sous-agent (NON VÉRIFIÉE par moi) : `-mllvm --x86-cmov-converter=false`, `--disable-cgp-select2branch=true`, `--unswitch-threshold=1`, `-fno-vectorize` ; `-fno-unswitch-loops`, `-fno-thread-jumps`, `-fno-split-paths`. HQC non mentionné.

### 2.4 DOCC — Gerlach, Pietsch, Schwarz [L2] (hors §2 : sans lien dans le brief)

Lu : pages 1 à 13 sur 18 (extraction du PDF `misc0110.net/web/files/docc_fc25.pdf`). Lieu « FC 2025 » : d'après la recherche web, non vérifié dans le texte.

- Pipeline à trois étages : dudect (heuristique), DATA/ctgrind (dynamique), Pitchfork (symbolique) ; sept compilateurs (gcc, clang, icc, aocc, tcc, compcert, zig). 93 algorithmes sur 127 et 1 845 cas sur 12 917 violent l'obliviousness ; 33 % des échantillons C « constant-time » produisent un binaire qui ne l'est pas, 56 % du contraire.
- Réécriture binaire pour rendre détectables les instructions à latence variable (division, décalages) après un test statistique ; code : `github.com/cispa/constant-time-compilers`.
- **Limites dites** : x86 seulement ; dépend de la couverture des entrées ; faux positifs de ctgrind/Pitchfork (branches jamais prises) ; timeouts de la phase symbolique. Utilise Pitchfork plutôt que Binsec/Rel parce que Pitchfork gère le 64 bits.
- **HQC absent des pages lues.**

### 2.5 CT-KAT — eprint 2026/1418 [L2]

Lee, Kim, Jeong, Seo (Hansung). 13 pages, lues : résumé, introduction, §2 début, **§5 (évaluation) en entier** ; **non lus : §3, §4 en détail, §6**.

- Plateforme : Valgrind/Memcheck (verdict structurel), analyse d'assembleur « asm-scan » des divisions, dudect optionnel, harnais C générés, verdict à neuf classes (`robust`, `varlat-secret-risk`, `build-sensitive-ct`, `accepted-variable-time`, `needs-analysis`, `ct-leak`…). Un PASS n'est jamais une preuve.
- **Corpus évalué : PQClean ML-KEM, ML-DSA, SLH-DSA/SPHINCS+, Falcon, plus un ML-KEM modifié reproduisant KyberSlash. Pas de HQC** (confirmé dans le texte lu). Compilateurs GCC 13.3.0 et Clang 18.1.3 ; analyses structurelles sous WSL2 (Intel Core Ultra 5 125H), dudect sur une machine native (i7-10875H, 2,3 GHz fixe, coeur épinglé). Un test dudect non épinglé a donné un faux Falcon `|t| = 13,7` qui a disparu à fréquence fixe.
- **Intérêt pour nous** : architecture (harnais générés depuis une configuration, verdict « default-deny », séparation faux positif / variabilité permise par la spécification / vraie fuite) ; c'est proche de la contribution A, **sans HQC**. Code publié ? Non vu dans les passages lus.

### 2.6 CTGREP — eprint 2026/2653 [L2] **(couvre HQC)**

Liu, Martínez Gavier, Zhang, Böhme, Barthe (MPI-SP) ; indiqué IEEE S&P 2027. Lu : §1 (divulgation), début du §2, §5 (méthodologie), début du §6 (résultats par bibliothèque), limitations de la conclusion. **Non lu : §3-§4 (conception), annexes (résultats par version Clang 14/20, listes d'options).**

- Analyse différentielle sur toute la chaîne de passes d'**LLVM**, appliquée à 7 bibliothèques (BearSSL, Libgcrypt, Libsodium, MbedTLS, OpenSSL, WolfSSL, **PQClean**), 3 versions de Clang (14, 18, 20), 6 plateformes (x86-64, AArch64, RISC-V 64, ARM 32, MIPS32EL, MIPS64), environ 1,2 million d'analyses en phase 1. PQClean : commit 2cc6471.
- **Résultat HQC** : dans PQClean, **25 violations potentielles induites par Clang 18, dont 100 % (25) traitent des secrets** (analyse manuelle) ; pour comparaison ML-KEM 2, ML-DSA 2, Falcon 29, SPHINCS+ 1. **L'équipe HQC « a reconnu les résultats et demandé une démonstration de l'outil »**. Aucun autre détail HQC dans les passages lus.
- **Lu en image (p. 4, 11, 13, 17)** :
  - Tableau 1 (CLANGOVER, `CVE-2024-37880`, dans l'ML-KEM de référence ; **distinct de KyberSlash**) : le motif est un masque transformé en `select` puis en branchement ; sur x86-64, tous les niveaux sauf `-O0` sans option particulière ; sur RISC-V tous niveaux sauf `-O0` avec `-fglobal-isel` ; sur AArch64 en `-O3` avec des options précises (tel que lu dans le tableau en image).
  - Tableau 4 (passes LLVM) : `InstCombine`, `LoopVectorize`, `SimpleLoopUnswitch` (déjà dans Geimer & Maurice), plus de nouvelles passes de la phase arrière : `Optimize selects`, `CodeGen Prepare`, `Finalize ISel`, conversion `cmov` x86 ; **la plupart des violations viennent d'options de la phase arrière (LLVM) et non des niveaux `-O`** (Fig. 8 : 3 546 cas pour les options LLVM, 931 pour les options Clang, 12 pour `-O0`, 227 à 269 pour chaque autre niveau).
  - Fig. 7 : x86-64 : 232 cas déclenchés uniquement par des options et 77 par les niveaux d'optimisation ; RISC-V : 274 et 249.
  - Fig. 9 et 10 (par bibliothèque, Clang 14 et 20) : les chiffres de PQClean sont donnés **pour tout PQClean**, pas pour HQC seul ; **le détail par schéma n'est donné que dans le Tableau 2 (Clang 18)**, soit HQC : 25.
  - Tableau 9 : options Clang 20 les plus fréquentes : `--x86-cmov-converter-force-all` (683), `-fglobal-isel` (659), `-global-isel` (555), `--fast-isel` (177).
  - **Pages 9, 10, 12, 16 vues en image (nouveau)** :
    - **Fig. 4 et Tableau 2 (p. 9, Clang 18)** : 311 violations potentielles au total, 225 confirmées comme traitant des secrets ; HQC (PQClean) : 25 violations, 100 % dépendantes du secret. **Le Tableau 3 des cas corrigés en amont ne contient ni HQC ni PQClean** (Libgcrypt, Libsodium, MbedTLS, ML-DSA, WolfSSL seulement) : **pas de preuve, dans CTGREP, que HQC ait été corrigé** ; seule l'équipe HQC a « reconnu » et demandé une démonstration.
    - **§6.3 (p. 10) : efficacité des correctifs** : le correctif le plus courant est de rendre les variables `volatile`, et CTGREP sert à tester s'il tient. Avec WolfSSL : **marquer `volatile` à la déclaration ne suffit pas** si la variable est dans une longue expression que le compilateur peut réorganiser ; solution validée par CTGREP : couper l'expression en plusieurs courtes et marquer chaque résultat intermédiaire `volatile`. **Ceci touche la robustesse des correctifs `volatile` de Lai et de Dong & Guo.**
    - **§7.3 et Fig. 6 (p. 12)** : la mitigation par options de Geimer & Maurice est efficace sur x86-64 sauf 2 configurations (`--disable-select-optimize=false` en `-O1`/`-O2`, et `--fast-isel`) ; ajouter `-mllvm --disable-select-optimize=true` et `-mllvm --fast-isel=false` les supprime pour BearSSL (testé seulement sur BearSSL). Sur AArch64 les options liées au déroulement de boucles produisent encore des violations. Les versions récentes de Clang introduisent **plus** de violations, surtout via des options et non via `-O` (Fig. 6, diagramme de Venn ; Clang 14 a plus de cas par niveau `-O`, dont 118 sur 128 propres à RISC-V).
    - **Annexe C-D (p. 16)** : Tableaux 5 et 6 (options les plus productives). Clang 18 : `--x86-cmov-converter-force-all` 638, `-fglobal-isel` 208, `--fast-isel` 169, `--attributor-enable` 116, puis `-O3` 79, `-O2` 73. Clang 14 : `--unroll-count` 230, `-O2` 226, `-O3` 222. Cinq violations n'apparaissent qu'avec **plusieurs options combinées** (3 x86-64, 2 AArch64), toutes dans le périmètre des passes du Tableau 4.
    - **Pour le trou 1'** : l'étude est exclusivement LLVM. Aucun équivalent des options de la phase arrière n'est étudié pour GCC : c'est un angle ouvert, mais **rien ne dit que GCC se comporte de façon analogue** (non vérifié). Un test `volatile` par expression courte est un critère de robustesse des correctifs.
- **Limites dites** : ne couvre pas GCC (« laissé à de futurs travaux ») ; peut manquer de futurs motifs ; faux positifs possibles ; combinaisons de plusieurs options peu explorées ; dépend des informations de débogage LLVM. Artefact : Zenodo (DOI 10.5281/zenodo.22837955, non ouvert).
- **Conséquence** : **le volet Clang × HQC est déjà couvert** (PQClean, Clang 14/18/20). **GCC reste ouvert**, ainsi que le code officiel actuel (PQClean est archivé).

### 2.7 Chaîne d'outils pour signatures PQC (arXiv 2509.04010) [L2, via sous-agent]

TIMECOP (Valgrind 3.23.0), Binsec/Rel2 0.10.0, dudect, RTLF sur des candidats de signature ; 26 problèmes signalés, 5 corrigés. Binsec/Rel2 plus précis, TIMECOP plus rapide. **HQC non évalué.** Dépôt : `github.com/Crypto-TII/pqdss-ct-toolchain` (non ouvert). Lu : abstract et environ 40 % du texte.

### 2.8 Mémoire de master, Utrecht 2025 [L2] (hors §2)

Stijn Cassee, « Finding Timing leaks in Post-Quantum Cryptography Implementations Using Binary Symbolic Execution » (ML-KEM, ML-DSA, SLH-DSA, Binsec). Lu par recherche de mots-clés et lecture de passages ; **non lu en entier**.

- ML-KEM et ML-DSA : les analyses de l'implémentation complète n'aboutissent pas dans les 10 heures ; SLH-DSA : entre 50 minutes et 6,5 heures ; sur une fonction isolée, la fuite KyberSlash est retrouvée (« dividend leak »). La configuration demande de la connaissance du programme.
- **Limite très utile pour nous : « les instructions AVX2 ne sont pas implémentées dans Binsec »** (le mémoire donne cet exemple). Binsec ne peut donc pas analyser l'implémentation AVX2 d'HQC ; il reste utile pour des fonctions isolées de la référence C.

### 2.9 Wycheproof, CCTV [L4]

Non ouverts. « Pas de couverture vérifiée pour HQC » : **NON VÉRIFIÉ dans les deux sens**.

## 3. Hors §2 : CVE-2026-18040 (Bouncy Castle Java) [L1 sur la fiche Debian]

Lu par moi : `security-tracker.debian.org/tracker/CVE-2026-18040`. Avant Bouncy Castle 1.86, HQC fuyait par deux canaux : GF(2⁸) par tables indexées par des éléments du corps (accès cache), et l'échantillonneur à poids fixe qui quittait son scan de doublons dès une collision et stockait les positions à un indice secret. Corrigé en 1.86 (Debian : 1.86.2-1 « fixed » ; bookworm 1.72-2 et trixie 1.80-3 « vulnerable »). Note de BC : `github.com/bcgit/bc-java/wiki/CVE-2026-18040` (non ouverte). **L'implémentation Java a déjà été auditée et corrigée.**

## 4. La spécification HQC v5.1 (2026-11-09) [L2]

Lu : page de garde, changelog, paramètres, section « Performances » (§5), recherche de mots-clés (`constant-time`, `rejection sampling`). **Non lu : §3 (algorithmes), §6 (sécurité).**

- **L'affirmation de temps constant est explicitement limitée** : « l'implémentation optimisée a été écrite en temps constant, donc on s'attend à ce qu'elle ne fuie rien **lorsqu'elle est compilée sur la plate-forme de référence avec le compilateur et les options mentionnés** ». Compilateur : **gcc 15.2.0** ; options optimisée : `-O3 -std=c99 -funroll-all-loops -mavx -mavx2 -mpclmul -pedantic -Wall -Wextra` ; référence : `-O3 -std=c99 -funroll-all-loops -pedantic -Wall -Wextra` ; plate-forme : Ubuntu 22.04.2, Intel i7-11850H.
- **Changements de la v5.1 (octobre/novembre 2026)** : paramètres ω (et ωr) augmentés de 1 ; format compressé de la clé de décapsulation par défaut (`dkKEM = seed`), donc la décapsulation régénère les clés ; **polynôme irréductible de F₂⁸ modifié (x⁸ + x⁴ + x³ + x + 1)**.
- **Changements de la v5.0 (22 août 2025)** : tirage de la clé à poids fixe par **échantillonnage par rejet** (`SampleFixedWeightVect$`) ; `x` retiré de `dkKEM` ; FO salée.
- **Conséquence** : les résultats de 2025 (Lai) et 2026 (Dong & Guo, commit `296425bd`) ne visent **pas nécessairement** la v5.1. Les changements de v5.1 (arithmétique GF(2⁸), régénération de clé) modifient du code touché par des fuites publiées. **Aucune analyse publiée de la v5.1 n'a été lue** (ni 1491, qui parle d'un commit 161cd4fd sans changement sur trois fonctions).
- **Question ouverte** : l'échantillonnage par rejet sur la graine secrète, dans la décapsulation, laisse-t-il fuir un nombre de rejets dépendant du secret ? À classer (fuite réelle / non exploitable) : **je n'ai pas d'avis**, la spécification n'a pas été lue sur ce point (§6.2.3 « bruit », non lu).

## 5. Tableau « implémentation × audits connus × outils »

*Seuls figurent des faits lus ; « ? » = NON VÉRIFIÉ.*

| Implémentation | Fuites/bugs publiés | Outils utilisés dans les audits | Banc existant qui la couvre ? |
|---|---|---|---|
| **Référence officielle** (C, ref + AVX2/x86_64), GitLab `pqc-hqc/hqc` | DaS/division (Schröder 2024, corrigée le 2024-02-23) ; bug `kem.c` (Quarkslab, corrigé 2025-02-19) ; AVX2 Reed-Muller : branchements clang-14/15 `-O3/-Os/-Oz` (Dong & Guo, commit `296425bd`, signalé février 2026) ; v5.0 : `find_peaks`, `gf_carryless_mul`, `compute_error_values` selon CT-grind avec Clang-18/GCC-13 (Lai et al.) ; puissance/EM (1270, 1491, 1906) | analyse manuelle de désassemblage ; nanoBench ; Flush+Reload ; fuzzing différentiel ; CT-grind (Lai) | **Lai et al.** : CT-grind, GCC-13 et Clang-18, `-O0…-Os`, référence v5.0 |
| **PQClean `hqc-*`** (archivé le 2026-08-04) | même bug `kem.c` ; deux fuites Clang-18 (Lai, 2025) ; 25 violations induites par Clang 18, 100 % secrètes (CTGREP) | CT-grind ; CTGREP (LLVM) | **Lai et al., CTGREP (Clang 14/18/20, 6 plates-formes)** ; **pas GCC dans CTGREP** |
| **liboqs** (HQC v5.1.0, par défaut) | bug `kem.c` (avis GHSA ?) | fuzzing différentiel | `hqc.md` : « vérifié par valgrind : False » (via sous-agent) |
| **Bouncy Castle Java** | CVE-2026-18040 (tables GF(2⁸), échantillonneur), corrigée en 1.86 ; bugs issue #1949 (?) | ? | n/a |
| **`hqcr`** (Rust) | aucune publiée | aucun | non |
| **`lib-q-hqc`** (Rust) | aucune connue ; statut de production contradictoire selon les versions (résultat de recherche, ?) | ? | non |
| **Autres** (`@webpqc/hqc`, `luxfi`, etc.) | ? | ? | non |

## 6. Ce que la littérature laisse ouvert (après lecture)

1. **Le banc « CT-grind × compilateurs × `-O` » sur HQC existe déjà dans la littérature** pour GCC-13 / Clang-18 (Lai) et pour Clang 14/18/20 sur PQClean (CTGREP). Reproduire ces résultats est une bonne **Phase 1** ; ce n'est plus une contribution nouvelle en soi.
2. **GCC** : CTGREP ne le couvre pas ; Lai n'a testé que GCC-13 ; Schröder avait trouvé le `div` avec gcc 13.1.1. Les versions 14, 15 (celle du banc de la spécification) et 16, et l'option `-funroll-all-loops`, ne sont pas couvertes dans les passages lus. Le texte de 1491 cite GCC 14.2.1, 15.2.0 et 16.1.1 pour des performances, pas pour de la détection de fuite de temps.
3. **Le code officiel après février 2026** (v5.1 du 2026-11-09 et correctifs liés à Dong & Guo) : aucune étude publiée lue. **C'est le seul point vraiment non traité, et il est limité dans le temps** (d'autres équipes, dont les auteurs de CTGREP à qui l'équipe HQC a demandé une démonstration, peuvent le couvrir avant nous).
4. **Fuite non exploitable ou exploitable ?** Les 25 violations de CTGREP sur HQC sont « secrètes » selon l'article, mais ni leur exploitabilité ni leur lien avec les fuites déjà publiées n'est dans les passages lus.
5. **Binsec ne gère pas AVX2** (mémoire d'Utrecht). Je n'ai **pas** de source lue qui montre qu'un outil à base de Valgrind a été appliqué à l'AVX2 d'HQC : Dong & Guo analysent le binaire à la main (Rizin) et Lai et al. ne disent pas, dans les passages lus, s'ils ont testé l'AVX2. À vérifier en Phase 1.

## 7. Fichiers sources locaux

Tous dans `docs/sources/` (copies de fichiers téléchargés par Samuel dans Téléchargements) : `2025-1270.pdf`, `2025-2162.pdf`, `2026-1418.pdf`, `2026-1462.pdf`, `2026-1491.pdf`, `2026-1906.pdf`, `2026-2653.pdf`, `2026-693.pdf`, `hqc_specifications_v5.1.pdf`, `kyberslash-20250115.pdf`, `thesis.pdf`. Empreintes dans `SHA256SUMS.txt`.

## 8. Encore à obtenir

1. Le CHANGELOG et les commits du dépôt officiel GitLab (v5.1, commit `296425bd`, `161cd4fd`, `f46e5422`).
2. `docs/sources/` : pas de PDF pour Breaking Bad, Fun with flags et 2509.04010 (lus via HTML par le sous-agent).
3. Relecture des §2-§4 de CTGREP et des annexes de 2025/2162 (Tableau 2) si le sujet est retenu.
