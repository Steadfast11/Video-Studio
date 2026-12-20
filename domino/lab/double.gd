extends "res://lab/base.gd"
# 1, 2, 4, 8 ... the same real object, twice as many every round, onto something different each video.
var obj; var sw; var k=0; var maxk=10; var cnt:Label; var t0=.3; var rest=3.0; var target="ball"; var fan:RID; var fanN:Node3D; var fa=0.0; var ks=1.0; var tot=0; var spawnQ=[]; var floorB=[]; var col="1"; var fv=0.0; var gold=-1
const MADE={coin=["cyl","gold","coin",.34],brick=["box",Color(.62,.24,.16),"stone",.5],marble=["ball","glass","clink",.3],donut=["donut",Color(.95,.45,.62),"soft",.42],dice=["dice",Color(.95,.94,.9),"tok",.36],chrome=["ball","chrome","plate",.32],pill=["pill",Color(.9,.2,.2),"tok",.4]}
func build():
	target=cfg.get("target","ball"); var o=cfg.get("object","duck"); maxk=int(cfg.get("max",10)); ks=float(cfg.get("size",.62)); var lk=cfg.get("look","black")
	if lk=="black": studio(Color(.004,.004,.006),Color(.04,.04,.05),Color(1,.93,.82),Color(.8,.9,1),5,.45,1.1,Vector3(-.45,1,.55))
	elif lk=="color": var h=cfg.get("hue",.1); var c=Color.from_hsv(h,.55,.85); studio(c,c*.8,Color(1,1,1),Color.from_hsv(h,.2,1),4,.8,2.0,Vector3(-.5,1,.6)); env.fog_enabled=true; env.fog_mode=1; env.fog_light_color=c; env.fog_depth_begin=22; env.fog_depth_end=60
	else: sky(lk); env.fog_enabled=false
	var mesh; var shape; var snd="wood"; var cm=null
	if MADE.has(o):
		var m=MADE[o]; var s=m[3]*ks*1.6; snd=m[2]; cm=metal(m[1]) if m[1] is String and METAL.has(m[1]) else (mat(Color.WHITE,.05,0,{vertex_color_use_as_albedo=true,metallic_specular=.9,clearcoat_enabled=true}) if m[1] is String else mat(m[1],.35,0,{clearcoat_enabled=true,clearcoat=.5}))
		match m[0]:
			"cyl": mesh=cyl(s,s*.16); shape=shp("cyl",Vector2(s,s*.16))
			"box": mesh=rbox(Vector3(s*2,s*.7,s),s*.05); shape=shp("box",Vector3(s*2,s*.7,s)); cm=mat(m[1],.9)
			"ball": mesh=ball(s,40); shape=shp("ball",s)
			"dice": mesh=rbox(Vector3.ONE*s*1.4,s*.2); shape=shp("box",Vector3.ONE*s*1.4); cm=tinted(.25)
			"pill": mesh=CapsuleMesh.new(); mesh.radius=s*.45; mesh.height=s*1.8; shape=P.capsule_shape_create(); P.shape_set_data(shape,{radius=s*.45,height=s*1.8}); cm=tinted(.2)
			"donut":
				mesh=TorusMesh.new(); mesh.inner_radius=s*.38; mesh.outer_radius=s; var h=PackedVector3Array()
				for i in 16:
					for y in [-1,1]: h.append(Vector3(cos(i*TAU/16)*s*.88,y*s*.28,sin(i*TAU/16)*s*.88))
				shape=shp("hull",h); cm=tinted(.3)
		obj={label=o.capitalize(),size=Vector3.ONE*s*2}
	else: obj=model(o,ks*1.5,2600,true); mesh=obj.mesh; shape=shp("hull",obj.hull); snd=obj.snd
	facts={object=obj.label,target=target,max=int(pow(2,maxk))}; if o=="duck": snd="rubber"
	var cap=int(pow(2,maxk+(1 if target=="tank" else 0)))+4; sw=swarm(mesh,shape,cap,cm,{snd=snd,bo=.38,fr=.4,thr=1.4,full=11.0,floorY=-26.0,mass=1.0})
	var dark=lk=="black"; var tm=metal(cfg.get("metal","chrome")); font.font_weight=800; cnt=text("1",210,.065,Color(1,.87,.64) if dark else Color.WHITE)
	hook(cfg.get("hook","Twice as many every time"),.17,Color.WHITE,56,2.4); camP=Vector3(0,3.2,17.5) if tall else Vector3(0,3.4,14.5); camT=Vector3(0,1.3,0); cam.fov=38
	match target:
		"ball": put(ball(1.75),tm,Vector3(0,0,0)); body(shp("ball",1.75),Transform3D(),0,.3,.45)
		"cone":
			put(cyl(2.6,3.6,.02),tm,Vector3(0,-.6,0)); var h=PackedVector3Array([Vector3(0,1.8,0)]); for i in 24: h.append(Vector3(cos(i*TAU/24)*2.6,-1.8,sin(i*TAU/24)*2.6))
			body(shp("hull",h),Transform3D(Basis(),Vector3(0,-.6,0)),0,.2,.4)
		"stairs":
			var m=mat(Color.from_hsv(cfg.get("hue",.55),.5,.75),.5) if not dark else tm
			for i in 14: wall(Vector3(5.2,.7,1.0),Vector3(0,2.4-i*.62,-4.4+i*.95),Basis.IDENTITY,m,.35,.4)
			for q in [-1,1]: wall(Vector3(.1,30,16),Vector3(q*2.65,3,0))
			camP=Vector3(0,6.2,19) if tall else Vector3(5,6,17); camT=Vector3(0,.2,0)
		"fan":
			fan=P.body_create(); P.body_set_mode(fan,1); P.body_set_space(fan,space); fanN=Node3D.new(); root.add_child(fanN); for i in 4: var b=Basis(Vector3.UP,i*PI/2); P.body_add_shape(fan,shp("box",Vector3(3.0,.75,.16)),Transform3D(b*Basis(Vector3.RIGHT,.5),b*Vector3(1.5,0,0))); put(rbox(Vector3(3.0,.75,.16),.05),metal("gold" if i%2 else "chrome"),b*Vector3(1.5,0,0),b*Basis(Vector3.RIGHT,.5),fanN)
			put(ball(.55),tm,Vector3.ZERO,Basis.IDENTITY,fanN); put(cyl(.2,20),metal("black"),Vector3(0,-10,0)); body(shp("ball",.55),Transform3D()); camP=Vector3(0,6.5,17); camT=Vector3(0,.9,0)
		"pegs":
			for r in 7:
				for c in 6:
					var x=(c-2.5)*1.15+(.57 if r%2 else 0.0)-.28; var p=Vector3(x,3.4-r*1.15,0); put(cyl(.17,1.7),tm,p,Basis(Vector3.RIGHT,PI/2)); body(shp("cyl",Vector2(.17,1.7)),Transform3D(Basis(Vector3.RIGHT,PI/2),p),0,.2,.55)
			for q in [-1,1]: wall(Vector3(40,60,.2),Vector3(0,0,q*.95))
			camT=Vector3(0,.4,0); camP=Vector3(2.2,1.6,18)
		"tank":
			var g=glass(Color(.85,.93,1),.1); var w=2.5; var hh=5.6; for q in [[w*2,.1,0,w],[w*2,.1,0,-w],[.1,w*2,w,0],[.1,w*2,-w,0]]: wall(Vector3(q[0],hh,q[1]),Vector3(q[2],hh/2-3.0,q[3]),Basis.IDENTITY,g,.2,.2)
			wall(Vector3(w*2,.3,w*2),Vector3(0,-3.15,0),Basis.IDENTITY,tm); wall(Vector3(60,.2,60),Vector3(0,-3.4,0),Basis.IDENTITY,mat(env.background_color*.8 if lk in ["black","color"] else Color(.5,.5,.5),.35)); camP=Vector3(5,3.8,17.5); camT=Vector3(0,.7,0); rest=2.4
