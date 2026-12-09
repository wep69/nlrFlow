"""Local RMS curvature for independently accepted fits; no R calls."""
import sys
from pathlib import Path
import numpy as np
import pandas as pd
p=Path(sys.argv[1]);d=pd.read_csv(p/'simulation_data.csv.gz');fits=pd.read_csv(p/'05E_fit_attempts.csv');res=[]
for (scenario,rep),g in d.groupby(['scenario','rep'],sort=False):
    b=fits[(fits.scenario==scenario)&(fits.rep==rep)].iloc[0]
    if b.status!='ok':continue
    x=g.x.to_numpy();w=g.w.to_numpy();a,k=b.Vmax,b.Km;sw=np.sqrt(w);n=len(x)
    J=sw[:,None]*np.column_stack((x/(k+x),-a*x/(k+x)**2));scale=np.linalg.norm(J,axis=0);U,s,Vt=np.linalg.svd(J/scale,full_matrices=False);L=(Vt.T/s)/scale[:,None]
    H=np.zeros((n,2,2));H[:,0,1]=H[:,1,0]=-x/(k+x)**2;H[:,1,1]=2*a*x/(k+x)**3;H*=sw[:,None,None]
    Q=np.einsum('ij,njk,kl->nil',L.T,H,L).reshape(n,4);T=U@(U.T@Q);N=Q-T
    rms=lambda M:np.sqrt(b.rss/(n-2))*np.sqrt(2)*np.sqrt((np.sum((M[:,0]+M[:,3])**2)+2*np.sum(M*M))/8)
    res.append((scenario,rep,b.condition,rms(N),rms(T)))
D=pd.DataFrame(res,columns=['scenario','rep','condition','rms_intrinsic','rms_parameter_effects']);D.to_csv(p/'05E_curvature_attempts.csv',index=False)
S=D.groupby('scenario')[['condition','rms_intrinsic','rms_parameter_effects']].agg(['median','max']);S.columns=['_'.join(c) for c in S.columns];S.to_csv(p/'05E_curvature_summary.csv')
