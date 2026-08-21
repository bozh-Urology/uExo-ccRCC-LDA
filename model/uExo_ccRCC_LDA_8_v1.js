window.UEXO_LDA_MODEL =
{
  "schema_version": "1.0.0",
  "model_id": "uExo-ccRCC-LDA-8-v1",
  "model_type": "Linear discriminant analysis (binary)",
  "target_class": "ccRCC",
  "reference_class": "HC",
  "input_scale": "log2 abundance after the same pre-analytic and batch-harmonization workflow used for model development",
  "pre_processing": {
    "user_input": "Enter one finite log2 value for every listed feature. Do not log-transform again.",
    "model_standardization": "z = (input - training_mean) / training_sd; training parameters are fixed and never recalculated from the user input.",
    "batch_correction": "The development matrix was ComBat-corrected before model fitting. ComBat cannot be validly estimated from one entered sample; the submitted values must already be harmonized to the model-compatible pipeline.",
    "missing_values": "No missing-value imputation is performed.",
    "range_policy": "A probability is calculated for finite inputs, but values outside the observed training range are explicitly flagged as extrapolation and have no validated interpretation."
  },
  "features": ["ICAM1", "VCAM1", "CD40", "CD74", "SLC16A1", "RHBDF2", "TIMP1", "ANGPTL2"],
  "feature_reference": {
    "ICAM1": {
      "symbol": "ICAM1",
      "training_mean": 21.4806940748947,
      "training_sd": 0.94348024065078,
      "observed_min": 19.2229102888167,
      "observed_max": 25.0156805501608,
      "reference_p01": 19.2892987077397,
      "reference_p99": 24.469514272313
    },
    "VCAM1": {
      "symbol": "VCAM1",
      "training_mean": 18.3320339297241,
      "training_sd": 1.89061192728592,
      "observed_min": 13.2177360258791,
      "observed_max": 21.7493042345664,
      "reference_p01": 13.3442086669694,
      "reference_p99": 21.1339749499827
    },
    "CD40": {
      "symbol": "CD40",
      "training_mean": 18.441227578219,
      "training_sd": 1.09868467451183,
      "observed_min": 13.09927283,
      "observed_max": 21.1545923053279,
      "reference_p01": 14.1366518640381,
      "reference_p99": 20.5390750690719
    },
    "CD74": {
      "symbol": "CD74",
      "training_mean": 19.5627232312444,
      "training_sd": 1.43059685287753,
      "observed_min": 13.3355182415828,
      "observed_max": 23.0207478591698,
      "reference_p01": 15.0943930565611,
      "reference_p99": 22.6056447027186
    },
    "SLC16A1": {
      "symbol": "SLC16A1",
      "training_mean": 22.2303615794279,
      "training_sd": 1.07267379292421,
      "observed_min": 19.6720786035157,
      "observed_max": 25.1453633145173,
      "reference_p01": 19.7441878882513,
      "reference_p99": 24.2736601117297
    },
    "RHBDF2": {
      "symbol": "RHBDF2",
      "training_mean": 14.8867787357518,
      "training_sd": 1.07095576297862,
      "observed_min": 12.1749962754713,
      "observed_max": 17.5117490498497,
      "reference_p01": 12.3940591032616,
      "reference_p99": 17.3459232390324
    },
    "TIMP1": {
      "symbol": "TIMP1",
      "training_mean": 19.2189324629681,
      "training_sd": 2.43508527605728,
      "observed_min": 12.0326509345906,
      "observed_max": 23.2526670716178,
      "reference_p01": 12.6322657192444,
      "reference_p99": 22.6616043620907
    },
    "ANGPTL2": {
      "symbol": "ANGPTL2",
      "training_mean": 20.6647529750735,
      "training_sd": 2.47951565053375,
      "observed_min": 13.4676577681622,
      "observed_max": 28.0577242835732,
      "reference_p01": 15.4541841645298,
      "reference_p99": 26.6417406920182
    }
  },
  "linear_predictor": {
    "scale": "training-standardized feature scale",
    "intercept": 1.43769391540708,
    "coefficients": [
      0.104052364490995,
      0.915884186451902,
      0.54896852053585,
      0.119975665389528,
      0.127212597410956,
      0.499343689776537,
      0.603902355995303,
      0.983353592688833
    ],
    "coefficient_feature_order": ["ICAM1", "VCAM1", "CD40", "CD74", "SLC16A1", "RHBDF2", "TIMP1", "ANGPTL2"],
    "posterior": "P(ccRCC) = 1 / (1 + exp(-linear_predictor))"
  },
  "class_priors": [
    0.308510638297872,
    0.691489361702128
  ],
  "class_prior_order": ["HC", "ccRCC"],
  "training": {
    "training_n": 94,
    "training_class_counts": {
      "HC": 29,
      "ccRCC": 65
    },
    "split": "One fixed stratified 70:30 train/test split; seed 20260822.",
    "development_matrix": "ComBat-corrected urinary extracellular-vesicle expression matrix"
  },
  "held_out_test_performance": {
    "AUC": 0.928571428571429,
    "Accuracy": 0.902439024390244,
    "Sensitivity": 0.964285714285714,
    "Specificity": 0.769230769230769,
    "Precision": 0.9,
    "F1": 0.931034482758621
  },
  "classification_threshold": 0.5,
  "validation": {
    "validation_scope": "Internal held-out test split only; no external clinical validation.",
    "portable_vs_R_max_abs_probability_error": 9.43689570931383e-16,
    "verification_samples": 135
  },
  "disclaimer": "Research-use only. This classifier is not a medical device and must not be used alone to diagnose, screen for, treat, or make patient-management decisions. The displayed value is a model posterior conditioned on the development data and its class priors, not a population disease risk."
}
;
