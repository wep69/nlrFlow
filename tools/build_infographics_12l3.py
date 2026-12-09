"""Deterministic vector artwork for F11-F20. No fitted or invented observations.
Run from package root: python tools/build_infographics_12l2.py
Optional previews: --previews <directory>. Requires NumPy, Matplotlib.
"""
import argparse,csv,math,re
from xml.sax.saxutils import escape
from pathlib import Path
import numpy as np
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
from matplotlib.patches import FancyBboxPatch, FancyArrowPatch
from matplotlib.lines import Line2D
from collections import Counter

ROOT=Path(__file__).resolve().parents[1]
OUT=ROOT/'inst/infographics'; OUT.mkdir(exist_ok=True)
P=argparse.ArgumentParser();P.add_argument('--previews',type=Path);args=P.parse_args()
if args.previews: args.previews.mkdir(parents=True,exist_ok=True)
NAVY='#17324D'; TEAL='#007C83'; ORANGE='#D97706'; PURPLE='#72569A'; GRAY='#6B7280'; PALE='#F3F7F8'
COL=[TEAL,ORANGE,PURPLE]
plt.rcParams.update({'font.family':'DejaVu Sans','font.size':14,'text.color':NAVY,'axes.labelcolor':NAVY,'xtick.color':NAVY,'ytick.color':NAVY,'axes.edgecolor':GRAY,'svg.fonttype':'none','svg.hashsalt':'nlrFlow-12L3','mathtext.fontset':'dejavusans','axes.unicode_minus':True})
manifest={r['id']:r for r in csv.DictReader((ROOT/'inst/metadata/editorial_12L_1/prompt_manifest.csv').open())}

def base(id,heads,recorded=False):
    f=plt.figure(figsize=(15,10),facecolor='white')
    f.text(.06,.94,'nlrFlow',fontsize=17,weight='bold',color=TEAL,va='center')
    f.text(.94,.94,id,fontsize=17,weight='bold',color=GRAY,ha='right',va='center')
    f.text(.06,.875,manifest[id]['title_en'],fontsize=30,weight='bold',va='center')
    f.add_artist(Line2D([.06,.94],[.825,.825],transform=f.transFigure,color=TEAL,lw=2))
    for i,h in enumerate(heads):
        x=.06+i*.30
        f.add_artist(FancyBboxPatch((x,.145),.28,.645,boxstyle='round,pad=0.005,rounding_size=0.014',transform=f.transFigure,facecolor=PALE,edgecolor='#D7E2E5',lw=1,zorder=-10))
        f.text(x+.015,.75,chr(65+i),color=COL[i],fontsize=18,weight='bold',va='center')
        f.text(x+.045,.75,h,fontsize=15,weight='bold',va='center')
    f.add_artist(Line2D([.06,.94],[.115,.115],transform=f.transFigure,color='#D7E2E5',lw=1))
    f.text(.5,.07,f'nlrFlow | {id} | '+('Recorded counts only' if recorded else 'Conceptual illustration'),ha='center',va='center',fontsize=12,color=GRAY)
    return f

def panel(f,i,rect=None):
    x=.06+i*.30
    return f.add_axes(rect or [x+.05,.30,.20,.36],facecolor='none')

def plot(f,i,xlabel,ylabel,xlim=None,ylim=None):
    ax=panel(f,i);ax.spines[['top','right']].set_visible(False)
    ax.set(xlabel=xlabel,ylabel=ylabel)
    if xlim:ax.set_xlim(xlim)
    if ylim:ax.set_ylim(ylim)
    ax.grid(alpha=.16);ax.tick_params(labelsize=11)
    return ax

def note(f,i,s,y=.205,fs=13):
    f.text(.20+i*.30,y,s,ha='center',va='center',fontsize=fs,linespacing=1.5)

