# =============================================================================
# 02_nca.R — non-compartmental analysis (NCA) with PKNCA
#
# NCA describes each subject's curve directly from the data, without fitting
# a compartmental model. The key parameters:
#   Cmax       highest observed concentration           (mg/L)
#   Tmax       time of Cmax                              (h)
#   AUClast    area under the curve to the last sample   (mg·h/L)
#   AUCinf     AUC extrapolated to infinity              (mg·h/L)
#   half.life  terminal elimination half-life            (h)
#   CL/F       apparent clearance = Dose / AUCinf        (L/h)
#
# Run 01_explore.R first (it creates data/theoph.csv).
# =============================================================================

library(tidyverse)  # data handling and plotting
library(PKNCA)      # the NCA package

theoph <- read_csv("data/theoph.csv", show_col_types = FALSE)  # read the cleaned data saved by 01

# -----------------------------------------------------------------------------
# 1. Tell PKNCA where the concentrations and doses are
# -----------------------------------------------------------------------------

# Concentrations: conc measured over Time, separately for each Subject
conc_obj <- PKNCAconc(theoph, conc ~ Time | Subject)

# Doses: one dose per subject at Time = 0 (total dose in mg)
dose_data <- theoph |>              # start from the data, and then
  distinct(Subject, DoseMg) |>      # keep one row per subject with their dose, and then
  mutate(Time = 0)                  # say the dose was given at time 0

dose_obj <- PKNCAdose(dose_data, DoseMg ~ Time | Subject)  # dose (mg) given at Time, for each Subject

# -----------------------------------------------------------------------------
# 2. Choose which parameters to calculate, and over what interval
#    start = 0, end = Inf means "the whole profile, extrapolated to infinity"
# -----------------------------------------------------------------------------
intervals <- data.frame(
  start      = 0,     # from the dose...
  end        = Inf,   # ...to infinity
  cmax       = TRUE,  # peak concentration
  tmax       = TRUE,  # time of the peak
  auclast    = TRUE,  # AUC to the last sample
  aucinf.obs = TRUE,  # AUC extrapolated to infinity
  half.life  = TRUE,  # terminal half-life (also gives lambda.z and adj.r.squared)
  cl.obs     = TRUE   # apparent clearance (CL/F, because the dose was oral)
)

nca_data <- PKNCAdata(conc_obj, dose_obj, intervals = intervals)  # bundle data, doses and choices together

# -----------------------------------------------------------------------------
# 3. Run the NCA
# -----------------------------------------------------------------------------
nca_res <- pk.nca(nca_data)         # do the calculations for every subject

# PKNCA's own summary (geometric means etc.)
print(summary(nca_res))

# -----------------------------------------------------------------------------
# 4. Make a tidy table: one row per subject, one column per parameter
# -----------------------------------------------------------------------------
keep <- c("cmax", "tmax", "auclast", "aucinf.obs", "half.life",
          "lambda.z", "adj.r.squared", "cl.obs")                # the parameters we want to keep

nca_wide <- as.data.frame(nca_res) |>                           # results as a (long) table, and then
  filter(PPTESTCD %in% keep) |>                                 # keep only our parameters, and then
  select(Subject, PPTESTCD, PPORRES) |>                         # keep subject, parameter name and value, and then
  pivot_wider(names_from = PPTESTCD, values_from = PPORRES) |>  # long -> wide: one column per parameter, and then
  arrange(Subject)                                              # sort by subject

print(nca_wide)                                                 # show the table
write_csv(nca_wide, "output/tables/nca_by_subject.csv")         # save it

# -----------------------------------------------------------------------------
# 5. Summarise across subjects
# -----------------------------------------------------------------------------
nca_summary <- nca_wide |>                                      # start from the wide table, and then
  select(cmax, tmax, auclast, aucinf.obs, half.life, cl.obs) |> # keep the main parameters, and then
  pivot_longer(everything(), names_to = "Parameter", values_to = "value") |>  # back to long: one row per value, and then
  group_by(Parameter) |>                                        # work on one parameter at a time, and then
  summarise(
    Mean   = mean(value, na.rm = TRUE),                         # average
    SD     = sd(value, na.rm = TRUE),                           # standard deviation
    CV_pct = 100 * SD / Mean,                                   # coefficient of variation (%)
    Median = median(value, na.rm = TRUE),                       # middle value
    Min    = min(value, na.rm = TRUE),                          # smallest
    Max    = max(value, na.rm = TRUE),                          # largest
    .groups = "drop"                                            # remove the grouping afterwards
  )

print(nca_summary)                                              # show the summary
write_csv(nca_summary, "output/tables/nca_summary.csv")         # save it

# -----------------------------------------------------------------------------
# 6. Does exposure depend on body weight? (a first look at covariates)
# -----------------------------------------------------------------------------
subjects <- read_csv("output/tables/subjects.csv", show_col_types = FALSE)  # weights saved by 01

p_cl_wt <- nca_wide |>                                          # start from the NCA results, and then
  left_join(subjects, by = "Subject") |>                        # add each subject's weight, and then
  ggplot(aes(Wt, cl.obs)) +                                     # weight on x, clearance on y
  geom_point(size = 2.5, colour = "steelblue") +                # one point per subject
  geom_smooth(method = "lm", se = TRUE, colour = "grey30") +    # straight-line trend with its uncertainty band
  labs(x = "Body weight (kg)", y = "Apparent clearance, CL/F (L/h)",
       title = "Does clearance increase with body weight?") +   # axis labels and title
  theme_bw()                                                    # clean black-and-white theme

ggsave("output/figures/cl_vs_weight.png", p_cl_wt, width = 6, height = 4.5, dpi = 150)  # save as PNG

cat("\nDone. Tables in output/tables/, figure in output/figures/\n")  # tell the user where the results are
