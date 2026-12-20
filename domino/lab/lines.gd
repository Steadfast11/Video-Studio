extends "res://lab/base.gd"
# DOMINO SPEED TEST. Three lines, one difference per round. The last question has a surprise: some things change nothing.
const QS={gap=["WHICH GAP IS FASTEST?",["CLOSE","MIDDLE","FAR"]],size=["WHICH SIZE IS FASTEST?",["SMALL","MEDIUM","BIG"]],weight=["WOOD, STONE OR GOLD?",["WOOD","STONE","GOLD"]],shape=["THIN OR THICK?",["THIN","NORMAL","THICK"]],slope=["UP, FLAT OR DOWN?",["UPHILL","FLAT","DOWNHILL"]]}
var LN=[]; var rd=-1; var t=0.0; var state="set"; var q; var cnt:Label; var LX=11.0; var labs=[]; var order=[]; var res=[]; var st0=0.0; var bells=[]; var lw=2.0; var nodes=[]; var bodies=[]; var lead=0.0; var sg
func build():
	autoslow=true; dof=.06; face("Avenir Next Condensed",800); if cfg.has("sky"): sky(cfg.sky,.95); env.fog_enabled=false; put(box(Vector3(400,.2,400)),texmat(cfg.get("ground","wood_table_001"),.25),Vector3(0,-3.1,0))
	else: var c=Color.from_hsv(cfg.get("hue",.08),.42,.55); studio(c,c*.9,Color(1,1,1),Color(1,.92,.85),3.2,.8,1.9,Vector3(-.4,1,.6)); put(box(Vector3(300,.2,300)),mat(c*.85,.4),Vector3(0,-3.1,0)); env.fog_enabled=true; env.fog_mode=1; env.fog_light_color=c; env.fog_depth_begin=26; env.fog_depth_end=80
	q=raw("",80 if tall else 84,Vector2(0,.065 if tall else .045),Color.WHITE); cnt=raw("",60,Vector2(0,.12 if tall else .15),Color(1,.86,.3)); for i in 3: labs.append(raw("",46,Vector2.ZERO,Color.WHITE)); labs[i].size.x=420*U
	cam.fov=44 if tall else 38; next_()
func dom(i,o): return {gap=[.5,.0,[.17,.30,.43][i],.085],size=[[.34,.55,.85][i],.0,[.34,.55,.85][i]*.5,[.34,.55,.85][i]*.16],weight=[.5,.0,.27,.085],shape=[.5,.0,.3,[.05,.11,.19][i]],slope=[.5,[.20,0.0,-.20][i],.27,.085]}[o]
func next_():
	rd+=1; for b in bodies: P.free_rid(b)
	for n in nodes: n.queue_free()
	bodies=[]; nodes=[]; LN=[]; order=[]; state="set"; t=0.0; lead=-LX/2; var k=cfg.rounds[rd]; q.text=QS[k][0]; pop(q,1.25); cnt.text="ROUND %d OF %d   PICK ONE NOW"%[rd+1,cfg.rounds.size()]; ev("whoosh",.2,1.0)
	for i in 3:
		var d=dom(i,k); var h=d[0]; var sl=d[1]; var B=Basis(Vector3.BACK,sl); var z=(i-1)*lw; var col=[Color(.95,.25,.2),Color(1,.78,.15),Color(.2,.5,1)][i]; var kindm={weight=["wood","stone","plate"]}.get(k,["wood","wood","wood"])[i]
		var bd=put(rbox(Vector3(LX+1.6,.16,1.25),.04),metal("steel"),B*Vector3(.0,-.08,0)+Vector3(0,0,z),B); nodes.append(bd); bodies.append(body(shp("box",Vector3(LX+1.6,.16,1.25)),Transform3D(B,B*Vector3(0,-.08,0)+Vector3(0,0,z)),0,.9,.0))
		var m=metal("gold") if kindm=="plate" else (texmat("concrete_floor_worn_001",.6,Color(.8,.8,.82)) if kindm=="stone" else mat(col,.35,0,{clearcoat_enabled=true})); if k=="weight" and kindm=="wood": m=texmat("wood_table_001",.8,Color(1.5,1.1,.75))
		var s=Vector3(d[3],h,h*.52); var L=[]; var x=-LX/2+.3; var ms=rbox(s,minf(.02,d[3]*.2)); while x<LX/2-.2:
			var p=B*Vector3(x,h/2+.002,0)+Vector3(0,0,z); var b=body(shp("box",s),Transform3D(Basis(Vector3.BACK,sl),p),2,.45,.02,s.x*s.y*s.z*({weight=[6.0,24.0,190.0]}.get(k,[8.0,8.0,8.0])[i])*10.0); var n=put(ms,m,p,Basis(Vector3.BACK,sl)); L.append({b=b,n=n,x=x,up=B.y,ok=true}); nodes.append(n); bodies.append(b); x+=d[2]+d[3]
		var fl=put(cyl(.05,1.6,-1,12),metal("chrome"),B*Vector3(LX/2+.45,.8,-.35)+Vector3(0,0,z)); nodes.append(fl); var fg=put(box(Vector3(.6,.4,.03)),glow(col,.6),B*Vector3(LX/2+.15,1.4,-.35)+Vector3(0,0,z)); nodes.append(fg); LN.append({L=L,z=z,h=h,B=B,done=-1.0,col=col,nm=QS[k][1][i],fg=fg,s=kindm,ptr=0}); labs[i].text=QS[k][1][i]; labs[i].add_theme_color_override("font_color",col.lerp(Color.WHITE,.25)); labs[i].modulate=Color.WHITE
