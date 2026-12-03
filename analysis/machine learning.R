# =============================================================================
# NHANES 2021-2023 - Part 4: machine learning application
# Uitkomst: HbA1c (LBXGH, %) bij volwassenen 20-79 jaar
#   A) Regressie      : elastic net (lasso/ridge-mix) vs. random forest
#   B) Classificatie  : HbA1c >= 5.7% (prediabetes of hoger) vs. normaal
# Pakketten: tidyverse, tidymodels, glmnet, ranger
# =============================================================================

# install.packages(c("tidyverse", "tidymodels", "glmnet", "ranger"))
library(tidyverse)
library(tidymodels)
tidymodels_prefer()

set.seed(2026)

# Pas dit pad aan naar jouw werkmap
data_path <- "C:/Users/charl/GitHub/Group-project-LSABD/data/raw/NHANES_20212023_merged_filtered_1.csv"
dir.create("figures", showWarnings = FALSE)

# -----------------------------------------------------------------------------
# 1. Data inlezen en selecteren
# -----------------------------------------------------------------------------
raw <- read_csv(data_path, show_col_types = FALSE)

df <- raw %>%
  filter(
    RIDAGEYR >= 20, RIDAGEYR < 80,          # volwassenen 20-79 (80+ uitgesloten)
    !is.na(LBXGH),                          # uitkomst moet bekend zijn
    is.na(RIDEXPRG) | RIDEXPRG != 1         # zwangere vrouwen uitgesloten
  ) %>%
  transmute(
    hba1c     = LBXGH,
    age       = RIDAGEYR,
    sex       = factor(RIAGENDR, levels = c(1, 2), labels = c("Male", "Female")),
    race      = factor(RIDRETH3,
                       levels = c(1, 2, 3, 4, 6, 7),
                       labels = c("Mexican American", "Other Hispanic",
                                  "NH White", "NH Black", "NH Asian",
                                  "Other/Multiracial")),
    education = factor(if_else(DMDEDUC2 %in% 1:5, DMDEDUC2, NA_real_),
                       levels = 1:5,
                       labels = c("<9th grade", "9-11th grade", "High school/GED",
                                  "Some college/AA", "College graduate+")),
    income_pir = INDFMPIR,                  # income-to-poverty ratio
    bmi       = BMXBMI,
    waist     = BMXWAIST,
    sys_bp    = BPXOSY1,
    dia_bp    = BPXODI1,
    hdl       = LBDHDD,
    tot_chol  = LBXTC,
    cotinine  = LBXCOT,                     # serum cotinine (rookblootstelling)
    hemoglobin = LBXHGB
  )

cat("Aantal deelnemers:", nrow(df), "\n")
cat("Missende waarden per variabele:\n")
print(colSums(is.na(df)))

# Verdeling van de uitkomst
p_hist <- ggplot(df, aes(hba1c)) +
  geom_histogram(binwidth = 0.1, fill = "steelblue", colour = "white") +
  labs(title = "Verdeling van HbA1c", x = "HbA1c (%)", y = "Aantal") +
  theme_minimal()
ggsave("figures/00_hba1c_distribution.png", p_hist, width = 6, height = 4, dpi = 300)
print(p_hist)

# -----------------------------------------------------------------------------
# 2. Train/test split (80/20, gestratificeerd op de uitkomst)
#    Alle preprocessing wordt ENKEL op de trainingsdata gefit (geen data leakage)
# -----------------------------------------------------------------------------
split <- initial_split(df, prop = 0.80, strata = hba1c)
train <- training(split)
test  <- testing(split)
folds <- vfold_cv(train, v = 5, strata = hba1c)

cat("Train:", nrow(train), " Test:", nrow(test), "\n")

# -----------------------------------------------------------------------------
# 3. Preprocessing (recipe)
# -----------------------------------------------------------------------------
rec_reg <- recipe(hba1c ~ ., data = train) %>%
  step_log(cotinine, offset = 1) %>%                 # sterk rechtsscheef -> log(x+1)
  step_impute_median(all_numeric_predictors()) %>%   # numerieke NA's -> mediaan (train)
  step_impute_mode(all_nominal_predictors()) %>%     # categorische NA's -> modus (train)
  step_dummy(all_nominal_predictors()) %>%
  step_zv(all_predictors()) %>%
  step_normalize(all_numeric_predictors())

# -----------------------------------------------------------------------------
# 4. A) REGRESSIE
# -----------------------------------------------------------------------------
## 4.1 Modellen
enet_spec <- linear_reg(penalty = tune(), mixture = tune()) %>%
  set_engine("glmnet")

rf_spec <- rand_forest(mtry = tune(), min_n = tune(), trees = 500) %>%
  set_engine("ranger", importance = "permutation") %>%
  set_mode("regression")

wf_enet <- workflow() %>% add_recipe(rec_reg) %>% add_model(enet_spec)
wf_rf   <- workflow() %>% add_recipe(rec_reg) %>% add_model(rf_spec)

## 4.2 Hyperparameter-grids
grid_enet <- grid_regular(penalty(range = c(-4, -0.5)),   # log10-schaal
                          mixture(range = c(0, 1)),
                          levels = c(20, 3))
