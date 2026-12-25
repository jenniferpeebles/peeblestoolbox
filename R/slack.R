# Adapted from the FBI crime data project's Script 18b.
slack_table <- function(data, title = NULL, notes = NULL, digits = 1L,
                        numeric_columns = NULL, na = "NA") {
  if (!is.data.frame(data) || !ncol(data)) stop("Supply a data frame with columns.")
  if (!is.character(na) || length(na) != 1L || is.na(na)) {
    stop("Supply one missing-value label.")
  }
  if (!is.numeric(digits) || length(digits) != 1L || !digits %in% 0:15) {
    stop("Use a whole number of decimal places from 0 to 15.")
  }
  if (any(vapply(data, function(x) is.list(x) || !is.null(dim(x)), logical(1)))) {
    stop("Use simple vector columns.")
  }
  numeric <- vapply(data, is.numeric, logical(1))
  format_cols <- numeric
  if (!is.null(numeric_columns)) {
    if (!is.character(numeric_columns) || anyNA(numeric_columns) ||
        !all(numeric_columns %in% names(data)[numeric])) {
      stop("Choose numeric column names from data.")
    }
    format_cols <- numeric & names(data) %in% numeric_columns
  }

  # Pad by displayed character width, independent of console width and max.print.
  columns <- lapply(seq_along(data), function(i) {
    x <- data[[i]]
    values <- as.character(x)
    present <- !is.na(x)
    if (format_cols[i] && any(present)) {
      values[present] <- formatC(x[present], format = "f", digits = digits,
                                 big.mark = ",", decimal.mark = ".")
    }
    values[!present] <- na
    cells <- c(names(data)[i], values)
    cells[is.na(cells)] <- ""
    cells <- gsub("[\\r\\n\\t]+", " ", cells, perl = TRUE)
    widths <- nchar(cells, type = "width")
    width <- max(1L, widths)
    spaces <- strrep(" ", width - widths)
    padded <- if (numeric[i]) paste0(spaces, cells) else paste0(cells, spaces)
    c(padded[1L], strrep("-", width), padded[-1L])
  })
  rows <- trimws(do.call(paste, c(columns, list(sep = "  "))), which = "right")
  if (any(grepl("```", rows, fixed = TRUE))) {
    stop("Remove triple backticks from table headers or cells.")
  }
  paste(c(title, "```", rows, "```", notes), collapse = "\n")
}
