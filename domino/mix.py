# builds the soundtrack from real recordings only (CC0, see sounds/ and credits). usage: mix.py events.json out.wav
import json,sys,glob,subprocess,numpy as np,os
from scipy.signal import butter,sosfilt
import sound
SR=48000;H=os.path.dirname(os.path.abspath(__file__))+'/sounds/';rg=np.random.default_rng(5)
def load(f):return np.frombuffer(subprocess.run([os.environ.get('FFMPEG','/opt/homebrew/bin/ffmpeg' if os.path.exists('/opt/homebrew/bin/ffmpeg') else 'ffmpeg'),'-v','error','-i',f,'-f','f32le','-ac','1','-ar',str(SR),'-'],capture_output=True).stdout,np.float32).copy()
def nz(x):return x/(np.abs(x).max()+1e-9)
def hits(x,n=6,L=1.6,gap=.25):   # cut single hits out of a longer recording
  e=np.convolve(np.abs(x),np.ones(480)/480,'same');o=[]
  e=e.copy()
  for _ in range(n):
    p=int(e.argmax())
    if e[p]<=1e-4:break
    a=max(0,p-900);s=x[a:a+int(L*SR)].copy();k=min(len(s),4800);s[-k:]*=np.linspace(1,0,k);o.append(nz(s));e[max(0,p-int(gap*SR)):p+int(gap*SR)]=0
  return o
B={k:[nz(load(f)) for f in sorted(glob.glob(H+k+'/*.wav'))] for k in('plate','coin','clink','ring')}
B['wood']=sum([hits(load(H+f),5,.5) for f in('wood_hit__218460.mp3','wood_hit__676457.mp3')],[])
B['boom']=sum([hits(load(H+f),5,2.2,.5) for f in('fireworks__543540.mp3','fireworks__774236.mp3','fireworks__325667.mp3')],[])
def filt(x,f,t='low'):return sosfilt(butter(2,min(f,SR*.45),t,fs=SR,output='sos'),x)
d=json.load(open(sys.argv[1]));N=int((d['dur']+.2)*SR);M=np.zeros((N+SR*12,2))
def put(x,t,rate,g,pan=0,lp=None,fade=None):
  n=int(len(x)/rate);y=np.interp(np.arange(n)*rate,np.arange(len(x)),x)
  if lp:y=filt(y,lp)
  if fade:y=y*np.exp(-np.arange(n)/SR/fade)
  i=int(t*SR);m=min(n,len(M)-i)
  if m<=0:return
  a=(pan+1)*np.pi/4;M[i:i+m,0]+=y[:m]*g*np.cos(a);M[i:i+m,1]+=y[:m]*g*np.sin(a)
pick=lambda k:B[k][rg.integers(len(B[k]))]
MAT=dict(wood='wood',metal='plate',glass='clink',stone='stone')
for e in d['events']:
  t,h,m=e['t'],e['h'],MAT.get(e.get('snd'),'stone');big=np.clip(np.log10(h/.05)/np.log10(828/.05),0,1);hard=1 if e['kind']=='hit' else 1.15
  if h<1:
    g=(.28+.35*big)*hard;r=np.clip((.12/h)**.28,.6,1.7);put(pick(m if m!='stone' else 'wood'),t,r*rg.uniform(.95,1.05),g)
    if h>.2:put(pick('wood'),t+.004,.55,g*.6,lp=1200)
  else:
    r=np.clip(h**-.2,.2,1);g=(.42+.5*big)*hard
    if m=='plate':put(pick('plate'),t,r*rg.uniform(.9,1.1),g*.75,fade=.5+big*.9);put(pick('plate'),t+.03,r*.7,g*.5,-.3,3000,fade=.5+big*.7)
    else:put(pick('wood'),t,r*.6,g*.8,lp=2500);put(pick('plate'),t+.01,r*.5,g*.3,.2,900,fade=.5)
    put(pick('boom'),t,np.clip(1.05*h**-.2,.28,.9),g*(.35+.75*big),lp=600+1800*(1-big),fade=.8+2.5*big)
    if h>8:   # debris: many small real hits thinning out
      T=.8+4.5*big**2
      for _ in range(int(20+170*big**2)):
        dt=rg.exponential(T*.4);k=pick('wood' if m!='plate' or rg.random()<.4 else 'plate');put(k[:int(.6*SR)],t+dt,rg.uniform(.28,.8),g*.16*np.exp(-dt/T)*rg.uniform(.3,1),rg.uniform(-.8,.8),rg.uniform(500,3500),.35)
    if h>80:put(B['ring'][0],t,.3,g*.12,lp=420,fade=.9)
M=M[:N];M=np.tanh(M*1.1);sound.finish(M.T,sys.argv[2],[e['t'] for e in d['events']],rg,size=1.1,wet=.12,swell=1.25,bed=-41,report=sys.argv[1]+'.sound.json',fade=.6)
