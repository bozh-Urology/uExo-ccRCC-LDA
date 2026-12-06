(() => {
  "use strict";
  const model = window.UEXO_LDA_MODEL;
  const $ = (selector) => document.querySelector(selector);
  const fmt = (value, digits = 3) => Number(value).toLocaleString(undefined, { maximumFractionDigits: digits, minimumFractionDigits: digits });
  const logistic = (x) => x >= 0 ? 1 / (1 + Math.exp(-x)) : Math.exp(x) / (1 + Math.exp(x));

  if (!model || !Array.isArray(model.features)) {
    document.body.innerHTML = "<main class='wrap'><section class='warning'><strong>Model bundle unavailable.</strong> Re-run scripts/export_lda_web_model.R before publishing.</section></main>";
    return;
  }

  const inputGrid = $("#input-grid");
  const inputs = {};
  model.features.forEach((feature) => {
    const ref = model.feature_reference[feature];
    const row = document.createElement("label");
    row.className = "input-row";
    row.htmlFor = `input-${feature}`;
    row.innerHTML = `<span><span class="feature-name">${feature}</span><span class="feature-note">Observed training range: ${fmt(ref.observed_min)} to ${fmt(ref.observed_max)}</span></span><input class="value-input" id="input-${feature}" name="${feature}" inputmode="decimal" autocomplete="off" spellcheck="false" aria-label="${feature} log2 abundance" placeholder="log2 value">`;
    inputGrid.appendChild(row);
    inputs[feature] = row.querySelector("input");
  });

  function fillModelDetails() {
    const p = model.held_out_test_performance;
    $("#model-details").innerHTML = `
      <p><strong>Exact browser implementation:</strong> each entry is standardized with the fixed training parameters, then evaluated as a binary LDA posterior. No values are sent to a server.</p>
      <dl>
        <div><dt>Model</dt><dd>${model.model_type}</dd></div>
        <div><dt>Features</dt><dd>${model.features.join(", ")}</dd></div>
        <div><dt>Development set</dt><dd>${model.training.training_n} samples (${model.training.training_class_counts.HC} HC, ${model.training.training_class_counts.ccRCC} ccRCC)</dd></div>
        <div><dt>Development out-of-fold ROC AUC</dt><dd>${fmt(model.training.out_of_fold_AUC)}</dd></div>
        <div><dt>Internal holdout</dt><dd>${p.n} samples (${p.n_HC} HC, ${p.n_ccRCC} ccRCC)</dd></div>
        <div><dt>Holdout ROC AUC (95% CI)</dt><dd>${fmt(p.AUC)} (${fmt(p.AUC_CI_95[0])}–${fmt(p.AUC_CI_95[1])})</dd></div>
        <div><dt>Holdout average precision</dt><dd>${fmt(p.AP)}</dd></div>
        <div><dt>Internal accuracy / sensitivity / specificity</dt><dd>${fmt(p.Accuracy)} / ${fmt(p.Sensitivity)} / ${fmt(p.Specificity)}</dd></div>
        <div><dt>Decision threshold</dt><dd>${fmt(model.classification_threshold, 6)} (development Youden index)</dd></div>
        <div><dt>Browser vs R verification</dt><dd>Maximum absolute probability difference: ${Number(model.validation.portable_vs_R_max_abs_probability_error).toExponential(2)}</dd></div>
      </dl>
      <p>${model.training.split} ${model.training.selection} ${model.validation.validation_scope}</p>
      <p>${model.pre_processing.batch_correction} ${model.pre_processing.missing_values}</p>`;
  }
  fillModelDetails();

  function currentValues() {
    const values = {};
    let valid = true;
    model.features.forEach((feature) => {
      const text = inputs[feature].value.trim();
      const value = Number(text);
      const isValid = text !== "" && Number.isFinite(value);
      inputs[feature].classList.toggle("invalid", !isValid);
      if (!isValid) valid = false;
      values[feature] = value;
    });
    return { values, valid };
  }

  function rangeRow(feature, raw) {
    const ref = model.feature_reference[feature];
    const z = (raw - ref.training_mean) / ref.training_sd;
    let status = "Within observed training range";
    let className = "status-ok";
    if (raw < ref.observed_min || raw > ref.observed_max) {
      status = "Outside observed range (extrapolation)";
      className = "status-extrapolation";
    } else if (raw < ref.reference_p01 || raw > ref.reference_p99) {
      status = "Within range; outside 1st–99th percentile";
      className = "status-caution";
    }
    return { z, status, className };
  }

  function renderRangeTable(values) {
    const body = $("#range-table tbody");
    body.innerHTML = "";
    const ranges = [];
    model.features.forEach((feature) => {
      const ref = model.feature_reference[feature];
      const check = rangeRow(feature, values[feature]);
      ranges.push(check);
      const tr = document.createElement("tr");
      tr.innerHTML = `<td><strong>${feature}</strong></td><td>${fmt(values[feature])}</td><td>${fmt(ref.training_mean)} ± ${fmt(ref.training_sd)}</td><td>${fmt(ref.observed_min)} to ${fmt(ref.observed_max)}</td><td>${fmt(check.z)}</td><td class="${check.className}">${check.status}</td>`;
      body.appendChild(tr);
    });
    return ranges;
  }

  $("#prediction-form").addEventListener("submit", (event) => {
    event.preventDefault();
    const allChecksAccepted = [...document.querySelectorAll("[data-check]")].every((box) => box.checked);
    const { values, valid } = currentValues();
    const message = $("#form-message");
    if (!allChecksAccepted) { message.textContent = "Confirm all three compatibility checks before calculating the model posterior."; return; }
    if (!valid) { message.textContent = "Enter one finite numeric log2 value for every feature. Missing values are not imputed."; return; }
    message.textContent = "";

    const coefficients = model.linear_predictor.coefficients;
    let score = Number(model.linear_predictor.intercept);
    model.features.forEach((feature, index) => {
      const ref = model.feature_reference[feature];
      score += ((values[feature] - ref.training_mean) / ref.training_sd) * Number(coefficients[index]);
    });
    const probability = logistic(score);
    const ranges = renderRangeTable(values);
    const outside = ranges.filter((x) => x.className === "status-extrapolation");
    const caution = ranges.filter((x) => x.className === "status-caution");
    const result = $("#result-card");
    result.classList.remove("is-hidden");
    $("#probability").textContent = `${(probability * 100).toFixed(1)}%`;
    $("#probability-bar").style.width = `${probability * 100}%`;
    $("#class-label").textContent = probability >= model.classification_threshold ? "Model class at the fixed threshold: ccRCC" : "Model class at the fixed threshold: HC";
    $("#threshold-value").textContent = fmt(model.classification_threshold, 6);
    $("#score-value").textContent = fmt(score);
    const notice = $("#range-notice");
    if (outside.length) {
      $("#range-status").textContent = `${outside.length} extrapolated feature${outside.length === 1 ? "" : "s"}`;
      notice.className = "range-notice extrapolation";
      notice.textContent = `Extrapolation warning: ${outside.length} feature(s) lie outside the observed training range. The mathematical probability is shown, but this input pattern was not represented in model training and has no validated interpretation.`;
    } else if (caution.length) {
      $("#range-status").textContent = `${caution.length} tail-range feature${caution.length === 1 ? "" : "s"}`;
      notice.className = "range-notice caution";
      notice.textContent = `Caution: ${caution.length} feature(s) fall in the outer 1% of the training distribution, though still within its observed range. Interpret the output cautiously.`;
    } else {
      $("#range-status").textContent = "Within observed training ranges";
      notice.className = "range-notice ok";
      notice.textContent = "All entered values are within the observed development ranges.";
    }
    result.scrollIntoView({ behavior: "smooth", block: "start" });
  });

  $("#reset-button").addEventListener("click", () => {
    Object.values(inputs).forEach((input) => { input.value = ""; input.classList.remove("invalid"); });
    document.querySelectorAll("[data-check]").forEach((box) => { box.checked = false; });
    $("#form-message").textContent = "";
    $("#result-card").classList.add("is-hidden");
    $("#range-table tbody").innerHTML = "";
  });
})();
