# TP 5 - Flux aléatoires parallèles et reproductibilité (CLHEP)

ZZ3 F2 - Ingénierie des Modèles & Simulation (ISIMA).
Sujet : *Random number statuses & Parallel Stochastic streams* (Lab #5).

Le rapport est dans [rapport/Rapport_TP5.pdf](rapport/Rapport_TP5.pdf).
Ce fichier explique seulement comment refaire les expériences.

## Refaire les expériences en 4 commandes

```sh
./install_clhep.sh chemin/vers/clhep-2.1.0.0.tgz   # installe CLHEP dans ~/CLHEP
make                                               # compile les 9 programmes
make essai                                         # vérification rapide (5 s)
make campagne                                      # toutes les mesures (6 min)
```

- `install_clhep.sh` suit la procédure du sujet (questions 1 à 3) : `tar`,
  `configure`, `time make`, puis de nouveau depuis l'archive avec
  `time make -jN`, `make install` et `make check`. Tout est noté dans
  `install_clhep.log`. Le script écrit `config.mk` pour que le `Makefile`
  trouve la bibliothèque.
- `make essai` fait toute la campagne en petit (résultats dans
  `resultats_essai/`, non versionné). Les temps y sont trop courts pour
  être interprétés.
- `make campagne` refait les mesures du rapport dans `resultats/`. Les 10
  statuts de `status/` sont réutilisés s'ils existent ; la campagne les
  recalcule quand même dans un dossier temporaire (environ 1 minute) et
  vérifie avec `diff` qu'elle retrouve exactement les mêmes fichiers.

Besoins : `g++` (ou `clang++`), `make`, `bash`, `awk`, `diff`. Testé sous
macOS (Apple clang 17) ; les scripts prévoient aussi Linux (`ldd`,
`LD_LIBRARY_PATH`, `/proc/cpuinfo`) mais je ne les ai pas exécutés sous
Linux.

## Contenu du dépôt

| Fichier | Rôle | Question |
|---|---|---|
| `install_clhep.sh`, `install_clhep.log` | installation de CLHEP et son journal | 1, 2, 3 |
| `src/testRand.cpp` | exemple du sujet corrigé : `saveStatus` / `restoreStatus` | 3 |
| `scripts/q3_compilation.sh` | essaie les 4 lignes de compilation du sujet | 3 |
| `src/testSplitting.cpp` | *sequence splitting* à petite échelle (5 statuts, 10 tirages) | 4 |
| `src/genStatus.cpp` | pré-calcul de `Status01` à `Status10`, espacés de 3 milliards de tirages | 5 |
| `status/` | les 10 statuts pré-calculés (à garder) | 5 |
| `src/flux.{h,cpp}` | un flux aléatoire = un générateur MT + son statut + son compteur | C |
| `src/sphere.{h,cpp}` | Monte Carlo : volume de la sphère de rayon 1 | C1, C2 |
| `src/seqSphere.cpp` | 10 réplicats en séquentiel sur un seul flux (référence) | C1 |
| `src/sim3DSphere.cpp` | un réplicat, lancé avec un statut (1 processus par statut) | C2 |
| `scripts/map.sh`, `scripts/reduce.sh` | lancer les 10 réplicats sur N cœurs, puis moyenne et IC à 95 % | C2 |
| `scripts/speedup.sh` | temps et accélération avec 1, 2, 4, 8 et 10 processus | C2 |
| `src/neutron.{h,cpp}` | trajet d'un neutron en 3D dans une plaque d'eau | C3 |
| `src/testNeutron.cpp` | trace d'un neutron et validation du modèle | C3 |
| `src/neutron3D.cpp` | un réplicat de neutrons (1 processus par statut) | C3 |
| `src/neutronRep.cpp` | les 10 réplicats en séquentiel ou avec des threads C++ | C3 |
| `src/statistiques.{h,cpp}` | moyenne et intervalle de confiance à 95 % (Student) | C |
| `src/compareGenerateurs.cpp` | la sphère avec 3 générateurs de CLHEP (conseil de Coddington) | complément |
| `scripts/essai_options.sh` | les options de compilation changent-elles les résultats ? | - |
| `scripts/campagne.sh` | lance toutes les expériences dans l'ordre du sujet | - |
| `resultats/` | sorties brutes de la campagne utilisée dans le rapport | - |
| `rapport/` | le rapport (`rapport.html`, `Rapport_TP5.pdf`) ; `generer_pdf.sh` refait le PDF | - |

## Utiliser les programmes à la main

```sh
bin/testRand                                  # question 3
bin/testSplitting                             # question 4
bin/genStatus status                          # question 5 (environ 1 minute)

bin/seqSphere status resultats/sphere_seq     # C1 : séquentiel, 10 réplicats

bin/sim3DSphere status/Status01 > approxS3D01 &          # C2 : à la main
scripts/map.sh 10 bin/sim3DSphere status sortie approxS3D   # C2 : "map"
scripts/reduce.sh sortie approxS3D 1 "Volume estime"        # C2 : "reduce"

bin/testNeutron status/Status01               # C3 : trace + validation
bin/neutronRep status sortie_seq 1            # C3 : séquentiel
bin/neutronRep status sortie_thr 10           # C3 : 10 threads
scripts/map.sh 10 bin/neutron3D status sortie_proc neutron  # C3 : 10 processus
diff -r sortie_seq sortie_thr                 # doit ne rien afficher

bin/compareGenerateurs > resultats/c5_generateurs.txt   # MT, Ranecu, James (30 s)
```

Les programmes qui ont besoin d'arguments affichent leur mode d'emploi s'ils
sont lancés sans argument.

## Ce qui rend les résultats répétables

1. Un flux aléatoire par réplicat (structure `Flux` de `src/flux.h`), jamais partagé.
2. Générateur Mersenne Twister de CLHEP (`CLHEP::MTwistEngine`).
3. *Sequence splitting* : chaque réplicat part d'un statut pré-calculé et
   les programmes vérifient qu'il ne tire pas plus de 3 milliards de nombres.
4. Une version séquentielle sert de référence ; compilation avec
   `-O2 -ffp-contract=off` (pas de `-O3` ni de `-ffast-math`).
5. Les résultats sont écrits dans des fichiers numérotés et « réduits »
   dans l'ordre des numéros, quel que soit l'ordre de fin des processus.

La campagne compare ensuite les dossiers de résultats avec `diff -r` :
séquentiel, processus et threads doivent donner des fichiers identiques.

## Style du code

Code volontairement simple, comme aux TP2 à TP4 : de petites fonctions,
une structure `Flux` au lieu d'une classe, `printf` pour les affichages,
3 espaces d'indentation, accolades alignées, commentaires courts sans
accents. Compilation avec `-Wall -Wextra` sans aucun avertissement.
