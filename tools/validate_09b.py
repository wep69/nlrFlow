from pathlib import Path
import csv, re, sys, tarfile, hashlib
p=Path(__file__).resolve().parents[1]; m=p/'inst/metadata/validation_09B'
rows=lambda f:list(csv.DictReader(f.open(encoding='utf-8-sig')))
with tarfile.open(sys.argv[1]) as t: old={x.name.removeprefix('nlrFlow/'):t.extractfile(x).read() for x in t.getmembers() if x.isfile()}
manifest=list(csv.DictReader(old['inst/metadata/SOURCE_FILE_MANIFEST.csv'].decode().splitlines()))
a=(p/'R/conformal-contract.R').read_text(); b=(p/'R/phase-d-inference.R').read_text(); r=(p/'man/nl_conformal_group.Rd').read_text(); tests=(p/'tests/testthat/test-conformal-09b.R').read_text()
g={
'version':'Version: 0.9.0.9002\n' in (p/'DESCRIPTION').read_text(),
'citation':'version: 0.9.0.9002\n' in (p/'CITATION.cff').read_text(),
'namespace unchanged':(p/'NAMESPACE').read_bytes()==old['NAMESPACE'],
'91 exports':len(re.findall(r'^export\(', (p/'NAMESPACE').read_text(),re.M))==91,
'74 blocks':len(rows(p/'inst/metadata/74_BLOCKS_IMPLEMENTATION.csv'))==74,
'prior manifest verified':set(old)=={x['relative_path'] for x in manifest}|{'inst/metadata/SOURCE_FILE_MANIFEST.csv'} and all(hashlib.sha256(old[x['relative_path']]).hexdigest()==x['sha256'] and len(old[x['relative_path']])==int(x['bytes']) for x in manifest),
'all prior paths retained':all((p/k).is_file() for k in old),
'66 independent checks':len(rows(m/'09B_reference_checks.csv'))==66 and all(x['status']=='PASS' for x in rows(m/'09B_reference_checks.csv')),
'8 scenarios and 24 method comparisons':len(rows(m/'09B_coverage.csv'))==24 and len({x['scenario'] for x in rows(m/'09B_coverage.csv')})==8 and all(x['replicates']=='3000' for x in rows(m/'09B_coverage.csv')),
'one reference refit':len(rows(m/'09B_refit.csv'))==1,
'38 backlog items open':len(rows(m/'09B_backlog_update.csv'))==38 and all(x['status'].startswith('OPEN') for x in rows(m/'09B_backlog_update.csv')),
'5 native test blocks':tests.count('test_that(')==5,
'legacy target default':'target = c("joint","random_row")' in b,
'group score selection':'j[sample.int(length(j),1L)]' in a and 'max(row_scores[j])' in a,
'no direct response prediction':'setdiff(names(data),response)' in a,
'no pooled fallback':'if(length(sc)<min_scores) Inf' in b,
'external disjoint cluster check':'any(nd_id %in% ids)' in b,
'coverage aggregation':all(x in a for x in ['equal_cluster_coverage=mean','joint_cluster_coverage=mean','weighted.mean(u$row_coverage,u$n)','finite_fraction']),
'new parameters documented':all('\\item{'+s+'}' in r for s in ['target','calibration_clusters','scale','evaluate']),
'84 examples':len(rows(p/'inst/metadata/generated_rd_example_coverage.csv'))==84 and all(x['status']=='PASS' for x in rows(p/'inst/metadata/generated_rd_example_coverage.csv')),
'no runtime claim':'Native R NOT RUN' in (p/'VALIDATION_09B.md').read_text()}
for k,v in g.items(): print('PASS' if v else 'FAIL',k)
print(f'{sum(g.values())}/{len(g)} static checks; native R NOT RUN');assert all(g.values())
