library(peeblestoolbox)
rates <- data.frame(year = 2020:2021, area = c("Atlanta", "US"),
                    rate = c(1234.5, NA_real_))
msg <- slack_table(rates, "Rates", c("Source", "Note"), numeric_columns = "rate")
stopifnot(identical(msg, paste(c(
  "Rates", "```", "year  area        rate", "----  -------  -------",
  "2020  Atlanta  1,234.5", "2021  US            NA", "```", "Source", "Note"
), collapse = "\n")))
stopifnot(
  identical(slack_table(data.frame(x = 2)), "```\n  x\n---\n2.0\n```"),
  identical(slack_table(rates[0, ]), "```\nyear  area  rate\n----  ----  ----\n```"),
  grepl("A B", slack_table(data.frame(x = "A\nB")), fixed = TRUE),
  inherits(try(slack_table(data.frame(x = "```")), silent = TRUE), "try-error"),
  inherits(try(slack_table(rates, numeric_columns = "area"), silent = TRUE), "try-error")
)
