#!/bin/bash
# ----------------------------------------------------------------------
# map.sh
#
# TP5 - "Map" : lance les 10 replicats d'une simulation sur N coeurs.
#
# Chaque replicat est un processus independant qui recoit SON fichier de
# statut (sequence splitting) et ecrit son resultat dans son fichier :
#
#    programme dossierStatuts/StatusXX [arguments] > dossierSortie/prefixeXX
#
# Les processus sont lances en arriere-plan (&) par paquets de N ; on
# attend la fin du paquet (wait) avant de lancer le suivant. Avec N = 1
# les replicats sont donc executes l'un apres l'autre.
#
# Utilisation :
#    scripts/map.sh <nbCoeurs> <programme> <dossierStatuts> <dossierSortie>
#                   <prefixe> [arguments du programme]
# Exemple :
#    scripts/map.sh 10 bin/sim3DSphere status resultats/sphere_par approxS3D
# ----------------------------------------------------------------------

if [ $# -lt 5 ]; then
   echo "Utilisation : $0 <nbCoeurs> <programme> <dossierStatuts>" \
        "<dossierSortie> <prefixe> [arguments du programme]" >&2
   exit 1
fi

NB_COEURS=$1
PROGRAMME=$2
DOSSIER_STATUTS=$3
DOSSIER_SORTIE=$4
PREFIXE=$5
shift 5                        # il reste les arguments du programme

NB_REPLICATS=10

if [ "$NB_COEURS" -lt 1 ] 2> /dev/null || [ -z "$NB_COEURS" ]; then
   echo "map.sh : le nombre de coeurs doit etre un entier positif" >&2
   exit 1
fi

mkdir -p "$DOSSIER_SORTIE"

pids=""                        # numeros des processus du paquet en cours
nbEchecs=0

for i in $(seq 1 $NB_REPLICATS); do
   numero=$(printf "%02d" "$i")

   "$PROGRAMME" "$DOSSIER_STATUTS/Status$numero" "$@" \
      > "$DOSSIER_SORTIE/$PREFIXE$numero" &
   pids="$pids $!"

   # Paquet complet ou dernier replicat : on attend la fin des processus
   if [ $((i % NB_COEURS)) -eq 0 ] || [ "$i" -eq $NB_REPLICATS ]; then
      for pid in $pids; do
         wait "$pid" || nbEchecs=$((nbEchecs + 1))
      done
      pids=""
   fi
done

if [ $nbEchecs -ne 0 ]; then
   echo "map.sh : $nbEchecs replicat(s) en echec" >&2
   exit 1
fi

exit 0
