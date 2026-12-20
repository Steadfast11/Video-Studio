extends "res://lab/base.gd"
# Thousands of small dominoes. The wave runs through them and the fallen backs show a picture.
var nx=90; var ny=128; var mm:MultiMesh; var T0=PackedFloat32Array(); var act=[]; var ptr=0; var ord=[]; var dz=.125; var dx=.085; var h=.2; var cnt:Label; var wv=0.0; var total=0; var dur=26.0; var img:Image; var fell=0; var run=[]; var bgc
func build():
	var id=cfg.get("picture","duck"); bgc=Color.from_hsv(cfg.get("hue",.55),.5,.8); if not tall: nx=170; ny=84
	photo(id)
	studio(Color(.93,.92,.90),Color(.8,.8,.78),Color(1,1,1),Color(1,.95,.88),2.0,.5,1.7,Vector3(-.6,.8,.75)); sun.directional_shadow_max_distance=40; dur=float(cfg.get("time",24))
	put(box(Vector3(200,.2,200)),mat(Color(.93,.92,.90),.5),Vector3(0,-.1,0)); total=nx*ny; mm=field(rbox(Vector3(dx*.92,h,.034),.006),total,domat())
	var mode=cfg.get("wave","diagonal"); var mxx=0.0; for y in ny: for x in nx:
		var i=y*nx+x; var u=float(x)/nx; var v=float(y)/ny; var t=0.0; match mode:
			"diagonal": t=v+u*.5
			"center": t=v+absf(u-.5)*.9
			"snake": t=v+.12*sin(u*9)+.12
			"line": t=v
			"edges": t=v+(.5-absf(u-.5))*.9
		T0.append(t); mxx=maxf(mxx,t); mm.set_instance_transform(i,Transform3D(Basis(),pos_(x,y)+Vector3(0,h/2,0))); var c=img.get_pixel(x,y); mm.set_instance_color(i,c)
	for i in total: T0[i]=T0[i]/mxx*dur+1.6; ord.append(i)
	ord.sort_custom(func(a,b): return T0[a]<T0[b]); face("DIN Alternate",700); cnt=text("0",150,.05,Color(.12,.12,.14)); hook(cfg.get("hook","%d dominoes hide a picture"%total),.125,Color(.12,.12,.14),58,3.0); cam.fov=38
func domat(): # white from the front, picture colour on the back and top
	var m=ShaderMaterial.new(); m.shader=Shader.new(); m.shader.code="shader_type spatial; varying float b; void vertex(){ b=step(NORMAL.z,-.5); } void fragment(){ vec3 c=pow(COLOR.rgb,vec3(2.2)); ALBEDO=mix(vec3(.82,.81,.78),c,b); ROUGHNESS=.35; CLEARCOAT=.3; }"; return m
func pos_(x,y): return Vector3((x-(nx-1)/2.0)*dx,0,(y-(ny-1)/2.0)*dz)
func photo(id):   # take the picture first: a real model in front of a colour, seen by the same camera
	var o=model(id,2.0,60000); var m=put(o.mesh,null,Vector3.ZERO,Basis(Vector3.UP,cfg.get("turn",.5))); var l=DirectionalLight3D.new(); l.rotation=Vector3(-.7,-.6,0); l.light_energy=1.5; root.add_child(l); var e=Environment.new(); e.background_mode=Environment.BG_COLOR; e.background_color=bgc; e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color=Color.WHITE; e.ambient_light_energy=.75; e.adjustment_enabled=true; e.adjustment_saturation=1.35; e.adjustment_contrast=1.12; cam.environment=e
	var asp=(nx*dx)/(ny*dz); cam.fov=30; var need=maxf(o.size.y,maxf(o.size.x,o.size.z)/asp)*1.18; cam.position=Vector3(0,.25,need/2/tan(deg_to_rad(15))); cam.look_at(Vector3.ZERO); for q in [m,l,cam]: q.force_update_transform()
	for q in 3: RenderingServer.force_draw()
	img=root.get_texture().get_image(); var cw=int(H*asp); img=img.get_region(Rect2i(int((W-cw)/2),0,cw,int(H))); img.resize(nx,ny,Image.INTERPOLATE_LANCZOS); img.convert(Image.FORMAT_RGBA8); cam.environment=null; m.free(); l.free()
func tick(dt):
	hooks(); relax(cnt); var wt=vt; while ptr<total and T0[ord[ptr]]<=wt: run.append(ord[ptr]); ptr+=1
	var nr=[]; var lim=1.21; for i in run:
		var a=minf(lim,pow((wt-T0[i])/.28,2)*lim); var x=i%nx; var y=i/nx; var p=pos_(x,y)+Vector3(0,0,.017); var b=Basis(Vector3.RIGHT,a); mm.set_instance_transform(i,Transform3D(b,p+b*Vector3(0,h/2,-.017))); if a<lim: nr.append(i)
	if run.size()>nr.size(): for q in mini(3,run.size()/60+1): ev("tick",.16+.1*R.randf(),R.randf_range(.8,1.35),R.randf_range(-.6,.6),.0)
	fell+=run.size()-nr.size(); run=nr; cnt.text=str(fell); prog=float(fell)/total; var front=clampf((wt-1.6)/dur,0,1); var zz=(front-.5)*ny*dz; var k=smoothstep(.72,1.0,front+maxf(0,wt-1.6-dur)*.2); var near=Vector3(sin(vt*.2)*1.2,3.1,zz+5.2); var tn=Vector3(0,0,zz-.6); var far=Vector3(0,(26.0 if tall else 18.5),.02); var tf=Vector3(0,0,.0)
	if vt<1.5: near.z-=0
	camP=near.lerp(far,k); camT=tn.lerp(tf,k); if k>.97: camT=Vector3(0,0,-.35)
	if fell>=total: finish(3.8); facts={dominoes=total,picture=info(cfg.get("picture","duck")).label}
