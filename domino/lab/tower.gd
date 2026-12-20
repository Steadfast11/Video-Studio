extends "res://lab/base.gd"
# THE TOWER: one endless machine. Marbles with names fall from floor to floor, every floor is another game (lab/stages/*.gd),
# some leave on every floor, one is left at the bottom. One continuous world, no cuts. With one floor it is a Short.
const MR=.36
const PALS={   # air, light, accent, pool dark, pool bright
	lava=[Color(.13,.035,.022),Color(1,.5,.2),Color(1,.36,.08),Color(.10,.01,.0),Color(1,.33,.05)],ice=[Color(.08,.17,.27),Color(.6,.85,1),Color(.25,.8,1),Color(.01,.06,.10),Color(.35,.8,1)],
	mint=[Color(.60,.84,.77),Color(1,1,1),Color(.02,.55,.45),Color(.1,.5,.45),Color(.75,1,.93)],candy=[Color(.95,.66,.76),Color(1,1,1),Color(.10,.62,.80),Color(.8,.3,.5),Color(1,.8,.9)],
	toxic=[Color(.045,.14,.08),Color(.75,1,.55),Color(.45,1,.15),Color(.01,.07,.02),Color(.4,1,.15)],gold=[Color(.20,.13,.05),Color(1,.8,.45),Color(1,.72,.2),Color(.12,.06,.0),Color(1,.65,.15)],
	night=[Color(.05,.06,.17),Color(.55,.6,1),Color(.45,.4,1),Color(.01,.01,.08),Color(.35,.3,1)],sky=[Color(.42,.66,.92),Color(1,.98,.93),Color(1,.75,.12),Color(.05,.3,.6),Color(.5,.85,1)],
	sunset=[Color(.62,.30,.24),Color(1,.75,.5),Color(1,.82,.35),Color(.3,.05,.12),Color(1,.45,.3)],violet=[Color(.17,.06,.22),Color(1,.6,1),Color(.95,.3,1),Color(.08,.0,.10),Color(.85,.25,1)],
	sand=[Color(.83,.68,.48),Color(1,.96,.88),Color(.85,.32,.12),Color(.45,.25,.1),Color(1,.85,.55)],steel=[Color(.18,.20,.23),Color(.9,.95,1),Color(.95,.95,1),Color(.05,.06,.08),Color(.55,.65,.75)]}
