extends "res://lab/base.gd"
# WHAT BREAKS FIRST? The same plank (1 m x 10 cm x 1 cm) cut from real materials, the same load on each one, rising until one is left.
# Load and bending come from the beam formula with handbook strength and stiffness; only the falling pieces are free physics.
const MT={   # name, strength MPa, stiffness GPa, snaps?, sound, colour, rough, metal, density
	ice=["ICE",1.7,9.0,true,"glass",Color(.72,.90,1.0,.62),.08,0.0],concrete=["CONCRETE",4.5,30.0,true,"stone",Color(.58,.57,.55),.9,0.0],marble=["MARBLE",11.0,55.0,true,"stone",Color(.93,.92,.90),.25,0.0],
	brick=["BRICK",7.0,14.0,true,"stone",Color(.66,.28,.17),.9,0.0],glass=["GLASS",45.0,70.0,true,"shatter",Color(.55,.9,.8,.38),.04,0.0],pine=["PINE WOOD",75.0,10.0,true,"wood",Color(.86,.66,.42),.75,0.0],oak=["OAK WOOD",100.0,12.0,true,"wood",Color(.55,.36,.2),.7,0.0],
	bamboo=["BAMBOO",150.0,17.0,true,"wood",Color(.78,.74,.36),.5,0.0],aluminium=["ALUMINUM",276.0,69.0,false,"tin",Color(.82,.84,.87),.28,1.0],steel=["STEEL",250.0,200.0,false,"plate",Color(.48,.5,.54),.32,1.0],titanium=["TITANIUM",880.0,114.0,false,"plate",Color(.66,.62,.58),.22,1.0],carbon=["CARBON FIBER",1200.0,125.0,true,"wood",Color(.07,.07,.08),.15,.3]}
