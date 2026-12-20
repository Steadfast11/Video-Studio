extends Node3D
# One take: a match knocks over something bigger, which knocks over something bigger ... up to Burj Khalifa.
# Real proportions, real heights. Each object is a rigid body tipping over its front edge; contacts are solved on the real silhouettes.
const G=9.81
const SL=48
# id, label, height (m), file, node filter, euler fix (deg), sink
var LIST=[]
var D=[]   # dominoes
var vt=0.0; var st=0.0; var rate=.1; var uS=0.0; var U=0.0; var events=[]; var cam:Camera3D; var sun:DirectionalLight3D; var env:Environment; var gmat:ShaderMaterial
var label:Label; var sub:Label; var shown=-1; var shownAt=0.0; var endAt=-1.0; var shake=0.0; var portrait=false; var dust=[]
var snap=[]; var snapi=0; var lastp=-1; var outdir=""
func meshes(n:Node,t:Transform3D,o:Array):
	if n is Node3D: t=t*n.transform
	if n is MeshInstance3D and n.mesh: o.append([n.mesh,t,n])
	for c in n.get_children(): meshes(c,t,o)
func pick(root:Node,f:String)->Array:
	var o=[]; meshes(root,Transform3D.IDENTITY,o)
	if f.begins_with("#"): return [o[int(f.substr(1))%o.size()]]
	if f=="x+": return o.filter(func(m): return m[1].origin.x>0.01)
	if f=="x-": return o.filter(func(m): return m[1].origin.x<-0.01)
	return o
func mat_fix(id:String,m:MeshInstance3D):
	for s in m.mesh.get_surface_count():
		var a=m.get_active_material(s)
		if a is BaseMaterial3D:
			a=a.duplicate(); m.set_surface_override_material(s,a); a.cull_mode=BaseMaterial3D.CULL_DISABLED
			if "glass" in a.resource_name: a.albedo_texture=null; a.albedo_color=Color(.012,.03,.012); a.roughness=.06; a.metallic=0; a.metallic_specular=.8; a.roughness_texture=null; a.metallic_texture=null; a.transparency=0; a.cull_mode=BaseMaterial3D.CULL_BACK; a.clearcoat_enabled=true
			if "wine_red" in a.resource_name or "wine_clear" in a.resource_name or "light_red" in a.resource_name: a.albedo_color=Color(.02,.01,.01); a.transparency=0
			if id=="pisa": a.albedo_color=Color(1.25,1.32,1.6); a.roughness=.9
			if id=="redeemer": a.albedo_color=Color(.62,.60,.55); a.roughness=.9; a.metallic=0
			if id=="eiffel": a.albedo_color=Color(.30,.21,.15); a.roughness=.6; a.metallic=.3
			if id=="liberty": a.roughness=.8; a.metallic=0
			if id in ["burj"]: a.metallic=max(a.metallic,.4); a.roughness=min(a.roughness,.35)
