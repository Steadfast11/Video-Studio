extends Node3D
# Shared part of every lab video: world, light, physics bodies in bulk, sound events, text on screen, frames to the encoder.
var cfg={}; var root:SubViewport; var cam:Camera3D; var env:Environment; var sun:DirectionalLight3D; var R=RandomNumberGenerator.new(); var P=PhysicsServer3D
var vt=0.0; var st=0.0; var fps=60.0; var W=1080.0; var H=1920.0; var U=1.0; var tall=true; var events=[]; var facts={}; var pipe:StreamPeerTCP=null; var outdir=""; var snap=[]; var snapi=0; var over=false; var endAt=-1.0; var tail=2.5; var limit=175.0; var prog=0.0; var lastp=-1
var swarms=[]; var hitq=[]; var hud:CanvasLayer; var font:SystemFont; var space:RID; var shake=0.0; var camP=Vector3(0,2,8); var camT=Vector3.ZERO; var lastSnd={}
var warm=0; var autoslow=false; var slowmo=0.0; var fk=0.0; var marks=[]; var bigL:Label; var bsub:Label; var bt=0.0; var dof=0.0   # slowmo: seconds of slow motion left, fk: zoom punch, marks: moments worth a thumbnail, dof: blur behind the subject
func build(): pass            # make the scene
func tick(_dt): pass          # every frame, scene seconds
func phys(_dt): pass          # every physics step
func _ready():
	R.seed=int(cfg.get("seed",1)); var wh=(OS.get_environment("SIZE") if OS.has_environment("SIZE") else "1080x1920").split("x"); W=float(wh[0]); H=float(wh[1]); tall=H>W; U=(W if tall else H)/1080.0; fps=float(OS.get_environment("FPS")) if OS.has_environment("FPS") else 60.0
	root=SubViewport.new(); root.own_world_3d=true; root.size=Vector2i(int(W),int(H)); root.msaa_3d=Viewport.MSAA_4X; root.render_target_update_mode=SubViewport.UPDATE_ALWAYS; root.positional_shadow_atlas_size=4096; add_child(root); RenderingServer.render_loop_enabled=false; outdir=OS.get_environment("OUT")
	if OS.has_environment("PIPE"):
		pipe=StreamPeerTCP.new(); pipe.connect_to_host("127.0.0.1",int(OS.get_environment("PIPE")))
		for q in 500:
			pipe.poll()
			if pipe.get_status()!=StreamPeerTCP.STATUS_CONNECTING: break
			OS.delay_msec(10)
		if pipe.get_status()!=StreamPeerTCP.STATUS_CONNECTED: push_error("no encoder"); get_tree().quit(1); return
	if OS.has_environment("SNAP"): for s in OS.get_environment("SNAP").split(","): snap.append(float(s))
	space=root.find_world_3d().space; cam=Camera3D.new(); root.add_child(cam); cam.fov=40; hud=CanvasLayer.new(); root.add_child(hud); face("Helvetica Neue",700); limit=float(cfg.get("limit",175)); build(); grade(cfg.get("grade",""))
	if bigL==null: bigL=raw("",96,Vector2(0,.715 if tall else .80),Color.WHITE); bsub=raw("",44,Vector2(0,.775 if tall else .905),Color(1,1,1,.92))
	for l in [bigL,bsub]: hud.move_child(l,-1); l.modulate.a=0
	if dof>0: cam.attributes=CameraAttributesPractical.new(); cam.attributes.dof_blur_far_enabled=true; cam.attributes.dof_blur_amount=dof
	cam.position=camP; cam.look_at(camT)
