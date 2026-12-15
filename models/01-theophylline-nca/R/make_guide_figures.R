# =============================================================================
# make_guide_figures.R — draws the teaching diagrams used in
#   learning/01-theophylline-nca-guide.md
#
# You don't need to run this for the analysis. It's here so the guide's
# pictures are reproducible, and as extra ggplot examples to learn from.
# All diagrams use Subject 1's real data.
#
# The PNGs are saved to learning/figures/ at the top of the repository,
# with the prefix "01_" so they never clash with later models' diagrams.
# =============================================================================

library(tidyverse)  # data handling and plotting

fig_dir <- "../../learning/figures"            # from this project folder up to learning/figures
dir.create(fig_dir, showWarnings = FALSE)      # make it if it doesn't exist yet

# Colours (one consistent set for every diagram)
blue       <- "#257de0"   # the data / AUC
blue_light <- "#84b9f3"
blue_mid   <- "#519ced"
orange     <- "#f47230"   # highlights: extrapolation, overestimate, fitted line
aqua       <- "#00b894"   # terminal points
ink        <- "#191919"
ink2       <- "#666666"
grid       <- "#e6e6e6"

theme_guide <- function() {
  theme_minimal(base_size = 13) +
    theme(
      plot.title       = element_text(face = "bold", colour = ink),
      plot.subtitle    = element_text(colour = ink2),
      axis.title       = element_text(colour = ink2),
      axis.text        = element_text(colour = ink2),
      panel.grid.minor = element_blank(),
      panel.grid.major = element_line(colour = grid, linewidth = 0.4),
      plot.background  = element_rect(fill = "white", colour = NA),
      legend.position  = "none"
    )
}

save_fig <- function(p, name, w = 8, h = 5) {                                          # helper: save one diagram
  ggsave(file.path(fig_dir, paste0("01_", name)), p, width = w, height = h, dpi = 150)  # e.g. learning/figures/01_fig1_anatomy.png
}

s1 <- as_tibble(Theoph) |>   # R's built-in data, and then
  filter(Subject == 1) |>     # keep Subject 1, and then
  select(Time, conc) |>       # keep time and concentration, and then
  arrange(Time)               # sort by time

tmax  <- s1$Time[which.max(s1$conc)]  # time of the peak
cmax  <- max(s1$conc)                 # peak concentration
tlast <- max(s1$Time)                 # time of the last sample
clast <- s1$conc[s1$Time == tlast]    # concentration at the last sample

# Terminal fit on the last 3 points
term    <- tail(s1, 3)                        # the last 3 samples
fit     <- lm(log(conc) ~ Time, data = term)  # straight line through log(conc)
lambdaz <- -coef(fit)[["Time"]]               # lambda_z = minus the slope
thalf   <- log(2) / lambdaz                   # half-life

# AUC (lin-up/log-down)
dt <- diff(s1$Time); c1 <- head(s1$conc, -1); c2 <- tail(s1$conc, -1)                 # slice widths, start and end concentrations
auclast <- sum(ifelse(c2 < c1, dt * (c1 - c2) / log(c1 / c2), dt * (c1 + c2) / 2))   # log trapezoid when falling, linear otherwise
auc_lin <- sum(dt * (c1 + c2) / 2)   # plain linear trapezoids (what Figure 2 draws)
auc_ext <- clast / lambdaz           # area after the last sample
aucinf  <- auclast + auc_ext         # total area to infinity
pct_ext <- 100 * auc_ext / aucinf    # % of AUCinf that is extrapolated

# -----------------------------------------------------------------------------
# Figure 1: anatomy of an oral PK curve
# -----------------------------------------------------------------------------
p1 <- ggplot(s1, aes(Time, conc)) +
  annotate("rect", xmin = 0, xmax = tmax, ymin = -Inf, ymax = Inf,
           fill = blue_light, alpha = 0.25) +
  annotate("rect", xmin = term$Time[1], xmax = tlast, ymin = -Inf, ymax = Inf,
           fill = aqua, alpha = 0.15) +
  annotate("text", x = tmax / 2, y = 11.6, label = "Absorption\ndominates",
           colour = ink, size = 3.8, lineheight = 0.9) +
  annotate("text", x = (term$Time[1] + tlast) / 2, y = 11.6,
           label = "Terminal phase\n(only elimination left)",
           colour = ink, size = 3.8, lineheight = 0.9) +
  geom_line(colour = blue, linewidth = 1) +
  geom_point(colour = blue, size = 2.8) +
  # Cmax
  annotate("segment", x = -0.5, xend = tmax, y = cmax, yend = cmax,
           linetype = "dashed", colour = ink2) +
  annotate("point", x = tmax, y = cmax, colour = orange, size = 4.5) +
  annotate("text", x = tmax + 0.6, y = cmax + 0.35, hjust = 0,
           label = paste0("Cmax = ", cmax, " mg/L"), colour = ink, size = 4) +
  # Tmax
  annotate("segment", x = tmax, xend = tmax, y = 0, yend = cmax,
           linetype = "dashed", colour = ink2) +
  annotate("text", x = tmax + 0.3, y = 0.6, hjust = 0,
           label = paste0("Tmax = ", tmax, " h"), colour = ink, size = 4) +
  # Clast
  annotate("text", x = tlast - 0.3, y = clast - 1.1, hjust = 1,
           label = paste0("Clast = ", clast, " mg/L\n(last sample)"),
           colour = ink, size = 3.6, lineheight = 0.9) +
  scale_y_continuous(limits = c(0, 12.5), breaks = seq(0, 12, 2)) +
  labs(title = "Anatomy of an oral PK curve",
       subtitle = "Subject 1, single oral dose of theophylline",
       x = "Time after dose (h)", y = "Concentration (mg/L)") +
  theme_guide()

