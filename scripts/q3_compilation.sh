#!/bin/bash
# ----------------------------------------------------------------------
# q3_compilation.sh
#
# TP5 - Question 3 : essaie les 4 lignes de compilation du sujet pour
# testRand.cpp, de la plus dynamique a la plus statique, et note celles
# qui fonctionnent sur cette machine :
#
#    (1) -L lib -lCLHEP-Random-2.1.0.0          edition de liens dynamique
#    (2) la meme ligne avec -static             tout en statique
#    (3) -L lib lib/libCLHEP-Random-2.1.0.0.a   le fichier .a est nomme
#    (4) lib/libCLHEP-Random-2.1.0.0.a          idem, sans -L
#
# Pour chaque executable obtenu, le script affiche sa taille, cherche
# CLHEP dans ses dependances dynamiques (ldd sous Linux, otool -L sous
# macOS) et le lance. Si l'executable ne demarre pas, il est relance en
# indiquant ou se trouve la bibliotheque dynamique (LD_LIBRARY_PATH sous
# Linux, DYLD_LIBRARY_PATH sous macOS).
#
# Utilisation :
#    scripts/q3_compilation.sh <dossierCLHEP> <dossierTravail> [nomLib]
# Exemple :
#    scripts/q3_compilation.sh $HOME/CLHEP resultats/q3_tmp
# ----------------------------------------------------------------------

export LC_ALL=C

if [ $# -lt 2 ]; then
   echo "Utilisation : $0 <dossierCLHEP> <dossierTravail> [nomLib]" >&2
   exit 1
fi

CLHEP_DIR=$1
TRAVAIL=$2
NOM_LIB=${3:-CLHEP-Random-2.1.0.0}

SOURCE=$(cd "$(dirname "$0")/../src" && pwd)/testRand.cpp
INCLUDE=$CLHEP_DIR/include
LIB=$CLHEP_DIR/lib

if [ "$(uname)" = "Darwin" ]; then
   VARIABLE=DYLD_LIBRARY_PATH          # macOS
   LISTER_DEPENDANCES="otool -L"
else
   VARIABLE=LD_LIBRARY_PATH            # Linux
   LISTER_DEPENDANCES="ldd"
fi

mkdir -p "$TRAVAIL" || exit 1
cd "$TRAVAIL" || exit 1                # testRand ecrit MT-Status0 ici

# ----------------------------------------------------------------------
# lancer        Lance un executable et dit s'il a fonctionne
#               $1 = l'executable ; affiche "OK" ou "ECHEC (code N)"
# ----------------------------------------------------------------------
lancer() {
   # Le sous-shell cache le message "Abort trap" du shell si le chargeur
   # dynamique arrete le programme
   ( "$1" > sortie.txt 2> erreurs.txt ) 2> /dev/null
   local code=$?

   if [ $code -eq 0 ]; then
      echo "OK"
   else
      echo "ECHEC (code $code)"
   fi
}

# ----------------------------------------------------------------------
# essayer       Essaie une ligne de compilation, puis l'executable
#               $1 = le numero de la ligne ; la suite = les options
# ----------------------------------------------------------------------
essayer() {
   local numero=$1
   local exe=./myExe$numero
   shift

   echo "($numero) g++ -o myExe testRand.cpp $*" \
      | sed -e "s|$CLHEP_DIR|.|g"      # chemins ecrits comme dans le sujet

   if ! g++ -o "$exe" "$SOURCE" "$@" 2> erreurs.txt; then
      echo "    compilation : ECHEC"
      grep -m 1 -E "error|ld:" erreurs.txt | sed 's/^/       /'
      return
   fi

   echo "    compilation : OK, executable de $(wc -c < "$exe" | tr -d ' ')" \
        "octets"

   if $LISTER_DEPENDANCES "$exe" | grep -q "CLHEP"; then
      echo "    dependances : bibliotheque dynamique de CLHEP"
   else
      echo "    dependances : CLHEP est dans l'executable (statique)"
   fi

   local bilan
   bilan=$(lancer "$exe")
   echo "    execution   : $bilan"

   if [ "$bilan" != "OK" ]; then
      bilan=$(export $VARIABLE="$LIB"; lancer "$exe")
      echo "    execution avec $VARIABLE=./lib : $bilan"
   fi
}

echo "Bibliotheques installees :"
ls "$LIB" | sed 's/^/    /'
echo

essayer 1 -I"$INCLUDE" -L"$LIB" -l"$NOM_LIB"
essayer 2 -I"$INCLUDE" -L"$LIB" -l"$NOM_LIB" -static
essayer 3 -I"$INCLUDE" -L"$LIB" "$LIB/lib$NOM_LIB.a"
essayer 4 -I"$INCLUDE" "$LIB/lib$NOM_LIB.a"

# On ne garde pas les executables d'essai
rm -f ./myExe? sortie.txt erreurs.txt MT-Status0