def flow(f,i,items,loop=False):
    ax=panel(f,i,[.075+i*.30,.235,.25,.46]);ax.set(xlim=(0,1),ylim=(0,1));ax.axis('off')
    ys=np.linspace(.85,.12,len(items))
    for j,(y,s) in enumerate(zip(ys,items)):
        ax.add_patch(FancyBboxPatch((.09,y-.075),.78,.15,boxstyle='round,pad=.014,rounding_size=.022',fc='white',ec=COL[i],lw=1.8))
        ax.text(.48,y,s,ha='center',va='center',fontsize=13,weight='medium',linespacing=1.15)
        if j<len(ys)-1:ax.annotate('',(.48,ys[j+1]+.08),(.48,y-.08),arrowprops=dict(arrowstyle='-|>',color=COL[i],lw=1.6))
    if loop:
        ax.add_patch(FancyArrowPatch((.88,ys[-1]),(.88,ys[0]),connectionstyle='arc3,rad=.17',arrowstyle='-|>',mutation_scale=13,ls='--',color=GRAY,lw=1.5))
        ax.text(.96,.49,'Revise',rotation=90,va='center',ha='center',fontsize=10,color=GRAY)
    return ax

def connect(f,i):
    f.add_artist(FancyArrowPatch((.34+.30*i,.48),(.36+.30*i,.48),transform=f.transFigure,arrowstyle='-|>',mutation_scale=12,color=GRAY,lw=1.4,zorder=8))

def save(f,id):
    stem=manifest[id]['asset_stem'];path=OUT/(stem+'.svg');f.savefig(path,metadata={'Date':None,'Creator':'nlrFlow deterministic vector artwork'},facecolor='white')
    source=path.read_text(encoding='utf-8');source=re.sub(r'(<svg\b[^>]*>)',lambda m:m.group(1)+'\n<title>'+escape(manifest[id]['title_en'])+'</title>\n<desc>'+escape(manifest[id]['alt_text'])+'</desc>',source,count=1);path.write_text(source,encoding='utf-8')
    if args.previews:f.savefig(args.previews/(stem+'.png'),dpi=100,facecolor='white')
    plt.close(f)

# All values below are illustrative, not empirical fits.
from scipy.stats import norm
from numpy.polynomial.hermite import hermgauss

def legend(a,loc='best'):a.legend(loc=loc,fontsize=10,frameon=False)
def clean(a):a.set_xticks([]);a.set_yticks([])
def line(a,x,y,c=TEAL,**kw):a.plot(x,y,color=c,lw=2.6,**kw)
# F11: gross and net rectangular hyperbolas, shared scales.
f=base('F11',['Gross assimilation','Net assimilation','Compensation and slope'])
A=24.;R=3.;alpha=.06;I=np.linspace(0,1800,501);gross=lambda x:A*alpha*x/(A+alpha*x);net=lambda x:gross(x)-R;ic=R*A/(alpha*(A-R))
for i in range(3):
 a=plot(f,i,'PAR (µmol photons m⁻² s⁻¹)','Assimilation (µmol CO₂ m⁻² s⁻¹)',(0,1800),(-5,26));a.axhline(0,color=GRAY,lw=.8)
 if i==0:line(a,I,gross(I),label='Gross');a.axhline(A,color=TEAL,ls=':');a.text(850,A+.7,'Amax',fontsize=11);note(f,i,r'$G=\frac{A_{max}\alpha I}{A_{max}+\alpha I}$',fs=17)
 if i==1:line(a,I,gross(I),ls='--',label='Gross');line(a,I,net(I),ORANGE,label='Net');a.axhline(A-R,color=ORANGE,ls=':');a.text(900,A-R+.6,'Amax − Rd',fontsize=10);legend(a,'lower right');note(f,i,r'$N=G-R_d$'+'\nN(0) = −Rd',fs=15)
 if i==2:line(a,I,net(I),ORANGE,label='Net');a.scatter(ic,0,color=PURPLE,s=60,zorder=4);a.plot([0,220],[-R,-R+alpha*220],color=PURPLE,ls='--');a.annotate('Compensation',(ic,0),(350,4),fontsize=10,arrowprops={'arrowstyle':'->','color':PURPLE});note(f,i,r'$I_c=\frac{R_d A_{max}}{\alpha(A_{max}-R_d)}$'+'\nInitial slope α',fs=15)
