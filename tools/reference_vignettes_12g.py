#!/usr/bin/env python3
"""Independent teaching references, not native nlrFlow or Julia execution."""
import csv,sys,itertools
from pathlib import Path
import numpy as np
from scipy.integrate import solve_ivp,quad
from scipy.optimize import linprog
out=Path(sys.argv[1]) if len(sys.argv)>1 else Path(__file__).resolve().parents[1]/'inst/metadata/editorial_12G'
out.mkdir(parents=True,exist_ok=True); checks=[]; vals=[]
def ck(v,name,a,b,tol=1e-8):
    a,b=float(a),float(b); checks.append((v,name,a,b,tol,'PASS' if np.isclose(a,b,rtol=tol,atol=tol) else 'FAIL'))
def val(v,name,x): vals.append((v,name,float(x)))
# v20: exact compartment reference compared with independent numerical integration.
t=np.array([0,1,5,10,20]); N=100*np.exp(-.2*t); P=100-N
s=solve_ivp(lambda t,z:[-.2*z[0],.2*z[0]],(0,20),[100,0],t_eval=t,rtol=1e-11,atol=1e-12)
for i,ti in enumerate(t):
    ck('v20',f'N day {ti}',s.y[0,i],N[i]);ck('v20',f'P day {ti}',s.y[1,i],P[i]);ck('v20',f'invariant day {ti}',sum(s.y[:,i]),100)
ck('v20','Euler day 5',100*.8**5,32.768); h=np.array([1,.5,.25,.125]); err=abs(100*(1-.2*h)**(5/h)-N[2]);ck('v20','Euler refinement monotonic',np.all(np.diff(err)<0),1)
for ti in t:
    ck('v20',f'rate derivative {ti}',(100*np.exp(-(.2+1e-6)*ti)-100*np.exp(-(.2-1e-6)*ti))/2e-6,-ti*100*np.exp(-.2*ti),1e-6)
val('v20','half-life',np.log(2)/.2)
# v31: forcing scenarios and scaled state errors.
step=lambda B,a,r,dt:B*np.exp(-r*dt)+a/r*(-np.expm1(-r*dt))
B10=step(10,4,.1,10); val('v31','B at forecast origin',B10)
for a in [1,4]:
    tt=[0,5,10]; z=solve_ivp(lambda t,B:a-.1*B,(0,10),[B10],t_eval=tt,rtol=1e-11,atol=1e-12)
    for i,ti in enumerate(tt): ck('v31',f'forcing {a} at {ti}',z.y[0,i],step(B10,a,.1,ti))
ck('v31','equal scaled squared errors',(10/100)**2,(.02/.2)**2)
# v32: mechanistic rates and ablation vs integral.
k=2.8*10*.8-.01*100; ck('v32','known rate',k,21.4);ck('v32','total rate',k-4,17.4);ck('v32','equivalent R',(k-4+1)/8,2.3)
t=np.array([0,2,5,10]); a=4; r=.1; c=-2
m=solve_ivp(lambda t,B:a-r*B,(0,10),[10],t_eval=t,rtol=1e-11,atol=1e-12); hy=solve_ivp(lambda t,B:a-r*B+c,(0,10),[10],t_eval=t,rtol=1e-11,atol=1e-12)
for i,ti in enumerate(t): ck('v32',f'path difference {ti}',hy.y[0,i]-m.y[0,i],c/r*(-np.expm1(-r*ti)))
# v33: constitutive inverses and discrete balance.
th=np.array([.10,.18,.26,.34,.42]); se=(th-.06)/.4;n=1.55;m=1-1/n;alpha=.035;Ks=8
h=-(se**(-1/m)-1)**(1/n)/alpha; K=Ks*np.sqrt(se)*(1-(1-se**(1/m))**m)**2
for i,x in enumerate(th): ck('v33',f'retention roundtrip {x}',.06+.4*(1+(alpha*abs(h[i]))**n)**(-m),x);val('v33',f'conductivity {x}',K[i])
ck('v33','head monotonic',np.all(np.diff(h)>0),1);ck('v33','conductivity monotonic',np.all(np.diff(K)>0),1);ck('v33','conductivity bound',np.all((K>0)&(K<Ks)),1)
dz=np.array([10,15,25]); q=np.array([1.2,.7,.4,.2]); sink=np.array([.3,0,0]); ck('v33','flux telescopes',dz@((q[:-1]-q[1:]-sink)/dz),q[0]-q[-1]-sum(sink));ck('v33','storage start',dz@np.array([.2,.25,.3]),13.25);ck('v33','storage after constant net flux',13.25+2*(q[0]-q[-1]-sum(sink)),14.65)
# v34: relaxation, integration, units.
for y0,tar,tau in [(2,18,.5),(.1,.4,1)]:
    tt=[0,.25,.5,1,2]; sol=solve_ivp(lambda t,y:(tar-y)/tau,(0,2),[y0],t_eval=tt,rtol=1e-11,atol=1e-12)
    for i,ti in enumerate(tt): ck('v34',f'relax {y0} {ti}',sol.y[0,i],tar+(y0-tar)*np.exp(-ti/tau))
