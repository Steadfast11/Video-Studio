extends "res://lab/base.gd"
# GUESS THE NUMBER. Real-size objects fall into a real-size glass container until it is full. Physics decides the answer.
const BX={cube=["1 CUBIC METER BOX",Vector3(1,1,1)],bath=["BATHTUB-SIZED TANK",Vector3(1.5,.5,.7)],booth=["PHONE-BOOTH-SIZED BOX",Vector3(.9,2.3,.9)],fridge=["FRIDGE-SIZED BOX",Vector3(.75,1.8,.7)],van=["DELIVERY-VAN-SIZED BOX",Vector3(3.2,1.8,1.7)],room=["3 METER ROOM",Vector3(3,2.6,3)],suitcase=["SUITCASE-SIZED BOX",Vector3(.75,.5,.3)],fish=["FISH TANK",Vector3(1.0,.5,.4)]}
const PR={basketball=["basketballs",.12,Color(.88,.40,.12)],tennis=["tennis balls",.0335,Color(.80,.95,.2)],bowling=["bowling balls",.108,Color(.12,.14,.4)],orange=["oranges",.04,Color(1,.55,.08)],soccer=["soccer balls",.11,Color(.94,.94,.94)],beach=["beach balls",.2,Color(.2,.7,1)],watermelon=["watermelons",.14,Color(.13,.42,.15)]}
var sw; var cnt:Label; var B; var K=1.0; var n=0; var cap=900; var full_=-1.0; var acc=0.0; var opt=[]; var L=[]; var o; var r=.1; var nm=""; var est=0; var lastTop=0.0; var rate=10.0; var over_=0; var tc=0.0; var kit
func build():
	autoslow=false; face("Avenir Next Condensed",800); var bx=BX[cfg.get("box","cube")]; B=bx[1]; K=5.2/maxf(B.y*1.0,maxf(B.x*(1.0 if tall else .62),1e-3)); if tall: K=minf(K,4.9/B.x)
	B=B*K; if cfg.has("sky"): sky(cfg.sky,.95); env.fog_enabled=false; put(box(Vector3(400,.2,400)),texmat(cfg.get("ground","concrete_floor_worn_001"),.16),Vector3(0,-.1,0))
	else: var c=Color.from_hsv(cfg.get("hue",.1),.5,.55); studio(c,c*.9,Color(1,1,1),Color(1,.92,.85),3.6,.8,1.9,Vector3(-.5,1,.6)); put(box(Vector3(300,.2,300)),mat(c*.9,.4),Vector3(0,-.1,0)); env.fog_enabled=true; env.fog_mode=1; env.fog_light_color=c; env.fog_depth_begin=24; env.fog_depth_end=70
	body(shp("box",Vector3(400,2,400)),Transform3D(Basis(),Vector3(0,-1,0)),0,.7,.2); var g=glass(Color(.82,.94,1),.12); for q in [[B.x+.12,.06,0,B.z/2+.03],[B.x+.12,.06,0,-B.z/2-.03],[.06,B.z,B.x/2+.03,0],[.06,B.z,-B.x/2-.03,0]]: put(box(Vector3(q[0],B.y,q[1])),g,Vector3(q[2],B.y/2+.1,q[3]));
	for q in [[B.x+8,4.0,0,B.z/2+2.0],[B.x+8,4.0,0,-B.z/2-2.0],[4.0,B.z,B.x/2+2.0,0],[4.0,B.z,-B.x/2-2.0,0]]: body(shp("box",Vector3(q[0],B.y,q[1])),Transform3D(Basis(),Vector3(q[2],B.y/2+.1,q[3])),0,.2,.25)
	put(rbox(Vector3(B.x+.3,.2,B.z+.3),.05),metal("steel"),Vector3(0,.05,0)); for s in [-1,1]: for z in [-1,1]: put(box(Vector3(.07,B.y,.07)),metal("steel"),Vector3(s*(B.x/2+.03),B.y/2+.1,z*(B.z/2+.03)))
	var it=cfg.get("item","basketball"); var vol; var shape; var mesh; var m=null; var snd="soft"
	if PR.has(it): var p=PR[it]; nm=p[0]; r=p[1]*K; mesh=ball(r,24 if r<.2 else 36); shape=shp("ball",r); vol=4.19*r*r*r; m=tinted(.55 if it!="bowling" else .1,0,{clearcoat_enabled=it in ["bowling","beach"]}); snd={bowling="tok",orange="soft",watermelon="soft"}.get(it,"rubber"); kit=p[2]
	else: var i=info(it); o=model(it,i.h*K,3000); mesh=o.mesh; shape=shp("hull",o.hull); nm=i.label.to_lower()+"s"; r=maxf(o.size.x,maxf(o.size.y,o.size.z))/2; vol=o.size.x*o.size.y*o.size.z*.62; snd="rubber" if it=="duck" else o.snd; kit=Color.WHITE
	est=int(B.x*B.y*B.z*.63/vol); cap=mini(2400,int(est*1.7)+40); sw=swarm(mesh,shape,cap,m,{snd=snd,thr=1.3,full=12.0,bo=.3 if snd=="rubber" else .12,fr=.4,mass=1.0,damp=.05}); rate=maxf(4.0,est/float(cfg.get("time",22)))
	var a=nice(est*R.randf_range(.45,.8)); var b=nice(est*R.randf_range(1.0,1.5)); if b<=a: b=a*2
	opt=[a,b]; cnt=raw("0",210,Vector2(0,.055 if tall else .03),Color.WHITE); var bt_=raw(bx[0],46,Vector2(0,.17 if tall else .24),Color(1,.86,.3)); bt_.modulate.a=1; hook(cfg.get("hook","HOW MANY %s FIT?"%nm.to_upper()),.205 if tall else .3,Color.WHITE,70,4.2)
	for i in 3: var t=["A  under %d"%a,"B  %d to %d"%[a,b],"C  over %d"%b][i]; var l=raw(t,52,Vector2(0,(.745 if tall else .70)+i*(.036 if tall else .062)),Color.WHITE); L.append(l)
	var ext=maxf(B.y,B.x*(1.35 if tall else .62)); cam.fov=40 if tall else 34; var ds=ext*(2.75 if tall else 2.5)+3.0; set_meta("ds",ds); camT=Vector3(0,B.y*.47,0); camP=Vector3(sin(.5)*ds,B.y*.8,cos(.5)*ds); facts={item=nm,box=bx[0],options=opt}
