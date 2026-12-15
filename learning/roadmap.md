# Roadmap

One model at a time. Each model gets a folder in [`models/`](../models/) and a study guide
in this folder. Tick a box when it's done.

## 01 · NCA of theophylline (PKNCA)
- [x] Scripts moved into `models/01-theophylline-nca/`
- [x] Study guide: `learning/01-theophylline-nca-guide.md`
- [x] Run the scripts and commit `output/`
- [x] Every number in the guide checked against the code output
- [x] Visitor README: key results and main figure filled in
- [ ] Answer Q1–Q9 and write up `report.qmd`
- **Data:** `Theoph` (built into R): 12 subjects, single oral dose
- **Learn:** Cmax, Tmax, AUC (trapezoidal rule), λz and half-life, CL/F, Vz/F

## 02 · Simulating PK profiles (rxode2)
- [ ] Write a one-compartment oral model as ODEs
- [ ] Simulate single and multiple doses; compare with the theophylline data
- [ ] Explore how changing ka, CL and V reshapes the curve
- **Learn:** compartments, differential equations, steady state, accumulation

## 03 · Population PK of theophylline (nlmixr2)
- [ ] Fit a one-compartment model to `theo_sd` (from `nlmixr2data`)
- [ ] Goodness-of-fit plots and a visual predictive check (VPC)
- [ ] Compare the model's estimates with the NCA results from 01
- **Learn:** fixed vs random effects, between-subject variability, residual error, FOCEi/SAEM

## 04 · Reproducing a published popPK tutorial
- [ ] Choose the paper (candidate: Fidler et al. 2019, *CPT: Pharmacometrics & Systems Pharmacology*, nlmixr tutorial)
- [ ] Reproduce its key tables and figures with open data
- [ ] Note where my results match or differ, and why
- **Learn:** reading popPK papers, covariate models, reproducibility

## 05 · Dosing simulation from a published model
- [ ] Choose a published popPK model with all its parameters reported
- [ ] Rebuild it in rxode2 and simulate dosing regimens
- [ ] Find the regimen that best hits a target exposure
- **Learn:** therapeutic windows, probability of target attainment, regimen design

## 06 · Interactive Shiny dosing app
- [ ] Wrap the model from 05 in a Shiny app (dose, interval, weight as inputs)
- [ ] Show the concentration-time curve and the target range live
- [ ] Deploy for free (e.g. shinyapps.io free tier) and link it from the front page
- **Learn:** Shiny basics, reactive programming, communicating models to clinicians
