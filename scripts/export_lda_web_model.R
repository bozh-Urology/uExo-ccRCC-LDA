#!/usr/bin/env Rscript

# Run from the repository root with the archived seven-protein analysis directory
# and its FINAL_log2_MinDet_q001_5113x135.csv as the two arguments.
suppressPackageStartupMessages(library(MASS))
args <- commandArgs(trailingOnly = TRUE)
if (length(args) != 2L) {
  stop("Usage: Rscript scripts/export_lda_web_model.R <analysis-dir> <frozen-matrix.csv>", call. = FALSE)
}
analysis_dir <- args[1]
matrix_file <- args[2]
locked <- readRDS(file.path(analysis_dir, "eight_models_locked.rds"))
recipe <- locked$models[[locked$selected]]
fit <- recipe$fit
features <- as.character(locked$features$Gene)
protein_ids <- as.character(locked$features$Protein_ID)
center <- recipe$scaler$center
scale_value <- recipe$scaler$scale
threshold <- locked$threshold
classes <- c("HC", "ccRCC")
expected <- c(TYMP = "P19971", VCAM1 = "P19320", ICAM1 = "P05362", PSMB9 = "P28065",
              VIM = "P08670", OAS2 = "P29728", PLOD1 = "Q02809")
stopifnot(identical(locked$selected, "lda"), identical(locked$positive, "ccRCC"),
          inherits(fit, "lda"), identical(fit$lev, classes),
          identical(features, names(expected)), identical(protein_ids, unname(expected)),
          identical(features, colnames(fit$means)), identical(features, names(center)),
          identical(features, names(scale_value)), all(is.finite(scale_value) & scale_value > 0),
          length(threshold) == 1L, is.finite(threshold), threshold > 0, threshold < 1)

# The matrix and saved split are used to verify the frozen fit and describe its
# development ranges. Model coefficients, scaling and threshold come from the fit.
matrix_hash <- locked$input_sha256$SHA256[locked$input_sha256$input == "expression"]
stopifnot(identical(unname(matrix_hash), digest::digest(file = matrix_file, algo = "sha256")))
expr <- as.data.frame(data.table::fread(matrix_file, encoding = "UTF-8", check.names = FALSE))
rows <- match(protein_ids, expr$Protein_ID)
stopifnot(identical(names(expr)[1:2], c("Protein_ID", "Gene")), !anyDuplicated(expr$Protein_ID),
          !anyNA(rows), identical(expr$Gene[rows], features))
x <- t(as.matrix(expr[rows, -(1:2), drop = FALSE]))
colnames(x) <- features
development_ids <- locked$development_ids
dev_x <- x[development_ids, , drop = FALSE]
stopifnot(!anyDuplicated(rownames(x)), !anyDuplicated(development_ids), all(is.finite(x)),
          nrow(dev_x) == fit$N, max(abs(colMeans(dev_x) - center)) < 1e-10,
          max(abs(apply(dev_x, 2, sd) - scale_value)) < 1e-10)

# For a binary LDA, the posterior log odds are affine on the standardized scale.
# Evaluate the origin and each unit vector to recover that equation from MASS.
posterior <- function(z) as.numeric(predict(fit, z)$posterior[, "ccRCC"])
basis <- rbind(rep(0, length(features)), diag(length(features)))
colnames(basis) <- features
log_odds <- qlogis(posterior(basis))
intercept <- log_odds[1]
coefficient <- log_odds[-1] - intercept
z <- sweep(sweep(x, 2, center, "-"), 2, scale_value, "/")
portable <- drop(plogis(intercept + z %*% coefficient))
r_error <- max(abs(portable - posterior(z)))

read_audit <- function(name) {
  con <- unz(file.path(analysis_dir, "ML_validation_details.zip"), name, open = "r")
  on.exit(close(con))
  utils::read.delim(con, check.names = FALSE)
}
# The final fit reproduces the apparent development predictions. The archived
# development OOF scores belong to the CV fits and supply the model-selection AUC.
apparent <- read_audit("development_apparent.tsv")
apparent <- apparent[apparent$model == "lda", ]
winner <- read_audit("winner_predictions.tsv")
hold <- winner[winner$stage == "Internal_holdout" & winner$model == "lda", ]
oof <- winner[winner$stage == "Development_OOF" & winner$model == "lda", ]
reference <- rbind(apparent[, c("sample_id", "prob_ccRCC")], hold[, c("sample_id", "prob_ccRCC")])
stopifnot(!anyDuplicated(reference$sample_id), setequal(reference$sample_id, rownames(x)),
          setequal(apparent$sample_id, development_ids), setequal(oof$sample_id, development_ids),
          !any(hold$sample_id %in% development_ids))
archive_error <- max(abs(portable[reference$sample_id] - reference$prob_ccRCC))
hold_calls <- ifelse(portable[hold$sample_id] >= threshold, "ccRCC", "HC")
stopifnot(r_error < 1e-10, archive_error < 1e-10, all(hold_calls == hold$predicted))

performance <- utils::read.csv(file.path(analysis_dir, "model_performance.csv"), fileEncoding = "UTF-8-BOM")
selected <- performance[performance$model == "lda" & performance$selected, ]
h <- selected[selected$stage == "Internal_holdout", ]
d <- selected[selected$stage == "Development_OOF", ]
cm <- table(factor(hold$group, levels = classes), factor(hold_calls, levels = classes))
stopifnot(nrow(h) == 1L, nrow(d) == 1L, h$n == nrow(hold), d$n == nrow(dev_x),
          d$rank_by_development_AUC == 1L, max(abs(c(h$threshold, d$threshold) - threshold)) < 1e-15,
          all(as.integer(cm) == c(h$TN, h$FN, h$FP, h$TP)))

