#!/usr/bin/env Rscript

# Export the already fitted, eight-feature LDA as a browser-safe JSON bundle.
# The browser applies only the training-set centering/scaling saved here.  It
# deliberately does not try to run ComBat on a single user-entered sample.

options(stringsAsFactors = FALSE)

if (!requireNamespace("jsonlite", quietly = TRUE)) {
  stop("The jsonlite package is required to export the web model.", call. = FALSE)
}

features <- c("ICAM1", "VCAM1", "CD40", "CD74", "SLC16A1", "RHBDF2", "TIMP1", "ANGPTL2")
# Keep paths relative.  This intentionally avoids R for Windows locale failures
# when the parent project resides under a Chinese directory name.
source_root <- ".."
output_dir <- "."
input_file <- file.path(source_root, "input_expression.csv")
assignment_file <- file.path(source_root, "results", "00_train_test_assignment.csv")
model_file <- file.path(source_root, "results", "04_fitted_models.rds")

for (file in c(input_file, assignment_file, model_file)) {
  if (!file.exists(file)) stop("Missing source file: ", file, call. = FALSE)
}

read_csv <- function(path) utils::read.csv(path, check.names = FALSE, stringsAsFactors = FALSE,
                                           fileEncoding = "UTF-8", encoding = "UTF-8")
logit <- function(p) log(p / (1 - p))
sigmoid <- function(x) ifelse(x >= 0, 1 / (1 + exp(-x)), exp(x) / (1 + exp(x)))

expr <- read_csv(input_file)
expr$Gene <- toupper(trimws(as.character(expr$Gene)))
sample_ids <- setdiff(names(expr), "Gene")
assignment <- read_csv(assignment_file)
if (!identical(sample_ids, assignment$Sample)) stop("Saved sample assignment does not match the source expression file.", call. = FALSE)
if (!all(features %in% expr$Gene)) stop("At least one fixed feature is absent.", call. = FALSE)

raw_x <- as.data.frame(t(as.matrix(expr[match(features, expr$Gene), sample_ids, drop = FALSE])), check.names = FALSE)
colnames(raw_x) <- features
for (feature in features) raw_x[[feature]] <- as.numeric(raw_x[[feature]])
if (any(!is.finite(as.matrix(raw_x)))) stop("Source model features contain non-finite values.", call. = FALSE)

train_idx <- which(assignment$Split == "Train")
if (length(train_idx) == 0L) stop("No training samples found.", call. = FALSE)
train_raw <- raw_x[train_idx, , drop = FALSE]
center <- vapply(train_raw, mean, numeric(1))
scale_value <- vapply(train_raw, stats::sd, numeric(1))
if (any(!is.finite(scale_value)) || any(scale_value <= 0)) stop("Invalid training-set standard deviations.", call. = FALSE)

fits <- readRDS(model_file)
lda_fit <- fits[["LDA"]]
if (is.null(lda_fit) || !inherits(lda_fit, "lda")) stop("The saved LDA fit is unavailable.", call. = FALSE)
if (!identical(lda_fit$lev, c("HC", "ccRCC"))) stop("Unexpected LDA class order.", call. = FALSE)

# Recover the exact binary posterior log-odds on the standardized scale.  LDA
# is linear on this scale, so a zero vector plus each unit basis vector defines
# the intercept and all eight coefficients without approximating the R model.
zero <- as.data.frame(as.list(stats::setNames(rep(0, length(features)), features)), check.names = FALSE)
predict_probability <- function(x) as.numeric(MASS:::predict.lda(lda_fit, newdata = x)$posterior[, "ccRCC"])
intercept <- logit(predict_probability(zero))
coefficient <- vapply(features, function(feature) {
  basis <- zero
  basis[[feature]] <- 1
  logit(predict_probability(basis)) - intercept
}, numeric(1))

all_standardized <- sweep(sweep(as.matrix(raw_x), 2, center, "-"), 2, scale_value, "/")
portable_score <- as.numeric(intercept + all_standardized %*% coefficient[features])
portable_probability <- sigmoid(portable_score)
r_probability <- predict_probability(as.data.frame(all_standardized, check.names = FALSE))
max_abs_error <- max(abs(portable_probability - r_probability))
if (!is.finite(max_abs_error) || max_abs_error > 1e-10) {
  stop("Portable model does not reproduce MASS::predict.lda; maximum absolute error = ", format(max_abs_error, scientific = TRUE), call. = FALSE)
}

