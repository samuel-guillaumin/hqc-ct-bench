# Inventaire des implémentations HQC (Phase 0, 2026-12-04)

Lecture seule : rien n'est cloné dans `impls/`. Tous les faits viennent de pages ouvertes par un sous-agent de lecture web (sauf mention), donc de seconde main. « ? » = NON VÉRIFIÉ. **Aucun hash de commit n'est enregistré ici comme figé** : en Phase 1, le commit exact sera relevé au clonage.

| Projet | Langage | URL | Licence | Version / date vue | Spec HQC | Variantes | Temps constant (déclaré) | Contact sécurité | Notes |
|---|---|---|---|---|---|---|---|---|---|
| **HQC officiel** (GitLab `pqc-hqc/hqc`) | C | https://gitlab.com/pqc-hqc/hqc | fichier LICENSE présent, texte non lu | dépôt créé le 2025-08-19 ; 15 commits, 2 releases vus ; dernier hash ? | v5.1 (site) | ref + x86_64 (liboqs) | ? | ? | CHANGELOG non rendu (« Loading ») ; amont de liboqs |
| **Site officiel** | docs | https://pqc-hqc.org | ? | spec v5.1 affichée « 2026-11-09 » | v5.1 | HQC-1/3/5 | ? | ? | PDFs de la spec non ouverts |
| **liboqs** | C | https://github.com/open-quantum-safe/liboqs | MIT (fichiers HQC « domaine public » dans la doc) | HQC v5.1.0, source `pqc-hqc/hqc@06567cc` (hash vu dans `hqc.md`) ; dernier tag ? | v5.1 | ref, x86_64 (AVX/AVX2/BMI1/PCLMULQDQ), choix à l'exécution | « claimed » ; « checked by valgrind : False » | `SECURITY.md` présent, non ouvert | **HQC activé par défaut** ; README : ne pas utiliser en production |
| **PQClean** | C | https://github.com/PQClean/PQClean | CC0 | **dépôt archivé le 2026-08-04** ; hqc-128/192/256 | ? | `clean` (hqc-128 vu) | ? | `SECURITY.md` présent, non ouvert | redirige vers GitLab pour HQC ; classe encore HQC en « Alternate candidates » (obsolète) |
| **oqs-provider** | C | https://github.com/open-quantum-safe/oqs-provider | MIT | dépend de liboqs 0.16.0 (README) | via liboqs | hqc1/3/5 et hybrides, activés pour TLS | hérité | ? | README : ne pas utiliser en production |
| **Bouncy Castle** | Java | https://github.com/bcgit/bc-java | MIT | CVE-2026-18040 corrigée en 1.86 (Debian : 1.86.2-1 « fixed ») | ? | ? | corrigé en 1.86 | ? | issue #1949 (bugs HQC, non ouverte) ; Javadoc `org.bouncycastle.pqc.crypto.hqc` (résultat de recherche) |
| **hqcr** | Rust | https://docs.rs/crate/hqcr/0.1.0 | MIT OU Apache-2.0 | 0.1.0 (2026-06-12) ; 0.3.0 (2026-06-23) | 2025-08-22 | HQC-128/192/256, PKE + KEM | « intention, pas fait audité » (`subtle`) | aucune URL de dépôt trouvée | « projet d'apprentissage » ; développé avec outils d'IA ; mauvaise cible de revendication |
| **lib-q-hqc** | Rust | https://docs.rs/crate/lib-q-hqc | ? | 0.0.11 (page) | ? | HQC-128/192/256, no_std, WASM | statut contradictoire : « PRODUCTION READY » (0.0.4) vs « Not production-ready » (0.0.11) | ? | résultat de recherche seulement ; **pages non ouvertes** |
| **@webpqc/hqc** | TypeScript | https://jsr.io/@webpqc/hqc | ? | ? | ? | ? | ? | ? | résultat de recherche seulement ; non ouvert |
| **luxfi/accel/hqc** | Go (enveloppe d'un noyau C++) | https://pkg.go.dev/github.com/luxfi/accel/hqc | ? | ? | ? | ? | ? | ? | résultat de recherche seulement ; non ouvert |
| **Botan** | C++ | https://github.com/randombit/botan | BSD-2 | 3.14.1 (2026-11-06) | — | — | — | page `security.html` non ouverte | HQC absent du README lu : statut ? |
| **wolfSSL** | C | https://github.com/wolfSSL/wolfssl | GPL-3.0 | 5.9.4 | — | — | — | `SECURITY-POLICY.md` | HQC non mentionné dans les pages lues ; un article du site wolfSSL (résultat de recherche) dit que HQC n'est pas prioritaire |

## Compléments après lecture des PDF (2026-12-04)

Hash vus **dans des articles** (pas vérifiés sur le dépôt) pour le dépôt officiel `gitlab.com/pqc-hqc/hqc` :

- tag **v5.0.0 = commit `f46e5422`** (cité par 2026/1491 et 2026/1906) ;
- commit **`161cd4fd`** (« dernière version » d'après 2026/1491, sans changement des trois fonctions analysées) ;
- commit **`296425bd`**, branche `next-release` (cité par Dong & Guo, 2026/693) ;
- PQClean : commit `2cc6471` (analysé par CTGREP) ; liboqs : `pqc-hqc/hqc@06567cc` (vu dans `hqc.md`, via sous-agent).

Spécification v5.1 (2026-11-09, lue) : le banc de la spécification utilise **gcc 15.2.0** avec `-O3 -std=c99 -funroll-all-loops` (+ `-mavx -mavx2 -mpclmul` pour l'optimisée). C'est la configuration où les concepteurs « s'attendent » à du temps constant ; elle sert de référence pour notre banc.

## Non recherché ou non conclu

pqm4, libcrux, aws-lc, RustCrypto, Crypto++, OpenSSL natif, ports Python, implémentations FPGA/Cortex-M4 académiques (des preprints eprint 2026 en mentionnent : non lus). Aucune présence ou absence n'est affirmée pour ces projets.

## Remarques utiles pour la suite

1. **Source unique du C** : la référence officielle (GitLab) alimente liboqs ; PQClean est archivé. Un banc sérieux part donc du dépôt officiel plus la compilation telle que liboqs la fait (`ref` et `x86_64`, avec dispatch CPU à l'exécution).
2. **Version à figer** : spec v5.1 / `pqc-hqc/hqc@06567cc` ? À vérifier à l'ouverture du dépôt.
3. Les implémentations tierces les plus intéressantes en pratique sont celles qui prétendent être utilisables (`lib-q-hqc`, selon la version). Ce n'est pas une certitude : les pages n'ont pas été ouvertes.
