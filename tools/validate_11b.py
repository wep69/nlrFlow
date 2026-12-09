"""Static source continuity and 11B evidence audit, without R execution."""
import csv, hashlib, re, sys, tarfile
from pathlib import Path
p=Path(__file__).resolve().parents[1]; read=lambda f:(p/f).read_text(); rows=lambda f:list(csv.DictReader((p/f).open())); h=lambda b:hashlib.sha256(b).hexdigest()
with tarfile.open(sys.argv[1]) as t: old={m.name.removeprefix('nlrFlow/'):t.extractfile(m).read() for m in t.getmembers() if m.isfile()}
oldm=list(csv.DictReader(old['inst/metadata/SOURCE_FILE_MANIFEST.csv'].decode().splitlines()))
exports=lambda s:set(re.findall(r'^export\(([^)]+)\)',s,re.M)); src=read('R/curve-features-11b.R'); base='inst/metadata/validation_11B/'
refs=rows(base+'11B_reference_checks.csv'); fixtures=rows(base+'11B_grid_fixture.csv'); metrics=rows(base+'11B_smooth_metrics.csv')
checks={
'version': 'Version: 0.11.0.9002\n' in read('DESCRIPTION') and 'version: 0.11.0.9002\n' in read('CITATION.cff'),
'old manifest integrity':set(old)=={x['relative_path'] for x in oldm}|{'inst/metadata/SOURCE_FILE_MANIFEST.csv'} and all(h(old[x['relative_path']])==x['sha256'] for x in oldm),
'old paths preserved':all((p/k).is_file() for k in old),
'export continuity':exports(read('NAMESPACE'))==exports(old['NAMESPACE'].decode())|{'nl_curve_features'} and len(exports(read('NAMESPACE')))==97,
'blocks':len(rows('inst/metadata/74_BLOCKS_IMPLEMENTATION.csv'))==74,
'registered equations and existing derived API unchanged':all((p/f).read_bytes()==old[f] for f in ['R/model-registry.R','R/model-contract.R','R/model-admissibility.R','R/contrasts-derived.R','R/derived-geometry.R','R/derived-estimands.R','R/parameter-interpretation-11a.R']),
'point and grid checks':'nl_interpret_parameters(model,parameters' in src and 'any(diff(grid)<=0)' in src,
'endpoint and transition masks':'endpoint_not_estimated' in src and 'transition_stencil_excluded' in src,
'positive-response RGR':'ok <- y>0 & is.finite(d1)' in src,
'original coordinate alignment':'match(x,xr)' in src and 'mid <- head(x,-1L)+diff(x)/2' in src,
'exact growth and integration reuse':'.nl_exact_growth(model,p,ev,lo,hi)' in src and '.nl_extended_estimands(model,p,x,"AUC_integral",list())' in src,
'independent reference checks':len(refs)==107 and all(r['status']=='PASS' for r in refs),
'fixture coverage':len(fixtures)==120 and len({r['model'] for r in fixtures})==24,
'analytic scenarios':len(metrics)==4 and all(float(r['AGR_error_refined'])<float(r['AGR_error_coarse']) and float(r['acceleration_error_refined'])<float(r['acceleration_error_coarse']) for r in metrics),
'native tests prepared':read('tests/testthat/test-curve-features-11b.R').count('test_that(')==5,
'example coverage':all(len(rows('inst/metadata/'+n+'.csv'))==90 and all(r['status']=='PASS' for r in rows('inst/metadata/'+n+'.csv')) for n in ['example_coverage','generated_rd_example_coverage']),
'manual arguments':all('\\item{'+n+'}' in read('man/nl_curve_features.Rd') for n in ['model','parameters','grid','threshold','x_unit','y_unit']),
'backlog continuity':len(rows(base+'11B_backlog_update.csv'))==38 and all(r['status'].startswith('OPEN') for r in rows(base+'11B_backlog_update.csv')),
'vignette updates':all('nl_curve_features(' in read(f) for f in ['vignettes/v03-okra-case-study.Rmd','vignettes/v07-plant-physiology.Rmd'])}
for k,v in checks.items():print('PASS' if v else 'FAIL',k)
print(f'{sum(checks.values())}/{len(checks)} static checks');assert all(checks.values())
