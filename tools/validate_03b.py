#!/usr/bin/env python3
"""Lexical and source snapshot gates; no R parse or runtime implied."""
from pathlib import Path
import csv, hashlib, re, sys, tarfile
root=Path(__file__).resolve().parents[1]
def read(p): return (root/p).read_text(encoding='utf-8')
def sha(b): return hashlib.sha256(b).hexdigest()
s=read('R/sample-contract.R'); o=read('R/object-contract.R'); f=read('R/fit-specification.R'); m=read('R/methods.R'); d=read('R/bootstrap-diagnostics.R'); a=read('R/advanced.R'); v=read('R/validation-contract.R'); gp=read('R/phase-d-design-dynamics.R'); t=read('tests/testthat/test-sample-contract-03b.R')
checks={
'version': 'Version: 0.3.2.9002' in read('DESCRIPTION'),
'native model capture': 'args$model <- TRUE' in f and 'mf <- fit$model' in s,
'no count-only mapping': 'for(nm in vars)' in s and '.nl_equal_numeric(f,pred)' in s and '.nl_equal_numeric(r,sqrt(w[used])*(y-f))' in s,
'omit metadata and exact names': 'inherits(omitted,c("omit","exclude"))' in s and 'rownames(d)[as.integer(omitted)]' in s,
'subset unknown': 'backend subset not supported' in s,
'weights verified against backend': '.nl_equal_numeric(bw,w[used])' in s,
'distinct residual types': 'weighted_residual=as.numeric(r)' in s and 'residual=as.numeric(y-f)' in s,
'lineage hash and unique instances': 'lineage_sha256' in o and 'anyDuplicated(p$lineage$instance_id)' in o,
'refit root and parent instances': 'root_row_id[rows]' in f and 'instance_id[rows]' in f,
'refit verifies all unmodified columns': 'object$data[[nm]][rows]' in f and 'Refit data disagree' in f,
'only simulation bootstrap edits response': 'response_changed=type %in% c("residual","parametric","wild")' in d,
'formula scalar provenance': '.nl_formula_bindings(object)' in o and 'Untracked external formula variables' in f,
'old and omitted fits cannot enter refit': 'sample$schema_version,2L' in f and 'sample$status,"full_input_nls"' in f,
'frame maps used rows': 'mapped_omission_nls' in m and 'formula$data[sample$used_rows,,drop=FALSE]' in m,
'diagnostic alignment': 'r<-s$rows$residual' in d and 's$rows$response' in read('R/reporting-teaching.R'),
'GP alignment and guard': 'object$data[s$used_rows,predictors,drop=FALSE]' in gp and 'training_row_map=s$rows' in gp,
'comparability root IDs': 'lineage$root_row_id,b$provenance$lineage$root_row_id' in v,
'Bayesian fail closed': 'PSIS-LOO comparison blocked' in a and 'nrow(z$data)' not in a[a.index('nl_bayes_compare <-'):],
'design gate retained': '.nl_require_design_adapter(object)' in f,
'prepared R tests': t.count('test_that(')==10,
'contract documentation': (root/'inst/metadata/sample_03B/SAMPLE_CONTRACT.md').is_file(),
}
if len(sys.argv)>1:
 with tarfile.open(sys.argv[1]) as z:
  base={x.name.split('/',1)[1]:z.extractfile(x).read() for x in z.getmembers() if x.isfile()}
 manifest=list(csv.DictReader(base['inst/metadata/SOURCE_FILE_MANIFEST.csv'].decode('utf-8-sig').splitlines()))
 checks['base manifest matches archive']=len(manifest)==317 and set(base)=={r['relative_path'] for r in manifest}|{'inst/metadata/SOURCE_FILE_MANIFEST.csv'} and all(sha(base[r['relative_path']])==r['sha256'] and len(base[r['relative_path']])==int(r['bytes']) for r in manifest)
 protected=[k for k in base if k=='NAMESPACE' or k.startswith(('inst/extdata/','vignettes/','references/','data-raw/','tests/')) and k!='tests/testthat/test-object-contract-01f5.R']
 checks['namespace data vignettes references and all other previous tests preserved']=all((root/k).read_bytes()==base[k] for k in protected)
 print('Protected files:',len(protected))
for k,v in checks.items(): print('PASS' if v else 'FAIL',k)
print('R runtime NOT RUN')
sys.exit(0 if all(checks.values()) else 1)
