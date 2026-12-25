library(peeblestoolbox)
p <- ggplot2::ggplot(mtcars, ggplot2::aes(factor(cyl))) +
  ggplot2::geom_bar() + theme_peebles_chart() +
  ggplot2::labs(title = "Cars by cylinder count", caption = "Source: mtcars")
folder <- tempfile()
dims <- function(path) {
  bytes <- readBin(path, "raw", 24L)
  stopifnot(identical(bytes[1:4], as.raw(c(137, 80, 78, 71))))
  readBin(bytes[17:24], integer(), 2L, endian = "big")
}
paths <- save_peebles_social(p, "cars.png", folder = folder)
stopifnot(
  identical(names(paths), c("twitter", "threads", "bluesky")),
  identical(dims(paths[1]), c(1600L, 900L)),
  identical(dims(paths[2]), c(1200L, 1200L)),
  identical(dims(paths[3]), c(1200L, 1200L)),
  inherits(try(save_peebles_social(p, "cars", "x", folder), silent = TRUE), "try-error"),
  inherits(try(save_peebles_social(p, "cars", "unknown", folder), silent = TRUE), "try-error")
)
custom <- save_peebles_social(p, "cars", c("X", "twitter"), folder, 1080, 1350, TRUE)
stopifnot(length(custom) == 1L, identical(dims(custom), c(1080L, 1350L)))
unlink(paths)
