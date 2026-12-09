#!/usr/bin/env python3
"""Independent checks for 12D-R2 worked examples; does not execute the R chunks."""
from pathlib import Path
import csv, math, sys
import numpy as np
from scipy.integrate import quad
from scipy.optimize import brentq, minimize_scalar
from scipy.special import expit, logit
root=Path(__file__).resolve().parents[1]
out=Path(sys.argv[1]) if len(sys.argv)>1 else root/'inst/metadata/editorial_12D_R2'
out.mkdir(parents=True,exist_ok=True)
checks=[]; values=[]
def ck(topic,name,ok): checks.append(dict(vignette=topic,check=name,status='PASS' if ok else 'FAIL'))
def val(topic,name,v,unit='dimensionless',origin='hypothetical point reference'):
    values.append(dict(vignette=topic,quantity=name,value=float(v),unit=unit,origin=origin))
def near(a,b,tol=1e-9):return np.allclose(a,b,rtol=tol,atol=tol)
def rows(n):
    with (root/'inst/extdata'/n).open() as f:return list(csv.DictReader(f))
# V01
V,K=10.,4.
cond=[]
for name,x in [('narrow',np.linspace(.05,.5,8)),('broad',np.array([.1,.5,1,2,4,8,16,32]))]:
    J=np.column_stack([V*x/(K+x),-K*V*x/(K+x)**2]); s=np.linalg.svd(J,compute_uv=False)
    cond.append(s[0]/s[1]);val('V01',name+' scaled Jacobian condition',cond[-1]);ck('V01',name+' full rank',np.linalg.matrix_rank(J)==2)
    eps=1e-5; f=lambda u,v:u*x/(v+x)
    fd=np.column_stack([(f(V*np.exp(eps),K)-f(V*np.exp(-eps),K))/(2*eps),(f(V,K*np.exp(eps))-f(V,K*np.exp(-eps)))/(2*eps)])
    ck('V01',name+' scaled Jacobian agrees with log-coordinate differences',near(J,fd,1e-7))
ck('V01','narrow worse conditioned',cond[0]>cond[1]);g=np.array([.5,-.625]);S=np.array([[.36,.18],[.18,.25]])
v=g@S@g; vd=np.sum(g*g*np.diag(S));ck('V01','positive definite covariance',min(np.linalg.eigvalsh(S))>0);ck('V01','covariance identity',near(v,.09+.25*.625**2-2*.5*.625*.18));ck('V01','full variance positive and smaller than diagonal-only',0<v<vd)
val('V01','mean SE',np.sqrt(v),'response units');val('V01','diagonal-only mean SE',np.sqrt(vd),'response units');val('V01','future observation SE',np.sqrt(v+.16),'response units')
# V02
x=np.array([.5,1,2,4,8,16]); y=12*x/(3+x)+np.array([.1,-.1,.05,-.05,.08,-.08])
def profile(k):
    z=x/(k+x); v=z@y/(z@z); return v,np.sum((y-v*z)**2)
kg=np.exp(np.linspace(np.log(.2),np.log(30),121)); j=np.argmin([profile(k)[1] for k in kg]); kopt=kg[j]
ck('V02','grid minimum in expected region',2<kopt<4); opt=minimize_scalar(lambda k:profile(k)[1],bounds=(.2,30),method='bounded');ck('V02','continuous reference converged',opt.success);ck('V02','continuous objective <= grid objective',opt.fun<=profile(kopt)[1]+1e-10)
ck('V02','grid optimum matches linear normal equation',abs((x/(kopt+x))@(y-profile(kopt)[0]*x/(kopt+x)))<1e-10)
val('V02','profile grid K',kopt,'dose units');val('V02','profile grid V',profile(kopt)[0],'response units');val('V02','continuous K reference',opt.x,'dose units');val('V02','grid SSE',profile(kopt)[1],'squared response units')
t=np.arange(0,57,4);ck('V02','day/week invariance',near(20*expit((t-28)/7),20*expit(t/7-4)))
# V03
m=rows('okra_growth_means.csv'); t=np.array([float(r['day_after_flowering']) for r in m]); y=np.array([float(r['fruit_length']) for r in m]); idx=np.argsort(t);t=t[idx];y=y[idx]; rates=np.diff(y)/np.diff(t);i=int(np.argmax(rates))
ck('V03','strictly increasing times',np.all(np.diff(t)>0));ck('V03','increments telescope',near(np.sum(rates*np.diff(t)),y[-1]-y[0]));val('V03','max observed interval slope',rates[i],'recorded length/day','frozen okra means');val('V03','max slope interval start',t[i],'day','frozen okra means');val('V03','max slope interval end',t[i+1],'day','frozen okra means')
p=np.array([.1,.5,.9]);A,m,s,k=18,6,2,.25;L=m+s*logit(p);G=m-np.log(-np.log(p))/k
ck('V03','logistic landmark inversion',near(expit((L-m)/s),p));ck('V03','Gompertz landmark inversion',near(np.exp(-np.exp(-k*(G-m))),p));ck('V03','Gompertz inflection fraction',near(np.exp(-np.exp(0)),1/math.e));
for f,ts in [('logistic',L),('gompertz',G)]:
    for pi,ti in zip(p,ts):val('V03',f+' fraction '+str(pi),ti,'day')
