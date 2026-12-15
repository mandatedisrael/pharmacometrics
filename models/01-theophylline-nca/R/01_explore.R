# =============================================================================
# 01_explore.R — get to know the data before analysing it
#
# Dataset: Theoph (built into R)
#   12 adults took one oral dose of theophylline (an asthma drug).
#   Blood was sampled 11 times over ~25 hours.
#
# Columns:
#   Subject  subject ID
#   Wt       body weight (kg)
#   Dose     dose in mg PER KG of body weight
#   Time     hours after the dose
#   conc     plasma theophylline concentration (mg/L)
#
# Rule of pharmacometrics: ALWAYS look at your data before modelling it.
# =============================================================================

library(tidyverse)  # switch on the tidyverse (data handling + ggplot2)

# Make the output folders if they don't exist yet
dir.create("data", showWarnings = FALSE)                              # folder for the cleaned data
dir.create("output/figures", recursive = TRUE, showWarnings = FALSE)  # folder for plots
dir.create("output/tables",  recursive = TRUE, showWarnings = FALSE)  # folder for result tables

# -----------------------------------------------------------------------------
# 1. Load and tidy the data
# -----------------------------------------------------------------------------
theoph <- as_tibble(Theoph) |>                    # take R's built-in Theoph data as a tibble, and then
  mutate(                                         # add or change columns:
    Subject = as.integer(as.character(Subject)),  #   factor -> plain number
    DoseMg  = Dose * Wt                           #   total dose in mg (mg/kg x kg)
  ) |>                                            # and then
  arrange(Subject, Time)                          # sort by subject, then by time

# Save a copy as CSV so anyone can see exactly what data was used
write_csv(theoph, "data/theoph.csv")              # the other scripts read this file

glimpse(theoph)                                   # print a compact view of every column

# -----------------------------------------------------------------------------
# 2. Quick summaries: how many subjects, samples, and what range of doses?
# -----------------------------------------------------------------------------
subjects <- theoph |>                             # start from the full data, and then
  group_by(Subject) |>                            # work on one subject at a time, and then
  summarise(                                      # collapse each subject to one row:
    Wt       = first(Wt),                         #   body weight (same on every row)
    DoseMgKg = first(Dose),                       #   dose in mg/kg
    DoseMg   = first(DoseMg),                     #   total dose in mg
    nSamples = n(),                               #   number of blood samples
    .groups  = "drop"                             #   remove the grouping afterwards
  )

print(subjects)                                   # show the one-row-per-subject table

cat("\nNumber of subjects:", nrow(subjects), "\n")               # should be 12
cat("Body weight range:", range(subjects$Wt), "kg\n")            # lightest and heaviest
cat("Total dose range:", round(range(subjects$DoseMg)), "mg\n")  # smallest and largest dose

write_csv(subjects, "output/tables/subjects.csv") # save the subject table

# -----------------------------------------------------------------------------
# 3. Plot the concentration–time profiles
# -----------------------------------------------------------------------------

# 3a. All subjects together ("spaghetti plot"), linear scale
p_linear <- ggplot(theoph, aes(Time, conc, group = Subject, colour = factor(Subject))) +  # time on x, conc on y, one colour per subject
  geom_line() +                                   # join each subject's points with a line
  geom_point(size = 1.5) +                        # draw the measured points
  labs(                                           # titles and axis labels
    title  = "Theophylline concentration–time profiles (12 subjects)",
    x      = "Time after dose (h)",
    y      = "Concentration (mg/L)",
    colour = "Subject"
  ) +
  theme_bw()                                      # clean black-and-white theme

ggsave("output/figures/profiles_linear.png", p_linear, width = 7, height = 4.5, dpi = 150)  # save as PNG

# 3b. Same data, log scale.
# On a log scale, first-order elimination looks like a STRAIGHT line.
# The slope of that line is related to the elimination rate.
# log(0) is undefined, so we drop the zero concentrations (pre-dose) for this plot.
p_log <- p_linear + filter(theoph, conc > 0) +    # same plot; "+ data" swaps in data without the zeros
  scale_y_log10() +                               # put the y-axis on a log scale
  labs(title = "Same profiles on a log scale (straight decline = first-order elimination)")  # new title

ggsave("output/figures/profiles_log.png", p_log, width = 7, height = 4.5, dpi = 150)        # save as PNG

# 3c. One panel per subject — easier to see each person's curve
p_facet <- ggplot(theoph, aes(Time, conc)) +      # time on x, concentration on y
  geom_line(colour = "grey40") +                  # grey line through each subject's points
  geom_point(colour = "steelblue", size = 1.5) +  # blue points for the measurements
  facet_wrap(~ Subject, ncol = 4) +               # one small panel per subject, 4 per row
  labs(x = "Time after dose (h)", y = "Concentration (mg/L)",
       title = "Individual profiles") +           # axis labels and title
  theme_bw()                                      # clean black-and-white theme

ggsave("output/figures/profiles_by_subject.png", p_facet, width = 8, height = 6, dpi = 150) # save as PNG

cat("\nDone. Figures saved in output/figures/\n") # tell the user where the results are