grid_rf <- grid_regular(mtry(range = c(2L, 10L)),
                        min_n(range = c(5L, 40L)),
                        levels = 4)

## 4.3 Tunen met 5-fold cross-validatie
metrics_reg <- metric_set(rmse, rsq, mae)
ctrl <- control_grid(save_pred = FALSE, verbose = FALSE)

library(glmnet)
library(ranger)
tune_enet <- tune_grid(wf_enet, resamples = folds, grid = grid_enet,
                       metrics = metrics_reg, control = ctrl)
tune_rf   <- tune_grid(wf_rf, resamples = folds, grid = grid_rf,
                       metrics = metrics_reg, control = ctrl)

cat("\nBeste elastic net (CV):\n"); print(show_best(tune_enet, metric = "rmse", n = 3))
cat("\nBeste random forest (CV):\n"); print(show_best(tune_rf, metric = "rmse", n = 3))

# Tuning-plots
ggsave("figures/01_tuning_enet.png", autoplot(tune_enet, metric = "rmse") + theme_minimal(),
       width = 7, height = 4, dpi = 300)
ggsave("figures/02_tuning_rf.png", autoplot(tune_rf, metric = "rmse") + theme_minimal(),
       width = 7, height = 4, dpi = 300)

## 4.4 Finale modellen: refit op volledige train, evalueer op test
final_enet <- finalize_workflow(wf_enet, select_best(tune_enet, metric = "rmse"))
final_rf   <- finalize_workflow(wf_rf,   select_best(tune_rf,   metric = "rmse"))

fit_enet <- last_fit(final_enet, split, metrics = metrics_reg)
fit_rf   <- last_fit(final_rf,   split, metrics = metrics_reg)

# Baseline: voorspel steeds het gemiddelde van de trainingsset
baseline_rmse <- sqrt(mean((test$hba1c - mean(train$hba1c))^2))

results_reg <- bind_rows(
  collect_metrics(fit_enet) %>% mutate(model = "Elastic net"),
  collect_metrics(fit_rf)   %>% mutate(model = "Random forest")
) %>% select(model, .metric, .estimate)

cat("\nTestset-prestaties (regressie):\n"); print(results_reg)
cat("Baseline RMSE (gemiddelde voorspellen):", round(baseline_rmse, 3), "\n")

## 4.5 Gefitte modelparameters inspecteren
# (a) Elastic net: coefficienten (op gestandaardiseerde predictoren)
coef_enet <- extract_workflow(fit_enet) %>%
  extract_fit_parsnip() %>%
  tidy() %>%
  filter(term != "(Intercept)", estimate != 0) %>%
  arrange(desc(abs(estimate)))

cat("\nElastic net coefficienten (niet-nul):\n"); print(coef_enet, n = 30)

p_coef <- coef_enet %>%
  mutate(term = fct_reorder(term, estimate)) %>%
  ggplot(aes(estimate, term, fill = estimate > 0)) +
  geom_col(show.legend = FALSE) +
  scale_fill_manual(values = c("TRUE" = "firebrick", "FALSE" = "steelblue")) +
  labs(title = "Elastic net: coefficienten (gestandaardiseerde predictoren)",
       x = "Coefficient (effect op HbA1c in %-punten per 1 SD)", y = NULL) +
  theme_minimal()
ggsave("figures/03_enet_coefficients.png", p_coef, width = 7, height = 5, dpi = 300)

# (b) Random forest: permutation importance
imp_rf <- extract_workflow(fit_rf) %>%
  extract_fit_engine() %>%
  pluck("variable.importance") %>%
  enframe(name = "variable", value = "importance") %>%
  arrange(desc(importance))

cat("\nRandom forest variable importance:\n"); print(imp_rf, n = 20)

p_imp <- imp_rf %>%
  mutate(variable = fct_reorder(variable, importance)) %>%
  ggplot(aes(importance, variable)) +
  geom_col(fill = "darkgreen") +
  labs(title = "Random forest: permutation importance",
       x = "Importance (stijging in MSE bij permutatie)", y = NULL) +
  theme_minimal()
ggsave("figures/04_rf_importance.png", p_imp, width = 7, height = 5, dpi = 300)

## 4.6 Visualisaties van de voorspelprestaties
preds_reg <- bind_rows(
  collect_predictions(fit_enet) %>% mutate(model = "Elastic net"),
  collect_predictions(fit_rf)   %>% mutate(model = "Random forest")
)

p_pred <- ggplot(preds_reg, aes(hba1c, .pred)) +
  geom_point(alpha = 0.3, colour = "steelblue") +
  geom_abline(colour = "red", linetype = "dashed") +
  facet_wrap(~model) +
  coord_obs_pred() +
  labs(title = "Voorspelde vs. waargenomen HbA1c (testset)",
       x = "Waargenomen HbA1c (%)", y = "Voorspeld HbA1c (%)") +
  theme_minimal()
ggsave("figures/05_pred_vs_obs.png", p_pred, width = 8, height = 4.5, dpi = 300)

