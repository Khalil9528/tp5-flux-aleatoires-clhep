#include <cstdio>
#include "CLHEP/Random/MTwistEngine.h"

#define NB_TIRAGES 1000000

double moyenneTirages(CLHEP::MTwistEngine & mt, int nb)
{
   double somme = 0.0;
   int    i;

   for (i = 0; i < nb; i++)
      somme = somme + mt.flat();
   return somme / nb;
}

int main()
{
   CLHEP::MTwistEngine mt;
   double              moyenne1, moyenne2;

   mt.saveStatus("MT-Status0");        // statut avant la boucle
   moyenne1 = moyenneTirages(mt, NB_TIRAGES);

   mt.restoreStatus("MT-Status0");     // on revient avant la boucle
   moyenne2 = moyenneTirages(mt, NB_TIRAGES);

   printf("Moyenne de %d tirages          : %.15g\n", NB_TIRAGES, moyenne1);
   printf("Moyenne apres restoreStatus du statut : %.15g\n", moyenne2);

   if (moyenne1 == moyenne2)
   {
      printf("OK : les deux sequences sont identiques\n");
      return 0;
   }
   printf("ERREUR : les deux sequences different\n");
   return 1;
}
