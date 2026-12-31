#!/bin/bash
# ----------------------------------------------------------------------
# campagne.sh
#
# TP5 - Lance TOUTES les experiences du TP dans l'ordre du sujet et range
# les sorties brutes dans un dossier de resultats. Le rapport est redige
# a partir de ces fichiers : rien n'est recopie a la main.
#
# Utilisation (depuis n'importe quel dossier) :
#    scripts/campagne.sh           campagne complete (plusieurs minutes)
#    scripts/campagne.sh essai     petite campagne pour verifier que toute
#                                  la chaine fonctionne (quelques secondes)
#
# Mode complet : statuts dans status/ (espaces de 3 milliards de tirages),
#                resultats dans resultats/
# Mode essai   : tout est range dans resultats_essai/ ; les statuts sont
#                espaces de 30 millions de tirages seulement et les temps
#                mesures sont trop courts pour etre interpretes.
# ----------------------------------------------------------------------

export LC_ALL=C                # le point comme separateur decimal

cd "$(dirname "$0")/.." || exit 1          # on se place a la racine du TP

MODE=${1:-complet}

# Attention : pour la sphere il faut NB_POINTS = TAILLE_BLOC / 3, sinon
# la version sequentielle (un seul flux) ne tombe plus sur les statuts
if [ "$MODE" = "essai" ]; then
   RES=resultats_essai
   STATUTS=$RES/status
   TAILLE_BLOC=30000000        # tirages entre deux statuts
   NB_POINTS=10000000          # points par replicat (3 tirages par point)
   NB_NEUTRONS=20000           # neutrons par replicat
elif [ "$MODE" = "complet" ]; then
   RES=resultats
   STATUTS=status
   TAILLE_BLOC=3000000000
   NB_POINTS=1000000000
   NB_NEUTRONS=1000000
else
   echo "Utilisation : $0 [complet|essai]" >&2
   exit 1
fi

LISTE_COEURS="1 2 4 8 10"      # nombres de coeurs demandes par le sujet
LISTE_EPAISSEURS="1 2 5 10"    # epaisseurs de la plaque d'eau (cm)
TIMEFORMAT=%R                  # "time" affiche seulement le temps reel

# ----------------------------------------------------------------------
# arreter       Affiche un message d'erreur et arrete la campagne
# ----------------------------------------------------------------------
arreter() {
   echo "ERREUR : $1" >&2
   exit 1
}

# ----------------------------------------------------------------------
# chronometrer  Execute une commande, range ses affichages dans un
#               fichier et ajoute a la fin le temps reel mesure
#               $1 = fichier de sortie, la suite = la commande
# ----------------------------------------------------------------------
chronometrer() {
   local sortie=$1
   local duree
   shift

   duree=$( { time "$@" > "$sortie" 2>&1 ; } 2>&1 )
   local codeRetour=$?

   echo "Temps reel : $duree s" >> "$sortie"
   echo "      $duree s -> $sortie"

   return $codeRetour
}

# ----------------------------------------------------------------------
# chronometrer3 Comme chronometrer, mais pour les executions courtes (de
#               l'ordre de la seconde), dont le temps varie beaucoup avec
#               l'activite de la machine : la commande est executee 3
#               fois, on note les 3 temps et on retient le plus petit
#               $1 = fichier de sortie, la suite = la commande
# ----------------------------------------------------------------------
chronometrer3() {
   local sortie=$1
   local durees=""
   local duree
   local essai
   local codeRetour=0
   shift

   for essai in 1 2 3; do
      duree=$( { time "$@" > "$sortie" 2>&1 ; } 2>&1 ) || codeRetour=1
      durees="$durees $duree"
   done

   # Le plus petit des 3 temps : celui qui a ete le moins perturbe
   local minimum
   minimum=$(echo $durees | tr ' ' '\n' | sort -n | head -n 1)

   echo "Temps reel minimum : $minimum s (3 mesures :$durees)" >> "$sortie"
   echo "      $minimum s (3 mesures :$durees) -> $sortie"

   return $codeRetour
}

# ----------------------------------------------------------------------
# comparer      Compare deux dossiers de resultats avec diff
#               $1 = reference, $2 = dossier a verifier
# ----------------------------------------------------------------------
comparer() {
   if diff -r "$1" "$2" > /dev/null; then
      echo "IDENTIQUES : $1 et $2"
   else
      echo "DIFFERENTS : $1 et $2"
   fi
}

# ======================================================================
echo "=== 0 - Compilation et description de l'environnement"
# ======================================================================

make > /dev/null || arreter "la compilation a echoue (CLHEP est-il installe ?)"

rm -rf "$RES"
mkdir -p "$RES"

