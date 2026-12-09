#!/usr/bin/env python3
"""Verify exact source inventory and frozen acceptance matrices; no R execution."""
from pathlib import Path
import csv, hashlib, re, sys
from collections import Counter
p=Path(__file__).resolve().parents[1]
m=p/'inst/metadata/SOURCE_FILE_MANIFEST.csv'
def read(f):
    with f.open(encoding='utf-8-sig', newline='') as stream: return list(csv.DictReader(stream))
rows=read(m); expected={r['relative_path']:r for r in rows}
actual={str(f.relative_to(p)).replace('\\','/'):f for f in p.rglob('*') if f.is_file() and f!=m}
checks={'unique paths':len(expected)==len(rows),'exact file set':set(expected)==set(actual),'all bytes and hashes':all(k in actual and actual[k].stat().st_size==int(r['bytes']) and hashlib.sha256(actual[k].read_bytes()).hexdigest()==r['sha256'] for k,r in expected.items()),'version':bool(re.search(r'^Version: (?:0\.3\.[12]|0\.3\.2\.900[1234]|0\.4\.0(?:\.900[1234])?|0\.5\.0(?:\.900[1234])?|0\.6\.0(?:\.900[1234])?|0\.7\.0(?:\.900[12])?)$',(p/'DESCRIPTION').read_text(),re.M)),'74 pending blocks':len(read(p/'inst/metadata/01G_block_acceptance.csv'))==74 and all(r['release_gate']=='PENDING' for r in read(p/'inst/metadata/01G_block_acceptance.csv')),'48 findings':Counter(r['static_disposition'] for r in read(p/'inst/metadata/01G_findings.csv'))=={'addressed':16,'partial':25,'open':7},'267 planned examples':len(read(p/'inst/metadata/01F8_example_plan_267.csv'))==267}
for k,v in checks.items():print('PASS' if v else 'FAIL',k)
print('Runtime/scientific acceptance: NOT RUN / PENDING')
sys.exit(0 if all(checks.values()) else 1)
