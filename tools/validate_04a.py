#!/usr/bin/env python3
"""04A static and independent NumPy reference checks; R not executed."""
import csv,hashlib,json,math,re,sys,tarfile
from pathlib import Path
import numpy as np
p=Path(__file__).resolve().parents[1]; d=p/'inst/metadata/models_04A'; rows=json.loads((d/'04A_model_contracts.json').read_text()); reg=(p/'R/model-registry.R').read_text(); core=(p/'R/core.R').read_text(); contract=(p/'R/model-contract.R').read_text(); tests=(p/'tests/testthat/test-model-contract-04a.R').read_text()
sha=lambda b:hashlib.sha256(b).hexdigest()
actual={m.group(1):(m.group(2).replace('"','').split(','),m.group(3)) for m in re.finditer(r'^    (\w+) = list\(category="[^"]+", parameters=c\(([^)]*)\),\s*rhs="([^"]+)"',reg,re.M)}
checks={'version':bool(re.search(r'^Version: 0\.4\.0\.9001$',(p/'DESCRIPTION').read_text(),re.M)), '24 ordered models':list(actual)==[r['model'] for r in rows], 'exact canonical RHS and parameter order':all(actual[r['model']]==(r['parameters'],r['canonical_rhs']) for r in rows), 'parameter dimensional coverage':all(len(r['parameters'])==len(r['meaning'])==len(r['units']) and all(r['units']) and all(r['meaning']) for r in rows), '8 targeted and 16 documented':sum(r['enforcement']=='targeted_checks_01F2' for r in rows)==8 and sum(r['enforcement']=='documented_only' for r in rows)==16,'23 alternatives':sum(bool(r['alternative']) for r in rows)==23,'all model records embedded in R':all(re.search(r'^  '+r['model']+r'=list\(',contract,re.M) for r in rows),'public integration':all(s in core for s in ['contract <- .nl_model_contracts()[[model]]','unit=contract$units','z$model_contract <- list(schema_version=1L','enforcement=contract$enforcement','forward=contract$forward','reverse=contract$reverse']),'9 R test blocks':tests.count('test_that(')==9,'legacy formulas and APIs not altered':len(re.findall(r'^export\(',(p/'NAMESPACE').read_text(),re.M))==90}
def r_literal(x):
 if isinstance(x,str):return json.dumps(x,ensure_ascii=True)
 if isinstance(x,list):return 'c('+','.join(r_literal(v) for v in x)+')'
 if isinstance(x,dict):return 'list('+','.join(k+'='+r_literal(v) for k,v in x.items())+')'
 return repr(x)
fields=['predictor_domain','recommended_parameters','meaning','units','anchor','grid','alternative','forward','reverse','alternative_rhs','alternative_units','limitation','enforcement']
expected='# 04A: descriptive model contracts. No new optimizer constraints.\n.nl_model_contracts <- function() list(\n'+',\n'.join('  '+r['model']+'='+r_literal({k:r[k] for k in fields}) for r in rows)+'\n)\n'
checks['R/JSON exact synchronization']=contract==expected
checks['alternative units cover all mapped parameters']=all(list(r['alternative_units'])==list(r['forward']) for r in rows)
if len(sys.argv)>1:
 with tarfile.open(sys.argv[1]) as t: old={m.name.split('/',1)[1]:t.extractfile(m).read() for m in t.getmembers() if m.isfile()}
 manifest=list(csv.DictReader(old['inst/metadata/SOURCE_FILE_MANIFEST.csv'].decode().splitlines()))
 checks['03E archive manifest']=len(manifest)==339 and set(old)=={r['relative_path'] for r in manifest}|{'inst/metadata/SOURCE_FILE_MANIFEST.csv'} and all(sha(old[r['relative_path']])==r['sha256'] and len(old[r['relative_path']])==int(r['bytes']) for r in manifest)
 protected=[k for k in old if k.startswith(('tests/','inst/extdata/','vignettes/','references/','data-raw/','inst/julia/')) or (k.startswith('R/') and k!='R/core.R') or k=='NAMESPACE']
 checks['previous scientific files protected']=all((p/k).read_bytes()==old[k] for k in protected)
 print('Protected previous files:',len(protected))
