# Figures of the portfolio write-up, drawn from the knitr caches of a
# finished render of time.Rmd, so nothing is refitted.
#
# Usage, from a run directory where time.Rmd was rendered:
#   Rscript portfolio-figures.R [output_dir]
args <- commandArgs(trailingOnly = TRUE)
out <- if (length(args) > 0) args[1] else "figures"
dir.create(out, showWarnings = FALSE, recursive = TRUE)

suppressPackageStartupMessages({
  library(dplyr); library(ggplot2); library(lme4)
})

# load the objects of one cached chunk
load_chunk <- function(dir, label) {
  f <- list.files(dir, paste0("^", label, "_[0-9a-f]{32}\\.RData$"),
                  full.names = TRUE)
  stopifnot(length(f) == 1)
  load(f, envir = globalenv())
}
load_chunk("time_cache/html", "transform_dataset")       # trail1
load_chunk("time_cache/html", "baseline_model")          # base_mod
load_chunk("time_cache/html", "mixed_race_effects")      # race_effects
load_chunk("time_cache/html", "stepwise_step_effects")   # step_effects
load_chunk("time_cache/html", "transform_dataset_winner")  # trail2
load_chunk("time_cache/html", "baseline_model_winner")     # base_mod_w

font <- "TeX Gyre Heros"
ink <- "#191919"; ink2 <- "#666666"; grid <- "#e6e6e6"
blue <- "#257de0"; gray <- "#b3b3b3"
# ordinal blue ramp for the race distance (light to dark)
ramp <- c("20 km" = "#84b9f3", "50 km" = "#257de0", "100 km" = "#0f4a96")

theme_site <- function() {
  theme_minimal(base_family = font, base_size = 16) +
    theme(text = element_text(colour = ink),
          axis.text = element_text(colour = ink2, size = 14),
          axis.title = element_text(colour = ink2, size = 15),
          panel.grid.major = element_line(colour = grid, linewidth = 0.4),
          panel.grid.minor = element_blank(),
          plot.background = element_rect(fill = "white", colour = NA),
          plot.margin = margin(12, 16, 10, 10),
          legend.position = "top", legend.justification = "left",
          legend.title = element_text(colour = ink2),
          legend.text = element_text(colour = ink, size = 14))
}
save_png <- function(p, file, w, h) {
  ggsave(file.path(out, file), p, width = w, height = h, dpi = 200,
         device = png, type = "cairo")
}

# 1. Finishing time against distance: a sample of runners and the fit of the
# distance-only model
set.seed(1)
runners <- trail1 |> slice_sample(n = 40000)
b <- coef(base_mod)
fit <- tibble(distance = exp(seq(log(3), log(250), length.out = 100)),
              time = exp(b[1] + b[2] * log(distance)))
r2 <- round(100 * summary(base_mod)$r.squared)
p1 <- ggplot(runners, aes(distance, time)) +
  geom_point(colour = blue, alpha = 0.08, size = 0.8, stroke = 0) +
  geom_line(data = fit, colour = ink, linewidth = 0.9) +
  annotate("text", x = 2.3, y = 60, hjust = 0, vjust = 1, family = font,
           size = 5.6, colour = ink, lineheight = 1.1,
           label = paste0("Distance alone explains\n", r2,
                          "% of the variance of log(time)")) +
  scale_x_log10(breaks = c(2, 5, 10, 20, 50, 100, 200),
                labels = function(x) paste(x, "km")) +
  scale_y_log10(breaks = c(0.25, 0.5, 1, 2, 5, 10, 24, 48, 100),
                labels = c("15 min", "30 min", "1 h", "2 h", "5 h", "10 h",
                           "24 h", "48 h", "100 h")) +
  coord_cartesian(xlim = c(2, 330), ylim = c(0.2, 120)) +
  labs(x = "Distance (log scale)", y = "Finishing time (log scale)") +
  theme_site()
save_png(p1, "time-distance.png", 7, 5)

# 2. Runner characteristics: % longer than European men at 20, 50, 100 km
eff <- as.data.frame(step_effects) |>
  tibble::rownames_to_column("term") |>
  filter(grepl("gender|continent", term)) |>
  tidyr::pivot_longer(-term, names_to = "distance", values_to = "pct") |>
  mutate(group = recode(term,
                        genderF = "Women",
                        runner_continentAfrica = "Africa",
                        runner_continentAsia = "Asia",
                        `runner_continentNorth America` = "North America",
                        runner_continentOceania = "Oceania",
                        `runner_continentSouth America` = "South America"),
         distance = factor(distance, levels = names(ramp)))
order <- eff |> filter(distance == "20 km") |> arrange(pct) |> pull(group)
eff <- eff |>
  mutate(group = factor(group, levels = c(setdiff(order, "Women"), "Women")))
