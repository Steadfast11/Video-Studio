# Three thumbnails from real frames: A = the best moment with big words, B = another moment, close, other words, C = a wide, brighter one.
import os,json,subprocess,tempfile,numpy as np
from PIL import Image,ImageDraw,ImageFont,ImageEnhance,ImageFilter
J=json.loads(os.environ['JOB']);FF=os.environ.get('FFMPEG','/opt/homebrew/bin/ffmpeg' if os.path.exists('/opt/homebrew/bin/ffmpeg') else 'ffmpeg');W,H=(1080,1920) if J['tall'] else (1280,720);FONT=next((f for f in(os.environ.get('STUDIO_FONT',''),os.path.join(os.environ.get('WINDIR','C:/Windows'),'Fonts','impact.ttf'),os.path.join(os.environ.get('WINDIR','C:/Windows'),'Fonts','arialbd.ttf'),'/System/Library/Fonts/Supplemental/Impact.ttf','/System/Library/Fonts/Avenir Next Condensed.ttc','/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf') if os.path.exists(f)),None)
def grab(t):
  f=tempfile.mktemp(suffix='.jpg');subprocess.run([FF,'-y','-v','error','-ss',f'{max(0,t):.2f}','-i',J['video'],'-frames:v','1','-q:v','2',f],check=True);im=Image.open(f).convert('RGB');im.load();os.remove(f);return im
def look(im):   # how much there is to see
  a=np.asarray(im.resize((160,90 if im.width>im.height else 284)),np.float32)/255;g=a.mean(2);sat=(a.max(2)-a.min(2)).mean();edge=np.abs(np.diff(g,axis=0)).mean()+np.abs(np.diff(g,axis=1)).mean();m=g.mean();return sat*1.6+edge*5+g.std()*1.5-(abs(m-.5)-.3 if abs(m-.5)>.3 else 0)*3
def busy(im):   # where the detail is, 0..1
  a=np.asarray(im.convert('L').resize((96,96)).filter(ImageFilter.GaussianBlur(1)),np.float32);c=np.asarray(im.resize((96,96)).convert('HSV'),np.float32)[...,1];e=np.abs(np.gradient(a)[0])+np.abs(np.gradient(a)[1])+c*.06;e[:8]=e[-8:]=0;e=e**1.5;s=e.sum()+1e-6;y,x=np.mgrid[0:96,0:96];return float((x*e).sum()/s/96),float((y*e).sum()/s/96)
C=[]
for s in J['stills']:
  im=Image.open(s['f']).convert('RGB');C.append(dict(im=im,t=s['t'],y=s['y']+(.25 if s['k'] in('burst','fall','win','twist','full') else 0),v=look(im)))
if len(C)<3:
  T=sorted({round(m['t']+.3,1) for m in J['marks'] if m['y']>=.5}|{round(J['dur']*p,1) for p in(.03,.3,.45,.6,.72,.85)})
  for t in T[:12]:
    if t<J['dur']-.2:im=grab(t);C.append(dict(im=im,t=t,y=.5,v=look(im)))
for c in C:c['s']=c['v']+c['y']*.35
C.sort(key=lambda c:-c['s']);P=[C[0]]
for c in C[1:]:   # different moments
  if len(P)<3 and all(abs(c['t']-p['t'])>J['dur']*.08 for p in P):P.append(c)
for c in C:
  if len(P)<3:P.append(c)
def fit(im,z,cx,cy):
  r=W/H;w,h=im.size;cw,ch=(w,w/r) if w/h<r else (h*r,h);cw/=z;ch/=z;x=min(max(0,cx*w-cw/2),w-cw);y=min(max(0,cy*h-ch/2),h-ch);return im.crop((int(x),int(y),int(x+cw),int(y+ch))).resize((W,H),Image.LANCZOS)
