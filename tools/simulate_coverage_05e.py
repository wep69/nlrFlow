#!/usr/bin/env python3
"""Independent Python reference, not package execution. Retain every planned attempt."""
import argparse, math, platform, json
from pathlib import Path
import numpy as np
import pandas as pd
import scipy
from scipy.optimize import least_squares, brentq
from scipy.stats import t, f, chi2
S=[('iid30',30,'iid',False,False),('iid100',100,'iid',False,False),('hetero60',60,'hetero',False,False),('weighted60',60,'hetero',True,False),('cluster60',60,'cluster',False,False),('weak30',30,'iid',False,True)]
T=['model','HC0','HC1','HC2','HC3','CR0','CR1']; B=np.array([10.,3.]); SEED=20261207

def mean(x,b): return b[0]*x/(b[1]+x)
def jac(x,b): return np.column_stack((x/(b[1]+x),-b[0]*x/(b[1]+x)**2))
def run(out,R):
    out.mkdir(parents=True,exist_ok=True);rng=np.random.default_rng(SEED);results=[];fits=[];data=[];targets=[];scenarios=[]
    for name,n,kind,weighted,weak in S:
        x=np.tile(np.linspace(.2,20,5),n//5) if kind=='cluster' else np.linspace(.05,.5,n) if weak else np.linspace(.2,20,n)
        g=np.repeat(np.arange(n//5),5) if kind=='cluster' else np.arange(n); G=len(np.unique(g));grid=np.linspace(x.min(),x.max(),9);mu=mean(grid,B)
        sig=lambda a:.25+.07*a if kind=='hetero' else np.full_like(a,.5 if weak else .45,dtype=float)
        w=1/sig(x)**2 if weighted else np.ones(n);sw=np.sqrt(w);df=n-2;types=T if kind=='cluster' else T[:5];prof=kind=='iid' or weighted
        q={d:(t.ppf(.975,d),t.ppf(1-.05/18,d)) for d in {df,G-1}};qs=np.sqrt(2*f.ppf(.95,2,df));cut=chi2.ppf(.95,1)
        plan=[(typ,target) for typ in types for target in ['wald_Km','mean_mid','mean_grid_bonferroni']]+[('model','mean_grid_scheffe')]
        if kind!='cluster':plan+=[('HC3','prediction_mid_oracle')]
        if prof:plan+=[('model','prediction_mid'),('model','profile_Km')]
        scenarios.append(dict(scenario=name,n=n,replicates=R,error=kind,weighted=weighted,clusters=G,x_min=x.min(),x_max=x.max(),true_Vmax=10,true_Km=3,grid_size=9,profile=prof))
        for rep in range(1,R+1):
            y=mean(x,B)+sig(x)*rng.normal(size=n)
            if kind=='cluster':y+=rng.normal(0,.6,G)[g]
            new=mu+sig(grid)*rng.normal(size=9) if kind!='cluster' else np.full(9,np.nan)
            data.extend((name,rep,i+1,xx,yy,ww,gg+1) for i,(xx,yy,ww,gg) in enumerate(zip(x,y,w,g)))
            targets.extend((name,rep,i+1,xx,mm,yy,vv) for i,(xx,mm,yy,vv) in enumerate(zip(grid,mu,new,sig(grid)**2)))
            values={};status='ok';b=[np.nan,np.nan];cond=rss=np.nan
            def put(typ,target,lo,hi,truth):
                lo,hi,truth=np.broadcast_arrays(lo,hi,truth)
                if np.all(np.isfinite([lo,hi,truth])) and np.all(hi>=lo):values[typ,target]=('ok',int(np.all((lo<=truth)&(truth<=hi))),float(np.mean(hi-lo)))
            try:
                opt=least_squares(lambda a:sw*(mean(x,np.exp(a))-y),np.log([8.,2.]),jac=lambda a:sw[:,None]*jac(x,np.exp(a))*np.exp(a),bounds=(np.log([1e-4]*2),np.log([1e5]*2)),max_nfev=250,ftol=1e-11,xtol=1e-11,gtol=1e-11)
                b=np.exp(opt.x);z=sw*(y-mean(x,b));rss=z@z;J=sw[:,None]*jac(x,b);norm=np.linalg.norm(J,axis=0);U,s,Vt=np.linalg.svd(J/norm,full_matrices=False);cond=s[0]/s[-1]
                if not opt.success:status='optimizer_failure'
                elif np.any(opt.active_mask) or np.any(b>=.999*1e5) or np.any(b<=1.001e-4):status='reference_boundary'
                elif s[-1]<=1e-8*s[0] or rss<=0:status='rank_or_scale_failure'
                elif np.max(np.abs(U.T@z))/np.sqrt(rss)>1e-3:status='nonstationary'
                if status=='ok':
                    A=((Vt.T/s)/norm[:,None])@U.T;h=np.sum(U**2,axis=1);m=mean(grid,b);D=jac(grid,b);mid=4
                    for typ in types:
                        d=df
                        if typ=='model':C=A@A.T*rss/df
                        elif typ.startswith('CR'):
                            score=np.array([(A[:,g==gg]*z[g==gg]).sum(axis=1) for gg in np.unique(g)]);C=score.T@score;d=G-1
                            if typ=='CR1':C*=G/(G-1)*(n-1)/df
                        else:
                            if typ in ('HC2','HC3') and np.any(1-h<=1e-8):continue
                            zz=z if typ in ('HC0','HC1') else z/np.sqrt(1-h) if typ=='HC2' else z/(1-h);M=A*zz;C=M@M.T
                            if typ=='HC1':C*=n/df
                        se=np.sqrt(np.maximum(np.einsum('ij,jk,ik->i',D,C,D),0));qt,qb=q[d];pk=qt*np.sqrt(C[1,1]);put(typ,'wald_Km',b[1]-pk,b[1]+pk,3.)
                        put(typ,'mean_mid',m[mid]-qt*se[mid],m[mid]+qt*se[mid],mu[mid]);put(typ,'mean_grid_bonferroni',m-qb*se,m+qb*se,mu)
                        if typ=='model':
                            put(typ,'mean_grid_scheffe',m-qs*se,m+qs*se,mu)
                            if prof:
                                v=rss/df*(sig(grid)[mid]**2 if weighted else 1.);half=qt*np.sqrt(se[mid]**2+v);put(typ,'prediction_mid',m[mid]-half,m[mid]+half,new[mid])
                        if typ=='HC3' and kind!='cluster':
                            half=qt*np.sqrt(se[mid]**2+sig(grid)[mid]**2);put(typ,'prediction_mid_oracle',m[mid]-half,m[mid]+half,new[mid])
                    if prof:
                        def lr(a):
                            v=x/(np.exp(a)+x);amp=np.dot(w*v,y)/np.dot(w*v,v)
                            if amp<=0:return np.nan
                            return n*np.log(np.sum(w*(y-amp*v)**2)/rss)-cut
                        lk=np.log(b[1]);axis=np.unique(np.r_[np.linspace(np.log(1e-4),np.log(1e5),101),lk]);v=np.array([lr(a) for a in axis]);i=np.searchsorted(axis,lk);left=np.flatnonzero(v[:i]>0);right=np.flatnonzero(v[i+1:]>0)+i+1
                        if len(left) and len(right) and v[i]<=0 and np.all(np.isfinite(v)) and np.min(v)>=-cut-1e-4:
                            l=left[-1];r=right[0];put('model','profile_Km',np.exp(brentq(lr,axis[l],axis[l+1])),np.exp(brentq(lr,axis[r-1],axis[r])),3.)
                        else:values['model','profile_Km']=('profile_unbracketed_or_inconsistent',None,None)
            except (ValueError,ArithmeticError,np.linalg.LinAlgError,RuntimeError):status='numeric_failure';values={}
            fits.append((name,rep,status,*b,cond,rss))
            for typ,target in plan:
                st,hit,width=values.get((typ,target),(status if status!='ok' else 'interval_unavailable',None,None));results.append((name,rep,typ,target,st,hit,width))
    def save(rows,cols,file):
        frame=pd.DataFrame(rows,columns=cols);frame.to_csv(out/file,index=False,compression={'method':'gzip','mtime':0} if file.endswith('.gz') else None);return frame
    pd.DataFrame(scenarios).to_csv(out/'05E_scenarios.csv',index=False)
    F=save(fits,['scenario','rep','status','Vmax','Km','condition','rss'],'05E_fit_attempts.csv');D=save(results,['scenario','rep','covariance','target','status','covered','width'],'05E_interval_attempts.csv')
    save(data,['scenario','rep','row','x','y','w','cluster'],'simulation_data.csv.gz');save(targets,['scenario','rep','grid_index','x','truth','future_y','future_variance'],'simulation_targets.csv.gz')
    summary=[]
    for key,sub in D.groupby(['scenario','covariance','target']):
        valid=sub[sub.status=='ok'];N=len(sub);v=len(valid);h=int(valid.covered.sum());p=h/v if v else np.nan;pa=h/N
        summary.append((*key,N,v,N-v,h,p,np.sqrt(p*(1-p)/v) if v else np.nan,pa,np.sqrt(pa*(1-pa)/N),valid.width.mean(),valid.width.median()))
    save(summary,['scenario','covariance','target','attempted','valid','failed','covered','coverage_conditional','mcse_conditional','coverage_all_attempts','mcse_all_attempts','mean_width','median_width'],'05E_coverage_summary.csv')
    (out/'05E_environment.json').write_text(json.dumps(dict(seed=SEED,replicates=R,python=platform.python_version(),numpy=np.__version__,scipy=scipy.__version__,pandas=pd.__version__,runtime='independent Python; R NOT RUN'),indent=2)+'\n')
    print('Fits',len(F),'interval attempts',len(D),'summary cells',len(summary),'fit failures',sum(F.status!='ok'),'interval unavailable',sum(D.status!='ok'))
if __name__=='__main__':
    p=argparse.ArgumentParser();p.add_argument('output',type=Path);p.add_argument('--replicates',type=int,default=300);a=p.parse_args();run(a.output,a.replicates)