{
   echo "Date         : $(date '+%Y-%m-%d %H:%M')"
   echo "Mode         : $MODE"
   echo "Systeme      : $(uname -srm)"
   if [ "$(uname)" = "Darwin" ]; then
      echo "Processeur   : $(sysctl -n machdep.cpu.brand_string)"
      echo "Coeurs       : $(sysctl -n hw.ncpu) logiques" \
           "($(sysctl -n hw.perflevel0.physicalcpu 2> /dev/null) rapides +" \
           "$(sysctl -n hw.perflevel1.physicalcpu 2> /dev/null) economes)"
   else
      echo "Processeur   :$(grep -m 1 'model name' /proc/cpuinfo | cut -d: -f2)"
      echo "Coeurs       : $(nproc) logiques"
   fi
   echo "Compilateur  : $(g++ --version | head -n 1)"
   make -s config
   echo "Taille bloc  : $TAILLE_BLOC tirages entre deux statuts"
   echo "Sphere       : $NB_POINTS points par replicat"
   echo "Neutrons     : $NB_NEUTRONS neutrons par replicat"
} > "$RES/environnement.txt"

cat "$RES/environnement.txt"

# ======================================================================
echo "=== Question 3 - Test de l'installation (testRand)"
# ======================================================================

( cd "$RES" && ../bin/testRand > q3_testRand.txt 2>&1 ) \
   || arreter "testRand a echoue"
rm -f "$RES/MT-Status0"
cat "$RES/q3_testRand.txt"

# Les 4 lignes de compilation du sujet (dynamique, statique...)
CLHEP_DIR=$(make -s config | awk '$1 == "CLHEP_DIR" { print $3 }')
CLHEP_LIB=$(make -s config | awk '$1 == "CLHEP_LIB" { print $3 }')

scripts/q3_compilation.sh "$CLHEP_DIR" "$RES/q3_tmp" "$CLHEP_LIB" \
   > "$RES/q3_compilation.txt" 2>&1 || arreter "q3_compilation.sh a echoue"
rmdir "$RES/q3_tmp"
cat "$RES/q3_compilation.txt"

# ======================================================================
echo "=== Question 4 - Sequence splitting a petite echelle (testSplitting)"
# ======================================================================

mkdir -p "$RES/q4_status"
bin/testSplitting "$RES/q4_status" > "$RES/q4_testSplitting.txt" 2>&1 \
   || arreter "testSplitting a echoue"
tail -n 1 "$RES/q4_testSplitting.txt"

# ======================================================================
echo "=== Question 5 - Pre-calcul des 10 statuts (genStatus)"
# ======================================================================

if [ -f "$STATUTS/Status10" ]; then
   # Les statuts archives sont conserves et utilises dans toute la suite.
   # On verifie seulement qu'un nouveau calcul redonne les memes fichiers.
   echo "      les statuts de $STATUTS existent deja : nouveau calcul pour"
   echo "      verifier qu'ils sont reproductibles"
   mkdir -p "$RES/status_verif"
   chronometrer "$RES/q5_genStatus.txt" \
      bin/genStatus "$RES/status_verif" $TAILLE_BLOC \
      || arreter "genStatus a echoue"
   diff -r "$STATUTS" "$RES/status_verif" > /dev/null \
      && echo "IDENTIQUES : statuts archives et statuts recalcules" \
         > "$RES/q5_diff.txt"
   rm -rf "$RES/status_verif"
   [ -f "$RES/q5_diff.txt" ] || arreter "les statuts archives ont change"
else
   mkdir -p "$STATUTS"
   chronometrer "$RES/q5_genStatus.txt" bin/genStatus "$STATUTS" $TAILLE_BLOC \
      || arreter "genStatus a echoue"
   echo "Premiere generation des statuts dans $STATUTS" > "$RES/q5_diff.txt"
fi
cat "$RES/q5_diff.txt"

# ======================================================================
echo "=== C1 - Sphere : 10 replicats en sequentiel sur un seul flux"
# ======================================================================

mkdir -p "$RES/sphere_seq"
chronometrer "$RES/c1_seqSphere.txt" \
   bin/seqSphere "$STATUTS" "$RES/sphere_seq" $NB_POINTS \
   || arreter "seqSphere a echoue"
tail -n 4 "$RES/c1_seqSphere.txt"

# ======================================================================
echo "=== C2 - Sphere : 10 replicats en parallele, speedup"
# ======================================================================

scripts/speedup.sh bin/sim3DSphere "$STATUTS" "$RES/sphere_par" approxS3D \
                   "$RES/sphere_seq" "$LISTE_COEURS" $NB_POINTS \
   > "$RES/c2_speedup.txt" || arreter "la mesure du speedup a echoue"
cat "$RES/c2_speedup.txt"

# "Reduce" des 10 resultats obtenus en parallele avec 10 coeurs
scripts/reduce.sh "$RES/sphere_par_10" approxS3D 1 "Volume estime" \
   > "$RES/c2_reduce.txt" || arreter "reduce.sh a echoue"
cat "$RES/c2_reduce.txt"

# Repetabilite : le sequentiel et le parallele donnent-ils la meme chose ?
comparer "$RES/sphere_seq" "$RES/sphere_par_10" > "$RES/c2_diff.txt"
cat "$RES/c2_diff.txt"

# ======================================================================
echo "=== C3 - Neutrons : mise au point et validation du modele"
# ======================================================================

bin/testNeutron "$STATUTS/Status01" > "$RES/c3_testNeutron.txt" 2>&1 \
   || arreter "testNeutron a echoue"