func _physics_process(d): if not over: phys(d)
func _process(_d):
	if over: return
	if warm<2: warm+=1; tick(0.0); aim_cam(0.0); return   # the picture is one step behind the scene: without this the first frame shows the camera in the wrong place
	var dt=1.0/fps; vt+=dt
	if autoslow: slowmo=maxf(0,slowmo-dt); Engine.time_scale=lerpf(Engine.time_scale,.28 if slowmo>0 else 1.0,.22)
	var sd=dt*Engine.time_scale; st+=sd; hitq.clear()
	for s in swarms: s.sync(sd)
	hitq.sort_custom(func(a,b): return a[0]>b[0]); for q in mini(hitq.size(),7): ev(hitq[q][1],hitq[q][0],hitq[q][2],hitq[q][3])
	tick(sd); aim_cam(dt)
	if endAt<0 and vt>limit: endAt=vt
	var pr=clampf(prog if endAt<0 else .99,0,.99); if int(pr*100)>lastp: lastp=int(pr*100); print("@p ",pr)
	if snap.size() and snapi<snap.size() and vt>=snap[snapi]:
		snapi+=1; RenderingServer.force_draw(); RenderingServer.force_draw(); root.get_texture().get_image().save_png("%s/s_%05.1f.png"%[outdir,vt]); if snapi==snap.size(): done(); return
	if pipe:
		RenderingServer.force_draw(false); push(root.get_texture().get_image()); if bad: push_error("encoder closed"); get_tree().quit(1); return
		still()
	if endAt>=0 and vt>endAt+tail: done()
func aim_cam(dt):
	shake*=exp(-dt*7); fk*=exp(-dt*3.5); bt-=dt; bigL.modulate.a=clampf(bt/.3,0,1); bsub.modulate.a=bigL.modulate.a; relax(bigL); cam.position=camP+Vector3(sin(vt*71),sin(vt*83+1),sin(vt*67+2))*shake
	if not camP.is_equal_approx(camT): cam.look_at(camT,Vector3.UP if absf((camT-camP).normalized().y)<.999 else Vector3.FORWARD)
	if fk>.01 and camP.distance_to(camT)>.1: cam.position=cam.position.lerp(camT,clampf(fk*.022,0,.2))   # snap zoom
	if dof>0: var d=camP.distance_to(camT); cam.attributes.dof_blur_far_distance=d*1.35; cam.attributes.dof_blur_far_transition=d*1.1
func finish(t=2.5): if endAt<0: endAt=vt; tail=t
# clean pictures without text at the best moments: thumbnails are made from these
var stills=[]; var lastStill=-9.0; var want=[]
func still():
	if vt>.45 and stills.is_empty() and want.is_empty(): want.append([vt,.3,"start"])
	for m in marks: if not m.has("s"): m.s=1; if m.y>=.5: want.append([m.t+{"win":1.0,"burst":.7,"fall":.6}.get(m.k,.12),m.y,m.k]); if m.k in ["burst","fall"]: want.append([m.t+1.7,1.0,m.k])
	if want.is_empty() or vt<want[0][0]: return
	var w=want.pop_front(); if vt-lastStill<(2.5 if w[2] not in ["win","burst","fall","full"] else .4) or (stills.size()>=18 and w[2]!="win"): return
	lastStill=vt; hud.visible=false; RenderingServer.force_draw(false); var f="still_%02d.jpg"%stills.size(); root.get_texture().get_image().save_jpg(outdir+"/"+f,.93); hud.visible=true; stills.append({f=f,t=snappedf(vt,.01),k=w[2],y=w[1]})
# frames are packed on other cores while the next one is drawn; order is kept
var Q=[]; var bad=false
func push(im:Image):
	var j={im=im,d=null}; j.t=WorkerThreadPool.add_task(func(): j.d=j.im.save_jpg_to_buffer(.94); j.im=null); Q.append(j); flush(6)
func flush(keep:int):
	while Q.size() and (Q.size()>keep or WorkerThreadPool.is_task_completed(Q[0].t)):
		var j=Q.pop_front(); WorkerThreadPool.wait_for_task_completion(j.t); bad=bad or pipe.put_data(j.d)!=OK
func done():
	over=true; if pipe: flush(0)
	if pipe: pipe.disconnect_from_host()
	facts.marks=marks; facts.stills=stills; var f=FileAccess.open(outdir+"/events.json",FileAccess.WRITE); f.store_string(JSON.stringify({type=cfg.get("type",""),dur=vt,events=events,facts=facts},"",false)); f.close(); get_tree().quit()
