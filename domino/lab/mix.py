# soundtrack for the lab videos: only real recordings, from sfx/bank/<type>/<event>_NN.wav (made by sfx/build.py). usage: mix.py events.json out.wav [type]
import json,sys,glob,subprocess,os,zlib,wave,numpy as np
from scipy.signal import butter,sosfilt
SR=48000;H=os.path.dirname(os.path.abspath(__file__));sys.path.insert(0,H+'/..' if not H.endswith('sfx') else H+'/../..');import sound;H=(H if H.endswith('sfx') else H+'/sfx')+'/bank/';FF=os.environ.get('FFMPEG','/opt/homebrew/bin/ffmpeg' if os.path.exists('/opt/homebrew/bin/ffmpeg') else 'ffmpeg')
raw=open(sys.argv[1],'rb').read();d=json.loads(raw);F=set(d.get('facts') or {});KEY=dict(merge='goal',double='target',floors='objects',war='colours',wall='brick',arena='players',race='racers',planets='worlds',galton='middle',pendulum='swings',field='dominoes',cut='slices',rings='mode')
T=sys.argv[3] if len(sys.argv)>3 else d.get('type') or next((t for t,k in KEY.items() if k in F),'');rg=np.random.default_rng(zlib.crc32(raw));LP=butter(2,1800,fs=SR,output='sos')
def rd(f):
  with wave.open(f) as w:x=np.frombuffer(w.readframes(w.getnframes()),np.int16).astype(np.float32)/32768
  return x,sosfilt(LP,x).astype(np.float32)
def bank(k):
  for t,q in((T,k),('common',k),('common','wood')):
    f=sorted(glob.glob(f'{H}{t}/{q}_*.wav')) if t else []
    if f:return [rd(x) for x in f]
B={k:bank(k) for k in {e['s'] for e in d['events']}};N=int((d['dur']+.2)*SR);M=np.zeros((2,N+SR*6),np.float32);bag={};picks=[]
def pick(k):            # goes through the whole bank in random order before any recording comes back
  b=bag.get(k)
  if not b:
    b=list(rg.permutation(len(B[k])))
    if len(b)>1 and b[-1]==bag.get((k,'last')):b.reverse()
  i=b.pop();bag[k]=b;bag[k,'last']=i;picks.append((k,i));return B[k][i]
def put(k,t,r,g,pan,hard):
  x,s=pick(k);i=int(t*SR);n=min(int((len(x)-1)/r),M.shape[1]-i)
  if n<=0 or i<0:return
  at=np.arange(n,dtype=np.float32)*r;j=at.astype(np.int32);f=at-j;z=x*hard+s*(1-hard);y=z[j]*(1-f)+z[j+1]*f;a=(pan+1)*np.pi/4   # soft hits are darker, as in life
  M[0,i:i+n]+=y*(g*np.cos(a));M[1,i:i+n]+=y*(g*np.sin(a))
TUNED={'note','ding'};LONG={'cheer','aww','horn'}
for e in d['events']:
  k,t,v,r,p=e['s'],e['t'],e['v'],min(4,max(.2,e['r'])),e['p'];hard=float(np.clip(.25+v*1.1,.3,1))
  if k=='motor':
    i=round(SR*t); u=np.arange(min(M.shape[1]-i,round(.21*SR)))/SR
    phase=2*np.pi*r*(65*u+6*u*u)
    M[:,i:i+len(u)]+=v*np.sin(np.pi*u/.21)**2*(.23*np.sin(phase)+.12*np.sin(phase*2)+.045*np.sin(phase*7)+.02*rg.normal(size=len(u)))
  elif k in TUNED:put(k,t,r,v,p,1)
  elif k in LONG:put(k,t,rg.uniform(.97,1.03),v,p,1)
  else:
    put(k,t,r*rg.uniform(.94,1.06),v*rg.uniform(.85,1.1),p,hard)
    if k=='shatter':
      for _ in range(int(5+v*9)):put('shatter',t+rg.exponential(.1),r*rg.uniform(.8,1.7),v*rg.uniform(.08,.3),rg.uniform(-.7,.7),1)
M=M[:,:N];M/=max(1,np.percentile(np.abs(M[:,::7]),99.9)*1.15);M=np.tanh(M)
ROOM=dict(tower=(1.5,.22),survive=(1.3,.2),floors=(1.2,.2),giant=(2.2,.2),quake=(1.0,.16),dam=(1.6,.2),cut=(.35,.1),fill=(.6,.14),scale=(1.0,.1),wall=(1.4,.18))
size,wet=ROOM.get(T,(.8,.15));HIT=[e['t'] for e in d['events'] if e['v']>.03];sound.finish(M,sys.argv[2],HIT,rg,size=size,wet=wet,picks=picks,report=sys.argv[1]+'.sound.json')