span <- eff |> group_by(group) |> summarise(lo = min(pct), hi = max(pct))
p2 <- ggplot(eff, aes(pct, group)) +
  geom_vline(xintercept = 0, colour = ink2, linewidth = 0.5) +
  geom_segment(data = span, aes(x = lo, xend = hi, y = group, yend = group),
               colour = "#d0d0d0", linewidth = 1.8, inherit.aes = FALSE) +
  geom_point(aes(fill = distance), shape = 21, size = 4.2, colour = "white",
             stroke = 1) +
  scale_fill_manual(values = ramp, name = "Race distance") +
  scale_x_continuous(labels = function(x) paste0(ifelse(x > 0, "+", ""), x, "%"),
                     breaks = seq(-10, 40, 10)) +
  labs(x = "Finishing time compared with European men", y = NULL) +
  theme_site() +
  theme(panel.grid.major.y = element_blank(),
        axis.text.y = element_text(colour = ink, size = 15))
save_png(p2, "runner-effects.png", 7, 4)

# 3. Race effects of the mixed model, with some races from the tails
re <- race_effects |> mutate(ratio = exp(effect))
# label height (number of races) of each example, staggered so that the
# labels don't overlap each other or the histogram
examples <- tribble(
  ~name_part,                            ~subname_part,                               ~label,                                  ~y, ~hjust,
  "Halloween hike",                      "160 km",                                    "A \"160 km\" hike\n(1 finisher)",       600, 0.15,
  "European Athletics Off-Road Running", "Up & Down Mountain Race Elite Senior Men",  "European\nchampionships,\nelite men", 950, 0.5,
  "Thames Path Challenge 2021",          "Thames Path Challenge",                     "100 km walking\nchallenge",           420, 0.85,
  "Cronos a Foc 2019",                   "3er Medio KmV",                             "Half vertical\nkilometer",            900, 0.5,
  "Portugal Backyard Ultra",             "1 loop",                                    "Backyard ultra,\none loop",           420, 0.6
)
lab <- bind_rows(lapply(seq_len(nrow(examples)), function(i) {
  re |>
    filter(grepl(examples$name_part[i], name, fixed = TRUE),
           grepl(examples$subname_part[i], subname, fixed = TRUE)) |>
    slice(1) |>
    mutate(label = examples$label[i], y = examples$y[i],
           hjust = examples$hjust[i])
}))
stopifnot(nrow(lab) == nrow(examples))
p3 <- ggplot(re, aes(ratio)) +
  geom_histogram(bins = 90, fill = blue, colour = "white", linewidth = 0.2) +
  geom_segment(data = lab, aes(x = ratio, xend = ratio, y = 25, yend = y - 25),
               colour = ink2, linewidth = 0.3) +
  geom_point(data = lab, aes(ratio, 0), colour = ink, size = 2.4) +
  geom_text(data = lab, aes(ratio, y, label = label, hjust = hjust),
            family = font,
            size = 4.1, colour = ink, lineheight = 0.95, vjust = 0) +
  scale_x_log10(breaks = c(0.25, 0.5, 0.75, 1, 1.5, 2, 3, 5),
                labels = function(x) paste0(x, "×")) +
  scale_y_continuous(expand = expansion(mult = c(0.02, 0.05))) +
  labs(x = "Race time compared with the prediction (log scale)", y = "Races") +
  theme_site() +
  theme(panel.grid.major.x = element_blank())
save_png(p3, "race-effects.png", 7, 4.4)

# 4. Winning time against distance, with the distance-only fits of the
# winners and of all the runners
bw <- coef(base_mod_w)
fits <- bind_rows(
  tibble(who = "Winners", distance = exp(seq(log(3), log(250), length.out = 100)),
         time = exp(bw[1] + bw[2] * log(distance))),
  tibble(who = "All runners", distance = exp(seq(log(3), log(250), length.out = 100)),
         time = exp(b[1] + b[2] * log(distance)))
)
# direct labels near the short-distance end, where there are few points:
# all runners above their line, winners below theirs
ends <- fits |> group_by(who) |> slice_min(abs(distance - 5), n = 1) |>
  mutate(vjust = if_else(who == "Winners", 1.9, -0.9),
         hjust = if_else(who == "Winners", 0, 1))
p4 <- ggplot(trail2, aes(distance, time)) +
  geom_point(colour = blue, alpha = 0.15, size = 0.9, stroke = 0) +
  geom_line(data = fits, aes(colour = who), linewidth = 0.9) +
  geom_text(data = ends, aes(label = who, colour = who, vjust = vjust,
                             hjust = hjust),
            family = font, size = 5, fontface = "bold") +
  scale_colour_manual(values = c("Winners" = "#0f4a96", "All runners" = ink2),
                      guide = "none") +
  scale_x_log10(breaks = c(2, 5, 10, 20, 50, 100, 200),
                labels = function(x) paste(x, "km")) +
  scale_y_log10(breaks = c(0.25, 0.5, 1, 2, 5, 10, 24, 48, 100),
                labels = c("15 min", "30 min", "1 h", "2 h", "5 h", "10 h",
                           "24 h", "48 h", "100 h")) +
  coord_cartesian(xlim = c(2, 330), ylim = c(0.2, 120)) +
  labs(x = "Distance (log scale)", y = "Winning time (log scale)") +
  theme_site()
save_png(p4, "winners.png", 7, 5)
