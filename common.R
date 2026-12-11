# Code shared by time.Rmd, itra-points.Rmd and dnf.Rmd.
#
# Each notebook reads it with knitr::read_chunk("common.R"): an empty chunk
# with the same label as a section below runs (and shows) its code.

## ---- libs ----
library(dplyr)
library(tidyr)
library(ggplot2)
library(maps)
library(GGally)
library(ggrepel)
library(broom)
library(patchwork)
library(qqplotr)
library(glmnetUtils)
library(splines)
library(effects)
library(mgcv)
library(lme4)
library(car)
library(nnet)
library(pROC)

## ---- functions ----
plot_relationships <- function(df, response) {
  # Get predictor names
  predictor_names <- setdiff(names(df), response)

  # Initialize list to store plots
  plot_list <- list()

  # Loop over each predictor
  for (predictor in predictor_names) {
    # Check if predictor is continuous or categorical
    if (is.numeric(df[[predictor]])) {
      # Create scatterplot for response ~ predictor
      plot1 <- df |>
        ggplot(aes(x = .data[[predictor]], y = .data[[response]])) +
        geom_point() +
        geom_smooth(method = "gam", se = TRUE) +
        labs(x = predictor, y = response,
             title = paste(response, "~", predictor))

      # Create scatterplot for log(response) ~ predictor
      plot2 <- df |>
        ggplot(aes(x = .data[[predictor]], y = log(.data[[response]]))) +
        geom_point() +
        geom_smooth(method = "gam", se = TRUE) +
        labs(x = predictor, y = paste("log(", response, ")"),
             title = paste("log(", response, ") ~", predictor))

      # Create scatterplot for sqrt(response) ~ predictor
      plot3 <- df |>
        ggplot(aes(x = .data[[predictor]], y = sqrt(.data[[response]]))) +
        geom_point() +
        geom_smooth(method = "gam", se = TRUE) +
        labs(x = predictor, y = paste("sqrt(", response, ")"),
             title = paste("sqrt(", response, ") ~", predictor))
    } else if (is.factor(df[[predictor]])) {
      # Create boxplot for response ~ predictor
      plot1 <- df |>
        ggplot(aes(x = .data[[predictor]], y = .data[[response]])) +
        geom_boxplot() +
        labs(x = predictor, y = response,
             title = paste(response, "~", predictor))

      # Create boxplot for log(response) ~ predictor
      plot2 <- df |>
        ggplot(aes(x = .data[[predictor]], y = log(.data[[response]]))) +
        geom_boxplot() +
        labs(x = predictor, y = paste("log(", response, ")"),
             title = paste("log(", response, ") ~", predictor))

      # Create boxplot for sqrt(response) ~ predictor
      plot3 <- df |>
        ggplot(aes(x = .data[[predictor]], y = sqrt(.data[[response]]))) +
        geom_boxplot() +
        labs(x = predictor, y = paste("sqrt(", response, ")"),
             title = paste("sqrt(", response, ") ~", predictor))
    } else {
      # Skip other types
      next
    }

    # Combine plots using patchwork
    combined_plot <- plot1 / plot2 / plot3

    # Append combined plot to list
    plot_list[[predictor]] <- combined_plot
  }

  # Print all plots
  for (plot in plot_list) {
    print(plot)
  }
}

# Indices of at most n evenly spaced elements out of n_total. Used to plot
# fewer points without the random number generator, so that thinning a plot
# doesn't change the random samples of the following chunks.
thin_idx <- function(n_total, n = 20000) {
  unique(round(seq(1, n_total, length.out = min(n, n_total))))
}

ggResidualPlots <- function(model, frac = 1, max_points = 20000) {
  # Extract residuals and fitted values. At most max_points rows are
  # plotted: sample_frac() already shuffles the rows, so the first ones
  # are a random subset.
  df <- augment(model) |>
    sample_frac(frac) |>
    slice_head(n = max_points)

  # Identify continuous and discrete predictors
  all_terms <- attr(terms(model), "term.labels")
  predictors <- all_terms[attr(terms(model), "order") == 1]

  continuous_predictors <- predictors[sapply(df[predictors],
                                             \(x) !is.factor(x))]

  # Create residual plots for each predictor
  plots <- lapply(predictors, function(predictor) {
    if (predictor %in% continuous_predictors) {
      ggplot(df, aes(x = .data[[predictor]], y = .resid)) +
        geom_point() +
        geom_hline(yintercept = 0, linetype = "dashed") +
        geom_smooth(method = "gam") +
        labs(x = predictor, y = "Residuals")
    } else {
      ggplot(df, aes(x = .data[[predictor]], y = .resid)) +
        geom_boxplot() +
        labs(x = predictor, y = "Residuals")
    }
  })

  # Create a residual plot for fitted values
  fitted_plot <- ggplot(df, aes(x = .fitted, y = .resid)) +
    geom_point() +
    geom_hline(yintercept = 0, linetype = "dashed") +
    # e.g. a model with a single factor has few distinct fitted values
    geom_smooth(method = "gam",
                formula = y ~ s(x, bs = "cs",
                                k = min(10, n_distinct(df$.fitted)))) +
    labs(x = "Fitted values", y = "Residuals")

  rows <- ceiling(length(plots) / 2)

  # Combine all plots
  combined_plot <- wrap_plots(plots, ncol = 2) /
    fitted_plot +
    plot_layout(heights = c(rows, 1.3))

  return(combined_plot)
}

