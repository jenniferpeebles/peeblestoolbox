\name{warehouse_export_review}
\alias{warehouse_export_review}
\alias{warehouse_read_review}
\title{Review MySQL Column Names and Types in a CSV File}
\usage{
warehouse_export_review(data, file, overwrite = FALSE)

warehouse_read_review(data, file)
}
\arguments{
\item{data}{Original data frame with unique names and simple vector columns.}
\item{file}{Path to a UTF-8 CSV in an existing directory.}
\item{overwrite}{Allow replacing an existing review file.}
}
\description{Export one row per field for human review. Import the decisions
for use with \code{\link{warehouse_create_table_sql}}. Neither function
changes the input data or opens a database connection.}
\details{
The CSV includes R names and classes, values from rows one through five,
lowercase MySQL names with underscores, types from
\code{\link{warehouse_suggest_types}} and notes. Missing observations
display as \code{<NA>}. Absent rows leave empty cells. Formula-like text
has a protective apostrophe. Keep the samples private and import as text.
Names are shortened and numbered as needed for uniqueness.

Use \code{override_name} and \code{override_type} to replace suggestions.
Blank overrides accept the proposals. Set \code{approved} to YES, TRUE or 1
on every row. Save as UTF-8 CSV. The reader checks original names, classes
and suggestions, restores source order and validates SQL syntax against
the writer's allowed names and types. It does not verify sample values,
type capacity or reviewer identity. Regenerate when the input changes.
}
\value{The exporter invisibly returns the review data frame.
The reader returns a data frame with \code{r_column} (source),
\code{column} (destination) and \code{final_type} (approved MySQL type).}
\examples{
payments <- data.frame(zip = "00123", amount = "12.50")
path <- tempfile(fileext = ".csv")
warehouse_export_review(payments, path)
\dontrun{
# Edit overrides and mark each row approved in the CSV before continuing.
approved <- warehouse_read_review(payments, path)
cat(warehouse_create_table_sql("payments", approved))
}
unlink(path)
}