func build(e)->Dictionary:
	var h:float=e[2]; var piv=Node3D.new(); root.add_child(piv); var body=Node3D.new(); piv.add_child(body); var pts=PackedVector3Array()
	var R=Basis.from_euler(e[5]*PI/180.0)
	if e[0]=="match":
		var w=StandardMaterial3D.new(); w.albedo_texture=load("res://assets/tex/wood_table_001_Diffuse.jpg"); w.albedo_texture=null; w.albedo_color=Color(.80,.62,.40); w.uv1_scale=Vector3(.06,.5,1); w.roughness=.85
		var b=MeshInstance3D.new(); var bm=BoxMesh.new(); bm.size=Vector3(.0024,.041,.0024); b.mesh=bm; b.material_override=w; b.position.y=.0205; body.add_child(b)
		var n=FastNoiseLite.new(); n.frequency=.06; var nt=NoiseTexture2D.new(); nt.noise=n; nt.as_normal_map=true; nt.bump_strength=5
		var r=StandardMaterial3D.new(); r.albedo_color=Color(.50,.035,.02); r.roughness=.9; r.normal_enabled=true; r.normal_texture=nt
		var q=MeshInstance3D.new(); var sm=SphereMesh.new(); sm.radius=.0021; sm.height=.0065; q.mesh=sm; q.material_override=r; q.position.y=.0412; body.add_child(q)
		pts=PackedVector3Array([Vector3(-.0012,0,0),Vector3(.0012,0,0),Vector3(-.0012,.038,0),Vector3(.0012,.038,0),Vector3(-.002,.0412,0),Vector3(.002,.0412,0),Vector3(0,.045,0)])
	else:
		var src=load("res://assets/"+e[3]).instantiate(); var ms=pick(src,e[4]); var lo=Vector3.ONE*1e9; var hi=-lo; var raw=[]
		for m in ms:
			var t:Transform3D=Transform3D(R,Vector3.ZERO)*m[1]; var arr=PackedVector3Array()
			for s in m[0].get_surface_count(): arr.append_array(m[0].surface_get_arrays(s)[Mesh.ARRAY_VERTEX])
			for v in arr: 
				var p=t*v; raw.append(p); lo=lo.min(p); hi=hi.max(p)
			var mi=MeshInstance3D.new(); mi.mesh=m[0]; for s in m[0].get_surface_count(): mi.set_surface_override_material(s,m[2].get_active_material(s))
			mi.transform=t; body.add_child(mi); mat_fix(e[0],mi)
		if e[0]=="booth": lo.y+= (hi.y-lo.y)*.035   # scan includes a slab of pavement
		var k=h/(hi.y-lo.y); var c=Vector3((lo.x+hi.x)/2,lo.y,(lo.z+hi.z)/2); body.scale=Vector3.ONE*k; body.position=-c*k
		for p in raw: pts.append((p-c)*k)
		src.free()
	# silhouette: front and back edge for every height slice
	var fr=[];var bk=[]; for i in SL+1: fr.append(-INF); bk.append(INF)
	var zw=0.0
	for p in pts:
		var i=clampi(roundi(p.y/h*SL),0,SL); fr[i]=max(fr[i],p.x); bk[i]=min(bk[i],p.x); zw=max(zw,abs(p.z))
	for A in [fr,bk]:
		var last=-1
		for i in SL+1:
			if abs(A[i])!=INF:
				if last>=0: for q in range(last+1,i): A[q]=lerp(A[last],A[i],float(q-last)/(i-last))
				elif i>0: for q in i: A[q]=A[i]
				last=i
		for q in range(last+1,SL+1): A[q]=A[last]
	var F=0.0; var B=0.0; for i in 3: F=max(F,fr[i]); B=min(B,bk[i])
	body.position.x-=F
	for i in SL+1: fr[i]-=F; bk[i]-=F
	var al=atan2(F-B,h); var dg=sqrt(h*h+(F-B)*(F-B))
	return {snd=e[6],id=e[0],name=e[1],h=h,n=piv,fr=fr,bk=bk,th=F-B,al=al,dg=dg,x=0.0,a=0.0,w=0.0,hit=false,moving=false,zw=zw,land=false}
func pen(i:Dictionary,ai:float,j:Dictionary,aj:float)->bool:
	var c=cos(ai);var s=sin(ai);var cj=cos(aj);var sj=sin(aj); var dx=i.x-j.x
	for k in range(2,SL+1):
		var lx=i.fr[k]; var ly=i.h*k/SL; var X=dx+lx*c+ly*s; var Y=-lx*s+ly*c
		var u=X*cj-Y*sj; var v=X*sj+Y*cj
		if v<0 or v>j.h: continue
		var f=v/j.h*SL; var q=int(f); var b=lerp(j.bk[q],j.bk[min(q+1,SL)],f-q)
		if u>b: return true
	return false
func ground_angle(d)->float:  # angle at which the body lies on the ground
	var m=PI/2
	for k in range(1,SL+1): m=min(m,PI/2-atan2(max(0.0,d.fr[k]),d.h*k/SL)) if d.fr[k]>0 else m
	return m
