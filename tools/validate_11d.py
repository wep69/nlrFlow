"""Static audit; no R execution or native syntax certification."""
import csv,hashlib,re,sys,tarfile
from pathlib import Path
p=Path(__file__).resolve().parents[1]; read=lambda f:(p/f).read_text(); rows=lambda f:list(csv.DictReader((p/f).open())); h=lambda b:hashlib.sha256(b).hexdigest()
with tarfile.open(sys.argv[1]) as t: old={m.name.removeprefix('nlrFlow/'):t.extractfile(m).read() for m in t.getmembers() if m.isfile()}
oldm=list(csv.DictReader(old['inst/metadata/SOURCE_FILE_MANIFEST.csv'].decode().splitlines()))
exports=lambda s:set(re.findall(r'^export\(([^)]+)\)',s,re.M)); src=read('R/practical-effect-11d.R'); base='inst/metadata/validation_11D/'
ref=rows(base+'11D_reference_checks.csv'); man=read('man/nl_practical_effect.Rd'); args=['effects','lower_margin','upper_margin','method','alpha','adjust','scale','prespecified']
checks={
'version sync':'Version: 0.11.0.9004\n' in read('DESCRIPTION') and 'version: 0.11.0.9004\n' in read('CITATION.cff'),
'old manifest integrity':set(old)=={x['relative_path'] for x in oldm}|{'inst/metadata/SOURCE_FILE_MANIFEST.csv'} and all(h(old[x['relative_path']])==x['sha256'] for x in oldm),
'old paths preserved':all((p/k).is_file() for k in old),
'export continuity':exports(read('NAMESPACE'))==exports(old['NAMESPACE'].decode())|{'nl_practical_effect'} and len(exports(read('NAMESPACE')))==99,
'blocks unchanged':(p/'inst/metadata/74_BLOCKS_IMPLEMENTATION.csv').read_bytes()==old['inst/metadata/74_BLOCKS_IMPLEMENTATION.csv'] and len(rows('inst/metadata/74_BLOCKS_IMPLEMENTATION.csv'))==74,
'prior R sources unchanged':all((p/f).read_bytes()==old[f] for f in old if f.startswith('R/')),
'input uncertainty checks':'any(!is.finite(s)|s<=0)' in src and 'anyNA(df)||any(df<=0)' in src,
'margin validation':'any(L>=0|U<=0)' in src and 'identical(names(x),ids)' in src,
'TOST intersection union':'equivalence=pmax(pL,pU)' in src,
'complete multiplicity family':'stats::p.adjust(as.vector(p),method=adjust)' in src and '5*n' in src,
'pointwise intervals separate':'tost_lower=ci[,3]' in src and 'adjusted_' in src,
'posterior strict partition':'mean(x>L[i]&x<U[i])' in src and 'mean(x==L[i]|x==U[i])' in src,
'posterior probabilities distinguished':all('prob_'+v in src for v in ['harm','rope','benefit','boundary','noninferior']) and 'No MCMC/ESS' in src,
'prespecification caveat':'prespecified_declared_not_verified' in src and 'exploratory' in src,
'independent checks':len(ref)==64 and all(r['status']=='PASS' for r in ref),
'fixtures and simulation':len(rows(base+'11D_wald_reference.csv'))==7 and len(rows(base+'11D_posterior_reference.csv'))==5 and rows(base+'11D_simulation.csv')[0]['n']=='100000',
'native tests prepared':read('tests/testthat/test-practical-effect-11d.R').count('test_that(')==6,
'new manual arguments and examples':all('\\item{'+n+'}' in man for n in args) and len(re.findall(r'\bnl_practical_effect\s*\(',man.split('\\examples{')[1]))==3,
'coverage ledgers':all(len(rows('inst/metadata/'+n+'.csv'))==92 and all(r['status']=='PASS' for r in rows('inst/metadata/'+n+'.csv')) for n in ['example_coverage','generated_rd_example_coverage']),
'backlog continuity':len(rows(base+'11D_backlog_update.csv'))==38 and all(r['status'].startswith('OPEN') for r in rows(base+'11D_backlog_update.csv')),
'vignettes updated':all('nl_practical_effect(' in read(f) for f in ['vignettes/v08-bootstrap-inference.Rmd','vignettes/v12-bayesian.Rmd'])}
for k,v in checks.items():print('PASS' if v else 'FAIL',k)
print(f'{sum(checks.values())}/{len(checks)} static checks');assert all(checks.values())
