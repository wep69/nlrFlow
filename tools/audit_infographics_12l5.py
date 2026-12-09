"""Structural and teaching-reference checks; no nlrFlow estimator execution."""
from pathlib import Path
from collections import Counter
import csv,math,re,sys,xml.etree.ElementTree as ET,hashlib
from itertools import combinations,permutations
import numpy as np
from scipy.integrate import quad
from scipy.stats import norm
ROOT=Path(__file__).resolve().parents[1]; META=ROOT/'inst/metadata/editorial_12L_5'; META.mkdir(exist_ok=True)
rows=list(csv.DictReader((ROOT/'inst/metadata/editorial_12L_1/prompt_manifest.csv').open()))[30:40]; ns={'s':'http://www.w3.org/2000/svg'}; checks=[]
def check(g,n,v):checks.append((g,n,'PASS' if bool(v) else 'FAIL'))
def close(g,n,x,y,rtol=1e-8):check(g,n,np.allclose(x,y,rtol=rtol,atol=1e-9))
for row in rows:
 g=ET.parse(ROOT/'inst/infographics'/f"{row['asset_stem']}.svg").getroot();v=g.attrib['viewBox'].split();txt=' '.join(g.itertext());id=row['id']
 check('SVG',id+' ratio 3:2',math.isclose(float(v[2])/float(v[3]),1.5))
 check('SVG',id+' vector paths and no raster',g.find('.//s:path',ns) is not None and g.find('.//s:image',ns) is None)
 check('SVG',id+' title and accessible description',g.find('s:title',ns).text==row['title_en'] and g.find('s:desc',ns).text==row['alt_text'])
 check('SVG',id+' text and footer',len(g.findall('.//s:text',ns))>5 and f'nlrFlow | {id} | Conceptual illustration' in txt)
 check('SVG',id+' no scripts or external href',g.find('.//s:script',ns) is None and not any(v.startswith(('http:','https:','file:')) for e in g.iter() for k,v in e.attrib.items() if k.endswith('href')))
check('STATIC','40 distinct SVG files',len(list((ROOT/'inst/infographics').glob('F*.svg')))==40)
check('STATIC','100 exports',len(re.findall(r'^export\(', (ROOT/'NAMESPACE').read_text(),re.M))==100)
check('STATIC','48 vignettes',len(list((ROOT/'vignettes').glob('*.Rmd')))==48)
check('STATIC','124 Rd files',len(list((ROOT/'man').glob('*.Rd')))==124)
check('STATIC','all mapped source files exist',all((ROOT/p).is_file() for row in rows for p in row['vignette_files'].split(';')))
for r in csv.DictReader((ROOT/'inst/metadata/editorial_12L_4/figure_manifest.csv').open()):
 check('STATIC',r['id']+' prior SVG unchanged',hashlib.sha256((ROOT/r['asset_path']).read_bytes()).hexdigest()==r['sha256'])
from scipy.integrate import solve_ivp
from scipy.optimize import minimize_scalar
# F31: analytic optimum versus bounded numerical search, including first plateau dose.
Y=lambda d:2+4*np.minimum(d,4)-.5*np.minimum(d,4)**2
d=np.linspace(0,6,301);close('F31','plateau value',Y(4),10);check('F31','first plateau grid point is 4',d[np.flatnonzero(np.isclose(Y(d),10,rtol=0,atol=1e-12))[0]]==4);check('F31','yield nondecreasing',np.all(np.diff(Y(d))>=-1e-12))
for p,c in [(1,1),(2,1),(1,2),(1,3)]:
 opt=4-c/p;num=minimize_scalar(lambda x:-(p*Y(x)-c*x),bounds=(0,6),method='bounded');close('F31',f'economic optimum p={p} c={c}',opt,num.x,rtol=1e-5);check('F31',f'earlier optimum p={p} c={c}',0<opt<4)
# F32: compare analytic compartments to adaptive integration and total mass identity.
t=np.linspace(0,10,201);n1=10*np.exp(-.2*t);n2=20*(np.exp(-.1*t)-np.exp(-.2*t));res=solve_ivp(lambda t,x:[-.2*x[0],.2*x[0]-.1*x[1]],(0,10),[10,0],t_eval=t,rtol=1e-11,atol=1e-12)
close('F32','first pool',n1,res.y[0]);close('F32','second pool',n2,res.y[1]);check('F32','states nonnegative',np.all(n1>=0) and np.all(n2>=0));check('F32','total nonincreasing',np.all(np.diff(n1+n2)<=1e-12))
for end in [1,3,10]:close('F32',f'mass balance t={end}',10-10*np.exp(-.2*end)-20*(np.exp(-.1*end)-np.exp(-.2*end)),quad(lambda s:2*(np.exp(-.1*s)-np.exp(-.2*s)),0,end)[0])
# F33: finite-difference sensitivities and objective curvature, known SD.
N=lambda t,k:10*np.exp(-k*t);tt=np.array([1,2,4,6,8]);k=.3;sd=.4;obs=N(tt,k);eps=1e-5;J=-tt*obs
close('F33','forward sensitivity finite difference',J,(N(tt,k+eps)-N(tt,k-eps))/(2*eps),rtol=1e-7);Q=lambda a:.5*np.sum(((obs-N(tt,a))/sd)**2);I=np.sum(J**2/sd**2)
close('F33','objective at reference',Q(k),0);close('F33','curvature at zero residual',I,(Q(k+eps)-2*Q(k)+Q(k-eps))/eps**2,rtol=1e-7);check('F33','local variance finite positive',0<1/I<np.inf)
# F34: teaching identity, source contract not an executed UDE.
for a,b in [(.5,.3),(.2,.6),(.8,0.)]:
 sol=solve_ivp(lambda t,x:-a*x-b*x,(0,2),[1.],rtol=1e-11,atol=1e-12);close('F34','equivalent decompositions yield same trajectory endpoint',sol.y[0,-1],np.exp(-1.6))