save(f,'F11')
# F12: deterministic schematic points, not a diagnostic from data.
f=base('F12',['Residuals vs fitted','QQ plot','Influence'])
x=np.linspace(1,10,30);e=np.sin(np.arange(30)*2.4)*(.15+.14*x);a=plot(f,0,'Fitted value','Residual',(0,11),(-2,2));a.scatter(x,e,c=TEAL,s=26);a.axhline(0,color=GRAY,ls='--');note(f,0,'Fan pattern: investigate\nconditional variance',fs=12)
p=(np.arange(1,32)-.5)/31;q=norm.ppf(p);a=plot(f,1,'Normal quantile','Illustrative quantile');line(a,[-3,3],[-3,3],GRAY,ls='--');a.scatter(q,q+.16*q**3,c=ORANGE,s=27);note(f,1,'Tail deviation is a clue,\nnot a unique explanation',fs=12)
a=plot(f,2,'Leverage (schematic)','Influence (schematic)',(0,1),(0,1));h=np.linspace(.05,.55,16);a.scatter(h,.06+.18*h+.06*np.sin(np.arange(16)*2),color=PURPLE);a.scatter(.83,.85,marker='D',s=80,c=ORANGE);a.annotate('Candidate',(.83,.85),(.35,.8),fontsize=11,arrowprops={'arrowstyle':'->','color':ORANGE});note(f,2,'Investigate, do not\nautomatically delete',fs=13);save(f,'F12')
# F13: same mean, exact symmetric points around mean.
f=base('F13',['Constant variance','Varying variance','Model and reassess']);x=np.linspace(0,10,200);xx=np.linspace(.4,9.6,12);mu=lambda x:2+6*(1-np.exp(-.25*x))
for i in [0,1]:
 a=plot(f,i,'Predictor','Response',(0,10),(0,10));line(a,x,mu(x),label='Conditional mean');s=np.repeat(.55,len(xx)) if i==0 else .22+.13*xx
 a.scatter(np.tile(xx,2),np.r_[mu(xx)-s,mu(xx)+s],color=COL[i],s=25);legend(a,'lower right');note(f,i,['Same mean; equal spread','Same mean; increasing spread'][i],fs=12)
flow(f,2,['Specify variance model','Fit mean and variance','Standardized residuals','Reassess assumptions'],True);note(f,2,r'$r_i=(y_i-\hat\mu_i)/\hat\sigma_i$'+'\nNo automatic guarantee',fs=12);save(f,'F13')
# F14: group partitions. Columns correspond to times; rows are plots.
f=base('F14',['Experimental hierarchy','Row split: leakage','Hold out complete plots'])
for i in range(3):
 a=panel(f,i,[.08+.30*i,.29,.24,.38]);a.set(xlim=(-.6,5),ylim=(-.8,6.6));a.axis('off')
 for j in range(6):
  y=5.7-j; a.text(-.48,y,f'P{j+1}',fontsize=11,va='center');
  if i==0 and j%2==0:a.text(4.05,y-.5,f'Block {j//2+1}',fontsize=10,va='center',color=GRAY)
  for k in range(4):
   c=TEAL if i==0 or (i==1 and (j+k)%3!=0) or (i==2 and j not in [1,4]) else ORANGE
   a.scatter(k+.35,y,s=120,color=c,marker='s' if c==TEAL else 'D');
  if j in [1,3]:a.axhline(y-.5,color=GRAY,ls=':',lw=.7)
 a.text(1.8,-.4,'Repeated time →',ha='center',fontsize=11)
 if i==0:note(f,i,'Block → Plot → Repeated time',fs=12)
 else:
  f.text(.145+.30*i,.236,'■ Train',color=TEAL,ha='center',fontsize=12);f.text(.255+.30*i,.236,'◆ Test',color=ORANGE,ha='center',fontsize=12)
  note(f,i,'Avoid leakage: same plot in both' if i==1 else 'New group prediction target',y=.19,fs=11)
