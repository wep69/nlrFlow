#!/usr/bin/env python3
"""Static regression gates, not an R parser or runtime test."""
from pathlib import Path
import re
root = Path(__file__).resolve().parents[1]
R = root/'R'
s = (R/'fit-specification.R').read_text()
checks = {
 'unique refit definition': sum(len(re.findall(r'(?m)^\.nl_refit\s*<-\s*function',p.read_text())) for p in R.glob('*.R'))==1,
 'recorded args and row metadata': all(x in s for x in ('args=args','row_names=rownames(data)','n_input=nrow(data)')),
 'case weight indexing': 'args$weights <- w[rows]' in s,
 'explicit convergence evidence': 'fit$convInfo$isConv' in s and 'No verified convergence adapter' in s,
 'no silent engine replacement': 'sp$backend,args,object$engine' in s,
 'explicit row indices at all current callers': all('rows=' in line for p in R.glob('*.R') if p.name!='fit-specification.R' for line in p.read_text().splitlines() if '.nl_refit(' in line),
 'bootstrap reasons': 'failure_reason= failure_reason'.replace('= ','=') in (R/'bootstrap-diagnostics.R').read_text(),
 'test scenarios present': (root/'tests/testthat/test-fit-specification-01f1.R').read_text().count('test_that(')==6,
 'version': bool(re.search(r'^Version: (?:0\.3\.0\.90(?:0[1-9]|[1-9][0-9])|0\.3\.[12]|0\.3\.2\.900[1234]|0\.4\.0(?:\.900[1234])?|0\.5\.0(?:\.900[1234])?|0\.6\.0(?:\.900[1234])?|0\.7\.0(?:\.900[12])?)$', (root/'DESCRIPTION').read_text(), re.M)),
}
for k,v in checks.items(): print(('PASS' if v else 'FAIL')+' '+k)
assert all(checks.values()), 'Static regression checks failed'