func ev(snd:String,v:float,pitch=1.0,pan=0.0,gap=.018):
	if vt-lastSnd.get(snd,-1.0)<gap: return
	lastSnd[snd]=vt; events.append({t=vt,s=snd,v=snappedf(clampf(v,.02,1.6),.001),r=snappedf(pitch*lerpf(1.0,Engine.time_scale,.45),.001),p=snappedf(clampf(pan,-.8,.8),.01)})
# ---------- look ----------
const GRADE={film=[Color(.035,.03,.05),Color(1,.97,.90),1.10,1.12],warm=[Color(.04,.015,.0),Color(1,.95,.84),1.10,1.2],cold=[Color(.0,.02,.05),Color(.92,.98,1),1.12,1.1],punch=[Color(.0,.0,.0),Color(1,1,1),1.2,1.38],soft=[Color(.06,.05,.06),Color(1,.98,.96),1.0,1.15]}   # shadows, lights, contrast, colour
func grade(n:String):
	if not GRADE.has(n) or env==null: return
	var g=GRADE[n]; var r=Gradient.new(); r.set_color(0,g[0]); r.set_color(1,g[1]); r.add_point(.5,g[0].lerp(g[1],.5)); var t=GradientTexture1D.new(); t.gradient=r; env.adjustment_color_correction=t; env.adjustment_contrast=g[2]; env.adjustment_saturation=g[3]
const SOFT="shader_type sky; uniform vec3 base; uniform vec3 a; uniform vec3 b; uniform float k=6.0;\nfloat bx(vec3 d,vec3 n,vec2 s){ vec3 x=normalize(cross(vec3(0.,1.,.001),n)); vec3 y=cross(n,x); float z=dot(d,n); if(z<=0.) return 0.; vec2 p=abs(vec2(dot(d,x),dot(d,y))/z)-s; return (1.-smoothstep(-.06,.03,p.x))*(1.-smoothstep(-.06,.03,p.y)); }\nvoid sky(){ vec3 d=EYEDIR; vec3 c=base*(.35+.65*smoothstep(-.6,.9,d.y)); c+=a*k*bx(d,normalize(vec3(-.8,.55,.5)),vec2(.45,.7)); c+=b*k*.8*bx(d,normalize(vec3(.9,.35,.35)),vec2(.22,.9)); c+=vec3(1.)*k*.7*bx(d,normalize(vec3(.1,1.,.1)),vec2(.7,.35)); c+=a*k*.35*bx(d,normalize(vec3(.3,.25,-1.)),vec2(1.2,.12)); COLOR=c; }"
func studio(bg:Color,base:Color,a:Color,b:Color,k=6.0,amb=.6,sunE=1.6,sunDir=Vector3(-.5,1,.45)):
	env=Environment.new(); var m=ShaderMaterial.new(); m.shader=Shader.new(); m.shader.code=SOFT; for q in [["base",base],["a",a],["b",b]]: m.set_shader_parameter(q[0],Vector3(q[1].r,q[1].g,q[1].b))
	m.set_shader_parameter("k",k); var s=Sky.new(); s.sky_material=m; s.radiance_size=Sky.RADIANCE_SIZE_512; env.sky=s; env.background_mode=Environment.BG_COLOR; env.background_color=bg; post(amb); light(sunDir,Color(1,.97,.93),sunE)