save_fig(p1, "fig1_anatomy.png")

# -----------------------------------------------------------------------------
# Figure 2: AUC as the sum of trapezoid slices
# -----------------------------------------------------------------------------
slices <- map_dfr(seq_len(nrow(s1) - 1), function(i) {
  tibble(
    slice = i,
    Time  = c(s1$Time[i], s1$Time[i + 1], s1$Time[i + 1], s1$Time[i]),
    conc  = c(s1$conc[i], s1$conc[i + 1], 0, 0)
  )
}) |>
  mutate(fillcol = if_else(slice %% 2 == 1, blue_light, blue_mid))

p2 <- ggplot() +
  geom_polygon(data = slices, aes(Time, conc, group = slice, fill = fillcol),
               colour = "white", linewidth = 0.8) +
  scale_fill_identity() +
  geom_line(data = s1, aes(Time, conc), colour = blue, linewidth = 1) +
  geom_point(data = s1, aes(Time, conc), colour = blue, size = 2.8) +
  annotate("text", x = 17.5, y = 9.9,
           label = paste0("AUClast = sum of all slices\n≈ ",
                          round(auc_lin, 1), " mg·h/L"),
           colour = ink, size = 4.5, fontface = "bold", lineheight = 0.95) +
  annotate("text", x = 17.5, y = 8.5,
           label = paste0("Each shaded slice is one trapezoid between two samples.\n",
                          "PKNCA's lin-up/log-down method gives ", round(auclast, 1),
                          " (see Figure 3)"),
           colour = ink2, size = 3.8, lineheight = 0.95) +
  scale_y_continuous(limits = c(0, 11), breaks = seq(0, 10, 2)) +
  labs(title = "AUC: the area under the curve, built from trapezoids",
       subtitle = "Subject 1. Each slice's area ≈ width × average height",
       x = "Time after dose (h)", y = "Concentration (mg/L)") +
  theme_guide()

save_fig(p2, "fig2_auc_trapezoids.png")

# -----------------------------------------------------------------------------
# Figure 3: linear vs log trapezoid on one falling slice
# -----------------------------------------------------------------------------
ta <- 12.12; ca <- s1$conc[s1$Time == ta]
tb <- tlast; cb <- clast
k_slice <- log(ca / cb) / (tb - ta)

curve <- tibble(Time = seq(ta, tb, length.out = 200)) |>
  mutate(exp_conc = ca * exp(-k_slice * (Time - ta)),
         lin_conc = ca + (cb - ca) * (Time - ta) / (tb - ta))

lin_area <- (tb - ta) * (ca + cb) / 2
log_area <- (tb - ta) * (ca - cb) / log(ca / cb)

p3 <- ggplot(curve, aes(Time)) +
  geom_ribbon(aes(ymin = 0, ymax = exp_conc), fill = blue_light, alpha = 0.6) +
  geom_ribbon(aes(ymin = exp_conc, ymax = lin_conc), fill = orange, alpha = 0.55) +
  geom_line(aes(y = lin_conc), colour = orange, linewidth = 1, linetype = "dashed") +
  geom_line(aes(y = exp_conc), colour = blue, linewidth = 1.2) +
  annotate("point", x = c(ta, tb), y = c(ca, cb), colour = blue, size = 3.5) +
  annotate("text", x = 18.4, y = 5.05, hjust = 0,
           label = "Straight line\n(linear trapezoid)",
           colour = ink, size = 3.8, lineheight = 0.9) +
  annotate("text", x = 14.6, y = 4.25, hjust = 1,
           label = "True exponential decline\n(log trapezoid)",
           colour = ink, size = 3.8, lineheight = 0.9) +
  annotate("segment", x = 14.7, xend = 15.6, y = 4.4, yend = 5.0,
           colour = ink2, arrow = arrow(length = unit(0.18, "cm"))) +
  annotate("text", x = 20.5, y = 3.2, hjust = 0.5,
           label = "Orange gap = the\noverestimate",
           colour = ink, size = 3.8, lineheight = 0.9, fontface = "bold") +
  annotate("label", x = 13, y = 2.95, hjust = 0, size = 3.7,
           label = paste0("Linear area: ", round(lin_area, 1), " mg·h/L\n",
                          "Log area:      ", round(log_area, 1), " mg·h/L"),
           colour = ink, fill = "white", label.size = 0) +
  coord_cartesian(ylim = c(2.7, 6.2)) +
  labs(title = "Why falling slices use the log trapezoid",
       subtitle = "Subject 1, the slice from 12.1 h to 24.4 h (y-axis zoomed in)",
       x = "Time after dose (h)", y = "Concentration (mg/L)") +
  theme_guide()

