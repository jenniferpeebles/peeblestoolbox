\name{slack_table}
\alias{slack_table}
\title{Build a Fixed-Width Table for Slack}
\usage{
slack_table(data, title = NULL, notes = NULL, digits = 1L,
            numeric_columns = NULL, na = "NA")
}
\arguments{
\item{data}{A data frame of simple vector columns.}
\item{title}{Optional heading above the code block.}
\item{notes}{Optional character vector of lines below the block.}
\item{digits}{Decimal places (0 through 15).}
\item{numeric_columns}{Names of numeric columns to format with decimal places
and thousands separators. NULL selects all numeric columns. Use
\code{character(0)} to skip number formatting.}
\item{na}{Text to display for missing values.}
}
\value{One character string. Use \code{cat()} to display it for copying.}
\description{Align text left and numbers right inside triple backticks.
Tabs and line breaks in cells become spaces. Triple backticks in cells
or headers cause an error. All rows are included.}
\examples{
rates <- data.frame(year = 2020:2021, rate = c(1234.5, 980))
cat(slack_table(rates, "Example rates", numeric_columns = "rate"))
}