func sky(n:String,amb=.8):
	env=Environment.new(); var si=JSON.parse_string(FileAccess.get_file_as_string("res://skies.json"))[n]; var pm=PanoramaSkyMaterial.new(); pm.panorama=load("res://assets/hdri/%s.exr"%n); var s=Sky.new(); s.sky_material=pm; s.radiance_size=Sky.RADIANCE_SIZE_512; env.sky=s; env.background_mode=Environment.BG_SKY; post(amb)
	var el:float=max(si.el,9.0); var A=deg_to_rad(cfg.get("sunaz",40.0)); var low=clampf(inverse_lerp(40.0,7.0,el),0,1); var e=deg_to_rad(el); light(Vector3(sin(A)*cos(e),sin(e),cos(A)*cos(e)),Color(1,.94,.85).lerp(Color(1,.62,.36),low),lerpf(3.0,2.3,low)); env.sky_rotation=Vector3(0,A-(PI-TAU*si.u),0); var bk=clampf(.5/si.mean,.35,1.7); env.background_energy_multiplier=bk; env.tonemap_exposure=1.05+low*.45
	var hz=Vector3(si.horizon[0],si.horizon[1],si.horizon[2])*bk; env.fog_enabled=true; env.fog_mode=Environment.FOG_MODE_DEPTH; env.fog_depth_begin=60; env.fog_depth_end=900; env.fog_density=.95; env.fog_sky_affect=0; env.fog_aerial_perspective=1; env.fog_light_color=Color(hz.x,hz.y,hz.z)
func post(amb):
	env.ambient_light_source=Environment.AMBIENT_SOURCE_SKY; env.ambient_light_sky_contribution=1; env.ambient_light_energy=amb; env.reflected_light_source=Environment.REFLECTION_SOURCE_SKY; env.tonemap_mode=Environment.TONE_MAPPER_AGX; env.tonemap_exposure=1.1; env.ssao_enabled=true; env.ssao_intensity=2; env.ssil_enabled=true; env.glow_enabled=true; env.glow_intensity=.35; env.glow_hdr_threshold=1.4; env.adjustment_enabled=true; env.adjustment_contrast=1.08; env.adjustment_saturation=1.32; var w=WorldEnvironment.new(); w.environment=env; root.add_child(w)
func light(dir,col,e): sun=DirectionalLight3D.new(); root.add_child(sun); sun.look_at_from_position(dir.normalized()*10,Vector3.ZERO); sun.light_color=col; sun.light_energy=e; sun.shadow_enabled=true; sun.light_angular_distance=1.2; sun.directional_shadow_max_distance=80; sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
func spot(p,t,col,e,ang=35.0,rng=40.0): var l=SpotLight3D.new(); root.add_child(l); l.look_at_from_position(p,t,Vector3.UP if absf((t-p).normalized().y)<.99 else Vector3.RIGHT); l.light_color=col; l.light_energy=e; l.spot_angle=ang; l.spot_range=rng; l.shadow_enabled=true; l.light_size=.4; return l
func mat(c:Color,rough=.4,metal=0.0,o={}): 
	var m=StandardMaterial3D.new(); m.albedo_color=c; m.roughness=rough; m.metallic=metal
	for k in o: m.set(k,o[k])
	return m
const METAL={chrome=[Color(.93,.94,.96),.04],gold=[Color(1,.74,.28),.16],copper=[Color(.96,.55,.38),.18],rose=[Color(.95,.66,.6),.14],black=[Color(.12,.12,.14),.12],steel=[Color(.62,.64,.68),.3]}
func metal(n): var q=METAL[n]; return mat(q[0],q[1],1.0)
func glow(c:Color,e=2.0): return mat(c*.2,.5,0,{emission_enabled=true,emission=c,emission_energy_multiplier=e})
func glass(c:Color,a=.22): return mat(Color(c.r,c.g,c.b,a),.04,0,{transparency=BaseMaterial3D.TRANSPARENCY_ALPHA,metallic_specular=.9,cull_mode=BaseMaterial3D.CULL_DISABLED,rim_enabled=true,rim=.6})
func texmat(n:String,sc:float,tint=Color.WHITE): var t="res://assets/tex/%s_"%n; return mat(tint,1,0,{albedo_texture=load(t+"Diffuse.jpg"),roughness_texture=load(t+"Rough.jpg"),normal_enabled=true,normal_texture=load(t+"nor_gl.jpg"),uv1_triplanar=true,uv1_world_triplanar=true,uv1_scale=Vector3.ONE*sc})
func put(mesh:Mesh,m,p=Vector3.ZERO,b=Basis.IDENTITY,par=null):
	var i=MeshInstance3D.new(); i.mesh=mesh; if m: i.material_override=m
	i.transform=Transform3D(b,p); (par if par else root).add_child(i); return i
