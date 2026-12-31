#include <cstdio>
#include <cstdlib>
#include "flux.h"

int main(int argc, char * argv[])
{
   CLHEP::MTwistEngine mt;             // toujours le meme etat de depart
   const char *        dossier    = "status";
   long long           tailleBloc = TAILLE_BLOC;
   long long           k;
   char                nom[200];
   FILE *              f;
   int                 i;

   if (argc > 1)
      dossier = argv[1];
   if (argc > 2)
      tailleBloc = atoll(argv[2]);
   if (tailleBloc <= 0)
   {
      fprintf(stderr, "Erreur : la taille d'un bloc doit etre positive\n");
      return 1;
   }

   for (i = 1; i <= NB_REPLICATS; i++)
   {
      nomStatut(nom, dossier, i);
      mt.saveStatus(nom);

      // saveStatus ne signale pas les erreurs : on verifie le fichier
      f = fopen(nom, "r");
      if (f == NULL)
      {
         fprintf(stderr, "Erreur : impossible d'ecrire %s "
                         "(le dossier existe-t-il ?)\n", nom);
         return 1;
      }
      fclose(f);
      printf("%s : statut apres %lld tirages\n", nom, (i - 1) * tailleBloc);

      // on avance d'un bloc (inutile apres le dernier statut)
      if (i < NB_REPLICATS)
         for (k = 0; k < tailleBloc; k++)
            mt.flat();
   }
   return 0;
}