var M=[]; var F=[]; var fi=-1; var S=null; var state="intro"; var ts=0.0; var solo=false; var focus=null; var bsh:RID; var path={}; var chips=[]; var tt:Label; var rl:Label; var left:Label; var rd:Label;
var air; var goal_air; var pool_m=[]; var chapters=[]; var outs=[]; var lead_r=0.0; var conf=null; var winner=null; var vs=1.0; var total=0.0; var asked=false; var came=false
func build():
	var fl=cfg.floors; solo=fl.size()==1; vs=1.3 if tall else 1.0; autoslow=true; dof=.07; bsh=shp("ball",MR); var p=PALS[fl[0].pal]; face("Avenir Next Condensed",800)
	studio(p[0],Color(.42,.42,.46),Color(1,.97,.92),Color(.85,.92,1),3.4,.5,2.0,Vector3(-.45,1,.5)); env.fog_sky_affect=0.0; env.fog_enabled=true; env.fog_mode=1; env.fog_depth_begin=26; env.fog_depth_end=64; env.fog_light_color=p[0]; air=p[0]; goal_air=p[0]; sun.directional_shadow_max_distance=46; cam.fov=50 if tall else 40
	bk=ShaderMaterial.new(); bk.shader=Shader.new(); bk.shader.code="shader_type spatial; render_mode unshaded,cull_front,fog_disabled,shadows_disabled,depth_draw_never; uniform vec3 a; uniform vec3 g; varying vec3 d; void vertex(){ d=VERTEX; } void fragment(){ vec3 n=normalize(d); float h=n.y; vec3 c=mix(a*.45,a*1.25+.012,smoothstep(-.75,.35,h)); c+=g*.16*exp(-pow(abs(h+.05)*3.2,2.)); ALBEDO=c; }"; bk.set_shader_parameter("g",Vector3(p[2].r,p[2].g,p[2].b)); dome=put(ball(60,48),bk); dome.cast_shadow=0; dome.sorting_offset=-100
	var y=0.0; for i in fl.size(): floor_(i,y); y-=F[i].drop if i<2 else 0.0; if i==1: break
	for x in [-1,1]: put(box(Vector3(.5,900,.5)),metal("black"),Vector3(x*13.5,-400,-13)); put(box(Vector3(.12,900,.12)),glow(Color(.8,.85,1),.6),Vector3(x*13.2,-400,-12.7))
	var ring=field(box(Vector3(.09,26,.09)),26*14,glow(Color(1,1,1).lerp(p[2],.4),.55)); for q in ring.instance_count: var an=(q%26)*TAU/26; ring.set_instance_transform(q,Transform3D(Basis(),Vector3(cos(an)*25,20-(q/26)*36.0+6*sin(q*2.1),sin(an)*25)))   # far light posts give depth
	var n=cfg.cast.size(); for i in n: M.append(marble(i,cfg.cast[i]))
	for i in n: hold(M[i],F[0].o+F[0].place(i,n))
	hud_(n); enter(0); hook(cfg.get("hook","WHICH ONE SURVIVES?"),.12 if tall else .10,Color.WHITE,84 if tall else 96,3.0 if solo else 4.6)
	var v=F[0].view(); camT=F[0].o+v[1]; camP=camT+(v[0]-v[1])*(vs if solo else .62); if tall: camT.y+=F[0].lift; camP.y+=F[0].lift
func floor_(i:int,y:float):
	var c=cfg.floors[i]; var s=load("res://lab/stages/%s.gd"%c.s).new(); s.T=self; s.o=Vector3(0,y,0); s.need=int(c.k); s.pal=PALS[c.pal]; s.hard=float(i)/maxf(1,cfg.floors.size()-1) if not solo else float(c.get("hard",.35)); s.solo=solo; s.build(); F.append(s)
	var pm=MeshInstance3D.new(); var sh=ShaderMaterial.new(); sh.shader=Shader.new(); sh.shader.code="shader_type spatial; render_mode cull_disabled; uniform vec3 a; uniform vec3 b; uniform float tm; uniform float e; uniform sampler2D n:repeat_enable,filter_linear_mipmap; varying vec3 w; void vertex(){ w=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz; } void fragment(){ vec2 p=w.xz*.11; float q=texture(n,p+vec2(tm*.011,tm*.007)).r*.6+texture(n,p*2.3-vec2(tm*.016,-tm*.009)).r*.4; float k=smoothstep(.38,.72,q); k*=k; float r=length(w.xz)/9.2; ALBEDO=mix(a,b*.35,.25+.5*q); ROUGHNESS=.1; SPECULAR=.6; EMISSION=(b*k*.5+b*.07)*e*(.35+.8*r*r); }"
	sh.set_shader_parameter("a",Vector3(s.pal[3].r,s.pal[3].g,s.pal[3].b)); sh.set_shader_parameter("b",Vector3(s.pal[4].r,s.pal[4].g,s.pal[4].b)); sh.set_shader_parameter("e",1.2 if s.pal[0].get_luminance()<.3 else .22); sh.set_shader_parameter("n",noise_()); put(cyl(9.2,.3,-1,96),sh,Vector3(0,y+s.pool,0)); pool_m.append(sh)
	var tr=TorusMesh.new(); tr.inner_radius=9.1; tr.outer_radius=9.6; tr.rings=96; put(tr,metal("steel"),Vector3(0,y+s.pool,0))
	if s.shelf!=null: put(rbox(Vector3(9.4,.14,.95),.05),mat(Color(.1,.6,.3),.35,0,{emission_enabled=true,emission=Color(.1,.9,.35),emission_energy_multiplier=.25}),s.o+s.shelf-Vector3(0,MR+.08,0))
	return s
