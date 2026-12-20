# cuts real CC0 recordings into one bank per video type: bank/<type>/<event>_NN.wav. usage: build.py
# a line = event: [(source id, how many hits, seconds, decay or 0, low cut, high cut), ...]. A source that is not on disk yet is skipped.
import os,glob,json,shutil,subprocess,wave,numpy as np
from scipy.signal import butter,sosfilt
D=os.path.dirname(os.path.abspath(__file__));V=os.path.abspath(D+'/../../..');SR=48000
SRC={}
for p in glob.glob(V+'/kids-ep1/audio/sfx/*.mp3')+glob.glob(V+'/plate-asmr/audio/raw/*.mp3')+glob.glob(D+'/raw/*.mp3'):SRC[int(os.path.basename(p)[:-4].split('__')[-1])]=p
def h(i,n=8,L=.5,d=0,lo=0,hi=0):return (i,n,L,d,lo,hi)
GLASS=[h(574882,10,1.4),h(575211,10,1.4),h(540451,3,1.1),h(784151,3,1.1)];CLINK=[h(565725,30,.6)];BALLS=[h(245397,24,.25),h(539854,1,.23)];XYLO=[h(374705,1,1.5,.6)]
HAMMER=[h(566041,12,.5,.2)];WOOD=[h(521010,14,.3,.12),h(530437,14,.3,.12),h(218460,2,.28),h(676457,2,.19)];COIN=[h(475087,30,.7),h(567478,10,.7),h(533777,4,.6)];TIN=[h(269340,30,.6,.22),h(238897,20,.5,.2)];SHEET=[h(652453,24,1.1,.4),h(492177,5,1.1,.4),h(262516,1,1)]
CONC=[h(716255,24,.4,.15),h(514640,1,.35,.15),h(676457,2,.19,0,0,1500)];DUCK=[h(201285,8,.35),h(403507,8,.35),h(685067,2,.35)];SOFT=[h(500912,5,.3,.1,0,3500),h(181918,12,.25,.1,0,3500)]
POP=[h(266981,1,.3),h(415125,1,.3),h(458398,1,.3)];PLOP=[h(792925,1,.3),h(718503,1,.5),h(841834,1,.35)];CHEER=[h(678542,-3,3.5),h(852097,-2,3.5)];BOOM=[h(543540,3,2,0,0,2200),h(774236,3,2,0,0,2200),h(325667,2,2.4,0,0,2200)]
CANNON=[h(162455,1,2.7),h(127845,2,3.0)];SWISH=[h(719636,1,.55)];SPLASH=[h(316744,1,1.6),h(469608,1,1.9),h(676380,1,1.9)]
COMMON=dict(wood=WOOD,tok=WOOD,tick=[h(676457,2,.06,.02,900),h(218460,2,.06,.02,900),h(521010,12,.06,.02,900)],stone=CONC,tin=TIN,plate=SHEET,coin=COIN,clink=BALLS,glass=CLINK,shatter=GLASS,soft=SOFT,rubber=DUCK,pop=POP,whoosh=SWISH,boom=BOOM,cheer=CHEER,aww=[h(124996,-1,1.9),h(547589,-1,1.1)],ding=[h(614832,1,1.4),h(531029,1,.8)],note=[h(614832,1,1.4)],horn=[h(538422,1,.53)],splash=SPLASH,boing=[h(540276,1,.7),h(472478,2,.5)])
BANK=dict(common=COMMON,
 merge=dict(clink=BALLS+HAMMER,note=XYLO,pop=PLOP+POP),
 double=dict(clink=BALLS,whoosh=SWISH),
 floors=dict(glass=CLINK,shatter=GLASS),
 rings=dict(note=[h(614832,1,1.4)],pop=POP,boom=BOOM),
 pendulum=dict(note=[h(421829,1,2.5,1.1)]),
 war=dict(tok=[h(676457,2,.12,.05),h(218460,2,.12,.05),h(530437,12,.12,.05)]+BALLS,pop=POP),
 wall=dict(boom=CANNON,plate=SHEET,glass=CLINK+GLASS),
 galton=dict(clink=BALLS),
 race=dict(clink=BALLS+CLINK),
 planets=dict(boom=BOOM),
 arena=dict(boom=BOOM,splash=SPLASH),
 field=dict(tick=[h(676457,2,.06,.02,900),h(218460,2,.06,.02,900),h(521010,12,.06,.02,900)]),
 cut=dict(soft=SOFT,glass=CLINK,tok=WOOD))
