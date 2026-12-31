#include <cstdio>
#include <cstdlib>
#include "sphere.h"

// un seul replicat, lance avec son statut :
//    ./sim3DSphere status/Status01 > approxS3D01 &
int main(int argc, char * argv[])
{
   Flux      flux;
   long long nbPoints = NB_POINTS;

   if (argc < 2)
   {
      fprintf(stderr, "Utilisation : %s fichierStatut [nbPoints]\n", argv[0]);
      return 1;
   }
   if (argc > 2)
      nbPoints = atoll(argv[2]);
   if (nbPoints <= 0)
   {
      fprintf(stderr, "Erreur : le nombre de points doit etre positif\n");
      return 1;
   }

   ouvrirFlux(flux, argv[1]);
   printf("%.12f\n", volumeSphere(flux, nbPoints));

   // sequence splitting : on ne doit pas deborder sur le bloc suivant
   if (flux.nbTirages > TAILLE_BLOC)
   {
      fprintf(stderr, "Erreur : %lld tirages, le bloc de %lld nombres est "
                      "depasse (recouvrement)\n", flux.nbTirages, TAILLE_BLOC);
      return 2;
   }
   return 0;
}