const LIKE=[[1,"a bag of sugar"],[4.5,"a house cat"],[9,"a car tire"],[25,"a big suitcase"],[60,"a grown-up"],[110,"a giant panda"],[180,"a motorcycle"],[300,"a vending machine"],[500,"a horse"],[780,"a small car"],[1100,"a great white shark"]]
var N=[]; var kg=.5; var cnt:Label; var like:Label; var t0=0.0; var rate=.26; var done_=0; var gy=2.35; var order=[]; var X=3.0; var won=-1.0; var last_=0.0; var sh2
func build():
	var ids=cfg.ids; var lk=cfg.get("look","night"); var C={night=[Color(.03,.035,.06),Color(.5,.7,1),Color(1,.6,.3)],warm=[Color(.12,.07,.045),Color(1,.8,.55),Color(1,.5,.3)],lab=[Color(.80,.83,.86),Color(1,1,1),Color(.8,.9,1)],green=[Color(.04,.10,.085),Color(.7,1,.8),Color(1,.85,.4)]}[lk]; var dark=C[0].get_luminance()<.4; var ink=Color.WHITE if dark else Color(.08,.09,.12); face("Avenir Next Condensed",800)
	studio(C[0],C[0]*1.2+Color(.06,.06,.06),C[1],C[2],4.6,.75,1.7,Vector3(-.35,.8,.9)); autoslow=true; dof=.06; var bk=texmat("concrete_floor_worn_001",.35,(C[0]*3.2).lerp(Color(.6,.6,.6),.25)); put(box(Vector3(60,60,.4)),bk,Vector3(0,0,-2.6)); var st_=metal("black" if not dark else "steel"); var n=ids.size(); var cols=1 if tall else 2; var rows_=ceili(float(n)/cols)
	for k in n:
		var m=MT[ids[k]]; var r=k%rows_; var c=k/rows_; var o=Vector3((c-(cols-1)/2.0)*8.6+(.55 if tall else 0.0),((rows_-1)/2.0-r)*gy-(.95 if tall else .55),0); var mt=StandardMaterial3D.new(); mt=mat(m[5],m[6],m[7]); if ids[k] in ["pine","oak","bamboo"]: mt=texmat("wood_table_001",.55,m[5]*2.0); mt.uv1_world_triplanar=false
		if ids[k] in ["concrete","brick"]: mt=texmat("concrete_floor_worn_001",.5,m[5]*1.5); mt.uv1_world_triplanar=false
		if m[5].a<1: mt=glass(m[5],m[5].a)
		var seg=BoxMesh.new(); seg.size=Vector3(X,.13,.9); seg.subdivide_width=48; var am=seg; var nd=put(am,mt,o); wall(Vector3(.34,.9,1.2),o+Vector3(-X/2+.12,-.52,0),Basis.IDENTITY,st_); wall(Vector3(.34,.9,1.2),o+Vector3(X/2-.12,-.52,0),Basis.IDENTITY,st_); put(rbox(Vector3(X+1.4,.12,1.5),.04),st_,o+Vector3(0,-1.0,0)); body(shp("box",Vector3(X+1.4,.12,1.5)),Transform3D(Basis(),o+Vector3(0,-1.0,0)),0,.7,.1)
		var ram=Node3D.new(); root.add_child(ram); put(cyl(.2,.22,-1,40),metal("gold"),Vector3(0,.11,0),Basis.IDENTITY,ram); put(cyl(.1,1.4,-1,32),metal("chrome"),Vector3(0,.75,0),Basis.IDENTITY,ram)
		var l=text(m[0],46,0,ink,0,HORIZONTAL_ALIGNMENT_LEFT,560); var l2=text("",40,0,Color(.35,1,.5),0,HORIZONTAL_ALIGNMENT_RIGHT,420); var F=2.0*m[1]*1e6*1e-5/3.0/9.81; N.append({id=ids[k],m=m,o=o,n=nd,mt=mt,ram=ram,l=l,l2=l2,F=F,ok=true,d=0.0,mesh=seg,k=k,rr=0.0,fl=0.0})
	N.sort_custom(func(a,b): return a.F<b.F); var mx=N[n-2].F*1.25; var T=float(cfg.get("time",27)); rate=log(mx/kg)/T; camT=Vector3(0,.35 if tall else .2,0); camP=Vector3(.0,1.4,18.2 if tall else 14.5); cam.fov=44 if tall else 36; cam.position=camP; cam.look_at(camT)
	for q in N: var a=cam.unproject_position(q.o+Vector3(-X/2-.75,.95,0)); var b=cam.unproject_position(q.o+Vector3(X/2+.7,.95,0)); q.l.position=Vector2(a.x,a.y-18*U); q.l2.size.x=420*U; q.l2.position=Vector2(b.x-420*U,a.y-14*U)
	cnt=raw("0.5 KG",150,Vector2(0,.062 if tall else .03),Color(1,.86,.3) if dark else Color(.75,.3,.05)); like=raw("",44,Vector2(0,.142 if tall else .185),ink); hook(cfg.get("hook","WHAT BREAKS FIRST?"),.175 if tall else .05,ink,78,2.6); facts={materials=N.map(func(q): return q.m[0]),limits=N.map(func(q): return [q.m[0],snappedf(q.F,.1)])}
func curve(mesh:BoxMesh,d:float)->ArrayMesh:
	var a=mesh.get_mesh_arrays(); var v=a[Mesh.ARRAY_VERTEX]; var nn=a[Mesh.ARRAY_NORMAL]
	for i in v.size(): var u=clampf(absf(v[i].x)/(X/2-.12),0,1.1); var y=1.0-u*u*(1.5-.5*u); var sl=(3*u-1.5*u*u)*signf(v[i].x)/(X/2)*d; v[i].y-=d*maxf(y,-.1); nn[i]=(nn[i]+Vector3(-sl*nn[i].y,0,0)).normalized()
	a[Mesh.ARRAY_VERTEX]=v; a[Mesh.ARRAY_NORMAL]=nn; var m=ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a); return m
