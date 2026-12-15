# Pharmacometrics Portfolio

I've been a software engineer for 3 years and am now completing a Bachelor of Pharmacy
(BPharm). This repository is where the two meet: pharmacometric models built in R, from
non-compartmental analysis to population PK and model-informed dosing. Each model answers
one clear question and is reproducible from start to finish, with free, open-source tools
and open datasets.

## Models

| # | Model | What it does | Tools | Status |
|---|-------|--------------|-------|--------|
| 01 | [Theophylline NCA](models/01-theophylline-nca/) | Non-compartmental analysis (Cmax, Tmax, AUC, half-life) of oral theophylline in 12 subjects | R, tidyverse, PKNCA | 🚧 In progress |

<!-- Preview figures, one per model. Un-comment once the scripts have been run and output/ is committed:
<a href="models/01-theophylline-nca/"><img src="models/01-theophylline-nca/output/figures/profiles_linear.png" width="320" alt="Theophylline concentration-time profiles"></a>
-->

Each model folder is self-contained: open its `.Rproj` in RStudio and run the scripts in
`R/` in numbered order. Results are committed in `output/`.

## Learning notes

My detailed study guides and the plan for upcoming models are in [`learning/`](learning/)
(see the [roadmap](learning/roadmap.md)).

## Contact

- Name: _[Your Name]_
- Email: _[your.email@example.com]_
- LinkedIn: _[linkedin.com/in/your-profile]_
- GitHub: _[@your-username]_
