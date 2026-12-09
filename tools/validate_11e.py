"""Static source checks, not native syntax or scientific acceptance."""
import csv,hashlib,re,sys,tarfile
from pathlib import Path
p=Path(__file__).resolve().parents[1]
read=lambda f:(p/f).read_text(); rows=lambda f:list(csv.DictReader((p/f).open())); h=lambda b:hashlib.sha256(b).hexdigest()
with tarfile.open(sys.argv[1]) as t: old={m.name.removeprefix('nlrFlow/'):t.extractfile(m).read() for m in t.getmembers() if m.isfile()}
oldm=list(csv.DictReader(old['inst/metadata/SOURCE_FILE_MANIFEST.csv'].decode().splitlines()))
exports=lambda s:set(re.findall(r'^export\(([^)]+)\)',s,re.M))
src=read('R/sciml-interpret-11e.R'); base='inst/metadata/validation_11E/'; man=read('man/nl_sciml_interpret.Rd')
ref=rows(base+'11E_reference_checks.csv'); prior=rows('inst/metadata/validation_11D/11D_backlog_update.csv'); back=rows(base+'11E_backlog_update.csv')
checks={
 'version sync':'Version: 0.11.0.9005\n' in read('DESCRIPTION') and 'version: 0.11.0.9005\n' in read('CITATION.cff'),
 'old manifest integrity':set(old)=={x['relative_path'] for x in oldm}|{'inst/metadata/SOURCE_FILE_MANIFEST.csv'} and all(h(old[x['relative_path']])==x['sha256'] for x in oldm),
 'old paths preserved':all((p/k).is_file() for k in old),
 'export continuity':exports(read('NAMESPACE'))==exports(old['NAMESPACE'].decode())|{'nl_sciml_interpret'} and len(exports(read('NAMESPACE')))==100,
 'blocks unchanged':(p/'inst/metadata/74_BLOCKS_IMPLEMENTATION.csv').read_bytes()==old['inst/metadata/74_BLOCKS_IMPLEMENTATION.csv'] and len(rows('inst/metadata/74_BLOCKS_IMPLEMENTATION.csv'))==74,
 'prior R and Julia sources unchanged':all((p/f).read_bytes()==old[f] for f in old if f.startswith(('R/','inst/julia/'))),
 'class and dry-run guards':'nlr_sciml_spec' in src and all(x in src for x in ('nlr_ude','nlr_neural_ode','nlr_pinn')),
 'state depth key handling':'anyDuplicated(p[c("time","depth")])' in src and 'anyDuplicated(p$time)' in src,
 'partition membership':'training_n' in src and 'interaction(p$series,p$partition' in src,
 'decomposition identity and closure':'anyDuplicated(d[c("state","time")])' in src and 'close(a$fitted,b$predicted)' in src and 'close(total,aligned$total)' in src,
 'sampled trapezoid and undefined values':'diff(t)*' in src and 'length(t)<2L' in src and 'mag>0' in src,
 'cancellation and neural ratios':'n/mag' in src and '1-tot/mag' in src,
 'mechanism baseline comparison':'RMSE_gain=base-rmse(e)' in src,
 'seed identity guards':'identical(config,cfg)' in src and 'identical(object$data,z$data)' in src and 'identical(p[cols],a[cols])' in src and 's %in% seen' in src,
 'native diagnostics separate':'native_diagnostics=object$diagnostics' in src,
 'reference checks':len(ref)==60 and all(x['status']=='PASS' for x in ref),
 'native tests prepared':read('tests/testthat/test-sciml-interpret-11e.R').count('test_that(')==6,
 'manual arguments and examples':all('\\item{'+n+'}' in man for n in ['object','seed_fits','atol','rtol']) and len(re.findall(r'\bnl_sciml_interpret\s*\(',man.split('\\examples{')[1]))==3,
 'coverage ledgers':all(len(rows('inst/metadata/'+n+'.csv'))==93 and all(r['status']=='PASS' for r in rows('inst/metadata/'+n+'.csv')) for n in ['example_coverage','generated_rd_example_coverage']),
 'backlog continuity':len(back)==len(prior)==38 and all(r['status'].startswith('OPEN') for r in back) and [{k:v for k,v in r.items() if k!='11E'} for r in back]==prior,
 'vignettes updated':all('nl_sciml_interpret(' in read(f) for f in ['vignettes/v36-ude-symbolic-mechanism-discovery.Rmd','vignettes/v37-sciml-diagnostics-and-reproducibility.Rmd'])}
for k,v in checks.items(): print('PASS' if v else 'FAIL',k)
print(f'{sum(checks.values())}/{len(checks)} static checks'); assert all(checks.values())
