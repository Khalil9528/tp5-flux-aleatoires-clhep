#ifndef FLUX_H
#define FLUX_H

#include "CLHEP/Random/MTwistEngine.h"

#define NB_REPLICATS 10
#define TAILLE_BLOC  3000000000LL    // tirages entre deux statuts

// un flux aleatoire : le Mersenne Twister de CLHEP + le nombre de tirages
struct Flux
{
   CLHEP::MTwistEngine mt;
   long long           nbTirages;
};

void ouvrirFlux(Flux & flux, const char * fichierStatut);
void nomStatut(char * nom, const char * dossier, int numero);

// un nombre uniforme entre 0 et 1
inline double tirer(Flux & flux)
{
   flux.nbTirages++;
   return flux.mt.flat();
}

#endif