var _n=null
func noise_():
	if _n: return _n
	var z=FastNoiseLite.new(); z.frequency=.012; z.fractal_octaves=4; _n=NoiseTexture2D.new(); _n.seamless=true; _n.width=512; _n.height=512; _n.generate_mipmaps=true; _n.noise=z; return _n
# ---------- marbles ----------
func marble(i:int,c:Dictionary)->Dictionary:
	var a=Color(c.a); var b=Color(c.b); var im=Image.create(128,64,false,Image.FORMAT_RGB8)
	for y in 64: for x in 128: var u=(y+.5)/64+.05*sin(x*TAU/128*3); im.set_pixel(x,y,b if absf(u-.5)<.085 or u<.10 or u>.90 else a)
	im.generate_mipmaps(); var m=mat(Color.WHITE,.13,0,{albedo_texture=ImageTexture.create_from_image(im),clearcoat_enabled=true,clearcoat=.8,metallic_specular=.6}); var nd=put(ball(MR,48),m); var l=Label3D.new(); l.text=c.s; l.font=font; l.font_size=150; l.outline_size=44; l.outline_modulate=Color(0,0,0,.85); l.modulate=Color.WHITE; l.billboard=BaseMaterial3D.BILLBOARD_ENABLED; l.pixel_size=MR*{1:.0105,2:.0088,3:.0069}.get(c.s.length(),.0056); l.render_priority=2; l.outline_render_priority=1; root.add_child(l)
	var rid=body(bsh,Transform3D(),2,.5,.35,1.0); P.body_set_param(rid,PhysicsServer3D.BODY_PARAM_ANGULAR_DAMP_MODE,1); P.body_set_param(rid,PhysicsServer3D.BODY_PARAM_ANGULAR_DAMP,.25); return {i=i,n=c.n,s=c.s,a=a,c=b,b=rid,node=nd,lab=l,p=Vector3.ZERO,v=Vector3.ZERO,pv=Vector3.ZERO,mode="hold",an=null,dead=false}
func hold(m,p:Vector3): m.mode="hold"; m.p=p; m.v=Vector3.ZERO; P.body_set_mode(m.b,PhysicsServer3D.BODY_MODE_STATIC); P.body_set_collision_layer(m.b,0); P.body_set_collision_mask(m.b,0); P.body_set_state(m.b,PhysicsServer3D.BODY_STATE_TRANSFORM,Transform3D(m.node.basis.orthonormalized(),p))
func release(m,p:Vector3,v:Vector3): P.body_set_mode(m.b,PhysicsServer3D.BODY_MODE_RIGID); P.body_set_collision_layer(m.b,1); P.body_set_collision_mask(m.b,1); P.body_set_state(m.b,PhysicsServer3D.BODY_STATE_TRANSFORM,Transform3D(m.node.basis.orthonormalized(),p)); P.body_set_state(m.b,PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY,v); P.body_set_state(m.b,PhysicsServer3D.BODY_STATE_ANGULAR_VELOCITY,Vector3.ZERO); m.mode="play"; m.p=p; m.v=v; m.pv=v; m.an=null
func hop(m,to:Vector3,d:float,h:float,then=Callable()): var f=m.p; hold(m,m.p); m.mode="hop"; m.an={f=f,to=to,d=maxf(d,.05),h=h,t=0.0,then=then}
func save(m):   # done with this floor
	if m.mode=="out" or m.mode=="safe": return
	var k=M.filter(func(q): return q.mode=="safe").size(); hop(m,S.o+(S.shelf if S.shelf!=null else Vector3(0,3,-5))+Vector3((k%12-5.5)*.77,0,0),.5,.8,func(): m.mode="safe"); m.mode="safe"
