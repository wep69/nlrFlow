from pathlib import Path
import csv, re, sys, tarfile, hashlib
p=Path(__file__).resolve().parents[1]; m=p/'inst/metadata/validation_09A'
rows=lambda f:list(csv.DictReader(f.open(encoding='utf-8-sig')))
with tarfile.open(sys.argv[1]) as t: old={x.name.removeprefix('nlrFlow/'):t.extractfile(x).read() for x in t.getmembers() if x.isfile()}
manifest=list(csv.DictReader(old['inst/metadata/SOURCE_FILE_MANIFEST.csv'].decode().splitlines()))
a=(p/'R/validation-target-contract.R').read_text(); b=(p/'R/inference.R').read_text(); r=(p/'man/nl_cv.Rd').read_text(); test=(p/'tests/testthat/test-validation-target-09a.R').read_text()
g={
'version': 'Version: 0.9.0.9001\n' in (p/'DESCRIPTION').read_text(),
'citation': 'version: 0.9.0.9001\n' in (p/'CITATION.cff').read_text(),
'namespace unchanged':(p/'NAMESPACE').read_bytes()==old['NAMESPACE'],
'91 exports':len(re.findall(r'^export\(', (p/'NAMESPACE').read_text(),re.M))==91,
'74 blocks':len(rows(p/'inst/metadata/74_BLOCKS_IMPLEMENTATION.csv'))==74,
'prior manifest complete and verified':set(old)=={x['relative_path'] for x in manifest}|{'inst/metadata/SOURCE_FILE_MANIFEST.csv'} and all(hashlib.sha256(old[x['relative_path']]).hexdigest()==x['sha256'] and len(old[x['relative_path']])==int(x['bytes']) for x in manifest),
'all prior paths retained':all((p/k).is_file() for k in old),
'100 independent checks':len(rows(m/'09A_reference_checks.csv'))==100 and all(x['status']=='PASS' for x in rows(m/'09A_reference_checks.csv')),
'7 metric cases':len(rows(m/'09A_reference_metrics.csv'))==7,
'12 reference folds':len(rows(m/'09A_reference_splits.csv'))==12,
'38 backlog items still open':len(rows(m/'09A_backlog_update.csv'))==38 and all(x['status'].startswith('OPEN') for x in rows(m/'09A_backlog_update.csv')),
'6 test blocks':test.count('test_that(')==6,
'legacy target': 'if(target=="auto") target <- if(is.null(group)) "new_row" else "new_group"' in a,
'group delegation':' .nl_fold_assignment(data,k,seed,group,fold_id)' in a,
'future past and gaps':all(s in a for s in ['r<=last_train','r>last_train&r<first','first-gap-1L','sort(unique(t))']),
'held-out response removed':'setdiff(names(object$data),response)' in b,
'failed fold suppression':'if(complete) .nl_cv_metrics(y[scored]-pred[scored]' in b and 'all(is.finite(pred[scored]))' in b,
'ledger and lineage':all(s in b for s in ['root_row_id=object$provenance$lineage$root_row_id','n_unscored=n-length(scored)','splits=plan$splits','warnings=paste(warnings']),
'new parameters documented':all('\\item{'+s+'}' in r for s in ['target','time','initial','gap','prespecified']),
'84 examples':len(rows(p/'inst/metadata/generated_rd_example_coverage.csv'))==84 and all(x['status']=='PASS' for x in rows(p/'inst/metadata/generated_rd_example_coverage.csv')),
'no runtime claim':'Native R NOT RUN' in (p/'VALIDATION_09A.md').read_text(),
'comparison exploratory scope':'CV_scope=if(is.null(cvv)) NA_character_ else cvv$scope' in b}
for k,v in g.items(): print('PASS' if v else 'FAIL',k)
print(f'{sum(g.values())}/{len(g)} static checks; native R NOT RUN'); assert all(g.values())
