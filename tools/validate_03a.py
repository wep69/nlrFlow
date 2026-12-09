#!/usr/bin/env python3
"""Static source and archive checks only; not R execution."""
from pathlib import Path
import csv, hashlib, re, sys, tarfile
root=Path(__file__).resolve().parents[1]
def text(p): return (root/p).read_text(encoding='utf-8')
def sha(b): return hashlib.sha256(b).hexdigest()
d=text('R/design-contract.R'); a=text('R/core.R'); f=text('R/fit.R'); p=text('R/object-contract.R'); s=text('R/fit-specification.R'); m=text('R/methods.R'); t=text('tests/testthat/test-design-contract-03a.R')
checks={
'version': 'Version: 0.3.2.9001' in text('DESCRIPTION'),
'8 explicit design types': all('"'+x+'"' in d for x in ['DIC','DBC','DQL','factorial','split_plot','repeated','multisite','custom']),
'unknown independence default': 'independence <- "unknown"' in d,
'unknown fields refused': '!all(names(design)%in%allowed)' in d,
'composite keys from column codes': 'match(x, unique(x))' in d and 'sep=":"' in d,
'unique row keys': 'anyDuplicated(keys$observational_unit)' in d,
'unit nesting verified': 'assert_nested(keys$experimental_unit,keys$resampling_unit' in d,
'split plot assignment and constancy': 'Split-plot treatment assignment strata must be declared' in d and 'assert_nested(ak,.nl_design_key(data,nm)' in d,
'DQL cell completeness': all(x in d for x in ['table(rr,cc)','table(rr,tt)','table(cc,tt)']),
'DBC and factorial flags': 'Observed DBC' in d and 'Observed factorial' in d,
'audit and fit validate before use': 'contract <- .nl_design_contract(data, design)' in a and 'contract <- .nl_design_contract(data, design)' in f,
'custom and builtin fit attach': f.count('.nl_attach_design(')==2,
'hash and validation': 'design_sha256' in d and '.nl_check_design(object)' in p,
'refit gate': '.nl_require_design_adapter(object)' in s,
'native S3 inference guards': m.count('.nl_require_design_adapter(object)')==7,
'covariance helper guard': '.nl_require_design_adapter(object)' in text('R/uncertainty-contract.R'),
'9 prepared test scenarios': t.count('test_that(')==9,
'guide provided': (root/'inst/metadata/design_03A/DESIGN_CONTRACT.md').is_file(),
}
if len(sys.argv)>1:
 with tarfile.open(sys.argv[1]) as z:
  base={x.name.split('/',1)[1]:z.extractfile(x).read() for x in z.getmembers() if x.isfile()}
 manifest=list(csv.DictReader(base['inst/metadata/SOURCE_FILE_MANIFEST.csv'].decode('utf-8-sig').splitlines()))
 checks['base archive matches historical manifest']=len(manifest)==313 and set(base)=={r['relative_path'] for r in manifest}|{'inst/metadata/SOURCE_FILE_MANIFEST.csv'} and all(sha(base[r['relative_path']])==r['sha256'] and len(base[r['relative_path']])==int(r['bytes']) for r in manifest)
 protected=[k for k in base if k=='NAMESPACE' or k.startswith(('inst/extdata/','vignettes/','references/','data-raw/','tests/'))]
 checks['namespace, data, vignettes, bibliography and original tests preserved']=all((root/k).read_bytes()==base[k] for k in protected)
 print('Protected files:',len(protected))
for k,v in checks.items(): print('PASS' if v else 'FAIL',k)
print('Runtime NOT RUN')
sys.exit(0 if all(checks.values()) else 1)
