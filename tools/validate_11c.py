"""Static audit only; no R execution."""
import csv,hashlib,re,sys,tarfile
from pathlib import Path
p=Path(__file__).resolve().parents[1]; read=lambda f:(p/f).read_text(); rows=lambda f:list(csv.DictReader((p/f).open())); h=lambda b:hashlib.sha256(b).hexdigest()
with tarfile.open(sys.argv[1]) as t: old={m.name.removeprefix('nlrFlow/'):t.extractfile(m).read() for m in t.getmembers() if m.isfile()}
oldm=list(csv.DictReader(old['inst/metadata/SOURCE_FILE_MANIFEST.csv'].decode().splitlines()))
exports=lambda s:set(re.findall(r'^export\(([^)]+)\)',s,re.M)); src=read('R/curve-contrast-11c.R'); base='inst/metadata/validation_11C/'
refs=rows(base+'11C_reference_checks.csv'); fixtures=rows(base+'11C_reference_results.csv'); man=read('man/nl_curve_contrast.Rd'); args=['object','predictor','targets','reference','quantities','scale','level','covariance','cluster','adjust','joint','design_confirmed']
checks={
'version':'Version: 0.11.0.9003\n' in read('DESCRIPTION') and 'version: 0.11.0.9003\n' in read('CITATION.cff'),
'old manifest integrity':set(old)=={x['relative_path'] for x in oldm}|{'inst/metadata/SOURCE_FILE_MANIFEST.csv'} and all(h(old[x['relative_path']])==x['sha256'] for x in oldm),
'old paths preserved':all((p/k).is_file() for k in old),
'export continuity':exports(read('NAMESPACE'))==exports(old['NAMESPACE'].decode())|{'nl_curve_contrast'} and len(exports(read('NAMESPACE')))==98,
'blocks unchanged':(p/'inst/metadata/74_BLOCKS_IMPLEMENTATION.csv').read_bytes()==old['inst/metadata/74_BLOCKS_IMPLEMENTATION.csv'] and len(rows('inst/metadata/74_BLOCKS_IMPLEMENTATION.csv'))==74,
'existing R sources unchanged':all((p/f).read_bytes()==old[f] for f in old if f.startswith('R/')),
'within stratum estimation support':'s$used_rows' in src and 'keep <- keep &' in src and 'min(x)<min(z)' in src,
'identical grid and fixed covariates':'identical(a[[predictor]],x)' in src and 'all(a==a[1L])' in src,
'full covariance and single family':'.nl_covariance_report(object,covariance,cluster' in src and '.nl_wald_contrast(est,J,cv,level,null=0' in src,
'primitive chain rule':'sweep(a$J,1L,a$estimate,"/")-sweep(r$J,1L,r$estimate,"/")' in src,
'positive ratio checks and backtransform':'any(v<=0)' in src and 'exp(out[[nm]])' in src,
'pointwise and simultaneous separate':all(v in src for v in ['"lower"','"upper"','"bonferroni_lower"','"bonferroni_upper"']),
'independent reference checks':len(refs)==78 and all(r['status']=='PASS' for r in refs),
'fixture coverage':len(fixtures)==78 and len({r['scenario'] for r in fixtures})==3 and len({r['scale'] for r in fixtures})==2,
'native tests prepared':read('tests/testthat/test-curve-contrast-11c.R').count('test_that(')==5,
'new examples':len(re.findall(r'\bnl_curve_contrast\s*\(',man.split('\\examples{')[1]))==3 and len(re.findall(r'\bnl_curve_contrast\s*\(',src.split("#' @examples")[1].split("#' @export")[0]))==3,
'coverage ledgers':all(len(rows('inst/metadata/'+n+'.csv'))==91 and all(r['status']=='PASS' for r in rows('inst/metadata/'+n+'.csv')) for n in ['example_coverage','generated_rd_example_coverage']),
'manual arguments':all('\\item{'+n+'}' in man for n in args),
'backlog continuity':len(rows(base+'11C_backlog_update.csv'))==38 and all(r['status'].startswith('OPEN') for r in rows(base+'11C_backlog_update.csv')),
'vignette updates':all('nl_curve_contrast(' in read(f) for f in ['vignettes/v04-agronomy-general.Rmd','vignettes/v10-gnls-factors.Rmd'])}
for k,v in checks.items():print('PASS' if v else 'FAIL',k)
print(f'{sum(checks.values())}/{len(checks)} static checks');assert all(checks.values())
