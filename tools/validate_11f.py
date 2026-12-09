"""Static contract checks, not an R parser or runtime validation."""
import csv, hashlib, re, sys, tarfile
from pathlib import Path
p=Path(__file__).resolve().parents[1]
read=lambda f:(p/f).read_text()
rows=lambda f:list(csv.DictReader((p/f).open()))
with tarfile.open(sys.argv[1]) as t:
    old={m.name.removeprefix('nlrFlow/'):t.extractfile(m).read() for m in t.getmembers() if m.isfile()}
manifest=list(csv.DictReader(old['inst/metadata/SOURCE_FILE_MANIFEST.csv'].decode().splitlines()))
exports=lambda s:set(re.findall(r'^export\(([^)]+)\)',s,re.M))
classes={'parameter-interpretation-11a.R':'nlr_parameter_interpretation','curve-features-11b.R':'nlr_curve_features','curve-contrast-11c.R':'nlr_curve_contrast','practical-effect-11d.R':'nlr_practical_effect','sciml-interpret-11e.R':'nlr_sciml_interpretation'}
def original_body(f,c):
    current=read('R/'+f); prev=old['R/'+f].decode()
    # Remove only the additional class annotation and documentation sentence.
    current=current.replace("#' @return A list of class `"+c+"`. ","#' @return ",1)
    i=current.rindex('  structure(list(')
    current=current[:i]+current[i:].replace('  structure(list(','  list(',1)
    current=current.replace(', class=c("'+c+'","list"))\n}', '\n}',1)
    return current==prev
s=read('R/interpret-report-11f.R'); r=read('R/reporting-teaching.R')
back=rows('inst/metadata/validation_11F/11F_backlog_update.csv');prior=rows('inst/metadata/validation_11E/11E_backlog_update.csv')
checks={
 'version sync':'Version: 0.11.0.9006\n' in read('DESCRIPTION') and 'version: 0.11.0.9006\n' in read('CITATION.cff'),
 'old manifest verified':set(old)=={x['relative_path'] for x in manifest}|{'inst/metadata/SOURCE_FILE_MANIFEST.csv'} and all(hashlib.sha256(old[x['relative_path']]).hexdigest()==x['sha256'] for x in manifest),
 'all old files preserved':all((p/f).is_file() for f in old),
 'exports unchanged':len(exports(read('NAMESPACE')))==100 and (p/'NAMESPACE').read_bytes()==old['NAMESPACE'],
 '74 blocks unchanged':len(rows('inst/metadata/74_BLOCKS_IMPLEMENTATION.csv'))==74 and (p/'inst/metadata/74_BLOCKS_IMPLEMENTATION.csv').read_bytes()==old['inst/metadata/74_BLOCKS_IMPLEMENTATION.csv'],
 'five class wrappers preserve computation':all(original_body(f,c) for f,c in classes.items()),
 'all other estimator sources unchanged':all((p/f).read_bytes()==old[f] for f in old if f.startswith(('R/','inst/julia/')) and f not in ['R/'+k for k in classes]+['R/reporting-teaching.R']),
 'five explicit class dispatches':all(c+'=list(' in s for c in classes.values()),
 'primary tables explicit':all('primary="'+x+'"' in s for x in ['canonical','audit','contrasts','summary','metrics']),
 'section allowlist and missing-data error':'!section %in% spec$tables' in s and '!is.data.frame(z)' in s,
 'stored table returned unchanged':'z <- object[[section]]' in s and 'z\n}' in s,
 'legacy dispatch retained':'.nl_phase_d_table(object)' in r and '.nl_sciml_report(object,file,title,include_session)' in r,
 'context separate and not verified':'Researcher-supplied context (not verified)' in s and 'anyDuplicated(names(context))' in s,
 'no new scientific claims':'does not certify assumptions, causality, calibration or scientific acceptance' in s,
 'scale and diagnostic metadata':all(x in s for x in ['analysis_scale','optimizer_status','native_diagnostics','family_size','prespecified']),
 'large grids explicitly omitted':'Detailed grids omitted' in s and 'omit=c("curve","refined_curve","refined_at_grid","difference")' in s,
 'missing optional results explicit':'Not available for this result.' in s,
 'source and Rd new formals':all(x in r for x in ['...,section=NULL','include_session=TRUE,context=NULL']) and '\\item{section}' in read('man/nl_table.Rd') and '\\item{context}' in read('man/nl_report.Rd'),
 'five test blocks prepared':read('tests/testthat/test-interpret-report-11f.R').count('test_that(')==5,
 'example ledgers':all(len(rows('inst/metadata/'+n+'.csv'))==93 and all(x['status']=='PASS' for x in rows('inst/metadata/'+n+'.csv')) for n in ['example_coverage','generated_rd_example_coverage']),
 'backlog preserved':len(back)==len(prior)==38 and [{k:v for k,v in x.items() if k!='11F'} for x in back]==prior and all(x['status'].startswith('OPEN') for x in back),
 'two vignette adapters':all('section="refined_curve"' in read(f) for f in ['vignettes/v14-publication-outputs.Rmd','vignettes/v42-getting-started-tutorial.Rmd'])}
for k,v in checks.items(): print('PASS' if v else 'FAIL',k)
print(f'{sum(checks.values())}/{len(checks)} static checks'); assert all(checks.values())
