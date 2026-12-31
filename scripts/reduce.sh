#!/bin/bash
# ----------------------------------------------------------------------
# reduce.sh
#
# TP5 - "Reduce" : rassemble les resultats des replicats et calcule la
# moyenne et l'intervalle de confiance a 95 % :
#
#    moyenne +/- t(n - 1 ; 0.975) * S / racine(n)
#
# avec S l'ecart-type sans biais (division par n - 1) et t le quantile
# de la loi de Student (2.262 pour 10 replicats).
#
# Les fichiers sont lus dans l'ordre de leur numero : le calcul est donc
# toujours fait dans le meme ordre, quel que soit l'ordre dans lequel les
# processus se sont termines (important pour la repetabilite).
#
# Utilisation :
#    scripts/reduce.sh <dossier> <prefixe> [colonne] [nom]
#       colonne  numero de la colonne a exploiter (1 par defaut)
#       nom      nom de la grandeur, pour l'affichage
# Exemple :
#    scripts/reduce.sh resultats/sphere_par approxS3D 1 "Volume estime"
# ----------------------------------------------------------------------

export LC_ALL=C                # le point comme separateur decimal

if [ $# -lt 2 ]; then
   echo "Utilisation : $0 <dossier> <prefixe> [colonne] [nom]" >&2
   exit 1
fi

DOSSIER=$1
PREFIXE=$2
COLONNE=${3:-1}
NOM=${4:-"Colonne $COLONNE"}

# Les fichiers des replicats : prefixe suivi de 2 chiffres
if ! ls "$DOSSIER"/"$PREFIXE"[0-9][0-9] > /dev/null 2>&1; then
   echo "reduce.sh : aucun fichier $DOSSIER/$PREFIXE??" >&2
   exit 1
fi

awk -v colonne="$COLONNE" -v nom="$NOM" '
   # La premiere ligne de chaque fichier contient le resultat du replicat
   FNR == 1 {
      n++
      valeur[n] = $colonne
   }

   END {
      if (n < 2) {
         print "reduce.sh : il faut au moins 2 replicats" > "/dev/stderr"
         exit 1
      }

      # Quantiles 0.975 de la loi de Student pour 1 a 30 degres de liberte
      split("12.706 4.303 3.182 2.776 2.571 2.447 2.365 2.306 2.262 2.228 " \
            "2.201 2.179 2.160 2.145 2.131 2.120 2.110 2.101 2.093 2.086 " \
            "2.080 2.074 2.069 2.064 2.060 2.056 2.052 2.048 2.045 2.042",
            student, " ")

      somme = 0
      for (i = 1; i <= n; i++) {
         somme += valeur[i]
      }
      moyenne = somme / n

      sommeCarres = 0
      for (i = 1; i <= n; i++) {
         sommeCarres += (valeur[i] - moyenne) * (valeur[i] - moyenne)
      }
      ecartType = sqrt(sommeCarres / (n - 1))

      quantile = (n - 1 <= 30) ? student[n - 1] : 1.960
      demi     = quantile * ecartType / sqrt(n)

      printf "%-22s : %.9f +/- %.9f   IC 95 %% = [%.9f ; %.9f]\n",
             nom, moyenne, demi, moyenne - demi, moyenne + demi
   }
' "$DOSSIER"/"$PREFIXE"[0-9][0-9]
