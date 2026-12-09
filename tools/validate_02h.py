from pathlib import Path
import csv,hashlib,sys
p=Path(__file__).resolve().parents[1]; d=p/'inst/metadata/research_02H'
def read(n):
 with (d/n).open(encoding='utf-8-sig',newline='') as f:return list(csv.DictReader(f))
checks={"version":"Version: 0.3.2" in (p/'DESCRIPTION').read_text(),"protected hashes":all(hashlib.sha256((p/r['relative_path']).read_bytes()).hexdigest()==r['sha256'] for r in read('02H_protected_manifest.csv')),"74 unique blocks":len({r['block'] for r in read('02H_blocks_74.csv')})==74,"32+6 traceable backlog records":len({r['id'] for r in read('02H_backlog.csv')})==38,"27 protocols":len({r['id'] for r in read('02H_protocols.csv')})==27,"27 benchmarks":len({r['id'] for r in read('02H_benchmarks.csv')})==27,"13 roadmap phases":len(read('02H_roadmap.csv'))==13,"reference crosswalk":{r['canonical_key'] for r in read('02H_reference_provenance.csv')}=={r['key'] for r in read('02H_references.csv')}}
for k,v in checks.items():print('PASS' if v else 'FAIL',k)
print('Runtime: NOT RUN');sys.exit(0 if all(checks.values()) else 1)
