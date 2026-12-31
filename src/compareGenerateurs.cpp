#include <cstdio>
#include <cstdlib>
#include "CLHEP/Random/MTwistEngine.h"
#include "CLHEP/Random/RanecuEngine.h"
#include "CLHEP/Random/JamesRandom.h"
#include "flux.h"
#include "statistiques.h"

#define NB_POINTS_COMPARAISON 100000000LL     // 3 tirages par point

// meme calcul que sphere.cpp, mais avec n'importe quel generateur CLHEP
// (flat() est une methode virtuelle de HepRandomEngine)
double volumeSphere(CLHEP::HepRandomEngine & generateur, long long nbPoints)
{
   long long dedans = 0;
   long long i;
   double    x, y, z;

   for (i = 0; i < nbPoints; i++)
   {
      x = generateur.flat();
      y = generateur.flat();
      z = generateur.flat();
      if (x * x + y * y + z * z <= 1.0)
         dedans++;
   }
   return 8.0 * (double) dedans / (double) nbPoints;
}

// 10 replicats a la suite sur le meme generateur, puis l'IC a 95 %
void comparer(const char * nom, CLHEP::HepRandomEngine & generateur,
              long long nbPoints)
{
   double volumes[NB_REPLICATS];
   int    i;

   for (i = 0; i < NB_REPLICATS; i++)
      volumes[i] = volumeSphere(generateur, nbPoints);
   afficherIC95(nom, volumes, NB_REPLICATS);
}

// conseil de Coddington : refaire la simulation avec au moins
// deux generateurs differents et comparer les resultats
int main(int argc, char * argv[])
{
   CLHEP::MTwistEngine   mt;
   CLHEP::RanecuEngine   ranecu;
   CLHEP::HepJamesRandom james;
   long long             nbPoints = NB_POINTS_COMPARAISON;

   if (argc > 1)
      nbPoints = atoll(argv[1]);
   if (nbPoints <= 0)
   {
      fprintf(stderr, "Erreur : le nombre de points doit etre positif\n");
      return 1;
   }

   printf("Volume de la sphere, %d replicats de %lld points\n",
          NB_REPLICATS, nbPoints);
   printf("Volume exact (4 pi / 3) : %.9f\n\n", 4.18879020478639098);
   comparer("MTwistEngine", mt, nbPoints);
   comparer("RanecuEngine", ranecu, nbPoints);
   comparer("HepJamesRandom", james, nbPoints);
   return 0;
}
