#ifndef NEUTRON_H
#define NEUTRON_H

#include <cstdio>
#include "flux.h"

// eau, neutrons thermiques (ordres de grandeur, en cm-1)
#define SIGMA_ABSORPTION 0.0222
#define SIGMA_DIFFUSION  3.443

#define EPAISSEUR   5.0                // cm
#define NB_NEUTRONS 1000000LL          // neutrons par replicat

// plaque infinie en y et z, d'epaisseur finie en x
struct Plaque
{
   double sigmaAbsorption;
   double sigmaDiffusion;
   double epaisseur;
};

// les compteurs d'un replicat
struct Bilan
{
   long long nbNeutrons;
   long long nbReflechis;              // ressortis par la face d'entree
   long long nbAbsorbes;
   long long nbTransmis;               // ressortis par l'autre face
   long long nbCollisions;
   double    sommeEcarts;              // ecarts a l'axe des transmis
   long long nbTirages;
};

void  initBilan(Bilan & bilan);
void  simulerNeutron(Flux & flux, Plaque plaque, Bilan & bilan, bool trace);
Bilan simulerReplicat(Flux & flux, Plaque plaque, long long nbNeutrons);
void  ecrireBilan(FILE * f, Bilan bilan);

#endif
