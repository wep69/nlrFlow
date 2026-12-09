from pathlib import Path
import csv,sys,numpy as np
from scipy.optimize import least_squares,minimize_scalar
from scipy.special import expit
out=Path(sys.argv[1]);data=[];ref=[]
x=np.linspace(1,60,60);y=50+1.2*np.minimum(x,32.4)+.35*np.sin(x)
def prof(t):
 A=np.column_stack((np.ones(len(x)),np.minimum(x,t)));p=np.linalg.lstsq(A,y,rcond=None)[0];rss=float(np.sum((A@p-y)**2));return rss,p
# Search each interval between knots and both endpoints. Also evaluate stationary plateaus.
knots=np.unique(x);candidates=list(knots)
for lo,hi in zip(knots[:-1],knots[1:]):
 opt=minimize_scalar(lambda t:prof(t)[0],bounds=(lo,hi),method='bounded',options={'xatol':1e-10});candidates.append(opt.x)
t=min(candidates,key=lambda z:prof(z)[0]);rss,p=prof(t)
for i,(a,b) in enumerate(zip(x,y)):data.append(dict(case='plateau',row=i+1,x=a,y=b))
ref.append(dict(case='plateau',p1=p[0],p2=p[1],p3=t,p4='',rss=rss,estimand=t,estimand_name='breakpoint',method='profile QR over knot intervals'))
x=np.geomspace(.05,80,60);y=10+80*expit(-1.7*(np.log(x)-np.log(3)))+.25*np.sin(np.arange(1,61))
def fn(b):return b[0]+(b[1]-b[0])*expit(-b[3]*(np.log(x)-np.log(b[2])))
fit=least_squares(lambda b:fn(b)-y,[10,90,3,1.7],bounds=([-np.inf,-np.inf,1e-10,1e-10],[np.inf,np.inf,np.inf,np.inf]),xtol=1e-14,ftol=1e-14,gtol=1e-14);assert fit.success
for i,(a,b) in enumerate(zip(x,y)):data.append(dict(case='dose_response',row=i+1,x=a,y=b))
ref.append(dict(case='dose_response',p1=fit.x[0],p2=fit.x[1],p3=fit.x[2],p4=fit.x[3],rss=float(fit.fun@fit.fun),estimand=fit.x[2],estimand_name='ED50',method='SciPy bounded least squares'))
for n,rows in [('synthetic_observations.csv',data),('04E_synthetic_reference.csv',ref)]:
 with (out/n).open('w',newline='') as f:w=csv.DictWriter(f,fieldnames=list(rows[0]));w.writeheader();w.writerows(rows)
print(ref)
