#!/bin/bash
# ----------------------------------------------------------------------
# speedup.sh
#
# TP5 - Mesure de l'acceleration (speedup) : on relance les 10 replicats
# avec 1, 2, 4, 8 puis 10 processus simultanes (scripts/map.sh) et on
# mesure a chaque fois le temps reel ("wall clock").
#
#    acceleration(N) = temps(1) / temps(N)
#    efficacite(N)   = acceleration(N) / N
#
# A chaque fois les resultats sont compares (diff) a ceux d'un dossier de
# reference : ils doivent etre identiques quel que soit N.
#
# Utilisation :
#    scripts/speedup.sh <programme> <dossierStatuts> <dossierSortie>
#                       <prefixe> <dossierReference> "<liste de N>"
#                       [arguments du programme]
# Exemple :
#    scripts/speedup.sh bin/sim3DSphere status resultats/sphere_par \
#                       approxS3D resultats/sphere_seq "1 2 4 8 10"
# Les resultats de chaque essai sont ranges dans <dossierSortie>_N.
# ----------------------------------------------------------------------

export LC_ALL=C                # le point comme separateur decimal

if [ $# -lt 6 ]; then
   echo "Utilisation : $0 <programme> <dossierStatuts> <dossierSortie>" \
        "<prefixe> <dossierReference> \"<liste de N>\" [arguments]" >&2
   exit 1
fi

PROGRAMME=$1
DOSSIER_STATUTS=$2
DOSSIER_SORTIE=$3
PREFIXE=$4
DOSSIER_REFERENCE=$5
LISTE_COEURS=$6
shift 6                        # il reste les arguments du programme

SCRIPTS=$(dirname "$0")
TIMEFORMAT=%R                  # "time" affiche seulement le temps reel

tempsReference=""              # temps mesure avec le premier N de la liste

printf "%-8s %-10s %-13s %-11s %s\n" \
       "coeurs" "temps (s)" "acceleration" "efficacite" "resultats"

for n in $LISTE_COEURS; do
   sortie="${DOSSIER_SORTIE}_$n"

   # On ne garde que l'affichage de "time" (le temps reel en secondes)
   duree=$( { time "$SCRIPTS/map.sh" "$n" "$PROGRAMME" "$DOSSIER_STATUTS" \
                   "$sortie" "$PREFIXE" "$@" 2> "$sortie.erreurs" ; } 2>&1 )

   # $? est le code de retour de map.sh : 0 si tous les replicats ont reussi
   if [ $? -ne 0 ]; then
      cat "$sortie.erreurs" >&2
      exit 1
   fi
   rm -f "$sortie.erreurs"

   if [ -z "$tempsReference" ]; then
      tempsReference=$duree
   fi

   if diff -r "$DOSSIER_REFERENCE" "$sortie" > /dev/null; then
      comparaison="identiques a la reference"
   else
      comparaison="DIFFERENTS de la reference"
   fi

   awk -v n="$n" -v t="$duree" -v t1="$tempsReference" -v c="$comparaison" '
      BEGIN {
         acceleration = (t > 0) ? t1 / t : 0
         printf "%-8d %-10.2f %-13.2f %-11s %s\n",
                n, t, acceleration,
                sprintf("%.0f %%", 100 * acceleration / n), c
      }'
done