func tick(dt):
	hooks(); relax(q); t+=dt
	if state=="set" and t>(2.4 if rd else 2.6): state="run"; t=0; ev("horn",.45); cnt.text=""; for l in LN: P.body_set_state(l.L[0].b,PhysicsServer3D.BODY_STATE_ANGULAR_VELOCITY,Vector3(0,0,-3.2/sqrt(l.h)*1.2)); P.body_set_state(l.L[0].b,PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY,Vector3(1.6*sqrt(l.h),0,0))
	if state=="run": Engine.time_scale=.42 if slowmo<=0 else Engine.time_scale
	var ld=-LX/2
	for l in LN:
		for d in l.L:
			var x=P.body_get_state(d.b,PhysicsServer3D.BODY_STATE_TRANSFORM); d.n.transform=x
			if d.ok and x.basis.y.dot(d.up)<.80: d.ok=false; l.ptr+=1; ev({wood="wood",stone="stone",plate="plate"}[l.s],.22,R.randf_range(.9,1.15)*clampf(.62/l.h,.6,1.5),(d.x)*.06,.012); if state=="run": l.lx=d.x
		ld=maxf(ld,l.get("lx",-LX/2)) if state!="set" else -LX/2
		if state=="run" and l.done<0 and (not l.L[-1].ok): l.done=maxf(t,.05); order.append(l); ev("ding",.6,[1.0,1.12,1.26][order.size()-1]); l.fg.scale=Vector3.ONE*1.6; if order.size()==1: mark("win",l.nm,.8+.05*rd); fk=4.0; ev("cheer",.35); banner(l.nm+" WINS",l.col.lerp(Color.WHITE,.2),"",2.2)
	lead=lerpf(lead,ld,1-exp(-dt*6)) if state!="set" else lerpf(lead,-LX/2+2.5,1-exp(-dt*4))
	if state=="run" and (order.size()==3 or t>(9.0 if order.size() else 14.0)):
		state="show"; t=0; Engine.time_scale=1.0; var tie=order.size()==3 and order[2].done-order[0].done<.10*order[0].done; var r=order.map(func(l): return [l.nm,snappedf(LX/l.done,.1)]); res.append({q=cfg.rounds[rd],order=r,tie=tie}); if tie: banner("SAME SPEED!",Color(.4,1,.55),"weight does not matter" if cfg.rounds[rd]=="weight" else "almost no difference",2.6); mark("twist","tie",1.0)
		for i in 3: labs[i].text="%s\n%s"%[LN[i].nm,("%.1f m/s"%(LX/LN[i].done)) if LN[i].done>0 else "STOPPED"]
	if state=="show" and t>2.7:
		if rd+1>=cfg.rounds.size():
			if endAt<0: facts={rounds=res}; finish(.6)
		else: next_()
	prog=clampf((rd+(.5 if state=="run" else (.9 if state=="show" else .1)))/cfg.rounds.size(),0,.98); var ds=11.5 if tall else 11.0; var a=-.35+.5*(lead+LX/2)/LX; var T1=Vector3(clampf(lead*.82,-LX/2+2,LX/2-2) if tall else lead*.35,.4,0); var P1=T1+Vector3(sin(a)*ds*.6,7.2,cos(a)*ds*.82); camT=camT.lerp(T1,1-exp(-dt*4)) if vt>.1 else T1; camP=camP.lerp(P1,1-exp(-dt*4)) if vt>.1 else P1
	for i in 3: var p=cam.unproject_position(LN[i].B*Vector3(camT.x-(1.4 if tall else 5.0),.0,0)+Vector3(0,.15,LN[i].z+.75)); labs[i].position=Vector2(p.x-210*U,p.y-10*U)