save(f,'F14')
# F15: logistic in random midpoint, Gaussian integration by quadrature.
f=base('F15',['Individual trajectories','Random effects','Marginal population mean']);t=np.linspace(0,20,401);g=lambda t,b:1/(1+np.exp(-(t-10-b)/2));z,w=hermgauss(60);marg=(w[:,None]*g(t[None,:],np.sqrt(2)*3*z[:,None])).sum(axis=0)/np.sqrt(np.pi)
a=plot(f,0,'Time','Response',(0,20),(0,1.05));
for b in [-4,-2,2,4]:line(a,t,g(t,b),GRAY,alpha=.6)
line(a,t,g(t,0),TEAL,label='Fixed-effect curve');legend(a,'lower right');note(f,0,'Individual conditional curves',fs=12)
a=plot(f,1,'Random midpoint effect','Density',(-10,10));bb=np.linspace(-10,10,300);line(a,bb,norm.pdf(bb,scale=3),ORANGE);a.axvline(0,color=GRAY,ls=':');note(f,1,r'$b\sim N(0,\sigma_b^2)$'+'\nChanges conditional trajectories',fs=14)
a=plot(f,2,'Time','Response',(0,20),(0,1.05));line(a,t,g(t,0),TEAL,ls='--',label='Fixed-effect curve');line(a,t,marg,PURPLE,label='Marginal mean');legend(a,'lower right');note(f,2,r'$E_b[f(t,\theta,b)]$'+'\nNeed not equal f at mean b',fs=14);save(f,'F15')
# F16: shifted exponential conditional distribution, actual quantiles/mean.
f=base('F16',['Mean versus median','Conditional quantiles','Different loss functions']);x=np.linspace(0,10,300);loc=lambda x:1+3*(1-np.exp(-.3*x));scale=lambda x:.4+.10*x;Q=lambda x,p:loc(x)-scale(x)*np.log(1-p)
a=plot(f,0,'Predictor','Response',(0,10),(0,8));xx=np.linspace(.2,9.8,10)
for p in [.12,.35,.65,.9]:a.scatter(xx,Q(xx,p),s=20,color=GRAY,alpha=.65)
line(a,x,loc(x)+scale(x),TEAL,label='Conditional mean');line(a,x,Q(x,.5),ORANGE,ls='--',label='Median');legend(a,'upper left');note(f,0,'Asymmetric conditional response',fs=12)
a=plot(f,1,'Predictor','Response',(0,10),(0,8));
for p,c,ls in zip([.1,.5,.9],COL,[':','-','--']):line(a,x,Q(x,p),c,ls=ls,label=f'Quantile {p}')
legend(a,'upper left');note(f,1,'Conditional quantile curves\nNot confidence bands',fs=12)
a=plot(f,2,'Residual r','Loss',(-3,3),(0,5));r=np.linspace(-3,3,301);line(a,r,r*r/2,TEAL,label='Least squares');line(a,r,np.where(abs(r)<=1,r*r/2,abs(r)-.5),ORANGE,label='Resistant loss (Huber)');line(a,r,np.maximum(.8*r,-.2*r),PURPLE,ls='--',label='Quantile loss (τ=.8)');legend(a,'upper center');note(f,2,'Different losses, different targets\nResistant fit need not be median',fs=11);save(f,'F16')
# F17: left-censoring versus left-truncation, schematic records.
f=base('F17',['Latent response','Censored record','Truncated sample']);L=0.;x=np.linspace(-3.5,3.5,400);p=norm.pdf(x);a=plot(f,0,'Latent response','Density',(-3.5,3.5),(0,.85));line(a,x,p);a.fill_between(x,0,p,where=x<=L,color=ORANGE,alpha=.25);a.axvline(L,color=ORANGE,ls='--');note(f,0,'Detection limit L',fs=13)
a=plot(f,1,'Recorded response','Record index',(-3.5,3.5),(.3,8.7));vals=np.array([-2,-1,-.2,.4,.7,1.1,1.8,2.4]);idx=np.arange(1,9);a.scatter(vals[vals>L],idx[vals>L],color=TEAL,s=40);a.scatter(np.repeat(L,sum(vals<=L)),idx[vals<=L],marker='<',color=ORANGE,s=75);a.axvline(L,color=ORANGE,ls='--');note(f,1,'Below L: record Y ≤ L\nNot exact values at L',fs=12)
a=plot(f,2,'Observed response','Conditional density',(-3.5,3.5),(0,.85));xp=x[x>L];line(a,xp,norm.pdf(xp)/norm.sf(L),PURPLE);a.axvline(L,color=ORANGE,ls='--');note(f,2,'Below L: excluded\nDensity conditional on inclusion',fs=12);save(f,'F17')
# F18: latent predictor, separate measurement and response models.
f=base('F18',['Latent predictor','Response generation','Known error scales']);flow(f,0,['Latent predictor x*','Add predictor error δ','Measured predictor x']);note(f,0,r'$x=x^*+\delta$',fs=17);flow(f,1,['Latent predictor x*','Nonlinear function f(x*)','Add response error ε','Response y']);note(f,1,r'$y=f(x^*)+\epsilon$',fs=17);flow(f,2,['Known positive scales','Specify error likelihood','Estimate and quantify\nuncertainty']);note(f,2,r'$\sigma_x>0,\ \sigma_y>0$'+'\nNo universal attenuation rule',fs=12);save(f,'F18')
# F19: preserve cluster identities for repeated copies.
f=base('F19',['Resample rows','Resample clusters','Refit and record failures'])
a=panel(f,0,[.08,.28,.24,.40]);a.axis('off');a.set(xlim=(0,1),ylim=(0,1));
for k,seq in enumerate([[1,2,3,4],[2,4,2,1]]):
 for j,v in enumerate(seq):a.text(.12+j*.23,.78-k*.53,str(v),ha='center',va='center',fontsize=16,bbox={'boxstyle':'round','fc':'white','ec':TEAL,'lw':1.5})