func tick(dt):
	hooks(); relax(cnt); if fan.is_valid(): fa+=dt*fv; fv=minf(fv+dt*.6,3.0+k*.55); var b=Basis(Vector3.UP,fa); P.body_set_state(fan,PhysicsServer3D.BODY_STATE_TRANSFORM,Transform3D(b,Vector3.ZERO)); fanN.basis=b
	prog=(k+.5)/(maxk+1.5); t0-=dt
	var q=mini(spawnQ.size(),80)
	for i in q: var s=spawnQ.pop_back(); sw.add(s[0],Vector3(0,-7,0),Vector3(R.randfn(),R.randfn(),R.randfn())*2.5,s[1])
	if t0>0 or spawnQ.size(): return
	if k>maxk: 
		if endAt<0: finish(.2)
		return
	if target!="tank": sw.reset() if sw.alive()==0 or sw.n+pow(2,k)>=sw.cap else null
	var n=int(pow(2,k)); tot=n if target!="tank" else tot+n; cnt.text=str(n); pop(cnt,1.35); ev("whoosh",.16+.02*k,1.1,0,.1); var d=maxf(obj.size.x,maxf(obj.size.y,obj.size.z))*1.04; var wide=1.5 if target in ["stairs","pegs"] else (2.0 if target=="tank" else 1.15+.07*k); if target=="pegs": wide=2.4
	var side=maxi(1,int(floor(wide*2/d))); var dz=maxi(1,int(floor(1.5/d))) if target=="pegs" else side; side=mini(side,int(ceil(pow(n,.4)))); dz=mini(dz,int(ceil(pow(n,.4))))
	for i in n:
		var x=i%side; var z=(i/side)%dz; var y=i/(side*dz); var j=Vector3(R.randf_range(-.06,.06),R.randf_range(0,.1),R.randf_range(-.06,.06))*(1 if n>1 else 1); var p=Vector3((x-(side-1)/2.0)*d,9.5+y*d,(z-(dz-1)/2.0)*d)+j; if target=="stairs": p.z-=3.6
		spawnQ.append([Transform3D(Basis.from_euler(Vector3(R.randf()*TAU,R.randf()*TAU,R.randf()*TAU) if n>1 else Vector3(.3,.5,.1)),p),hsv(R.randi()%7,7,.7,.95)])
	k+=1; t0=rest+minf(1.4,n/900.0)
	if tall and target!="tank": t0=1.65+minf(1.5,n/640.0)
	if k>maxk:
		mark("burst",str(n),1.0)
		t0+=.9
		fk=3.0
