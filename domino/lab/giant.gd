extends "res://lab/base.gd"
# REAL-SCALE DESTRUCTION. A ball rolls through a city block by block. Each round the ball is bigger. Everything is in real metres with real gravity.
const ST={steel=["chrome",7800.0],gold=["gold",19300.0],copper=["copper",8900.0],black=["black",7800.0]}
var sw; var B=[]; var rd=-1; var D=10.0; var b:RID; var nd; var t=0.0; var state="set"; var cnt:Label; var sub:Label; var down=0; var res=[]; var c=5.0; var home=[]; var bl=[]; var LZ=0.0; var front=0.0; var rollq=Quaternion(); var pv=Vector3.ZERO; var M3; var lastd=0; var dust; var snds=0.0
func build():
	autoslow=true; dof=.06; face("Avenir Next Condensed",800); sky(cfg.get("sky","kloofendal_48d_partly_cloudy_puresky"),.9); env.fog_depth_begin=180; env.fog_depth_end=1600; env.ssao_radius=3.0; sun.directional_shadow_max_distance=420; put(box(Vector3(6000,1,6000)),texmat("asphalt_02",.06,Color(.9,.9,.92)),Vector3(0,-.5,0)); body(shp("box",Vector3(6000,10,6000)),Transform3D(Basis(),Vector3(0,-5,0)),0,.8,.05)
	for s in [-1,1]: put(box(Vector3(30,.35,900)),texmat("concrete_floor_worn_001",.12),Vector3(s*25.5,.17,-300));
	for k in 70: put(box(Vector3(.35,.02,5)),mat(Color(.95,.93,.85),.7),Vector3(0,.02,60-k*11))
	M3=ShaderMaterial.new(); M3.shader=Shader.new(); M3.shader.code="shader_type spatial; varying vec3 l; varying vec3 n; varying flat int id; void vertex(){ l=VERTEX; n=NORMAL; id=INSTANCE_ID; } float h(float x){ return fract(sin(x*91.7)*4375.5); } void fragment(){ vec3 wall=COLOR.rgb; vec2 p=abs(n.y)>.5?vec2(9.):(abs(n.x)>.5?l.zy:l.xy); vec2 g=p/1.6; vec2 f=abs(fract(g+.5)-.5); float w=step(f.x,.31)*step(f.y,.33)*step(abs(p.x),2.3)*step(abs(p.y),2.3)*step(abs(n.y),.5); float r=h(dot(floor(g+.5),vec2(3.1,7.7))+float(id)*1.7); ALBEDO=mix(wall,vec3(.05,.08,.11),w); ROUGHNESS=mix(.85,.06,w); METALLIC=w*.5; EMISSION=vec3(1.,.75,.4)*w*step(.80,r)*.55; }"
	cnt=raw("",170,Vector2(0,.05 if tall else .03),Color(1,.86,.3)); sub=raw("",54,Vector2(0,.145 if tall else .2),Color.WHITE); hook(cfg.get("hook","HOW BIG TO CROSS THE CITY?"),.185 if tall else .27,Color.WHITE,70,2.8); cam.fov=52 if tall else 42; next_()
func next_():
	rd+=1; D=float(cfg.sizes[rd]); state="set"; t=0.0; down=0; lastd=0; front=0.0; R.seed=int(cfg.get("seed",1))+5; if sw: sw.reset()
	else: sw=swarm(box(Vector3.ONE*c*.99),shp("box",Vector3.ONE*c*.985),int(cfg.get("cap",2600)),M3,{snd="stone",thr=5.0,full=40.0,fr=.7,bo=.02,mass=60.0,floorY=-60.0,damp=.03})
	home=[]; bl=[]; var pal=[Color(.72,.58,.46),Color(.55,.30,.22),Color(.62,.64,.66),Color(.82,.78,.70),Color(.40,.46,.52),Color(.75,.66,.5)]; var rows=int(cfg.get("rows",9))
	for k in rows: for s in [-1,0,1]:
		if s==0 and k%3!=1: continue
		var hz=-30.0-k*26.0; var w=3 if s else 2; var h=R.randi_range(5,9+k) if s else R.randi_range(3,6+k/2); var cx=s*17.5; var col=pal[R.randi()%pal.size()]; var i0=sw.n; for y in h: for x in w: for z in w:
			if y>0 and y<h-1 and w==3 and x==1 and z==1: continue
			if sw.n>=sw.cap: break
			var p=Vector3(cx+(x-(w-1)/2.0)*c,(y+.5)*c,hz+(z-(w-1)/2.0)*c); home.append(p); sw.add(Transform3D(Basis(),p),Vector3.ZERO,Vector3.ZERO,col.darkened(R.randf()*.12))
		bl.append([i0,sw.n,false,hz])
	for r in sw.rid: P.body_set_state(r,PhysicsServer3D.BODY_STATE_SLEEPING,true)
	var k=ST[cfg.get("metal","steel")]; var vol=PI/6*D*D*D; var kg=vol*k[1]; if b.is_valid(): P.free_rid(b); nd.queue_free()
	nd=Node3D.new(); root.add_child(nd); put(ball(D/2,96),metal(k[0]),Vector3.ZERO,Basis.IDENTITY,nd); var tr=TorusMesh.new(); tr.inner_radius=D*.485; tr.outer_radius=D*.506; tr.rings=96; put(tr,glow(Color(1,.3,.08),1.2),Vector3.ZERO,Basis.IDENTITY,nd); b=body(shp("ball",D/2),Transform3D(Basis(),Vector3(0,D/2,40+D)),2,.6,.05,clampf(kg/1000.0,20.0,60000.0)); P.body_set_enable_continuous_collision_detection(b,true); P.body_set_param(b,PhysicsServer3D.BODY_PARAM_LINEAR_DAMP,0.0); cnt.text="%d M"%int(D); pop(cnt,1.4); sub.text="%s tons of %s"%[commas(int(kg/1000.0)),cfg.get("metal","steel") if cfg.get("metal","steel")!="black" else "iron"]; ev("whoosh",.4,.6); nd.position=Vector3(0,D/2,40+D); pv=Vector3.ZERO; camP=Vector3(D*.3+6,D*.5+5,40+D*2.4+20); camT=Vector3(0,D*.45,10)