a.annotate('',(.5,.39),(.5,.66),arrowprops={'arrowstyle':'-|>','color':GRAY,'lw':2});note(f,0,'Only for independent rows',fs=12)
a=panel(f,1,[.38,.27,.24,.42]);a.axis('off');a.set(xlim=(0,1),ylim=(0,1));
for k,(name,c) in enumerate([('A',TEAL),('B',ORANGE),('C',PURPLE)]):
 a.text(.09,.89-k*.12,name,fontsize=11);a.plot([.24,.49,.74],[.9-k*.12]*3,marker='o',color=c,lw=2)
a.annotate('',(.5,.37),(.5,.55),arrowprops={'arrowstyle':'-|>','color':GRAY,'lw':2})
for k,(name,c) in enumerate([('B₁',ORANGE),('A₁',TEAL),('B₂',ORANGE)]):
 a.text(.09,.29-k*.12,name,fontsize=11);a.plot([.24,.49,.74],[.30-k*.12]*3,marker='o',color=c,lw=2)
note(f,1,'Whole trajectories; distinct copies',fs=12);flow(f,2,['Resample by design','Refit model','Compute derived quantity','Record failures'],True);note(f,2,'Report attempted and valid fits',fs=12);save(f,'F19')
# F20: schematic Gaussian pointwise intervals, conformal separate.
f=base('F20',['Confidence band','Prediction interval','Conformal prediction']);x=np.linspace(0,10,301);mu=2+5*(1-np.exp(-.3*x));se=.22+.025*abs(x-5);sig=.8;z=norm.ppf(.975);ci=z*se;pi=z*np.sqrt(se**2+sig**2)
for i in [0,1]:
 a=plot(f,i,'Predictor','Response',(0,10),(0,10));line(a,x,mu,TEAL,label='Conditional mean');b=ci if i==0 else pi;a.fill_between(x,mu-b,mu+b,color=COL[i],alpha=.22);legend(a,'lower right');note(f,i,[r'$\hat\mu\pm z\,SE(\hat\mu)$'+'\nPointwise Gaussian illustration',r'$\hat\mu\pm z\sqrt{SE^2+\sigma^2}$'+'\nFuture observation; pointwise'][i],fs=13)
flow(f,2,['Separate calibration data','Nonconformity scores','Prediction interval']);note(f,2,'Marginal coverage under\nexchangeability; not confidence',fs=12);save(f,'F20')
print('Generated F11-F20; total SVG assets:',len(list(OUT.glob('F*.svg'))))
