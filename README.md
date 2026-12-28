# Battery storage sizing for a PV–EV–heat-pump household

This MATLAB study compares nominal stationary battery capacities of 0, 2.5, 5, 7.5 and 10 kWh for one measured household (id01) in the Dingle Peninsula dataset. The household has rooftop PV, EV charging and a heat pump. The model applies one PV-surplus-first dispatch rule to the same screened half-hour record, August–December 2021.

The saved result for 5 kWh is 3,611.8 kWh of grid import, a 2.21% reduction from the no-battery case, and 99.54% modelled PV self-consumption. The highest half-hour import remains 10.597 kW in all five cases. These are results for this record and dispatch rule, not an annual or economic optimum.

## Run

Open the folder in MATLAB and run `src/run_bess_sizing.m`. The script reads the two id01 CSV files in `data/` and writes tables, figures and a MAT workspace in `results/`. It uses `readtable`, `datetime`, `tiledlayout` and `exportgraphics`. The saved CSV, quality check and capacity figure are included for inspection; the example-week figure and MAT workspace are generated when the script runs.

The input tables contain 7,344 half-hour rows and 93 EV charging events. The script selects 6,955 intervals after checking completeness and physical consistency. EV charging is already part of reconstructed household demand, so the events are counted for context and are not added a second time. At each gap in the selected intervals, the simulated battery restarts at 15% state of charge. The power limit is 2.5 kW and round-trip efficiency is 90%.

## Files

| Path | Purpose |
| --- | --- |
| `src/run_bess_sizing.m` | MATLAB capacity sweep, checks, outputs and plots |
| `data/id01_*_MATLAB.csv` | Screened input tables derived from the published dataset |
| `results/BESS_sizing_results.csv` | Saved output table for the five capacities |
| `results/BESS_quality_check.txt` | Saved counts used in the screening check |
| `results/BESS_sizing_comparison.png` | Saved capacity comparison figure |

## Data and limits

The input tables were prepared from the id01 source records of Avgoloupis et al., [Figshare dataset, version 7](https://doi.org/10.6084/m9.figshare.30294478). See [DATA_CREDITS.md](DATA_CREDITS.md) for attribution and transformation details. Results were not rerun in MATLAB while arranging this repository. There is no cost model, tariff optimisation, battery degradation or full-year record. The heat-pump submeter exceeds the reconstructed whole-home demand in 652 retained intervals; it is context, not an added demand series.

The accompanying technical report is being prepared for Zenodo. Add its DOI here once deposited.

No reuse licence has yet been granted for the MATLAB code. The source dataset has its own CC BY 4.0 terms, described in `DATA_CREDITS.md`.
