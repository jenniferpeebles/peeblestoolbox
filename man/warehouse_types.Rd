\name{warehouse_suggest_types}
\alias{warehouse_suggest_types}
\alias{warehouse_merge_type_profiles}
\alias{warehouse_create_table_sql}
\title{Profile MySQL Columns and Draft CREATE TABLE Statements}
\description{Inspect data and generate SQL for review without opening a database connection.}
\usage{
warehouse_suggest_types(data, max_varchar = 255L, mostly_numeric_share = 0.02)

warehouse_merge_type_profiles(profiles)

warehouse_create_table_sql(table, column_types)
}
\arguments{
\item{data}{A data frame with unique column names. Read identifiers as text to retain zeros.}
\item{max_varchar}{Maximum suggested VARCHAR length from 1 to 255. Longer strings use TEXT.}
\item{mostly_numeric_share}{Maximum fraction of nonblank values failing the decimal test for reporting up to three examples.}
\item{profiles}{A named list of profiles, one per year or source.}
\item{table}{A table name containing letters, digits and underscores, at most 64 characters.}
\item{column_types}{A nonempty data frame with unique lowercase column names in
\code{column} (letters, digits and underscores, at most 64 characters) and
reviewed SQL types in \code{final_type}.}
}
\details{
The profiler scans every value as trimmed text. Blank values are counted separately.
Leading-zero integers stay text. Review identifier flags, blank-only columns
and future growth before using suggested widths. The merger ignores blank-only
years when widening types and uses first-seen column order.
The writer accepts INT, BIGINT, DATE, TEXT, VARCHAR(1) through VARCHAR(255)
and DECIMAL(p,s) with precision 1 to 65 and scale 0 to 30 up to the precision.
It does not validate server row size limits.
}
\value{The profiler returns a data frame with one row per column, counts,
maximum length, candidate failure counts, suggested type, notes and examples.
The merger returns column, final_type, types_by_year and years_with_values.
The writer returns one SQL string with utf8mb4 character set and collation.}
\examples{
p <- warehouse_suggest_types(data.frame(zip = "00123", amount = "12.50"))
review <- warehouse_merge_type_profiles(list(current = p))
review$final_type[review$column == "amount"] <- "DECIMAL(12,2)"
cat(warehouse_create_table_sql("payments", review))
}