aint=18-8*(-np.expm1(-2)); ck('v34','integrated assimilation',quad(lambda t:18-16*np.exp(-2*t),0,1)[0],aint);val('v34','carbon mol m-2',aint*3600/1e6)
ck('v34','scaled residual equality',(2/20)**2,(.04/.4)**2)
# v35: unit conversion and cancellation.
ck('v35','initial areal stock',20*1300*.2/1000,5.2); ck('v35','final areal stock',16*1300*.2/1000,4.16);ck('v35','combined change',4.16-5.2+.8,-.24)
t=np.array([0,1,4]); trap=lambda y:np.sum(np.diff(t)*(y[:-1]+y[1:])/2);k=np.full(3,2.);nn=np.full(3,-1.)
a,b=trap(abs(k)),trap(abs(nn));ck('v35','signed known',trap(k),8);ck('v35','signed neural',trap(nn),-4);ck('v35','signed total',trap(k+nn),4);ck('v35','fraction',b/(a+b),1/3);ck('v35','cancellation',1-trap(abs(k+nn))/(a+b),2/3)
# v36: confounding and dynamic reintegration.
t=np.arange(11); w=.5+.02*t; proxy=.08*t; ck('v36','training equivalence',max(abs(4*(w-.5)-proxy)),0); w2=np.resize([.45,.7],11);ck('v36','independent separation positive',np.sqrt(np.mean((4*(w2-.5)-proxy)**2))>0,1)
for ti in [0,5,20]: ck('v36',f'reintegration {ti}',quad(lambda s:.1*np.exp(-.05*(ti-s)),0,ti)[0],.1/.05*(-np.expm1(-.05*ti)))
# v37: metrics, matching.
e=np.array([1,-1,1,-1,4,-4]);ck('v37','train RMSE',np.sqrt(np.mean(e[:4]**2)),1);ck('v37','test RMSE',np.sqrt(np.mean(e[4:]**2)),4);ck('v37','pooled RMSE',np.sqrt(np.mean(e**2)),np.sqrt(6));ck('v37','bias',np.mean(e),0)
ck('v37','matched RMS',np.sqrt(np.mean((np.array([10,11,13,14])-[10,11.2,12.8,14])**2)),np.sqrt(.02));ck('v37','correction RMS',np.sqrt(np.mean((np.array([.2,.4,.6,.8])-[.8,.6,.4,.2])**2)),np.sqrt(.2))
# v38: matrix determinant lemma checked directly, irregular curvature.
Q=np.eye(2); A=np.array([[2,0],[1.9,0],[0,1]])
for M in [Q,Q+np.outer(A[0],A[0])]:
    for i,s in enumerate(A): ck('v38',f'determinant lemma {M[0,0]} {i}',np.linalg.slogdet(M+np.outer(s,s))[1]-np.linalg.slogdet(M)[1],np.log1p(s@np.linalg.solve(M,s)))
ck('v38','first gain',np.log1p(A[0]@A[0]),np.log(5));ck('v38','second independent gain',np.log1p(A[2]@np.linalg.solve(Q+np.outer(A[0],A[0]),A[2])),np.log(2));t=np.array([0,1,4]);y=t*t;ck('v38','irregular curvature',np.diff(np.diff(y)/np.diff(t))[0]/2,2);ck('v38','unscaled difference',np.diff(y,n=2)[0],14)
# v39: duration and independent optimization by all vertices and LP.
knots=np.array([-2,1,4,10]);u=np.array([.4,.8,.6,.9]);ends=np.minimum(np.r_[knots[1:],10],10);d=np.maximum(0,ends-np.maximum(knots,0));ck('v39','exposure',u@d,6.4);ck('v39','duration sum',sum(d),10);ck('v39','terminal duration',d[-1],0)
gain=np.exp(-.2*(10-ends))*(-np.expm1(-.2*d))/.2; cost=.4*d-gain; best=np.where(cost<0,.9,.4);lp=linprog(cost,bounds=[(.4,.9)]*4,method='highs');ck('v39','linear optimum LP',lp.fun,cost@best);ck('v39','linear optimum vertices',min(cost@x for x in itertools.product([.4,.9],repeat=4)),cost@best)
ck('v39','penalty 1 tie',-100+5,-103+8);ck('v39','penalty 2 first',-100+2*5,-90);ck('v39','penalty 2 second',-103+2*8,-87)
# v40: scientific decision references.
ck('v40','relative RMSE gain',1-5/8,.375);ck('v40','correction spread',.7-.2,.5);scores=((np.array([50,60,70])-[51,70,72])/[2,8,2])**2
for i,b in enumerate([.25,1.5625,1]): ck('v40',f'standardized separation {i+1}',scores[i],b)
ck('v40','largest separation day',[10,20,30][np.argmax(scores)],20)
for filename,header,rows in [('reference_checks.csv',['vignette','check','actual','expected','tolerance','status'],checks),('reference_values.csv',['vignette','quantity','value'],vals)]:
    with (out/filename).open('w',newline='') as f:w=csv.writer(f);w.writerow(header);w.writerows(rows)
print(f'{sum(r[-1]=="PASS" for r in checks)}/{len(checks)} independent checks; {len(vals)} reference values. Native R/Julia NOT RUN.')
if any(r[-1]!='PASS' for r in checks):
    print([r for r in checks if r[-1]!='PASS']);sys.exit(1)