feature_reference <- setNames(lapply(seq_along(features), function(i) {
  values <- dev_x[, i]
  list(symbol = features[i], protein_id = protein_ids[i], training_mean = unname(center[i]),
       training_sd = unname(scale_value[i]), observed_min = min(values), observed_max = max(values),
       reference_p01 = unname(quantile(values, 0.01)), reference_p99 = unname(quantile(values, 0.99)))
}), features)

bundle <- list(
  schema_version = "1.0.0",
  model_id = "uExo-ccRCC-LDA-7-v1",
  model_type = "Linear discriminant analysis (binary)",
  target_class = "ccRCC", reference_class = "HC",
  input_scale = "Urinary EV log2 LFQ abundance on the scale of the frozen MinDet matrix.",
  pre_processing = list(
    user_input = "Enter one finite, preprocessed log2 abundance for each of the seven proteins.",
    model_standardization = "z = (input - development mean) / development SD",
    batch_correction = "The development workflow adjusted log2 LFQ values for estimable batch effects with limma while preserving disease group.",
    missing_values = "The archived matrix used sample-wise MinDet at the 1st percentile after batch adjustment. The interface requires complete inputs.",
    range_policy = "Values outside the observed development range are flagged as extrapolations."
  ),
  features = features, feature_reference = feature_reference,
  linear_predictor = list(scale = "development-standardized feature scale", intercept = intercept,
                          coefficients = unname(coefficient), coefficient_feature_order = features,
                          posterior = "P(ccRCC) = 1 / (1 + exp(-linear_predictor))"),
  class_priors = unname(fit$prior[classes]), class_prior_order = classes,
  training = list(training_n = fit$N, training_class_counts = as.list(fit$counts[classes]),
                  split = sprintf("Stratified 70:30 development / internal holdout split (seed %d).", locked$seed),
                  development_matrix = "Batch-adjusted log2 urinary EV LFQ with MinDet (q = 0.01).",
                  selection = "Eight classifiers were compared by participant-level mean out-of-fold predictions across three repeats of nested cross-validation.",
                  out_of_fold_AUC = d$ROC_AUC),
  held_out_test_performance = list(n = h$n, n_HC = h$n_HC, n_ccRCC = h$n_ccRCC,
                                   AUC = h$ROC_AUC, AUC_CI_95 = c(h$ROC_AUC_CI_low, h$ROC_AUC_CI_high),
                                   AP = h$PR_AP, Accuracy = h$accuracy, Sensitivity = h$sensitivity,
                                   Specificity = h$specificity, Precision = h$TP / (h$TP + h$FP),
                                   F1 = 2 * h$TP / (2 * h$TP + h$FP + h$FN),
                                   TN = h$TN, FP = h$FP, FN = h$FN, TP = h$TP),
  classification_threshold = threshold,
  threshold_selection = "Maximum Youden index on development out-of-fold predictions. Assign ccRCC when the posterior meets or exceeds the locked threshold.",
  validation = list(validation_scope = "Exploratory internal validation. Protein selection and upstream batch adjustment used the full cohort, including holdout participants.",
                    portable_vs_R_max_abs_probability_error = r_error,
                    portable_vs_archived_max_abs_probability_error = archive_error,
                    verification_samples = nrow(x)),
  disclaimer = "Research use only. The posterior depends on the development cohort and its class priors. Clinical utility requires independent validation."
)

dir.create("model", showWarnings = FALSE)
dir.create("validation", showWarnings = FALSE)
prefix <- file.path("model", "uExo_ccRCC_LDA_7_v1")
json <- jsonlite::toJSON(bundle, auto_unbox = TRUE, pretty = TRUE, digits = 17)
writeLines(json, paste0(prefix, ".json"), useBytes = TRUE)
writeLines(c("window.UEXO_LDA_MODEL =", json, ";"), paste0(prefix, ".js"), useBytes = TRUE)

# Keep the native R model compatible with predict_locked() from the analysis.
native <- locked[c("selected", "threshold", "positive", "score_scale")]
native$features <- data.frame(Gene = features, Protein_ID = protein_ids)
native$models <- list(lda = recipe)
saveRDS(native, paste0(prefix, ".rds"), version = 3)

checks <- c(Model = bundle$model_id, Features = paste(features, collapse = ", "),
            "Development samples" = nrow(dev_x), "Internal holdout samples" = nrow(hold),
            "Locked threshold" = sprintf("%.17g", threshold), "Development OOF ROC AUC" = d$ROC_AUC,
            "Internal holdout ROC AUC" = h$ROC_AUC, "Internal holdout AP" = h$PR_AP,
            "Holdout TN / FP / FN / TP" = paste(c(h$TN, h$FP, h$FN, h$TP), collapse = " / "),
            "Verification samples" = nrow(x), "Maximum probability difference vs MASS" = format(r_error, scientific = TRUE),
            "Maximum probability difference vs archived predictions" = format(archive_error, scientific = TRUE))
utils::write.csv(data.frame(Check = names(checks), Value = unname(checks)),
                 file.path("validation", "export_validation.csv"), row.names = FALSE)
cat("Exported", bundle$model_id, "and verified", nrow(x), "predictions. Maximum error vs archived predictions:", archive_error, "\n")