tail -n 5 "$RES/c3_testNeutron.txt"

# ======================================================================
echo "=== C3 - Neutrons : sequentiel, threads et processus"
# ======================================================================

mkdir -p "$RES/neutron_seq" "$RES/neutron_threads4" "$RES/neutron_threads10"

echo "   sequentiel (1 thread) :"
chronometrer3 "$RES/c3_neutron_seq.txt" \
   bin/neutronRep "$STATUTS" "$RES/neutron_seq" 1 $NB_NEUTRONS \
   || arreter "neutronRep (sequentiel) a echoue"

echo "   4 threads :"
chronometrer3 "$RES/c3_neutron_threads4.txt" \
   bin/neutronRep "$STATUTS" "$RES/neutron_threads4" 4 $NB_NEUTRONS \
   || arreter "neutronRep (4 threads) a echoue"

echo "   10 threads :"
chronometrer3 "$RES/c3_neutron_threads10.txt" \
   bin/neutronRep "$STATUTS" "$RES/neutron_threads10" 10 $NB_NEUTRONS \
   || arreter "neutronRep (10 threads) a echoue"

echo "   10 processus (map.sh) :"
chronometrer3 "$RES/c3_neutron_processus.txt" \
   scripts/map.sh 10 bin/neutron3D "$STATUTS" "$RES/neutron_proc" neutron \
                  $NB_NEUTRONS \
   || arreter "map.sh (neutrons) a echoue"

tail -n 5 "$RES/c3_neutron_seq.txt"

# "Reduce" des resultats des 10 processus (les 5 premieres colonnes)
{
   scripts/reduce.sh "$RES/neutron_proc" neutron 1 "Proportion reflechie"
   scripts/reduce.sh "$RES/neutron_proc" neutron 2 "Proportion absorbee"
   scripts/reduce.sh "$RES/neutron_proc" neutron 3 "Proportion transmise"
   scripts/reduce.sh "$RES/neutron_proc" neutron 4 "Collisions par neutron"
   scripts/reduce.sh "$RES/neutron_proc" neutron 5 "Ecart lateral (cm)"
} > "$RES/c3_reduce.txt" || arreter "reduce.sh (neutrons) a echoue"

# ======================================================================
echo "=== C3 - Neutrons : influence de l'epaisseur de la plaque"
# ======================================================================

# Les memes statuts sont reutilises pour chaque epaisseur (10 threads)
for epaisseur in $LISTE_EPAISSEURS; do
   dossier=$RES/neutron_ep_$epaisseur

   mkdir -p "$dossier"
   bin/neutronRep "$STATUTS" "$dossier" 10 $NB_NEUTRONS "$epaisseur" \
      > "$dossier.txt" 2>&1 \
      || arreter "neutronRep a echoue pour l'epaisseur $epaisseur cm"

   echo "Epaisseur de $epaisseur cm :"
   scripts/reduce.sh "$dossier" neutron 1 "Proportion reflechie"
   scripts/reduce.sh "$dossier" neutron 2 "Proportion absorbee"
   scripts/reduce.sh "$dossier" neutron 3 "Proportion transmise"
   scripts/reduce.sh "$dossier" neutron 4 "Collisions par neutron"
   scripts/reduce.sh "$dossier" neutron 5 "Ecart lateral (cm)"
done > "$RES/c3_epaisseur.txt"
cat "$RES/c3_epaisseur.txt"

# ======================================================================
echo "=== C3 - Neutrons : repetabilite et securite des flux"
# ======================================================================

# Les versions donnent-elles toutes la meme chose ? (la derniere ligne
# compare deux executions identiques faites a des moments differents)
{
   comparer "$RES/neutron_seq" "$RES/neutron_threads4"
   comparer "$RES/neutron_seq" "$RES/neutron_threads10"
   comparer "$RES/neutron_seq" "$RES/neutron_proc"
   comparer "$RES/neutron_seq" "$RES/neutron_ep_5"
} > "$RES/c3_diff.txt"
cat "$RES/c3_diff.txt"

# Securite du sequence splitting : aucun replicat ne doit avoir consomme
# plus de nombres que la taille d'un bloc (6eme colonne des bilans)
cat "$RES"/neutron_*/neutron[0-9][0-9] | awk -v bloc="$TAILLE_BLOC" '
   $6 > max { max = $6 }
   END {
      verdict = (max <= bloc) ? "pas de recouvrement" : "RECOUVREMENT"
      printf "Tirages maximum pour un replicat : %d (bloc de %d) : %s\n",
             max, bloc, verdict
   }' > "$RES/c3_tirages.txt"
cat "$RES/c3_tirages.txt"

# ======================================================================
echo "=== Complement - Options de compilation et repetabilite"
# ======================================================================

scripts/essai_options.sh "$STATUTS" "$RES" $NB_POINTS $NB_NEUTRONS \
   > "$RES/c4_options.txt" || arreter "essai_options.sh a echoue"
cat "$RES/c4_options.txt"

echo "=== Campagne terminee : les resultats sont dans $RES/"