src=(ROOT/'R/phase-e-sciml.R').read_text();check('F34','generic UDE and dry-run route documented','generic' in src and 'dry_run' in src)
# F35: finite-volume balance for unequal layers; interior fluxes cancel.
for dz,q in [(np.array([.1,.2,.3]),np.array([.03,.02,.01,.005])),(np.array([.05,.1,.25]),np.array([.01,-.005,.003,.004]))]:
 rate=(q[:-1]-q[1:])/dz;close('F35','weighted layer storage derivative',dz@rate,q[0]-q[-1]);theta=np.array([.2,.3,.4]);h=.01;close('F35','finite interval storage change',dz@(theta+h*rate)-dz@theta,h*(q[0]-q[-1]))
# F36: Pareto ordering of the schematic points, not measured losses.
front=np.array([[.17,.79],[.37,.47],[.56,.30],[.78,.23]]);dom=np.array([[.40,.74],[.62,.58],[.82,.47]]);points=np.vstack([front,dom]);nondominated=lambda a:not any(np.all(b<=a) and np.any(b<a) for b in points)
check('F36','all four frontier points nondominated',all(map(nondominated,front)));check('F36','all three alternative points dominated',not any(map(nondominated,dom)))
# F37: exact recurrence compared to independent ODE integration for each piecewise control.
U=np.array([[.2,.2,.2],[.8,.8,.8],[.2,.5,.8]]);vals=[]
for u in U:
 exact=0.;numerical=0.
 for v in u:
  exact=np.exp(-.5)*exact+2*v*(1-np.exp(-.5));numerical=solve_ivp(lambda t,x:-.5*x+v,(0,1),[numerical],rtol=1e-11,atol=1e-12).y[0,-1];close('F37','piecewise state recurrence',exact,numerical)
 check('F37','schedule meets illustrative bounds',np.all((u>=0)&(u<=1)));vals.append(exact-.45*u.sum())
check('F37','schedule 3 best among shown',np.argmax(vals)==2)
# F38: common-fit covariance propagated as quadratic forms.
x=np.linspace(0,5,200);A=2+3*(1-np.exp(-x));B=2+4*(1-np.exp(-.7*x));check('F38','valid ratio domain',np.all(A>0)&np.all(B>0));close('F38','ratio reconstructs response',B/A*A,B);close('F38','difference reconstructs response',A+(B-A),B)
C=np.array([[.09,.04],[.04,.16]]);g=np.array([-1.,1.]);close('F38','difference variance with covariance',g@C@g,.09+.16-2*.04);check('F38','covariance matrix positive definite',np.linalg.eigvalsh(C).min()>0)
for a,b in [(2,3),(4,5)]:
 grad=np.array([-1/a,1/b]);close('F38','log ratio gradient',grad,[(np.log(b/(a+eps))-np.log(b/(a-eps)))/(2*eps),(np.log((b+eps)/a)-np.log((b-eps)/a))/(2*eps)],rtol=1e-7)
# F39: CI equivalence agrees with both unadjusted normal TOST tests.
for center,lo,hi,expected in [(.05,-.4,.5,True),(.48,-.03,.99,False)]:
 se=(hi-lo)/(2*norm.ppf(.95));close('F39','CI centered',center,(lo+hi)/2);equiv=(1-norm.cdf((center+.75)/se)<.05 and norm.cdf((center-.75)/se)<.05);check('F39','TOST and interval agree',equiv==(lo>-.75 and hi<.75)==expected)
rope=quad(lambda v:norm.pdf(v,loc=.12,scale=.45),-.75,.75)[0];close('F39','ROPE integral versus CDF',rope,norm.cdf(.75,.12,.45)-norm.cdf(-.75,.12,.45));check('F39','ROPE mass valid',0<rope<1)
# F40: signed and absolute integrals of the displayed neural component.
g=lambda t:-.8*np.cos(np.pi*t/2);close('F40','signed integral',quad(g,0,4)[0],0);close('F40','absolute magnitude',quad(lambda t:abs(g(t)),0,4,points=[1,3])[0],6.4/np.pi);close('F40','total derivative integral',quad(lambda t:1+g(t),0,4)[0],4);check('F40','opposite signs present',g(0)<0<g(2))
with (META/'reference_and_static_checks.csv').open('w',newline='') as f:w=csv.writer(f);w.writerow(['group','check','status']);w.writerows(checks)
print(Counter(('STRUCTURE' if g in ('SVG','STATIC') else 'REFERENCE',s) for g,_,s in checks));print('TOTAL',sum(s=='PASS' for _,_,s in checks),'/',len(checks));print('FAILURES',[r for r in checks if r[-1]=='FAIL']);sys.exit(any(s=='FAIL' for _,_,s in checks))
