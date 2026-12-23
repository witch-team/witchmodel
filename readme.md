# WITCH 6.0-ScenarioMIP

WITCH (World Induced Technical Change Hybrid) is a global integrated assessment model. It connects the economy, the energy technologies and the climate. The model represents 17 world regions. Each region decides its investments over the century, and the regions interact through markets and through the climate.

This release is the version of WITCH that produced the WITCH scenarios for ScenarioMIP, the scenario protocol of CMIP7. Use it to run these scenarios again.

More information about the model is at https://www.witchmodel.org.

## Contents of this release

The release holds the model code and the commands that run the ScenarioMIP scenarios.

| Path | Content |
|------|---------|
| `run_witch.gms` | entry point of a run |
| `algorithm.gms`, `algo/` | solution loop and convergence |
| `modules.gms`, `modules/` | the modules of the model |
| `tools/globiom/` | link to the land-use data from GLOBIOM |
| `Makefile` | commands for the ScenarioMIP runs |

The release holds only the modules that the ScenarioMIP protocol uses. It has no code that prepares the input data and no code that converts the results to other formats. The processed input data are in a separate zip file.

## Requirements

- GAMS, version 38 to 40, with a license for the CONOPT solver.
- R, with the packages listed below. Each run calls R for the land-use link.
- GNU make.
- A machine with 18 cores is recommended. A run solves the 17 regions in parallel.

Install the R packages with these commands in R:

```r
install.packages(c("remotes", "data.table", "RSQLite", "stringr",
                   "docopt", "here"))
remotes::install_github("witch-team/witchtools")
remotes::install_github("lolow/gdxtools")
```

The commands `gams` and `Rscript` must be in your `PATH`.

## Setup

1. Get the code.

   ```sh
   git clone https://github.com/witch-team/witchmodel.git
   cd witchmodel
   ```

2. Download `witch-60-scenariomip-data.zip` from the release page: https://github.com/witch-team/witchmodel/releases

3. Unzip the file in the model folder.

   ```sh
   unzip witch-60-scenariomip-data.zip
   ```

After this step, the file `data_witch17/n.inc` exists.

## Run the scenarios

Run one scenario with `make` and the name of its target:

```sh
make ssp2_M
```

`make` runs the scenario and each run that the scenario needs. Run all 11 scenarios with this command:

```sh
make scenmip
```

The scenarios are these:

| Scenario | Description | Targets |
|----------|-------------|---------|
| H | High | `ssp2_H`, `ssp5_H` |
| HL | High-to-Low | `ssp5_HL` |
| M | Medium, current policies | `ssp2_M` |
| ML | Medium-to-Low | `ssp2_ML` |
| L | Low, likely below 2°C | `ssp1_L`, `ssp2_L` |
| LN | Low-to-Negative, high overshoot | `ssp1_LN`, `ssp2_LN` |
| VL | Very Low, low overshoot | `ssp1_VL`, `ssp2_VL` |

The first part of a target name is the socioeconomic pathway (SSP1, SSP2 or SSP5).

### Order of the runs

A scenario starts from the results of other runs. `make` applies this order:

1. Calibration of SSP2 (`make calib`).
2. Baseline of SSP2 (`make bau`).
3. Calibration and baseline of the other SSPs (`make bau_ssp1`, for example).
4. Current policies for SSP2 (`make curpol`).
5. Scenario M.
6. The other scenarios.

On a machine with 16 cores, the SSP2 calibration and baseline took 5 minutes each. The current-policies run and scenario M took 17 and 13 minutes.

### Run on a cluster

To send each run to a job scheduler, set `RUN` to the submission command. The command must wait for the end of the job.

```sh
make ssp2_M RUN="srun -c 18"
```

### Run without make

Each run is one GAMS call. This call runs scenario L for SSP2:

```sh
gams run_witch.gms gdxcompress=1 --policy=scenmip --scen=L --baseline=ssp2
```

The runs that the scenario needs must exist first. To see the calls and their order, use `make -n ssp2_L`.

## Results

Each run writes these files in the model folder:

| File | Content |
|------|---------|
| `results_<ssp>_<scenario>.gdx` | all variables and parameters of the run |
| `<ssp>_<scenario>.lst` | the GAMS listing of the run |

The calibration runs write their results in `data_witch17/`.

To delete the results of the runs, use `make clean`. To delete also the calibration, use `make clean_all`.

## Citation

To cite this version of the model, use the information in `CITATION.cff`.

## License

WITCH is under the Apache License, version 2.0. The file `LICENSE` holds the full text.

## Contact

Write to info@witchmodel.org. The documentation of the model is at https://www.witchmodel.org/documentation.