func eject(m):   # thrown off the front, into the liquid
	if m.mode!="out": return
	P.body_set_collision_layer(m.b,0); P.body_set_collision_mask(m.b,0)
	P.body_set_mode(m.b,PhysicsServer3D.BODY_MODE_RIGID); P.body_set_state(m.b,PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY,Vector3(R.randf_range(-1.5,1.5),5.0,4.2)); P.body_set_axis_lock(m.b,PhysicsServer3D.BODY_AXIS_LINEAR_Z,false)
func alive()->Array: return M.filter(func(m): return not m.dead)
func out(m):
	if m.dead: return
	if S.need<=0: m.mode="lost"; return
	S.need-=1; m.dead=true; m.mode="out"; outs.append(m.n); var a=alive().size(); left.text=str(a); pop(left,1.5); mark("out",m.n,1.0); fk=5.0; shake+=.03; ev("aww",.22,1.0,0,2.2); ev("pop",.5,.8)
	if not (solo and a<=1): banner(m.n.to_upper()+" IS OUT",m.a)
	if S.need<=0: slowmo=.55; S.stop(); state="settle"; ts=0.0
# ---------- text ----------
func hud_(n:int):
	var many=n>28
	var w=(150 if n>14 else 190) if not tall else (172 if n>12 else 208); var hh=(44 if not tall else 50); var cols=(2 if n>14 else 1) if not tall else (5 if n>12 else 4); var gap=8
	if many: w=78; hh=44; cols=5; gap=6
	for i in n:
		var q=PanelContainer.new(); var s=StyleBoxFlat.new(); s.bg_color=M[i].a; s.set_corner_radius_all(int(9*U)); s.border_color=M[i].c; s.border_width_left=int(9*U); s.content_margin_left=(12 if not many else 4)*U; q.add_theme_stylebox_override("panel",s); hud.add_child(q); q.custom_minimum_size=Vector2(w,hh)*U; q.size=Vector2(w,hh)*U
		var rows_=ceili(float(n)/cols); var c=i/rows_ if not tall else i%cols; var r=i%rows_ if not tall else i/cols; q.position=(Vector2(44+c*(w+gap),196+r*(hh+gap))*U if not tall else Vector2((1080-cols*(w+gap)+gap)/2.0+c*(w+gap),335+r*(hh+gap))*U)
		var l=Label.new(); l.text=M[i].n.to_upper() if not many else M[i].s; l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER if many else HORIZONTAL_ALIGNMENT_LEFT; l.add_theme_font_override("font",font); l.add_theme_font_size_override("font_size",int((27 if not tall else 31)*U)); l.add_theme_color_override("font_color",Color.WHITE if M[i].a.get_luminance()<.55 else Color(.08,.08,.1)); l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER; l.clip_text=true; q.add_child(l); chips.append(q); q.modulate.a=0.0
	rd=raw("",34,Vector2(0,.035) if not tall else Vector2(0,.055),Color(1,1,1,.75)); tt=raw("",84 if not tall else 92,Vector2(0,.062) if not tall else Vector2(0,.072),Color.WHITE); rl=raw("",40 if not tall else 46,Vector2(0,.152) if not tall else Vector2(0,.128),Color(1,1,1,.9)); left=raw(str(n),150 if not tall else 120,Vector2(.82,.035) if not tall else Vector2(.74,.052),Color(1,.86,.3)); left.size.x=.16*W if not tall else .24*W; left.position.x=.82*W if not tall else .75*W
	var lf=raw("LEFT",34,Vector2(0,.175 if not tall else .118),Color(1,.86,.3)); lf.size.x=left.size.x; lf.position.x=left.position.x; set_meta("lf",lf)
