library(peeblestoolbox)

synthetic <- data.frame(
  small_ints = c("1", "22", "333", "4"),
  big_ints = c("3000000000", "5", "7", "8"),
  decimals = c("1.5", "10.25", "0.125", "2"),
  mostly_numeric = c("1", "2", "N/A", "4"),
  zip_code = c("00123", "00456", "30301", "60601"),
  dates_ok = c("2021-02-28", "2024-12-31", NA, "2020-01-01"),
  dates_bad = c("2021-02-30", "2024-12-31", "2023-01-01", "2022-05-05"),
  blanks_and_ints = c("", NA, "5", "6"),
  all_blank = c("", NA, "  ", ""),
  injection = c("Robert'); DROP TABLE Students;--", "O'Brien & Sons", "plain", "x"),
  long_text = c(strrep("x", 300), "short", "other", "more")
)

result <- warehouse_suggest_types(synthetic)

get_row <- function(col) result[result$column == col, ]

stopifnot(get_row("small_ints")$suggested_type == "INT")
stopifnot(get_row("big_ints")$suggested_type == "BIGINT")
stopifnot(get_row("decimals")$suggested_type == "DECIMAL(5,3)")
stopifnot(get_row("mostly_numeric")$fail_int == 1)
stopifnot(startsWith(get_row("mostly_numeric")$suggested_type, "VARCHAR("))

# A column that is 90% numeric with one bad value should show that value as an example.
mostly <- warehouse_suggest_types(
  data.frame(amount = c(as.character(1:9), "N/A")),
  mostly_numeric_share = 0.2
)
stopifnot(mostly$examples_breaking_numeric == "N/A")
stopifnot(grepl("review examples", mostly$note, fixed = TRUE))
stopifnot(startsWith(get_row("zip_code")$suggested_type, "VARCHAR("))
stopifnot(grepl("leading zeros", get_row("zip_code")$note, fixed = TRUE))
stopifnot(get_row("dates_ok")$suggested_type == "DATE")
stopifnot(get_row("dates_ok")$blank_n == 1)
stopifnot(startsWith(get_row("dates_bad")$suggested_type, "VARCHAR("))
stopifnot(get_row("blanks_and_ints")$blank_n == 2)
stopifnot(get_row("blanks_and_ints")$suggested_type == "INT")
stopifnot(get_row("all_blank")$suggested_type == "VARCHAR(1)")
stopifnot(get_row("injection")$suggested_type == paste0("VARCHAR(", max(nchar(synthetic$injection)), ")"))
stopifnot(get_row("long_text")$suggested_type == "TEXT")

message("\nAll synthetic checks passed.")

# =========================================================
profile_2018 <- data.frame(
  column = c("a", "b", "c", "d", "e"),
  nonblank_n = c(3, 3, 0, 3, 3),
  max_length = c(2, 4, 0, 6, 3),
  suggested_type = c("INT", "DECIMAL(5,3)", "VARCHAR(1)", "DATE", "BIGINT")
)
profile_2019 <- data.frame(
  column = c("a", "b", "c", "d", "e"),
  nonblank_n = c(3, 3, 3, 3, 3),
  max_length = c(5, 3, 2, 10, 4),
  suggested_type = c("DECIMAL(4,2)", "INT", "INT", "VARCHAR(10)", "INT")
)

merged <- warehouse_merge_type_profiles(list(`2018` = profile_2018, `2019` = profile_2019))
print(merged)

type_of <- function(col) merged$final_type[merged$column == col]

# a: INT (2018) and DECIMAL(4,2) (2019) -> decimal wide enough for both
stopifnot(type_of("a") == "DECIMAL(12,2)")
# b: DECIMAL(5,3) (2018) and INT (2019) -> decimal wide enough for both
stopifnot(type_of("b") == "DECIMAL(13,3)")
# c: blank in 2018, values only in 2019 -> the 2018 blank year is ignored
stopifnot(type_of("c") == "INT")
# d: DATE in 2018, text in 2019 -> text wide enough for the 2019 values
stopifnot(type_of("d") == "VARCHAR(10)")
# e: BIGINT (2018) and INT (2019) -> BIGINT
stopifnot(type_of("e") == "BIGINT")
# Column order follows the first profile
stopifnot(identical(merged$column, c("a", "b", "c", "d", "e")))
stopifnot(merged$years_with_values[merged$column == "c"] == 1)

message("\nMerge checks passed.")

# =========================================================
# CREATE TABLE BUILDER
# =========================================================

types <- data.frame(
  column = c("x1_year", "x4_facility_name", "x9_zip"),
  final_type = c("INT", "VARCHAR(60)", "VARCHAR(9)")
)
sql <- warehouse_create_table_sql("2018", types)
cat(sql, "\n")
stopifnot(startsWith(sql, "CREATE TABLE `2018` ("))
stopifnot(grepl("`x4_facility_name` VARCHAR(60)", sql, fixed = TRUE))
stopifnot(endsWith(sql, "CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci"))

expect_error <- function(expr, pattern) {
  err <- tryCatch({ expr; NULL }, error = function(e) conditionMessage(e))
  stopifnot(!is.null(err))
  stopifnot(grepl(pattern, err, fixed = TRUE))
}

# A type string carrying extra SQL is refused, not passed through.
expect_error(
  warehouse_create_table_sql("2018", data.frame(column = "x1", final_type = "INT; DROP TABLE x")),
  "Unsupported"
)
# Column names with a backtick or capital letters are refused.
expect_error(
  warehouse_create_table_sql("2018", data.frame(column = "x`1", final_type = "INT")),
  "lowercase"
)
# A name with a quote or space is refused, which is what protects the SQL text.
expect_error(
  warehouse_create_table_sql("2018", data.frame(column = "Robert'); DROP", final_type = "TEXT")),
  "lowercase"
)
# A table name with characters outside the allowed set is refused.
expect_error(
  warehouse_create_table_sql("2018; DROP", types),
  "one name"
)
# VARCHAR over 255 is refused; TEXT is the right type for long values.
expect_error(
  warehouse_create_table_sql("2018", data.frame(column = "x1", final_type = "VARCHAR(300)")),
  "Unsupported"
)
# DECIMAL with scale larger than precision is refused.
expect_error(
  warehouse_create_table_sql("2018", data.frame(column = "x1", final_type = "DECIMAL(5,6)")),
  "Unsupported"
)
# Duplicate column names are refused.
expect_error(
  warehouse_create_table_sql("2018", data.frame(column = c("x1", "x1"), final_type = c("INT", "INT"))),
  "Duplicate"
)

message("\nCREATE TABLE checks passed.")


limits <- warehouse_suggest_types(data.frame(
  lower = "-2147483648", upper = "9223372036854775807",
  overflow = "9223372036854775808"
))
stopifnot(identical(limits$suggested_type, c("INT", "BIGINT", "VARCHAR(19)")))
expect_error(warehouse_create_table_sql("empty", types[0, ]), "column_types")