val('V03','logistic maximum rate',A/(4*s),'response/day');val('V03','Gompertz maximum rate',A*k/math.e,'response/day')
# V04
a=rows('agronomy_growth.csv'); by={c:[float(r['day']) for r in a if r['cultivar']==c] for c in sorted(set(r['cultivar'] for r in a))}; lo=max(map(min,by.values()));hi=min(map(max,by.values()));ck('V04','common support nonempty',lo<hi);val('V04','common support lower',lo,'day','frozen simulated data');val('V04','common support upper',hi,'day','frozen simulated data')
f=lambda t:20*expit((t-50)/8);h=lambda t:22*expit((t-55)/8);D=lambda t:h(t)-f(t);rt=brentq(D,40,100);ck('V04','crossing residual',abs(D(rt))<1e-9); ar=quad(D,30,90)[0];ck('V04','area linearity',near(ar,quad(h,30,90)[0]-quad(f,30,90)[0]));val('V04','crossing',rt,'day');val('V04','AUC difference',ar,'Mg day/ha')
e=np.r_[np.repeat(3.,2),np.repeat(1.,8)]; rr=np.sqrt(np.mean(e**2)); rg=np.sqrt(np.mean([np.mean(e[:2]**2),np.mean(e[2:]**2)]));ck('V04','unit RMSE > row RMSE',rg>rr);val('V04','row RMSE',rr,'response units');val('V04','unit RMSE',rg,'response units')
# V05
F=lambda t:8*np.sqrt(t)+.4*t;rate=lambda t:4/np.sqrt(t)+.4
ck('V05','integrated rate equals accumulated change',near(quad(rate,1,64)[0],F(64)-F(1)));ck('V05','worked infiltration t=4',near(F(4),17.6) and near(rate(4),2.4));val('V05','amount at 4 minutes',F(4),'mm');val('V05','rate at 4 minutes',rate(4),'mm/min')
th=lambda h:.07+(.45-.07)/(1+(.03*np.abs(h))**1.6)**(1-1/1.6);w=th(np.array([33,1500]));store=300*(w[0]-w[1]);ck('V05','retention contents inside bounds',np.all((w>.07)&(w<.45)));ck('V05','storage difference positive',store>0);val('V05','water content at 33 kPa',w[0],'cm3/cm3');val('V05','water content at 1500 kPa',w[1],'cm3/cm3');val('V05','storage difference',store,'mm')
C=np.array([.5,1,5,10]);lang=lambda C,K:120*K*C/(1+K*C);fr=lambda C,a:a*C**.6
ck('V05','Langmuir unit invariance',near(lang(C,.4),lang(1000*C,.4/1000)));ck('V05','Freundlich unit invariance',near(fr(C,15),fr(1000*C,15/1000**.6)));ck('V05','Langmuir half saturation',near(lang(1/.4,.4),60));val('V05','Langmuir half saturation',1/.4,'mg/L')
# V06
A,B,k,limit,P=8,5,.025,160,300;Y=lambda d:A-B*np.exp(-k*d);grid=np.arange(1601)/10
for c in [0,5,15,37.5,50]:
    d=limit if c==0 else np.clip(np.log(P*B*k/c)/k,0,limit);dg=grid[np.argmax(P*Y(grid)-c*grid)];ck('V06',f'economic grid vs analytic cost={c}',abs(d-dg)<=.100001)
    val('V06',f'analytic dose cost={c}',d,'kg/ha');val('V06',f'grid dose cost={c}',dg,'kg/ha')
    marginal=P*B*k*np.exp(-k*d)-c;ck('V06',f'boundary or stationarity cost={c}',(d==0 and marginal<=1e-9) or (d==limit and marginal>=-1e-9) or (0<d<limit and abs(marginal)<1e-9))