gg_qqplot <- function(model, frac = 1, max_points = 20000) {
  df <- augment(model)
  df <- df[thin_idx(nrow(df), max_points), ]
  ggplot(df, mapping = aes(sample = .std.resid)) +
    stat_qq_band() +
    stat_qq_line() +
    stat_qq_point() +
    labs(x = "Theoretical quantiles", y = "Standardized residuals",
         title = "Residuals QQ plot")
}

gg_pathplot <- function(cv_fit, num_coef_breaks = 15, max_overlaps = 20) {
  # credits:
  # https://stackoverflow.com/questions/36656752/plotting-cv-glmnet-in-r
  # https://gist.github.com/gunthergl/bc1202b93b672e384c77da9b3769b91d

  betas <- as.matrix(cv_fit$glmnet.fit$beta)
  lambdas <- log(cv_fit$lambda)
  non_zeros <- cv_fit$nzero
  names(lambdas) <- colnames(betas)

  tmp_nzero_breaks <- labeling::extended(range(lambdas)[1],
                                         range(lambdas)[2],
                                         m = num_coef_breaks)

  which_closest_lambda_to_breaks <- unlist(lapply(
    tmp_nzero_breaks,
    function(x) which.min(abs(lambdas - x))
  ))
  closest_lambda_to_breaks <- lambdas[which_closest_lambda_to_breaks]
  closest_lambda_to_breaks_labels <- non_zeros[which_closest_lambda_to_breaks]

  as.data.frame(betas) |>
    tibble::rownames_to_column("variable") |>
    pivot_longer(-variable) |>
    mutate(lambda = lambdas[name],
           non_zero = non_zeros[name]) |>
    ggplot(aes(x = lambda, y = value, col = variable)) +
    geom_line() +
    geom_vline(xintercept = log(cv_fit$lambda.1se),
               col = "red",
               linetype = "dashed") +
    geom_label_repel(
      data = ~ subset(.x, lambda == min(lambda)),
      aes(label = variable), nudge_x = -0.5, max.overlaps = max_overlaps,
    ) +
    scale_x_continuous(
      breaks = seq(floor(min(lambdas)),
                   ceiling(max(lambdas)),
                   by = 1),
      sec.axis = sec_axis(~ .,
                          breaks = closest_lambda_to_breaks,
                          labels = closest_lambda_to_breaks_labels)
    ) +
    labs(x = "Log Lambda", y = "Coefficients",
         title = "Path plot") +
    theme(legend.position = "none")
}

mse <- function(y, y_hat) {
  mean((y - y_hat)^2)
}

rmse <- function(y, y_hat) {
  sqrt(mse(y, y_hat))
}

mae <- function(y, y_hat) {
  mean(abs(y - y_hat))
}

mape <- function(y, y_hat) {
  mean(abs((y - y_hat) / y))
}

regr_errors <- function(y, y_hat) {
  # relative errors first: the time goes from less than an hour to several
  # days, so the errors in hours mostly measure the longest races
  list(mape = mape(y, y_hat),
       rmse_log = rmse(log(y), log(y_hat)),
       mae = mae(y, y_hat))
}

count_errors <- function(y, y_hat) {
  list(mse = mse(y, y_hat),
       rmse = rmse(y, y_hat),
       mae = mae(y, y_hat))
}

build_error_table <- function(...) {
  args <- list(...)
  error_table <- matrix(ncol = length(args), nrow = length(unlist(args[[1]])))

  for (i in seq_along(args)) {
    error_vector <- unlist(args[[i]])
    error_table[, i] <- error_vector
  }
  rownames(error_table) <- names(unlist(args[[1]]))
  colnames(error_table) <- names(args)

  return(error_table)
}

race_folds <- function(race_id, k = 10) {
  # Assign each race to one of k folds, so that all the results of a race
  # are in the same fold. The results of the same race are correlated, so
  # splitting them between folds would make the validation optimistic.
  races <- unique(race_id)
  race_fold <- sample(rep(seq_len(k), length.out = length(races)))
  race_fold[match(race_id, races)]
}

