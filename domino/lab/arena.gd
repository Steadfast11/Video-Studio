extends "res://lab/base.gd"
# Twelve real objects on a round platform. A sweeping arm gets faster, the edge falls away. Last one standing wins.
var A=[]; var arm:RID; var armN; var a=0.0; var w=.9; var seg=[]; var Rr=4.2; var ring=0; var rows=[]; var cnt:Label; var nextR=9.0; var y=0.0; var out=[]; var mats=[]; var arms=1; var ang=0.0; var warn=0.0; var won=false
func build():
	var ids=cfg.ids; var lk=cfg.get("look","lava"); var L={lava=[Color(.05,.012,.008),Color(1,.45,.15),Color(1,.3,.05)],ice=[Color(.04,.08,.13),Color(.6,.85,1),Color(.3,.8,1)],candy=[Color(.93,.72,.82),Color(1,1,1),Color(1,.4,.65)],slime=[Color(.03,.09,.05),Color(.7,1,.6),Color(.3,1,.2)]}[lk]
	studio(L[0],L[0]+Color(.05,.05,.05),Color(1,.97,.92),L[1],3.6,.65,1.7,Vector3(-.5,1,.5)); var fl=glow(L[2],1.1) if lk!="candy" else mat(L[2],.2); var nz=FastNoiseLite.new(); nz.frequency=.012; nz.fractal_octaves=4; var nt=NoiseTexture2D.new(); nt.seamless=true; nt.width=1024; nt.height=1024; nt.noise=nz; var gr=Gradient.new(); gr.set_color(0,L[2]*.04); gr.set_color(1,L[2]*1.3); gr.add_point(.45,L[2]*.10); nt.color_ramp=gr
	fl.emission_texture=nt; fl.emission=Color.BLACK; fl.emission_energy_multiplier=1.6 if lk!="candy" else .5; fl.metallic_specular=0; fl.roughness=1; fl.uv1_triplanar=true; fl.uv1_world_triplanar=true; fl.uv1_scale=Vector3.ONE*.05; put(box(Vector3(300,.2,300)),fl,Vector3(0,-9,0)); set_meta("fl",fl); env.fog_enabled=true; env.fog_mode=1; env.fog_light_color=L[0]; env.fog_depth_begin=24; env.fog_depth_end=70
	var rr=[0.0,1.5,2.5,3.4,4.2]; var ns=[1,10,14,18]; for q in 4:
		var lst=[]
		for s in ns[q]: lst.append(tile(rr[q],rr[q+1],s*TAU/ns[q],TAU/ns[q],mat(Color(.86,.86,.88) if (s+q)%2 else Color(.35,.37,.42),.45)))
		seg.append(lst)
	arm=P.body_create(); P.body_set_mode(arm,1); P.body_set_space(arm,space); armN=Node3D.new(); root.add_child(armN); arms=int(cfg.get("arms",1)); for q in arms: var b=Basis(Vector3.UP,q*TAU/arms); P.body_add_shape(arm,shp("box",Vector3(4.6,.26,.26)),Transform3D(b,b*Vector3(2.3,.42,0))); put(cyl(.13,4.6),mat(Color(.95,.15,.1),.3,0,{clearcoat_enabled=true}),b*Vector3(2.3,.42,0),b*Basis(Vector3.BACK,PI/2),armN)
	put(cyl(.3,.9),metal("steel"),Vector3(0,.45,0),Basis.IDENTITY,armN); body(shp("cyl",Vector2(.3,.9)),Transform3D(Basis(),Vector3(0,.45,0)))
	for i in ids.size(): var o=model(ids[i],1.0 if info(ids[i]).h<1.5 else 1.25,9000); var d=2.0 if i%2 else 3.4; var t=i*TAU/ids.size()+.2; var mi=put(o.mesh,null); var b=body(shp("hull",o.hull),Transform3D(Basis(Vector3.UP,R.randf()*TAU),Vector3(cos(t)*d,o.size.y/2+.03,sin(t)*d)),2,.55,.25,3.0); A.append({b=b,n=mi,o=o,ok=true,hop=0.0,pv=Vector3.ZERO}); rows.append(text(o.label,38,(.2 if tall else .12)+i*(.026 if tall else .055),Color.WHITE,0,HORIZONTAL_ALIGNMENT_LEFT,600))
	font.font_weight=800; cnt=text(str(A.size()),170,.055); hook(cfg.get("hook","Who stays last?"),.14,Color.WHITE,64,3.0); cam.fov=42; w=.65
