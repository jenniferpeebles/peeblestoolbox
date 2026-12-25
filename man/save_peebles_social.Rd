\name{save_peebles_social}
\alias{save_peebles_social}
\title{Export a ggplot for Social Media}
\usage{
save_peebles_social(plot, filename,
  platforms = c("twitter", "threads", "bluesky"),
  folder = file.path("output", "graphics", "social"),
  width = NULL, height = NULL, overwrite = FALSE)
}
\arguments{
\item{plot}{A ggplot object.}
\item{filename}{Base filename with optional .png extension.}
\item{platforms}{One or more platform names. X is an alias for Twitter.}
\item{folder}{Output directory, created as needed.}
\item{width, height}{Optional positive integer pixel dimensions, supplied together.}
\item{overwrite}{Allow replacement of existing outputs.}
}
\description{Render local PNGs with platform suffixes, adjusted margins and
wrapped plain-text titles, subtitles and captions. Layers and watermarks remain.
Inspect dense legends and axis labels before sharing.}
\details{Default dimensions are 1600 by 900 for Twitter and 1200 by 1200 for
Threads and Bluesky. Custom dimensions apply to every selected platform.
These are layout choices. The function does not upload files.}
\value{A named character vector of file paths, invisibly.}
\examples{
p <- ggplot2::ggplot(mtcars, ggplot2::aes(factor(cyl))) +
  ggplot2::geom_bar() + theme_peebles_chart()
paths <- save_peebles_social(p, "cars", "bluesky", folder = tempdir())
unlink(paths)
}