compute_k_fold_cv_errors <- function(fit_function,
                                     predict_function,
                                     error_function,
                                     data,
                                     response,
                                     k,
                                     fix_data_fun = NULL) {
  # Create k folds of whole races
  folds <- race_folds(data$race_id, k)

  # Initialize a list to store error metrics for each fold
  error_list <- list()

  # For each fold, fit the model on all other data,
  # and then predict and compute error on the fold
  for (i in 1:k) {
    # Separate the data
    test_indexes <- which(folds == i, arr.ind = TRUE)
    test_data <- data[test_indexes, ]
    train_data <- data[-test_indexes, ]

    # Fix the data if needed
    if (!is.null(fix_data_fun)) {
      new_data <- fix_data_fun(train_data, test_data)
      train_data <- new_data[["train"]]
      test_data <- new_data[["test"]]
    }

    # Fit the model on the training data
    model <- fit_function(train_data)

    # Predict on the test data
    y_hat <- predict_function(model, test_data)

    # Compute error metrics
    error_metrics <- error_function(test_data[, response], y_hat)

    # Store the error metrics
    error_list[[i]] <- error_metrics

    # Free the model and the data of this fold before fitting the next
    # one, so that with big samples only one fit is in memory at a time
    rm(model, y_hat, train_data, test_data)
    if (!is.null(fix_data_fun)) rm(new_data)
    invisible(gc())
  }

  # Compute the mean of each error metric across all folds
  mean_errors <- sapply(names(error_list[[1]]), function(i) {
    mean(sapply(error_list, function(x) x[[i]]))
  }, USE.NAMES = TRUE)

  # Return the mean of each error metric across all folds
  return(mean_errors)
}

## ---- load_data ----
# load main dataset
trail_clean <- read.csv("data/trail-clean.csv",
                        stringsAsFactors = FALSE,
                        na.strings = c(""))

# fix data types
trail_clean$date <- as.Date(trail_clean$date, "%Y-%m-%d")
trail_clean$gender <- as.factor(trail_clean$gender)
trail_clean$weather_code <- as.factor(trail_clean$weather_code)

# load nations data (nation -> continent)
nations <- read.csv("data/nations.csv",
                    stringsAsFactors = TRUE,
                    na.strings = c(""),
                    row.names = "nation")

## ---- drop_exotic_races ----
races_to_drop <- c("2021/71788", "2021/71789", "2021/68591",
                   "2014/8106", "2017/29209", "2022/78956", "2022/79716")
trail <- trail_clean |>
  filter(!(race_id %in% races_to_drop))

## ---- fit_elevation_mod ----
fit_elevation_mod <- function(train_df, residual_diagnostic = FALSE) {
  elev_train <- train_df |>
    distinct(race_id, .keep_all = TRUE) |>
    select(distance, elevation_gain)

  # fit model
  mod <- lm(log1p(elevation_gain) ~ log(distance), data = elev_train)

  if (residual_diagnostic) {
    print(summary(mod))
    print(ggResidualPlots(mod, frac = 0.4))
    print(gg_qqplot(mod, frac = 0.4))
  }

  return(mod)
}

## ---- transform_dataset_function ----
transform_dataset <- function(df, elev_gain_mod, nations) {
  df <- df |>
    # 1. add elevation_change and drop elevation_loss
    mutate(elevation_change = elevation_gain - elevation_loss) |>
    select(-elevation_loss) |>

    # 2. add elevation_delta and drop elevation_min and elevation_avg
    mutate(elevation_delta = elevation_max - elevation_min) |>
    select(-elevation_min, -elevation_avg) |>

    # 3. add temperature_delta and drop temperature_min and temperature_mean
    mutate(temperature_delta = temperature_max - temperature_min) |>
    select(-temperature_min, -temperature_mean) |>

    # 4. add terrain_type categorical variable and drop terrain_type_paths
    mutate(terrain_type = as.factor(case_when(
      terrain_type_roads >= 0.75 ~ "road",
      terrain_type_paths >= 0.75 ~ "path",
      terrain_type_tracks >= 0.75 ~ "track",
      .default = "mixed"
    ))) |>
    mutate(terrain_type = relevel(terrain_type, ref = "mixed")) |>
    select(-terrain_type_paths) |>

    # 5. group nations by continent
    mutate(runner_continent = nations[nationality, "continent"]) |>
    mutate(runner_continent = relevel(runner_continent, ref = "Europe")) |>
    select(-nationality) |>

    # 6. group weather_code by weather
    mutate(weather = as.factor(case_match(
      as.character(weather_code),
      c("0", "1", "2", "3") ~ "good",
      c("45", "48", "51", "53", "55", "56", "71") ~ "light_prec",
      c("57", "61", "63", "66", "73") ~ "moderate_prec",
      c("65", "67", "75", "77", "80", "81",
        "82", "85", "86", "95", "96", "99") ~ "heavy_prec",
    ))) |>
    mutate(weather = relevel(weather, ref = "good")) |>
    select(-weather_code) |>

    # 7. add elevation_gain_res
    mutate(elevation_gain_res = log1p(elevation_gain)
      - predict(elev_gain_mod, data.frame(distance = distance))
    ) |>

    # relevel other categorical variables
    mutate(gender = relevel(gender, ref = "M")) |>

    # drop NAs due to unknown nationality code
    na.omit()

  return(df)
}
