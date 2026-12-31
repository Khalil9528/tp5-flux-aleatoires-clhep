#include <cstdio>
#include <cstdlib>
#include "sphere.h"
#include "statistiques.h"

int main(int argc, char * argv[])
{
   Flux      flux;
   double    volumes[NB_REPLICATS];
   long long nbPoints = NB_POINTS;
   char      nom[200];
   FILE *    f;
   int       i;

   if (argc < 3)
   {
      fprintf(stderr, "Utilisation : %s dossierStatuts dossierSortie "
                      "[nbPoints]\n", argv[0]);
      return 1;
   }
   if (argc > 3)
      nbPoints = atoll(argv[3]);
   if (nbPoints <= 0)
   {
      fprintf(stderr, "Erreur : le nombre de points doit etre positif\n");
      return 1;
   }

   // un seul flux qui part du 1er statut : les replicats se suivent
   nomStatut(nom, argv[1], 1);
   ouvrirFlux(flux, nom);

   for (i = 0; i < NB_REPLICATS; i++)
   {
      volumes[i] = volumeSphere(flux, nbPoints);
      printf("Replicat %02d : %.12f   (%lld tirages depuis le debut)\n",
             i + 1, volumes[i], flux.nbTirages);

      // un fichier par replicat, pour le comparer a la version parallele
      snprintf(nom, sizeof(nom), "%s/approxS3D%02d", argv[2], i + 1);
      f = fopen(nom, "w");
      if (f == NULL)
      {
         fprintf(stderr, "Erreur : impossible d'ecrire %s\n", nom);
         return 1;
      }
      fprintf(f, "%.12f\n", volumes[i]);
      fclose(f);
   }

   printf("\nVolume exact (4 pi / 3) : %.9f\n", VOLUME_EXACT);
   afficherIC95("Volume estime", volumes, NB_REPLICATS);
   return 0;
}