func snap_(q):
	q.ok=false; q.n.visible=false; order.append(q.m[0]); done_+=1; q.l2.text="BROKE  %s"%kgs(q.F) if q.m[3] else "BENT  %s"%kgs(q.F); q.l2.add_theme_color_override("font_color",Color(1,.25,.18)); q.l.modulate.a=.45; var left_=N.filter(func(z): return z.ok).size(); mark("out",q.m[0],1.0); fk=4.0; shake+=.05+.02*done_; slowmo=.5; var big_=q.m[1]
	ev(q.m[4],.95,1.0,0); ev("boom",clampf(.25+log(q.F)*.07,.2,.8),1.4); banner("%d LEFT"%left_ if left_>1 else q.m[0]+" IS GONE",Color(1,.86,.3),"",1.1) if left_>1 else null
	var pc=24 if q.m[3] else 2; var d=q.d
	if q.m[3]:   # brittle: many pieces, small near the middle
		var xs=[-X/2]; var x=-X/2; while x<X/2-.12: x+=.10+absf(x)*.22*R.randf_range(.7,1.4); xs.append(minf(x,X/2))
		for i in xs.size()-1:
			var w=xs[i+1]-xs[i]; if w<.03: continue
			for z in 2: var s=Vector3(w*.98,.125,.44); chunk(q,s,Vector3((xs[i]+xs[i+1])/2,-d*.8*(1-absf(xs[i]/(X/2))),(z-.5)*.45),Vector3(R.randf_range(-.6,.6),R.randf_range(-1,2.2),R.randf_range(.2,2.2)),5.0)
	else:
		for s in [-1,1]: chunk(q,Vector3(X/2,.12,.9),Vector3(s*X/4,-d*.5,0),Vector3(-s*.2,-.5,0),.4,Basis(Vector3.BACK,s*atan2(d,X/2)))
func chunk(q,s,p,v,w,b=Basis.IDENTITY): var n=put(box(s),q.mt,q.o+p,b); var r=body(shp("box",s),Transform3D(b,q.o+p),2,.6,.15,.6); P.body_set_state(r,PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY,v); P.body_set_state(r,PhysicsServer3D.BODY_STATE_ANGULAR_VELOCITY,Vector3(R.randfn(),R.randfn(),R.randfn())*w); bits.append([n,r,v,q.m[4]])
var bits=[]
func kgs(k): return "%.1f KG"%k if k<10 else "%d KG"%roundi(k)
func tick(dt):
	hooks(); relax(cnt); t0+=dt; var go=won<0
	if go and t0>.5: kg*=exp(rate*dt*(1.0 if slowmo<=0 else .5))
	cnt.text=kgs(kg); like.text=""; for q in LIKE: if kg>=q[0]: like.text="like "+q[1]
	like.modulate.a=clampf((vt-2.7)*3,0,1); if like.text!=get_meta("lk",""): set_meta("lk",like.text); pop(cnt,1.18); ev("tick",.3,.9)
	for q in N:
		if q.ok:
			var f=kg*9.81; var d=f/(4*q.m[2]*1e9*1e-7)*X; var near=clampf(kg/q.F,0,1); q.d=minf(d,.80); var jit=(R.randf_range(-.006,.006) if near>.82 else 0.0); q.n.mesh=curve(q.mesh,q.d+jit); q.ram.position=q.o+Vector3(0,.065-q.d,0); q.l2.text="%d%%"%int(near*100); q.l2.add_theme_color_override("font_color",Color(.35,1,.5).lerp(Color(1,.75,.15),clampf(near*1.6,0,1)).lerp(Color(1,.2,.12),clampf((near-.7)*3.3,0,1)))
			q.fl-=dt; if near>.75 and q.fl<0: q.fl=R.randf_range(.35,.8)*(1.3-near); ev("tok" if q.m[4] in ["wood","stone"] else "tick",.25*near,R.randf_range(.6,.9))
			if go and kg>=q.F and N.filter(func(z): return z.ok).size()>1: snap_(q)
		else: q.rr+=dt; q.ram.position=q.o+Vector3(0,maxf(-.8,.065-q.d-q.rr*3.0) if q.rr<.25 else minf(1.0,-.8+q.rr*1.5),0)
	for b in bits: b[0].transform=P.body_get_state(b[1],PhysicsServer3D.BODY_STATE_TRANSFORM); var v=P.body_get_state(b[1],PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY); if (v-b[2]).length()>2.0: ev(b[3] if b[3]!="shatter" else "glass",clampf((v-b[2]).length()/14,.05,.5),R.randf_range(.8,1.2)); b[2]=v
	if go and N.filter(func(z): return z.ok).size()==1:
		won=vt; var w=N.filter(func(z): return z.ok)[0]; facts.winner=w.m[0]; facts.order=order; facts.kg=roundi(kg); banner(w.m[0]+" WINS",Color(.4,1,.55),"still holding %s"%kgs(kg),99.0); w.l2.text="WINS"; ev("cheer",.6); mark("win",w.m[0],1.0); finish(3.2)
	prog=float(done_)/(N.size()-1); camP=Vector3(sin(vt*.35)*1.1,1.4+.2*sin(vt*.5),18.2 if tall else 14.5)