func box(s:Vector3): var m=BoxMesh.new(); m.size=s; return m
func ball(r:float,seg=64): var m=SphereMesh.new(); m.radius=r; m.height=2*r; m.radial_segments=seg; m.rings=seg/2; return m
func cyl(r:float,h:float,r2=-1.0,seg=64): var m=CylinderMesh.new(); m.bottom_radius=r; m.top_radius=r if r2<0 else r2; m.height=h; m.radial_segments=seg; m.rings=1; return m
func rbox(s:Vector3,r:float)->ArrayMesh:   # box with soft edges
	var q=SurfaceTool.new(); q.begin(Mesh.PRIMITIVE_TRIANGLES); var h=s/2-Vector3.ONE*r
	for ax in 3:
		for sg in [-1.0,1.0]:
			var a1=(ax+1)%3; var a2=(ax+2)%3; var G=[]
			for a in [a1,a2]: G.append([-s[a]/2,-s[a]/2+r*.35,-s[a]/2+r*.7,-s[a]/2+r,s[a]/2-r,s[a]/2-r*.7,s[a]/2-r*.35,s[a]/2])
			for i in 7:
				for j in 7:
					var c=[]
					for k in [[0,0],[1,0],[1,1],[0,1]]:
						var p=Vector3.ZERO; p[ax]=sg*s[ax]/2; p[a1]=G[0][i+k[0]]; p[a2]=G[1][j+k[1]]; var n=p.clamp(-h,h); var d=(p-n).normalized(); c.append([n+d*r,d])
					for k in ([0,2,1,0,3,2] if sg>0 else [0,1,2,0,2,3]): q.set_normal(c[k][1]); q.add_vertex(c[k][0])
	q.index(); return q.commit()
# ---------- text ----------
func face(n,w=700): font=SystemFont.new(); font.font_names=[n,"Helvetica Neue"]; font.font_weight=w
func text(t:String,size:float,y:float,col=Color.WHITE,x=0.0,al=HORIZONTAL_ALIGNMENT_CENTER,w=0.0)->Label:
	if not tall and w==0: size*=.72; y=y*.5 if y<.1 else y*1.5
	var l=Label.new(); hud.add_child(l); l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART if w==0 else TextServer.AUTOWRAP_OFF; l.add_theme_font_override("font",font); l.add_theme_font_size_override("font_size",int(size*U)); l.add_theme_color_override("font_color",col); l.add_theme_color_override("font_shadow_color",Color(0,0,0,.38 if col.get_luminance()>.4 else 0.0)); l.add_theme_constant_override("shadow_outline_size",int(size*.18*U)); l.add_theme_constant_override("shadow_offset_y",int(size*.04*U)); l.horizontal_alignment=al;l.size=Vector2(W-120*U if w==0 else w*U,size*1.3*U); l.position=Vector2(60*U+x*U,y*H); l.text=t; return l
var hookL=null
func raw(t:String,sz:float,p:Vector2,c:Color)->Label:   # one big line with an outline, centred; p is a part of the screen
	var l=Label.new(); hud.add_child(l); l.text=t; l.add_theme_font_override("font",font); l.add_theme_font_size_override("font_size",int(sz*U)); l.add_theme_color_override("font_color",c); l.add_theme_color_override("font_outline_color",Color(0,0,0,.62)); l.add_theme_constant_override("outline_size",int(sz*.16*U)); l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; l.size=Vector2(W,sz*1.3*U); l.position=Vector2(p.x*W,p.y*H); return l
