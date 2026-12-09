#!/usr/bin/env python3
"""Static source gates and historical archive integrity; not R execution."""
from pathlib import Path
import csv, hashlib, re, sys, tarfile
p=Path(__file__).resolve().parents[1]
def read(k): return (p/k).read_text(encoding='utf-8')
def sha(b): return hashlib.sha256(b).hexdigest()
r=read('R/backend-registry.R'); f=read('R/fit-specification.R'); c=read('R/core.R'); d=read('R/dynamic.R'); a=read('R/advanced.R'); j=read('R/phase-e-sciml.R'); py=read('R/phase-d-discovery.R'); rt=read('R/phase-d-computation.R'); t=read('tests/testthat/test-backend-registry-03c.R')
ids=re.findall(r'"([^"\n]+)"',r.split('data.frame(engine=c(',1)[1].split('),\n    language=',1)[0]); caps=[]
for m in re.finditer(r'capability=c\((.*?)\),\s*engine=',c,re.S): caps.extend(re.findall(r'"([^"\n]+)"',m.group(1)))
checks={
 'version': 'Version: 0.3.2.9003' in read('DESCRIPTION'),
 '17 unique identities':len(ids)==len(set(ids))==17,
 '49 unique capability rows':len(caps)==len(set(caps))==49,
 'availability delegated':'.nl_capability_evidence(x)' in c,
 'no implicit Julia package probe':'.nl_sciml_capability_cached()' not in c and 'executable_found_packages_not_checked' in r,
 'Python probe not certified': 'x$available[py] <- FALSE' in r,
 'LOO blocked': 'x$available[blocked] <- FALSE' in r and 'PSIS-LOO comparison blocked' in a,
 'scientific validation always unestablished': 'scientific_validation="not_established"' in r and 'x$scientific_validation <- "not_established"' in r,
 'actual loaded version': 'getNamespaceVersion(pkg)' in r,
 'recorded fit runner and refits': '.nl_backend_call(do.call(backend,args),identity)' in f and '.nl_attach_backend(out,identity' in f and 'sp$backend,args,object$engine' in f,
 'selected dynamic dispatch': '.nl_backend_identity("nlmixr2",package=pk,method=est,backend=f)' in d,
 'SAEM and brms unknown convergence': 'No verified SAEM convergence adapter' in a and 'Posterior diagnostics not assessed' in a,
 'ODE trajectory gate': '.nl_ode_output_check(sol,times,names(state))' in d and 'nrow(sol)!=length(times)' in r and 'any(!is.finite(sol))' in r and 'execution="partial"' in d,
 'recorded error and original parent': 'parent=e,backend_record=rec' in r and 'withCallingHandlers(force(expr)' in r and 'stop(err)' in r,
 'Julia transport checked before record': j.index('.nl_bridge_validate_outputs(spec,out)')<j.index('out$backend_record <- .nl_backend_record') and 'exit_status=as.integer(status)' in j,
 'PySR identity and warnings': 'identity$package <- "pysr"' in py and 'warnings=c(run$warnings,fit_run$warnings)' in py,
 'RTMB partial report': 'execution=if(inherits(sdr,"error")) "partial"' in rt and '.nl_require_optim(opt)' in rt,
 'specialized records': 'backend_record=.nl_backend_record' in read('R/phase-d-inference.R') and 'backend_record=.nl_backend_record' in read('R/phase-d-design-dynamics.R'),
 'ten new R tests prepared':t.count('test_that(')==10,
 'contract documentation':(p/'inst/metadata/backend_03C/BACKEND_CONTRACT.md').is_file(),
}
if len(sys.argv)>1:
 with tarfile.open(sys.argv[1]) as z: old={m.name.split('/',1)[1]:z.extractfile(m).read() for m in z.getmembers() if m.isfile()}
 m=list(csv.DictReader(old['inst/metadata/SOURCE_FILE_MANIFEST.csv'].decode().splitlines()))
 checks['03B archive exact manifest']=len(m)==321 and set(old)=={x['relative_path'] for x in m}|{'inst/metadata/SOURCE_FILE_MANIFEST.csv'} and all(sha(old[x['relative_path']])==x['sha256'] and len(old[x['relative_path']])==int(x['bytes']) for x in m)
 protected=[k for k in old if k=='NAMESPACE' or k.startswith(('tests/','inst/extdata/','vignettes/','references/','data-raw/','inst/julia/'))]
 checks['protected source files unchanged']=all((p/k).read_bytes()==old[k] for k in protected)
 print('Protected previous files:',len(protected))
for k,v in checks.items(): print('PASS' if v else 'FAIL',k)
print('R syntax and runtime NOT RUN; Julia/PySR NOT RUN')
sys.exit(0 if all(checks.values()) else 1)
