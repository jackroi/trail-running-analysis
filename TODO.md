# TODO

- Set base level for factors

- Maybe try baseline model (eg: log(time) ~ distance)

- fig.width (maybe =10) and fig.height in knitr options

- Try to use residual of elevation ~ distance to predict time

- Maybe print eda plots in a row for same predictor. use wrap_plot(ncol=3)

- Maybe try to evaluate missing at random hypothesis using residual of
  log(time) ~ log(distance)

- Explain a good amount of the variability of the response variable,
  but of course it can't capture the individual ability of the athletes, ...


- TODO(
  rank???????????  (maybe relative position: rank / participants
                    to be **invariant** to the number of participants)
                   (I think I prefer to drop it because it's not a variable
                    that describes the races, and I want to predict the
                    time depending only on the race information)
                   (If I add rank, also participants becomes important
                    because it's harder to be in the first positions
                    if a lot of participants (TODO useful also for winner time))
)
