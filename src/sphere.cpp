#include "sphere.h"

// points tires dans le cube [0,1]^3 : on voit 1/8 de la sphere de rayon 1
double volumeSphere(Flux & flux, long long nbPoints)
{
   long long dedans = 0;
   long long i;
   double    x, y, z;

   for (i = 0; i < nbPoints; i++)
   {
      x = tirer(flux);
      y = tirer(flux);
      z = tirer(flux);
      if (x * x + y * y + z * z <= 1.0)
         dedans++;
   }
   return 8.0 * (double) dedans / (double) nbPoints;
}
