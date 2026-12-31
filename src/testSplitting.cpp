#include <cstdio>
#include "CLHEP/Random/MTwistEngine.h"

#define NB_STATUTS 5
#define NB_TIRAGES 10

int main(int argc, char * argv[])
{
   CLHEP::MTwistEngine mt;
   CLHEP::MTwistEngine autreMt;
   double              tirages[NB_STATUTS][NB_TIRAGES];
   double              nombre;
   const char *        dossier = ".";
   char                nom[200];
   int                 i, j;
   int                 nbDifferents = 0;

   if (argc > 1)
      dossier = argv[1];

   // 1 - on sauve un statut, puis on tire 10 nombres, et ainsi de suite
   printf("Phase 1 : sauvegarde de %d statuts separes par %d tirages\n",
          NB_STATUTS, NB_TIRAGES);
   for (i = 0; i < NB_STATUTS; i++)
   {
      snprintf(nom, sizeof(nom), "%s/status%d", dossier, i + 1);
      mt.saveStatus(nom);
      printf("status%d :", i + 1);
      for (j = 0; j < NB_TIRAGES; j++)
      {
         tirages[i][j] = mt.flat();
         printf(" %f", tirages[i][j]);
      }
      printf("\n");
   }

   // 2 - un autre generateur relit les statuts (dans l'ordre inverse)
   printf("Phase 2 : restauration des statuts dans l'ordre inverse\n");
   for (i = NB_STATUTS - 1; i >= 0; i--)
   {
      snprintf(nom, sizeof(nom), "%s/status%d", dossier, i + 1);
      autreMt.restoreStatus(nom);
      printf("status%d :", i + 1);
      int identique = 1;
      for (j = 0; j < NB_TIRAGES; j++)
      {
         nombre = autreMt.flat();
         printf(" %f", nombre);
         if (nombre != tirages[i][j])
            identique = 0;
      }
      if (identique)
         printf("  -> identique\n");
      else
      {
         printf("  -> DIFFERENT\n");
         nbDifferents++;
      }
   }

   if (nbDifferents == 0)
   {
      printf("OK : les sous-sequences sont toutes retrouvees\n");
      return 0;
   }
   printf("ERREUR : au moins une sous-sequence est differente\n");
   return 1;
}
