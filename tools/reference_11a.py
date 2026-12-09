"""Independent arithmetic from the 04B registered equations; does not run R."""
from pathlib import Path
import csv,json,math
import numpy as np
from scipy.special import expit
from scipy.optimize import brentq
root=Path(__file__).resolve().parents[1]
rows=json.loads((root/'inst/metadata/models_04B/04B_model_contracts.json').read_text())
func={'exp':np.exp,'log':np.log,'sqrt':np.sqrt,'abs':np.abs,'pmax':np.maximum,'pmin':np.minimum,'ifelse':np.where,'expm1':np.expm1,'log1p':np.log1p,'plogis':expit}
checks=[]; refs=[]
def pred(r,v,x):
 with np.errstate(all='ignore'):
  return float(eval(r['canonical_rhs'].replace('^','**').replace('stats::',''),{'__builtins__':{}},{**func,**v,'x':np.float64(x)}))
def ck(m,name,a,b,atol=1e-9,rtol=1e-9):
 ok=bool(np.isfinite(a) and np.isfinite(b) and np.isclose(a,b,atol=atol,rtol=rtol));checks.append([m,name,a,b,'PASS' if ok else 'FAIL']);return ok
for r in rows:
 m=r['model'];v=dict(zip(r['parameters'],r['anchor'])); A=v.get('Asym'); k=v.get('k'); s=v.get('scal'); t=v.get('xmid'); n=v.get('nu'); L=math.log(2)
 # Characteristic locations, with independent checks by evaluating canonical curve.
 points={}
 if m=='logistic':points={'half_response':(t,A/2),'inflection':(t,A/2)}
 elif m=='gompertz':points={'inflection':(t,A/math.e),'half_response':(t-math.log(L)/k,A/2)}
 elif m=='richards':points={'inflection':(t-s*math.log(n),A*(1+n)**(-1/n)),'half_response':(t-s*math.log(math.expm1(n*L)),A/2)}
 elif m=='chapman_richards':
  z=v['m'];points={'half_response':(-math.log(1-2**(-1/z))/k,A/2),'inflection':(math.log(z)/k,A*(1-1/z)**z)}
 elif m=='mitscherlich':points={'zero_dose':(0,A-v['delta']),'half_increment':(L/k,A-v['delta']/2)}
 elif m=='michaelis_menten':points={'half_saturation':(v['Km'],v['Vmax']/2)}
 elif m=='hill':points={'half_increment':(v['EC50'],(v['top']+v['bottom'])/2)}
 elif m=='monomolecular':points={'zero_origin':(0,v['y0']),'half_increment':(L/k,(A+v['y0'])/2)}
 elif m=='power':points={'unit_predictor':(1,v['a'])}
 elif m=='linear_plateau':points={'plateau_onset':(v['breakpoint'],v['intercept']+v['slope']*v['breakpoint'])}
 elif m=='quadratic_plateau':points={'plateau_onset':(-v['b1']/(2*v['b2']),v['b0']-v['b1']**2/(4*v['b2']))}
 elif m in ('rectangular_hyperbola','nonrectangular_hyperbola'):
  theta=v.get('theta',0);points={'zero_light':(0,-v['Rd']),'half_gross_saturation':(v['Amax']*(1-theta/2)/v['alpha'],v['Amax']/2-v['Rd'])}
 elif m=='gaussian_peak':points={'peak':(v['mu'],v['baseline']+v['amplitude']),'half_height_left':(v['mu']-v['sigma']*math.sqrt(2*L),v['baseline']+v['amplitude']/2),'half_height_right':(v['mu']+v['sigma']*math.sqrt(2*L),v['baseline']+v['amplitude']/2)}
 elif m=='weibull_growth':
  z=v['shape'];points={'characteristic_scale':(s,A*(1-math.exp(-1))),'half_response':(s*L**(1/z),A/2),'inflection':(s*((z-1)/z)**(1/z),A*(1-math.exp(-(z-1)/z)))}
 elif m=='von_bertalanffy':
  b=v['b'];points={'zero_origin':(math.log(b)/k,0),'inflection':(math.log(3*b)/k,A*(2/3)**3),'half_response':(math.log(b/(1-2**(-1/3)))/k,A/2)}
 elif m=='emax':points={'half_increment':(v['EC50'],v['E0']+v['Emax']/2)}
 elif m=='exponential_decay':points={'half_excess':(L/k,v['plateau']+v['amplitude']/2)}
 elif m=='langmuir':points={'half_saturation':(1/v['K'],v['qmax']/2)}
 elif m=='freundlich':points={'unit_concentration':(1,v['Kf'])}
 elif m=='van_genuchten':points={'characteristic_suction_magnitude':(1/v['alpha'],v['theta_r']+(v['theta_s']-v['theta_r'])*2**(-(1-1/v['n'])))}
 elif m=='log_logistic4':points={'half_response':(v['EC50'],(v['top']+v['bottom'])/2)}
 elif m=='substrate_inhibition':
  q=math.sqrt(v['Km']*v['Ki']);points={'peak':(q,v['Vmax']/(1+2*math.sqrt(v['Km']/v['Ki'])))}
 elif m=='brain_cousens':points={'nominal_location':(v['EC50'],(v['bottom']+v['top']+v['f']*v['EC50'])/2)}
 assert points
 for name,(x,y) in points.items():
  ck(m,name,pred(r,v,x),y);refs.append([m,name,x,y])
  if name=='inflection':
   h=1e-3;curv=(pred(r,v,x+h)-2*pred(r,v,x)+pred(r,v,x-h))/h**2
   ck(m,'numeric curvature at inflection',curv,0,atol=2e-6)
  if name=='peak':
   h=1e-4;ck(m,'numeric slope at peak',(pred(r,v,x+h)-pred(r,v,x-h))/(2*h),0,atol=1e-7)
 # Independent root check when a half response has a monotone neighborhood.
 if m in ('rectangular_hyperbola','nonrectangular_hyperbola'):
  x,y=points['half_gross_saturation'];ck(m,'numerical half-gross root',brentq(lambda u:pred(r,v,u)-y,0,1e5),x)
base=root/'inst/metadata/validation_11A'
for fn,head,data in [('11A_reference_checks.csv',['model','check','actual','expected','status'],checks),('11A_landmarks.csv',['model','characteristic','predictor','response'],refs)]:
 with (base/fn).open('w',newline='') as f:w=csv.writer(f);w.writerow(head);w.writerows(data)
print(f'{sum(c[-1]=="PASS" for c in checks)}/{len(checks)} independent checks; {len(refs)} landmarks across {len(rows)} models')
assert all(c[-1]=='PASS' for c in checks)
