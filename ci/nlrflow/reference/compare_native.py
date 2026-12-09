"""Strict comparison of actual native reference outputs; missing is not passing."""
import argparse,csv,math,sys
from pathlib import Path
P=Path(__file__).resolve().parent;F=P/'fixtures';sys.path.insert(0,str(F));from compare_backends import load,compare

def rows(p):
 with open(p,newline='',encoding='utf-8-sig') as f:return list(csv.DictReader(f))
def keyed(p,keys,values):
 d={}
 for r in rows(p):
  k=tuple(float(r[x]) for x in keys);v=tuple(float(r[x]) for x in values)
  if k in d or not all(map(math.isfinite,k+v)):raise ValueError('duplicate or nonfinite')
  d[k]=v
 return d

def check_extra(ref,actual,keys,expected,observed,tol,scaled=False):
 r=keyed(ref,keys,expected);a=keyed(actual,keys,observed)
 if not r or set(r)!=set(a):raise ValueError('key mismatch or empty')
 e=[max(abs(x-y)/(1+abs(x)) if scaled else abs(x-y) for x,y in zip(v,a[k])) for k,v in r.items()]
 return len(e),sum(x<=tol for x in e),max(e)
def validate(root):
 result=[]
 for domain,filename,fn in [('prediction_jacobian','actual.csv',lambda: compare(load(F/'high_precision_oracles.csv','expected'),load(root/'actual.csv','actual'))),('stable_ode','ode.csv',lambda: check_extra(F/'ode_checks.csv',root/'ode.csv',('a','b','t'),('expected_1','expected_2'),('actual_1','actual_2'),1e-9)),('log_gaussian_tail','tails.csv',lambda:check_extra(F/'tail_checks.csv',root/'tails.csv',('z',),('expected',),('actual',),1e-12,True))]:
  try:
   if not (root/filename).is_file(): raise FileNotFoundError(filename)
   a=fn();n,p,e=(len(a),sum(r['passed'] for r in a),max(r['absolute_error']/(1+abs(r['expected'])) for r in a)) if isinstance(a,list) else a
   result.append(dict(domain=domain,status='PASS' if n==p else 'FAIL',n=n,passed=p,max_error=e,detail=''))
  except (ValueError,KeyError,FileNotFoundError,OverflowError,TypeError) as e:result.append(dict(domain=domain,status='BLOCKED' if isinstance(e,FileNotFoundError) else 'FAIL',n=0,passed=0,max_error='',detail=str(e)))
 return result
if __name__=='__main__':
 p=argparse.ArgumentParser();p.add_argument('root',type=Path);p.add_argument('--output',type=Path,required=True);a=p.parse_args();r=validate(a.root)
 with a.output.open('x',newline='') as f:w=csv.DictWriter(f,fieldnames=list(r[0]));w.writeheader();w.writerows(r)
 print(*r,sep='\n');sys.exit(int(any(x['status']!='PASS' for x in r)))