save_fig(p3, "fig3_linear_vs_log.png")

# -----------------------------------------------------------------------------
# Figure 4: the terminal phase on a log scale, λz and half-life
# -----------------------------------------------------------------------------
s1_pos <- filter(s1, conc > 0) |>
  mutate(terminal = Time >= term$Time[1])

fit_line <- tibble(Time = seq(6, tlast, length.out = 50)) |>
  mutate(conc = exp(predict(fit, newdata = data.frame(Time = Time))))

p4 <- ggplot(s1_pos, aes(Time, conc)) +
  geom_line(colour = blue, linewidth = 0.6, alpha = 0.5) +
  geom_line(data = fit_line, colour = orange, linewidth = 1.6) +
  geom_point(aes(colour = terminal), size = 3.5) +
  scale_colour_manual(values = c(`FALSE` = blue, `TRUE` = aqua)) +
  annotate("text", x = 15.5, y = 7.4, hjust = 0,
           label = "Last 3 points (aqua)\nfall on a straight line",
           colour = ink, size = 3.9, lineheight = 0.9) +
  annotate("label", x = 0.3, y = 1.15, hjust = 0, size = 4,
           label = paste0("Slope of the orange line = −λz\n",
                          "λz = ", signif(lambdaz, 3), " per hour\n",
                          "t½ = 0.693 / λz = ", round(thalf, 1), " h"),
           colour = ink, fill = "white", label.size = 0, lineheight = 1) +
  scale_y_log10(breaks = c(1, 2, 3, 5, 10), limits = c(0.7, 13)) +
  labs(title = "On a log scale, elimination becomes a straight line",
       subtitle = "Subject 1. The terminal slope gives λz and the half-life",
       x = "Time after dose (h)", y = "Concentration (mg/L, log scale)") +
  theme_guide()

save_fig(p4, "fig4_terminal_phase.png")

# -----------------------------------------------------------------------------
# Figure 5: extrapolating AUC to infinity
# -----------------------------------------------------------------------------
tail_curve <- tibble(Time = seq(tlast, 72, length.out = 200)) |>
  mutate(conc = clast * exp(-lambdaz * (Time - tlast)))

p5 <- ggplot() +
  geom_polygon(data = slices, aes(Time, conc, group = slice),
               fill = blue_light, colour = NA) +
  geom_ribbon(data = tail_curve, aes(Time, ymin = 0, ymax = conc),
              fill = orange, alpha = 0.6) +
  geom_line(data = s1, aes(Time, conc), colour = blue, linewidth = 1) +
  geom_point(data = s1, aes(Time, conc), colour = blue, size = 2.5) +
  geom_line(data = tail_curve, aes(Time, conc), colour = orange,
            linewidth = 1, linetype = "dashed") +
  geom_vline(xintercept = tlast, colour = ink2, linetype = "dotted") +
  annotate("text", x = 11, y = 2.6, label = paste0("AUClast\n", round(auclast), " mg·h/L\n(",
           round(100 - pct_ext), "%)"), colour = ink, size = 4.2, fontface = "bold",
           lineheight = 0.95) +
  annotate("text", x = 40, y = 2.6, hjust = 0,
           label = paste0("Extrapolated tail\nClast / λz = ", round(auc_ext), " mg·h/L\n(",
                          round(pct_ext), "% of AUCinf)"),
           colour = ink, size = 4.2, fontface = "bold", lineheight = 0.95) +
  annotate("text", x = tlast + 0.6, y = 10.5, hjust = 0,
           label = "Last sample\n(24.4 h)", colour = ink2, size = 3.6,
           lineheight = 0.9) +
  annotate("text", x = 40, y = 6.2, hjust = 0,
           label = "Above 20% extrapolated → AUCinf\nis unreliable. Sampling longer\nwould shrink the orange area.",
           colour = ink2, size = 3.7, lineheight = 0.95) +
  scale_x_continuous(breaks = seq(0, 72, 12)) +
  scale_y_continuous(limits = c(0, 11), breaks = seq(0, 10, 2)) +
  labs(title = "AUCinf = AUClast + the extrapolated tail",
       subtitle = "Subject 1. Elimination is slow, so much of the area lies after the last sample",
       x = "Time after dose (h)", y = "Concentration (mg/L)") +
  theme_guide()

