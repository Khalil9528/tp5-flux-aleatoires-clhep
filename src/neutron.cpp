#include <cmath>
#include "neutron.h"

#define PI 3.14159265358979323846

void initBilan(Bilan & bilan)
{
   bilan.nbNeutrons   = 0;
   bilan.nbReflechis  = 0;
   bilan.nbAbsorbes   = 0;
   bilan.nbTransmis   = 0;
   bilan.nbCollisions = 0;
   bilan.sommeEcarts  = 0.0;
   bilan.nbTirages    = 0;
}

// suit un neutron qui entre en (0, 0, 0) perpendiculairement a la plaque,
// jusqu'a ce qu'il soit absorbe ou qu'il sorte de la plaque
void simulerNeutron(Flux & flux, Plaque plaque, Bilan & bilan, bool trace)
{
   double    sigmaTotale     = plaque.sigmaAbsorption + plaque.sigmaDiffusion;
   double    probaAbsorption = plaque.sigmaAbsorption / sigmaTotale;
   double    x = 0.0, y = 0.0, z = 0.0;           // position
   double    dx = 1.0, dy = 0.0, dz = 0.0;        // direction
   double    xAvant, yAvant, zAvant, distance, fraction, ySortie, zSortie;
   double    cosTheta, sinTheta, phi;
   long long nbCollisions = 0;
   bool      enVol        = true;

   while (enVol)
   {
      // distance jusqu'a la collision : loi exponentielle par inversion
      distance = -log(tirer(flux)) / sigmaTotale;

      xAvant = x;
      yAvant = y;
      zAvant = z;
      x += distance * dx;
      y += distance * dy;
      z += distance * dz;

      if (x < 0.0)
      {
         bilan.nbReflechis++;
         enVol = false;
         if (trace)
            printf("   sortie par la face d'entree : REFLECHI\n");
      }
      else if (x > plaque.epaisseur)
      {
         // point ou le trajet coupe la face x = epaisseur
         fraction = (plaque.epaisseur - xAvant) / (x - xAvant);
         ySortie  = yAvant + fraction * (y - yAvant);
         zSortie  = zAvant + fraction * (z - zAvant);

         bilan.nbTransmis++;
         bilan.sommeEcarts += sqrt(ySortie * ySortie + zSortie * zSortie);
         enVol = false;
         if (trace)
            printf("   sortie par l'autre face en (%.3f, %.3f, %.3f)"
                   " : TRANSMIS\n", plaque.epaisseur, ySortie, zSortie);
      }
      else
      {
         nbCollisions++;
         if (tirer(flux) < probaAbsorption)
         {
            bilan.nbAbsorbes++;
            enVol = false;
            if (trace)
               printf("   collision %lld en (%.3f, %.3f, %.3f) : ABSORBE\n",
                      nbCollisions, x, y, z);
         }
         else
         {
            // diffusion isotrope : direction uniforme sur la sphere
            cosTheta = 2.0 * tirer(flux) - 1.0;
            sinTheta = sqrt(1.0 - cosTheta * cosTheta);
            phi      = 2.0 * PI * tirer(flux);
            dx = cosTheta;
            dy = sinTheta * cos(phi);
            dz = sinTheta * sin(phi);
            if (trace)
               printf("   collision %lld en (%.3f, %.3f, %.3f) : diffusion\n",
                      nbCollisions, x, y, z);
         }
      }
   }
   bilan.nbNeutrons++;
   bilan.nbCollisions += nbCollisions;
}

Bilan simulerReplicat(Flux & flux, Plaque plaque, long long nbNeutrons)
{
   Bilan     bilan;
   long long tiragesAvant = flux.nbTirages;
   long long i;

   initBilan(bilan);
   for (i = 0; i < nbNeutrons; i++)
      simulerNeutron(flux, plaque, bilan, false);
   bilan.nbTirages = flux.nbTirages - tiragesAvant;
   return bilan;
}

// une ligne : proportions reflechis, absorbes, transmis, collisions par
// neutron, ecart moyen des transmis (cm), nombre de tirages
void ecrireBilan(FILE * f, Bilan bilan)
{
   double nb         = (double) bilan.nbNeutrons;
   double ecartMoyen = 0.0;

   if (bilan.nbTransmis > 0)
      ecartMoyen = bilan.sommeEcarts / (double) bilan.nbTransmis;

   fprintf(f, "%.9f %.9f %.9f %.9f %.9f %lld\n",
           bilan.nbReflechis / nb, bilan.nbAbsorbes / nb,
           bilan.nbTransmis / nb, bilan.nbCollisions / nb,
           ecartMoyen, bilan.nbTirages);
}
