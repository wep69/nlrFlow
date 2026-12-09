# nlrFlow 0.11.0.9001 | 11A | Parameter interpretation

Base: 0.11.0 (10G). Source development snapshot; native R, Julia and R CMD check NOT RUN. No historical acceptance gate closed.

## Scope

New `nl_interpret_parameters()` takes explicit canonical scalar point parameters, applies the existing scientific admissibility contract, labels units without converting them, evaluates the package-owned alternative parameterization (when defined), and reports characteristic predictor locations and marginal support flags. All 24 registered equations are unchanged. The alternative of the nonrectangular hyperbola remains absent. For van Genuchten, supply a volumetric fraction and one suction convention. Infinite or undefined landmarks and alternatives are retained with status flags. The result is not a fit, a confidence interval, an identifiability test or proof of a biological mechanism. No fit adapter for group-specific or posterior parameters is included.

References: Tjørve and Tjørve (2010), https://pubmed.ncbi.nlm.nih.gov/20831877/; light-response equation, https://pmc.ncbi.nlm.nih.gov/articles/PMC7308256/. The registered equations are the authoritative source for the implemented parameterizations.

## Independent reference evidence

From the extracted source root, run `python tools/reference_11a.py` with NumPy and SciPy installed. The executed reference has 48 checks and 38 landmarks across 24 models. It evaluates the registered equations from the preserved 04B metadata and checks landmark responses, numerical derivatives at extrema/inflections and numerical half-gross roots. These are independent Python calculations, not the R implementation. Results are in `inst/metadata/validation_11A/`.

## Windows 11 native validation (pending)

1. Install R (>= 4.2) and matching Rtools, if needed. In PowerShell verify the archive with `Get-FileHash -Algorithm SHA256 nlrFlow_0.11.0.9001_11A_source_snapshot.tar.gz` and compare against the delivered SHA256SUMS file. Extract using `tar -xzf nlrFlow_0.11.0.9001_11A_source_snapshot.tar.gz`.
2. In R, install required dependencies and testthat/pkgload, then execute from the directory containing the extracted nlrFlow folder:

```r
install.packages(c("digest", "magrittr", "testthat", "pkgload"))
pkgload::load_all("nlrFlow")
testthat::test_file("nlrFlow/tests/testthat/test-parameter-interpretation-11a.R")
```

If the source-loaded `system.file()` cannot locate metadata, install the source first and rerun the test using the installed package:

```r
install.packages("nlrFlow", repos=NULL, type="source")
library(nlrFlow)
testthat::test_file("nlrFlow/tests/testthat/test-parameter-interpretation-11a.R")
```

3. Exercise the three manual examples, confirm model-specific units and the support flags, check the 38 characteristic predictor locations against the CSV, and compare equivalent curves before applying interpretation to experimental results. For the native full suite use `testthat::test_local("nlrFlow")` with required optional dependencies. Retain test logs, warnings, sessionInfo() and versions. Run the cumulative validation procedures of `VALIDATION_10G.md` for SciML gates.
4. From a configured R command shell, run `R CMD build nlrFlow` followed by `R CMD check --as-cran nlrFlow_0.11.0.9001.tar.gz`; install vignette and optional dependencies as required. Do not treat the source snapshot as a successful R build. Record any missing dependency, failures or skips. Validate vignette rendering and the full suite before release.

Next: 11B, derivatives, growth rates and curve characteristics. Inference and uncertainty propagation for the interpreted quantities are not implemented in 11A.