p_resid <- preds_reg %>%
  mutate(resid = hba1c - .pred) %>%
  ggplot(aes(.pred, resid)) +
  geom_point(alpha = 0.3, colour = "steelblue") +
  geom_hline(yintercept = 0, colour = "red", linetype = "dashed") +
  facet_wrap(~model) +
  labs(title = "Residuen (testset)", x = "Voorspeld HbA1c (%)",
       y = "Residu (waargenomen - voorspeld)") +
  theme_minimal()
ggsave("figures/06_residuals.png", p_resid, width = 8, height = 4.5, dpi = 300)

# -----------------------------------------------------------------------------
# 5. B) CLASSIFICATIE: HbA1c >= 5.7% (prediabetes of hoger) vs. normaal
#    Zelfde split (zelfde rijen in train/test) voor een eerlijke vergelijking
# -----------------------------------------------------------------------------
to_class <- function(d) {
  d %>%
    mutate(status = factor(if_else(hba1c >= 5.7, "high", "normal"),
                           levels = c("high", "normal"))) %>%   # eerste level = positieve klasse
    select(-hba1c)
}
train_c <- to_class(train)
test_c  <- to_class(test)
split_c <- make_splits(train_c, test_c)
folds_c <- vfold_cv(train_c, v = 5, strata = status)

cat("\nKlassenverdeling (train):\n"); print(prop.table(table(train_c$status)))

rec_cls <- recipe(status ~ ., data = train_c) %>%
  step_log(cotinine, offset = 1) %>%
  step_impute_median(all_numeric_predictors()) %>%
  step_impute_mode(all_nominal_predictors()) %>%
  step_dummy(all_nominal_predictors()) %>%
  step_zv(all_predictors()) %>%
  step_normalize(all_numeric_predictors())

logit_spec <- logistic_reg(penalty = tune(), mixture = tune()) %>%
  set_engine("glmnet")
rf_cls_spec <- rand_forest(mtry = tune(), min_n = tune(), trees = 500) %>%
  set_engine("ranger", importance = "permutation") %>%
  set_mode("classification")

wf_logit  <- workflow() %>% add_recipe(rec_cls) %>% add_model(logit_spec)
wf_rf_cls <- workflow() %>% add_recipe(rec_cls) %>% add_model(rf_cls_spec)

metrics_cls <- metric_set(roc_auc, accuracy, sens, spec)

tune_logit <- tune_grid(wf_logit, resamples = folds_c, grid = grid_enet,
                        metrics = metrics_cls)
tune_rf_c  <- tune_grid(wf_rf_cls, resamples = folds_c, grid = grid_rf,
                        metrics = metrics_cls)

cat("\nBeste logistische elastic net (CV):\n"); print(show_best(tune_logit, metric = "roc_auc", n = 3))
cat("\nBeste random forest (CV):\n");          print(show_best(tune_rf_c,  metric = "roc_auc", n = 3))

fit_logit <- last_fit(finalize_workflow(wf_logit,  select_best(tune_logit, metric = "roc_auc")),
                      split_c, metrics = metrics_cls)
fit_rf_c  <- last_fit(finalize_workflow(wf_rf_cls, select_best(tune_rf_c,  metric = "roc_auc")),
                      split_c, metrics = metrics_cls)

results_cls <- bind_rows(
  collect_metrics(fit_logit) %>% mutate(model = "Logistic elastic net"),
  collect_metrics(fit_rf_c)  %>% mutate(model = "Random forest")
) %>% select(model, .metric, .estimate)

cat("\nTestset-prestaties (classificatie):\n"); print(results_cls)

preds_cls <- bind_rows(
  collect_predictions(fit_logit) %>% mutate(model = "Logistic elastic net"),
  collect_predictions(fit_rf_c)  %>% mutate(model = "Random forest")
)

# ROC-curves
p_roc <- preds_cls %>%
  group_by(model) %>%
  roc_curve(truth = status, .pred_high) %>%
  autoplot() +
  labs(title = "ROC-curves (testset): HbA1c >= 5,7% vs. normaal") +
  theme_minimal()
ggsave("figures/07_roc_curves.png", p_roc, width = 6, height = 5, dpi = 300)

# Confusion matrix (random forest)
p_cm <- preds_cls %>%
  filter(model == "Random forest") %>%
  conf_mat(truth = status, estimate = .pred_class) %>%
  autoplot(type = "heatmap") +
  labs(title = "Confusion matrix - random forest (testset)")
ggsave("figures/08_confusion_matrix_rf.png", p_cm, width = 5, height = 4.5, dpi = 300)

# Coefficienten van het logistische model (log-odds, gestandaardiseerd)
coef_logit <- extract_workflow(fit_logit) %>%
  extract_fit_parsnip() %>%
  tidy() %>%
  filter(term != "(Intercept)", estimate != 0) %>%
  arrange(desc(abs(estimate)))
cat("\nLogistische coefficienten (niet-nul):\n"); print(coef_logit, n = 30)

# Resultaten bewaren
write_csv(results_reg, "results_regression.csv")
write_csv(results_cls, "results_classification.csv")

cat("\nKlaar. Figuren staan in de map 'figures/'.\n")