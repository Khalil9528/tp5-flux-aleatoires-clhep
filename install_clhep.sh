#!/bin/bash
# ----------------------------------------------------------------------
# install_clhep.sh
#
# TP5 - Questions 1, 2 et 3 : installation de la partie "Random" de la
# bibliotheque CLHEP a partir de l'archive .tgz, en suivant la procedure
# du sujet :
#    1) decompression avec tar, configure, puis "time make" (sequentiel) ;
#    2) on efface tout et on recommence avec "time make -jN" (parallele) ;
#    3) make install, puis liste des fichiers installes (include et lib) ;
#    4) make check : les programmes de test fournis avec le paquet (dont
#       test/testRandom.cc).
# Les temps de compilation et les listes de fichiers (avec leurs dates)
# sont notes dans install_clhep.log.
#
# Deux adaptations sont necessaires avec l'archive complete du CERN
# (clhep-2.1.0.0.tgz, code de 2010) et un compilateur recent :
#    a) Random utilise les en-tetes des paquets Units et Utility : il
#       faut aussi lancer leur script configure, sinon make s'arrete sur
#       "No rule to make target install-tmpHEADERS" ;
#    b) clang refuse 2 lignes de src/TripleRand.cc (operateur ^ ambigu) :
#       on ajoute la conversion explicite "(unsigned int) hurd". Ce
#       generateur n'est pas utilise dans le TP (MTwistEngine uniquement).
#
# Utilisation : ./install_clhep.sh <archive.tgz> [dossierInstallation] [N]
#    archive.tgz          CLHEP-Random.tgz du cours, ou clhep-2.1.0.0.tgz
#                         telecharge sur le site du CERN
#    dossierInstallation  par defaut $HOME/CLHEP (chemin SANS espace : les
#                         outils configure / libtool ne les supportent pas)
#    N                    nombre de coeurs pour make -j (par defaut : tous)
#
# A la fin, le script ecrit config.mk pour que le Makefile du TP trouve
# la bibliotheque (variables CLHEP_DIR et CLHEP_LIB).
# ----------------------------------------------------------------------

export LC_ALL=C                # le point comme separateur decimal

if [ $# -lt 1 ] || [ ! -f "$1" ]; then
   echo "Utilisation : $0 <archive.tgz> [dossierInstallation] [N]" >&2
   exit 1
fi

RACINE_TP=$(cd "$(dirname "$0")" && pwd)
ARCHIVE=$(cd "$(dirname "$1")" && pwd)/$(basename "$1")
PREFIXE=${2:-$HOME/CLHEP}
NB_COEURS=${3:-$(getconf _NPROCESSORS_ONLN)}
SOURCES=$PREFIXE/sources       # dossier ou l'archive est decompressee
JOURNAL=$RACINE_TP/install_clhep.log

DEPENDANCES="Units Utility"    # paquets d'en-tetes utilises par Random
DOSSIER_RANDOM=""              # dossier Random de l'archive decompressee
ADAPTATIONS=""                 # ce que le script a du adapter (journal)

case "$PREFIXE" in
   *" "*)
      echo "Erreur : le dossier d'installation contient un espace" >&2
      exit 1
      ;;
esac

TIMEFORMAT="   temps reel %R s ; utilisateur %U s ; systeme %S s"

# ----------------------------------------------------------------------
# arreter       Affiche un message d'erreur et arrete le script
#               $1 = le message
# ----------------------------------------------------------------------
arreter() {
   echo "Erreur : $1" >&2
   exit 1
}

# ----------------------------------------------------------------------
# lister        Liste le contenu d'un dossier : taille, date et nom
#               $1 = le dossier
# ----------------------------------------------------------------------
lister() {
   ls -l "$1" | awk 'NR > 1 {
      nom = $9
      for (i = 10; i <= NF; i++) {
         nom = nom " " $i
      }
      printf "   %10s  %s %2s %5s  %s\n", $5, $6, $7, $8, nom
   }'
}

# ----------------------------------------------------------------------
# decompresser  Repart de l'archive d'origine : efface les sources,
#               decompresse avec tar et cherche le dossier Random
# ----------------------------------------------------------------------
decompresser() {
   rm -rf "$SOURCES"
   mkdir -p "$SOURCES" || exit 1

   tar zxf "$ARCHIVE" -C "$SOURCES" || arreter "tar a echoue"

   # Le script configure du paquet Random (l'archive du cours le place
   # dans Random/, celle du CERN dans 2.1.0.0/CLHEP/Random/)
   local configure
   configure=$(find "$SOURCES" -type f -path "*/Random/configure" | head -n 1)

   if [ -z "$configure" ]; then
      arreter "script Random/configure introuvable dans l'archive"
   fi

   DOSSIER_RANDOM=$(dirname "$configure")
}

# ----------------------------------------------------------------------
# configurer    Lance configure (Random et les paquets d'en-tetes dont il
#               depend) et corrige TripleRand.cc ; a la fin on est place
#               dans le dossier Random, pret a lancer make
# ----------------------------------------------------------------------
configurer() {
   local paquet

   ADAPTATIONS=""

   # a) Les paquets d'en-tetes Units et Utility (archive du CERN)
   for paquet in $DEPENDANCES; do
      if [ -f "$DOSSIER_RANDOM/../$paquet/configure" ]; then
         ( cd "$DOSSIER_RANDOM/../$paquet" \
              && ./configure --prefix="$PREFIXE" > configure.log 2>&1 ) \
            || arreter "configure du paquet $paquet a echoue"
         ADAPTATIONS="$ADAPTATIONS   configure lance aussi dans $paquet\n"
      fi
   done

   cd "$DOSSIER_RANDOM" || exit 1

   # b) L'operateur ^ ambigu de TripleRand.cc
   if grep -q "tausworthe ^ hurd" src/TripleRand.cc 2> /dev/null; then
      sed -i.orig 's/tausworthe ^ hurd/tausworthe ^ (unsigned int) hurd/' \
          src/TripleRand.cc
      ADAPTATIONS="$ADAPTATIONS   src/TripleRand.cc : 2 lignes corrigees\n"
   fi

   if ! ./configure --prefix="$PREFIXE" > configure.log 2>&1; then
      arreter "configure a echoue, voir $PWD/configure.log"
   fi
}

