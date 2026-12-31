#ifndef SPHERE_H
#define SPHERE_H

#include "flux.h"

#define NB_POINTS    1000000000LL      // 3 tirages par point
#define VOLUME_EXACT 4.18879020478639098

double volumeSphere(Flux & flux, long long nbPoints);

#endif