var cfg={}
func _ready():
	get_tree().auto_accept_quit=false; DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS,true); DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true); DisplayServer.window_set_position(Vector2i(0,4000))
	if OS.has_environment("CHAIN"): cfg=JSON.parse_string(FileAccess.get_file_as_string(OS.get_environment("CHAIN")))
	var cat={}; for c in JSON.parse_string(FileAccess.get_file_as_string("res://catalog.json")): cat[c.id]=[c.id,c.label,c.h,c.file,c.part,Vector3(c.rot[0],c.rot[1],c.rot[2]),c.snd]
	var ids=cfg.get("ids",["match","matchbox","phone","book","wine","jerrycan","hydrant","vending","booth","lamp","container","bus","apartment","watertower","pisa","falcon","liberty","bigben","hirise","eiffel","burj"]); for q in ids: LIST.append(cat[q])
	place=cfg.get("place","city")
	var wh=(OS.get_environment("SIZE") if OS.has_environment("SIZE") else "1920x1080").split("x"); root=SubViewport.new(); root.own_world_3d=true; root.size=Vector2i(int(wh[0]),int(wh[1])); root.msaa_3d=Viewport.MSAA_4X; root.render_target_update_mode=SubViewport.UPDATE_ALWAYS; root.positional_shadow_atlas_size=0; add_child(root); RenderingServer.render_loop_enabled=false
	if OS.has_environment("PIPE"): 
		pipe=StreamPeerTCP.new(); pipe.connect_to_host("127.0.0.1",int(OS.get_environment("PIPE")))
		for q in 500:
			pipe.poll()
			if pipe.get_status()!=StreamPeerTCP.STATUS_CONNECTING: break
			OS.delay_msec(10)
		if pipe.get_status()!=StreamPeerTCP.STATUS_CONNECTED: push_error("no encoder"); get_tree().quit(1); return
	var sz=Vector2(root.size); portrait=sz.y>sz.x; outdir=OS.get_environment("OUT")
	if OS.has_environment("SNAP"): for s in OS.get_environment("SNAP").split(","): snap.append(float(s))
	for e in LIST: D.append(build(e))
	for i in range(1,D.size()):
		var p=D[i-1]; var d=D[i]; d.x=p.x+p.h*.1+d.th; var tgt=deg_to_rad(24)
		while pen(p,tgt,d,0): d.x+=p.h*.015
	for d in D: d.n.position=Vector3(d.x,0,0); d.gmax=ground_angle(d); d.tr=1.9*sqrt(d.h/G); var q=inverse_lerp(log(.045),log(828.0),log(d.h)); d.rate=d.tr/lerp(1.7,10.5,pow(q,1.6))*cfg.get("pace",1.0); print(d.id," x=%.2f th=%.2f rate=%.2f"%[d.x,d.th,d.rate])
	world(); hud(); cam=Camera3D.new(); root.add_child(cam); cam.fov=52 if portrait else 36; rate=D[0].rate; camera(0)
