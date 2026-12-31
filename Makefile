# Makefile du TP5 IDM
# make           : compile les 9 programmes dans bin/
# make essai     : toute la campagne en petit (quelques secondes)
# make campagne  : toutes les mesures du rapport (environ 6 minutes)
# make clean

# config.mk est ecrit par install_clhep.sh (emplacement de CLHEP)
-include config.mk
CLHEP_DIR ?= $(HOME)/CLHEP
CLHEP_LIB ?= CLHEP-Random-2.1.0.0

CXX  = g++
# -ffp-contract=off : pas de FMA, pour avoir les memes resultats partout
OPTIM    = -O2 -ffp-contract=off
CXXFLAGS = -std=c++11 $(OPTIM) -Wall -Wextra -isystem $(CLHEP_DIR)/include
LIBS     = $(CLHEP_DIR)/lib/lib$(CLHEP_LIB).a -pthread
BIN      = bin

all :
	mkdir -p $(BIN)
	$(CXX) $(CXXFLAGS) -o $(BIN)/testRand      src/testRand.cpp $(LIBS)
	$(CXX) $(CXXFLAGS) -o $(BIN)/testSplitting src/testSplitting.cpp $(LIBS)
	$(CXX) $(CXXFLAGS) -o $(BIN)/genStatus     src/genStatus.cpp \
	       src/flux.cpp $(LIBS)
	$(CXX) $(CXXFLAGS) -o $(BIN)/seqSphere     src/seqSphere.cpp \
	       src/sphere.cpp src/flux.cpp src/statistiques.cpp $(LIBS)
	$(CXX) $(CXXFLAGS) -o $(BIN)/sim3DSphere   src/sim3DSphere.cpp \
	       src/sphere.cpp src/flux.cpp $(LIBS)
	$(CXX) $(CXXFLAGS) -o $(BIN)/testNeutron   src/testNeutron.cpp \
	       src/neutron.cpp src/flux.cpp $(LIBS)
	$(CXX) $(CXXFLAGS) -o $(BIN)/neutron3D     src/neutron3D.cpp \
	       src/neutron.cpp src/flux.cpp $(LIBS)
	$(CXX) $(CXXFLAGS) -o $(BIN)/neutronRep    src/neutronRep.cpp \
	       src/neutron.cpp src/flux.cpp src/statistiques.cpp $(LIBS)
	$(CXX) $(CXXFLAGS) -o $(BIN)/compareGenerateurs src/compareGenerateurs.cpp \
	       src/statistiques.cpp $(LIBS)

essai : all
	scripts/campagne.sh essai

campagne : all
	scripts/campagne.sh complet

# utilise par scripts/campagne.sh pour decrire l'environnement
config :
	@echo "CLHEP_DIR    : $(CLHEP_DIR)"
	@echo "CLHEP_LIB    : $(CLHEP_LIB)"
	@echo "Options      : -std=c++11 $(OPTIM)"

clean :
	rm -rf bin build

.PHONY : all essai campagne config clean
