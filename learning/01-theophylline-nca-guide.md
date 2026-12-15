# Learning guide: Model 01 (NCA of theophylline)

This guide assumes you have **never used R** and **never done pharmacometrics**.
It goes with the code in
[`models/01-theophylline-nca/`](../models/01-theophylline-nca/).
The diagrams are drawn from Subject 1's real data (made by
[`R/make_guide_figures.R`](../models/01-theophylline-nca/R/make_guide_figures.R)),
so they match your own results.
Read it alongside the scripts. Don't try to read it all at once. Each part
tells you when to come back.

**Contents**

1. [Before you start: setting up](#1-before-you-start-setting-up)
2. [R in 15 minutes](#2-r-in-15-minutes)
3. [The PK ideas behind NCA](#3-the-pk-ideas-behind-nca)
4. [Walkthrough: 01_explore.R](#4-walkthrough-01_explorer)
5. [Walkthrough: 02_nca.R](#5-walkthrough-02_ncar)
6. [Walkthrough: 03_check_by_hand.R](#6-walkthrough-03_check_by_handr)
7. [Writing the report](#7-writing-the-report)
8. [Saving your work to GitHub](#8-saving-your-work-to-github)
9. [When things go wrong](#9-when-things-go-wrong)
10. [Glossary](#10-glossary)
11. [Model answers](#11-model-answers) (try the questions first!)

---

## 1. Before you start: setting up

You need four things installed on your Mac:

| Tool | What it is | Where to get it |
|---|---|---|
| **R** | The programming language | cran.r-project.org → *Download R for macOS* → choose the **arm64 / Apple Silicon** version |
| **RStudio** | The program you write R in | posit.co → *Download RStudio Desktop* |
| **Xcode Command Line Tools** | Lets R build some packages | Open **Terminal**, type `xcode-select --install`, press Enter |
| **Git** | Tracks versions of your work | Comes with the Xcode tools above |

Then:

1. In Finder, open `pharmacometrics/models/01-theophylline-nca/` and
   double-click **`01-theophylline-nca.Rproj`**. RStudio opens *inside* the
   project, so all file paths just work.
2. In the **Files** pane (bottom right), click `R` → `00_setup.R`.
3. Click the **Source** button (top right of the script). Wait. Installing
   takes a few minutes the first time.

✅ **Checkpoint:** the Console ends with
`All packages installed and loading correctly.`

### The RStudio screen

RStudio is split into four panes:

| Where | Pane | What it's for |
|---|---|---|
| Top left | **Script** | Your code files. You write and edit here. |
| Top right | **Environment** | The objects (data, results) R is holding. |
| Bottom left | **Console** | Where code actually runs and results print. |
| Bottom right | **Files / Plots / Help** | Browse files, view plots, read help pages. |

### How to run code

| Keys | What happens |
|---|---|
| **Cmd + Enter** | Runs the current line (or the lines you've selected) |
| **Cmd + Shift + Enter** | Runs the whole script |

**Tip for learning:** run scripts **line by line** with Cmd + Enter the
first time. After each line, look at what changed in the Console or the
Environment pane. That's how you learn what each line does.

---

## 2. R in 15 minutes

You only need these ideas for this project. Type each example into the
**Console** and press Enter.

### Storing things: `<-`

```r
dose <- 320          # store the number 320 under the name "dose"
dose                 # typing the name shows its value
dose * 2             # use it in a calculation → 640
```

`<-` means "store the result on the right under the name on the left".
Read it as "gets": *dose gets 320*.

### Comments: `#`

Everything after `#` on a line is ignored by R. It's a note for humans.
The scripts are full of them. Read them!

### Vectors: several values in one object

```r
times <- c(0, 1, 2, 4, 8)   # c() means "combine"
times[2]                    # the 2nd value → 1
length(times)               # how many values → 5
max(times)                  # the largest → 8
```

### Functions: `name(inputs)`

A function takes inputs and gives back a result: `max(times)`,
`log(10)`, `mean(c(2, 4, 6))`. To read the help for any function, type
`?max` in the Console.

### Packages: `library()`

Packages add extra functions to R. `install.packages("PKNCA")` downloads
one (once per computer). `library(PKNCA)` switches it on (once per
session, which is why every script starts with `library()` lines).

### Data frames (and tibbles)

A data frame is a table: rows are observations, columns are variables,
just like a spreadsheet. A **tibble** is the tidyverse's slightly nicer
version of a data frame; treat them as the same thing.

```r
head(Theoph)        # first 6 rows of the built-in theophylline data
Theoph$conc         # $ pulls out one column
nrow(Theoph)        # number of rows → 132
```

### The pipe: `|>`

The pipe passes the result of one step into the next. Read it as
**"and then"**:

```r
Theoph |>
  filter(Subject == 1) |>   # keep only Subject 1, and then
  select(Time, conc)        # keep only these two columns
```

Without the pipe you'd write `select(filter(Theoph, Subject == 1), Time, conc)`,
which is harder to read.

### The data verbs used in this project (from dplyr)

| Verb | What it does | Example |
|---|---|---|
| `filter()` | keep rows that match a condition | `filter(conc > 0)` |
| `select()` | keep certain columns | `select(Subject, conc)` |
| `mutate()` | add or change a column | `mutate(DoseMg = Dose * Wt)` |
| `arrange()` | sort rows | `arrange(Subject, Time)` |
| `group_by()` + `summarise()` | calculate something for each group | max conc for each subject |

Note: `==` means "is equal to" (a question), while `<-` stores a value.

### Plots: ggplot2

ggplot builds a plot in layers joined with `+`:

```r
ggplot(Theoph, aes(x = Time, y = conc)) +   # data, and which columns go on which axis
  geom_point() +                            # layer 1: points
  geom_line(aes(group = Subject))           # layer 2: one line per subject
```

`aes()` ("aesthetics") maps columns to parts of the plot: x, y, colour,
group.

👉 **Now go to Part 3** before opening the scripts.

---

## 3. The PK ideas behind NCA

### What is NCA?

**Non-compartmental analysis** describes each person's concentration–time
curve *directly from the measured points*. It doesn't assume the body is
made of compartments, and it doesn't fit equations. It's the first
analysis done in almost every PK study, because it's simple, robust and
needs few assumptions.

(Later, in Model 03, you'll do the opposite: fit a **compartmental
population model**, which can explain *why* people differ and predict
new doses.)

### The shape of an oral PK curve

![Anatomy of an oral PK curve](figures/01_fig1_anatomy.png)

After an oral dose, the concentration **rises** while absorption from the
gut is faster than elimination (blue zone), **peaks** at Cmax, then
**falls** as elimination takes over. Once absorption is finished, only
elimination is left: the **terminal phase** (aqua zone).

### The parameters

**Cmax and Tmax.** The highest measured concentration and the time it
happened. They tell you about the *rate* of absorption and the peak
exposure (important for peak-related side effects). They're read straight
off the data, so they depend on *when you happened to sample*.

**AUC (area under the curve).** The total area under the
concentration–time curve. It measures **total exposure** to the drug: how
much drug the body "saw" over time. Units: concentration × time
(mg·h/L).

- **AUClast:** area from time 0 to the last measured sample
- **AUCinf:** AUClast plus an estimate of the area *after* the last sample,
  out to infinity

**Why AUC matters.** For a drug eliminated by first-order processes:

```math
\text{AUC} = \frac{F \times \text{Dose}}{\text{CL}}
```

So **AUC is inversely proportional to clearance**. Same dose, lower
clearance means higher exposure.

**The terminal phase, λz and half-life.** Once absorption is over, the
concentration falls *exponentially*. On a **log scale**, exponential decline
becomes a **straight line**:

![The terminal phase on a log scale](figures/01_fig4_terminal_phase.png)

- **λz (lambda-z)** is the terminal elimination rate constant: minus the
  slope of that line (units: 1/h).
- **Half-life** is the time for the concentration to halve:

```math
t_{1/2} = \frac{\ln 2}{\lambda_z} \approx \frac{0.693}{\lambda_z}
```

**Clearance: why "CL/F"?** Clearance (CL) is the volume of plasma cleared
of drug per unit time (L/h). It's the single most important PK parameter
for dosing. But after an **oral** dose, we don't know what fraction **F**
(bioavailability) actually reached the blood. So from oral data we can only
calculate:

```math
\frac{\text{CL}}{F} = \frac{\text{Dose}}{\text{AUC}_{\text{inf}}}
```

This is called **apparent oral clearance**. PKNCA calls it `cl.obs`.

### The trapezoidal rule: how AUC is calculated

We only have concentrations at the sampling times, so we can't integrate
a smooth curve. Instead, we split the area into slices between samples and
add them up:

![AUC built from trapezoid slices](figures/01_fig2_auc_trapezoids.png)

Each slice has a flat bottom, two straight sides at the sampling times, and
a straight top joining the two concentrations. That's a trapezoid, and its
area is its **width × average height**:

```math
\text{Area of one slice} = (t_2 - t_1) \times \frac{c_1 + c_2}{2}
```

This **linear trapezoid** is accurate when concentration is rising, but
slightly **overestimates** the area when it's falling exponentially (a
curve dips below a straight line). So for falling slices we use the
**log trapezoid**:

```math
\text{Area of a falling slice} = (t_2 - t_1) \times \frac{c_1 - c_2}{\ln(c_1 / c_2)}
```

Using linear when rising and log when falling is called
**linear-up / log-down**. It's PKNCA's default and widely used.

![Linear vs log trapezoid on a falling slice](figures/01_fig3_linear_vs_log.png)

The orange sliver is the area the straight line wrongly adds. For this one
slice it's about 1.6 mg·h/L, roughly 3%. Small, but it adds up over a whole
profile.

### Extrapolating to infinity

After the last sample, the drug keeps being eliminated. The leftover area
from the last sample to infinity is:

```math
\text{AUC}_{t_{\text{last}} \to \infty} = \frac{C_{\text{last}}}{\lambda_z}
```

So AUCinf = AUClast + Clast / λz. If this extrapolated part is more than
about 20% of AUCinf, the AUCinf estimate is considered unreliable.

![Extrapolating AUC to infinity](figures/01_fig5_extrapolation.png)

Subject 1 eliminates the drug slowly, so a lot of drug is still there at
24 h. The orange tail is 31% of the total, over the 20% limit. You'll meet
this again in Q6.

👉 **Now open `R/01_explore.R`** and follow Part 4.

---

## 4. Walkthrough: `01_explore.R`

**Goal:** understand the data before doing any analysis.
Script: [`models/01-theophylline-nca/R/01_explore.R`](../models/01-theophylline-nca/R/01_explore.R)

### The dataset

`Theoph` is built into R. It comes from a classic study: 12 adults each
swallowed one dose of theophylline (a bronchodilator used in asthma and
COPD), and blood was sampled 11 times over about 25 hours.

### Line by line (the less obvious parts)

```r
dir.create("output/figures", recursive = TRUE, showWarnings = FALSE)
```
Makes the folders for results. `recursive = TRUE` makes `output` too if
it's missing. `showWarnings = FALSE` stops it complaining if they exist.

```r
Subject = as.integer(as.character(Subject))
```
In `Theoph`, Subject is stored as a **factor** (R's type for categories),
and in a strange order. This converts it to a plain whole number. The
`as.character()` step matters: converting a factor straight to a number
gives its internal code, not its label.

```r
DoseMg = Dose * Wt
```
`Dose` in this dataset is **mg per kg**. Multiplying by weight gives the
**total dose in mg**, which is what we need for clearance.

```r
write_csv(theoph, "data/theoph.csv")
```
Saves the cleaned data. The other scripts read this file, so everyone
uses exactly the same data.

```r
group_by(Subject) |> summarise(Wt = first(Wt), ...)
```
For each subject, take the first value of weight and dose (they're the
same on every row for a subject) and count the samples with `n()`.

```r
p_log <- p_linear + filter(theoph, conc > 0) + scale_y_log10()
```
Reuses the first plot but swaps in data without zero concentrations
(adding a data frame to a plot with `+` replaces its data), then puts the
y-axis on a log scale.
Zeros are removed because log(0) is undefined.

### ✅ Checkpoint after running 01

- Console shows **12 subjects**, each with **11 samples**
- Body weight range **54.6 to 86.4 kg**
- Total dose range **268 to 321 mg** (Subject 9 received less than the rest)
- Three PNG files in `output/figures/`. Click them in the Files pane to view.

### ✏️ YOUR TURN

Look at the plots, then write your answers in the *Observations* section
of `report.qmd`:

- **Q1.** Which subject has the highest peak? Which has the lowest?
- **Q2.** Roughly when do most subjects reach their peak?
- **Q3.** Some subjects have a non-zero concentration at Time = 0. Why might that be?
- **Q4.** On the log plot, does the decline look like a straight line? What does that suggest?

Model answers are in [Part 11](#11-model-answers).

---

## 5. Walkthrough: `02_nca.R`

**Goal:** calculate the NCA parameters for every subject.
Script: [`models/01-theophylline-nca/R/02_nca.R`](../models/01-theophylline-nca/R/02_nca.R)

### Telling PKNCA about your data

```r
conc_obj <- PKNCAconc(theoph, conc ~ Time | Subject)
```

The formula `conc ~ Time | Subject` reads as:

> "**concentration** measured over **time**, separately for each **subject**"

- left of `~`: what was measured
- right of `~`: when it was measured
- after `|`: the grouping (one curve per subject)

```r
dose_data <- theoph |> distinct(Subject, DoseMg) |> mutate(Time = 0)
dose_obj  <- PKNCAdose(dose_data, DoseMg ~ Time | Subject)
```
Builds a small table with **one row per subject**: their dose, given at
time 0. `distinct()` removes duplicate rows.

### Choosing what to calculate: `intervals`

```r
intervals <- data.frame(start = 0, end = Inf, cmax = TRUE, ...)
```
This table tells PKNCA: "over the interval from 0 to infinity, calculate
Cmax, Tmax, AUClast, AUCinf, half-life and CL/F". In multiple-dose studies
you'd add rows for different intervals (for example one dosing interval at
steady state).

```r
nca_data <- PKNCAdata(conc_obj, dose_obj, intervals = intervals)
nca_res  <- pk.nca(nca_data)
```
Combines everything, then runs the analysis.

### Reshaping the results: long vs wide

PKNCA returns results in **long** format: one row per subject *per
parameter*. `pivot_wider()` turns it into **wide** format: one row per
subject, one column per parameter, which is easier to read.

![Long vs wide data](figures/01_fig6_long_vs_wide.png)

(`PPTESTCD` = parameter code, `PPORRES` = result; the names come from the
CDISC standard used in regulatory submissions.)

### The summary table

For each parameter: mean, SD, **CV%** (= SD / mean × 100, the
variability *relative* to the average) and median, min and max. CV% lets you
compare variability between parameters with different units.

### ✅ Checkpoint after running 02

`output/tables/nca_by_subject.csv` should show, approximately:

| Subject | Cmax (mg/L) | Tmax (h) | AUClast (mg·h/L) |
|---|---|---|---|
| 1 | 10.50 | 1.12 | 147.2 |
| 5 | 11.40 | 1.00 | 118.2 |
| 6 | 6.44 | 1.15 | 71.7 |

And across all 12 subjects, approximately:

- **Median Tmax** about 1.1 h
- **Half-life** about 6–9 h, except Subject 1, which is much longer (about 14 h)
- **CL/F** about 1.5 to 3.9 L/h

Cmax, Tmax and AUClast should match these exactly. Half-life, AUCinf and
CL/F may differ slightly, depending on which terminal points PKNCA chose.

### ✏️ YOUR TURN

Use `nca_summary.csv`, `nca_by_subject.csv` and the clearance plot, then
write your answers in the *Interpretation* section of `report.qmd`:

- **Q5.** Which parameter varies most between subjects (highest CV%)?
- **Q6.** Look at `adj.r.squared`: is the half-life well estimated for every subject?
- **Q7.** Is there a trend between clearance and body weight? Why might there be?
  (You will test this properly with a population model in Model 03.)

---

## 6. Walkthrough: `03_check_by_hand.R`

**Goal:** prove to yourself what the software is doing.
Script: [`models/01-theophylline-nca/R/03_check_by_hand.R`](../models/01-theophylline-nca/R/03_check_by_hand.R)

This script takes **Subject 1 only** and calculates each parameter with
plain arithmetic, following Part 3:

| Step | Code idea | Formula |
|---|---|---|
| Cmax, Tmax | `max(conc)`, `tm[which.max(conc)]` | read off the data |
| Slice widths | `dt <- diff(tm)` | t2 − t1 for each pair |
| Start/end of each slice | `head(conc, -1)`, `tail(conc, -1)` | all but the last / all but the first |
| Linear AUC | `sum(dt * (c1 + c2) / 2)` | trapezoids |
| Lin-up/log-down | `ifelse(c2 < c1, log formula, linear formula)` | log trapezoid only when falling |
| λz | `lm(log(conc) ~ Time)` on the last 3 points | slope of the log line |
| Half-life | `log(2) / lambdaz` | 0.693 / λz |
| AUCinf | `auc_linlog + clast / lambdaz` | add the extrapolated tail |
| CL/F | `dose_mg / aucinf` | Dose / AUCinf |

`lm()` fits a straight line ("linear model"). `lm(log(conc) ~ Time)` fits
log(concentration) against time, and `coef(fit)` gives its intercept and
slope.

### ✅ Checkpoint after running 03

For Subject 1:

| Parameter | Expected |
|---|---|
| Cmax | 10.5 mg/L |
| Tmax | 1.12 h |
| AUClast, linear | about 148.9 mg·h/L |
| AUClast, lin-up/log-down | about 147.2 mg·h/L |
| λz (last 3 points) | about 0.0485 /h |
| Half-life | about 14.3 h |
| AUCinf | about 215 mg·h/L |
| CL/F | about 1.49 L/h |

The Console rounds this table to 3 significant figures, so you'll see
`149.`, `147.` and `215.`. To see more digits, run `View(by_hand)` or
`print(by_hand$ByHand)`.

Notice that linear AUC is slightly **larger** than lin-up/log-down, exactly as
Part 3 predicted.

### ✏️ YOUR TURN

- **Q8.** Does your AUClast (lin-up/log-down) match PKNCA's?
- **Q9.** In the script, change `last3 <- tail(s1, 3)` to use the last 4 or
  5 points, then run it again. How does the half-life change? Which choice
  matches PKNCA?

Write your answers in the *Verification* section of `report.qmd`.

---

## 7. Writing the report

[`models/01-theophylline-nca/report.qmd`](../models/01-theophylline-nca/report.qmd)
is a **Quarto** document: text and R code mixed together.
When you click **Render**, R runs the code, inserts the tables and figures,
and produces an HTML page.

- Text in normal paragraphs is your write-up.
- Blocks starting with ` ```{r} ` are R code. They read your saved results
  and build tables.
- Text like `` `r nrow(subjects)` `` inserts a value into a sentence, so
  numbers always match your results.
- Replace every *italic placeholder* with your own words.
- Change `author: "Your Name"` at the top.

**Run scripts 01 and 02 before rendering**: the report reads their
output files.

Good write-up habits: report units, round sensibly (2–3 significant
figures), and say what the numbers *mean*, not just what they are.

---

## 8. Saving your work to GitHub

This model lives inside your `pharmacometrics` repository, which is
already on GitHub. Each time you make progress, open **Terminal** (or the
**Terminal** tab in RStudio) and run:

```
cd ~/Documents/projects/pharmacometrics
git add .
git commit -m "Model 01: answered Q1–Q4 and added observations"
git push
```

- `git add .` stages every changed file.
- `git commit -m "..."` saves a snapshot with a short message saying what changed.
- `git push` uploads it to GitHub.

**Commit the `output/` folder too**, so people visiting your repo can see
your figures without running anything.

---

## 9. When things go wrong

| Error message | What it means | Fix |
|---|---|---|
| `there is no package called 'PKNCA'` | Package not installed | Run `R/00_setup.R` |
| `could not find function "ggplot"` | Package not switched on | Run the `library(...)` lines at the top of the script |
| `'data/theoph.csv' does not exist` | Scripts run out of order, or the project isn't open | Run `01_explore.R` first; open RStudio by double-clicking the `.Rproj` file |
| `object 'theoph' not found` | You ran a line before the line that creates it | Run the script from the top |
| `cannot open file 'output/...'` | Folders not created yet | Run `01_explore.R` first |
| Plot appears but nothing saves | You ran only the `ggplot` line | Also run the `ggsave(...)` line |
| `+` keeps appearing in the Console | R is waiting for you to finish a line (a missing bracket) | Press **Esc** and check your brackets |

When stuck: read the error message slowly (it usually names the problem),
then ask. Paste the **exact** error and the line that caused it.

---

## 10. Glossary

| Term | Meaning |
|---|---|
| **Adjusted R²** | How well a straight line fits the points (1 = perfect), corrected for the number of points |
| **AUC** | Area under the concentration–time curve; total drug exposure |
| **AUClast** | AUC from 0 to the last measured concentration |
| **AUCinf** | AUC from 0 to infinity (AUClast + extrapolated tail) |
| **Bioavailability (F)** | Fraction of an oral dose reaching the systemic circulation |
| **Clast** | The last measured concentration above zero |
| **Clearance (CL)** | Volume of plasma cleared of drug per unit time (L/h) |
| **CL/F** | Apparent clearance after an oral dose, when F is unknown |
| **Cmax** | Highest observed concentration |
| **Compartmental model** | A model describing the body as connected compartments with rate equations |
| **Covariate** | A patient characteristic (weight, age, kidney function) that may explain differences in PK |
| **CV%** | Coefficient of variation: SD / mean × 100 |
| **First-order elimination** | The elimination rate is proportional to concentration, so it declines exponentially |
| **Half-life (t½)** | Time for the concentration to fall by half |
| **λz (lambda-z)** | Terminal elimination rate constant |
| **NCA** | Non-compartmental analysis: describing PK directly from the data |
| **Pharmacometrics** | The science of quantitative models of drugs, disease and patients |
| **Population PK** | Modelling all subjects together to estimate typical values and variability |
| **Terminal phase** | The final, log-linear decline after absorption is complete |
| **Tmax** | Time at which Cmax occurs |
| **Trapezoidal rule** | Estimating area by splitting it into trapezoid slices |
| **Volume of distribution (V)** | Apparent volume the drug distributes into |

---

## 11. Model answers

⚠️ **Try every question yourself first.** Then click each answer to check.

<details>
<summary><b>Q1.</b> Which subject has the highest peak? The lowest?</summary>

Highest: **Subject 5** (Cmax 11.4 mg/L). Lowest: **Subject 6** (6.44 mg/L).
That's nearly a 2-fold difference from almost the same dose. Notice
Subject 5 is the lightest person (54.6 kg) and Subject 6 one of the
heaviest (80 kg): the same dose in a smaller body gives higher
concentrations.
</details>

<details>
<summary><b>Q2.</b> When do most subjects reach their peak?</summary>

9 of the 12 subjects peak **within about 2 hours** (median Tmax ≈ 1.1 h),
so absorption is fairly fast. But Subjects 7, 10 and 12 peak much later, at
about 3.5 h. Slow absorption in some people is common with oral dosing (for
example because of gastric emptying).
</details>

<details>
<summary><b>Q3.</b> Why do some subjects have a non-zero concentration at time 0?</summary>

Subjects **1, 7 and 10** have small concentrations before the dose (0.74,
0.15 and 0.24 mg/L). Possible reasons: **residual drug** from earlier
theophylline use (not fully washed out), **caffeine intake** (caffeine is
partly metabolised to theophylline), or **assay noise** near the limit of
detection. In a real study you'd check the protocol and flag these.
</details>

<details>
<summary><b>Q4.</b> Does the decline look straight on the log plot? What does that suggest?</summary>

Yes, after the peak the profiles decline as roughly **straight lines** on
the log scale. That's the signature of **first-order (exponential)
elimination** and justifies estimating λz with a log-linear regression.
The lines have different slopes: Subject 1's is clearly shallower, meaning
slower elimination and a longer half-life.
</details>

<details>
<summary><b>Q5.</b> Which parameter varies most between subjects?</summary>

By CV%, **Tmax** varies most (about 60%). Note, though, that Tmax can only take
the sampling times as values, so it's a "jumpy" parameter. Among the
exposure parameters, **AUClast, half-life and CL/F** each vary by around
**25%**, and Cmax by about 17%. **AUCinf** varies more (about 32%), mostly
because of Subject 1's large extrapolated tail (see Q6). Even in healthy
adults on a similar dose, total exposure differs by about 2-fold between
people (AUClast about 72–147 mg·h/L). That variability is exactly what
population PK tries to explain.
</details>

<details>
<summary><b>Q6.</b> Is half-life well estimated for every subject?</summary>

Check `adj.r.squared` (closer to 1 = better straight-line fit). In this
dataset it's very high for all subjects (about 0.99 or above), so the terminal
slopes are well defined. But also check how much AUCinf is
**extrapolated**: for **Subject 1**, Clast is high (3.28 mg/L) and
elimination is slow, so about 31% of AUCinf is extrapolation. That's above
the usual 20% rule, so Subject 1's AUCinf and CL/F should be treated with
caution. Sampling longer than 24 h would have helped.
</details>

<details>
<summary><b>Q7.</b> Is there a trend between clearance and body weight?</summary>

Not a clear one here. The correlation is weak (r ≈ 0.17) and not
statistically meaningful. Reasons: **only 12 subjects**, a **narrow
weight range** (55–86 kg), and theophylline clearance depends mainly on
**liver metabolism (CYP1A2)**, which is strongly affected by things like
smoking, other drugs and diet, not just body size. In Model 03, a
population model will test this formally (along with whether weight
affects volume rather than clearance).
</details>

<details>
<summary><b>Q8.</b> Does your lin-up/log-down AUClast match PKNCA's?</summary>

It should match **exactly** (about 147.2 mg·h/L), because both use the same
method on the same points. The plain linear AUC (about 148.9) is slightly
higher, because straight lines overestimate the area under an exponentially
falling curve.
</details>

<details>
<summary><b>Q9.</b> What happens to half-life when you use 4 or 5 terminal points?</summary>

The half-life changes a little, because each set of points gives a slightly
different slope: about **14.5 h** with the last 4 points and **14.4 h** with
the last 5, compared with **14.3 h** with the last 3. Including points
closer to the peak can pull in the end of the absorption or distribution
phase and bias λz. That's why PKNCA tries several point sets and picks the
one with the best **adjusted R²**. For Subject 1 it chooses the **last 3
points**, so your original by-hand value (about 14.3 h) should already
match.
</details>

---

**Finished?** Commit everything, push to GitHub, and fill in the *Key
results* section of the
[model README](../models/01-theophylline-nca/README.md). Then you're ready
for **Model 02: simulating PK profiles with rxode2**.