save_fig(p5, "fig5_extrapolation.png", w = 9)

# -----------------------------------------------------------------------------
# Figure 6: long vs wide data
# -----------------------------------------------------------------------------
long <- tribble(
  ~Subject, ~PPTESTCD, ~PPORRES,
  "1", "cmax",    "10.5",
  "1", "tmax",    "1.12",
  "1", "auclast", "147.2",
  "2", "cmax",    "8.33",
  "2", "tmax",    "1.92",
  "2", "auclast", "88.7"
)
wide <- tribble(
  ~Subject, ~cmax, ~tmax, ~auclast,
  "1", "10.5", "1.12", "147.2",
  "2", "8.33", "1.92", "88.7"
)

table_cells <- function(df, x0, y0, cw = 1.3, rh = 0.55, highlight_col = NULL) {
  hdr <- tibble(col = seq_along(df), row = 0, text = names(df))
  body <- df |>
    mutate(row = row_number()) |>
    pivot_longer(-row, names_to = "name", values_to = "text") |>
    mutate(col = match(name, names(df))) |>
    select(col, row, text)
  bind_rows(hdr, body) |>
    mutate(x = x0 + (col - 1) * cw, y = y0 - row * rh,
           header = row == 0,
           subj = !header & col == 1,
           fill = case_when(header ~ "#efefef",
                            !header & ((row + 1) %/% (if (nrow(df) > 2) 3 else 1)) %% 2 == 1 ~ "#ffffff",
                            TRUE ~ "#ffffff"))
}

lt <- table_cells(long, x0 = 0.8, y0 = 4.2)
wt <- table_cells(wide, x0 = 6.6, y0 = 3.1)

# colour the subject-1 rows in the long table and the subject-1 row in wide
lt <- lt |> mutate(fill = case_when(header ~ "#efefef",
                                    y > 4.2 - 3.5 * 0.55 ~ "#e3effc",
                                    TRUE ~ "#fdebe2"))
wt <- wt |> mutate(fill = case_when(header ~ "#efefef",
                                    abs(y - (3.1 - 0.55)) < 0.01 ~ "#e3effc",
                                    TRUE ~ "#fdebe2"))

cells <- bind_rows(lt, wt)

p6 <- ggplot(cells, aes(x, y)) +
  geom_tile(aes(fill = fill), width = 1.25, height = 0.5, colour = "white", linewidth = 0.8) +
  scale_fill_identity() +
  geom_text(aes(label = text, fontface = if_else(header, "bold", "plain")),
            colour = ink, size = 4) +
  annotate("text", x = 0.8 + 1.3, y = 4.85, label = "LONG (what PKNCA gives you)",
           fontface = "bold", colour = ink, size = 4.3) +
  annotate("text", x = 0.8 + 1.3, y = 0.45,
           label = "one row per subject PER parameter", colour = ink2, size = 3.7) +
  annotate("text", x = 6.6 + 1.95, y = 3.75, label = "WIDE (easier to read)",
           fontface = "bold", colour = ink, size = 4.3) +
  annotate("text", x = 6.6 + 1.95, y = 1.3,
           label = "one row per subject,\none column per parameter",
           colour = ink2, size = 3.7, lineheight = 0.9) +
  annotate("segment", x = 4.15, xend = 5.7, y = 2.6, yend = 2.6,
           arrow = arrow(length = unit(0.25, "cm"), type = "closed"),
           colour = orange, linewidth = 1.2) +
  annotate("text", x = 4.92, y = 2.95, label = "pivot_wider()",
           family = "mono", colour = ink, size = 4) +
  coord_cartesian(xlim = c(0, 11), ylim = c(0.2, 5.1)) +
  labs(title = "Reshaping results: long → wide",
       subtitle = "Same numbers, different layout. Blue = Subject 1, peach = Subject 2") +
  theme_void(base_size = 13) +
  theme(plot.title = element_text(face = "bold", colour = ink),
        plot.subtitle = element_text(colour = ink2),
        plot.background = element_rect(fill = "white", colour = NA),
        plot.margin = margin(10, 10, 10, 10))

save_fig(p6, "fig6_long_vs_wide.png", w = 9, h = 4.5)

cat("Guide figures saved in learning/figures/\n")  # tell the user where the diagrams went
