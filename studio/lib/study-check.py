"""Scan the encoded stream in stage-sized windows, with bounded memory."""
import sys,subprocess,json,numpy as np
file,report,seconds,ff=sys.argv[1:]
s=float(seconds)
data=json.load(open(report))
def pipe(*args):
 return subprocess.Popen([ff,'-v','error','-i',file,*args,'-'],stdout=subprocess.PIPE)
v=pipe('-vf','fps=12,scale=96:96','-pix_fmt','gray','-f','rawvideo')
a=pipe('-ar','12000','-ac','1','-f','f32le')
warnings=[]
motion=[]
hits=miss=0
for i,step in enumerate(data['facts']['steps']):
 x=np.frombuffer(v.stdout.read(round(12*s)*96*96),np.uint8).reshape(-1,96,96).astype('i2')
 y=np.frombuffer(a.stdout.read(round(12000*s)*4),'<f4')
 if len(x)<2 or len(y)<100: raise ValueError('Incomplete media')
 activity=np.count_nonzero(abs(np.diff(x,axis=0))>6,axis=(1,2))
 moving=int((activity>4).sum())
 motion.append(moving)
 if moving<3: warnings.append('Frozen '+step['label'])
 for e in data['events']:
  offset=e['t']-i*s
  if not (0<=offset<s-.09) or e['v']<.12 or e['s']=='motor':continue
  hits+=1
  j=round(offset*12000)
  if np.max(abs(y[max(0,j-400):j+1080]),initial=0.)<.003: miss+=1
if miss>max(1,hits*.05): warnings.append('Missing impact audio')
for child in [v,a]:
 child.stdout.read()
 if child.wait():raise ValueError('Decode error')
print(json.dumps(dict(motion=motion,hits=hits,quiet=miss,warnings=warnings)))
