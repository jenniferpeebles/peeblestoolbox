# Name fragments that usually mark identifiers, which should often stay text.
.identifier_name_pattern <- "(^|_)(id|num|number|zip|fips|code|sic|naics|cas|frs|trifd|srs)($|_)"

#' Suggest MySQL column types by checking every value in a data frame
#'
#' @param data A data frame. Converted to character for scanning.
#' @param max_varchar Longest text length to store as VARCHAR(n) before
#'   falling back to TEXT. Default 255.
#' @param mostly_numeric_share A column whose non-numeric values make up no
#'   more than this share of nonblank values is reported with examples of
#'   those values, so you can decide what to do with them.
#' @return A data frame with one row per column.
#' @export
warehouse_suggest_types <- function(data, max_varchar = 255L, mostly_numeric_share = 0.02) {
  if (!is.data.frame(data)) stop("`data` must be a data frame.", call. = FALSE)

  if (!ncol(data) || anyNA(names(data)) || any(!nzchar(names(data))) || anyDuplicated(names(data))) {
    stop("Supply unique, nonempty column names.", call. = FALSE)
  }
  if (!is.numeric(max_varchar) || length(max_varchar) != 1L || !max_varchar %in% 1:255 ||
      !is.numeric(mostly_numeric_share) || length(mostly_numeric_share) != 1L ||
      !is.finite(mostly_numeric_share) || mostly_numeric_share < 0 || mostly_numeric_share > 1) {
    stop("Use max_varchar of 1 to 255 and mostly_numeric_share of 0 to 1.", call. = FALSE)
  }

  profile_one <- function(column) {
    raw_values <- as.character(data[[column]])
    trimmed <- trimws(raw_values)
    blank <- is.na(trimmed) | trimmed == ""
    values <- trimmed[!blank]
    n <- length(values)

    # ----- Tests -----
    is_int <- grepl("^[-+]?[0-9]+$", values)
    # Only purely numeric values with a leading zero (such as "00123").
    # Text like "0123 Main St" is not a leading-zero number.
    has_leading_zero <- grepl("^[-+]?0[0-9]+$", values)
    int_ok <- is_int & !has_leading_zero
    dec_ok <- grepl("^[-+]?[0-9]*\\.?[0-9]+$", values) & !has_leading_zero
    date_ok <- grepl("^[0-9]{4}-[0-9]{2}-[0-9]{2}$", values) &
      !is.na(suppressWarnings(as.Date(values, format = "%Y-%m-%d")))

    fail_int <- n - sum(int_ok)
    fail_dec <- n - sum(dec_ok)
    fail_date <- n - sum(date_ok)
    max_length <- if (n) max(nchar(values)) else 0L
    varchar_type <- if (max_length <= max_varchar) {
      sprintf("VARCHAR(%d)", max(max_length, 1L))
    } else {
      "TEXT"
    }

    notes <- character()
    examples <- character()
    suggested <- NA_character_

    # ----- Choose the narrowest type with no failures -----
    if (n == 0) {
      suggested <- "VARCHAR(1)"
      notes <- c(notes, "all values blank; type cannot be inferred")
    } else if (fail_int == 0) {
      # Compare digits directly to avoid rounding at signed BIGINT limits.
      digits <- sub("^[-+]", "", values)
      fits <- function(positive, negative) {
        limit <- ifelse(startsWith(values, "-"), negative, positive)
        all(nchar(digits) < nchar(limit) |
              (nchar(digits) == nchar(limit) & digits <= limit))
      }
      suggested <- if (fits("2147483647", "2147483648")) {
        "INT"
      } else if (fits("9223372036854775807", "9223372036854775808")) {
        "BIGINT"
      } else {
        varchar_type
      }
    } else if (fail_dec == 0) {
      fraction_digits <- nchar(sub("^[^.]*\\.?", "", values))
      integer_digits <- nchar(sub("\\..*$", "", sub("^[-+]", "", values)))
      scale <- max(fraction_digits)
      precision <- max(integer_digits) + scale
      suggested <- if (precision <= 65 && scale <= 30) {
        sprintf("DECIMAL(%d,%d)", max(precision, 1L), scale)
      } else {
        varchar_type
      }
    } else if (fail_date == 0) {
      suggested <- "DATE"
    } else {
      suggested <- varchar_type
    }

    # ----- Notes that explain the choice -----
    if (any(has_leading_zero)) {
      notes <- c(notes, "has leading zeros; kept as text so they are not lost")
    }
    if (grepl(.identifier_name_pattern, column, ignore.case = TRUE) && grepl("INT|DECIMAL|DATE", suggested)) {
      notes <- c(notes, "name looks like an identifier; confirm numeric type is wanted")
    }

    # ----- Examples of values that break a mostly numeric column -----
    mostly_numeric <- n > 0 && fail_dec > 0 && fail_dec <= n * mostly_numeric_share
    if (mostly_numeric) {
      breaking <- unique(values[!dec_ok])
      examples <- utils::head(breaking, 3L)
      notes <- c(notes, paste0(fail_dec, " non-numeric value(s); review examples"))
    }

    data.frame(
      column = column,
      nonblank_n = n,
      blank_n = sum(blank),
      max_length = max_length,
      fail_int = fail_int,
      fail_decimal = fail_dec,
      fail_date = fail_date,
      suggested_type = suggested,
      note = paste(notes, collapse = "; "),
      examples_breaking_numeric = paste(examples, collapse = " | ")
    )
  }

  do.call(rbind, lapply(names(data), profile_one))
}