func banner(t:String,c:Color,sub="",d=1.7): bigL.text=t; bsub.text=sub; bt=d; bigL.add_theme_font_size_override("font_size",int(U*minf(100.0,(1000.0 if tall else 1500.0)/maxf(1,t.length())*2.1))); bigL.add_theme_color_override("font_color",c.lerp(Color.WHITE,.25) if c.get_luminance()>.12 else Color.WHITE); pop(bigL,1.35)
func twist(t:String): banner(t,Color(1,.85,.2),"",2.0); ev("horn",.45,1.1); fk=7.0; mark("twist",t,.8)
func note(t:String): bsub.text=t; bt=maxf(bt,1.2)
func mark(k:String,w:String,y:float): marks.append({t=snappedf(vt,.01),k=k,w=w,y=y})
func hook(t:String,y=.16,col=Color.WHITE,size=74,life=2.6): hookL=[text(t,size,y,col),life]
func hooks(): if hookL: hookL[0].modulate.a=clampf((hookL[1]-vt)/.35,0,1)
func pop(l:Label,k=1.18): l.pivot_offset=l.size/2; var tw=l.get_meta("p",0.0); l.set_meta("p",maxf(tw,k-1)); 
func relax(l:Label): var p=l.get_meta("p",0.0)*exp(-9.0/fps); l.set_meta("p",p); l.pivot_offset=l.size/2; l.scale=Vector2.ONE*(1+p)
# ---------- bodies ----------
func shp(kind:String,v)->RID:
	var r
	match kind:
		"ball": r=P.sphere_shape_create(); P.shape_set_data(r,v)
		"box": r=P.box_shape_create(); P.shape_set_data(r,v/2)
		"cyl": r=P.cylinder_shape_create(); P.shape_set_data(r,{radius=v.x,height=v.y})
		"hull": r=P.convex_polygon_shape_create(); P.shape_set_data(r,v)
	return r
func tri(m:Mesh)->RID: var r=P.concave_polygon_shape_create(); P.shape_set_data(r,{faces=m.get_faces(),backface_collision=true}); return r
func body(s:RID,xf:Transform3D,mode=PhysicsServer3D.BODY_MODE_STATIC,fr=.5,bo=.2,mass=1.0)->RID:
	var b=P.body_create(); P.body_set_mode(b,mode); P.body_add_shape(b,s); P.body_set_space(b,space); P.body_set_param(b,PhysicsServer3D.BODY_PARAM_FRICTION,fr); P.body_set_param(b,PhysicsServer3D.BODY_PARAM_BOUNCE,bo); if mode>=2: P.body_set_param(b,PhysicsServer3D.BODY_PARAM_MASS,mass)
	P.body_set_state(b,PhysicsServer3D.BODY_STATE_TRANSFORM,xf); return b
func wall(s:Vector3,p:Vector3,b=Basis.IDENTITY,m=null,fr=.4,bo=.3)->RID:
	if m: put(box(s),m,p,b)
	return body(shp("box",s),Transform3D(b,p),0,fr,bo)
class Swarm:
	var L; var mm=MultiMesh.new(); var node:MultiMeshInstance3D; var rid=[]; var pv=PackedVector3Array(); var pos=PackedVector3Array(); var on=PackedByteArray(); var snd="wood"; var thr=1.2; var full=9.0; var pitch=1.0; var shape:RID; var mass=1.0; var fr=.45; var bo=.35; var n=0; var floorY=-40.0; var cap=0; var ccd=false; var lock=false; var scl=PackedFloat32Array(); var g=1.0; var quiet=0.0; var damp=.02
	func add(xf:Transform3D,v=Vector3.ZERO,w=Vector3.ZERO,c=Color.WHITE)->int:
		var i=n; if n>=cap: return -1
		n+=1; var b=L.body(shape,xf,2,fr,bo,mass); var S=PhysicsServer3D; S.body_set_state(b,S.BODY_STATE_LINEAR_VELOCITY,v); S.body_set_state(b,S.BODY_STATE_ANGULAR_VELOCITY,w); S.body_set_param(b,S.BODY_PARAM_GRAVITY_SCALE,g); S.body_set_param(b,S.BODY_PARAM_LINEAR_DAMP_MODE,1); S.body_set_param(b,S.BODY_PARAM_LINEAR_DAMP,damp); if ccd: S.body_set_enable_continuous_collision_detection(b,true)
		if lock: S.body_set_axis_lock(b,S.BODY_AXIS_LINEAR_Z,true)
		rid.append(b); pv.append(v); pos.append(xf.origin); on.append(1); mm.visible_instance_count=n; mm.set_instance_transform(i,xf); mm.set_instance_color(i,c); return i
	func kill(i): if on[i]: on[i]=0; PhysicsServer3D.free_rid(rid[i]); mm.set_instance_transform(i,Transform3D(Basis().scaled(Vector3.ONE*.0001),Vector3(0,-9999,0)))
	func clear(): for i in n: kill(i)
	func reset(): clear(); n=0; rid.clear(); pv.clear(); pos.clear(); on.clear(); mm.visible_instance_count=0
	func alive()->int: return on.count(1)
	func vel(i)->Vector3: return PhysicsServer3D.body_get_state(rid[i],PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY)
	func sync(dt):
		var S=PhysicsServer3D; var gv=Vector3(0,-9.81*g*dt,0)
		for i in n:
			if not on[i]: continue
			var x=S.body_get_state(rid[i],S.BODY_STATE_TRANSFORM); if x.origin.y<floorY: kill(i); continue
			mm.set_instance_transform(i,x); pos[i]=x.origin; var v=S.body_get_state(rid[i],S.BODY_STATE_LINEAR_VELOCITY); var d=(v-pv[i]-gv).length(); pv[i]=v
			if d>thr and L.vt>quiet: L.hitq.append([clampf(d/full,.04,1.3),snd,pitch*L.R.randf_range(.92,1.08),clampf(x.origin.x*.15,-.7,.7)])
