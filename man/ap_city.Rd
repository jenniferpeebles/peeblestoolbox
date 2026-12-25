\name{ap_city}
\alias{ap_city}
\title{Format U.S. City Labels With AP State Abbreviations}
\usage{
ap_city(city, state)
}
\arguments{
\item{city}{City names, optionally followed by a comma and state.}
\item{state}{One state or one per city. Accepts postal codes, full names,
state FIPS codes or AP abbreviations for the states, DC and Puerto Rico.}
}
\value{A character vector in input order. Missing or blank cities or states
produce \code{NA}. Unknown states and conflicting suffixes cause an error.}
\description{
Format short labels and datelines using the 30 city and state pairs in
issue 20. Preserve city capitalization. Remove redundant state suffixes
for standalone cities and standardize the rest. In running text, AP
generally spells out state names.
}
\examples{
ap_city(c("Atlanta", "Athens", "Savannah, GA"), "GA")
ap_city(c("Washington", "Washington"), c("DC", "GA"))
}
\references{
\url{https://github.com/jenniferpeebles/peeblestoolbox/issues/20}
}
