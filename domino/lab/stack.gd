extends "res://lab/base.gd"
# RECORD ATTEMPT. One object on top of the other until it falls. The hand is never perfect. The record is carried over from earlier videos.
const SH={book=[Vector3(1.5,.34,1.1),"wood"],tv=[Vector3(1.1,.95,.95),"tin"],gold=[Vector3(1.3,.4,.62),"plate"],dice=[Vector3(.8,.8,.8),"tok"],brick=[Vector3(1.35,.42,.65),"stone"],pizza=[Vector3(1.6,.16,1.6),"soft"],ice=[Vector3(.95,.6,.95),"glass"],crate=[Vector3(1.05,.9,1.05),"wood"]}
var B=[]; var n=0; var cnt:Label; var rec:Label; var next=.5; var hand; var sz; var snd="wood"; var mesh; var mt; var mode="aim"; var fall=-1.0; var top=0.0; var err=.0; var aim=Vector3.ZERO; var hx=0.0; var best=0; var base_=0.0; var beat=false; var maxn=0; var kind="gold"; var line; var goal=12.0; var la=0.0
func build():
	kind=cfg.get("object","gold"); best=int(cfg.get("record",12)); autoslow=true; dof=.06; face("Avenir Next Condensed",800); var q=SH[kind]; sz=q[0]; snd=q[1]
	if cfg.has("sky"): sky(cfg.sky,.9); env.fog_enabled=false; put(box(Vector3(400,.2,400)),texmat(cfg.get("ground","grass_path_3"),.16),Vector3(0,-.1,0))
	else: var c=Color.from_hsv(cfg.get("hue",.6),.45,.42); studio(c,c*.9,Color(1,1,1),Color(1,.9,.8),3.6,.75,1.9,Vector3(-.5,1,.6)); put(box(Vector3(300,.2,300)),mat(c*.9,.45),Vector3(0,-.1,0)); env.fog_enabled=true; env.fog_mode=1; env.fog_light_color=c; env.fog_depth_begin=24; env.fog_depth_end=70
	body(shp("box",Vector3(400,2,400)),Transform3D(Basis(),Vector3(0,-1,0)),0,.7,.1); put(cyl(1.5,.3,-1,80),metal("steel"),Vector3(0,.15,0)); body(shp("cyl",Vector2(1.5,.3)),Transform3D(Basis(),Vector3(0,.15,0)),0,.75,.05); base_=.3; top=.3
	match kind:
		"gold": mesh=rbox(sz,.06); mt=metal("gold")
		"ice": mesh=rbox(sz,.07); mt=glass(Color(.75,.92,1),.5)
		"tv": var o=model("tv",sz.y,9000); mesh=o.mesh; sz=o.size; mt=null
		"brick": mesh=rbox(sz,.02); mt=texmat("concrete_floor_worn_001",.6,Color(1.5,.62,.42)); mt.uv1_world_triplanar=false
		"crate": mesh=rbox(sz,.03); mt=texmat("wood_table_001",.8,Color(1.5,1.15,.8)); mt.uv1_world_triplanar=false
		_: mesh=rbox(sz,.05); mt=null
	hand=put(mesh,mt,Vector3(0,3,0)); if mt==null and kind!="tv": hand.material_override=mat(col(0),.5)
	cnt=raw("0",210,Vector2(0,.055 if tall else .03),Color.WHITE); rec=raw("RECORD %d"%best,56,Vector2(0,.17 if tall else .24),Color(1,.86,.3)); hook(cfg.get("hook","HOW HIGH BEFORE IT FALLS?"),.205 if tall else .31,Color.WHITE,72,2.8); cam.fov=42 if tall else 36; err=float(cfg.get("error",.1)); goal=minf(46.0,best*float(cfg.get("lean",1.0))); la=R.randf()*TAU; line=put(box(Vector3(7,.03,.03)),glow(Color(1,.75,.15),2.2),Vector3(0,.3+best*sz.y,-.9)); camT=Vector3(0,1.8,0); camP=Vector3(3,2.6,11)