func swarm(mesh:Mesh,shape:RID,cap:int,m=null,o={})->Swarm:
	var s=Swarm.new(); s.L=self; s.mm.transform_format=MultiMesh.TRANSFORM_3D; s.mm.use_colors=true; s.mm.mesh=mesh; s.mm.instance_count=cap; s.mm.visible_instance_count=0; s.node=MultiMeshInstance3D.new(); s.node.multimesh=s.mm; s.node.custom_aabb=AABB(Vector3.ONE*-500,Vector3.ONE*1000); if m: s.node.material_override=m
	root.add_child(s.node); s.shape=shape; s.cap=cap; for k in o: s.set(k,o[k])
	swarms.append(s); return s
func field(mesh:Mesh,n:int,m)->MultiMesh: var q=MultiMesh.new(); q.transform_format=MultiMesh.TRANSFORM_3D; q.use_colors=true; q.mesh=mesh; q.instance_count=n; var i=MultiMeshInstance3D.new(); i.multimesh=q; i.material_override=m; i.custom_aabb=AABB(Vector3.ONE*-500,Vector3.ONE*1000); root.add_child(i); return q
func tinted(rough=.4,metal_=0.0,o={}): var m=mat(Color.WHITE,rough,metal_,o); m.vertex_color_use_as_albedo=true; m.vertex_color_is_srgb=true; return m
# ---------- real models from the domino catalog ----------
var catl={}
func info(id):
	if catl.is_empty():
		for c in JSON.parse_string(FileAccess.get_file_as_string("res://catalog.json")): catl[c.id]=c
	return catl[id]
func parts(n:Node,t:Transform3D,o:Array):
	if n is Node3D: t=t*n.transform
	if n is MeshInstance3D and n.mesh: o.append([n.mesh,t,n])
	for c in n.get_children(): parts(c,t,o)