# =========================================================
# MERGE PROFILES ACROSS YEARS
# =========================================================
# A column's type must hold every year's values. Years with no nonblank
# values are ignored for the type (they say nothing about size). The merged
# type is the widest one that fits all active years:
#   - all DATE            -> DATE
#   - all INT/BIGINT      -> INT, or BIGINT if any year needed it
#   - INT/BIGINT/DECIMAL  -> DECIMAL sized for the largest integer part and
#                            the longest fraction across years
#   - anything else       -> VARCHAR sized to the longest value, or TEXT
#                            above 255 characters

# Read a suggested type into its kind and size.
.parse_suggested_type <- function(type) {
  if (type == "INT") return(list(kind = "INT", int_digits = 10L, scale = 0L))
  if (type == "BIGINT") return(list(kind = "INT", int_digits = 19L, scale = 0L))
  if (type == "DATE") return(list(kind = "DATE", int_digits = 0L, scale = 0L))
  decimal <- regmatches(type, regexec("^DECIMAL\\(([0-9]+),([0-9]+)\\)$", type))[[1]]
  if (length(decimal)) {
    precision <- as.integer(decimal[2])
    scale <- as.integer(decimal[3])
    return(list(kind = "DECIMAL", int_digits = precision - scale, scale = scale))
  }
  list(kind = "OTHER", int_digits = 0L, scale = 0L)
}

# Merge one column's per-year suggestions into a single type.
.merge_column_type <- function(types, max_lengths, nonblank_n) {
  active <- nonblank_n > 0
  types <- types[active]
  max_lengths <- max_lengths[active]
  if (!length(types)) return("VARCHAR(1)")

  parsed <- lapply(types, .parse_suggested_type)
  kinds <- vapply(parsed, function(p) p$kind, character(1))

  if (all(kinds == "DATE")) return("DATE")
  if (all(kinds == "INT")) {
    return(if (any(types == "BIGINT")) "BIGINT" else "INT")
  }
  if (all(kinds %in% c("INT", "DECIMAL"))) {
    integer_digits <- max(vapply(parsed, function(p) p$int_digits, integer(1)))
    scale <- max(vapply(parsed, function(p) p$scale, integer(1)))
    precision <- integer_digits + scale
    if (precision <= 65L && scale <= 30L) {
      return(sprintf("DECIMAL(%d,%d)", max(precision, 1L), scale))
    }
  }
  longest <- max(max_lengths)
  if (longest <= 255L) sprintf("VARCHAR(%d)", max(longest, 1L)) else "TEXT"
}