var ttl=0.0
func title_(t:String): tt.text=t; tt.add_theme_font_size_override("font_size",int(U*(84.0 if not tall else minf(92.0,1380.0/t.length()))))
# ---------- the way down ----------
func enter(i:int):
	S=F[i]; fi=i; S.L=alive(); S.need=S.L.size()-1 if i+1>=cfg.floors.size() else S.need
	state="intro"; ts=0.0; S.t=0.0; goal_air=S.pal[0]; var N=cfg.floors.size(); rd.text="" if solo else ("ROUND %d OF %d"%[i+1,N]); title_(S.title); rl.text=S.rule; ttl=1e9 if solo else 5.5; chapters.append({t=snappedf(vt,.1),n=S.title.capitalize()})
	if i+2<=N and F.size()<=i+1 and i+1<N: floor_(i+1,S.o.y-S.drop)
func track(i:int):   # rail from floor i to floor i+1
	var a=F[i]; var b=F[i+1]; var gy=a.o.y+(a.shelf.y if a.shelf!=null and a.shelf.y<0 else .9); var c=Curve3D.new(); c.bake_interval=.08; var y1=b.o.y+(b.place(0,6).y+1.6); var y0=gy-.5; var turns=maxi(2,roundi((y0-y1)/4.2)); var pts=[Vector3(6.4,gy,0),Vector3(7.6,gy-.15,0)]; var N=turns*26
	for k in N+1: var u=float(k)/N; var an=PI-u*turns*TAU; pts.append(Vector3(11.2+cos(an)*2.0,lerpf(y0,y1,u),sin(an)*2.0))
	pts.append(Vector3(7.6,y1-.1,0)); pts.append(Vector3(6.2,y1-.15,0))
	for k in pts.size(): var d=(pts[mini(k+1,pts.size()-1)]-pts[maxi(k-1,0)])/6.0; c.add_point(pts[k],-d,d)
	var st_=SurfaceTool.new(); st_.begin(Mesh.PRIMITIVE_TRIANGLES); var L=c.get_baked_length(); var n=int(L/.22)
	for s in [-1,1]:
		var pr=null
		for k in n+1:
			var q=c.sample_baked(L*k/n); var d=(c.sample_baked(minf(L,L*k/n+.1))-c.sample_baked(maxf(0,L*k/n-.1))).normalized(); var sd=d.cross(Vector3.UP).normalized(); var ring=[]; var ctr=q+sd*s*.24-Vector3(0,MR*.78,0)
			for e in 6: var nn=sd*cos(e*TAU/6)+Vector3.UP*sin(e*TAU/6); ring.append([ctr+nn*.055,nn])
			if pr: for e in 6: for z in [[pr,e],[ring,e],[ring,(e+1)%6],[pr,e],[ring,(e+1)%6],[pr,(e+1)%6]]: st_.set_normal(z[0][z[1]][1]); st_.add_vertex(z[0][z[1]][0])
			pr=ring
	put(st_.commit(),mat(b.pal[2].lerp(Color.WHITE,.25),.22,.35,{emission_enabled=true,emission=b.pal[2],emission_energy_multiplier=.35})); for y in range(int((y0-y1)/4.2)+1): put(cyl(.06,4.0,-1,12),metal("steel"),Vector3(11.2,y0-y*4.2,0),Basis(Vector3.BACK,PI/2))
	put(cyl(.16,y0-y1+3,-1,24),metal("steel"),Vector3(11.2,(y0+y1)/2,0)); path={c=c,L=L}
func go():
	track(fi); state="ride"; ts=0.0; var q=alive(); var n=q.size(); lead_r=0.0
	if not came and cfg.has("comeback") and fi==int(cfg.comeback) and outs.size()>3:   # one of the lost ones returns
		came=true; var d=M.filter(func(m): return m.dead and m.mode=="gone"); if d.size(): var m=d[R.randi()%d.size()]; m.dead=false; outs.erase(m.n); m.node.visible=true; m.lab.visible=true; m.p=S.o+Vector3(5,10,0); hold(m,m.p); q.append(m); left.text=str(n+1); pop(left,1.5); banner(m.n.to_upper()+" IS BACK",Color(.3,1,.5),"One marble gets a second chance",3.0); ev("cheer",.5); ts=-2.2; n+=1; mark("twist","comeback",.9)
	for i in n: var m=q[i]; m.ri=i; m.rs=-1.0; m.mode="wait"; hold(m,m.p); m.mode="wait"
	var nx=F[fi+1]; title_(nx.title); rl.text=nx.rule; rd.text="NEXT: ROUND %d OF %d"%[fi+2,cfg.floors.size()]; ttl=1e9
	if fi+2==cfg.floors.size(): var w=alive().map(func(m): return m.n.to_upper()); banner(" OR ".join(w)+"?" if w.size()<4 else "WHO WINS THE FINAL?",Color(1,.86,.3),"Write your guess before it starts",6.5); asked=true
