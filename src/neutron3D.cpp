#include <cstdio>
#include <cstdlib>
#include "neutron.h"

// un seul replicat, lance avec son statut :
//    ./neutron3D status/Status01 > neutron01 &
int main(int argc, char * argv[])
{
   Flux      flux;
   Bilan     bilan;
   long long nbNeutrons = NB_NEUTRONS;
   double    epaisseur  = EPAISSEUR;

   if (argc < 2)
   {
      fprintf(stderr, "Utilisation : %s fichierStatut [nbNeutrons] "
                      "[epaisseurCm]\n", argv[0]);
      return 1;
   }
   if (argc > 2)
      nbNeutrons = atoll(argv[2]);
   if (argc > 3)
      epaisseur = atof(argv[3]);
   if (nbNeutrons <= 0 || epaisseur <= 0.0)
   {
      fprintf(stderr, "Erreur : le nombre de neutrons et l'epaisseur "
                      "doivent etre positifs\n");
      return 1;
   }

   Plaque eau = { SIGMA_ABSORPTION, SIGMA_DIFFUSION, epaisseur };

   ouvrirFlux(flux, argv[1]);
   bilan = simulerReplicat(flux, eau, nbNeutrons);
   ecrireBilan(stdout, bilan);

   // sequence splitting : on ne doit pas deborder sur le bloc suivant
   if (flux.nbTirages > TAILLE_BLOC)
   {
      fprintf(stderr, "Erreur : %lld tirages, le bloc de %lld nombres est "
                      "depasse (recouvrement)\n", flux.nbTirages, TAILLE_BLOC);
      return 2;
   }
   return 0;
}
