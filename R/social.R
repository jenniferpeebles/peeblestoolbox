save_peebles_social <- function(
    plot, filename, platforms = c("twitter", "threads", "bluesky"),
    folder = file.path("output", "graphics", "social"),
    width = NULL, height = NULL, overwrite = FALSE
) {
  if (!inherits(plot, "ggplot")) stop("Supply a ggplot object.", call. = FALSE)
  if (!is.character(filename) || length(filename) != 1L || is.na(filename) ||
      grepl("[/\\\\]", filename)) stop("Supply a filename without folders.")
  stem <- sub("\\.png$", "", trimws(filename), ignore.case = TRUE)
  if (!nzchar(stem)) stop("Supply a nonempty filename.")
  platforms <- tolower(trimws(platforms))
  platforms[platforms %in% "x"] <- "twitter"
  platforms <- unique(platforms)
  if (!length(platforms) || !all(platforms %in% c("twitter", "threads", "bluesky"))) {
    stop("Choose twitter (or x), threads or bluesky.", call. = FALSE)
  }
  pixels <- function(x) {
    is.numeric(x) && length(x) == 1L && is.finite(x) && x > 0 && x == floor(x)
  }
  if (is.null(width) && is.null(height)) {
    width <- ifelse(platforms == "twitter", 1600, 1200)
    height <- ifelse(platforms == "twitter", 900, 1200)
  } else if (pixels(width) && pixels(height)) {
    width <- rep(width, length(platforms))
    height <- rep(height, length(platforms))
  } else {
    stop("Supply both width and height as positive whole pixels.")
  }

  paths <- file.path(folder, paste0(stem, "_", platforms, ".png"))
  if (length(paths) != length(platforms) || anyNA(paths) || length(folder) != 1L ||
      !nzchar(folder)) stop("Supply one output folder.")
  if (!isTRUE(overwrite) && any(file.exists(paths))) {
    stop("Output already exists: ", paths[which(file.exists(paths))[1L]],
         ". Use overwrite = TRUE to replace it.")
  }
  dir.create(folder, recursive = TRUE, showWarnings = FALSE)
  if (!dir.exists(folder)) stop("Cannot create the output folder.")

  # Keep explicit line breaks and leave expressions and dynamic labels alone.
  wrap <- function(label, columns) {
    if (!is.character(label) || length(label) != 1L || is.na(label)) return(label)
    lines <- strsplit(label, "\n", fixed = TRUE)[[1L]]
    paste(vapply(lines, function(line) {
      paste(strwrap(line, width = columns), collapse = "\n")
    }, character(1)), collapse = "\n")
  }
  for (i in seq_along(paths)) {
    wide <- width[i] > height[i]
    copy <- plot + ggplot2::theme(
      text = ggplot2::element_text(size = if (wide) 18 else 15),
      plot.margin = ggplot2::margin(16, 20, 16, 20),
      plot.title.position = "plot", plot.caption.position = "plot",
      plot.title = ggplot2::element_text(size = 19),
      plot.subtitle = ggplot2::element_text(size = 13),
      plot.caption = ggplot2::element_text(size = 11)
    )
    for (key in c("title", "subtitle", "caption")) {
      columns <- c(title = 38, subtitle = 54, caption = 64)[[key]]
      if (wide) columns <- floor(columns * 1.4)
      label <- plot$labels[[key]]
      if (is.character(label)) {
        labels <- stats::setNames(list(wrap(label, columns)), key)
        copy <- copy + do.call(ggplot2::labs, labels)
      }
    }
    # Fix the layout width in inches so larger exports scale the text too.
    ggplot2::ggsave(paths[i], plot = copy, width = width[i], height = height[i],
                    units = "px", dpi = width[i] / (if (wide) 9 else 6.5),
                    bg = "white")
  }
  names(paths) <- platforms
  invisible(paths)
}
