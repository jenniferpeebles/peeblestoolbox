.mysql_review_names <- function(x) {
  x <- chartr("ABCDEFGHIJKLMNOPQRSTUVWXYZ", "abcdefghijklmnopqrstuvwxyz", x)
  x <- gsub("[^a-z0-9]+", "_", x)
  x <- gsub("^_|_$", "", x)
  x[!nzchar(x)] <- "field"
  # Reserve space for suffixes, including when long names share a prefix.
  make.unique(substr(x, 1L, 64L - nchar(length(x)) - 1L), sep = "_")
}

.warehouse_review <- function(data) {
  if (!is.data.frame(data) ||
      any(vapply(data, function(x) is.list(x) || !is.null(dim(x)), logical(1)))) {
    stop("Supply a data frame with simple vector columns.", call. = FALSE)
  }
  profile <- warehouse_suggest_types(data)
  review <- data.frame(
    r_column = names(data),
    r_class = unname(vapply(data, function(x) paste(class(x), collapse = "/"), character(1))),
    stringsAsFactors = FALSE
  )
  # Escape formula-like text for spreadsheet display without changing the data.
  display <- function(x) sub("^([[:space:]]*['=+@-])", "'\\1", x)
  review$r_column <- display(review$r_column)
  for (i in 1:5) {
    review[[paste0("value_", i)]] <- if (i > nrow(data)) "" else {
      vapply(data, function(x) {
        if (is.na(x[i])) return("<NA>")
        if (is.numeric(x)) as.character(x[i]) else display(as.character(x[i]))
      }, character(1))
    }
  }
  review$proposed_name <- .mysql_review_names(names(data))
  review$proposed_type <- profile$suggested_type
  review$note <- profile$note
  review$override_name <- ""
  review$override_type <- ""
  review$approved <- ""
  review
}

warehouse_export_review <- function(data, file, overwrite = FALSE) {
  if (file.exists(file) && !isTRUE(overwrite)) {
    stop("Review file already exists. Use overwrite = TRUE to replace it.", call. = FALSE)
  }
  review <- .warehouse_review(data)
  utils::write.csv(review, file, row.names = FALSE, fileEncoding = "UTF-8")
  invisible(review)
}

warehouse_read_review <- function(data, file) {
  review <- utils::read.csv(file, colClasses = "character", check.names = FALSE,
                            na.strings = character(), encoding = "UTF-8")
  names(review)[1L] <- sub("^\ufeff", "", names(review)[1L], useBytes = TRUE)
  expected <- .warehouse_review(data)
  if (anyDuplicated(names(review)) || !all(names(expected) %in% names(review))) {
    stop("Missing or duplicate review headers. Start from the exported CSV.", call. = FALSE)
  }
  if (anyDuplicated(review$r_column) || !setequal(review$r_column, expected$r_column)) {
    stop("Review must contain each original column exactly once.", call. = FALSE)
  }
  review <- review[match(expected$r_column, review$r_column), , drop = FALSE]
  for (key in c("r_class", "proposed_name", "proposed_type")) {
    if (!identical(review[[key]], expected[[key]])) {
      stop("Review mismatch in ", key, ". Use override fields or export again.", call. = FALSE)
    }
  }
  pending <- !toupper(trimws(review$approved)) %in% c("YES", "TRUE", "1")
  if (any(pending)) {
    stop("Approval required for: ", paste(names(data)[pending], collapse = ", "), call. = FALSE)
  }
  choose <- function(override, proposed) {
    override <- trimws(override)
    ifelse(nzchar(override), override, proposed)
  }
  result <- data.frame(
    r_column = names(data),
    column = choose(review$override_name, review$proposed_name),
    final_type = toupper(choose(review$override_type, review$proposed_type))
  )
  # Apply the SQL writer's identifier and type checks before returning the mapping.
  warehouse_create_table_sql("review", result)
  result
}
