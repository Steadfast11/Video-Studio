# Shared by every video type: room, moving air, ducking, loudness (-14 LUFS) and a sound check. Only real recordings go in (CC0, domino/sounds).
# As a program: sound.py in.wav out.wav [report.json]   finishes a soundtrack that another engine made (plate videos).
import sys,os,json,re,subprocess,numpy as np
from scipy.signal import butter,sosfilt,fftconvolve
SR=48000;H=os.path.dirname(os.path.abspath(__file__))+'/sounds/';FF=os.environ.get('FFMPEG','/opt/homebrew/bin/ffmpeg' if os.path.exists('/opt/homebrew/bin/ffmpeg') else 'ffmpeg')
db=lambda x:20*np.log10(max(1e-9,x));lin=lambda d:10**(d/20)
def read(f,ch=1):
  x=np.frombuffer(subprocess.run([FF,'-v','error','-i',f,'-f','f32le','-ac',str(ch),'-ar',str(SR),'-'],capture_output=True,check=True).stdout,np.float32);return x.copy() if ch==1 else x.reshape(-1,ch).T.copy()
def filt(x,f,t='low'):return sosfilt(butter(2,f,t,fs=SR,output='sos'),x).astype(np.float32)
def grains(src,n,rg,L,rate):   # a long even sound out of a short recording: random pieces, slowed down, faded into each other
  w=int(L*SR);h=w//2;o=np.zeros(n+w*2,np.float32);win=np.hanning(w).astype(np.float32);m=int(w*rate)+2
  if len(src)<m+10:src=np.tile(src,m//len(src)+2)
  for a in range(0,n+w,h):s=rg.integers(0,len(src)-m);g=np.interp(np.arange(w)*rate,np.arange(m),src[s:s+m]);g=g/(np.sqrt(np.mean(g*g))+1e-4)*win;k=min(w,len(o)-a);o[a:a+k]+=g[:k]
  o=o[h:h+n];return o/(np.sqrt(np.mean(o*o))+1e-9)
def onsets(M):   # where the hits are, from the sound itself
  e=np.abs(M).max(0);k=SR//100;e=e[:len(e)//k*k].reshape(-1,k).max(1);o=[];last=-99
  for i in range(len(e)):
    if e[i]>.05 and e[i]>2.2*(e[max(0,i-4):i].max() if i else 0)+.01 and i-last>8:o.append(i/100);last=i
  return o
_c={}
def clip(f):
  if f not in _c:_c[f]=read(H+f)
  return _c[f]
def room(M,size,wet,rg):   # the tail of a room, made from a real clapping crowd
  c=clip('applause__777709.mp3');n=int(size*1.6*SR);o=[]
  for ch in (0,1):
    a=rg.integers(0,len(c)-n-1);ir=filt(filt(c[a:a+n],180,'high'),5200)*np.exp(-np.arange(n)/SR/(size*.32));ir[:int(.012*SR)]=0;ir/=np.sqrt((ir**2).sum())+1e-9;o.append(fftconvolve(M[ch],ir)[:M.shape[1]]*wet)
  return M+np.array(o,np.float32)
def air(n,hits,rg,swell=1.0,bed=-43):   # quiet wind all the time; it grows while something big is on its way, and drops when it lands. No dead silence.
  W=filt(filt(grains(clip('applause__777709.mp3'),n,rg,1.6,.22),70,'high'),420);W/=np.sqrt(np.mean(W*W))+1e-9
  w=clip('whoosh__719636.mp3');e=np.convolve(np.abs(w),np.ones(960)/960,'same');w=w[e>e.max()*.3];S=filt(grains(w,n,rg,.4,.4),1300);S/=np.sqrt(np.mean(S*S))+1e-9;env=np.zeros(n,np.float32);T=[0]+sorted(h for h in hits if h*SR<n)
  for a,b in zip(T,T[1:]):
    g=b-a
    if g<.9:continue
    i,j=int((a+min(.5,g*.25))*SR),int(b*SR);u=np.linspace(0,1,max(1,j-i));env[i:j]=np.maximum(env[i:j],u**1.6*min(1,.45+g*.12));k=min(n,j+SR//7);env[j:k]=np.maximum(env[j:k],np.linspace(env[j-1],0,k-j))
  y=W*lin(bed)*(1+env*2.2)+S*lin(-29)*env*swell;p=.35*np.sin(np.arange(n)/SR*.5);a=(p+1)*np.pi/4;return np.array([y*np.cos(a),y*np.sin(a)],np.float32)*1.41
def lufs(M):
  e=subprocess.run([FF,'-hide_banner','-f','f32le','-ac','2','-ar',str(SR),'-i','-','-af','ebur128=peak=true','-f','null','-'],input=M.T.astype(np.float32).tobytes(),capture_output=True).stderr.decode();s=e[e.rfind('Summary'):]
  return float(re.search(r'I:\s+(-?[\d.]+|-inf)',s)[1]),float(re.search(r'Peak:\s+(-?[\d.]+|-inf)',s)[1])
def limit(M,top=.80):   # looks 4 ms ahead, so hits are lowered and not cut
  from scipy.ndimage import maximum_filter1d,uniform_filter1d
  p=np.abs(M).max(0);w=int(.004*SR)*2+1;g=np.minimum(1,top/np.maximum(maximum_filter1d(p,w),1e-9));return M*uniform_filter1d(g,w//2)
def check(M,hits,picks=None):   # things a person would hear: cut tops, holes, the same recording again and again
  k=SR//10;n=M.shape[1]//k;r=np.sqrt((M[:,:n*k]**2).mean(0).reshape(n,k).mean(1));q=r<lin(-50);gaps=[];a=None
  for i,x in enumerate(list(q)+[False]):
    if x and a is None:a=i
    if not x and a is not None:
      if i-a>10:gaps.append([a/10,i/10])
      a=None
  h=[0]+sorted(hits)+[M.shape[1]/SR];far=max(((b-a,a,b) for a,b in zip(h,h[1:])),default=(0,0,0));c=int((np.abs(M)>=.999).sum());w=[]
  if c>20:w.append(f'clipping: {c} samples')
  if gaps:w.append('silence: '+', '.join(f'{a:.1f}-{b:.1f} s' for a,b in gaps))
  if far[0]>8:w.append(f'nothing happens from {far[1]:.1f} to {far[2]:.1f} s')
  rep=0
  if picks:
    run=1
    for a,b in zip(picks,picks[1:]):run=run+1 if a==b else 1;rep=max(rep,run)
    if rep>4:w.append(f'the same recording {rep} times in a row')
  I,P=lufs(M);return dict(lufs=I,peak=P,clipped=c,gaps=gaps,longest=[round(float(x),1) for x in far],repeat=rep,hits=len(hits),warnings=w)
def finish(M,out,hits,rg,size=.7,wet=.16,swell=1.0,bed=-43,target=-14.0,picks=None,report=None,fade=.35):
  M=M.astype(np.float32)
  if wet:M=room(M,size,wet,rg)
  I,_=lufs(M)
  if I<-69:I=-40
  M=limit(M*lin(np.clip(target-I,-40,34)));A=air(M.shape[1],hits,rg,swell,bed);from_=np.abs(M).max(0);k=SR//50;e=np.sqrt(np.convolve(from_[::k]**2,np.ones(10)/10,'same'));duck=1/(1+6*np.interp(np.arange(M.shape[1]),np.arange(len(e))*k,e));M=M+A*duck
  for _ in range(4):
    I,P=lufs(M)
    if abs(I-target)<.25:break
    M=limit(M*lin(np.clip(target-I,-12,12)))
  M=limit(M);f=min(M.shape[1],int(fade*SR));M[:,-f:]*=np.linspace(1,.0,f,dtype=np.float32);q=check(M,hits,picks)
  if report:json.dump(q,open(report,'w'))
  subprocess.run([FF,'-y','-v','error','-f','f32le','-ac','2','-ar',str(SR),'-i','-','-c:a','pcm_s24le',out],input=M.T.astype(np.float32).tobytes(),check=True);print('@'+json.dumps(dict(stage='soundcheck',**q)));return q
if __name__=='__main__':
  M=read(sys.argv[1],2);finish(M,sys.argv[2],onsets(M),np.random.default_rng(int(abs(M[0,:SR*3]).sum()*1e3)%2**32),size=.5,wet=.10,swell=.8,report=sys.argv[3] if len(sys.argv)>3 else None)