ALT=dict(clink=HAMMER,glass=HAMMER,shatter=HAMMER+COIN,boom=BOOM,note=[h(383630,1,1.6,.6)])   # real stand-ins while the better recording is not on disk
C={}
def load(i):
  if i not in C:C[i]=np.frombuffer(subprocess.run(['ffmpeg','-v','error','-i',SRC[i],'-f','f32le','-ac','1','-ar',str(SR),'-'],capture_output=True,check=True).stdout,np.float32).copy()
  return C[i]
def cut(i,n,L,d,lo,hi):
  x=load(i);o=[];N=int(L*SR)
  if n<0:o=[x[a:a+N].copy() for a in np.linspace(0,max(0,len(x)-N),-n).astype(int)]
  else:
    e=np.convolve(np.abs(x),np.ones(240)/240,'same');top=e.max()
    for _ in range(n):
      p=int(e.argmax())
      if e[p]<top*.06:break
      a=p
      while a>0 and p-a<SR//20 and e[a]>e[p]*.08:a-=48      # walk back to where the hit starts
      o.append(x[max(0,a-96):a-96+N].copy() if a>96 else x[:N].copy());e[max(0,p-int(.12*SR)):p+int(max(.12,L*.5)*SR)]=0
  r=[]
  for s in o:
    if len(s)<480:continue
    if lo:s=sosfilt(butter(2,lo,'high',fs=SR,output='sos'),s)
    if hi:s=sosfilt(butter(2,hi,'low',fs=SR,output='sos'),s)
    if d:s=s*np.exp(-np.arange(len(s))/SR/d)
    k=int(len(s)*.3);s[-k:]*=np.linspace(1,0,k)**2;s[:48]*=np.linspace(0,1,48);r.append(s/(np.abs(s).max()+1e-9)*.97)
  return r
T=D+'/bank.new';shutil.rmtree(T,ignore_errors=True);used=set();miss=set()
for t,b in BANK.items():
  os.makedirs(f'{T}/{t}')
  for k,src in b.items():
    n=0
    if not any(q[0] in SRC for q in src):miss|={q[0] for q in src};src=ALT.get(k,WOOD)
    for q in src:
      if q[0] not in SRC:miss.add(q[0]);continue
      used.add(q[0])
      for s in cut(*q):
        with wave.open(f'{T}/{t}/{k}_{n:02d}.wav','wb') as w:w.setnchannels(1);w.setsampwidth(2);w.setframerate(SR);w.writeframes((s*32767).astype(np.int16).tobytes())
        n+=1
    if n<3:print('few',t,k,n)
cr={}
for r in json.load(open(V+'/kids-ep1/audio/sfx_credits.json')).values():
  for x in r:cr[x['id']]=dict(id=x['id'],title=x['title'],license=x['license'],url=x['url'])
for f in (V+'/plate-asmr/audio/raw/meta.json',D+'/raw/meta.json'):
  if os.path.exists(f):
    for x in json.load(open(f)):cr[x['id']]={k:x[k] for k in('id','title','license','url')}
json.dump([cr.get(i,dict(id=i,license='UNKNOWN')) for i in sorted(used)],open(T+'/credits.json','w'),indent=1)
bad=[i for i in used if cr.get(i,{}).get('license') not in('CC0','Creative Commons 0')]
B=D+'/bank';shutil.rmtree(B+'.old',ignore_errors=True)
if os.path.exists(B):os.rename(B,B+'.old')
os.rename(T,B);shutil.rmtree(B+'.old',ignore_errors=True);print('sources',len(used),'not CC0',bad,'missing',sorted(miss))
