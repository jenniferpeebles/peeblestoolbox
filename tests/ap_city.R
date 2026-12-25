library(peeblestoolbox)

cities <- c("Atlanta", "Baltimore", "Boston", "Chicago", "Cincinnati",
            "Cleveland", "Dallas", "Denver", "Detroit", "Honolulu", "Houston",
            "Indianapolis", "Las Vegas", "Los Angeles", "Miami", "Milwaukee",
            "Minneapolis", "New Orleans", "New York", "Oklahoma City",
            "Philadelphia", "Phoenix", "Pittsburgh", "St. Louis", "Salt Lake City",
            "San Antonio", "San Diego", "San Francisco", "Seattle", "Washington")
states <- strsplit(paste("GA MD MA IL OH OH TX CO MI HI TX IN NV CA FL WI",
                         "MN LA NY OK PA AZ PA MO UT TX CA CA WA DC"), " ")[[1]]
labels <- ap_city(c("Atlanta, Georgia", "Athens, GA", "Dallas", "Washington"), 13)
stopifnot(
  identical(ap_city(cities, states), cities),
  identical(labels, c("Atlanta", "Athens, Ga.", "Dallas, Ga.", "Washington, Ga.")),
  identical(ap_city(labels, "Ga."), labels),
  identical(ap_city(c("Atlanta", "Charlotte", "ST. LOUIS", "Boise"),
                    c("TX", "North Carolina", "MO", "ID")),
            c("Atlanta, Texas", "Charlotte, N.C.", "ST. LOUIS", "Boise, Idaho")),
  all(is.na(ap_city(c(NA, "", "Miami"), c("GA", "GA", NA)))),
  identical(ap_city(character(), "GA"), character()),
  inherits(try(ap_city("Athens, GA", "OH"), silent = TRUE), "try-error"),
  inherits(try(ap_city("Athens", "ZZ"), silent = TRUE), "try-error"),
  inherits(try(ap_city("Athens", c("GA", "OH")), silent = TRUE), "try-error")
)
