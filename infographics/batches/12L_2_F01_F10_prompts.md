# Batch 1 | F01 to F10

Submit each of the ten prompts as a separate image request. No contact sheet. Review metadata separately.

# F01 | Nonlinear workflow

**Copy the following prompt as a single image request.**

Create exactly ONE separate landscape scientific infographic for the R package nlrFlow, English only, 3:2 preferred. White background, three balanced technical panels A–C, generous 6% safe margins, navy text (#17324D), teal primary (#007C83), orange alternative (#D97706), purple auxiliary (#72569A), gray secondary (#6B7280). Flat vector-like aesthetic, readable sans-serif typography, direct labels plus line styles, clear contrast and no text collisions. Use only the title, panel letters, required short labels, essential equations/axis units and specified footer. No decorative photos, external logos, legends with invented statistics, or fake citations. Keep all visible text accurate and large. Schematic teaching illustration unless otherwise stated; do not invent empirical observations or fitted results. Preserve the whole image; do not crop. Produce no contact sheet, no multi-figure grid, and no other output images in this request.

Exact title: “Nonlinear workflow”. Exact footer: “nlrFlow | F01 | Conceptual illustration”.

Composition: A: study question → experimental unit → response and covariates. B: candidate equations → starts → fit → admissibility and residual diagnostics, with a return arrow for revision. C: independent target-aware validation → scientific interpretation → report.

Required short labels (preserve notation and units): Study design; Fit; Diagnose; Validate; Interpret; Report.

Scientific constraints: Conceptual flow; no universal acceptance claim. Show a dashed revision loop from diagnostics to model choice, not a mandatory acceptance arrow. Separate independent validation from fitting. No numerical data.

Do not render the following editorial metadata on the image.

---

**Editorial metadata (not part of the image prompt)**

- Original visual brief: Study design to fit, diagnosis, prediction and interpretation.
- Primary vignette IDs: v01;v42.
- Source files: vignettes/v01-foundations.Rmd, vignettes/v42-getting-started-tutorial-pt.Rmd, vignettes/v42-getting-started-tutorial.Rmd.
- Related public interfaces: `nl_audit()`, `nl_fit()`, `nl_diagnose()`, `nl_cv()`, `nl_report()`.
- Caption (external): A nonlinear analysis is an iterative process: study design determines the estimand and validation target, and diagnostic failures can trigger revision.
- Proposed alt text: Three-panel conceptual diagram: study question → experimental unit → response and covariates. candidate equations → starts → fit → admissibility and residual diagnostics, with a return arrow for revision. independent target-aware validation → scientific interpretation → report.
- Asset stem: `F01_nonlinear_workflow`; actual extension determined from the native generated file.
- Reject if any specified panel, label, equation, domain, unit, or scientific constraint is violated, or if the figure depicts invented empirical results.
- Status: PROMPT READY; IMAGE NOT GENERATED; SCIENTIFIC AND VISUAL REVIEW PENDING.


---

# F02 | Linear versus nonlinear parameters

**Copy the following prompt as a single image request.**

Create exactly ONE separate landscape scientific infographic for the R package nlrFlow, English only, 3:2 preferred. White background, three balanced technical panels A–C, generous 6% safe margins, navy text (#17324D), teal primary (#007C83), orange alternative (#D97706), purple auxiliary (#72569A), gray secondary (#6B7280). Flat vector-like aesthetic, readable sans-serif typography, direct labels plus line styles, clear contrast and no text collisions. Use only the title, panel letters, required short labels, essential equations/axis units and specified footer. No decorative photos, external logos, legends with invented statistics, or fake citations. Keep all visible text accurate and large. Schematic teaching illustration unless otherwise stated; do not invent empirical observations or fitted results. Preserve the whole image; do not crop. Produce no contact sheet, no multi-figure grid, and no other output images in this request.

Exact title: “Linear versus nonlinear parameters”. Exact footer: “nlrFlow | F02 | Conceptual illustration”.

Composition: A: quadratic predictor curve y=a+b x+c x², with a,b,c identified as linear coefficients. B: exponential saturation y=A(1−exp(−kx)), k inside exponent. C: compare linear and nonlinear dependence on parameters using highlighted parameter positions.

Required short labels (preserve notation and units): Nonlinear in x ≠ nonlinear in parameters; Linear coefficients; Nonlinear rate parameter.

Scientific constraints: Distinguish predictor curvature from parameter nonlinearity. Both plots can be curved. Do not depict linear regression as always a straight line. Use generic response units and x≥0 for saturation.

Do not render the following editorial metadata on the image.

---

**Editorial metadata (not part of the image prompt)**

- Original visual brief: Curves with linear versus nonlinear parameter dependence.
- Primary vignette IDs: v01.
- Source files: vignettes/v01-foundations.Rmd.
- Related public interfaces: `nl_models()`, `nl_model_info()`, `nl_fit()`.
- Caption (external): Curvature in the predictor does not determine whether regression is nonlinear in its unknown parameters.
- Proposed alt text: Three-panel conceptual diagram: quadratic predictor curve y=a+b x+c x², with a,b,c identified as linear coefficients. exponential saturation y=A(1−exp(−kx)), k inside exponent. compare linear and nonlinear dependence on parameters using highlighted parameter positions.
- Asset stem: `F02_linear_versus_nonlinear_parameters`; actual extension determined from the native generated file.
- Reject if any specified panel, label, equation, domain, unit, or scientific constraint is violated, or if the figure depicts invented empirical results.
- Status: PROMPT READY; IMAGE NOT GENERATED; SCIENTIFIC AND VISUAL REVIEW PENDING.


---

# F03 | Starting values and convergence

**Copy the following prompt as a single image request.**

Create exactly ONE separate landscape scientific infographic for the R package nlrFlow, English only, 3:2 preferred. White background, three balanced technical panels A–C, generous 6% safe margins, navy text (#17324D), teal primary (#007C83), orange alternative (#D97706), purple auxiliary (#72569A), gray secondary (#6B7280). Flat vector-like aesthetic, readable sans-serif typography, direct labels plus line styles, clear contrast and no text collisions. Use only the title, panel letters, required short labels, essential equations/axis units and specified footer. No decorative photos, external logos, legends with invented statistics, or fake citations. Keep all visible text accurate and large. Schematic teaching illustration unless otherwise stated; do not invent empirical observations or fitted results. Preserve the whole image; do not crop. Produce no contact sheet, no multi-figure grid, and no other output images in this request.

Exact title: “Starting values and convergence”. Exact footer: “nlrFlow | F03 | Conceptual illustration”.

Composition: A: schematic two-dimensional objective contours with two basins. B: three starting points and routes ending at different minima. C: checklist of finite objective, convergence, admissibility and diagnostics.

Required short labels (preserve notation and units): Starting values; Local minimum; Lower objective; Check admissibility.

Scientific constraints: Illustrative surface; convergence is not validity. No fabricated loss values or optimizer trajectories from actual software. Lower objective alone does not establish biological plausibility.

Do not render the following editorial metadata on the image.

---

**Editorial metadata (not part of the image prompt)**

- Original visual brief: Objective surface, multiple starts and local optima.
- Primary vignette IDs: v02.
- Source files: vignettes/v02-starting-values-convergence.Rmd.
- Related public interfaces: `nl_start()`, `nl_multistart()`, `nl_global_start()`, `nl_diagnose()`.
- Caption (external): Multiple starts can reveal competing minima; numerical convergence must be assessed alongside model admissibility and fit diagnostics.
- Proposed alt text: Three-panel conceptual diagram: schematic two-dimensional objective contours with two basins. three starting points and routes ending at different minima. checklist of finite objective, convergence, admissibility and diagnostics.
- Asset stem: `F03_starting_values_and_convergence`; actual extension determined from the native generated file.
- Reject if any specified panel, label, equation, domain, unit, or scientific constraint is violated, or if the figure depicts invented empirical results.
- Status: PROMPT READY; IMAGE NOT GENERATED; SCIENTIFIC AND VISUAL REVIEW PENDING.


---

# F04 | Growth model families

**Copy the following prompt as a single image request.**

Create exactly ONE separate landscape scientific infographic for the R package nlrFlow, English only, 3:2 preferred. White background, three balanced technical panels A–C, generous 6% safe margins, navy text (#17324D), teal primary (#007C83), orange alternative (#D97706), purple auxiliary (#72569A), gray secondary (#6B7280). Flat vector-like aesthetic, readable sans-serif typography, direct labels plus line styles, clear contrast and no text collisions. Use only the title, panel letters, required short labels, essential equations/axis units and specified footer. No decorative photos, external logos, legends with invented statistics, or fake citations. Keep all visible text accurate and large. Schematic teaching illustration unless otherwise stated; do not invent empirical observations or fitted results. Preserve the whole image; do not crop. Produce no contact sheet, no multi-figure grid, and no other output images in this request.

Exact title: “Growth model families”. Exact footer: “nlrFlow | F04 | Conceptual illustration”.

Composition: A: shared-axis sigmoid curves with common positive asymptote A. B: markers for logistic t_i=xmid, Gompertz t_i=xmid, Richards t_i=xmid−scal log(nu). C: relative response at logistic and Gompertz inflection A/2 and A/e; Richards A/(1+nu)^(1/nu).

Required short labels (preserve notation and units): Logistic; Gompertz; Richards; Upper asymptote; Inflection.

Scientific constraints: Use comparable scales; label inflections. Use increasing curves, nu>0, scal>0, k>0. Set the three inflection times apart only as a conceptual illustration; no implied fitted okra results. Mark half-response separately from inflection where they differ.

Do not render the following editorial metadata on the image.

---

**Editorial metadata (not part of the image prompt)**

- Original visual brief: Logistic, Gompertz, Richards curves.
- Primary vignette IDs: v03;v43.
- Source files: vignettes/v03-okra-case-study.Rmd, vignettes/v43-parameter-interpretation.Rmd.
- Related public interfaces: `nl_model_info()`, `nl_interpret_parameters()`, `nl_curve_features()`.
- Caption (external): Increasing sigmoid families differ in asymmetry and the response fraction at maximum absolute growth.
- Proposed alt text: Three-panel conceptual diagram: shared-axis sigmoid curves with common positive asymptote A. markers for logistic t_i=xmid, Gompertz t_i=xmid, Richards t_i=xmid−scal log(nu). relative response at logistic and Gompertz inflection A/2 and A/e; Richards A/(1+nu)^(1/nu).
- Asset stem: `F04_growth_model_families`; actual extension determined from the native generated file.
- Reject if any specified panel, label, equation, domain, unit, or scientific constraint is violated, or if the figure depicts invented empirical results.
- Status: PROMPT READY; IMAGE NOT GENERATED; SCIENTIFIC AND VISUAL REVIEW PENDING.


---

# F05 | Growth rates and phases

**Copy the following prompt as a single image request.**

Create exactly ONE separate landscape scientific infographic for the R package nlrFlow, English only, 3:2 preferred. White background, three balanced technical panels A–C, generous 6% safe margins, navy text (#17324D), teal primary (#007C83), orange alternative (#D97706), purple auxiliary (#72569A), gray secondary (#6B7280). Flat vector-like aesthetic, readable sans-serif typography, direct labels plus line styles, clear contrast and no text collisions. Use only the title, panel letters, required short labels, essential equations/axis units and specified footer. No decorative photos, external logos, legends with invented statistics, or fake citations. Keep all visible text accurate and large. Schematic teaching illustration unless otherwise stated; do not invent empirical observations or fitted results. Preserve the whole image; do not crop. Produce no contact sheet, no multi-figure grid, and no other output images in this request.

Exact title: “Growth rates and phases”. Exact footer: “nlrFlow | F05 | Conceptual illustration”.

Composition: A: increasing logistic mass trajectory with time in days and response in g. B: first derivative, positive bell-shaped rate (g/day). C: second derivative (g/day²), positive before inflection and negative afterwards; align vertical inflection marker across panels. Add a small horizontal response threshold and mark its crossing within the illustrated domain; never use missing endpoints as zeros.

Required short labels (preserve notation and units): Mass (g); Growth rate (g/day); Acceleration (g/day²); Inflection.

Scientific constraints: Identify domain and units. Schematic logistic, not real observations. Do not imply that the acceleration is always positive or that maximum mass occurs at the inflection. Shared time domain.

Do not render the following editorial metadata on the image.

---

**Editorial metadata (not part of the image prompt)**

- Original visual brief: Response, first and second derivatives.
- Primary vignette IDs: v44.
- Source files: vignettes/v44-curve-features.Rmd.
- Related public interfaces: `nl_curve_features()`, `nl_derive()`.
- Caption (external): For an increasing logistic curve, maximum absolute growth coincides with zero acceleration, not maximum accumulated mass.
- Proposed alt text: Three-panel conceptual diagram: increasing logistic mass trajectory with time in days and response in g. first derivative, positive bell-shaped rate (g/day). second derivative (g/day²), positive before inflection and negative afterwards; align vertical inflection marker across panels. Add a small horizontal response threshold and mark its crossing within the illustrated domain; never use missing endpoints as zeros.
- Asset stem: `F05_growth_rates_and_phases`; actual extension determined from the native generated file.
- Reject if any specified panel, label, equation, domain, unit, or scientific constraint is violated, or if the figure depicts invented empirical results.
- Status: PROMPT READY; IMAGE NOT GENERATED; SCIENTIFIC AND VISUAL REVIEW PENDING.


---

# F06 | Okra data hierarchy

**Copy the following prompt as a single image request.**

Create exactly ONE separate landscape scientific infographic for the R package nlrFlow, English only, 3:2 preferred. White background, three balanced technical panels A–C, generous 6% safe margins, navy text (#17324D), teal primary (#007C83), orange alternative (#D97706), purple auxiliary (#72569A), gray secondary (#6B7280). Flat vector-like aesthetic, readable sans-serif typography, direct labels plus line styles, clear contrast and no text collisions. Use only the title, panel letters, required short labels, essential equations/axis units and specified footer. No decorative photos, external logos, legends with invented statistics, or fake citations. Keep all visible text accurate and large. Schematic teaching illustration unless otherwise stated; do not invent empirical observations or fitted results. Preserve the whole image; do not crop. Produce no contact sheet, no multi-figure grid, and no other output images in this request.

Exact title: “Okra data hierarchy”. Exact footer: “nlrFlow | F06 | Recorded counts only”.

Composition: A: table icon marked 530 recorded rows, ten sampling days, 53 rows/day. B: arrow to ten time-specific means, with count retained. C: unknown plant/fruit/plot identity and unknown length unit, no independent validation from raw versus means.

Required short labels (preserve notation and units): 530 recorded rows; 10 sampling days; 53 rows/day; 10 means; Unit and hierarchy unconfirmed.

Scientific constraints: Use recorded provenance; no invented observations. Use counts only, not invented observations or raw trajectories. Source: packaged okra_growth_raw.csv and okra_growth_means.csv, V03. Row ID is not an experimental-unit ID.

Do not render the following editorial metadata on the image.

---

**Editorial metadata (not part of the image prompt)**

- Original visual brief: Raw observations, means and experimental units.
- Primary vignette IDs: v03.
- Source files: vignettes/v03-okra-case-study.Rmd.
- Related public interfaces: `nl_data()`, `nl_audit()`, `nl_fit()`.
- Caption (external): The okra mean table is derived from the recorded raw rows; the true experimental hierarchy and length unit remain unconfirmed.
- Proposed alt text: Diagram of the 530 recorded okra rows summarized into ten means, with unconfirmed experimental-unit hierarchy and length unit.
- Asset stem: `F06_okra_data_hierarchy`; actual extension determined from the native generated file.
- Reject if any specified panel, label, equation, domain, unit, or scientific constraint is violated, or if the figure depicts invented empirical results.
- Status: PROMPT READY; IMAGE NOT GENERATED; SCIENTIFIC AND VISUAL REVIEW PENDING.


---

# F07 | Dose response and plateaus

**Copy the following prompt as a single image request.**

Create exactly ONE separate landscape scientific infographic for the R package nlrFlow, English only, 3:2 preferred. White background, three balanced technical panels A–C, generous 6% safe margins, navy text (#17324D), teal primary (#007C83), orange alternative (#D97706), purple auxiliary (#72569A), gray secondary (#6B7280). Flat vector-like aesthetic, readable sans-serif typography, direct labels plus line styles, clear contrast and no text collisions. Use only the title, panel letters, required short labels, essential equations/axis units and specified footer. No decorative photos, external logos, legends with invented statistics, or fake citations. Keep all visible text accurate and large. Schematic teaching illustration unless otherwise stated; do not invent empirical observations or fitted results. Preserve the whole image; do not crop. Produce no contact sheet, no multi-figure grid, and no other output images in this request.

Exact title: “Dose response and plateaus”. Exact footer: “nlrFlow | F07 | Conceptual illustration”.

Composition: A: rising Mitscherlich approaches but does not reach its asymptote at finite dose. B: linear-plateau curve with sharp knot B. C: quadratic-plateau smooth join at B=−b1/(2b2), b1>0 and b2<0.

Required short labels (preserve notation and units): Dose; Response; Asymptote; Linear plateau; Quadratic plateau.

Scientific constraints: Label knots and domain. Show nonnegative dose, equal axis scales and illustrative curves. Do not equate asymptote with economic optimum or label a Mitscherlich finite knot.

Do not render the following editorial metadata on the image.

---

**Editorial metadata (not part of the image prompt)**

- Original visual brief: Mitscherlich, linear- and quadratic-plateau.
- Primary vignette IDs: v06.
- Source files: vignettes/v06-soil-fertility.Rmd.
- Related public interfaces: `nl_model_info()`, `nl_derive()`, `nl_decision()`.
- Caption (external): Different fertilizer-response models express saturation through an asymptote or a finite plateau, with distinct implications for dose selection.
- Proposed alt text: Three-panel conceptual diagram: rising Mitscherlich approaches but does not reach its asymptote at finite dose. linear-plateau curve with sharp knot B. quadratic-plateau smooth join at B=−b1/(2b2), b1>0 and b2<0.
- Asset stem: `F07_dose_response_and_plateaus`; actual extension determined from the native generated file.
- Reject if any specified panel, label, equation, domain, unit, or scientific constraint is violated, or if the figure depicts invented empirical results.
- Status: PROMPT READY; IMAGE NOT GENERATED; SCIENTIFIC AND VISUAL REVIEW PENDING.


---

# F08 | Soil infiltration

**Copy the following prompt as a single image request.**

Create exactly ONE separate landscape scientific infographic for the R package nlrFlow, English only, 3:2 preferred. White background, three balanced technical panels A–C, generous 6% safe margins, navy text (#17324D), teal primary (#007C83), orange alternative (#D97706), purple auxiliary (#72569A), gray secondary (#6B7280). Flat vector-like aesthetic, readable sans-serif typography, direct labels plus line styles, clear contrast and no text collisions. Use only the title, panel letters, required short labels, essential equations/axis units and specified footer. No decorative photos, external logos, legends with invented statistics, or fake citations. Keep all visible text accurate and large. Schematic teaching illustration unless otherwise stated; do not invent empirical observations or fitted results. Preserve the whole image; do not crop. Produce no contact sheet, no multi-figure grid, and no other output images in this request.

Exact title: “Soil infiltration”. Exact footer: “nlrFlow | F08 | Conceptual illustration”.

Composition: A: schematic cumulative infiltration I(t) increasing from zero. B: rate dI/dt decreases toward a positive steady rate for an illustrative infiltration process. C: small interval Δt maps area under rate to increment ΔI.

Required short labels (preserve notation and units): Time (min); Cumulative infiltration (mm); Infiltration rate (mm/min).

Scientific constraints: Separate units and estimands. Use monotone cumulative curve consistent with positive declining derivative; no claim of a fitted soil curve or a specific registry model. Separate cumulative quantity and rate units.

Do not render the following editorial metadata on the image.

---

**Editorial metadata (not part of the image prompt)**

- Original visual brief: Infiltration rate and cumulative infiltration.
- Primary vignette IDs: v05.
- Source files: vignettes/v05-soils.Rmd.
- Related public interfaces: `nl_fit()`, `nl_curve_features()`, `nl_derive()`.
- Caption (external): Infiltration rate is the time derivative of cumulative infiltration; integration recovers the accumulated water depth.
- Proposed alt text: Three-panel conceptual diagram: schematic cumulative infiltration I(t) increasing from zero. rate dI/dt decreases toward a positive steady rate for an illustrative infiltration process. small interval Δt maps area under rate to increment ΔI.
- Asset stem: `F08_soil_infiltration`; actual extension determined from the native generated file.
- Reject if any specified panel, label, equation, domain, unit, or scientific constraint is violated, or if the figure depicts invented empirical results.
- Status: PROMPT READY; IMAGE NOT GENERATED; SCIENTIFIC AND VISUAL REVIEW PENDING.


---

# F09 | Soil water retention

**Copy the following prompt as a single image request.**

Create exactly ONE separate landscape scientific infographic for the R package nlrFlow, English only, 3:2 preferred. White background, three balanced technical panels A–C, generous 6% safe margins, navy text (#17324D), teal primary (#007C83), orange alternative (#D97706), purple auxiliary (#72569A), gray secondary (#6B7280). Flat vector-like aesthetic, readable sans-serif typography, direct labels plus line styles, clear contrast and no text collisions. Use only the title, panel letters, required short labels, essential equations/axis units and specified footer. No decorative photos, external logos, legends with invented statistics, or fake citations. Keep all visible text accurate and large. Schematic teaching illustration unless otherwise stated; do not invent empirical observations or fitted results. Preserve the whole image; do not crop. Produce no contact sheet, no multi-figure grid, and no other output images in this request.

Exact title: “Soil water retention”. Exact footer: “nlrFlow | F09 | Conceptual illustration”.

Composition: A: water retention curve θ versus nonnegative suction magnitude, decreasing from θs to θr. B: equation θ=θr+(θs−θr)/[1+(αs)^n]^(1−1/n). C: unit key, 0≤θr<θs≤1, n>1, α inverse suction.

Required short labels (preserve notation and units): Suction magnitude (kPa); Volumetric water fraction; Saturated fraction; Residual fraction.

Scientific constraints: Explicit sign convention. Use s≥0, not signed pressure; zero suction at left; avoid log axis at zero. θ is fraction, not percentage; this is unsaturated retention, not conductivity. The characteristic suction scale 1/α is not a measured air-entry pressure.

Do not render the following editorial metadata on the image.

---

**Editorial metadata (not part of the image prompt)**

- Original visual brief: Water retention and suction scale.
- Primary vignette IDs: v05;v43.
- Source files: vignettes/v05-soils.Rmd, vignettes/v43-parameter-interpretation.Rmd.
- Related public interfaces: `nl_model_info()`, `nl_interpret_parameters()`.
- Caption (external): The van Genuchten retention curve relates volumetric water fraction to a consistently defined suction magnitude.
- Proposed alt text: Three-panel conceptual diagram: water retention curve θ versus nonnegative suction magnitude, decreasing from θs to θr. equation θ=θr+(θs−θr)/[1+(αs)^n]^(1−1/n). unit key, 0≤θr<θs≤1, n>1, α inverse suction.
- Asset stem: `F09_soil_water_retention`; actual extension determined from the native generated file.
- Reject if any specified panel, label, equation, domain, unit, or scientific constraint is violated, or if the figure depicts invented empirical results.
- Status: PROMPT READY; IMAGE NOT GENERATED; SCIENTIFIC AND VISUAL REVIEW PENDING.


---

# F10 | Phosphorus sorption

**Copy the following prompt as a single image request.**

Create exactly ONE separate landscape scientific infographic for the R package nlrFlow, English only, 3:2 preferred. White background, three balanced technical panels A–C, generous 6% safe margins, navy text (#17324D), teal primary (#007C83), orange alternative (#D97706), purple auxiliary (#72569A), gray secondary (#6B7280). Flat vector-like aesthetic, readable sans-serif typography, direct labels plus line styles, clear contrast and no text collisions. Use only the title, panel letters, required short labels, essential equations/axis units and specified footer. No decorative photos, external logos, legends with invented statistics, or fake citations. Keep all visible text accurate and large. Schematic teaching illustration unless otherwise stated; do not invent empirical observations or fitted results. Preserve the whole image; do not crop. Produce no contact sheet, no multi-figure grid, and no other output images in this request.

Exact title: “Phosphorus sorption”. Exact footer: “nlrFlow | F10 | Conceptual illustration”.

Composition: A: Langmuir q=qmax KC/(1+KC), finite saturation. B: Freundlich q=Kf C^(1/n), positive exponent, no finite saturation. C: annotate concentration range as observed domain and extrapolation outside it.

Required short labels (preserve notation and units): Equilibrium concentration (mg/L); Sorbed P (mg/kg); Langmuir; Freundlich.

Scientific constraints: Units and valid concentration range. Use illustrative positive parameters, n>1 for a concave Freundlich example. K has reciprocal concentration units; Kf depends on units and exponent. Do not claim adsorption mechanism proof.

Do not render the following editorial metadata on the image.

---

**Editorial metadata (not part of the image prompt)**

- Original visual brief: Langmuir and Freundlich.
- Primary vignette IDs: v05;v06.
- Source files: vignettes/v05-soils.Rmd, vignettes/v06-soil-fertility.Rmd.
- Related public interfaces: `nl_model_info()`, `nl_fit()`, `nl_interpret_parameters()`.
- Caption (external): Langmuir and Freundlich models can fit similar observed ranges while implying different extrapolation and parameter meanings.
- Proposed alt text: Three-panel conceptual diagram: Langmuir q=qmax KC/(1+KC), finite saturation. Freundlich q=Kf C^(1/n), positive exponent, no finite saturation. annotate concentration range as observed domain and extrapolation outside it.
- Asset stem: `F10_phosphorus_sorption`; actual extension determined from the native generated file.
- Reject if any specified panel, label, equation, domain, unit, or scientific constraint is violated, or if the figure depicts invented empirical results.
- Status: PROMPT READY; IMAGE NOT GENERATED; SCIENTIFIC AND VISUAL REVIEW PENDING.
