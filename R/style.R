# =============================================================================
# R/style.R - house style for every figure (see "style guide/style_guide.pdf")
#
# Loaded by R/utils.R. Never type colours or fonts by hand: use lsabd$<colour>
# and the scale functions below.
#
#   scale_colour_sex() / scale_fill_sex()   men = teal, women = amber
#   scale_fill_hba1c()                      normal / prediabetes / diabetes range
#   scale_*_cat()                           unordered groups (max 6; 7-12 only for clusters)
#   scale_*_ordered()                       ordered categories (quartiles, age groups)
#   scale_*_direction()                     higher / lower / not significant
#   scale_*_div()                           correlations and effects around zero
#   scale_*_cont()                          a continuous value (PCA, UMAP, heatmap of one sign)
#   scale_fill_counts()                     counts (confusion matrix, missingness)
# =============================================================================

lsabd <- list(
  teal = "#0F7C80", amber = "#D8901A", light_teal = "#86C2C3",
  text = "#22313F", muted = "#5E6B78", grid = "#E3EAEA", neutral = "#DDE4E6",
  panel = "#EDF3F3", na = "#C9D1D6", bg = "#FFFFFF",
  cat       = c("#0F7C80", "#D8901A", "#0A5155", "#8B5A2B", "#86C2C3", "#E2C18C",
                "#8C9274", "#7B92B8", "#566B59", "#A77B32", "#644734", "#B9A264"),
  classes   = c("#DDE4E6", "#86C2C3", "#0F7C80"),
  seq_teal  = c("#EDF3F3", "#B5DADA", "#86C2C3", "#0F7C80", "#0A5155"),
  seq_brown = c("#F6EDE0", "#E2C18C", "#C08A45", "#8B5A2B", "#5C3D23"),
  div       = c("#0A5155", "#0F7C80", "#86C2C3", "#F4F2EE", "#D6AE73", "#94602B", "#5C3D23"),
  cont      = c("#F1E4C3", "#C7BE8E", "#6FA79A", "#0F7C80", "#0A3D40")
)

# ---- Font ----------------------------------------------------------------------
# IBM Plex Sans is used when it is installed and the ragg graphics device is
# available (install.packages("ragg")); otherwise the default font, with a message.
lsabd$font <- "sans"
if (requireNamespace("ragg", quietly = TRUE)) {
  knitr::opts_chunk$set(dev = "ragg_png")
  if ("IBM Plex Sans" %in% systemfonts::system_fonts()$family) {
    lsabd$font <- "IBM Plex Sans"
  } else {
    message("IBM Plex Sans is not installed: figures use the default font (see the style guide).")
  }
}

# ---- Theme ---------------------------------------------------------------------
theme_lsabd <- function(base_size = 11) {
  theme_minimal(base_size = base_size, base_family = lsabd$font) +
    theme(
      plot.background     = element_rect(fill = lsabd$bg, colour = NA),
      text                = element_text(colour = lsabd$text),
      axis.text           = element_text(colour = lsabd$muted),
      axis.title          = element_text(colour = lsabd$muted, size = rel(0.9)),
      panel.grid.major.x  = element_blank(),
      panel.grid.minor    = element_blank(),
      panel.grid.major.y  = element_line(colour = lsabd$grid, linewidth = 0.4),
      axis.line.x         = element_line(colour = lsabd$muted, linewidth = 0.4),
      plot.title          = element_text(face = "bold", size = rel(1.15)),
      plot.title.position = "plot",
      plot.subtitle       = element_text(colour = lsabd$muted),
      plot.caption        = element_text(colour = lsabd$muted, hjust = 0),
      legend.position     = "top",
      legend.justification = "left",
      legend.title        = element_blank(),
      strip.text          = element_text(colour = lsabd$text, face = "bold", hjust = 0)
    )
}
theme_set(theme_lsabd())

# ---- Discrete scales -----------------------------------------------------------
# Men and women: by position, so the first factor level (men) is always teal
scale_colour_sex <- function(...) scale_colour_manual(values = c(lsabd$teal, lsabd$amber), ...)
scale_fill_sex   <- function(...) scale_fill_manual(values = c(lsabd$teal, lsabd$amber), ...)

scale_fill_hba1c <- function(...) scale_fill_manual(values = lsabd$classes, ...)

# max 12 colours: with more groups, colour by what matters and label directly (style guide, section 4)
scale_colour_cat <- function(...) scale_colour_manual(values = lsabd$cat, na.value = lsabd$na, ...)
scale_fill_cat   <- function(...) scale_fill_manual(values = lsabd$cat, na.value = lsabd$na, ...)

# ordered categories: as many evenly spaced teal steps as there are levels
ordered_scale <- function(aesthetic, ...) {
  palette <- function(n) colorRampPalette(lsabd$seq_teal[2:5])(n)
  if (packageVersion("ggplot2") >= "3.5.0") {
    discrete_scale(aesthetic, palette = palette, na.value = lsabd$na, ...)
  } else {
    discrete_scale(aesthetic, "ordered", palette, na.value = lsabd$na, ...)
  }
}
scale_colour_ordered <- function(...) ordered_scale("colour", ...)
scale_fill_ordered   <- function(...) ordered_scale("fill", ...)

direction_colours <- c(higher = lsabd$amber, lower = lsabd$teal, `not significant` = lsabd$na)
scale_colour_direction <- function(...) scale_colour_manual(values = direction_colours, ...)
scale_fill_direction   <- function(...) scale_fill_manual(values = direction_colours, ...)

# ---- Continuous scales ---------------------------------------------------------
scale_fill_div    <- function(limits = c(-1, 1), ...) scale_fill_gradientn(colours = lsabd$div, limits = limits, ...)
scale_colour_div  <- function(limits = c(-1, 1), ...) scale_colour_gradientn(colours = lsabd$div, limits = limits, ...)
scale_fill_cont   <- function(...) scale_fill_gradientn(colours = lsabd$cont, ...)
scale_colour_cont <- function(...) scale_colour_gradientn(colours = lsabd$cont, ...)
scale_fill_counts <- function(...) scale_fill_gradientn(colours = lsabd$seq_brown, ...)