dinc=-np.log(.1)/k;dfull=-np.log((A-.9*A)/B)/k;ck('V06','increment sufficiency',near(Y(dinc),A-B+.9*B));ck('V06','full asymptote fraction',near(Y(dfull),.9*A));val('V06','increment sufficiency dose',dinc,'kg/ha');val('V06','full asymptote fraction dose',dfull,'kg/ha')
d=np.array([0,40,80]);y=np.array([[3,3],[6,4],[7,3.2]]);margin=300*y-10*d[:,None];ex=margin@np.array([.75,.25]);worst=margin.min(axis=1);ck('V06','expected optimum',d[np.argmax(ex)]==40);ck('V06','worst outcome optimum',d[np.argmax(worst)]==0)
for di,ei,wi in zip(d,ex,worst):val('V06',f'expected margin dose={di}',ei,'currency/ha');val('V06',f'worst margin dose={di}',wi,'currency/ha')
# V07
A,a,R=20,.05,2;net=lambda I:A*a*I/(A+a*I)-R;comp=R*A/(a*(A-R));gross=A/a;half=A*(A+R)/(a*(A-R));
ck('V07','compensation',near(net(comp),0));ck('V07','gross half saturation',near(net(gross)+R,A/2));ck('V07','net half saturation',near(net(half),(A-R)/2));
for n,v in [('compensation',comp),('half gross',gross),('half net',half)]:val('V07',n,v,'umol photons/m2/s')
I=np.array([0,1e-8,50,400,800,1800]);G=lambda I,th:2*A*a*I/(A+a*I+np.sqrt((A-a*I)**2+4*(1-th)*A*a*I));ck('V07','rectangular limiting case',near(G(I,0),net(I)+R));ck('V07','piecewise limiting case',near(G(I,1),np.minimum(A,a*I)));ck('V07','quadratic relation',near(.8*G(I,.8)**2-(A+a*I)*G(I,.8)+A*a*I,0));carbon=np.sum(net(np.array([100,500,1000]))*7200);ck('V07','positive six-hour reference',carbon>0);val('V07','net six-hour exchange',carbon,'umol CO2/m2')
# Additional final-review references and frozen-data descriptions.
ck('V01','90 percent saturation at nine K',near(10*36/(4+36),9))
pairs=np.array([[6,2],[12,4],[30,10]],dtype=float)
ck('V02','identical initial slopes',near(pairs[:,0]/pairs[:,1],np.repeat(3.,3)))
ck('V02','small x predictions closer than high x predictions',np.ptp(pairs[:,0]*.1/(pairs[:,1]+.1))<np.ptp(pairs[:,0]*50/(pairs[:,1]+50)))
tq=12+3*logit(np.array([.25,.75]));ck('V02','midpoint recovered from fractional landmarks',near(np.mean(tq),12));ck('V02','scale recovered from fractional landmarks',near(np.diff(tq)[0]/(2*np.log(3)),3))
raw=rows('okra_growth_raw.csv'); group={d:[float(r['fruit_length']) for r in raw if float(r['day_after_flowering'])==d] for d in sorted({float(r['day_after_flowering']) for r in raw})};ck('V03','observed day summaries contain finite SD',all(len(z)>1 and np.isfinite(np.std(z,ddof=1)) for z in group.values()))
okra_means=rows('okra_growth_means.csv');last=max(okra_means,key=lambda r:float(r['day_after_flowering']));ck('V03','both last-day denominators positive',all(float(last[key])>0 for key in ['fruit_length','fruit_diameter']))
a4=rows('agronomy_growth.csv');units4={(r['cultivar'],r['block']) for r in a4};ck('V04','teaching plot identities',len(units4)==12)
C5=np.array([[.0004,.00015],[.00015,.000225]]);w5=np.array([300.,-300.]);v5=w5@C5@w5;ck('V05','storage covariance positive definite',np.min(np.linalg.eigvalsh(C5))>0);ck('V05','storage covariance identity',near(v5,300**2*(C5[0,0]+C5[1,1]-2*C5[0,1])));val('V05','storage difference SE with covariance',np.sqrt(v5),'mm')
for d6 in [30,40]:val('V06',f'near-optimum margin dose={d6}',300*(8-5*np.exp(-.025*d6))-15*d6,'currency/ha')
ck('V06','analytic optimum for cost 15',near(np.log(37.5/15)/.025,36.6516292749662))
p7=rows('plant_physiology_light.csv');ck('V07','negative observations retained',any(float(r['A_umol_CO2_m2_s'])<0 for r in p7));ck('V07','plant identifiers',len({r['plant_id'] for r in p7})==18)
ref=lambda i:20*.06*i/(20+.06*i)-2; alt=lambda i:25*.03*i/(25+.03*i)-2
ck('V07','equal zero-light response',near(ref(0),alt(0)));ck('V07','larger asymptote with lower initial slope',alt(50)<ref(50) and 25-2>20-2)
for name,table in [('reference_checks.csv',checks),('reference_values.csv',values)]:
    with (out/name).open('w',newline='',encoding='utf8') as f:
        writer=csv.DictWriter(f,fieldnames=list(table[0]));writer.writeheader();writer.writerows(table)
passed=sum(r['status']=='PASS' for r in checks)
print(f'{passed}/{len(checks)} independent Python checks passed; {len(values)} reference values. R NOT RUN.')
if passed!=len(checks):sys.exit(1)
