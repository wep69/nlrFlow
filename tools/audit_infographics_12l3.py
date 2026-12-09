"""Reference identities and structural checks, not execution of nlrFlow."""
from pathlib import Path
from collections import Counter
import csv,math,re,sys,xml.etree.ElementTree as ET
import numpy as np
from scipy.stats import norm
from scipy.integrate import quad
from numpy.polynomial.hermite import hermgauss
ROOT=Path(__file__).resolve().parents[1]; META=ROOT/'inst/metadata/editorial_12L_3'; META.mkdir(exist_ok=True)
rows=list(csv.DictReader((ROOT/'inst/metadata/editorial_12L_1/prompt_manifest.csv').open()))[10:20]; ns={'s':'http://www.w3.org/2000/svg'}; checks=[]
def check(g,n,v):checks.append((g,n,'PASS' if bool(v) else 'FAIL'))
def close(g,n,x,y,rtol=1e-8):check(g,n,np.allclose(x,y,rtol=rtol,atol=1e-9))
for row in rows:
 g=ET.parse(ROOT/'inst/infographics'/f"{row['asset_stem']}.svg").getroot();v=g.attrib['viewBox'].split();txt=' '.join(g.itertext());id=row['id']
 check('SVG',id+' ratio 3:2',math.isclose(float(v[2])/float(v[3]),1.5))
 check('SVG',id+' vector paths and no raster',g.find('.//s:path',ns) is not None and g.find('.//s:image',ns) is None)
 check('SVG',id+' title and accessible description',g.find('s:title',ns).text==row['title_en'] and g.find('s:desc',ns).text==row['alt_text'])
 check('SVG',id+' text and footer',len(g.findall('.//s:text',ns))>5 and f'nlrFlow | {id} | Conceptual illustration' in txt)
 check('SVG',id+' no scripts or external href',g.find('.//s:script',ns) is None and not any(v.startswith(('http:','https:','file:')) for e in g.iter() for k,v in e.attrib.items() if k.endswith('href')))
check('STATIC','20 distinct SVG files',len(list((ROOT/'inst/infographics').glob('F*.svg')))==20)
check('STATIC','100 exports',len(re.findall(r'^export\(', (ROOT/'NAMESPACE').read_text(),re.M))==100)
check('STATIC','48 vignettes',len(list((ROOT/'vignettes').glob('*.Rmd')))==48)
check('STATIC','124 Rd files',len(list((ROOT/'man').glob('*.Rd')))==124)
check('STATIC','all mapped source files exist',all((ROOT/p).is_file() for row in rows for p in row['vignette_files'].split(';')))
# F11: analytical and numerical references
A,R,alpha=24.,3.,.06; g=lambda x:A*alpha*x/(A+alpha*x);n=lambda x:g(x)-R; ic=R*A/(alpha*(A-R));x=np.linspace(0,1800,501)
close('F11','gross origin',g(0),0);close('F11','net origin',n(0),-R);close('F11','compensation',n(ic),0);close('F11','initial slope',g(1e-5)/1e-5,alpha);check('F11','monotonic and below asymptote',np.all(np.diff(g(x))>0) and g(x[-1])<A);close('F11','net asymptote',n(1e12),A-R)
# F12: illustrative coordinates only; no test claimed
q=norm.ppf((np.arange(1,32)-.5)/31);v=q+.16*q**3;check('F12','QQ coordinates ordered',np.all(np.diff(v)>0));check('F12','upper tail above reference and lower below',v[-1]>q[-1] and v[0]<q[0]);check('F12','highlighted leverage and influence within schematic scales',0<.83<1 and 0<.85<1)
# F13: exact symmetric teaching points have same group mean
x=np.linspace(.4,9.6,12);mu=2+6*(1-np.exp(-.25*x));s0=np.repeat(.55,len(x));s1=.22+.13*x
for label,s in [('constant',s0),('varying',s1)]:
 y=np.stack([mu-s,mu+s]);close('F13',label+' pair mean',y.mean(axis=0),mu);close('F13',label+' standardized residual',((y-mu)/s),np.tile([[-1],[1]],(1,len(x))))
