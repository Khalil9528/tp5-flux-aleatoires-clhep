#include <cmath>
#include <cstdio>
#include "neutron.h"

#define NB_NEUTRONS_TEST 1000000LL

int main(int argc, char * argv[])
{
   Flux   flux;
   Bilan  bilan;
   Plaque eau       = { SIGMA_ABSORPTION, SIGMA_DIFFUSION, EPAISSEUR };
   Plaque absorbant = { SIGMA_ABSORPTION, 0.0, 1.0 / SIGMA_ABSORPTION };
   double attendu, observe, ecartType;
   int    valide, conserve;

   if (argc < 2)
   {
      fprintf(stderr, "Utilisation : %s fichierStatut\n", argv[0]);
      return 1;
   }
   ouvrirFlux(flux, argv[1]);

   // 1 - la trace d'un neutron
   printf("Trajet d'un neutron dans %.1f cm d'eau :\n", eau.epaisseur);
   printf("   entree en (0.000, 0.000, 0.000), direction +x\n");
   initBilan(bilan);
   simulerNeutron(flux, eau, bilan, true);
   printf("   %lld collision(s), %lld nombres aleatoires utilises\n\n",
          bilan.nbCollisions, flux.nbTirages);

   // 2 - sans diffusion, avec une epaisseur 1 / sigma, il doit en passer
   //     exp(-1) ; on accepte 4 ecarts-types d'erreur
   bilan     = simulerReplicat(flux, absorbant, NB_NEUTRONS_TEST);
   attendu   = exp(-1.0);
   observe   = (double) bilan.nbTransmis / (double) bilan.nbNeutrons;
   ecartType = sqrt(attendu * (1.0 - attendu) / (double) bilan.nbNeutrons);
   valide    = fabs(observe - attendu) < 4.0 * ecartType
               && bilan.nbReflechis == 0;
   printf("Validation (absorption seule, %lld neutrons) :\n", bilan.nbNeutrons);
   printf("   proportion transmise attendue exp(-1) = %.6f\n", attendu);
   printf("   proportion transmise observee         = %.6f\n", observe);
   printf("   ecart = %.6f pour une tolerance de %.6f : %s\n",
          fabs(observe - attendu), 4.0 * ecartType, valide ? "OK" : "ERREUR");

   // 3 - dans l'eau, chaque neutron finit d'une seule facon
   bilan    = simulerReplicat(flux, eau, NB_NEUTRONS_TEST);
   conserve = bilan.nbReflechis + bilan.nbAbsorbes + bilan.nbTransmis
              == bilan.nbNeutrons;
   printf("Conservation dans l'eau : %lld + %lld + %lld = %lld : %s\n",
          bilan.nbReflechis, bilan.nbAbsorbes, bilan.nbTransmis,
          bilan.nbNeutrons, conserve ? "OK" : "ERREUR");

   if (valide && conserve)
      return 0;
   return 1;
}