func ride(dt):
	var all=true; var nx=F[fi+1]; var q=alive(); var sp=13.5; var ld=0.0
	for m in q:
		if m.mode=="wait":
			all=false
			if ts>m.ri*minf(.17,6.0/q.size()): hop(m,path.c.sample_baked(0),.5,1.2,func(): m.mode="rail"; m.rs=0.0); m.mode="hop"
		elif m.mode=="rail":
			all=false; m.rs+=dt*sp*clampf(.35+m.rs/5.0,.35,1.0); var p=path.c.sample_baked(minf(m.rs,path.L)); roll(m,p); ld=maxf(ld,m.rs)
			if R.randf()<dt*2.2: ev("clink",.05+.05*R.randf(),R.randf_range(.6,.8),.3)
			if m.rs>=path.L: hop(m,nx.o+nx.place(m.ri,q.size()),.55,1.0,func(): m.mode="hold"; ev("clink",.25,R.randf_range(.8,1.1)))
		elif m.mode=="hop": all=false
	lead_r=maxf(lead_r,ld); if all and ts>.5: enter(fi+1)
func roll(m,p:Vector3): var d=p-m.p; m.p=p; var l=d.length(); if l>.0001: var ax=Vector3.UP.cross(d/l); m.node.basis=(Basis(ax.normalized(),l/MR)*m.node.basis).orthonormalized() if ax.length()>.01 else m.node.basis
# A floor may never hang: a marble that stops moving gets a push, and after CAP seconds the last ones are out.
const CAP=75.0
var idle={}
func watch(dt):
	if state!="play" or S.waits and S.t<CAP: return
	for m in S.live(): idle[m.i]=idle.get(m.i,0.0)+dt if m.v.length()<.05 else 0.0; if idle[m.i]>6: idle[m.i]=0.0; P.body_apply_central_impulse(m.b,Vector3(R.randf_range(-1,1),1.5,R.randf_range(-.3,.3))*1.6)
	if S.t<CAP or fmod(S.t,.8)>dt: return
	var l=S.L.filter(func(m): return m.mode in ["play","hold"]); if l.is_empty(): l=S.L.filter(func(m): return m.mode=="safe")
	if l.size(): if not has_meta("capd%d"%fi): set_meta("capd%d"%fi,1); twist("TIME IS UP"); slowf.append(S.title)
	if l.size(): var m=l[R.randi()%l.size()]; P.body_set_state(m.b,PhysicsServer3D.BODY_STATE_TRANSFORM,Transform3D(Basis(),m.p)); out(m); eject(m)
