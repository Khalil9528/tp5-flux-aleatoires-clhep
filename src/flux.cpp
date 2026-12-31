#include <cstdio>
#include <cstdlib>
#include "flux.h"

// restoreStatus ne dit rien si le fichier n'existe pas : on verifie avant
void ouvrirFlux(Flux & flux, const char * fichierStatut)
{
   FILE * f = fopen(fichierStatut, "r");

   if (f == NULL)
   {
      fprintf(stderr, "Erreur : fichier de statut illisible : %s\n",
              fichierStatut);
      exit(1);
   }
   fclose(f);

   flux.mt.restoreStatus(fichierStatut);
   flux.nbTirages = 0;
}

// nom du statut numero i : dossier/Status01... (nom : 200 caracteres)
void nomStatut(char * nom, const char * dossier, int numero)
{
   snprintf(nom, 200, "%s/Status%02d", dossier, numero);
}