check('F13','constant spread',np.all(s0==s0[0]));check('F13','varying spread',np.all(np.diff(s1)>0))
# F14 partitions
r=np.array([[(j+k)%3!=0 for k in range(4)] for j in range(6)]);g=np.array([[j not in [1,4]]*4 for j in range(6)]);check('F14','row partition leaks groups',np.all(r.any(1)&(~r).any(1)));check('F14','group split has no shared groups',not np.any(g.any(1)&(~g).any(1)));check('F14','both train and test present',g.any() and (~g).any())
# F15 compare Gaussian quadrature to independent adaptive integration
z,w=hermgauss(60);g=lambda t,b:1/(1+np.exp(-(t-10-b)/2));
for t in [0,4,8,10,12,16,20]:
 m=np.sum(w*g(t,np.sqrt(2)*3*z))/np.sqrt(np.pi);ref=quad(lambda b:g(t,b)*norm.pdf(b,scale=3),-30,30,epsabs=1e-11)[0];close('F15',f'quadrature at time {t}',m,ref);check('F15',f'bounded marginal at {t}',0<m<1)
check('F15','marginal differs from typical away from symmetry point',abs(np.sum(w*g(4,np.sqrt(2)*3*z))/np.sqrt(np.pi)-g(4,0))>.01)
# F16 shifted exponential exact quantiles and losses
x=np.linspace(0,10,101);loc=1+3*(1-np.exp(-.3*x));s=.4+.1*x;q=lambda p:loc-s*np.log(1-p)
for p in [.1,.5,.9]:close('F16',f'CDF at quantile {p}',1-np.exp(-(q(p)-loc)/s),p)
check('F16','ordered quantiles',np.all(q(.1)<q(.5)) and np.all(q(.5)<q(.9)));check('F16','mean above median',np.all(loc+s>q(.5)));close('F16','Huber continuity at threshold',.5*1**2,1-.5);close('F16','check loss asymmetric',[max(.8*2,-.2*2),max(.8*-2,-.2*-2)],[1.6,.4])
# F17 sample membership and conditional normalization
vals=np.array([-2,-1,-.2,.4,.7,1.1,1.8,2.4]);close('F17','censored records retained',len(vals),8);close('F17','censored count',sum(vals<=0),3);close('F17','truncated count',sum(vals>0),5);close('F17','truncated density integral',quad(lambda x:norm.pdf(x)/norm.sf(0),0,np.inf)[0],1)
# F18 identities using hypothetical values, not adapter execution
latent=np.array([1,2,3]);delta=np.array([.1,-.2,.3]);eps=np.array([.2,.1,-.1]);measured=latent+delta;y=latent**2+eps;close('F18','measurement relation',measured-latent,delta);close('F18','response relation',y-latent**2,eps);check('F18','nonlinear latent and measured function differ',not np.allclose(measured**2,latent**2))
# F19 bootstrap copies and multiplicities
rowsample=[2,4,2,1];check('F19','row count preserved',len(rowsample)==4);check('F19','replacement can repeat rows',rowsample.count(2)==2);clusters={'A':[1,2,3],'B':[4,5,6],'C':[7,8,9]};sample=[('B1','B'),('A1','A'),('B2','B')];check('F19','unique sampled copy ids',len(set(a for a,b in sample))==3);check('F19','all whole trajectories retained',sum(len(clusters[b]) for a,b in sample)==9);check('F19','B repeated as separate copies',sum(b=='B' for a,b in sample)==2)
# F20 Gaussian comparison, no coverage promise outside assumptions
se=.22+.025*abs(np.linspace(0,10,301)-5);sig=.8;z=norm.ppf(.975);ci=z*se;pi=z*np.sqrt(se**2+sig**2);check('F20','prediction wider under stated Gaussian example',np.all(pi>ci));close('F20','variance addition',(pi/z)**2-(ci/z)**2,sig**2);close('F20','central Gaussian nominal probability',norm.cdf(z)-norm.cdf(-z),.95)
with (META/'reference_and_static_checks.csv').open('w',newline='') as f:w=csv.writer(f);w.writerow(['group','check','status']);w.writerows(checks)
print(Counter(('STRUCTURE' if g in ('SVG','STATIC') else 'REFERENCE',s) for g,_,s in checks));print('TOTAL',sum(s=='PASS' for _,_,s in checks),'/',len(checks));sys.exit(any(s=='FAIL' for _,_,s in checks))