var slowf=[]; var bk; var dome; var acc_=Color(.5,.5,.5)
# ---------- every step ----------
func phys(dt): if S: S.phys(dt)
func tick(dt):
	ts+=dt; hooks(); for q in [left,tt]: relax(q)
	for m in M:
		if m.an!=null:
			var a=m.an; a.t+=dt; var u=minf(1.0,a.t/a.d); var p=a.f.lerp(a.to,u)+Vector3(0,4*a.h*u*(1-u),0); roll(m,p); if u>=1: m.an=null; if m.mode=="hop": m.mode="hold"
			if u>=1 and a.then.is_valid(): a.then.call()
		elif m.mode in ["play","out","lost"]:
			var x=P.body_get_state(m.b,PhysicsServer3D.BODY_STATE_TRANSFORM); m.v=P.body_get_state(m.b,PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY); m.p=x.origin; m.node.basis=x.basis; var d=(m.v-m.pv-Vector3(0,-9.81*dt,0)).length(); m.pv=m.v; if d>1.3: ev("clink",clampf(d/10,.06,.8),R.randf_range(.85,1.12),(m.p.x-S.o.x)*.12)
			if m.mode=="play" and state!="intro" and m.p.y<S.o.y+S.low:
				out(m); if m.mode=="lost": hop(m,S.o+Vector3(0,1.5,3.0),.6,1.5); m.mode="hop"
			if m.p.y<S.o.y+S.pool+.2: if m.mode=="out": ev("splash",.55,R.randf_range(.8,1.1),m.p.x*.1); m.mode="gone"; m.node.visible=false; m.lab.visible=false; hold(m,Vector3(0,900,0)); m.mode="gone"
		m.node.position=m.p; var cd=(cam.position-m.p).normalized(); m.lab.position=m.p+cd*MR*1.06
	match state:
		"intro":
			var w=(.9 if solo else (4.4 if fi==0 else 1.1))
			if ts>w:
				state="play"; ts=0.0; if not S.waits: for m in S.L: release(m,m.p,Vector3.ZERO)
				S.begin(); ev("horn",.35)
		"play":
			S.t+=dt; S.tick(dt); watch(dt); if OS.get_environment("DBG")!="" and int(S.t*2)!=int((S.t-dt)*2): print("%s t=%.1f need=%d "%[S.title,S.t,S.need]," ".join(S.L.filter(func(m): return m.mode!="safe" and m.mode!="gone").map(func(m): return "%s:%s(%.1f,%.1f,%.1f)%s"%[m.s,m.mode,m.p.x,m.p.y-S.o.y,m.p.z,"" if m.node.basis.is_finite() else "NAN"])))
		"settle":
			S.tick(dt); var last=fi+1>=cfg.floors.size()
			if ts>(.7 if last else 1.5):
				if last: win()
				else: go()
		"ride": ride(dt)
		"win": win_(dt)
	look(dt)
	for i in pool_m.size(): if absi(i-fi)<2 or state=="win": pool_m[i].set_shader_parameter("tm",st)
	for i in chips.size(): var al=clampf((vt-(1.2 if solo else 4.4))*2,0,1)*(1.0 if not M[i].dead else .22); chips[i].modulate.a=lerpf(chips[i].modulate.a,al,.15)
	ttl-=dt; var ta=clampf(ttl/.5,0,1)*(clampf((vt-hookL[1]+.2)/.4,0,1) if hookL else 1.0); tt.modulate.a=ta if not (state=="play" and not solo and ttl<0) else .0; rl.modulate.a=ta; rd.modulate.a=clampf((vt-hookL[1])/.4,0,1); left.modulate.a=clampf((vt-hookL[1])/.4,0,1); get_meta("lf").modulate.a=left.modulate.a
	prog=clampf((fi+(.8 if state in ["settle","ride","win"] else clampf(S.t/35.0,0,.75)))/cfg.floors.size(),0,.99)
