extends "res://lab/base.gd"
# WHICH SHAPE ROLLS BEST? Wheels with 3, 4, 5, 6, 8 and endless corners go down the same hill with different ground.
const NM={3:"TRIANGLE",4:"SQUARE",5:"PENTAGON",6:"HEXAGON",7:"HEPTAGON",8:"OCTAGON",12:"12 SIDES",40:"CIRCLE"}
var Wh=[]; var lw=1.5; var prof=[]; var fin=0.0; var cnt:Label; var order=[]; var camX=0.0; var won=-1.0; var gate=[]; var X0=-2.0; var go=false; var rows=[]; var kinds=[]; var stuckT=0.0; var zone=-1; var zl:Label
func build():
	autoslow=true; dof=.06; face("Avenir Next Condensed",800); if cfg.has("sky"): sky(cfg.sky,.95); env.fog_enabled=false
	else: var c=Color.from_hsv(cfg.get("hue",.55),.45,.62); studio(c,c*.9,Color(1,1,1),Color(1,.92,.85),3.2,.8,1.9,Vector3(-.4,1,.6)); env.fog_enabled=true; env.fog_mode=1; env.fog_light_color=c; env.fog_depth_begin=30; env.fog_depth_end=90
	var S=cfg.get("shapes",[3,4,6,8,40]); var n=S.size(); var ln=float(cfg.get("length",64)); var x=-5.0; var y=0.0; prof.append(Vector2(x,y)); kinds=cfg.get("zones",["smooth","bumps","steps","gaps"]); var zl_=ln/kinds.size(); prof.append(Vector2(0,-.2)); x=0; y=-.2
	for z in kinds.size():
		var xe=(z+1)*zl_; match kinds[z]:
			"smooth": while x<xe: x+=2.0; y-=.92; prof.append(Vector2(x,y))
			"bumps": while x<xe: x+=.5; y-=.25; prof.append(Vector2(x,y+.13*(1 if int(x*2)%4<2 else -1)))
			"steps": while x<xe: x+=1.5; prof.append(Vector2(x,y)); y-=.72; prof.append(Vector2(x+.02,y))
			"waves": while x<xe: x+=.4; y-=.2; prof.append(Vector2(x,y+.30*sin(x*1.3)))
			"gaps": while x<xe: x+=1.6; y-=.75; prof.append(Vector2(x,y)); prof.append(Vector2(x+.05,y-.35)); prof.append(Vector2(x+.5,y-.40)); prof.append(Vector2(x+.55,y-.13)); x+=.55; y-=.13
	fin=x; for k in 12: x+=2; y-=.15; prof.append(Vector2(x,y))
	var s=SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES); var w=n*lw; var Z0=-w/2
	for i in prof.size()-1: var a=prof[i]; var b=prof[i+1]; for tr in [[Vector3(a.x,a.y,Z0),Vector3(b.x,b.y,Z0),Vector3(b.x,b.y,-Z0)],[Vector3(a.x,a.y,Z0),Vector3(b.x,b.y,-Z0),Vector3(a.x,a.y,-Z0)],[Vector3(a.x,a.y,-Z0),Vector3(b.x,b.y,-Z0),Vector3(b.x,b.y-9,-Z0)],[Vector3(a.x,a.y,-Z0),Vector3(b.x,b.y-9,-Z0),Vector3(a.x,a.y-9,-Z0)]]: for v in tr: s.add_vertex(v)
	s.generate_normals(); var me=s.commit(); var gm=texmat(cfg.get("ground","concrete_floor_worn_001"),.35,Color(1.15,1.15,1.15)); gm.cull_mode=BaseMaterial3D.CULL_DISABLED; put(me,gm)
	for i in prof.size()-1: var a=prof[i]; var b=prof[i+1]; var d=b-a; var L=d.length(); if L>.001: var an=d.angle(); var t=.6; var mid=(a+b)/2-Vector2(-sin(an),cos(an))*t/2*(1 if d.x>0 else 1); body(shp("box",Vector3(L+.01,t,w)),Transform3D(Basis(Vector3.BACK,an),Vector3(mid.x,mid.y,0)),0,.75,.1)
	for k in n+1: var z=Z0+k*lw; for i in range(0,prof.size()-1): var a=prof[i]; var b=prof[i+1]; if b.x-a.x>.3: var d=b-a; put(box(Vector3(d.length(),.03,.05)),glow(Color(1,.8,.3),.8),Vector3((a.x+b.x)/2,(a.y+b.y)/2+.02,z),Basis(Vector3.BACK,d.angle()))
	for k in n:
		var c=int(S[k]); var z=Z0+(k+.5)*lw; var R0=.62*pow(TAU/2/(c/2.0*sin(TAU/c)),.5); var h=PackedVector3Array(); for i in c: for q in [-.3,.3]: h.append(Vector3(cos(i*TAU/c)*R0,sin(i*TAU/c)*R0,q))   # the same area for every shape
		var col=Color.from_hsv(fmod(cfg.get("hue",.55)+.45+k*.17,1),.72,.95); var m=mat(col,.28,0,{clearcoat_enabled=true}); var mesh=cyl(R0,.6,-1,c); var nd=Node3D.new(); root.add_child(nd); put(mesh,m,Vector3.ZERO,Basis(Vector3.RIGHT,PI/2)*Basis(Vector3.UP,PI/2 if c%2 else PI/2),nd); put(cyl(.16,.66,-1,32),metal("chrome"),Vector3.ZERO,Basis(Vector3.RIGHT,PI/2),nd); put(box(Vector3(R0*.8,.07,.64)),mat(Color.WHITE,.4),Vector3(R0*.4,0,0),Basis.IDENTITY,nd)
		var b=body(shp("hull",h) if c<40 else shp("cyl",Vector2(R0,.6)),Transform3D(Basis(),Vector3(X0,1.3,z)),2,.8,.12,2.0)
		if c>=40: P.body_remove_shape(b,0); P.body_add_shape(b,shp("cyl",Vector2(R0,.6)),Transform3D(Basis(Vector3.RIGHT,PI/2)))
		P.body_set_axis_lock(b,PhysicsServer3D.BODY_AXIS_LINEAR_Z,true); P.body_set_axis_lock(b,PhysicsServer3D.BODY_AXIS_ANGULAR_X,true); P.body_set_axis_lock(b,PhysicsServer3D.BODY_AXIS_ANGULAR_Y,true); P.body_set_param(b,PhysicsServer3D.BODY_PARAM_ANGULAR_DAMP,.05); Wh.append({b=b,n=nd,c=c,nm=NM.get(c,"%d SIDES"%c),col=col,z=z,p=Vector3(X0,1.3,z),v=Vector3.ZERO,f=0.0,st=0.0}); rows.append(raw("",44,Vector2(0,0),col)); rows[k].horizontal_alignment=0
	gate=[wall(Vector3(.2,3,w),Vector3(X0+1.0,1.2,0),Basis.IDENTITY,null),put(box(Vector3(.12,1.0,w)),metal("gold"),Vector3(X0+1.0,.5,0))]
	for i in 16: for q in 2: put(box(Vector3(.4,.03,w/16)),mat(Color.WHITE if (i+q)%2 else Color(.03,.03,.03),.6),Vector3(fin+q*.4,prof_y(fin)+.03,Z0+(i+.5)*w/16))
	zl=raw("",60,Vector2(0,.15 if tall else .16),Color(1,.86,.3)); hook(cfg.get("hook","WHICH SHAPE ROLLS BEST?"),.075 if tall else .05,Color.WHITE,82,3.0); cam.fov=44 if tall else 38; camP=Vector3(X0-3,4,11); camT=Vector3(X0,0,0); cnt=raw("",50,Vector2(0,.9),Color.WHITE)
