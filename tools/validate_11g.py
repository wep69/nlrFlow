"""Audit source preservation and interpretation contracts. Not an R parser."""
import csv, hashlib, re, sys, tarfile
from pathlib import Path
from infrastructure_exports import all_exports, scientific_exports
p=Path(__file__).resolve().parents[1]
read=lambda f:(p/f).read_text()
def rows(f):
    with (p/f).open() as h:return list(csv.DictReader(h))
with tarfile.open(sys.argv[1]) as t:
    old={m.name.removeprefix('nlrFlow/'):t.extractfile(m).read() for m in t.getmembers() if m.isfile()}
manifest=list(csv.DictReader(old['inst/metadata/SOURCE_FILE_MANIFEST.csv'].decode().splitlines()))
base='inst/metadata/validation_11G/'
back=rows(base+'11G_backlog_update.csv');prior=rows('inst/metadata/validation_11F/11F_backlog_update.csv')
replay=rows(base+'11G_reference_replay.csv')
s=read('R/practical-effect-11d.R'); test=read('tests/testthat/test-interpretation-consolidation-11g.R')
old_s=old['R/practical-effect-11d.R'].decode()
# The actual computational body for the legacy estimator is unchanged, except for attaching labels after it.
core=lambda t:t[t.index('  if(!is.numeric(alpha)'):t.index('  structure(list(summary=out,')].split('  if(!is.null(source_meta))')[0]
checks={
 'input manifest verified':set(old)=={x['relative_path'] for x in manifest}|{'inst/metadata/SOURCE_FILE_MANIFEST.csv'} and all(hashlib.sha256(old[x['relative_path']]).hexdigest()==x['sha256'] for x in manifest),
 'all prior files retained':all((p/f).is_file() for f in old),
 'version synchronized':'Version: 0.12.0\n' in read('DESCRIPTION') and 'version: 0.12.0\n' in read('CITATION.cff') and '0.12.0 (11G)' in read('README.md'),
 '100 unique exports preserved':len(all_exports(p))==len(set(all_exports(p)))==100 and (p/'NAMESPACE').read_bytes()==old['NAMESPACE'],
 '93 scientific exports':len(scientific_exports(p))==93,
 '74 blocks unchanged':len(rows('inst/metadata/74_BLOCKS_IMPLEMENTATION.csv'))==74 and (p/'inst/metadata/74_BLOCKS_IMPLEMENTATION.csv').read_bytes()==old['inst/metadata/74_BLOCKS_IMPLEMENTATION.csv'],
 'all other R and Julia sources unchanged':all((p/f).read_bytes()==old[f] for f in old if f.startswith(('R/','inst/julia/')) and f!='R/practical-effect-11d.R'),
 'legacy estimation body unchanged':core(s)==core(old_s),
 'typed class dispatch and scale guard':'inherits(effects,"nlr_curve_contrast")' in s and 'Requested scale disagrees' in s and 'scale <- source_scale' in s,
 'stored Wald uses analysis scale':'shown <- if(source_scale=="log_ratio") exp(w$estimate)' in s and 'effects <- w' in s,
 'alignment and identities checked':'seq_len(nrow(w))' in s and 'Stored contrast estimates disagree' in s and 'rownames(effects) <- as.character(w$contrast)' in s,
 'mixed quantities require aligned margins':'Mixed additive quantities require per-row' in s,
 'labels and limitations retained':'source_meta <- a[,keys,drop=FALSE]' in s and 'Contrast source:' in s,
 'five integration test blocks prepared':test.count('test_that(')==5,
 'all 100 manual files present':all((p/'man'/f'{f}.Rd').exists() for f in all_exports(p) if f!='%>%'),
 '93 source and Rd example ledgers':all(len(rows('inst/metadata/'+n+'.csv'))==93 and all(x['status']=='PASS' for x in rows('inst/metadata/'+n+'.csv')) for n in ['example_coverage','generated_rd_example_coverage']),
 'original reference checks unchanged':all((p/f).read_bytes()==old[f] for f in old if re.search(r'validation_11[A-E]/.*reference.*\.csv$',f)),
 '357 replays passed':len(replay)==5 and sum(int(x['checks']) for x in replay)==357 and all(x['checks']==x['passed'] and x['exit_code']=='0' for x in replay),
 'replay digests verified':all(hashlib.sha256((p/base/(x['subphase']+'_replay_checks.csv')).read_bytes()).hexdigest()==x['check_csv_sha256'] for x in replay),
 'native status explicitly pending':all(x['native_R']=='NOT RUN' and x['native_Julia']=='NOT RUN' for x in replay),
 '38 open gates unchanged':len(back)==len(prior)==38 and [{k:v for k,v in x.items() if k!='11G'} for x in back]==prior and all(x['status'].startswith('OPEN') for x in back),
 'seven scientific acceptance rows pending':len(rows(base+'11G_scientific_acceptance.csv'))==7 and all(x['scientific_acceptance']=='PENDING' for x in rows(base+'11G_scientific_acceptance.csv')),
 'two vignette integration examples':all('nl_practical_effect(cx,log(.9),log(1.1))' in read(f) for f in ['vignettes/v14-publication-outputs.Rmd','vignettes/v42-getting-started-tutorial.Rmd']),
}
for k,v in checks.items():print('PASS' if v else 'FAIL',k)
print(f'{sum(checks.values())}/{len(checks)} static checks');assert all(checks.values())
