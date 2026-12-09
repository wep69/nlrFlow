# Editorial status | 12M

- Development version: 0.12.0.9024.
- 48 HTML and 48 PDF static vignette conversions, 528 PDF pages, 139 embedded teaching figures.
- 124 Rd source views; 100 public interfaces and 24 models indexed; 28 existing registry reference records.
- 467 structural and PDF preflight checks passed. No unresolved local link in the offline library at audit time. No text outside page bounds or Unicode replacement character was detected in extracted PDF text. Visual review sampled first pages, additional pages from both integrative tutorials and V20, and four corrected examples; not an exhaustive review of every page.
- Initial PDF failures caused by backslash math delimiters were resolved via Pandoc extension. V03 and V15 formatting and both integrative tables were corrected in static conversion only. No original Rmd/Rd or scientific estimator changed.
- Protected files unchanged: 423. The original 38 historical scientific gates remain open. R/Rscript/Julia unavailable; no native execution. Browser rendering unavailable; structural HTML audit only. Existing bibliographic metadata reproduced, not externally reconfirmed.
- The prior standalone infographic PDF SHA-256 differed: external `c833a3df6fe0ff9476cceba19427c483d608336e10c1ebecde181f3c6de238f7`, canonical `2812682b292d549619a9a286742c7cce0cfe6e36b8721f3030cae1d4f34e615f`. This library uses the canonical packaged version. No cause established.
- Static library kept separate from source package to avoid duplicate rendered outputs.