func nice(x:float)->int: var p=pow(10,floor(log(maxf(x,1))/log(10))); return maxi(1,int(round(x/p*2)/2.0*p))
func tick(dt):
	hooks(); relax(cnt); tc+=dt; if full_<0 and vt>.35: acc+=dt*rate*clampf(.12+vt*.14,.0,1.35)
	while acc>1 and sw.n<cap and full_<0:
		acc-=1; var c=kit if kit!=Color.WHITE else Color.WHITE; if o==null: c=kit.lerp(Color.WHITE,R.randf()*.12).darkened(R.randf()*.12); if cfg.get("item","")=="beach": c=hsv(R.randi()%6,6,.7,1)
		sw.add(Transform3D(Basis.from_euler(Vector3(R.randf(),R.randf(),R.randf())*TAU),Vector3(R.randf_range(-.5,.5)*maxf(.02,B.x-2.2*r),B.y+1.4+r*3+R.randf()*1.0,R.randf_range(-.5,.5)*maxf(.02,B.z-2.2*r))),Vector3(0,-5,0),Vector3(R.randfn(),R.randfn(),R.randfn())*2,c)
	var inn=0; var high=0; var out_=0
	for i in sw.n: if sw.on[i]: var p=sw.pos[i]; if absf(p.x)<B.x/2+.05 and absf(p.z)<B.z/2+.05: if p.y<B.y+.1: inn+=1; high+=1 if p.y>B.y-r*1.1 and sw.pv[i].length()<.8 else 0
	for i in sw.n: if sw.on[i] and (absf(sw.pos[i].x)>B.x/2+r*.6 or absf(sw.pos[i].z)>B.z/2+r*.6): out_+=1
	if full_<0 and str(inn)!=cnt.text: cnt.text=str(inn); if inn%maxi(1,int(est/18.0))==0: pop(cnt,1.12)
	var lay=maxf(1,B.x*B.z/(4*r*r)*.5)
	if full_<0 and (out_>=maxi(2,int(lay*.22)) or sw.n>=cap): full_=vt; mark("full","full",1.0)
	if full_>0 and vt>full_+1.0 and endAt<0:
		var ans=inn; cnt.text=str(ans); pop(cnt,1.5); var k=0 if ans<opt[0] else (1 if ans<=opt[1] else 2); for i in 3: L[i].modulate=Color(.4,1,.55) if i==k else Color(1,1,1,.3)
		banner("ANSWER: %s"%["A","B","C"][k],Color(.4,1,.55),"",99.0); bigL.position.y=(.665 if tall else .6)*H; ev("ding",.6); ev("cheer",.5); fk=5.0; facts.count=ans; facts.answer=["A","B","C"][k]; mark("win",str(ans),1.0); finish(3.4)
	prog=clampf(float(inn)/maxf(1,est),0,.96); var ds=get_meta("ds"); var a=.5+vt*.07; camP=Vector3(sin(a)*ds,B.y*(.75+.12*sin(vt*.3)),cos(a)*ds)
