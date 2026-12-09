"""Compare native backend values against frozen high-precision prediction/Jacobian oracles.
Input CSV must contain dataset,point,observation,quantity,parameter,actual.
point 0/1 = official starts; point 2 = certified beta. Observation/parameter are 1-based, parameter=0 for prediction.
"""
import argparse,csv,math,sys
from pathlib import Path
KEY=('dataset','point','observation','quantity','parameter')
def load(path,field):
    result={}
    with open(path,newline='',encoding='utf-8-sig') as f:
        for row in csv.DictReader(f):
            k=tuple(row[c] for c in KEY)
            if k in result:raise ValueError(f'duplicate {k}')
            v=float(row[field]);
            if not math.isfinite(v):raise ValueError(f'nonfinite {k}')
            result[k]=v
    return result

def compare(ref,actual,atol=1e-10,rtol=1e-8):
    if not math.isfinite(atol) or not math.isfinite(rtol) or atol<0 or rtol<0:raise ValueError('invalid tolerance')
    if set(ref)!=set(actual):raise ValueError(f'key mismatch: missing={len(set(ref)-set(actual))}, extra={len(set(actual)-set(ref))}')
    if not ref:raise ValueError('empty reference')
    return [dict(zip(KEY,k),expected=v,actual=actual[k],absolute_error=abs(actual[k]-v),threshold=atol+rtol*abs(v),passed=abs(actual[k]-v)<=atol+rtol*abs(v)) for k,v in ref.items()]

def main():
    p=argparse.ArgumentParser();p.add_argument('actual');p.add_argument('--reference',default=str(Path(__file__).with_name('high_precision_oracles.csv')));p.add_argument('--output',default='backend_comparison.csv');a=p.parse_args()
    rows=compare(load(a.reference,'expected'),load(a.actual,'actual'))
    with open(a.output,'w',newline='',encoding='utf-8') as f:
        w=csv.DictWriter(f,fieldnames=list(rows[0]));w.writeheader();w.writerows(rows)
    n=sum(r['passed'] for r in rows);print(f'{n}/{len(rows)} passed');return int(n!=len(rows))
if __name__=='__main__':sys.exit(main())
