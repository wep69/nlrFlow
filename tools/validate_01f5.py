#!/usr/bin/env python3
"""Lexical architecture gates; R execution is not performed."""
from pathlib import Path
import re
root=Path(__file__).resolve().parents[1]
r=root/'R'
def read(n): return (r/n).read_text()
e=read('engines.R'); m=read('methods.R'); o=read('object-contract.R'); f=read('fit.R'); s=read('fit-specification.R'); b=read('bootstrap-diagnostics.R'); u=read('uncertainty-contract.R'); t=read('reporting-teaching.R'); a=read('aaa-helpers.R'); v=read('validation-helpers.R')
checks={
 'scalar version and registry collision guard': 'length(name)!=1L' in e and 'length(version)!=1L' in e and '.nl_builtin_engines() || .nl_has_engine(name)' in e,
 'captured adapter and version': 'metadata$engine_adapter <- eng' in f and 'version=version' in e and 'backend_version=backend_version' in o,
 'custom prediction dispatch and dimensions': 'adapter$predict(object$fit, dat)' in m and 'length(p)!=nrow(dat)' in m and 'any(!is.finite(p))' in m,
 'callback diagnostics and no override native failure': 'd <- ad$validate(object$fit)' in o and '!native$state %in% c("invalid","nonconverged")' in o,
 'legacy custom prediction refused': 'No captured prediction adapter' in m,
 'custom resampling refused': 'Custom-engine resampling requires a dedicated' in s,
 'data identity hash and unique fit identifier': 'data_sha256=digest::digest(object$data,algo="sha256"' in o and 'fit_id=basename(tempfile(' in o,
 'structural validation and provenance check': 'Malformed nlrfit object' in v and '.nl_check_provenance(object)' in v,
 'sample mapping not inferred for subset/custom': '!is.null(object$fit_spec$args$subset)' in read('sample-contract.R') and '!is.null(object$metadata$engine_adapter)' in read('sample-contract.R'),
 'sample mapping checks count and fitted values': 'n!=length(used)' in read('sample-contract.R') and '.nl_equal_numeric(f,pred)' in read('sample-contract.R') and 'ans$used_rows <- used' in read('sample-contract.R'),
 'internal and S3 observation counts use backend': 'stats::nobs(object)' in a and 'stats::nobs(object$fit, ...)' in m,
 'model.frame rejects unknown row alignment': 'Estimation-row alignment is not established' in m and 'formula$data[sample$used_rows,,drop=FALSE]' in m,
 'refit provenance parent and indices': 'out$provenance$parent_fit_id <- object$provenance$fit_id' in s and 'out$provenance$source_rows <- as.integer(rows)' in s,
 'bootstrap parent identity plus existing exact check': 'parent_fit_id=object$provenance$fit_id' in b and 'identical(boot$parent_fit_id,object$provenance$fit_id)' in u and 'identical(boot$object,object)' in u,
 'other analytical parent IDs': all('parent_fit_id' in read(n) for n in ['inference.R','phase-d-inference.R','contrasts-derived.R']) and 'attr(ans,"parent_fit_id")' in b,
 'advanced table explicit native type': 'default_type <- missing(type)' in t and 'Requested table type is not supported' in t and 'type=="native"' in t,
 'no direct native prediction bypass in discovery': 'stats::predict(object$fit,newdata=' not in read('phase-d-discovery.R') and 'stats::predict(z$fit,newdata=' not in read('phase-d-discovery.R'),
 'nine prepared R scenarios': (root/'tests/testthat/test-object-contract-01f5.R').read_text().count('test_that(')==9,
 'version': bool(re.search(r'^Version: (?:0\.3\.0\.90(?:0[5-9]|[1-9][0-9])|0\.3\.[12]|0\.3\.2\.900[1234]|0\.4\.0(?:\.900[1234])?|0\.5\.0(?:\.900[1234])?|0\.6\.0(?:\.900[1234])?|0\.7\.0(?:\.900[12])?)$',(root/'DESCRIPTION').read_text(),re.M)),
}
for k,val in checks.items(): print(('PASS' if val else 'FAIL')+' '+k)
assert all(checks.values())
print(f'PASS: {len(checks)} lexical source gates. R runtime NOT RUN.')
