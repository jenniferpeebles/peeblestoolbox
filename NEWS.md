# peeblestoolbox 0.4.0.9000

- Export MySQL column proposals for CSV review and import approved names and
  types with `warehouse_export_review()` and `warehouse_read_review()`.

# peeblestoolbox 0.4.0

- Added `slack_table()` for copying fixed-width tables into Slack messages.
- Added `save_peebles_social()` for Twitter/X, Threads and Bluesky chart PNGs.
- Added MySQL type profiling, multi-year profile merging and CREATE TABLE
  generation adapted from the EPA TRI warehouse project.
- Added `ap_city()` for U.S. city labels with AP state abbreviations.
- Added `arc_counties()` and `is_arc_county()` to look up and filter the
  11-county Atlanta Regional Commission footprint by county name or FIPS code,
  including state-aware matching for national datasets.
- Read the bundled MSA lookup as UTF-8 with optional BOM handling so the first
  column remains `cbsa_code`, including on systems with a non-UTF-8 locale.
- Restore the MIT license metadata file and exclude GitHub configuration from
  package builds to resolve the R CMD check license warning and hidden-file note.

# peeblestoolbox 0.3.0

- Detect and remove leading UTF byte-order marks from warehouse column names
  and character values, with audit details and duplicate-name protection.
- Added conservative warehouse text profiling and cleaning helpers that audit
  changes and stop on invalid encodings by default.
- Added schema validation and dry-run load planning.
- Added an opt-in chunk writer that only appends to an existing table, requires
  exact column order, and reconciles row counts after loading.
- Warehouse loading helpers never create, drop, truncate, or replace tables.

# peeblestoolbox 0.2.0

- Added a national July 2023 OMB county-to-MSA lookup covering all 50 states,
  the District of Columbia, and Puerto Rico.
- Added `msa_counties()`, `add_msa()`, and `is_msa_county()` with support for
  cross-state MSAs, county GEOIDs, and multistate data.
- Added `peebles_state()` and `set_peebles_state()`; Georgia remains the
  default when no preference is configured.
- Added state-aware Census and boundary helpers while preserving all existing
  Georgia-specific functions for backward compatibility.
- Expanded the MSA output with metropolitan-division, combined-statistical-
  area, state, county GEOID, central/outlying, and delineation-date fields.
