extends "res://lab/base.gd"
# SIZE LADDER. Real things at real size, side by side on real ground, with a person for scale. The camera never cuts; it only gets bigger.
var D=[]; var u=0.0; var name_:Label; var ht:Label; var shown=-1; var hold_=1.6; var man; var t=0.0; var per=2.3; var quiz=-1; var ql:Label; var tot=0.0
func build():
	face("Avenir Next Condensed",800); sky(cfg.get("sky","kloofendal_48d_partly_cloudy_puresky"),.9); env.fog_depth_begin=1500; env.fog_depth_end=16000; env.fog_density=.8; var sh=ShaderMaterial.new(); sh.shader=Shader.new(); var tn=cfg.get("ground","grass_path_3"); sh.shader.code="shader_type spatial; uniform sampler2D a:source_color,repeat_enable,filter_linear_mipmap_anisotropic; uniform sampler2D n:hint_normal,repeat_enable,filter_linear_mipmap_anisotropic; varying vec3 w; void vertex(){ w=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz; } void fragment(){ float d=length(w-CAMERA_POSITION_WORLD); float l=log(max(d,.05)*1.4)/log(5.); float f=floor(l); float k=smoothstep(.2,.8,fract(l)); float s0=.3*pow(5.,max(f,-1.)); float s1=s0*5.; vec3 c=mix(texture(a,w.xz/s0).rgb,texture(a,w.xz/s1+.3).rgb,k); float g=dot(c,vec3(.33)); ALBEDO=mix(c,vec3(g),.15)*mix(.75,1.15,texture(a,w.xz/(s1*9.)).g*1.6); NORMAL_MAP=mix(texture(n,w.xz/s0).rgb,texture(n,w.xz/s1+.3).rgb,k); NORMAL_MAP_DEPTH=.8; ROUGHNESS=.92; }"
	sh.set_shader_parameter("a",load("res://assets/tex/%s_Diffuse.jpg"%tn)); sh.set_shader_parameter("n",load("res://assets/tex/%s_nor_gl.jpg"%tn)); var pl=PlaneMesh.new(); pl.size=Vector2(80000,80000); pl.subdivide_width=60; pl.subdivide_depth=60; put(pl,sh)
	var ids=cfg.ids; var x=0.0; var pr=0.0
	for i in ids.size():
		var c=info(ids[i]); var o=model(ids[i],c.h,60000) if ids[i]!="match" else {mesh=box(Vector3(.0024,.045,.0024)),size=Vector3(.0024,.045,.0024)}; var turn=Basis(Vector3.UP,-.45); var w=maxf(o.size.x,o.size.z)*.95; x+=pr+w*.55+c.h*.10; pr=w*.55; var n=put(o.mesh,null if ids[i]!="match" else mat(Color(.85,.6,.35),.8),Vector3(x,c.h/2,0),turn); D.append({h=c.h,x=x,n=n,l=c.label,w=w,id=ids[i]})
	man=person(); hookL=null; name_=raw("",88 if tall else 84,Vector2(0,.085 if tall else .06),Color.WHITE); ht=raw("",64,Vector2(0,.135 if tall else .15),Color(1,.86,.3)); ql=raw("",60,Vector2(0,.76 if tall else .82),Color.WHITE); hook(cfg.get("hook","HOW BIG IS IT REALLY?"),.175 if tall else .24,Color.WHITE,74,2.6); per=float(cfg.get("time",34))/ids.size(); cam.fov=46 if tall else 36; facts={ladder=D.map(func(q): return [q.l,q.h]),chapters=[]}; set_meta("ch",[])
