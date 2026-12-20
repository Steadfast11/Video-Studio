extends "res://lab/base.gd"
# HOW MANY BALLS CAN THIS WALL HOLD? Balls pile up behind a loose wall until it bursts towards the camera.
const BR={brick=[Color(.66,.28,.18),"stone",.62],wood=[Color(.78,.55,.32),"wood",.5],ice=[Color(.72,.92,1,.5),"glass",.35],gold=[Color(1,.75,.28),"plate",.9],candy=[Color(1,.55,.72),"tok",.45]}
var wl; var sw; var cnt:Label; var n=0; var acc=0.0; var burst=-1.0; var home=[]; var W0=6.4; var cap=1500; var bs=Vector3(.8,.42,.62); var rows_=12; var r=.2; var rate=34.0; var ph2=false; var press=0.0; var crack=0.0; var kind="brick"; var at_=0; var hb; var half=[]
func build():
	kind=cfg.get("brick","brick"); autoslow=true; dof=.06; face("Avenir Next Condensed",800); var k=BR[kind]; W0=6.4 if tall else 9.6; rows_=int(cfg.get("rows",12 if tall else 9)); sky(cfg.get("sky","kloofendal_48d_partly_cloudy_puresky"),.9); env.fog_enabled=false; put(box(Vector3(400,.2,400)),texmat(cfg.get("ground","concrete_floor_worn_001"),.16),Vector3(0,-.1,0)); body(shp("box",Vector3(400,2,400)),Transform3D(Basis(),Vector3(0,-1,0)),0,.75,.1)
	var cm=texmat("concrete_floor_worn_001",.3,Color(.9,.9,.92)); var hh=rows_*bs.y+2.2; for s in [-1,1]: wall(Vector3(.6,hh,8.4),Vector3(s*(W0/2+.3),hh/2,-3.6),Basis.IDENTITY,cm,.2,.2)
	wall(Vector3(W0+1.2,hh+1.4,.6),Vector3(0,hh/2+.7,-7.9),Basis.IDENTITY,cm,.2,.2); var nx=roundi(W0/bs.x); var m=glass(k[0],.5) if k[0].a<1 else (metal("gold") if kind=="gold" else tinted(.85 if kind!="candy" else .25)); wl=swarm(rbox(bs*.985,.025),shp("box",bs*.985),(nx+1)*rows_+4,m,{snd=k[1],thr=1.5,full=14.0,fr=.5,bo=.03,mass=k[2]*5.0,floorY=-9.0})
	for y in rows_:
		for x in nx+(1 if y%2 else 0):
			var px=(x-(nx-1)/2.0)*bs.x-(bs.x/2 if y%2 else 0.0); if absf(px)>W0/2-bs.x*.5+.02: px=signf(px)*(W0/2-bs.x*.5+.0)
			if y%2 and (x==0 or x==nx): half.append([signf(px)*(W0/2-bs.x*.25),(y+.5)*bs.y]); continue
			var p=Vector3(px,(y+.5)*bs.y,0); home.append(p); wl.add(Transform3D(Basis(),p),Vector3.ZERO,Vector3.ZERO,k[0].darkened(R.randf()*.3) if k[0].a==1 else k[0])
	hb=swarm(rbox(Vector3(bs.x*.48,bs.y*.985,bs.z*.985),.025),shp("box",Vector3(bs.x*.48,bs.y*.985,bs.z*.985)),half.size()+1,m,{snd=k[1],thr=1.5,full=14.0,fr=.5,bo=.03,mass=k[2]*4.0,floorY=-9.0}); for q in half: hb.add(Transform3D(Basis(),Vector3(q[0],q[1],0)),Vector3.ZERO,Vector3.ZERO,k[0].darkened(R.randf()*.3) if k[0].a==1 else k[0])
	cap=int(cfg.get("cap",1500)); sw=swarm(ball(r,20),shp("ball",r),cap,tinted(.12,0,{clearcoat_enabled=true}),{snd="clink",thr=2.4,full=18.0,bo=.2,fr=.25,mass=.35,floorY=-9.0}); rate=float(cfg.get("rate",34))
	cnt=raw("0",210,Vector2(0,.055 if tall else .03),Color.WHITE); hook(cfg.get("hook","HOW MANY BALLS UNTIL IT BURSTS?"),.185 if tall else .25,Color.WHITE,72,3.0); cam.fov=44 if tall else 36; camT=Vector3(0,rows_*bs.y*.52,0); camP=Vector3(4,rows_*bs.y*.75,17)
func tick(dt):
	hooks(); relax(cnt); acc+=dt*rate*clampf(.25+vt*.11,.25,1.9)
	while acc>1 and burst<0:
		acc-=1; if sw.n>=cap: break
		var hv=ph2 and R.randf()<.75; var i=sw.add(Transform3D(Basis(),Vector3(R.randf_range(-.5,.5)*(W0-1.0),rows_*bs.y+4.0+R.randf()*2.0,R.randf_range(-6.6,-2.2))),Vector3(0,-6,0),Vector3.ZERO,Color(1,.76,.25) if hv else hsv(R.randi()%6,6,.72,.97,cfg.get("hue",.0))); if hv: P.body_set_param(sw.rid[i],PhysicsServer3D.BODY_PARAM_MASS,2.8)
		n+=1
	if burst<0: if str(n)!=cnt.text: cnt.text=str(n); if n%100<2: pop(cnt,1.2)
	if vt>float(cfg.get("heavy",13)) and not ph2 and burst<0: ph2=true; banner("NOW HEAVY GOLD BALLS",Color(1,.8,.3),"",1.8); mark("twist","heavy",.7); ev("horn",.4); fk=4.0
	var mv=0; var mz=0.0; for i in wl.n: if not wl.on[i] or wl.pos[i].distance_to(home[i])>.55: mv+=1
	for i in wl.n: if wl.on[i]: mz=maxf(mz,wl.pos[i].z)
	if mz>crack+.05 and burst<0: crack=mz; ev(wl.snd,.5,.7); shake+=.02
	if burst<0 and vt>17: for i in sw.n: if sw.on[i]: P.body_apply_central_impulse(sw.rid[i],Vector3(0,0,press)*dt)
	if burst<0 and vt>17: press+=dt*.3
	if burst<0 and mv>wl.n*.10: burst=vt; at_=n; slowmo=1.5; shake+=.25; fk=7.0; ev("boom",1.0,.9); ev("boom",.8,.6,0,0); cnt.text=str(n); pop(cnt,1.6); banner("IT HELD %s BALLS"%commas(n),Color(1,.86,.3),"",99.0); facts={held=n,brick=kind,rows=rows_}; mark("burst",str(n),1.0); finish(5.0)
	prog=clampf(float(n)/cap*.9,0,.95); var a=.30+.10*sin(vt*.3); var ds=(17.0 if tall else 15.0)-(0.0 if burst>0 else clampf(vt*.10,0,2.5)); var yy=rows_*bs.y; camP=camP.lerp(Vector3(sin(a)*ds,yy*.62+1.0,cos(a)*ds),1-exp(-dt*2.5)) if vt>.1 else Vector3(sin(a)*ds,yy*.62+1.0,cos(a)*ds); camT=camT.lerp(Vector3(0,yy*(.52 if burst<0 else .30),0 if burst<0 else 1.5),1-exp(-dt*2.5))
	if vt>75 and burst<0 and endAt<0: facts={held=n,brick=kind,rows=rows_,survived=true}; banner("THE WALL WINS",Color(.4,1,.55),"",99.0); finish(2.5)
func commas(x:int)->String: return str(x) if x<1000 else "%d,%03d"%[x/1000,x%1000]