{
   echo "Installation de CLHEP (Random) - $(date '+%Y-%m-%d %H:%M')"
   echo "Archive      : $(basename "$ARCHIVE")"
   echo "Installation : $PREFIXE"
   echo "Systeme      : $(uname -srm)"
   echo "Coeurs       : $(getconf _NPROCESSORS_ONLN) logiques"
   echo "Compilateur  : $(g++ --version | head -n 1)"
} > "$JOURNAL"

# ---- 1) Compilation sequentielle (pour mesurer le temps) ---------------
echo "1/4 Compilation sequentielle (make)..."
decompresser

{
   echo
   echo "Question 1 - AVANT installation, contenu de l'archive (Random) :"
   lister "$DOSSIER_RANDOM"
   echo "   en-tetes dans Random/Random :" \
        "$(ls "$DOSSIER_RANDOM"/Random/*.h* "$DOSSIER_RANDOM"/Random/*.icc \
           | wc -l | tr -d ' ') fichiers .h, .hh, .icc"
   echo "   sources  dans Random/src    :" \
        "$(ls "$DOSSIER_RANDOM"/src/*.cc | wc -l | tr -d ' ') fichiers .cc"
} >> "$JOURNAL"

configurer

{
   echo
   echo "Adaptations faites par le script :"
   printf "%b" "${ADAPTATIONS:-   aucune\n}"
   echo
   echo "Question 2 - make (sequentiel) :"
} >> "$JOURNAL"

{ time make > make_sequentiel.log 2>&1 ; } 2>> "$JOURNAL" \
   || arreter "make a echoue, voir $PWD/make_sequentiel.log"
cp make_sequentiel.log "$PREFIXE/"

# ---- 2) On repart de zero : compilation parallele -----------------------
echo "2/4 Compilation parallele (make -j$NB_COEURS)..."
decompresser
configurer

echo "Question 2 - make -j$NB_COEURS (parallele) :" >> "$JOURNAL"
{ time make -j"$NB_COEURS" > make_parallele.log 2>&1 ; } 2>> "$JOURNAL" \
   || arreter "make -j a echoue, voir $PWD/make_parallele.log"

# ---- 3) Installation dans le dossier choisi -----------------------------
echo "3/4 Installation (make install)..."

for paquet in $DEPENDANCES; do
   if [ -f "../$paquet/Makefile" ]; then
      ( cd "../$paquet" && make install > make_install.log 2>&1 ) \
         || arreter "make install du paquet $paquet a echoue"
   fi
done

make install > make_install.log 2>&1 \
   || arreter "make install a echoue, voir $PWD/make_install.log"

BIBLIOTHEQUE=$(ls "$PREFIXE"/lib/libCLHEP-Random-*.a 2> /dev/null | head -n 1)

if [ -z "$BIBLIOTHEQUE" ]; then
   arreter "bibliotheque statique introuvable dans $PREFIXE/lib"
fi

{
   echo
   echo "Question 1 - APRES installation, contenu de $PREFIXE :"
   lister "$PREFIXE"
   echo "Contenu de $PREFIXE/lib :"
   lister "$PREFIXE/lib"
   echo "Contenu de $PREFIXE/include/CLHEP :"
   lister "$PREFIXE/include/CLHEP"
   echo "   en-tetes dans include/CLHEP/Random :" \
        "$(ls "$PREFIXE/include/CLHEP/Random" | wc -l | tr -d ' ') fichiers"
   echo
   echo "Question 3 - ar -t $(basename "$BIBLIOTHEQUE") :" \
        "$(ar -t "$BIBLIOTHEQUE" | grep -c '\.o$') fichiers objets, dont"
   ar -t "$BIBLIOTHEQUE" | grep -i "twist" | sed 's/^/   /'
} >> "$JOURNAL"

# ---- 4) Les tests fournis avec le paquet --------------------------------
echo "4/4 Tests du paquet (make check)..."

if make check > make_check.log 2>&1; then
   bilanTests="reussis"
else
   bilanTests="EN ECHEC, voir $PWD/make_check.log"
fi

{
   echo
   echo "Question 3 - tests fournis avec le paquet (make check) : $bilanTests"
   grep -E "^(PASS|FAIL|XPASS|XFAIL):|tests? (passed|failed)" make_check.log \
      | sed 's/^/   /'
} >> "$JOURNAL"

# ---- Configuration du Makefile du TP ------------------------------------
NOM=$(basename "$BIBLIOTHEQUE" .a)

{
   echo "# Ecrit par install_clhep.sh : emplacement de CLHEP sur cette machine"
   echo "CLHEP_DIR = $PREFIXE"
   echo "CLHEP_LIB = ${NOM#lib}"
} > "$RACINE_TP/config.mk"

cat "$JOURNAL"
echo
echo "Termine : config.mk est ecrit, vous pouvez lancer make puis make essai"
