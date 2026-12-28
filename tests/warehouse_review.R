library(peeblestoolbox)
d <- data.frame("ZIP Code" = c("00123", NA, "NA", "4", "5", "6"),
                "ZIP-Code" = 1:6, Amount = rep("12.50", 6),
                label = c("a,b", "line\nbreak", "=1+1", "d", "e", "f"),
                check.names = FALSE)
path <- tempfile(fileext = ".csv")
r <- warehouse_export_review(d, path)
fails <- function(expr) inherits(try(expr, silent = TRUE), "try-error")
stopifnot(r$value_1[1] == "00123", r$value_2[1] == "<NA>",
          r$value_5[1] == "5", r$value_3[4] == "'=1+1",
          r$r_class[2] == "integer", !anyDuplicated(r$proposed_name),
          fails(warehouse_export_review(d, path)), fails(warehouse_read_review(d, path)))
r$override_name[1] <- "postal_code"
r$override_type[3] <- "decimal(12,2)"
r$approved <- "YES"
read_back <- function(sheet) {
  write.csv(sheet, path, row.names = FALSE)
  warehouse_read_review(d, path)
}
approved <- read_back(r[4:1, ])
stopifnot(identical(approved$r_column, names(d)),
          approved$column[1] == "postal_code",
          grepl("DECIMAL(12,2)", warehouse_create_table_sql("payments", approved), fixed = TRUE),
          fails(read_back(r[-1, ])), fails(read_back(r[c(1,1,3,4), ])))
for (key in c("approved", "override_type", "override_name", "proposed_type")) {
  bad <- r
  bad[[key]][2] <- switch(key, approved = "no", override_name = "postal_code",
                          override_type = "INT; DROP", proposed_type = "TEXT")
  stopifnot(fails(read_back(bad)))
}
tiny <- warehouse_export_review(d[1, ], path, overwrite = TRUE)
stopifnot(all(tiny$value_2 == ""))
unlink(path)