#' Merge per-year type profiles into one type per column
#'
#' @param profiles A named list of profiles from warehouse_suggest_types(),
#'   one per year. Names are the years.
#' @return A data frame with one row per column: `final_type`, `types_by_year`,
#'   and `years_with_values`. Column order follows the first profile.
#' @export
warehouse_merge_type_profiles <- function(profiles) {
  if (!is.list(profiles) || !length(profiles) || is.null(names(profiles)) ||
      anyNA(names(profiles)) || any(!nzchar(names(profiles))) || anyDuplicated(names(profiles))) {
    stop("Supply a uniquely named list of profiles.", call. = FALSE)
  }
  fields <- c("column", "suggested_type", "max_length", "nonblank_n")
  combined <- do.call(rbind, lapply(names(profiles), function(yr) {
    p <- profiles[[yr]]
    if (!is.data.frame(p) || !nrow(p) || !all(fields %in% names(p)) ||
        anyDuplicated(p$column) || anyNA(p[fields])) {
      stop("Invalid profile: ", yr, call. = FALSE)
    }
    data.frame(p[fields], year = yr)
  }))
  columns <- unique(as.character(combined$column))
  groups <- split(combined, factor(combined$column, levels = columns))
  do.call(rbind, unname(lapply(groups, function(p) {
    data.frame(
      column = as.character(p$column[1L]),
      final_type = .merge_column_type(p$suggested_type, p$max_length, p$nonblank_n),
      types_by_year = paste0(p$year, ":", p$suggested_type, collapse = "; "),
      years_with_values = sum(p$nonblank_n > 0)
    )
  })))
}

# =========================================================
# BUILD CREATE TABLE STATEMENTS
# =========================================================
# Pure string builder, no database connection needed. Only checked
# identifiers and whitelisted types reach the SQL text. Anything else
# stops with an error; nothing is escaped or patched up silently.

.allowed_type_pattern <- "^(INT|BIGINT|DATE|TEXT|VARCHAR\\([0-9]{1,3}\\)|DECIMAL\\([0-9]{1,2},[0-9]{1,2}\\))$"

.check_one_type <- function(type) {
  if (!grepl(.allowed_type_pattern, type)) return(FALSE)
  varchar <- regmatches(type, regexec("^VARCHAR\\(([0-9]+)\\)$", type))[[1]]
  if (length(varchar)) {
    n <- as.integer(varchar[2])
    return(n >= 1L && n <= 255L)
  }
  decimal <- regmatches(type, regexec("^DECIMAL\\(([0-9]+),([0-9]+)\\)$", type))[[1]]
  if (length(decimal)) {
    precision <- as.integer(decimal[2])
    scale <- as.integer(decimal[3])
    return(precision >= 1L && precision <= 65L && scale <= precision && scale <= 30L)
  }
  TRUE
}

#' Write a CREATE TABLE statement from reviewed column types
#'
#' @param table Table name. Letters, digits and underscores only.
#' @param column_types A data frame with columns `column` (lowercase letters,
#'   digits and underscores) and `final_type` (INT, BIGINT, DATE, TEXT,
#'   VARCHAR(1-255) or DECIMAL(p,s)).
#' @return A single character string containing the SQL.
#' @export
warehouse_create_table_sql <- function(table, column_types) {
  if (!is.character(table) || length(table) != 1L || is.na(table) || nchar(table) > 64L || !grepl("^[A-Za-z0-9_]+$", table)) {
    stop("`table` must be one name of letters, digits and underscores.", call. = FALSE)
  }
  if (!is.data.frame(column_types) || !nrow(column_types) || !all(c("column", "final_type") %in% names(column_types))) {
    stop("`column_types` needs `column` and `final_type` columns.", call. = FALSE)
  }
  columns <- as.character(column_types$column)
  types <- as.character(column_types$final_type)
  if (anyDuplicated(columns)) stop("Duplicate column names: ", paste(columns[duplicated(columns)], collapse = ", "), call. = FALSE)
  bad_names <- columns[is.na(columns) | nchar(columns) > 64L | !grepl("^[a-z0-9_]+$", columns)]
  if (length(bad_names)) stop("Column names must be lowercase letters, digits and underscores: ", paste(bad_names, collapse = ", "), call. = FALSE)
  bad_types <- columns[!vapply(types, .check_one_type, logical(1))]
  if (length(bad_types)) {
    stop("Unsupported or out-of-range type for: ", paste(bad_types, collapse = ", "), call. = FALSE)
  }

  definitions <- paste0("  `", columns, "` ", types, collapse = ",\n")
  paste0(
    "CREATE TABLE `", table, "` (\n", definitions,
    "\n) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci"
  )
}
