# gets the missing CC0 recordings from Freesound into raw/ (one at a time, skips anything that is not CC0). then run build.py
import re,os,json,html,time,urllib.request
D=os.path.dirname(os.path.abspath(__file__))+'/raw/';IDS=[565725,574882,575211,540451,784151,245397,539854,162455,127845,374705,716255,521010,530437];J=D+'meta.json';M=json.load(open(J)) if os.path.exists(J) else []
get=lambda u:urllib.request.urlopen(urllib.request.Request(u,headers={'User-Agent':'Mozilla/5.0'}),timeout=60).read()
for i in IDS:
  if os.path.exists(f'{D}{i}.mp3'):continue
  p=get(f'https://freesound.org/s/{i}/').decode('utf8','ignore')
  if not re.search(r'creativecommons\.org/publicdomain/zero',p):print(i,'not CC0, skipped');continue
  t=html.unescape(re.search('<title>([^<]+)',p).group(1)).replace('Freesound - ','').strip();b=get(html.unescape(re.search(r'data-mp3="([^"]+)"',p).group(1)).replace('-lq.mp3','-hq.mp3'))
  open(f'{D}{i}.mp3','wb').write(b);M.append(dict(id=i,title=t,license='CC0',url=f'https://freesound.org/s/{i}/'));json.dump(M,open(J,'w'),indent=1);print(i,len(b)//1024,'KB',t);time.sleep(4)