func commas(x:int)->String: return str(x) if x<1000 else (("%d,%03d"%[x/1000,x%1000]) if x<1000000 else "%d,%03d,%03d"%[x/1000000,(x/1000)%1000,x%1000])
func tick(dt):
	hooks(); relax(cnt); t+=dt
	if state=="set" and t>1.1: state="roll"; t=0; var v=float(cfg.get("speed",26))+D*.35; P.body_set_state(b,PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY,Vector3(0,0,-v)); P.body_set_state(b,PhysicsServer3D.BODY_STATE_ANGULAR_VELOCITY,Vector3(-v/(D/2),0,0)); ev("horn",.3)
	var x=P.body_get_state(b,PhysicsServer3D.BODY_STATE_TRANSFORM); nd.transform=x; var v=P.body_get_state(b,PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY); var d=(v-pv).length(); if d>2.5 and state=="roll": ev("boom",clampf(d/16+.15,.2,1.0),clampf(1.3-D*.012,.5,1.2),0,.12); shake+=minf(.5,d*.02*D*.06)
	pv=v; snds-=dt; if state=="roll" and snds<0: snds=.28; ev("boom",clampf(v.length()*.004+D*.002,.03,.25),.45,0,.1)
	for q in bl:
		if q[2]: continue
		var mv=0; for i in range(q[0],q[1],3): if sw.pos[i].distance_to(home[i])>3.0: mv+=1
		if mv>(q[1]-q[0])/3*.30: q[2]=true; down+=1; ev("stone",.8,.5); ev("boom",.5,.7,0,.05); if down==1: slowmo=.9; fk=5.0
	if down!=lastd: lastd=down; sub.text="%d of %d buildings down"%[down,bl.size()]; pop(cnt,1.12)
	var far=x.origin.z<bl[-1][3]-40
	if state=="roll" and (far or (t>3.0 and v.length()<1.5) or t>14.0):
		state="show"; t=0; res.append([int(D),down]); var all=down>=bl.size()-1; banner("%d M: %d OF %d DOWN"%[int(D),down,bl.size()],Color(.4,1,.55) if all else Color(1,.8,.3),"",2.2); mark("win" if rd+1==cfg.sizes.size() else "step",str(down),.6+.12*rd); ev("ding",.5); ev("cheer",.4 if all else .15)
	if state=="show" and t>2.2:
		if rd+1>=cfg.sizes.size():
			if endAt<0: facts={results=res,buildings=bl.size(),metal=cfg.get("metal","steel")}; finish(1.2)
		else: next_()
	prog=(rd+clampf(-x.origin.z/260.0,0,.9))/cfg.sizes.size(); var bz=x.origin; var off=Vector3(D*.12+3.0*sin(vt*.3),maxf(D*1.05+13,17.0),D*1.4+25); if x.origin.z<-18: off.y=maxf(off.y,D*.9+38.0); off.z*=.92; if state=="show": off=Vector3(4,D*.6+62,D+40)
	var T1=bz+Vector3(0,D*.05+3,-(16 if x.origin.z>-18 else 8)-D*.3); camP=camP.lerp(bz+off,1-exp(-dt*2.6)); camT=camT.lerp(T1,1-exp(-dt*3.5)); cam.near=.3; cam.far=4000