func look(dt):
	air=air.lerp(goal_air,1-exp(-dt*1.1)); env.background_color=air; env.fog_light_color=air; dome.position=cam.position; bk.set_shader_parameter("a",Vector3(air.r,air.g,air.b)); acc_=acc_.lerp(S.pal[2],1-exp(-dt*1.1)); bk.set_shader_parameter("g",Vector3(acc_.r,acc_.g,acc_.b)); if state=="win" and not solo: dome.scale=Vector3.ONE*14 
	if state=="win": return
	var P0; var T0; var k=2.4
	if state=="ride" and lead_r>0: var p=path.c.sample_baked(minf(path.L,maxf(0,lead_r-2.2))); T0=p; P0=p+Vector3(-3.4,1.6,8.6)*(1.0 if not tall else 1.25); k=4.5
	elif state=="ride": T0=S.o+Vector3(3.5,.6,0); P0=S.o+Vector3(4.0,3.4,11.5)
	else:
		var v=S.view(); var sw=sin(vt*.16)*.22; var off=(v[0]-v[1]).rotated(Vector3.UP,sw)*vs; T0=S.o+v[1]+Vector3(0,S.lift if tall else 0.0,0); P0=T0+off
		if state=="intro" and fi==0 and not solo: var u=smoothstep(0.0,4.4,ts); P0=T0+off.rotated(Vector3.UP,(1-u)*-1.1)*lerpf(.52,1.0,u)
		if focus!=null and state=="play" and focus.mode in ["play","hop"]: T0=T0.lerp(focus.p,.22)
	camP=camP.lerp(P0,1-exp(-dt*k)); camT=camT.lerp(T0,1-exp(-dt*k*1.25))
# ---------- the end ----------
func win():
	state="win"; ts=0.0; winner=alive()[0]; hold(winner,winner.p); banner(winner.n.to_upper()+" WINS",winner.a,"" if solo else "%d started. %d rounds. One left."%[M.size(),cfg.floors.size()],99.0); ev("cheer",.9); mark("win",winner.n,1.0); tt.text=""; rl.text=""; rd.text=""; conf=swarm(ball(.17 if not solo else .10,20),shp("ball",.17 if not solo else .10),1100 if not solo else 420,tinted(.15,.2,{clearcoat_enabled=true}),{snd="clink",thr=2.5,full=16.0,bo=.4,mass=.1,floorY=S.o.y+S.pool}); slowmo=0.0
	facts={winner=winner.n,cast=M.map(func(m): return m.n),out=outs,rounds=cfg.floors.size(),chapters=chapters,timeup=slowf}; finish(4.2 if solo else 16.0); set_meta("c0",camP); set_meta("t0",camT)
func win_(dt):
	var to=S.o+S.perch+Vector3(0,MR+.02,0); winner.p=winner.p.lerp(to,1-exp(-dt*3)); for q in int(dt*(260 if not solo else 180)+.5): conf.add(Transform3D(Basis(),S.o+Vector3(R.randfn()*2.6,8+R.randf()*4,R.randfn()*2.6)),Vector3(0,-5,0),Vector3.ZERO,[winner.a,winner.c,Color(1,.8,.3)][R.randi()%3])
	var a=ts*.5; var near=S.o+S.perch+Vector3(sin(a)*4.6*vs,2.1,cos(a)*4.6*vs); var T1=winner.p+Vector3(0,.35,0); cam.fov=50 if tall else 40
	if solo: camP=camP.lerp(near,1-exp(-dt*3)); camT=camT.lerp(T1,1-exp(-dt*4)); return
	var u=smoothstep(4.5,14.5,ts); var top_=F[0].o.y+12; var bot=S.o.y-10; var mid=(top_+bot)/2; var hh=top_-bot; var far=Vector3(hh*.35,mid+hh*.10,hh*1.32); env.fog_depth_begin=lerpf(26,hh*3,pow(u,.5)); env.fog_depth_end=lerpf(64,hh*6,pow(u,.5)); sun.directional_shadow_max_distance=lerpf(46,200,u); goal_air=S.pal[0].lerp(Color(.03,.04,.07),u)
	camP=camP.lerp(near.lerp(far,pow(u,1.3)),1-exp(-dt*4)); camT=camT.lerp(T1.lerp(Vector3(0,mid,0),pow(u,2.6)),1-exp(-dt*4)); bt=99.0 if ts<6 else minf(bt,.6)
	if ts>8.5 and not has_meta("e"): set_meta("e",1); hookL=[text("EVERY FLOOR. ONE TAKE.",80,.06),1e9]; left.visible=false; get_meta("lf").visible=false
