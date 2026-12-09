# F25 | Predictive validation

**Copy the following prompt as a single image request.**

Create exactly ONE separate landscape scientific infographic for the R package nlrFlow, English only, 3:2 preferred. White background, three balanced technical panels A–C, generous 6% safe margins, navy text (#17324D), teal primary (#007C83), orange alternative (#D97706), purple auxiliary (#72569A), gray secondary (#6B7280). Flat vector-like aesthetic, readable sans-serif typography, direct labels plus line styles, clear contrast and no text collisions. Use only the title, panel letters, required short labels, essential equations/axis units and specified footer. No decorative photos, external logos, legends with invented statistics, or fake citations. Keep all visible text accurate and large. Schematic teaching illustration unless otherwise stated; do not invent empirical observations or fitted results. Preserve the whole image; do not crop. Produce no contact sheet, no multi-figure grid, and no other output images in this request.

Exact title: “Predictive validation”. Exact footer: “nlrFlow | F25 | Conceptual illustration”.

Composition: A: random rows for independent row target. B: hold out whole groups for new-group target. C: forward temporal split with earlier training and later testing, preprocessing within training.

Required short labels (preserve notation and units): New row; New group; Future; Training; Test; No leakage.

Scientific constraints: No leakage across splits. Keep time ordering and group membership intact. No train/test leakage or data reuse for tuning without nesting.

Do not render the following editorial metadata on the image.

---

**Editorial metadata (not part of the image prompt)**

- Original visual brief: Row, group and forward temporal split.
- Primary vignette IDs: v16;v22.
- Source files: vignettes/v16-simulation-validation.Rmd, vignettes/v22-conformal-measurement-error.Rmd.
- Related public interfaces: `nl_cv()`, `nl_simulate()`.
- Caption (external): Validation partitions must match the intended prediction target, including new observations, new groups or future times.
- Proposed alt text: Three-panel conceptual diagram: random rows for independent row target. hold out whole groups for new-group target. forward temporal split with earlier training and later testing, preprocessing within training.
- Asset stem: `F25_predictive_validation`; actual extension determined from the native generated file.
- Reject if any specified panel, label, equation, domain, unit, or scientific constraint is violated, or if the figure depicts invented empirical results.
- Status: PROMPT READY; IMAGE NOT GENERATED; SCIENTIFIC AND VISUAL REVIEW PENDING.