func tex(n): return load("res://assets/tex/"+n)
func world():
	env=Environment.new(); var sky=Sky.new(); var pm=PanoramaSkyMaterial.new(); pm.panorama=load("res://assets/hdri/%s.exr"%cfg.get("sky","kloofendal_48d_partly_cloudy_puresky")); sky.sky_material=pm; sky.radiance_size=Sky.RADIANCE_SIZE_512
	env.background_mode=Environment.BG_SKY; env.sky=sky; env.ambient_light_source=Environment.AMBIENT_SOURCE_SKY; env.ambient_light_sky_contribution=1; env.ambient_light_energy=.75
	env.tonemap_mode=Environment.TONE_MAPPER_AGX; env.tonemap_exposure=1.15; env.ssao_enabled=true; env.ssao_intensity=2.5; env.ssil_enabled=true; env.glow_enabled=true; env.glow_intensity=.25; env.glow_hdr_threshold=1.6
	env.fog_enabled=true; env.fog_light_color=Color(.60,.65,.71); env.fog_mode=Environment.FOG_MODE_DEPTH; env.fog_density=.93; env.fog_depth_begin=350; env.fog_depth_end=7500; env.fog_depth_curve=1.3; env.fog_sky_affect=0.0; env.fog_aerial_perspective=1.0
	env.adjustment_enabled=true; env.adjustment_contrast=1.08; env.adjustment_saturation=1.08
	var we=WorldEnvironment.new(); we.environment=env; root.add_child(we)
	sun=DirectionalLight3D.new(); root.add_child(sun); sun.shadow_enabled=true; sun.light_angular_distance=.5; sun.directional_shadow_blend_splits=true
	var si=JSON.parse_string(FileAccess.get_file_as_string("res://skies.json"))[cfg.get("sky","kloofendal_48d_partly_cloudy_puresky")]; var el:float=max(si.el,7.0); var A=deg_to_rad(cfg.get("sunaz",38.0)); var low=clampf(inverse_lerp(40.0,7.0,el),0,1)
	var sd=Vector3(sin(A)*cos(deg_to_rad(el)),sin(deg_to_rad(el)),cos(A)*cos(deg_to_rad(el))); sun.look_at_from_position(sd*10,Vector3.ZERO); sun.light_color=Color(1,.94,.85).lerp(Color(1,.60,.34),low); sun.light_energy=lerp(3.0,2.3,low)
	env.tonemap_exposure=1.12+low*.55; env.sky_rotation=Vector3(0,A-(PI-TAU*si.u),0); var bk=clampf(.5/si.mean,.35,1.7); env.background_energy_multiplier=bk; var hz=Vector3(si.horizon[0],si.horizon[1],si.horizon[2])*bk; var hm=max(hz.x,max(hz.y,hz.z)); hz/=hm; env.fog_light_color=Color(hz.x,hz.y,hz.z); env.fog_light_energy=min(hm*1.15,1.3)
	var g=MeshInstance3D.new(); var pl=PlaneMesh.new(); pl.size=Vector2(60000,60000); g.mesh=pl; g.position=Vector3(0,0,0); var sh=Shader.new()
	sh.code="""shader_type spatial;
uniform sampler2D a:source_color,filter_linear_mipmap_anisotropic,repeat_enable; uniform sampler2D an:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable; uniform sampler2D ar:filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D c:source_color,filter_linear_mipmap_anisotropic,repeat_enable; uniform sampler2D cn:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable; uniform sampler2D ns:filter_linear_mipmap,repeat_enable;
varying vec3 wp; uniform float tm=0.; uniform int place=0; uniform vec3 ctint=vec3(1.);
void vertex(){ wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz; }
float band(float x,float w,float e){ return 1.-smoothstep(w-e,w+e,abs(x)); }
void fragment(){
 float d=length(wp-CAMERA_POSITION_WORLD); float l=log(max(d,.05)*1.6)/log(6.); float f0=floor(l); float k=smoothstep(.25,.75,fract(l)); float s0=.28*pow(6.,max(f0,-1.)); float s1=s0*6.; 
 vec2 p=wp.xz; vec3 col=mix(texture(a,p/s0).rgb,texture(a,p/s1+.37).rgb,k); vec3 n=mix(texture(an,p/s0).rgb,texture(an,p/s1+.37).rgb,k); float r=mix(texture(ar,p/s0).r,texture(ar,p/s1+.37).r,k);
 float big=texture(ns,p/37.).r*.5+texture(ns,p/410.).r*.5; col*=mix(.72,1.18,big);
 float e=max(d*.0012,.004);
 // the avenue: asphalt lanes with worn paint, then pavement
 float worn=smoothstep(.25,.55,texture(ns,p/3.1).r+.15);
 float dash=step(fract(p.x/9.),.36); float start=smoothstep(1.5,1.6,p.x);
 float paint=(band(p.y+5.2,.07,e)*dash+band(p.y-5.2,.07,e)*dash+band(p.y+11.,.1,e)+band(p.y-11.,.1,e))*start;
 col=mix(col,vec3(.78,.77,.73),clamp(paint,0.,1.)*worn*.9);
 float pav=smoothstep(14.-e,14.+e,abs(p.y)); vec3 cc=mix(texture(c,p/4.).rgb,texture(c,p/60.).rgb,smoothstep(60.,400.,d)); cc=mix(vec3(dot(cc,vec3(.33))),cc,.35)*mix(.55,.85,big);
 if(place==1) cc=mix(texture(c,p/4.).rgb,texture(c,p/60.).rgb,smoothstep(60.,400.,d))*ctint*mix(.7,1.15,big);
 // city streets on the far side
 vec2 q=vec2(p.x,p.y+14.); float st=max(step(fract(q.x/90.),.2),step(fract(-q.y/90.+.2),.2))*step(p.y,-14.)*float(place==0); pav*=1.-st; if(place==1) pav=smoothstep(14.-e-1.5*texture(ns,p/9.).r,14.+e+1.5*texture(ns,p/5.).r,abs(p.y));
 col=mix(col,cc,pav); n=mix(n,texture(cn,p/4.).rgb,pav);
 float nd=.9*(1.-smoothstep(200.,2500.,d)); r=clamp(r*.9+.1,.45,1.); float sp=.35;
 // parks between the buildings
 vec2 cell=floor(vec2(p.x/90.,(p.y+14.)/90.)); float rnd=fract(sin(dot(cell,vec2(12.9,78.2)))*43758.5); float gr=pav*step(p.y,-14.)*step(.45,rnd)*float(place==0)*smoothstep(.42,.5,texture(ns,p/90.).r+.06);
 col=mix(col,mix(vec3(.10,.15,.05),vec3(.22,.25,.09),texture(ns,p/7.).r)*(.6+.8*texture(a,p/2.).g),gr*.92);
 // quay wall, then water
 float qz=mix(46.,118.,smoothstep(215.,300.,p.x)); if(place==1) qz=1e6; float quay=smoothstep(qz-1.2-e,qz-1.2+e,p.y); col=mix(col,vec3(.46,.45,.42)*mix(.8,1.1,big),quay);
 float wat=smoothstep(qz-e,qz+e,p.y);
 if(wat>0.){ vec2 w1=p*.021+vec2(tm*.010,tm*.006), w2=p*.0047-vec2(tm*.0021,-tm*.0027); float q=.004; 
  vec2 g1=vec2(texture(ns,w1+vec2(q,0)).r-texture(ns,w1-vec2(q,0)).r,texture(ns,w1+vec2(0,q)).r-texture(ns,w1-vec2(0,q)).r); vec2 g2=vec2(texture(ns,w2+vec2(q,0)).r-texture(ns,w2-vec2(q,0)).r,texture(ns,w2+vec2(0,q)).r-texture(ns,w2-vec2(0,q)).r);
  vec3 wn=vec3(.5+(g1*.9*(1.-smoothstep(150.,900.,d))+g2*.8*(1.-smoothstep(900.,5000.,d))),1.); n=mix(n,vec3(wn.xy,1.),wat); nd=mix(nd,.55,wat); col=mix(col,vec3(.012,.045,.055),wat); r=mix(r,.09+.12*smoothstep(300.,4000.,d),wat); sp=mix(sp,.6,wat); }
 ALBEDO=col; NORMAL_MAP=n; NORMAL_MAP_DEPTH=nd; ROUGHNESS=r; SPECULAR=sp; }"""
	gmat=ShaderMaterial.new(); gmat.shader=sh; gmat.set_shader_parameter("a",tex("asphalt_02_Diffuse.jpg")); gmat.set_shader_parameter("an",tex("asphalt_02_nor_gl.jpg")); gmat.set_shader_parameter("ar",tex("asphalt_02_Rough.jpg")); gmat.set_shader_parameter("c",tex("concrete_pavement_Diffuse.jpg")); gmat.set_shader_parameter("cn",tex("concrete_pavement_nor_gl.jpg"))
	var fn=FastNoiseLite.new(); fn.fractal_octaves=5; fn.frequency=.008; fn.seed=7; var nt=NoiseTexture2D.new(); nt.noise=fn; nt.seamless=true; nt.width=1024; nt.height=1024; nt.generate_mipmaps=true; gmat.set_shader_parameter("ns",nt); g.material_override=gmat; pl.orientation=PlaneMesh.FACE_Y; root.add_child(g)
	pl.subdivide_width=40; pl.subdivide_depth=40
	gmat.set_shader_parameter("place",0 if place=="city" else 1)
	if place!="city":
		var tn={desert="sand_03",snow="snow_02",field="grass_path_3"}[place]; gmat.set_shader_parameter("c",tex(tn+"_Diffuse.jpg")); gmat.set_shader_parameter("cn",tex(tn+"_nor_gl.jpg")); gmat.set_shader_parameter("ctint",{desert=Vector3(1.05,.95,.82),snow=Vector3(1.0,1.03,1.1),field=Vector3(.85,1.0,.62)}[place])
	else: city(); props()