feature_reference <- lapply(features, function(feature) {
  values <- train_raw[[feature]]
  list(
    symbol = feature,
    training_mean = unname(center[[feature]]),
    training_sd = unname(scale_value[[feature]]),
    observed_min = unname(min(values)),
    observed_max = unname(max(values)),
    reference_p01 = unname(stats::quantile(values, 0.01, names = FALSE)),
    reference_p99 = unname(stats::quantile(values, 0.99, names = FALSE))
  )
})
names(feature_reference) <- features

performance_file <- file.path(source_root, "results", "01_eight_model_test_performance.csv")
performance <- read_csv(performance_file)
lda_performance <- performance[performance$Model == "LDA", , drop = FALSE]
if (nrow(lda_performance) != 1L) stop("Could not locate the LDA test-set performance row.", call. = FALSE)

bundle <- list(
  schema_version = "1.0.0",
  model_id = "uExo-ccRCC-LDA-8-v1",
  model_type = "Linear discriminant analysis (binary)",
  target_class = "ccRCC",
  reference_class = "HC",
  input_scale = "log2 abundance after the same pre-analytic and batch-harmonization workflow used for model development",
  pre_processing = list(
    user_input = "Enter one finite log2 value for every listed feature. Do not log-transform again.",
    model_standardization = "z = (input - training_mean) / training_sd; training parameters are fixed and never recalculated from the user input.",
    batch_correction = "The development matrix was ComBat-corrected before model fitting. ComBat cannot be validly estimated from one entered sample; the submitted values must already be harmonized to the model-compatible pipeline.",
    missing_values = "No missing-value imputation is performed.",
    range_policy = "A probability is calculated for finite inputs, but values outside the observed training range are explicitly flagged as extrapolation and have no validated interpretation."
  ),
  features = features,
  feature_reference = feature_reference,
  linear_predictor = list(
    scale = "training-standardized feature scale",
    intercept = unname(intercept),
    coefficients = as.list(unname(coefficient[features])),
    coefficient_feature_order = features,
    posterior = "P(ccRCC) = 1 / (1 + exp(-linear_predictor))"
  ),
  class_priors = as.list(unname(lda_fit$prior[c("HC", "ccRCC")])),
  class_prior_order = c("HC", "ccRCC"),
  training = list(
    training_n = length(train_idx),
    training_class_counts = as.list(table(factor(assignment$Group[train_idx], levels = c("HC", "ccRCC")))),
    split = "One fixed stratified 70:30 train/test split; seed 20260822.",
    development_matrix = "ComBat-corrected urinary extracellular-vesicle expression matrix"
  ),
  held_out_test_performance = as.list(lda_performance[1, c("AUC", "Accuracy", "Sensitivity", "Specificity", "Precision", "F1")]),
  classification_threshold = 0.5,
  validation = list(
    validation_scope = "Internal held-out test split only; no external clinical validation.",
    portable_vs_R_max_abs_probability_error = unname(max_abs_error),
    verification_samples = nrow(raw_x)
  ),
  disclaimer = "Research-use only. This classifier is not a medical device and must not be used alone to diagnose, screen for, treat, or make patient-management decisions. The displayed value is a model posterior conditioned on the development data and its class priors, not a population disease risk."
)

dir.create(file.path(output_dir, "model"), recursive = TRUE, showWarnings = FALSE)
dir.create(file.path(output_dir, "validation"), recursive = TRUE, showWarnings = FALSE)
model_json <- jsonlite::toJSON(bundle, auto_unbox = TRUE, pretty = TRUE, digits = NA, null = "null")
writeLines(model_json, file.path(output_dir, "model", "uExo_ccRCC_LDA_8_v1.json"), useBytes = TRUE)
# A JS wrapper allows the page to work from a local file path as well as from
# GitHub Pages, where fetch() is not required to load the model bundle.
writeLines(c("window.UEXO_LDA_MODEL =", model_json, ";"),
           file.path(output_dir, "model", "uExo_ccRCC_LDA_8_v1.js"), useBytes = TRUE)

validation_report <- data.frame(
  Check = c("Model", "Features", "Training samples", "Held-out test samples", "Maximum absolute probability difference: browser equation vs MASS::predict.lda"),
  Value = c("MASS::lda", paste(features, collapse = ", "), length(train_idx), sum(assignment$Split == "Test"), format(max_abs_error, scientific = TRUE)),
  stringsAsFactors = FALSE
)
utils::write.csv(validation_report, file.path(output_dir, "validation", "export_validation.csv"), row.names = FALSE, fileEncoding = "UTF-8")
cat("Exported model/uExo_ccRCC_LDA_8_v1.json\n")
cat("Maximum absolute probability error versus MASS::predict.lda:", format(max_abs_error, scientific = TRUE), "\n")
