#include <cmath>
#include <cstdio>
#include "statistiques.h"

// quantile de Student a 95 % pour n - 1 = 9 degres de liberte (10 replicats)
#define T_STUDENT 2.262

// moyenne et intervalle de confiance a 95 % : moyenne +/- t * s / racine(n)
void afficherIC95(const char * nom, double valeurs[], int n)
{
   double somme       = 0.0;
   double sommeCarres = 0.0;
   double moyenne, ecartType, demi;
   int    i;

   for (i = 0; i < n; i++)
      somme = somme + valeurs[i];
   moyenne = somme / n;

   for (i = 0; i < n; i++)
      sommeCarres = sommeCarres + (valeurs[i] - moyenne) * (valeurs[i] - moyenne);
   ecartType = sqrt(sommeCarres / (n - 1));

   demi = T_STUDENT * ecartType / sqrt(n);
   printf("%-22s : %.9f +/- %.9f   IC 95 %% = [%.9f ; %.9f]\n",
          nom, moyenne, demi, moyenne - demi, moyenne + demi);
}