func multi(file:String,h:float,xf:Array,tint=false,shadow=true):
	var src=load("res://assets/"+file).instantiate(); var ms=pick(src,""); var lo=Vector3.ONE*1e9; var hi=-lo
	for m in ms: var b:AABB=m[1]*m[0].get_aabb(); lo=lo.min(b.position); hi=hi.max(b.end)
	var k=h/(hi.y-lo.y); var N=Transform3D(Basis.from_scale(Vector3.ONE*k),-Vector3((lo.x+hi.x)/2,lo.y,(lo.z+hi.z)/2)*k)
	for m in ms:
		var mm=MultiMesh.new(); mm.transform_format=MultiMesh.TRANSFORM_3D; mm.use_colors=tint; mm.mesh=m[0]; mm.instance_count=xf.size(); for i in xf.size(): 
			mm.set_instance_transform(i,xf[i]*N*m[1])
			if tint: var q=fmod(abs(xf[i].origin.x*.137+xf[i].origin.z*.0713),1.0); var v=.55+.5*fmod(q*7.3,1.0); mm.set_instance_color(i,[Color(1,.97,.92),Color(.95,.72,.55),Color(.80,.88,1.0),Color(1,.88,.68),Color(.62,.66,.72)][int(q*5)]*v)
		var mi=MultiMeshInstance3D.new(); mi.multimesh=mm; root.add_child(mi); mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if tint: 
			var ms2=_tm.get(m[0])
			if ms2==null:
				ms2=m[0].duplicate(); _tm[m[0]]=ms2
				for q in ms2.get_surface_count(): var a=ms2.surface_get_material(q).duplicate(); a.vertex_color_use_as_albedo=true; ms2.surface_set_material(q,a)
			mm.mesh=ms2
	src.free()
func clear_at(x:float)->float:  # how far from the chain the city has to stay
	var r=34.0
	for d in D: if x>d.x-d.th-60 and x<d.x+d.h+60: r=max(r,d.zw+40)
	return r
