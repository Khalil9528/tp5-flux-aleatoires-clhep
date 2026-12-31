#include <cstdio>
#include <cstdlib>
#include <thread>
#include <vector>
#include "neutron.h"
#include "statistiques.h"

// le thread numero t fait les replicats t, t + nbThreads, t + 2 nbThreads...
// chaque replicat a son propre flux : les threads ne partagent rien
void traiterReplicats(int t, int nbThreads, Flux * flux, Plaque plaque,
                      long long nbNeutrons, Bilan * bilans)
{
   int i;

   for (i = t; i < NB_REPLICATS; i += nbThreads)
      bilans[i] = simulerReplicat(flux[i], plaque, nbNeutrons);
}

int main(int argc, char * argv[])
{
   Flux      flux[NB_REPLICATS];
   Bilan     bilans[NB_REPLICATS];
   double    reflechis[NB_REPLICATS], absorbes[NB_REPLICATS];
   double    transmis[NB_REPLICATS];
   long long nbNeutrons = NB_NEUTRONS;
   double    epaisseur  = EPAISSEUR;
   int       nbThreads, i, t;
   int       deborde = 0;
   char      nom[200];
   FILE *    f;

   if (argc < 4)
   {
      fprintf(stderr, "Utilisation : %s dossierStatuts dossierSortie "
                      "nbThreads [nbNeutrons] [epaisseurCm]\n", argv[0]);
      return 1;
   }
   nbThreads = atoi(argv[3]);
   if (argc > 4)
      nbNeutrons = atoll(argv[4]);
   if (argc > 5)
      epaisseur = atof(argv[5]);
   if (nbThreads < 1 || nbThreads > NB_REPLICATS
       || nbNeutrons <= 0 || epaisseur <= 0.0)
   {
      fprintf(stderr, "Erreur : il faut 1 a %d threads, un nombre de "
                      "neutrons et une epaisseur positifs\n", NB_REPLICATS);
      return 1;
   }

   Plaque eau = { SIGMA_ABSORPTION, SIGMA_DIFFUSION, epaisseur };

   // le replicat i part du statut i
   for (i = 0; i < NB_REPLICATS; i++)
   {
      nomStatut(nom, argv[1], i + 1);
      ouvrirFlux(flux[i], nom);
   }

   if (nbThreads == 1)
      traiterReplicats(0, 1, flux, eau, nbNeutrons, bilans);
   else
   {
      std::vector<std::thread> threads;
      for (t = 0; t < nbThreads; t++)
         threads.push_back(std::thread(traiterReplicats, t, nbThreads, flux,
                                       eau, nbNeutrons, bilans));
      for (t = 0; t < nbThreads; t++)
         threads[t].join();            // on attend la fin de chaque thread
   }

   for (i = 0; i < NB_REPLICATS; i++)
   {
      reflechis[i] = (double) bilans[i].nbReflechis / bilans[i].nbNeutrons;
      absorbes[i]  = (double) bilans[i].nbAbsorbes / bilans[i].nbNeutrons;
      transmis[i]  = (double) bilans[i].nbTransmis / bilans[i].nbNeutrons;

      printf("Replicat %02d : ", i + 1);
      ecrireBilan(stdout, bilans[i]);

      snprintf(nom, sizeof(nom), "%s/neutron%02d", argv[2], i + 1);
      f = fopen(nom, "w");
      if (f == NULL)
      {
         fprintf(stderr, "Erreur : impossible d'ecrire %s\n", nom);
         return 1;
      }
      ecrireBilan(f, bilans[i]);
      fclose(f);

      if (flux[i].nbTirages > TAILLE_BLOC)
         deborde = 1;
   }

   printf("\nPlaque d'eau de %.2f cm, %lld neutrons par replicat\n",
          epaisseur, nbNeutrons);
   afficherIC95("Proportion reflechie", reflechis, NB_REPLICATS);
   afficherIC95("Proportion absorbee", absorbes, NB_REPLICATS);
   afficherIC95("Proportion transmise", transmis, NB_REPLICATS);

   if (deborde)
   {
      fprintf(stderr, "Erreur : un replicat a depasse son bloc de %lld "
                      "nombres (recouvrement)\n", TAILLE_BLOC);
      return 2;
   }
   return 0;
}
