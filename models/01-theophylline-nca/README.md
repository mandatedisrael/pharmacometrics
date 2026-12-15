# 01 · Non-compartmental analysis of theophylline

> **Status:** 🚧 In progress

## Question

How much do peak concentration, total exposure (AUC), half-life and clearance
vary between 12 adults given the same oral dose of theophylline, and does body
weight help explain the differences?

## Data

`Theoph`, built into R: 12 adults, one oral dose each (about 320 mg; 268 mg for one subject),
11 plasma samples over about 25 hours.

## Method

- Exploratory plots of every concentration–time profile, on linear and log scales
- NCA with [PKNCA](https://github.com/billdenney/pknca): Cmax, Tmax, AUClast,
  AUCinf, terminal half-life and apparent clearance (CL/F), using the
  linear-up/log-down trapezoidal rule
- Subject 1 recalculated by hand to check PKNCA, plus a first look at clearance vs body weight

## Key results

Results will appear here after the first full run of the scripts.

<!-- Draft results from an independent check. Confirm each against
     output/tables/ after running the scripts, then un-comment.

- Peak concentrations ranged from 6.4 to 11.4 mg/L, reached at a median of 1.1 h
  (three subjects absorbed slowly and peaked at about 3.5 h).
- Median terminal half-life was 7.9 h (6.3–14.3 h).
- CL/F ranged from 1.5 to 3.9 L/h (CV about 24%), with no clear link to body
  weight (r ≈ 0.17) across this narrow weight range.
- For Subject 1, about 31% of AUCinf was extrapolated (above the usual 20% limit),
  so that subject's AUCinf and CL/F are less reliable.

![Theophylline concentration–time profiles](output/figures/profiles_linear.png)
-->

## How to run

1. Open `01-theophylline-nca.Rproj` in RStudio.
2. Run the scripts in `R/` in order:

| Script | What it does |
|---|---|
| `00_setup.R` | Installs the packages (run once) |
| `01_explore.R` | Saves the data, makes summary tables and profile plots |
| `02_nca.R` | Runs the NCA and saves the result tables |
| `03_check_by_hand.R` | Recalculates Subject 1 by hand to check PKNCA |

3. Optional: render `report.qmd` (click **Render**) for the full write-up.

`R/make_guide_figures.R` only redraws the diagrams for my study notes; it isn't part of the analysis.

**Tools:** R, tidyverse, PKNCA, Quarto