func tile(r0,r1,a0,da,m):
	var s=SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES); var n=24 if r0==0 else 5; var pts=PackedVector3Array(); var g=.02/maxf(r1,.1)
	for i in n:
		var q=[]
		for d in [i,i+1]:
			var t=a0+g+(da-2*g)*d/n
			if r0==0: t=TAU*d/n
			for r in [r0,r1-.02]: for yy in [0.0,-.35]: q.append(Vector3(cos(t)*r,yy,sin(t)*r))
		for f in [[0,2,6,0,6,4],[2,3,7,2,7,6],[0,4,5,0,5,1],[1,7,3,1,5,7]]: for e in f: s.add_vertex(q[e])
		if i==0: for e in [0,1,3,0,3,2]: s.add_vertex(q[e])
		if i==n-1: for e in [4,7,5,4,6,7]: s.add_vertex(q[e])
		for e in q: pts.append(e)
	s.generate_normals(); m.cull_mode=BaseMaterial3D.CULL_DISABLED; return {b=body(shp("hull",pts),Transform3D(),0,.6,.2),n=put(s.commit(),m),m=m}
func phys(dt): a+=w*dt; P.body_set_state(arm,PhysicsServer3D.BODY_STATE_TRANSFORM,Transform3D(Basis(Vector3.UP,-a),Vector3(0,y,0)))
func alive(): return A.filter(func(q): return q.ok)
func tick(dt):
	hooks(); relax(cnt); get_meta("fl").uv1_offset+=Vector3(.004,0,.006)*dt*10; armN.transform=Transform3D(Basis(Vector3.UP,-a),Vector3(0,y,0)); var L=alive(); if not won: w=minf(w+dt*.035,5.0)
	for i in A.size():
		var q=A[i]; if not q.b.is_valid(): continue
		var x=P.body_get_state(q.b,PhysicsServer3D.BODY_STATE_TRANSFORM); var v=P.body_get_state(q.b,PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY); q.n.transform=x; var d=(v-q.pv-Vector3(0,-9.81*dt,0)).length(); q.pv=v; if d>1.5 and vt>.4: ev(q.o.snd,clampf(d/11,.08,.9),R.randf_range(.8,1.1),x.origin.x*.15)
		if x.origin.y<-8.7: q.n.visible=false; P.free_rid(q.b); q.b=RID(); ev("splash",.5,R.randf_range(.8,1.1),x.origin.x*.1); continue
		if q.ok and x.origin.y<-1.2 and not won: q.ok=false; out.append(q.o.label); cnt.text=str(alive().size()); pop(cnt,1.4); rows[i].modulate=Color(1,1,1,.25); rows[i].text=q.o.label; ev("aww",.18,1.0,0,2.5)
		if q.ok and vt>1: # they try to jump over the arm
			var p=x.origin; var r=Vector2(p.x,p.z).length(); var ph=fposmod(atan2(p.z,p.x)-a,TAU/arms)*r/(w*maxf(r,.5)); q.hop-=dt
			if ph<.24 and ph>.05 and q.hop<0 and absf(v.y)<.6 and p.y<1.4 and R.randf()<.96-minf(.4,w*.10): P.body_set_state(q.b,PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY,Vector3(v.x*.4-p.x*.10*R.randf(),R.randf_range(3.9,4.6),v.z*.4-p.z*.10*R.randf())); q.hop=.5; ev("boing",.07,R.randf_range(.9,1.4),0,.12)
	L=alive(); nextR-=dt
	if nextR<1.5 and ring<3: for s in seg[3-ring]: s.m.emission_enabled=true; s.m.emission=Color(1,.15,.05)*(.8 if fmod(nextR,.4)<.2 else 0.0)
	if nextR<0 and ring<3: 
		for s in seg[3-ring]: P.body_set_mode(s.b,2); P.body_set_state(s.b,PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY,Vector3(0,-1,0))
		ring+=1; nextR=8.5; ev("boom",.6,1.0); shake+=.08
	for q in 4: if 3-q<ring+0 or true: for s in seg[q]: if q>3-ring: s.n.transform=P.body_get_state(s.b,PhysicsServer3D.BODY_STATE_TRANSFORM)
	prog=1-float(L.size()-1)/(A.size()-1)
	if L.size()<=1 and not won: won=true; w=0; facts={winner=L[0].o.label if L.size() else out[-1],players=A.map(func(q): return q.o.label)}; cnt.text=facts.winner; cnt.add_theme_font_size_override("font_size",int(90*U)); ev("cheer",.7); mark("win",facts.winner,1); finish(1.65)
	ang=vt*.13+.4; var ds=(18.0 if tall else 13.0)-ring*1.1; camT=Vector3(0,1.9 if tall else 0.0,0); if won and L.size(): camT=L[0].n.position; ds=8.0
	var cp=camT+Vector3(sin(ang)*ds,ds*.55,cos(ang)*ds) if won else Vector3(sin(ang)*ds,ds*.55,cos(ang)*ds); camP=camP.lerp(cp,.06) if vt>.1 else cp