func col(i): return Color.from_hsv(fmod(cfg.get("hue",.6)+.5+i*.041,1),.62,.95)
func tick(dt):
	hooks(); relax(cnt); next-=dt; var speed=maxf(.30,.92-n*.022); var t=0.0
	for b in B:
		var x=P.body_get_state(b.b,PhysicsServer3D.BODY_STATE_TRANSFORM); b.n.transform=x; var v=P.body_get_state(b.b,PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY); var d=(v-b.v-Vector3(0,-9.81*dt,0)).length(); b.v=v; if d>1.3: ev(snd,clampf(d/9,.08,.9),R.randf_range(.85,1.12)*(1.0+.006*n),x.origin.x*.1)
		t=maxf(t,x.origin.y)
		if fall<0 and x.origin.y<b.y-sz.y*1.4: fall=vt; mode="fell"; maxn=n-1; finish(4.4); mark("fall","fall",1.0); slowmo=1.3; fk=5.0; ev("aww",.4); ev("boom",.5,1.2); hand.visible=false; result()
	if fall<0:
		top=t+sz.y/2 if B.size() else .3
		if next<speed*.72 and not hand.visible: hand.visible=true; aim=Vector3(cos(la)*sz.x,0,sin(la)*sz.z)/maxf(4.0,goal)*1.05+Vector3(R.randfn()*sz.x,0,R.randfn()*sz.z)*err*.45; hx=(1 if n%2 else -1)*3.2; hand.rotation.y=R.randf_range(-.22,.22); if mt==null and kind!="tv": hand.material_override=mat(col(n),.5)
		var tp=B[-1].n.position if B.size() else Vector3.ZERO; hx=lerpf(hx,0,1-exp(-dt*9)); hand.position=Vector3(tp.x+aim.x+hx,top+.75+sz.y/2,tp.z+aim.z)
		if next<0:
			var b=body(shp("box",sz),Transform3D(hand.basis,hand.position),2,.62,.02,2.0); P.body_set_state(b,PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY,Vector3(0,-2.2,0)); P.body_set_param(b,PhysicsServer3D.BODY_PARAM_ANGULAR_DAMP,.4); var nd=put(mesh,hand.material_override,hand.position,hand.basis); B.append({b=b,n=nd,v=Vector3(0,-2.2,0),y=top+sz.y/2}); hand.visible=false; n+=1; next=speed; cnt.text=str(n); pop(cnt,1.22); ev("whoosh",.06,1.5,0,.1)
			if n==best+1 and not beat: beat=true; rec.text="NEW RECORD"; banner("NEW RECORD",Color(.4,1,.55),"",1.6); ev("cheer",.5); mark("twist","record",.9); fk=5.0
			elif n==best-2: banner("3 MORE FOR THE RECORD",Color(1,.86,.3),"",1.5)
			if n==6 and cfg.get("wind",false): banner("WIND STARTS NOW",Color(.7,.9,1),"",1.6); mark("twist","wind",.7)
	if fall<0 and cfg.get("wind",false) and n>=6: for b in B: P.body_apply_central_impulse(b.b,Vector3(sin(st*1.3)+.4*sin(st*3.1),0,0)*dt*2.0*(.35+.03*n)*clampf(b.y/6.0,.2,2.0))
	prog=clampf(n/maxf(8.0,best*1.2),0,.95); var hh=clampf(top,2.0,60.0); var k=hh*.56; var ds=(8.5+hh*.95) if tall else (8.0+hh*1.35); var a=.35+vt*.10; var T1=Vector3(0,k+.4,0); var P1=Vector3(sin(a)*ds,k+1.6,cos(a)*ds); if fall>0: T1=Vector3(0,lerpf(k,1.2,clampf((vt-fall)/2.2,0,1)),0)
	camT=camT.lerp(T1,1-exp(-dt*2.5)); camP=camP.lerp(P1,1-exp(-dt*2.0)); line.visible=n>best-7
	if n>=70 and fall<0 and endAt<0: finish(2.0); maxn=n; result()
func result(): facts={count=maxn,record=best,beat=maxn>best,object=kind}; banner(("%d. NEW RECORD!"%maxn) if maxn>best else ("%d. RECORD STAYS %d"%[maxn,best]),Color(.4,1,.55) if maxn>best else Color(1,.5,.3),"",99.0)