func city():
	var rg=RandomNumberGenerator.new(); rg.seed=int(cfg.get("seed",11)); var A=[];var B=[];var C=[]
	for ix in range(-34,52): for iz in range(0,34):
		var x=ix*90.0+54; var z=-14-iz*90.0-54; 
		if -z-45<clear_at(x): continue
		var t=rg.randf(); var far=clampf(iz/9.0,0,1); var yaw=PI/2*rg.randi_range(0,3)
		if t<.55-far*.3: for o in [-18,18]: A.append(Transform3D(Basis(Vector3.UP,PI/2*(1 if yaw>3 else 3)).scaled(Vector3(1,rg.randf_range(.9,1.6),1)),Vector3(x+o,0,z+rg.randf_range(-8,8))))
		elif t<.95:
			for o in [Vector3(-17,0,-14),Vector3(17,0,15)]:
				if rg.randf()<.25: continue
				var sc=rg.randf_range(.32,.62)*(1.0+far*.5); var T=Transform3D(Basis(Vector3.UP,yaw).scaled(Vector3(sc*1.15,sc,sc*1.15)),Vector3(x,0,z)+o)
				if rg.randf()<.5: B.append(T)
				else: C.append(T)
	print("city ",A.size()," ",B.size()," ",C.size()); 
	for e in [["ov/apartment.glb",21,A],["ov/hirise.glb",170,B],["ov/hirise2.glb",160,C]]:   # city blocks: hidden when off screen, simpler when far, no shadows far away
		var ch={}
		for t in e[2]:
			var k=Vector2i(floori(t.origin.x/360),floori(t.origin.z/360))
			if not ch.has(k): ch[k]=[]
			ch[k].append(t)
		for k in ch: multi(e[0],e[1],ch[k],true,k.y>=-3)
func props():
	var L=[];var H=[];var T=[];var S=[];var J=[]
	for i in range(0,46): L.append(Transform3D(Basis(Vector3.UP,PI/2),Vector3(i*24.0+9,0,-14.6)))
	for i in 14: H.append(Transform3D(Basis(Vector3.UP,.4*i),Vector3(i*31+5,0,-15.2))); T.append(Transform3D(Basis(Vector3.UP,PI),Vector3(i*37+14,0,-16.5))); S.append(Transform3D(Basis(),Vector3(i*29+18,0,-17.2)))
	for i in 7: J.append(Transform3D(Basis(Vector3.UP,.05*(i%3)),Vector3(1.0+i*1.75,0,-12.6)))
	multi("ph/street_lamp_01/street_lamp_01.gltf",5.2,L); multi("ph/metal_trash_can/metal_trash_can.gltf",.9,T); multi("ph/modular_street_seating/modular_street_seating.gltf",.95,S); multi("ph/concrete_road_barrier/concrete_road_barrier.gltf",.83,J)
func hud():
	var cl=CanvasLayer.new(); root.add_child(cl); var f=SystemFont.new(); f.font_names=["Helvetica Neue"]; f.font_weight=700; var sz=Vector2(root.size); var k=sz.x/1080.0 if portrait else sz.y/1080.0
	label=Label.new(); sub=Label.new()
	for L in [label,sub]: cl.add_child(L); L.add_theme_font_override("font",f); L.add_theme_color_override("font_shadow_color",Color(0,0,0,.45)); L.add_theme_constant_override("shadow_offset_y",int(3*k)); L.add_theme_constant_override("shadow_outline_size",int(14*k)); L.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER if portrait else HORIZONTAL_ALIGNMENT_LEFT; L.size=Vector2(sz.x-160*k,100)
	label.add_theme_font_size_override("font_size",int(64*k)); sub.add_theme_font_size_override("font_size",int(40*k)); var y=sz.y*.13 if portrait else sz.y-190*k; label.position=Vector2(80*k,y); sub.position=Vector2(80*k,y+76*k)