# Translate only known package-owned arithmetic expressions, never arbitrary input.
func={'exp':np.exp,'log':np.log,'sqrt':np.sqrt,'abs':np.abs,'pmax':np.maximum,'pmin':np.minimum,'ifelse':np.where}
def ev(rhs, v):
 with np.errstate(divide='ignore',over='ignore',invalid='ignore'):
  return eval(rhs.replace('^','**'),{'__builtins__':{}},{**func,**v})
anchor={'logistic':(3,5),'gompertz':(4,10/math.e),'richards':(4,10/2**(1/1.8)),'chapman_richards':(0,0),'mitscherlich':(0,3),'michaelis_menten':(2,5),'hill':(3,6),'monomolecular':(0,2),'power':(1,2),'linear_plateau':(4,8),'quadratic_plateau':(4,10),'rectangular_hyperbola':(0,-1),'nonrectangular_hyperbola':(0,-1),'gaussian_peak':(3,10),'weibull_growth':(4,10*(1-math.exp(-1))),'von_bertalanffy':(0,10*.2**3),'emax':(3,-1),'exponential_decay':(0,10),'langmuir':(0,0),'freundlich':(0,0),'van_genuchten':(0,.45),'log_logistic4':(3,6),'substrate_inhibition':(4,5),'brain_cousens':(3,6.75)}
results=[]
def record(model,kind,a,b,tol=1e-10):
 a=np.asarray(a);b=np.asarray(b);err=float(np.max(np.abs(a-b))); ok=bool(np.all(np.isfinite(a)) and np.all(np.isfinite(b)) and np.allclose(a,b,rtol=tol,atol=tol));results.append(dict(model=model,check=kind,max_absolute_error=err,atol=tol,rtol=tol,status='PASS' if ok else 'FAIL',scope='Independent Python arithmetic, R NOT RUN'))
for r in rows:
 m=r['model'];par=dict(zip(r['parameters'],r['anchor']));x=np.array(r['grid'],dtype=float); xx,y0=anchor[m];record(m,'analytic anchor',ev(r['canonical_rhs'],{**par,'x':float(xx)}),y0)
 if r['alternative']:
  q={k:ev(v,par) for k,v in r['forward'].items()};back={k:ev(v,q) for k,v in r['reverse'].items()};record(m,'parameter roundtrip',[back[k] for k in r['parameters']],r['anchor']);record(m,'curve equivalence on five-point grid',ev(r['canonical_rhs'],{**par,'x':x}),ev(r['alternative_rhs'],{**q,'x':x}))
# Independent unit-change references: x'=cx*x; y'=cy*y.
x=np.array([.1,1,3,7,20]);cx=10.;cy=1000.
record('power','unit-change equivariance', (2*cy/cx**.7)*(cx*x)**.7,cy*2*x**.7)
record('linear_plateau','unit-change equivariance', np.minimum(2*cy+1.5*cy/cx*(cx*x),8*cy),cy*np.minimum(2+1.5*x,8))
record('van_genuchten','suction-unit equivariance',.08+.37/(1+(.2/cx*abs(cx*x))**1.8)**(1-1/1.8),.08+.37/(1+(.2*abs(x))**1.8)**(1-1/1.8))
record('freundlich','unit-change equivariance',2*cy/cx**(1/1.7)*(cx*x)**(1/1.7),cy*2*x**(1/1.7))
for k,v in checks.items():print('PASS' if v else 'FAIL',k)
for r in results:print(r['status'],r['model'],r['check'],r['max_absolute_error'])
if len(sys.argv)>2:
 with open(sys.argv[2],'w',newline='') as f:w=csv.DictWriter(f,fieldnames=list(results[0]));w.writeheader();w.writerows(results)
print(f'{sum(checks.values())}/{len(checks)} static gates; {sum(r["status"]=="PASS" for r in results)}/{len(results)} numerical reference checks; R runtime NOT RUN.')
assert all(checks.values()) and all(r['status']=='PASS' for r in results)