func prof_y(x):
	for i in prof.size()-1: if x>=prof[i].x and x<=prof[i+1].x: return lerpf(prof[i].y,prof[i+1].y,(x-prof[i].x)/maxf(.001,prof[i+1].x-prof[i].x))
	return prof[-1].y
func tick(dt):
	hooks(); if vt>1.5 and not go: go=true; P.free_rid(gate[0]); gate[1].visible=false; ev("horn",.5); for w in Wh: P.body_set_state(w.b,PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY,Vector3(3.2,0,0))
	for w in Wh:
		var x=P.body_get_state(w.b,PhysicsServer3D.BODY_STATE_TRANSFORM); w.n.transform=x; var v=P.body_get_state(w.b,PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY); var d=(v-w.v-Vector3(0,-9.81*dt,0)).length(); w.v=v; w.p=x.origin; if d>1.6: ev("wood" if w.c<12 else "tok",clampf(d/12,.05,.7),clampf(.6+w.c*.05,.6,1.2)*R.randf_range(.92,1.08),(w.p.x-camX)*.08)
		w.st=w.st+dt if go and v.length()<.35 and w.f==0 else 0.0
		if w.st>.55: w.st=0; P.body_set_state(w.b,PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY,Vector3(2.4,2.6,0)); P.body_set_state(w.b,PhysicsServer3D.BODY_STATE_ANGULAR_VELOCITY,Vector3(0,0,-5)); ev("boing",.1,.8,0,.4)
		if w.f==0 and w.p.x>fin: w.f=vt; order.append(w.nm); ev("ding",.5); if order.size()==1: slowmo=.9; won=vt; ev("cheer",.6); banner(w.nm+" WINS",w.col,"",99.0); mark("win",w.nm,1.0); fk=5.0
	var L=Wh.duplicate(); L.sort_custom(func(a,b): return (a.f if a.f>0 else 1e6-a.p.x)<(b.f if b.f>0 else 1e6-b.p.x)); var lead=L[0].p.x; var z=clampi(int(lead/(fin/kinds.size())),0,kinds.size()-1)
	if z!=zone and go and lead>0 and won<0: zone=z; zl.text="NEXT: "+{smooth="SMOOTH HILL",bumps="BUMPS",steps="STAIRS",waves="WAVES",gaps="HOLES"}[kinds[z]] if z>0 else {smooth="SMOOTH HILL",bumps="BUMPS",steps="STAIRS",waves="WAVES",gaps="HOLES"}[kinds[z]]; pop(zl,1.3); mark("step",zl.text,.5); ev("whoosh",.2,1.0)
	relax(zl); zl.modulate.a=clampf((vt-3.0)*3,0,1)
	for i in Wh.size(): var r=L.find(Wh[i]); var l=rows[i]; l.text="%d  %s"%[r+1,Wh[i].nm]; var ty=Vector2((60 if tall else 60)*U,((.205 if tall else .24)+r*(.030 if tall else .055))*H); l.position=l.position.lerp(ty,.2) if vt>.1 else ty; l.modulate.a=clampf((vt-3.0)*3,0,1)
	var g2=L[1].p.x; var mid=lead-clampf((lead-g2)*.5,0,2.2); camX=lerpf(camX,minf(mid+clampf(L[0].v.x,0,12)*.36,fin+2),1-exp(-dt*3.4)); var gy=prof_y(camX); var ds=13.5 if tall else 11.5; var a=.55+.12*sin(vt*.3); camT=camT.lerp(Vector3(camX+.4,gy+.8,0),1-exp(-dt*5)); camP=Vector3(camX+sin(a)*ds*.75,gy+5.4,cos(a)*ds) if vt>.1 else Vector3(camX+5,gy+5,11); prog=clampf(lead/fin,0,.98)
	if (won>0 and (vt>won+3.2 or order.size()>=Wh.size())) and endAt<0: facts={winner=order[0],order=order,shapes=Wh.map(func(q): return q.nm),zones=kinds}; finish(1.4)
	if vt>70 and endAt<0: facts={winner=L[0].nm,order=order,shapes=Wh.map(func(q): return q.nm),zones=kinds}; finish(.5)
