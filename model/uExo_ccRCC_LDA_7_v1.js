window.UEXO_LDA_MODEL =
{
  "schema_version": "1.0.0",
  "model_id": "uExo-ccRCC-LDA-7-v1",
  "model_type": "Linear discriminant analysis (binary)",
  "target_class": "ccRCC",
  "reference_class": "HC",
  "input_scale": "Urinary EV log2 LFQ abundance on the scale of the frozen MinDet matrix.",
  "pre_processing": {
    "user_input": "Enter one finite, preprocessed log2 abundance for each of the seven proteins.",
    "model_standardization": "z = (input - development mean) / development SD",
    "batch_correction": "The development workflow adjusted log2 LFQ values for estimable batch effects with limma while preserving disease group.",
    "missing_values": "The archived matrix used sample-wise MinDet at the 1st percentile after batch adjustment. The interface requires complete inputs.",
    "range_policy": "Values outside the observed development range are flagged as extrapolations."
  },
  "features": ["TYMP", "VCAM1", "ICAM1", "PSMB9", "VIM", "OAS2", "PLOD1"],
  "feature_reference": {
    "TYMP": {
      "symbol": "TYMP",
      "protein_id": "P19971",
      "training_mean": 19.931903908335588,
      "training_sd": 0.96167532853207971,
      "observed_min": 17.557210699610749,
      "observed_max": 22.490065124679077,
      "reference_p01": 17.703005243238099,
      "reference_p99": 21.86524123683861
    },
    "VCAM1": {
      "symbol": "VCAM1",
      "protein_id": "P19320",
      "training_mean": 19.126026795196793,
      "training_sd": 1.8128004191543008,
      "observed_min": 13.866732325789933,
      "observed_max": 22.679847772965616,
      "reference_p01": 14.069718779150399,
      "reference_p99": 22.01232928270089
    },
    "ICAM1": {
      "symbol": "ICAM1",
      "protein_id": "P05362",
      "training_mean": 21.677382553003831,
      "training_sd": 1.1722024990392101,
      "observed_min": 18.939685061823628,
      "observed_max": 25.585043644155526,
      "reference_p01": 19.333709285285334,
      "reference_p99": 24.505902422407676
    },
    "PSMB9": {
      "symbol": "PSMB9",
      "protein_id": "P28065",
      "training_mean": 20.154768030191672,
      "training_sd": 1.4267027716517364,
      "observed_min": 14.084997329403338,
      "observed_max": 22.392639010479932,
      "reference_p01": 14.358957494563136,
      "reference_p99": 22.314261697818811
    },
    "VIM": {
      "symbol": "VIM",
      "protein_id": "P08670",
      "training_mean": 20.725141336067104,
      "training_sd": 1.1273646518902201,
      "observed_min": 17.779986921012082,
      "observed_max": 25.232510200690903,
      "reference_p01": 18.46510265944891,
      "reference_p99": 24.301664710188678
    },
    "OAS2": {
      "symbol": "OAS2",
      "protein_id": "P29728",
      "training_mean": 20.750599790894107,
      "training_sd": 1.3899535186864214,
      "observed_min": 17.169950339345082,
      "observed_max": 23.796441029215863,
      "reference_p01": 17.289549087482623,
      "reference_p99": 23.465217961540358
    },
    "PLOD1": {
      "symbol": "PLOD1",
      "protein_id": "Q02809",
      "training_mean": 17.338792102561865,
      "training_sd": 1.9478689566027987,
      "observed_min": 13.866732325789933,
      "observed_max": 21.244131174168739,
      "reference_p01": 13.993815309785839,
      "reference_p99": 21.145700960451297
    }
  },
  "linear_predictor": {
    "scale": "development-standardized feature scale",
    "intercept": 1.355206047590499,
    "coefficients": [-0.51164431818964307, 2.0063443079131367, -0.31550505360512937, 0.52049715379996386, 0.34825334116109219, -0.49190894172978716, 0.68369149953801234],
    "coefficient_feature_order": ["TYMP", "VCAM1", "ICAM1", "PSMB9", "VIM", "OAS2", "PLOD1"],
    "posterior": "P(ccRCC) = 1 / (1 + exp(-linear_predictor))"
  },
  "class_priors": [0.30851063829787234, 0.69148936170212771],
  "class_prior_order": ["HC", "ccRCC"],
  "training": {
    "training_n": 94,
    "training_class_counts": {
      "HC": 29,
      "ccRCC": 65
    },
    "split": "Stratified 70:30 development / internal holdout split (seed 20261128).",
    "development_matrix": "Batch-adjusted log2 urinary EV LFQ with MinDet (q = 0.01).",
    "selection": "Eight classifiers were compared by participant-level mean out-of-fold predictions across three repeats of nested cross-validation.",
    "out_of_fold_AUC": 0.84190981432360745
  },
  "held_out_test_performance": {
    "n": 41,
    "n_HC": 13,
    "n_ccRCC": 28,
    "AUC": 0.85164835164835162,
    "AUC_CI_95": [0.69693435640878887, 1],
    "AP": 0.88281673538175776,
    "Accuracy": 0.73170731707317072,
    "Sensitivity": 0.6428571428571429,
    "Specificity": 0.92307692307692313,
    "Precision": 0.94736842105263153,
    "F1": 0.76595744680851063,
    "TN": 12,
    "FP": 1,
    "FN": 10,
    "TP": 18
  },
  "classification_threshold": 0.81037733740024154,
  "threshold_selection": "Maximum Youden index on development out-of-fold predictions. Assign ccRCC when the posterior meets or exceeds the locked threshold.",
  "validation": {
    "validation_scope": "Exploratory internal validation. Protein selection and upstream batch adjustment used the full cohort, including holdout participants.",
    "portable_vs_R_max_abs_probability_error": 1.2212453270876722e-15,
    "portable_vs_archived_max_abs_probability_error": 1.2212453270876722e-15,
    "verification_samples": 135
  },
  "disclaimer": "Research use only. The posterior depends on the development cohort and its class priors. Clinical utility requires independent validation."
}
;