func person():   # a simple 1.75 m figure
	var n=Node3D.new(); root.add_child(n); var m=mat(Color(.95,.35,.12),.6); var c=func(r,h,p,b=Basis.IDENTITY): var k=CapsuleMesh.new(); k.radius=r; k.height=h; put(k,m,p,b,n)
	c.call(.17,.66,Vector3(0,1.13,0)); for s in [-1,1]: c.call(.085,.88,Vector3(s*.10,.44,0)); c.call(.06,.68,Vector3(s*.25,1.12,0),Basis(Vector3.BACK,s*.12))
	put(ball(.12,32),mat(Color(.95,.78,.62),.6),Vector3(0,1.62,0),Basis.IDENTITY,n); return n
func met(h): return "%.1f cm"%(h*100) if h<.1 else ("%d cm"%roundi(h*100) if h<1 else ("%.1f m"%h if h<10 else "%d m"%roundi(h)))+("" if h<2 else "  (%s ft)"%commas(roundi(h*3.281)))
func commas(x:int)->String: return str(x) if x<1000 else "%d,%03d"%[x/1000,x%1000]
func tick(dt):
	hooks(); for l in [name_,ht]: relax(l)
	tot+=dt; var N=D.size(); var tt=maxf(0,tot-.9)/per; var i=mini(int(tt),N-1); var f=tt-i; var go=smoothstep(.52,1.0,f) if i<N-1 else 0.0; u=minf(i+go,N-1.0)
	var k=int(u); var a=D[k]; var b=D[mini(k+1,N-1)]; var fr=u-k; var Hh=exp(lerpf(log(a.h),log(b.h),fr)); var X=lerpf(a.x,b.x,fr)
	var sh_=i if f<.62 or i==N-1 else i+1
	if sh_!=shown: shown=sh_; name_.text=D[shown].l.to_upper(); ht.text=met(D[shown].h); pop(name_,1.2); ev("whoosh",.28,clampf(1.5-shown*.07,.5,1.5)); ev("boom",clampf(.05+shown*.05,.05,.7),clampf(1.5-shown*.08,.45,1.5)); shake=0; facts.chapters.append({t=snappedf(vt,.1),n=D[shown].l}); mark("step",D[shown].l,.3+.6*shown/N)
	var qz=i%3==1 and i<N-2 and f>.18 and f<.60; ql.modulate.a=lerpf(ql.modulate.a,1.0 if qz else 0.0,.2); if qz: ql.text="NEXT: BIGGER THAN %s?"%("A HOUSE" if Hh<7 and Hh>1.5 else ("A PERSON" if Hh<=1.5 else ("A FOOTBALL FIELD" if Hh<100 else "THE EIFFEL TOWER")))
	var pm=a if fr<.5 else b; man.position=Vector3(X-maxf(a.w,.3)*.5-.45 if Hh>.6 else D[0].x-900,0,maxf(a.w,b.w)*.25+.4) if true else Vector3.ZERO
	var fin=smoothstep(0,1,clampf((tt-(N-1)-.35)/1.6,0,1)); var ds=Hh*(3.0 if tall else 2.35)*(1-.0*fin); var an=-.28+.20*sin(vt*.18); camT=Vector3(X+Hh*.05,Hh*(.62 if tall else .5),0); var dir=Vector3(sin(an),.06+.05*sin(vt*.21),cos(an)).normalized(); camP=camT+dir*ds; camP.y=maxf(camP.y,Hh*.10)
	if fin>0: var w=D[-1].x-D[0].x+D[-1].w; camT=camT.lerp(Vector3((D[0].x+D[-1].x)/2+w*.12,D[-1].h*.42,0),fin); camP=camP.lerp(Vector3((D[0].x+D[-1].x)/2-w*.2,D[-1].h*.5,maxf(w*(1.75 if tall else .95),D[-1].h*(2.6 if tall else 2.0))),fin)
	cam.near=maxf(.004,ds*.02); cam.far=maxf(20000.0,ds*40); sun.directional_shadow_max_distance=ds*3.0; env.ssao_radius=Hh*.1; env.ssil_radius=Hh*.4; prog=minf(.98,tt/(N+1))
	if tt>N+.9 and endAt<0: finish(.8)
