"""Deterministic vector artwork for F31-F40. No fitted or invented observations.
Run from package root: python tools/build_infographics_12l5.py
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
plt.rcParams.update({'font.family':'DejaVu Sans','font.size':14,'text.color':NAVY,'axes.labelcolor':NAVY,'xtick.color':NAVY,'ytick.color':NAVY,'axes.edgecolor':GRAY,'svg.fonttype':'none','svg.hashsalt':'nlrFlow-12L5','mathtext.fontset':'dejavusans','axes.unicode_minus':True})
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
    source=path.read_text(encoding='utf-8').replace('DejaVu Sans Display', 'DejaVu Sans');source=re.sub(r'(<svg\b[^>]*>)',lambda m:m.group(1)+'\n<title>'+escape(manifest[id]['title_en'])+'</title>\n<desc>'+escape(manifest[id]['alt_text'])+'</desc>',source,count=1);path.write_text(source,encoding='utf-8')
    if args.previews:f.savefig(args.previews/(stem+'.png'),dpi=100,facecolor='white')
    plt.close(f)

# Schematic illustrations and explicitly hypothetical analytic examples.
from matplotlib.patches import Rectangle
from itertools import combinations

def line(a,x,y,c=TEAL,**kw):a.plot(x,y,color=c,lw=2.5,**kw)
def clean(a):a.set_xticks([]);a.set_yticks([])
def legend(a,loc='best'):a.legend(loc=loc,fontsize=10,frameon=False)
def plain(f,i):
 a=panel(f,i,[.075+.30*i,.28,.25,.40]);a.set(xlim=(0,1),ylim=(0,1));a.axis('off');return a

def card(a,x,y,w,h,s,c=TEAL,fs=12):
 a.add_patch(FancyBboxPatch((x,y),w,h,boxstyle='round,pad=.012,rounding_size=.024',fc='white',ec=c,lw=1.5,clip_on=False));a.text(x+w/2,y+h/2,s,ha='center',va='center',fontsize=fs,linespacing=1.25)
def arrow(a,x1,y1,x2,y2):a.annotate('',(x2,y2),(x1,y1),arrowprops={'arrowstyle':'-|>','color':GRAY,'lw':1.4})
# F31: hypothetical normalized quadratic plateau and net return.
f=base('F31',['Technical optimum','Economic optimum','Scenario uncertainty']);d=np.linspace(0,6,301);Y=lambda d: 2+4*np.minimum(d,4)-.5*np.minimum(d,4)**2
p,c=1.,1.;opt=4-c/p
a=plot(f,0,'Dose (normalized)','Yield (normalized)');line(a,d,Y(d));a.axvline(4,ls='--',color=PURPLE);a.scatter(4,Y(4),color=PURPLE,marker='D',s=60);note(f,0,'First dose attaining plateau\nTechnical optimum: 4',fs=12)
a=plot(f,1,'Dose (normalized)','Net return (relative)');line(a,d,p*Y(d)-c*d,ORANGE);a.axvline(opt,ls='--',color=PURPLE);a.scatter(opt,p*Y(opt)-c*opt,color=PURPLE,marker='D',s=60);note(f,1,r'$pY(d)-cd$'+'\nEconomic optimum: 3\nIllustrative p = c = 1',fs=12)
a=plain(f,2);card(a,.06,.72,.88,.20,'Scenario uncertainty\nPrice and yield',TEAL);arrow(a,.5,.71,.5,.58);card(a,.06,.37,.88,.20,'Compare net returns\nacross scenarios',ORANGE);arrow(a,.5,.36,.5,.23);card(a,.06,.02,.88,.20,'Expected return, downside\nand feasibility',PURPLE);note(f,2,'No actual price or dose advice',fs=12);save(f,'F31')
# F32: closed internal exchange, external input and loss; analytic trajectories.
f=base('F32',['Stocks and flows','Mass balance','Integrated states']);a=plain(f,0);card(a,.20,.60,.60,.17,'Pool N₁',TEAL,15);card(a,.20,.18,.60,.17,'Pool N₂',PURPLE,15);arrow(a,.50,.99,.50,.78);a.text(.55,.9,'Input',fontsize=12);arrow(a,.5,.59,.5,.36);a.text(.54,.47,'Transfer F₁₂',fontsize=11,va='center');arrow(a,.5,.17,.5,.01);a.text(.55,.08,'Loss',fontsize=12);note(f,0,'State (kg/ha)\nFlux (kg/ha/day)',fs=12)
a=plain(f,1);card(a,.05,.69,.90,.20,r'$\dot N_1=I-F_{12}$',TEAL,18);card(a,.05,.40,.90,.20,r'$\dot N_2=F_{12}-L$',ORANGE,18);arrow(a,.5,.39,.5,.28);card(a,.04,.05,.92,.22,r'$\frac{d(N_1+N_2)}{dt}=I-L$',PURPLE,16);note(f,1,'Internal transfer cancels exactly',fs=12)
t=np.linspace(0,10,201);n1=10*np.exp(-.2*t);n2=20*(np.exp(-.1*t)-np.exp(-.2*t));a=plot(f,2,'Time (day)','State (kg/ha)');line(a,t,n1,TEAL,label='N₁');line(a,t,n2,ORANGE,ls='--',label='N₂');line(a,t,n1+n2,PURPLE,ls=':',label='Total');legend(a);note(f,2,'Illustrative I = 0; F₁₂ = 0.2 N₁\nL = 0.1 N₂; rates per day',fs=11);save(f,'F32')
# F33: fixed initial state, deterministic reference pseudo-observations on exponential decay.
f=base('F33',['Direct observations','Forward sensitivities','Estimate and audit']);t=np.linspace(0,8,201);tt=np.array([1,2,4,6,8]);k=.3;N0=10.;sig=.4;y=N0*np.exp(-k*tt);a=plot(f,0,'Time (day)','State (kg/ha)');line(a,t,N0*np.exp(-k*t));a.errorbar(tt,y,yerr=sig,fmt='D',color=ORANGE,capsize=3,ms=5,label='State observations');legend(a);note(f,0,'Synthetic reference values\nKnown observation SD = 0.4 kg/ha',fs=11)
a=plot(f,1,'Time (day)','Sensitivity (kg day/ha)');line(a,t,-N0*t*np.exp(-k*t),PURPLE);note(f,1,r'$\partial N/\partial k=-tN(t)$'+'\nFixed initial state; k in day⁻¹',fs=12)
a=plain(f,2);card(a,.05,.71,.90,.23,r'$Q=\frac{1}{2}\sum_i[(y_i-N_i)/\sigma_i]^2$',TEAL,15);arrow(a,.5,.70,.5,.61);card(a,.05,.39,.90,.21,'Minimize Q\nAudit solver and residuals',ORANGE);arrow(a,.5,.38,.5,.29);card(a,.05,.06,.90,.22,r'Local covariance $\approx (J^TWJ)^{-1}$'+'\nIndependent direct observations',PURPLE,11);note(f,2,'W = diag(1/σᵢ²); local approximation',fs=11);save(f,'F33')
# F34: supported execution vs specification, conceptual flow.
f=base('F34',['Neural ODE','Universal differential eq.','Validate']);a=plain(f,0);card(a,.04,.76,.92,.17,'State x, time t, input u',TEAL);arrow(a,.5,.75,.5,.64);card(a,.04,.43,.92,.20,r'$\dot x=NN(x,t,u)$',TEAL,17);arrow(a,.5,.42,.5,.31);card(a,.04,.08,.92,.22,'Integrate\nPredicted state trajectory',PURPLE);note(f,0,'Learn the derivative map',fs=12)
a=plain(f,1);card(a,.01,.73,.46,.20,'Known\nmechanism',TEAL);card(a,.53,.73,.46,.20,'Learned\ncorrection',ORANGE);arrow(a,.23,.72,.42,.48);arrow(a,.76,.72,.58,.48);card(a,.02,.26,.96,.20,r'$\dot x=f_{known}(x,t,u)+NN(x,t,u)$',PURPLE,12);arrow(a,.5,.25,.5,.15);card(a,.23,.01,.54,.13,'Integrate',PURPLE);note(f,1,'Supported adapters only\nGeneric route: dry-run specification',fs=11)
flow(f,2,['Hold out complete trajectories\nor future times','Use inputs available at\nforecast origin','Check physical constraints','Compare with\nmechanism-only baseline']);note(f,2,'Prediction is not mechanism proof',fs=11);save(f,'F34')
# F35: downward-positive depth z, conservative semidiscrete balance.
f=base('F35',['Layered soil column','PINN loss components','Water balance']);a=plain(f,0)
for j,col in enumerate(['#DCE9E8','#D2DFE3','#C3CFDB']):
 y=.73-j*.18;a.add_patch(Rectangle((.24,y-.18),.51,.18,facecolor=col,edgecolor=GRAY));a.text(.50,y-.09,f'Layer {j+1}',ha='center',va='center',fontsize=12)
arrow(a,.5,.99,.5,.73);a.text(.57,.86,'Top flux',fontsize=11);arrow(a,.5,.19,.5,.01);a.text(.57,.095,'Bottom flux',fontsize=11);arrow(a,.12,.73,.12,.19);a.text(.06,.46,'Depth z',rotation=90,ha='center',va='center',fontsize=11);note(f,0,'z positive downward; q positive down\nWater flux: length / time',fs=11)
a=plain(f,1);card(a,.03,.72,.94,.21,'Data loss\nObserved water content',TEAL);card(a,.03,.39,.94,.24,'Physics residual\nSemidiscretized Richards balance',ORANGE,11);card(a,.03,.06,.94,.22,'Initial and boundary conditions',PURPLE,11);note(f,1,'Weighted terms; inspect separately\nInverse hydraulic fitting: not executable',fs=11)
a=plain(f,2);card(a,.03,.69,.94,.22,r'$S=\sum_j\theta_j\Delta z_j$',TEAL,17);card(a,.03,.38,.94,.22,r'$\dot S=q_{top}-q_{bottom}$',ORANGE,15);card(a,.03,.06,.94,.23,r'$\Delta S=\int(q_{top}-q_{bottom})dt$'+'\nNo sinks in this illustration',PURPLE,12);note(f,2,'Check closure over depth and time\nθ dimensionless; S in length units',fs=11);save(f,'F35')
# F36: symbolic discovery, schematic candidates and Pareto ordering only.
f=base('F36',['Candidate equations','Loss versus complexity','Reintegrate and validate']);a=plain(f,0);card(a,.04,.74,.92,.18,'Learned correction g(x)',TEAL);arrow(a,.5,.73,.5,.61);card(a,.04,.30,.92,.29,'Candidate equations\n'+r'$a x,\quad a x^2,\quad a x/(b+x)$',PURPLE,14);note(f,0,'Candidate forms only\nCoefficients must carry valid units',fs=11)
a=plot(f,1,'Complexity','Loss',(0,1),(0,1));a.set_xticks([]);a.set_yticks([]);x=np.array([.17,.37,.56,.78]);z=np.array([.79,.47,.30,.23]);line(a,x,z,TEAL,marker='D',label='Pareto frontier');a.scatter([.40,.62,.82],[.74,.58,.47],marker='x',color=GRAY,s=70,label='Dominated');legend(a,'upper right');note(f,1,'Schematic ordering only\nNo fitted losses or performance',fs=12)
flow(f,2,['Check units and domain','Reintegrate full dynamics','Compare held-out trajectories','Test mechanism hypotheses\nwith new experiments']);note(f,2,'Derivative fit ≠ mechanism proof',fs=11);save(f,'F36')
# F37: bounded normalized schedules, analytic terminal response.
f=base('F37',['Bounded control input','Predicted state','Compare objectives']);schedules=np.array([[.2,.2,.2],[.8,.8,.8],[.2,.5,.8]]);dt=1.;rate=.5
def traj(u):
 x=[0.]
 for v in u:x.append(np.exp(-rate)*x[-1]+v*(1-np.exp(-rate))/rate)
 return np.array(x)
xs=np.array([traj(u) for u in schedules]);a=plot(f,0,'Time (normalized)','Control input',(0,3),(0,1.08));
for j,u in enumerate(schedules):a.stairs(u,np.arange(4),color=COL[j],lw=2,ls=['-','--',':'][j],label=f'Schedule {j+1}')
a.axhline(1,color=GRAY,ls='--');a.text(.1,1.01,'Upper bound',fontsize=10);legend(a,'center left');note(f,0,'Finite horizon; 0 ≤ u ≤ 1\nNormalized, not irrigation in mm',fs=11)
a=plot(f,1,'Time (normalized)','State');
for j,u in enumerate(schedules):
 t=np.linspace(0,3,181);i=np.minimum(t.astype(int),2);xx=np.exp(-rate*(t-i))*xs[j,i]+u[i]*(1-np.exp(-rate*(t-i)))/rate;line(a,t,xx,COL[j],ls=['-','--',':'][j]);a.scatter(3,xs[j,-1],color=COL[j],marker='D',s=35)
note(f,1,r'$\dot x=-0.5x+u,\ x(0)=0$'+'\nTerminal state x(3); verify bounds',fs=11)
a=plot(f,2,'Feasible schedule','Objective (relative)');values=xs[:,-1]-.45*schedules.sum(axis=1);a.bar([1,2,3],values,color=COL);a.set_xticks([1,2,3]);note(f,2,r'$x(3)-0.45\sum_j u_j\Delta t$'+'\nCompare only these candidates\nNo general constraint claim',fs=11);save(f,'F37')
# F38: conceptual common-fit response contrasts and covariance formula.
f=base('F38',['Common-fit curves','Contrast scales','Shared covariance']);x=np.linspace(0,5,200);A=2+3*(1-np.exp(-x));B=2+4*(1-np.exp(-.7*x));a=plot(f,0,'Time','Response (generic units)');line(a,x,A,TEAL,label='Treatment A');line(a,x,B,ORANGE,ls='--',label='Treatment B');legend(a,'lower right');note(f,0,'Illustrative curves from a\ncommon parameter structure',fs=11)
for j,(v,l,c) in enumerate([(B-A,'Difference B−A',TEAL),(B/A,'Ratio B/A',PURPLE)]):
 a=panel(f,1,[.41,.49-j*.22,.20,.14]);a.spines[['top','right']].set_visible(False);a.tick_params(labelsize=10);line(a,x,v,c);a.axhline(0 if j==0 else 1,color=GRAY,ls='--',lw=1);a.set_title(l+(' (response units)' if j==0 else ' (dimensionless)'),fontsize=10,pad=3);a.set_xlabel('Time' if j else '',fontsize=10)
note(f,1,'Ratio: nonzero reference\nLog ratio: both positive',y=.19,fs=11)
a=plain(f,2);card(a,.03,.67,.94,.24,'Shared covariance\n'+r'$\mathrm{Cov}(\hat A,\hat B)$',TEAL,14);arrow(a,.5,.66,.5,.54);card(a,.02,.27,.96,.26,r'$\mathrm{Var}(\hat B-\hat A)$'+'\n'+r'$=V_B+V_A-2C_{AB}$',PURPLE,15);note(f,2,'Delta method for log ratio\nDo not subtract CI endpoints',fs=11);save(f,'F38')
# F39: unadjusted single-claim TOST illustration and posterior ROPE.
f=base('F39',['TOST: equivalence','Inconclusive','Posterior ROPE']);
for j,(center,lo,hi) in enumerate([(0.05,-.4,.5),(.48,-.03,.99)]):
 a=plot(f,j,'Difference (generic units)','',(-1.5,1.5),(0,1));a.set_yticks([]);a.axvspan(-.75,.75,color=TEAL,alpha=.12);a.axvline(-.75,color=TEAL,ls='--');a.axvline(.75,color=TEAL,ls='--');a.errorbar(center,.5,xerr=[[center-lo],[hi-center]],fmt='D',color=COL[j],capsize=5,lw=2.5);a.text(0,.88,'Equivalence margins',ha='center',fontsize=11);note(f,j,'90% CI inside both margins\nSingle unadjusted TOST, α = 0.05' if j==0 else '90% CI crosses upper margin\nNo equivalence conclusion',fs=11)
a=plot(f,2,'Difference (generic units)','Posterior density');x=np.linspace(-1.5,1.5,301);dens=np.exp(-.5*((x-.12)/.45)**2)/(.45*np.sqrt(2*np.pi));line(a,x,dens,PURPLE);mask=np.abs(x)<=.75;a.fill_between(x[mask],dens[mask],color=TEAL,alpha=.35);a.axvline(-.75,ls='--',color=TEAL);a.axvline(.75,ls='--',color=TEAL);note(f,2,'ROPE mass is not a p-value\nRatio margins: compatible log scale',fs=11);f.text(.5,.128,'Family of claims: current Wald default Holm adjustment; schematic intervals are not adjusted.',ha='center',fontsize=10);save(f,'F39')
# F40: aligned derivative components, cancellation and descriptive reporting.
f=base('F40',['Component closure','Integrated contributions','Scientific report']);t=np.linspace(0,4,401);known=np.full_like(t,1.);neural=-.8*np.cos(np.pi*t/2);total=known+neural;a=plot(f,0,'Time','Derivative (state / time)');a.set_position([.11,.30,.20,.29]);line(a,t,known,TEAL,label='Known contribution');line(a,t,neural,ORANGE,ls='--',label='Neural correction');line(a,t,total,PURPLE,ls=':',label='Total derivative');a.axhline(0,color=GRAY,lw=.8);a.legend(loc='lower center',bbox_to_anchor=(.5,1.02),fontsize=10,frameon=False);note(f,0,'Aligned state/time keys and units\nComponent sum, not counterfactual',fs=11)
a=plot(f,1,'Neural correction','Integral (state units)');a.bar([0,1],[0,6.4/np.pi],color=[TEAL,ORANGE],width=.6);a.set_xticks([0,1],['Signed\nintegral','Absolute\nmagnitude']);a.tick_params(axis='x',labelsize=10);note(f,1,r'$\int g(t)dt$'+' versus '+r'$\int |g(t)|dt$'+'\nCancellation can hide large effects',fs=11)
flow(f,2,['Partition-specific errors','Compare matched seed runs','Record diagnostics\nand provenance','State limitations\nand uncertainty']);note(f,2,'No causal claim or seed-based CI',fs=11);save(f,'F40')
