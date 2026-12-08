# =============================================================================
# R/utils.R - shared paths and helper functions for the whole project
#
# Every analysis file starts with:
#     source(here::here("R", "utils.R"))
# =============================================================================

suppressPackageStartupMessages({
  library(here)        # paths relative to the project root (the .Rproj file)
  library(tidyverse)
})

# ---- Paths -------------------------------------------------------------------
paths <- list(
  raw_data     = here("data", "raw", "NHANES_20212023_merged_filtered_1.csv"),
  raw_codebook = here("data", "raw", "NHANES_20212023_codebook_filtered_1.csv"),
  preprocessed = here("data", "processed", "nhanes_preprocessed.rds"),
  figures      = here("results", "figures"),
  tables       = here("results", "tables")
)

# ---- House style -------------------------------------------------------------
source(here("R", "style.R"))   # colours, ggplot theme and scales (see the style guide)

# Old palette, only used by 04 and 05 until they are switched to the house style
okabe_ito <- c("#E69F00", "#56B4E9", "#009E73", "#0072B2", "#D55E00",
               "#CC79A7", "#F0E442", "#000000", "#999999")

# ---- Loading data ------------------------------------------------------------

#' Raw merged NHANES file. guess_max: many columns are empty in the first rows,
#' so readr's default guess would turn their values into NA.
load_raw_data <- function() {
  read_csv(paths$raw_data, guess_max = 20000, show_col_types = FALSE)
}

#' Codebook (Windows-1252 encoded, not UTF-8).
load_codebook <- function() {
  read_csv(paths$raw_codebook, locale = locale(encoding = "windows-1252"),
           show_col_types = FALSE)
}

#' Preprocessed dataset of Part 1b. If it does not exist yet,
#' analysis/02_preprocessing.Rmd is knitted first (in a separate R session).
load_preprocessed <- function() {
  if (!file.exists(paths$preprocessed)) {
    message("Preprocessed data not found: knitting 02_preprocessing.Rmd first ...")
    xfun::Rscript_call(rmarkdown::render,
                       list(here("analysis", "02_preprocessing.Rmd"),
                            output_dir = tempdir(), quiet = TRUE))
  }
  readRDS(paths$preprocessed)
}

#' Study population of the project (defined in Part 2): examined participants
#' aged 20 or older, without a confirmed pregnancy.
study_population <- function(data) {
  filter(data, RIDSTATR == "2", RIDAGEYR >= 20, is.na(RIDEXPRG) | RIDEXPRG != "1")
}

# ---- Saving output -----------------------------------------------------------

#' Save a ggplot as PNG (300 dpi) and PDF in results/figures/, e.g. "fig_04_volcano".
save_figure <- function(plot, name, width = 8, height = 5) {
  dir.create(paths$figures, recursive = TRUE, showWarnings = FALSE)
  png_device <- if (requireNamespace("ragg", quietly = TRUE)) ragg::agg_png else "png"
  ggsave(file.path(paths$figures, paste0(name, ".png")), plot,
         width = width, height = height, dpi = 300, device = png_device, bg = lsabd$bg)
  ggsave(file.path(paths$figures, paste0(name, ".pdf")), plot,
         width = width, height = height, device = cairo_pdf)
  invisible(plot)
}

#' Save a table as CSV in results/tables/, e.g. "tab_04_results".
save_table <- function(table, name) {
  dir.create(paths$tables, recursive = TRUE, showWarnings = FALSE)
  write_csv(table, file.path(paths$tables, paste0(name, ".csv")))
  invisible(table)
}

# ---- Statistics helpers ------------------------------------------------------

#' Sample skewness (> 1 = strongly right-skewed).
skewness <- function(x) {
  x <- x[!is.na(x)]
  if (length(x) < 3 || sd(x) == 0) return(NA_real_)
  mean((x - mean(x))^3) / sd(x)^3
}
