# soundtrack for the lab videos: real recordings only (CC0). usage: mix.py events.json out.wav
import json,sys,glob,subprocess,os,numpy as np
from scipy.signal import butter,sosfilt
SR=48000;H=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))+'/sounds/';rg=np.random.default_rng(7);FF='/opt/homebrew/bin/ffmpeg' if os.path.exists('/opt/homebrew/bin/ffmpeg') else 'ffmpeg'
d=json.load(open(sys.argv[1]));need={e['s'] for e in d['events']}
def load(f):return np.frombuffer(subprocess.run([FF,'-v','error','-i',H+f,'-f','f32le','-ac','1','-ar',str(SR),'-'],capture_output=True).stdout,np.float32).copy()
nz=lambda x:x/(np.abs(x).max()+1e-9)
def filt(x,f,t='low'):return sosfilt(butter(2,min(f,SR*.45),t,fs=SR,output='sos'),x).astype(np.float32)
def hits(f,n=6,L=.8,gap=.25):
  x=load(f);e=np.convolve(np.abs(x),np.ones(480)/480,'same');top=e.max();o=[]
  for _ in range(n):
    p=int(e.argmax())
    if e[p]<top*.12:break
    a=max(0,p-700);s=x[a:a+int(L*SR)].copy();k=min(len(s),int(.35*len(s)));s[-k:]*=np.linspace(1,0,k)**2;o.append(nz(s));e[max(0,p-int(gap*SR)):p+int(gap*SR)]=0
  return o
def whole(f,L,fade=.8,a=0):x=load(f)[int(a*SR):int((a+L)*SR)];k=int(min(fade,L)*SR);x[-k:]*=np.linspace(1,0,k)[:len(x[-k:])];return nz(x)
wav=lambda k:[nz(load(os.path.relpath(f,H))) for f in sorted(glob.glob(H+k+'/*.wav'))]
def short(L,t):
  o=[]
  for s in L:s=s[:int(t*SR)].copy();s*=np.exp(-np.arange(len(s))/SR/(t*.35));o.append(nz(s))
  return o
wood=lambda:hits('wood_hit__218460.mp3',5,.5)+hits('wood_hit__676457.mp3',5,.5)
BANK=dict(clink=lambda:wav('clink'),glass=lambda:wav('clink'),coin=lambda:wav('coin'),plate=lambda:short(wav('plate'),1.1),tin=lambda:short(wav('plate'),.6),wood=wood,
  tok=lambda:short(wood(),.12),tick=lambda:[filt(s,900,'high') for s in short(wood(),.05)],stone=lambda:[nz(filt(s,1500)) for s in hits('thud__536766.mp3',3,.6)+hits('thud__813053.mp3',3,.6)+wood()],
  soft=lambda:[nz(filt(s,2600)) for s in short(wood()+hits('squish__500912.mp3',5,.3,.12),.16)],rubber=lambda:hits('duck_squeak__201285.mp3',4,.35)+hits('duck_squeak__685067.mp3',4,.35)+hits('ball_bounce__368175.mp3',4,.4)*2+hits('ball_bounce__514640.mp3',4,.4)*2,
  note=lambda:hits('xylophone__823182.mp3',1,1.2),pop=lambda:hits('bubbles__127539.mp3',6,.16,.1)+hits('bubbles__486885.mp3',6,.16,.1),boom=lambda:[nz(filt(s,1500)) for s in hits('fireworks__543540.mp3',4,2.0,.5)+hits('fireworks__774236.mp3',4,2.0,.5)],
  whoosh=lambda:[whole('whoosh__735062.mp3',1.2,.4),whole('whoosh__719636.mp3',1.2,.4)],cheer=lambda:[whole('crowd_cheer__678542.mp3',3.5,1.5)],aww=lambda:[whole('crowd_aww__124996.mp3',2,.8)],ding=lambda:hits('ding__237105.mp3',1,1.5),horn=lambda:[whole('race_start__398238.mp3',4,.5)],
  splash=lambda:hits('splash_big__316744.mp3',2,1.4),boing=lambda:hits('boing__537060.mp3',2,.5))
BANK['shatter']=BANK['clink'];B={k:(BANK[k]() or BANK['wood']()) for k in need}
N=int((d['dur']+.2)*SR);M=np.zeros((N+SR*6,2),np.float32);C={}
def put(x,t,r,g,pan=0):
  q=(id(x),round(float(r)*24)/24);y=C.get(q)
  if y is None:
    n=int(len(x)/q[1]) if q[1] else len(x);y=np.interp(np.arange(n)*q[1],np.arange(len(x)),x).astype(np.float32)
    if len(C)<600:C[q]=y
  i=int(t*SR);m=min(len(y),len(M)-i)
  if m<=0 or i<0:return
  a=(pan+1)*np.pi/4;M[i:i+m,0]+=y[:m]*g*np.cos(a);M[i:i+m,1]+=y[:m]*g*np.sin(a)
pk=lambda k:B[k][rg.integers(len(B[k]))]
for e in d['events']:
  k,t,v,r,p=e['s'],e['t'],e['v'],max(.2,e['r']),e['p']
  if k=='note':
    x=B[k][0];n=int(len(x)/r);y=np.interp(np.arange(n)*r,np.arange(len(x)),x).astype(np.float32);i=int(t*SR);m=min(n,len(M)-i);a=(p+1)*np.pi/4;M[i:i+m,0]+=y[:m]*v*np.cos(a);M[i:i+m,1]+=y[:m]*v*np.sin(a)
  elif k=='shatter':
    for q in range(int(9+v*12)):put(pk(k),t+rg.exponential(.09)*(q>1),r*rg.uniform(.7,1.8),v*rg.uniform(.15,.55),rg.uniform(-.7,.7))
  else:put(pk(k) if k!='horn' else B[k][0],t,r,v,p)
M=M[:N];M=np.tanh(M*1.05);f=min(N,int(.25*SR));M[-f:]*=np.linspace(1,0,f)[:,None]
subprocess.run([FF,'-y','-v','error','-f','f32le','-ac','2','-ar',str(SR),'-i','-',sys.argv[2]],input=M.astype(np.float32).tobytes(),check=True)
