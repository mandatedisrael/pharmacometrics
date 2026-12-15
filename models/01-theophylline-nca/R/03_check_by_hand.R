# =============================================================================
# 03_check_by_hand.R — calculate NCA for ONE subject by hand
#
# Why? Software is only useful if you understand what it is doing.
# Here we recompute Subject 1's parameters with plain R and compare them
# with PKNCA's results. If they agree, you understand the method.
#
# Run 01_explore.R and 02_nca.R first.
# =============================================================================

library(tidyverse)  # data handling

theoph <- read_csv("data/theoph.csv", show_col_types = FALSE)  # read the cleaned data saved by 01
s1 <- theoph |> filter(Subject == 1) |> arrange(Time)         # keep only Subject 1, in time order

tm      <- s1$Time        # sampling times
conc    <- s1$conc        # concentrations
dose_mg <- s1$DoseMg[1]   # Subject 1's total dose (same on every row, so take the first)

# -----------------------------------------------------------------------------
# 1. Cmax and Tmax — just read them off the data
# -----------------------------------------------------------------------------
cmax <- max(conc)              # the highest concentration
tmax <- tm[which.max(conc)]    # the time at which it happened

# -----------------------------------------------------------------------------
# 2. AUC by the trapezoidal rule
#    Split the curve into slices between samples and add up their areas.
# -----------------------------------------------------------------------------
dt <- diff(tm)         # width of each slice (time between samples)
c1 <- head(conc, -1)   # concentration at the start of each slice
c2 <- tail(conc, -1)   # concentration at the end of each slice

# (a) Linear trapezoid: each slice is a trapezoid
auc_linear <- sum(dt * (c1 + c2) / 2)  # width x average height, added up

# (b) "Linear-up / log-down" (PKNCA's default):
#     linear trapezoid while concentrations rise,
#     log trapezoid while they fall (more accurate for exponential decline)
slice_auc <- ifelse(
  c2 < c1 & c2 > 0,                # is this slice falling (and not to zero)?
  dt * (c1 - c2) / log(c1 / c2),   #   yes: log trapezoid
  dt * (c1 + c2) / 2               #   no:  linear trapezoid
)
auc_linlog <- sum(slice_auc)       # add up all the slices

# -----------------------------------------------------------------------------
# 3. Terminal half-life from the last few points
#    In the terminal phase, log(conc) falls in a straight line.
#    slope = -lambda_z, and half-life = ln(2) / lambda_z
# -----------------------------------------------------------------------------
last3   <- tail(s1, 3)                         # the last 3 samples
fit     <- lm(log(conc) ~ Time, data = last3)  # straight line through log(conc) vs time
lambdaz <- -coef(fit)[["Time"]]                # lambda_z = minus the slope
thalf   <- log(2) / lambdaz                    # half-life = ln(2) / lambda_z

# -----------------------------------------------------------------------------
# 4. Extrapolate AUC to infinity, then clearance
#    AUCinf = AUClast + Clast / lambda_z
#    CL/F   = Dose / AUCinf
# -----------------------------------------------------------------------------
clast  <- tail(conc, 1)                 # the last measured concentration
aucinf <- auc_linlog + clast / lambdaz  # add the area after the last sample
cl_f   <- dose_mg / aucinf              # apparent clearance

by_hand <- tibble(                      # collect the results in one table
  Parameter = c("cmax", "tmax", "auclast (linear)", "auclast (lin-up/log-down)",
                "lambda.z (last 3 pts)", "half.life (last 3 pts)",
                "aucinf.obs", "cl.obs"),
  ByHand    = c(cmax, tmax, auc_linear, auc_linlog, lambdaz, thalf, aucinf, cl_f)
)

print(by_hand, n = Inf)                 # show every row

# -----------------------------------------------------------------------------
# 5. Compare with PKNCA (if 02_nca.R has been run)
# -----------------------------------------------------------------------------
if (file.exists("output/tables/nca_by_subject.csv")) {                                 # only if 02 has been run
  pknca_s1 <- read_csv("output/tables/nca_by_subject.csv", show_col_types = FALSE) |>  # read PKNCA's results, and then
    filter(Subject == 1)                                                               # keep Subject 1
  cat("\nPKNCA results for Subject 1:\n")                                              # a heading
  print(pknca_s1)                                                                      # show them for comparison
}

# -----------------------------------------------------------------------------
# NOTES — why small differences are expected:
#  * AUClast: PKNCA's default is lin-up/log-down, so compare with that row.
#  * Half-life: PKNCA does not always use the last 3 points. It tries several
#    sets of terminal points and picks the best straight-line fit
#    (highest adjusted R²). So its lambda.z may use more points than ours.
# -----------------------------------------------------------------------------
