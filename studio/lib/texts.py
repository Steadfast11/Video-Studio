# Words on the picture for the editor: one see-through PNG per text. JOB={w,h,out,texts:[{t,size,color}]}  size is for a 1080 wide Short / 1080 high wide video.
import os,json
from PIL import Image,ImageDraw,ImageFont
J=json.loads(os.environ['JOB']);U=(J['w'] if J['h']>J['w'] else J['h'])/1080;F=next((f for f in (os.environ.get('STUDIO_FONT',''),os.path.join(os.environ.get('WINDIR','C:/Windows'),'Fonts','arialbd.ttf'),os.path.join(os.environ.get('WINDIR','C:/Windows'),'Fonts','impact.ttf'),'/System/Library/Fonts/Avenir Next Condensed.ttc','/System/Library/Fonts/Supplemental/Impact.ttf','/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf') if os.path.exists(f)),None)
for i,t in enumerate(J['texts']):
  z=int(t['size']*U)
  while True:
    try:f=ImageFont.truetype(F,z,index=8 if F.endswith('ttc') else 0) if F else ImageFont.load_default(size=z)
    except OSError:f=ImageFont.truetype(F,z)
    d=ImageDraw.Draw(Image.new('L',(8,8)));st=max(2,z//12);L=t['t'].split('\n');w=max(d.textlength(a,font=f) for a in L)+st*2
    if w<J['w']*.94 or z<20:break
    z=int(z*.94)
  h=int(z*1.25);im=Image.new('RGBA',(int(w)+st*2,h*len(L)+st*2),(0,0,0,0));d=ImageDraw.Draw(im)
  for k,a in enumerate(L):d.text((im.width/2,st+k*h),a,font=f,fill=t['color'],stroke_width=st,stroke_fill=(8,8,10,235),anchor='ma')
  im.save(f"{J['out']}/text-{i}.png")