def grade(im,c=1.14,s=1.28,b=1.04):
  im=ImageEnhance.Sharpness(ImageEnhance.Brightness(ImageEnhance.Color(ImageEnhance.Contrast(im).enhance(c)).enhance(s)).enhance(b)).enhance(1.4);y,x=np.mgrid[0:H,0:W];d=np.hypot((x-W/2)/W,(y-H/2)/H);a=np.asarray(im,np.float32)*(1-np.clip(d-.42,0,1)*1.15)[...,None];return Image.fromarray(np.clip(a,0,255).astype(np.uint8))
def words(im,t,col,where):
  d=ImageDraw.Draw(im);L=[t]
  if len(t)>9 and ' ' in t and '→' not in t:p=t.split(' ');k=min(range(1,len(p)),key=lambda i:abs(len(' '.join(p[:i]))-len(' '.join(p[i:]))));L=[' '.join(p[:k]),' '.join(p[k:])]
  z=int(H*(.36 if not J['tall'] else .16));font=lambda s:ImageFont.truetype(FONT,s) if FONT else ImageFont.load_default(size=s)
  while z>30:
    f=font(z);w=max(sum(d.textlength(a.strip(),font=f) for a in q.split('→'))+(z*1.1 if '→' in q else 0) for q in L)
    if w<W*(.60 if not J['tall'] else .88) and z*1.08*len(L)<H*.62:break
    z-=4
  lh=int(z*1.06);y=(H-lh*len(L)-int(H*.05) if where=='low' else int(H*.045)) if not J['tall'] else int(H*.14 if where!='low' else min(H*.70,H*.93-lh*len(L)));x=int(W*.035)
  sh=Image.new('L',im.size,0);sd=ImageDraw.Draw(sh);pen=[]
  for i,q in enumerate(L):
    cx=x if not J['tall'] else None;parts=[a.strip() for a in q.split('→')];tw=sum(d.textlength(a,font=f) for a in parts)+(z*1.1 if len(parts)>1 else 0);cx=x if not J['tall'] else (W-tw)/2
    for k,a in enumerate(parts):
      pen.append((cx,y+i*lh,a));cx+=d.textlength(a,font=f)
      if k<len(parts)-1:pen.append((cx+z*.16,y+i*lh+z*.60,None));cx+=z*1.1
  st=max(6,z//13)
  def draw(dr,fill,stroke,off=0):
    for px,py,a in pen:
      if a is None:s=z*.78;h=z*.11;pts=[(px,py-h),(px+s*.55,py-h),(px+s*.55,py-h*2.7),(px+s,py),(px+s*.55,py+h*2.7),(px+s*.55,py+h),(px,py+h)];pts=[(u,w+off) for u,w in pts];dr.polygon(pts,fill=fill);dr.line(pts+[pts[0],pts[1]],fill=stroke,width=st,joint='curve');dr.polygon(pts,fill=fill)
      else:dr.text((px,py+off),a,font=f,fill=fill,stroke_width=st,stroke_fill=stroke)
  draw(sd,255,255,z//22);im.paste((0,0,0),mask=sh.filter(ImageFilter.GaussianBlur(z/16)).point(lambda v:min(255,int(v*1.2))));draw(ImageDraw.Draw(im),col,(8,8,10));return im
V=[]
for i,(n,col,z) in enumerate((('a',(255,225,40),1.06),('b',(255,255,255),1.38),('c',(90,255,130),1.0))):
  p=P[i];cx,cy=busy(p['im']);im=fit(p['im'],z,cx,cy);bx,by=busy(im)
  if i==2:im=grade(im,1.2,1.38,1.08)
  else:im=grade(im)
  im=words(im,J['words'][i],col,'low' if by<.52 else 'top');im.save(f"{J['out']}/thumb-{n}.jpg",quality=91,optimize=True);V.append(dict(f=f'thumb-{n}.jpg',t=round(p['t'],2),w=J['words'][i]))
print(json.dumps(V))