func model(id:String,h:float,tris=6000,fit=false)->Dictionary:   # one mesh, standing, centred on its middle, h metres tall (or longest side = h)
	var c=info(id); var src=load("res://assets/"+c.file).instantiate(); var o=[]; parts(src,Transform3D.IDENTITY,o); var f=c.part
	if f.begins_with("#"): o=[o[int(f.substr(1))%o.size()]]
	elif f=="x+": o=o.filter(func(m): return m[1].origin.x>.01)
	elif f=="x-": o=o.filter(func(m): return m[1].origin.x<-.01)
	var B=Basis.from_euler(Vector3(c.rot[0],c.rot[1],c.rot[2])*PI/180); var lo=Vector3.ONE*1e9; var hi=-lo; var S=[]; var total=0
	for m in o:
		var t=Transform3D(B,Vector3.ZERO)*m[1]
		for s in m[0].get_surface_count():
			var a=m[0].surface_get_arrays(s); var v=a[Mesh.ARRAY_VERTEX]
			for i in v.size(): v[i]=t*v[i]; lo=lo.min(v[i]); hi=hi.max(v[i])
			a[Mesh.ARRAY_VERTEX]=v; var nb=t.basis.inverse().transposed(); var nn=a[Mesh.ARRAY_NORMAL]
			if nn: for i in nn.size(): nn[i]=(nb*nn[i]).normalized()
			a[Mesh.ARRAY_NORMAL]=nn; a[Mesh.ARRAY_TANGENT]=null; a[Mesh.ARRAY_BONES]=null; a[Mesh.ARRAY_WEIGHTS]=null; if a[Mesh.ARRAY_INDEX]==null:
				var ix=PackedInt32Array(); ix.resize(v.size())
				for i in v.size(): ix[i]=i
				a[Mesh.ARRAY_INDEX]=ix
			total+=a[Mesh.ARRAY_INDEX].size()/3; S.append([a,m[2].get_active_material(s)])
	var d=hi-lo; var k=h/(maxf(d.x,maxf(d.y,d.z)) if fit else d.y); var mid=(lo+hi)/2; var im=ImporterMesh.new(); var all=PackedVector3Array()
	for s in S: 
		var v=s[0][Mesh.ARRAY_VERTEX]
		for i in v.size(): v[i]=(v[i]-mid)*k
		var stp=maxi(1,v.size()/1500); for i in range(0,v.size(),stp): all.append(v[i])
		s[0][Mesh.ARRAY_VERTEX]=v; im.add_surface(Mesh.PRIMITIVE_TRIANGLES,s[0])
	if total>tris: im.generate_lods(60,25,[])
	var am=ArrayMesh.new()
	for s in S.size():
		var a=S[s][0]; var want=a[Mesh.ARRAY_INDEX].size()*minf(1.0,float(tris)/total)
		if total>tris:
			for l in im.get_surface_lod_count(s):
				var ix=im.get_surface_lod_indices(s,l); a[Mesh.ARRAY_INDEX]=ix; if ix.size()<=want*1.2: break
		if a[Mesh.ARRAY_INDEX].size()<3: continue
		var sf=SurfaceTool.new(); sf.create_from_arrays(a); if a[Mesh.ARRAY_TEX_UV]!=null and a[Mesh.ARRAY_NORMAL]!=null: sf.generate_tangents()
		sf.commit(am); var mt=S[s][1]; if mt is BaseMaterial3D: mt=mt.duplicate(); mt.cull_mode=BaseMaterial3D.CULL_DISABLED; mt.vertex_color_use_as_albedo=false; if "glass" in mt.resource_name: mt.transparency=0; mt.albedo_color=Color(.03,.06,.04); mt.albedo_texture=null; mt.roughness=.08
		am.surface_set_material(am.get_surface_count()-1,mt)
	src.free(); var cv=ConvexPolygonShape3D.new(); var sm=ArrayMesh.new(); var ar=[]; ar.resize(Mesh.ARRAY_MAX); ar[Mesh.ARRAY_VERTEX]=all; sm.add_surface_from_arrays(Mesh.PRIMITIVE_POINTS,ar); var hull=all
	var dirs=PackedVector3Array(); var N=46; for i in N: var y=1-2*(i+.5)/N; var r=sqrt(1-y*y); dirs.append(Vector3(cos(i*2.39996)*r,y,sin(i*2.39996)*r))
	var pts=PackedVector3Array(); for dd in dirs:
		var b=-1e9; var bp=Vector3.ZERO
		for p in all:
			var q=p.dot(dd)
			if q>b: b=q; bp=p
		if not pts.has(bp): pts.append(bp)
	return {mesh=am,hull=pts,size=d*k,label=c.label,snd={"metal":"tin","glass":"glass","stone":"stone"}.get(c.snd,"wood"),h=c.h,id=id}
func hsv(i,n,s=.75,v=.95,o=0.0): return Color.from_hsv(fmod(float(i)/n+o,1.0),s,v)
