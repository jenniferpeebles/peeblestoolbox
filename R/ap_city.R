# U.S. dateline exceptions from issue #20, December 14, 2026.
.ap_standalone <- c(
  atlanta = "GA", baltimore = "MD", boston = "MA", chicago = "IL",
  cincinnati = "OH", cleveland = "OH", dallas = "TX", denver = "CO",
  detroit = "MI", honolulu = "HI", houston = "TX", indianapolis = "IN",
  "las vegas" = "NV", "los angeles" = "CA", miami = "FL", milwaukee = "WI",
  minneapolis = "MN", "new orleans" = "LA", "new york" = "NY",
  "oklahoma city" = "OK", philadelphia = "PA", phoenix = "AZ",
  pittsburgh = "PA", "st. louis" = "MO", "salt lake city" = "UT",
  "san antonio" = "TX", "san diego" = "CA", "san francisco" = "CA",
  seattle = "WA", washington = "DC"
)

.ap_states <- c(
  AL = "Ala.", AK = "Alaska", AZ = "Ariz.", AR = "Ark.", CA = "Calif.",
  CO = "Colo.", CT = "Conn.", DE = "Del.", DC = "D.C.", FL = "Fla.",
  GA = "Ga.", HI = "Hawaii", ID = "Idaho", IL = "Ill.", IN = "Ind.",
  IA = "Iowa", KS = "Kan.", KY = "Ky.", LA = "La.", ME = "Maine",
  MD = "Md.", MA = "Mass.", MI = "Mich.", MN = "Minn.", MS = "Miss.",
  MO = "Mo.", MT = "Mont.", NE = "Neb.", NV = "Nev.", NH = "N.H.",
  NJ = "N.J.", NM = "N.M.", NY = "N.Y.", NC = "N.C.", ND = "N.D.",
  OH = "Ohio", OK = "Okla.", OR = "Ore.", PA = "Pa.", PR = "Puerto Rico",
  RI = "R.I.", SC = "S.C.", SD = "S.D.", TN = "Tenn.", TX = "Texas",
  UT = "Utah", VT = "Vt.", VA = "Va.", WA = "Wash.", WV = "W.Va.",
  WI = "Wis.", WY = "Wyo."
)

.ap_state_code <- function(x) {
  ref <- .state_reference()
  labels <- c(ref$state_abbr, ref$state_name, ref$state_fips, .ap_states)
  codes <- c(rep(ref$state_abbr, 3L), names(.ap_states))
  x <- tolower(trimws(as.character(x)))
  x <- sub("^([0-9])$", "0\\1", x)
  result <- codes[match(x, tolower(labels))]
  bad <- !is.na(x) & nzchar(x) & is.na(result)
  if (any(bad)) stop("Unknown state: ", x[which(bad)[1L]], call. = FALSE)
  result
}

ap_city <- function(city, state) {
  if (is.null(state) || !length(state) %in% c(1L, length(city))) {
    stop("Supply one state or one per city.", call. = FALSE)
  }
  if (!length(city)) return(character())
  state <- rep_len(.ap_state_code(state), length(city))
  city <- trimws(as.character(city))
  qualified <- !is.na(city) & grepl(",", city, fixed = TRUE)
  if (any(qualified)) {
    suffix <- .ap_state_code(sub("^[^,]*,", "", city[qualified]))
    if (any(suffix != state[qualified], na.rm = TRUE)) {
      stop("City suffix conflicts with the supplied state.", call. = FALSE)
    }
    city[qualified] <- trimws(sub(",.*$", "", city[qualified]))
  }
  key <- tolower(gsub("[[:space:]]+", " ", city))
  key <- sub("^st louis$", "st. louis", key)
  standalone <- .ap_standalone[key]
  result <- paste(city, .ap_states[state], sep = ", ")
  keep <- !is.na(standalone) & !is.na(state) & standalone == state
  result[keep] <- city[keep]
  result[is.na(city) | !nzchar(city) | is.na(state)] <- NA_character_
  result
}
