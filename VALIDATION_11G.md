# nlrFlow 0.12.0 | Phase 11G: interpretation consolidation

Base: verified 0.11.0.9006 (11F) snapshot. Source development consolidation only. Independent Python reference replays are NOT execution of the R functions. Native R, Julia, installation, vignette rendering and R CMD check remain NOT RUN; scientific acceptance pending. All 38 inherited gates remain open.

## Evidence and scope

| Subphase | Independent checks replayed | Native execution |
|---|---:|---|
| 11A | 48 | NOT RUN |
| 11B | 107 | NOT RUN |
| 11C | 78 | NOT RUN |
| 11D | 64 | NOT RUN |
| 11E | 60 | NOT RUN |
| 11F | Reporting only | NOT RUN |
| 11G | Integration source tests prepared | NOT RUN |
| Total | 357 | NOT RUN |

The replay uses isolated scratch copies and checks the identity and count of each reference check against the original. It preserves the original fixtures. The evidence, logs, environment and per-subphase checks are under `inst/metadata/validation_11G/`. Replaying does not certify the estimators, coverage, assumptions or causal interpretation. See the scientific acceptance and backlog ledgers in that directory.

## Typed contrast handoff

`nl_practical_effect()` now accepts a typed `nlr_curve_contrast` object as an additional input. It uses the stored Wald estimates on the analysis scale, not the display ratios. The stored scale is inherited if omitted. A conflicting explicit scale errors. Labels `target`, `quantity`, `x_from` and `x_to` are retained in the result summary. Mixed additive quantities require both margin vectors to have one entry per row. Named margins must align with the numeric contrast identifiers, represented as character row names. For ratios the margins remain log ratios; the routine does not automatically convert or determine margins. Raw data frames and posterior matrices retain their earlier behavior; they do not carry an automatic scale contract. Checks of row counts, sequential Wald IDs and matching estimates are consistency checks, not proof of provenance or detection of every possible alteration (e.g. permuted rows with equal estimates). Preserve the original fit and contrast object. The adjustment family and numerical Wald and posterior computations are unchanged.

The new tests exercise both scales, mismatched scale rejection, mixed units, original estimate agreement, labels, landmark agreement and report/CSV integration. They are prepared, NOT RUN. No new numerical verification count is attributed to the handoff.

## Windows 11: validation workflow

1. Install R and compatible Rtools from CRAN. Install Python 3 with NumPy and SciPy for the independent replay. Install optional Julia/PySR environments separately using `VALIDATION_10G.md`; do not treat the Python references as a substitute. Check R/Rscript and Python on PATH.

```powershell
Get-FileHash .\nlrFlow_0.12.0_11G_source_snapshot.tar.gz -Algorithm SHA256
# Compare with the distributed SHA256SUMS file before extracting.
tar -xzf .\nlrFlow_0.12.0_11G_source_snapshot.tar.gz
cd nlrFlow
python -m pip install numpy scipy
python tools/replay_interpretation_11g.py ..\evidence-11G-python
```

2. Install the declared Imports and test dependencies, and any Suggests required by the selected procedures. Read DESCRIPTION; do not suppress missing packages or failed installations. For source tests, install `pkgload` and `testthat` if necessary. In R at the package source root:

```r
install.packages(c("pkgload", "testthat", "minpack.lm", "magrittr", "digest")) # if missing
# Inspect declared package dependencies before testing.
read.dcf("DESCRIPTION")[, c("Imports", "Suggests")]
```

Then run in PowerShell:

```powershell
Rscript tools/validate_interpretation_11g.R ../evidence-11G-native
```

The script saves test objects, test-summary.csv and session.txt in a new output folder. Inspect failures, errors, warnings and skips, including any script failure before the summary. It does not certify optional backends, coverage or inferential claims. Use `VALIDATION_11A.md` through `VALIDATION_11F.md` for individual validation details.

3. Example of integration in an R session with the source package loaded. These synthetic data and margins are illustrative, not real experimental recommendations.

```r
pkgload::load_all(".")
d <- expand.grid(x=1:12,tr=0:1,rep=1:5)
d$y <- (8+2*d$tr)*d$x/(2+d$x)+.03*sin(seq_len(nrow(d)))
f <- nl_fit(y~(a+c1*tr)*x/(b+x),d,start=list(a=7,c1=1,b=1.5),engine="nls")
r <- data.frame(x=c(2L,5L,8L),tr=0L)
a <- nl_curve_contrast(f,"x",list(treatment=transform(r,tr=1L)),r,"response",scale="ratio")
z <- nl_practical_effect(a,log(.9),log(1.1))
stopifnot(z$scale=="log_ratio", identical(z$summary$estimate,a$wald$estimate))
stopifnot(identical(z$summary$target,a$contrasts$target))
nl_report(z,"../effect-11G.md",context=c(domain="Agronomy",data="Synthetic"))
nl_table(z,render="csv",file="../effect-11G.csv")
```

4. Execute full package validation in new directories, with all appropriate dependencies installed. The pre-existing release script distinguishes core and full profiles; core skips manual and vignette construction and cannot certify them. Full requires all declared Suggests. Review the check logs, examples, tests, optional export formats and vignettes. For SciML and optional backends follow 10G and the respective phase guides as well.

```powershell
Rscript tools/validate_release.R . core ../evidence-11G-core
Rscript tools/validate_release.R . full ../evidence-11G-full
```

5. Preserve logs, environment, SHA-256 checks, warnings, skips, errors and the 38-gate ledger. Report any unmet gate as pending. The native tests and scientific acceptance remain pending until actual evidence is recorded; do not certify version 0.12.0 solely from static checks or reference replay. The forthcoming phase 12 concerns editorial and didactic documentation; it must not erase these acceptance restrictions.
