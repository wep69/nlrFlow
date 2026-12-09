#!/usr/bin/env python3
"""Static source gates and previous archive integrity; does not execute R/Julia."""
from pathlib import Path
import csv,hashlib,sys,tarfile,re
p=Path(__file__).resolve().parents[1]
def read(f):return (p/f).read_text(encoding='utf-8')
def sha(b):return hashlib.sha256(b).hexdigest()
c=read('R/cache.R');e=read('R/environment-contract.R');r=read('R/phase-e-sciml.R');j=read('inst/julia/nlrflow_sciml_runner.jl');s=read('inst/julia/setup_sciml.jl');py=read('R/phase-d-discovery.R');t=read('tests/testthat/test-environment-cache-03d.R')
checks={
'version': 'Version: 0.3.2.9004' in read('DESCRIPTION'),
'cache typed serialization': 'serialize(list(context=.nl_cache_context(),inputs=args),NULL,version=3)' in c,
'cache effective settings required': 'c("data","parameters","settings","backend","method","seed")' in c,
'cache context versions': all(k in c for k in ['getNamespaceVersion("nlrFlow")','getRversion()','RNGkind()','R.version$platform']),
'cache portable guard': 'isS4(x)' in c and '.nl_cache_portable(v)' in c,
'key traversal guard': '^[a-f0-9]{64}$' in c,
'cache payload digest before decode': c.index('digest::digest(e$payload') < c.index('unserialize(e$payload)'),
'cache key and context verified': 'identical(e$key,key)' in c and 'identical(e$context,.nl_cache_context())' in c,
'cooperating lock and atomic publication': '.write-lock' in c and 'file.rename(tmp,f)' in c and 'tmpdir=dirname(f)' in c,
'cache clear restricted': '^(v2-)?[a-f0-9]{64}' in c,
'no automatic cache reuse': not any(re.search(r'\.nl_cache_(get|set|key)\(',read(str(f.relative_to(p)))) for f in (p/'R').glob('*.R') if f.name!='cache.R'),
'Julia lock pair required': 'Project.toml and Manifest.toml are required' in e,
'unsupported alternative names rejected': 'Manifest-v' in e and 'JuliaManifest' in e,
'Julia setup first resolution vs existing instantiate': 'Pkg.add(packages)' in s and 'Pkg.instantiate()' in s and 'Existing environment files changed' in s,
'Julia version check and isolation': 'julia_version' in j and 'empty!(LOAD_PATH)' in j and '--startup-file=no' in r,
'Julia pre/post environment and runner checks': 'identical(environment,.nl_julia_environment(spec$julia_project))' in r and 'identical(runner_hash,.nl_bridge_hash(spec$runner))' in r,
'Julia environment evidence copied and checked': '.nl_julia_archive_environment(environment,spec$output_dir)' in r and 'identical(environment,evidence_environment)' in r and 'file.copy(' in e,
'Julia control identity before deserialize': j.index('Source project, preferences or runner mismatch')<j.index('b=deserialize(modelpath)'),
'Julia subprocess timeout and retained lock': 'timeout=timeout' in r and 'release_lock <- !identical(as.integer(status),124L)' in r,
'Julia setup lock and execute lock': r.count('.nl_julia_lock(')==2,
'no stale session capability memoization': '.nl_sciml_cap_cache' not in read('R/validation-helpers.R'),
'Python interpreter provenance and unknown Julia': '.nl_python_environment(pycfg)' in py and 'sys$executable' in e and 'importlib.metadata' in e and 'julia_environment_status="not_verified"' in e,
'10 R regression blocks': t.count('test_that(')==10,
'contract documentation':(p/'inst/metadata/environment_03D/ENVIRONMENT_CONTRACT.md').is_file(),
}
if len(sys.argv)>1:
 with tarfile.open(sys.argv[1]) as z:old={m.name.split('/',1)[1]:z.extractfile(m).read() for m in z.getmembers() if m.isfile()}
 rows=list(csv.DictReader(old['inst/metadata/SOURCE_FILE_MANIFEST.csv'].decode().splitlines()))
 checks['03C archive exact manifest']=len(rows)==326 and set(old)=={x['relative_path'] for x in rows}|{'inst/metadata/SOURCE_FILE_MANIFEST.csv'} and all(sha(old[x['relative_path']])==x['sha256'] and len(old[x['relative_path']])==int(x['bytes']) for x in rows)
 protected=[k for k in old if k=='NAMESPACE' or k.startswith(('tests/','inst/extdata/','vignettes/','references/','data-raw/'))]
 checks['protected files unchanged']=all((p/k).read_bytes()==old[k] for k in protected)
 print('Protected previous files:',len(protected))
for k,v in checks.items(): print('PASS' if v else 'FAIL',k)
print('R syntax, R tests, Julia setup/runner, PySR and concurrency NOT RUN')
sys.exit(0 if all(checks.values()) else 1)
