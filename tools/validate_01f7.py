#!/usr/bin/env python3
"""Lexical gates and independent reference checks; does not execute R, Julia or PySR."""
from pathlib import Path
import hashlib, tempfile, json, csv, math
root=Path(__file__).resolve().parents[1]
r=(root/'R/phase-e-sciml.R').read_text(); c=(root/'R/backend-contract.R').read_text(); j=(root/'inst/julia/nlrflow_sciml_runner.jl').read_text(); py=(root/'R/phase-d-discovery.R').read_text()
checks={
 'isolated directory reservation': 'tempfile(pattern=' in r and 'Cannot reserve fresh' in r,
 'manifest required on zero exit': 'Julia did not produce a completion manifest' in r,
 'manifest identity and inputs verified': all(x in c for x in ['manifest$run_id','manifest$config_sha256','manifest$input_sha256','manifest$runner_sha256']),
 'output hashes required': '.nl_bridge_hash(p),files[[nm]]' in c,
 'explicit required outputs per mode': all(x+'=' in c for x in ['neural_ode','ude','pinn','symbolic','control']),
 'finite output schema and observed alignment': 'Nonfinite or nonnumeric' in c and 'SciML observed values mismatch' in c,
 'atomic completion manifest': 'mv(tmp,joinpath(outdir,"manifest.json"))' in j,
 'environment recorded': 'Pkg.dependencies()' in j and 'environment_manifest_sha256' in j,
 'solver status and trajectory checked': 'SciMLBase.successful_retcode(sol)' in j and 'Incomplete trajectory' in j,
 'optimizer return codes recorded': 'optimizer_status.csv' in j and 'optimizer_status=read_if' in r,
 'dimensionless loss and separate state errors': 'state_scale' in j and '"RMSE:"*st' in j,
 'physical hydraulic parameters unchanged': 'n=abs(n)' not in j and 'm=1-1/n' in j,
 'no silent inverse parameter fallback': 'reporting starting physical parameters' not in j and 'Inverse PINN estimation is disabled' in r and 'Inverse PINN estimation is disabled' in j,
 'duplicate Richards cells refused': 'Duplicate depth-time cell' in j and 'unique complete depth-time grid' in r,
 'generic RHS execution blocked': 'Generic UDE execution requires' in j and 'Generic UDE execution requires' in r and 'Meta.parse' not in j,
 'source model and Julia environment checked before deserialization': 'Source model hash mismatch' in j and 'Source Julia environment mismatch' in j,
 'control boundaries and step discontinuities checked': 'Control bounds violated' in j and 'tstops=filter' in j,
 'PySR explicit environment and finite input': 'required=TRUE' in py and 'PySR inputs must be finite' in py,
 'PySR portable candidate table': 'portable_equations=portable' in py and 'pysr_version' in py and 'PySR did not return a usable equation table' in c,
 'scalar JSON vector handling': 'x isa Number ? Float64[x]' in j and 'x isa Number ? Int[x]' in j,
 'seven R tests prepared': (root/'tests/testthat/test-bridge-contract-01f7.R').read_text().count('test_that(')==7,
}
for k,v in checks.items(): print(('PASS' if v else 'FAIL')+' '+k)
assert all(checks.values())
# Independent arithmetic and byte-integrity checks, not bridge execution.
rows=[]
def check(name, value, expected):
    ok=math.isclose(value,expected,rel_tol=1e-12,abs_tol=1e-12) if isinstance(value,(int,float)) else value==expected
    rows.append((name,value,expected,'PASS' if ok else 'FAIL')); assert ok,name
check('physical m at n=1.55',1-1/1.55,0.3548387096774194)
check('old transformed n at physical n=1.55',abs(1.55)+1.0001,2.5501)
check('new n remains physical',1.55,1.55)
check('scaled squared error across two states',((1/10)**2+(100/1000)**2)/2,.01)
check('control integrated over durations',sum(x*t for x,t in zip([2,4,9],[3,2,0])),14)
check('scalar JSON number as vector reference',len([json.loads('3')]),1)
with tempfile.TemporaryDirectory() as td:
    f=Path(td)/'output'; f.write_bytes(b'abc'); h=hashlib.sha256(f.read_bytes()).hexdigest()
    check('SHA256 known bytes',h,'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad')
    f.write_bytes(b'abd'); check('tampered bytes detected',hashlib.sha256(f.read_bytes()).hexdigest()!=h,True)
for row in rows: print(*row,sep=' | ')
if __import__('sys').argv[1:]:
    with open(__import__('sys').argv[1],'w',newline='') as f:
        w=csv.writer(f);w.writerow(['reference','observed','expected','status']);w.writerows(rows)
print(f'PASS: {len(checks)} lexical gates and {len(rows)} independent references. R/Julia/PySR NOT RUN.')
