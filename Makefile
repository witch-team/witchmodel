# WITCH 6.0-ScenarioMIP: run the ScenarioMIP (CMIP7) scenarios
#
# Usage:
#   make ssp2_M        one scenario, with all the runs that it needs
#   make scenmip       the 11 scenarios
#   make bau           the SSP2 baseline only
#   make clean         delete the results of the runs
#
# Each run uses one process per region (17) plus one. To send each run
# to a job scheduler, set RUN to the submission command. The command
# must wait for the end of the job. Example:
#   make ssp2_M RUN="srun -c 18"
#
# Order of the runs (make applies it):
#   calibration -> baseline -> current policies -> M -> other scenarios

SHELL := /bin/bash

# Region mapping (ScenarioMIP uses witch17 only)
n = witch17

# Prefix of each GAMS call (empty: run on this machine)
RUN ?=

witch_flags = gdxcompress=1 --n=$(n)
witch = $(RUN) gams run_witch.gms $(witch_flags)
scenmip_run = $(witch) --policy=scenmip

datadir = data_$(n)

.PHONY: default data calib bau curpol scenmip clean clean_all
default: bau

#------------------------------------------------------------------------
# Data

# In the public release, the data come from the data zip (see readme.md).
# In the development repository, input/ builds them.
data: $(datadir)/n.inc

$(datadir)/n.inc:
	@if [ -d input ]; then \
	  echo "Rscript input/translate_witch_data.R -n $(n)"; \
	  Rscript input/translate_witch_data.R -n $(n); \
	else \
	  echo "$(datadir) is missing."; \
	  echo "Download the data zip, see readme.md"; \
	  exit 1; \
	fi

#------------------------------------------------------------------------
# Calibration and baseline of each SSP

calib_ssp2 = $(datadir)/results_ssp2_calib.gdx
calib_ssp1 = $(datadir)/results_ssp1_calib.gdx
calib_ssp5 = $(datadir)/results_ssp5_calib.gdx

bau_ssp1 = results_ssp1_bau.gdx
bau_ssp2 = results_ssp2_bau.gdx
bau_ssp5 = results_ssp5_bau.gdx

.PHONY: calib_ssp1 calib_ssp2 calib_ssp5
.PHONY: bau_ssp1 bau_ssp2 bau_ssp5 ssp_bau
calib: calib_ssp2
bau: bau_ssp2
calib_ssp1: $(calib_ssp1)
calib_ssp2: $(calib_ssp2)
calib_ssp5: $(calib_ssp5)
bau_ssp1: $(bau_ssp1)
bau_ssp2: $(bau_ssp2)
bau_ssp5: $(bau_ssp5)
ssp_bau: bau_ssp1 bau_ssp2 bau_ssp5

# SSP2 is calibrated first. The other SSPs start from the SSP2 baseline.
$(calib_ssp2): $(datadir)/n.inc
	$(witch) output=ssp2_calib.lst --calibration=1

$(bau_ssp2): $(calib_ssp2)
	$(witch) output=ssp2_bau.lst

$(calib_ssp1): $(bau_ssp2)
	$(witch) output=ssp1_calib.lst --baseline=ssp1 --calibration=1 --rerun=10

$(calib_ssp5): $(bau_ssp2)
	$(witch) output=ssp5_calib.lst --baseline=ssp5 --calibration=1 --rerun=10

$(bau_ssp1): $(calib_ssp1)
	$(witch) output=ssp1_bau.lst --baseline=ssp1

$(bau_ssp5): $(calib_ssp5)
	$(witch) output=ssp5_bau.lst --baseline=ssp5

#------------------------------------------------------------------------
# Current policies (SSP2), the starting point of scenario M

curpol = results_ssp2_curpol.gdx
curpol: $(curpol)

$(curpol): $(bau_ssp2)
	$(witch) --nameout=ssp2_curpol --pol_current=keep_effort \
	  output=ssp2_curpol.lst --rerun=10 --converged_if_all=feasible

#------------------------------------------------------------------------
# ScenarioMIP scenarios
#
# Each scenario needs the baseline of its SSP and the scenario that
# fixes its first periods (fixgdx in modules/pol_scenmip.gms).

scenarios = ssp2_H ssp5_H \
            ssp2_M \
            ssp5_HL ssp2_ML \
            ssp1_L ssp2_L \
            ssp1_LN ssp2_LN \
            ssp1_VL ssp2_VL

.PHONY: $(scenarios)
$(scenarios): %: results_%.gdx
scenmip: $(scenarios)

# Medium (M): current policies
results_ssp2_M.gdx: $(bau_ssp2) $(curpol)
	$(scenmip_run) --scen=M --baseline=ssp2 output=ssp2_M.lst

# SSP1 version of M: the starting point of ssp1_LN
results_ssp1_M.gdx: $(bau_ssp1) $(curpol)
	$(scenmip_run) --scen=M --baseline=ssp1 output=ssp1_M.lst

# High (H)
results_ssp2_H.gdx: $(bau_ssp2) results_ssp2_M.gdx
	$(scenmip_run) --scen=H --baseline=ssp2 output=ssp2_H.lst

results_ssp5_H.gdx: $(bau_ssp5) results_ssp2_M.gdx
	$(scenmip_run) --scen=H --baseline=ssp5 output=ssp5_H.lst

# High to Low (HL)
results_ssp5_HL.gdx: $(bau_ssp5) results_ssp5_H.gdx
	$(scenmip_run) --scen=HL --baseline=ssp5 output=ssp5_HL.lst

# Medium to Low (ML)
results_ssp2_ML.gdx: $(bau_ssp2) results_ssp2_M.gdx
	$(scenmip_run) --scen=ML --baseline=ssp2 output=ssp2_ML.lst

# Low (L)
results_ssp1_L.gdx: $(bau_ssp1) results_ssp2_M.gdx
	$(scenmip_run) --scen=L --baseline=ssp1 output=ssp1_L.lst

results_ssp2_L.gdx: $(bau_ssp2) results_ssp2_M.gdx
	$(scenmip_run) --scen=L --baseline=ssp2 output=ssp2_L.lst

# Low-to-Negative (LN)
results_ssp1_LN.gdx: $(bau_ssp1) results_ssp1_M.gdx
	$(scenmip_run) --scen=LN --baseline=ssp1 output=ssp1_LN.lst

results_ssp2_LN.gdx: $(bau_ssp2) results_ssp2_M.gdx
	$(scenmip_run) --scen=LN --baseline=ssp2 output=ssp2_LN.lst

# Very Low (VL)
results_ssp1_VL.gdx: $(bau_ssp1) results_ssp2_M.gdx
	$(scenmip_run) --scen=VL --baseline=ssp1 output=ssp1_VL.lst

results_ssp2_VL.gdx: $(bau_ssp2) results_ssp2_M.gdx
	$(scenmip_run) --scen=VL --baseline=ssp2 output=ssp2_VL.lst

#------------------------------------------------------------------------
# Cleaning

# Delete the results of the runs. The calibration stays.
clean:
	rm -rf 225* all_data_temp_*.gdx results_*.gdx errors_*.txt *.lst

# Delete also the calibration results
clean_all: clean
	rm -f $(datadir)/results_*_calib.gdx $(datadir)/data_calib.gdx \
	  $(datadir)/data_tfp_ssp*.gdx
