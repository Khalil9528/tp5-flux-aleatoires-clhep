#!/bin/bash
# ----------------------------------------------------------------------
# essai_options.sh
#
# TP5 - Les options de compilation changent-elles les resultats ?
#
# Le cours recommande de fixer des options de compilation "sures" pour
# obtenir des resultats repetables. Ce script recompile les programmes
# avec d'autres options, refait deux calculs de la campagne et compare
# les fichiers obtenus avec ceux de la reference :
#    - les 10 replicats de neutrons (neutronRep, 10 threads) ;
#    - le replicat 01 de la sphere (sim3DSphere), dont on note le temps.
#
# Options essayees :
#    -O2 -ffp-contract=off    celles du Makefile (la reference)
#    -O2                      sans interdire la fusion de a * b + c
#    -O0 -ffp-contract=off    sans optimisation
#    -O3 -ffp-contract=off    optimisation plus forte
#    -O3 -ffast-math          calcul flottant "rapide" (deconseille)
#
# Utilisation :
#    scripts/essai_options.sh <dossierStatuts> <dossierResultats>
#                             <nbPoints> <nbNeutrons>
# Le dossier de resultats doit deja contenir sphere_seq/ et neutron_seq/
# (crees par scripts/campagne.sh avec les memes nombres de points et de
# neutrons).
# ----------------------------------------------------------------------

export LC_ALL=C                # le point comme separateur decimal

if [ $# -lt 4 ]; then
   echo "Utilisation : $0 <dossierStatuts> <dossierResultats>" \
        "<nbPoints> <nbNeutrons>" >&2
   exit 1
fi

cd "$(dirname "$0")/.." || exit 1          # on se place a la racine du TP

STATUTS=$1
RES=$2
NB_POINTS=$3
NB_NEUTRONS=$4

TRAVAIL=build/options          # efface par make clean
TIMEFORMAT=%R                  # "time" affiche seulement le temps reel
numero=0                       # numero de la variante en cours

# ----------------------------------------------------------------------
# essayer       Compile avec les options donnees, refait les deux calculs
#               et affiche une ligne de bilan
#               $* = les options de compilation a essayer
# ----------------------------------------------------------------------
essayer() {
   local options="$*"
   local neutrons="identiques"
   local sphere="identique"
   local duree

   numero=$((numero + 1))
   local dossier=$TRAVAIL/variante$numero

   rm -rf "$dossier"
   mkdir -p "$dossier/neutron"

   # Meme Makefile et memes sources : seules les options changent
   if ! make -s BIN="$dossier/bin" OPTIM="$options" all; then
      printf "%-24s compilation impossible\n" "$options"
      return
   fi

   "$dossier/bin/neutronRep" "$STATUTS" "$dossier/neutron" 10 \
                             "$NB_NEUTRONS" > /dev/null 2>&1
   diff -r "$RES/neutron_seq" "$dossier/neutron" > /dev/null \
      || neutrons="DIFFERENTS"

   duree=$( { time "$dossier/bin/sim3DSphere" "$STATUTS/Status01" \
                   "$NB_POINTS" > "$dossier/approxS3D01" ; } 2>&1 )
   diff "$RES/sphere_seq/approxS3D01" "$dossier/approxS3D01" > /dev/null \
      || sphere="DIFFERENT"

   printf "%-24s %-12s %-11s %s\n" "$options" "$neutrons" "$sphere" "$duree"
}

printf "%-24s %-12s %-11s %s\n" \
       "options" "neutrons" "sphere" "temps sphere (s)"

essayer -O2 -ffp-contract=off
essayer -O2
essayer -O0 -ffp-contract=off
essayer -O3 -ffp-contract=off
essayer -O3 -ffast-math
