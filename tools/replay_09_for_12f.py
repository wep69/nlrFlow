#!/usr/bin/env python3
from pathlib import Path
import tempfile, shutil, subprocess, sys, csv
root=Path(__file__).resolve().parents[1]
items=[('09A','reference_validation_09a.py','09A_reference_checks.csv'),('09B','reference_conformal_09b.py','09B_reference_checks.csv'),('09C','reference_combination_09c.py','09C_reference_checks.csv'),('09D','reference_identifiability_09d.py','09D_checks.csv'),('09E','reference_decision_09e.py','09E_checks.csv')]
with tempfile.TemporaryDirectory() as tmp:
 p=Path(tmp); (p/'tools').mkdir()
 for phase,script,csvname in items:
  dest=p/'inst/metadata'/('validation_'+phase); dest.mkdir(parents=True)
  shutil.copyfile(root/'tools'/script,p/'tools'/script)
  subprocess.run([sys.executable,str(p/'tools'/script)],check=True)
  rows=list(csv.DictReader((dest/csvname).open()))
  if not rows or any(r['status']!='PASS' for r in rows):raise SystemExit(1)
  print(phase,len(rows),'PASS')