func metres(h): return "%d cm"%roundi(h*100) if h<1 else ("%.1f m"%h if h<10 else "%d m"%roundi(h))
var dsh=null
func puff(p:Vector3,ext:Vector3,h:float,n:int,life:float):   # dust cloud: age is driven by the scene clock, so slow motion and re-renders match
	if dsh==null:
		dsh=Shader.new(); dsh.code="""shader_type spatial; render_mode blend_mix,depth_draw_never,cull_disabled,shadows_disabled,diffuse_lambert_wrap,specular_disabled;
uniform float age=0.; uniform float life=3.; uniform float fadeh=1.; uniform sampler2D tx; uniform sampler2D dt:hint_depth_texture,filter_nearest; varying float al; varying float vz;
void vertex(){ float k=1.6/life; float s=INSTANCE_CUSTOM.w*(.25+1.1*(1.-exp(-age*2.6/life))); vec3 o=MODEL_MATRIX[3].xyz+INSTANCE_CUSTOM.xyz*(1.-exp(-age*k))/k; float a0=o.x*3.7+INSTANCE_CUSTOM.y*91.+age*.25/life*sign(INSTANCE_CUSTOM.x); mat2 r=mat2(vec2(cos(a0),sin(a0)),vec2(-sin(a0),cos(a0))); vec4 v=VIEW_MATRIX*vec4(o,1.); v.xy+=r*(VERTEX.xy*s); vz=v.z; POSITION=PROJECTION_MATRIX*v; NORMAL=normalize((VIEW_MATRIX*vec4(.2,1.,.2,0.)).xyz); float q=age/life; al=smoothstep(0.,.05,q)*pow(max(0.,1.-q),1.5)*.42; }
void fragment(){ float d=texture(dt,SCREEN_UV).r; vec4 u=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,d,1.); float sc=u.z/u.w; float soft=clamp((vz-sc)/fadeh,0.,1.); ALBEDO=vec3(.40,.36,.31); ALPHA=texture(tx,UV).a*al*soft; ROUGHNESS=1.; }"""
	var rg=RandomNumberGenerator.new(); rg.seed=events.size()*97+5; var mm=MultiMesh.new(); mm.transform_format=MultiMesh.TRANSFORM_3D; mm.use_custom_data=true; var qm=QuadMesh.new(); mm.mesh=qm; mm.instance_count=n
	for i in n:
		var o=Vector3(rg.randf_range(-1,1),rg.randf_range(0,1),rg.randf_range(-1,1))*ext; mm.set_instance_transform(i,Transform3D(Basis(),p+o)); var out=Vector3(o.x/max(ext.x,.001)*.35,rg.randf_range(.05,.45),rg.randf_range(-1,1)*1.0)*h*rg.randf_range(.15,.5)/life*1.6
		mm.set_instance_custom_data(i,Color(out.x,out.y,out.z,h*rg.randf_range(.3,.95)))
	var m=ShaderMaterial.new(); m.shader=dsh; m.set_shader_parameter("tx",smoke()); m.set_shader_parameter("life",life); m.set_shader_parameter("fadeh",h*.06); var mi=MultiMeshInstance3D.new(); mi.multimesh=mm; mi.material_override=m; mi.custom_aabb=AABB(p-Vector3.ONE*h*4-ext*2,Vector3.ONE*h*8+ext*4); root.add_child(mi); dust.append([m,st,life,mi])
var place="city"
var root:SubViewport
var pipe:StreamPeerTCP=null
var _tm={}
var _sm=null
func smoke():
	if _sm: return _sm
	var n=FastNoiseLite.new(); n.frequency=.018; n.fractal_octaves=5; var im=Image.create(256,256,false,Image.FORMAT_RGBA8)
	for y in 256: for x in 256: var r=Vector2(x-128,y-128).length()/128.0; im.set_pixel(x,y,Color(1,1,1,clampf((1-r)*1.5*(.55+n.get_noise_2d(x,y)*1.1),0,1)*smoothstep(1.0,.6,r)))
	im.generate_mipmaps(); _sm=ImageTexture.create_from_image(im); return _sm
func ev(k,i,dv): events.append({t=vt,kind=k,i=i,id=D[i].id,snd=D[i].snd,h=D[i].h,v=dv,rate=rate}); shake=max(shake,.5 if k=="hit" else 1.0) if D[i].h>12 else shake
func step(dt0,act,q0,n):
	st+=dt0
	for i in range(D.size()-1,-1,-1):
		var d=D[i]; if not d.moving or d.land: continue
		var dt=dt0
		if i<act-3:   # already leaning: once per frame is enough
			if q0!=n-1: continue
			dt=dt0*n
		var acc=1.5*G/d.dg*sin(d.a-d.al); d.w+=acc*dt; d.w=max(d.w,.04*sqrt(G/d.h)) if d.a<d.al else d.w; var na=d.a+d.w*dt
		if na>=d.gmax:
			if d.w>.3*sqrt(G/d.h)*.5: ev("ground",i,d.w*d.h); if d.h>.7: puff(Vector3(d.x+d.h*.5,0,0),Vector3(d.h*.5,d.h*.02,d.zw*.8),d.h*.35,260,4.2*sqrt(d.h/G)+.5)
			na=d.gmax; d.w=0; d.land=true
		if i+1<D.size():
			var j=D[i+1]
			if pen(d,na,j,j.a):
				if not j.moving:
					var esc=sqrt(3*G/j.dg*(1-cos(j.al))); j.moving=true; j.w=1.12*esc+.10*sqrt(G/j.h); ev("hit",i+1,d.w*d.h)
					pass
					if j.h>9: puff(Vector3(j.x-j.th*.5,0,0),Vector3(j.th*.6,j.h*.01,j.zw),j.h*.16,140,2.2*sqrt(j.h/G)+.3)
				var lo=d.a; var hi=na; for q in 9: var m=(lo+hi)/2; if pen(d,m,j,j.a): hi=m
				else: lo=m
				if j.land and lo-d.a<1e-5: d.land=true
				na=lo; d.w=min(d.w,(na-d.a)/dt)
		d.a=na; d.n.rotation.z=-d.a
