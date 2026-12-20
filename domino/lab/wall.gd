extends "res://lab/base.gd"
# One wall, heavier and heavier shots. Slow motion on every hit.
var sw; var shots=[]; var i=-1; var b:RID; var node; var state="wait"; var t=.6; var hitT=-1.0; var big:Label; var sub:Label; var nx=13; var ny=15; var bs=Vector3(.8,.4,.4); var start_=[]; var res=[]; var o; var two=2; var dens=1.0; var g
const BR={brick=[Color(.60,.24,.15),"stone",1.9],gold=["gold","plate",6.0],ice=[Color(.7,.9,1,.55),"glass",.9],wood=[Color(.74,.52,.31),"wood",.7],candy=[Color(1,.6,.75),"tok",1.2]}
func build():
	var lk=cfg.get("sky","kloofendal_48d_partly_cloudy_puresky"); sky(lk,.9); var gt=cfg.get("ground","concrete_floor_worn_001"); put(box(Vector3(400,.2,400)),texmat(gt,.16),Vector3(0,-.1,0)); body(shp("box",Vector3(400,2,400)),Transform3D(Basis(),Vector3(0,-1,0)),0,.7,.1)
	var k=BR[cfg.get("brick","brick")]; var m=metal("gold") if k[0] is String else (glass(k[0],.45) if k[0].a<1 else tinted(.85 if k[1]!="tok" else .25)); dens=k[2]; nx=10 if tall else 22; ny=16 if tall else 12; sw=swarm(rbox(bs*.985,.025),shp("box",bs*.985),nx*ny*two,m,{snd=k[1],thr=1.6,full=16.0,fr=.65,bo=.06,mass=dens*8,floorY=-20.0}); sw.set_meta("c",k[0] if k[0] is Color else Color.WHITE)
	shots=cfg.get("shots",[["ball",1],["ball",15],["hydrant",75],["ball",300],["ball",3000],["bus",9000]]); g=Color.WHITE; big=text("",110,.07,g); sub=text("",56,.135,g); hook(cfg.get("hook","What does it take to break this wall?"),.2,g,58,3.0); cam.fov=42; camP=Vector3(6.5,3.6,15); camT=Vector3(0,2.8,0)
func reset():
	i+=1; sw.reset(); start_=[]; if b.is_valid(): P.free_rid(b); node.queue_free()
	var c=sw.get_meta("c"); for z in two: for y in ny: for x in nx: var p=Vector3((x-(nx-1)/2.0)*bs.x+(.2 if y%2 else -.2),(y+.5)*bs.y,(z-.5)*bs.z); start_.append(p); sw.add(Transform3D(Basis(),p),Vector3.ZERO,Vector3.ZERO,c.darkened(R.randf()*.3).lerp(Color(.8,.5,.4),R.randf()*.12) if c!=Color.WHITE else c)
	for r in sw.rid: P.body_set_state(r,PhysicsServer3D.BODY_STATE_SLEEPING,true)
	var s=shots[i]; var kg=float(s[1]); var r=0.0; if s[0]=="ball": r=clampf(pow(kg/7800.0/4.19,1/3.0)*1.0,.09,1.6); node=put(ball(r),metal(["chrome","black","gold","copper"][i%4])); b=body(shp("ball",r),Transform3D(Basis(),Vector3(0,60,30)),2,.4,.1,kg); big.text=kgt(kg); sub.text="steel ball"
	else: o=model(s[0],clampf(info(s[0]).h,.5,6.0),40000,true); node=put(o.mesh,null); b=body(shp("hull",o.hull),Transform3D(Basis(),Vector3(0,60,30)),2,.4,.1,kg); big.text=kgt(kg); sub.text=o.label; r=o.size.y/2
	P.body_set_enable_continuous_collision_detection(b,true); P.body_set_param(b,PhysicsServer3D.BODY_PARAM_GRAVITY_SCALE,0); var tz=2.9 if s[0]=="ball" else maxf(1.6,r+.1); var from=Vector3(R.randf_range(-1.5,1.5),tz+.2,34); var v=(Vector3(R.randf_range(-.4,.4),tz,0)-from).normalized()*float(cfg.get("speed",32)); var bs_=Basis.looking_at(v,Vector3.UP)
	if s[0] in ["bus"]: bs_=Basis(Vector3.UP,0)
	P.body_set_state(b,PhysicsServer3D.BODY_STATE_TRANSFORM,Transform3D(bs_,from)); P.body_set_state(b,PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY,Vector3.ZERO); state="aim"; t=1.0; set_meta("v",v); pop(big,1.2); hitT=-1
func kgt(k): return "%d g"%int(k*1000) if k<1 else (("%.1f kg"%k if k<10 and k!=int(k) else "%d kg"%int(k)) if k<1000 else "%d tonnes"%int(k/1000))
func tick(dt):
	hooks(); relax(big); t-=dt; var a=.42+.1*sin(vt*.4)+i*.06; camP=Vector3(sin(a)*(19.5 if tall else 16),3.8,cos(a)*(19.5 if tall else 16)); camT=Vector3(0,3.3 if tall else 2.6,0)
	if state=="wait" and t<0: reset(); return
	if state=="wait": return
	var x=P.body_get_state(b,PhysicsServer3D.BODY_STATE_TRANSFORM); node.transform=x
	if state=="aim" and t<0: state="fly"; P.body_set_state(b,PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY,get_meta("v")); ev("whoosh",.6,clampf(1.3-i*.12,.5,1.3))
	if state=="fly" and x.origin.z<(1.6 if shots[i][0]=="ball" else 4.2): state="hit"; t=3.4; hitT=vt; P.body_set_param(b,PhysicsServer3D.BODY_PARAM_GRAVITY_SCALE,1); var q=clampf(log(float(shots[i][1])*2)/log(20000.0),.1,1); ev("boom",.25+.75*q,1.5-q*.8); ev(sw.snd,.5+.4*q,1.2-.5*q); shake+=.02+.25*q
	Engine.time_scale=lerpf(Engine.time_scale,.22 if state=="hit" and vt-hitT<1.1 else 1.0,.25)
	if state=="hit" and t<0: 
		var d=0; for k in sw.n: if not sw.on[k] or sw.pos[k].distance_to(start_[k])>.35: d+=1
		res.append([big.text+" "+sub.text,int(100.0*d/sw.n)]); prog=(i+1.0)/shots.size(); state="show"; t=1.1; sub.text="%d%% of the wall gone"%res[-1][1]; ev("ding",.35)
	if state=="show" and t<0:
		if i+1>=shots.size(): finish(.3); facts={result=res,brick=cfg.get("brick","brick")}; state="end"
		else: reset()
