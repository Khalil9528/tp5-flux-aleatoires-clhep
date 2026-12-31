#!/bin/bash
# ----------------------------------------------------------------------
# generer_pdf.sh
#
# TP5 - Fabrique rapport/Rapport_TP5.pdf a partir de rapport/rapport.html
# avec Google Chrome (ou Chromium) lance sans interface graphique.
#
# Sans Chrome : ouvrir rapport.html dans un navigateur, puis choisir
# Imprimer > Enregistrer au format PDF (sans en-tetes ni pieds de page).
#
# Utilisation : rapport/generer_pdf.sh
# ----------------------------------------------------------------------

cd "$(dirname "$0")" || exit 1

SOURCE=rapport.html
SORTIE=Rapport_TP5.pdf

# Recherche du navigateur
NAVIGATEUR=""
for candidat in \
   "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" \
   "/Applications/Chromium.app/Contents/MacOS/Chromium" \
   "$(command -v google-chrome)" \
   "$(command -v chromium)" \
   "$(command -v chromium-browser)"; do
   if [ -n "$candidat" ] && [ -x "$candidat" ]; then
      NAVIGATEUR=$candidat
      break
   fi
done

if [ -z "$NAVIGATEUR" ]; then
   echo "Chrome introuvable : ouvrir $SOURCE et imprimer en PDF" >&2
   exit 1
fi

# L'adresse du fichier : les espaces du chemin deviennent %20
ADRESSE="file://$(echo "$PWD/$SOURCE" | sed 's/ /%20/g')"

# Profil temporaire pour ne pas gener un Chrome deja ouvert
PROFIL=$(mktemp -d)

"$NAVIGATEUR" --headless=new --disable-gpu --no-first-run \
   --user-data-dir="$PROFIL" --no-pdf-header-footer \
   --print-to-pdf="$PWD/$SORTIE" "$ADRESSE" 2> /dev/null

rm -rf "$PROFIL"

if [ -f "$SORTIE" ]; then
   echo "$SORTIE est a jour"
else
   echo "Erreur : $SORTIE n'a pas ete cree" >&2
   exit 1
fi
