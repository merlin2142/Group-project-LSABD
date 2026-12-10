# Group project LSABD

Group project for Large Scale Analysis of Biomedical Data (UGent, 2026–2027): exploration, hypothesis testing, multiple testing and machine learning on NHANES 2021–2023 data.

**Group:** PG 5 - **Members:** Charlotte Decloedt, Lotte De Man, Faye Devriese, Niels De Clercq

## Research question

> Is waist circumference associated with HbA1c levels in adults after adjusting for age, BMI, race/ethnicity, serum cotinine levels and educational attainment, and does this association differ between men and women?

| | Variable(s) |
|---|---|
| **Outcome** | HbA1c (`LBXGH`, %), average blood glucose over the past 2–3 months |
| **Exposure** | waist circumference (`BMXWAIST`, cm) |
| **Adjusted for** | age (`RIDAGEYR`), BMI (`BMXBMI`), race/ethnicity (`RIDRETH3`), log serum cotinine (`LBXCOT`), education (`DMDEDUC2`) |
| **Effect modification** | sex (`RIAGENDR`): waist × sex interaction |
| **Population** | examined, non-pregnant adults ≥ 20 y: 6 023 participants, 5 219 (86.7 %) with complete data |
| **Model** | survey-weighted linear regression (`svyglm`): HbA1c ~ waist × sex + age + BMI + ethnicity + log(cotinine) + education |

Because waist circumference and BMI are strongly correlated (r = 0.90), the waist effect adjusted for BMI is interpreted as the effect of **fat distribution** (more abdominal fat at the same BMI).


## Repository structure

```
├── data/
│   ├── raw/              the 2 original NHANES files (not in Git, see "Data" below)
│   └── processed/        preprocessed dataset, made automatically by 02 (not in Git)
├── R/
│   ├── utils.R           shared paths, loading functions, study population, save helpers
│   └── style.R           house style: colours, ggplot theme and scales
├── analysis/
│   ├── 01_exploration.Rmd        Part 1a  explore the raw data
│   ├── 02_preprocessing.Rmd      Part 1b  preprocess → data/processed/nhanes_preprocessed.rds
│   ├── 03_hypothesis_test.Rmd    Part 2   research question + multivariable model
│   ├── 04_multiple_testing.Rmd   Part 3   90 features, diabetes-range vs normal HbA1c, FDR correction
│   └── 05_Machine_learning.ipynb Part 4   machine learning model for HbA1c (Python notebook)
├── results/
│   ├── figures/          figures (PNG + PDF), named fig_<part>_<name>
│   └── tables/           result tables (CSV), named tab_<part>_<name>
├── report/               report (named + anonymised version)
└── presentation/         slides for the defence
```

## Data

The data are public (NHANES 2021–2023, CDC) and are **not** stored in this repository.

1. Download `NHANES_20212023_merged_filtered_1.csv` and `NHANES_20212023_codebook_filtered_1.csv` from Ufora.
2. Put both files in `data/raw/` (keep these exact file names).

These two files are the only files you need locally; everything else is in Git or is made by knitting.

Background on the variables: <https://wwwn.cdc.gov/nchs/nhanes/continuousnhanes/default.aspx?Cycle=2021-2023>

## How to run

1. Open `Group-project-LSABD.Rproj` in RStudio (this sets the project root for all paths).
2. Install the packages once:
   `install.packages(c("tidyverse", "here", "rmarkdown", "survey", "car", "ggrepel", "patchwork", "ragg"))`
   and the font IBM Plex Sans (see `style guide/style_guide.pdf`, section 1).
3. Knit any `.Rmd` file in `analysis/`. Parts 2 and 3 load the preprocessed data with `load_preprocessed()`;
   if it does not exist yet, `02_preprocessing.Rmd` is knitted automatically first.
4. Part 4 is a Jupyter notebook (Python 3). Install its packages once with
   `pip install pandas numpy matplotlib seaborn scikit-learn pyreadr`.
   It reads `data/processed/nhanes_preprocessed.rds`, so knit `02_preprocessing.Rmd` first.

Figures and tables are saved in `results/`.