func camera(dt):
	# U = which domino the eye is on (continuous); everything scales with its size
	var act=0; for i in D.size(): if D[i].moving: act=i
	var d=D[act]; var tgt=act+clampf(d.a/max(.3,d.gmax*.55),0,1)*.95 if d.moving else 0.0; tgt=min(tgt,D.size()-1.0); U=max(U,tgt)
	uS=lerp(uS,U,1-exp(-dt*1.5)); 
	var i=int(uS); var f=uS-i; var a=D[i]; var b=D[min(i+1,D.size()-1)]; var H=exp(lerp(log(a.h),log(b.h),f)); var X=lerp(a.x-a.th*.5,b.x-b.th*.5,f)
	var fin=0.0; if D[-1].moving: fin=smoothstep(.05,1.2,D[-1].a)
	var ang=sin(vt*.11+cfg.get("swing",0.0))*.28+cfg.get("angle",.30); var dist=H*(2.9 if not portrait else 4.0)*(1-.12*fin); fin*=.6; var look=Vector3(X+H*(.18+.35*fin),H*((.50 if not portrait else .92)-.17*fin),0)
	var dir=Vector3(sin(ang)*-1.0,0.10+.05*sin(vt*.17)+.16*fin,cos(ang)).normalized(); var p=look+dir*dist; p.y=max(p.y,H*.12)
	shake*=exp(-dt*3.2); var sk=shake*H*.006; p+=Vector3(sin(vt*61),sin(vt*73+1),0)*sk
	cam.near=dist*.02; cam.far=max(30000.0,dist*8) ; cam.look_at_from_position(p,look+Vector3(sin(vt*57),cos(vt*67),0)*sk)
	sun.directional_shadow_max_distance=max(dist*3.2,.6); env.ssao_radius=H*.12; env.ssil_radius=H*.5; sun.shadow_bias=.02; sun.shadow_normal_bias=.6
	if act!=shown and (act==0 or D[act].a>0.0): shown=act; shownAt=vt; label.text=D[act].name; sub.text=metres(D[act].h)
	var al=smoothstep(0.0,.18,vt-shownAt); al*=1-smoothstep(4.2,5.0,vt-shownAt); if endAt>0: al*=1-smoothstep(1.5,2.5,vt-endAt)
	label.modulate.a=al; sub.modulate.a=al*.85
func _process(_d):
	var dt=1.0/Engine.get_frames_per_second() if false else (1.0/float(OS.get_environment("FPS") if OS.has_environment("FPS") else "30")); vt+=dt
	if vt>1.1 and not D[0].moving: D[0].moving=true; D[0].w=3.2; 
	if OS.has_environment("SNAP") and snapi>=snap.size(): return
	var act=0; for i in D.size(): if D[i].moving: act=i
	rate=exp(lerp(log(rate),log(D[act].rate),1-exp(-dt*6))); var n=12; for q in n: step(dt*rate/n,act,q,n)
	for q in dust: q[0].set_shader_parameter("age",st-q[1]); q[3].visible=st-q[1]<q[2]
	gmat.set_shader_parameter("tm",vt)
	if endAt<0 and D[-1].land: endAt=vt
	camera(dt)
	var pr=(uS+(0.0 if endAt<0 else .99))/float(D.size()); if int(pr*100)>lastp: lastp=int(pr*100); print("@p ",min(pr,.99))
	if snap.size():
		if snapi<snap.size() and vt>=snap[snapi]: snapi+=1; RenderingServer.force_draw(); RenderingServer.force_draw(); root.get_texture().get_image().save_png("%s/s_%05.1f.png"%[outdir,vt]); if snapi==snap.size(): done()
	if pipe: RenderingServer.force_draw(false)
	if pipe:
		push(root.get_texture().get_image())
		if bad: push_error("encoder closed"); get_tree().quit(1); return
	if (endAt>0 and vt>endAt+3.5) or vt>170: done()
# frames are packed on other cores while the next one is drawn; order is kept
var Q=[]; var bad=false
func push(im:Image):
	var j={im=im,d=null}; j.t=WorkerThreadPool.add_task(func(): j.d=j.im.save_jpg_to_buffer(.94); j.im=null); Q.append(j); flush(6)
func flush(keep:int):
	while Q.size() and (Q.size()>keep or WorkerThreadPool.is_task_completed(Q[0].t)):
		var j=Q.pop_front(); WorkerThreadPool.wait_for_task_completion(j.t); bad=bad or pipe.put_data(j.d)!=OK
func done():
	if pipe: flush(0)
	if pipe: pipe.disconnect_from_host()
	var f=FileAccess.open(outdir+"/events.json",FileAccess.WRITE); f.store_string(JSON.stringify({dur=vt,events=events},"",false)); f.close(); get_tree().quit()
