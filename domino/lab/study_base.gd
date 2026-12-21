extends "res://lab/base.gd"
var label:Label
var idx=-1
var scene
var mode
var value
var age
var ink
var steel
var brass
var ballmat
var rig=[]
var stats
var span
var radius
var mass
func build():
	span=cfg.seconds
	limit=span*cfg.steps.size()+1
	studio(Color("c8cecf"),Color(.38,.4,.44),Color(1,.94,.85),Color(.8,.92,1),5,.73,1.7)
	sun.light_angular_distance=6
	sun.directional_shadow_max_distance=34
	env.tonemap_exposure=.84
	env.ssil_enabled=false
	env.glow_enabled=false
	env.adjustment_saturation=1.11
	env.ssr_enabled=true
	label=text("",46 if tall else 38,.046,Color.WHITE,-10,HORIZONTAL_ALIGNMENT_LEFT,950)
	facts.steps=[]
func release():
	for b in rig:
		var sh=P.body_get_shape(b,0)
		P.free_rid(b)
		P.free_rid(sh)
	rig.clear()
	for s in swarms:
		s.clear()
		P.free_rid(s.shape)
	swarms.clear()
func _exit_tree(): release()
func start():
	release()
	if scene:
		for o in root.get_children():
			if not o in keep: o.free()
	else: keep=root.get_children()
	scene=cfg.steps[idx]
	mode=scene.id
	value=scene.value
	R.seed=int(scene.seed)
	radius=scene.radius
	mass=scene.mass
	ink=Color(scene.color)
	steel=mat(Color("c1c9d2"),.19,.97)
	brass=mat(Color("ffbb52"),.17,.94)
	ballmat=mat(ink,.14,.18,{clearcoat_enabled=true,clearcoat_roughness=.09})
	put(box(Vector3(950,.1,950)),mat(Color(scene.bg).darkened(.19),.67),Vector3(0,-.65,0))
	label.text=scene.label
	stats={parameter=value,label=label.text,t=vt,peak=0.0,errors=0}
	facts.steps.append(stats)
	frame(5.2,1.55,.28)
	if scene.get("finish")=="marble":
		var noise=FastNoiseLite.new()
		noise.seed=int(scene.seed)
		noise.frequency=.014
		noise.fractal_octaves=5
		var tex=NoiseTexture2D.new()
		tex.noise=noise
		var ramp=Gradient.new()
		ramp.set_color(0,Color("ebe9e4"));ramp.set_color(1,Color("faf6ee"))
		ramp.add_point(.49,Color("d1d4d7"));ramp.add_point(.5,Color("898b95"));ramp.add_point(.515,Color("f2f3f1"))
		tex.color_ramp=ramp
		ballmat.albedo_texture=tex
		ballmat.uv1_triplanar=true
		ballmat.uv1_scale=Vector3.ONE*.52
		ballmat.albedo_color=Color.WHITE
	if scene.get("finish")=="satin": ballmat.roughness=.41
	if scene.get("finish")=="pearl": ballmat.metallic=.55
	if extra(): return
	if mode=="cubes": cubes()
	else: soft()
var keep=[]
func extra(): return false
func advance(_dt): return false
func frame(width,y,theta,tilt=.28):
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.size=width*H/W if tall else width*1.13
	camT=Vector3.UP*y
	camP=camT+Vector3(sin(theta),tilt,cos(theta))*14
func in_frame(p:Vector3):
	var pixel=cam.unproject_position(p)
	return pixel.x>=0 and pixel.x<=W and pixel.y>=0 and pixel.y<=H
# The shared swarm reports a velocity impulse per body. Collapse simultaneous
# contacts into stereo material groups before the sample bank is mixed.
var impulse_frame=-1.
func ev(snd:String,v:float,pitch_scale=1.0,pan=0.0,gap=.018):
	if hitq.size() and snd==hitq[0][1]:
		if impulse_frame==vt: return
		impulse_frame=vt
		var groups={}
		for hit in hitq:
			var key=hit[1]+str(sign(hit[3]))
			if not groups.has(key): groups[key]=[hit[1],0.,0.,0.,0.]
			var g=groups[key]
			var power=hit[0]*hit[0]
			g[1]+=power
			g[2]+=hit[2]*power
			g[3]+=hit[3]*power
			g[4]+=1
		for g in groups.values():
			var amp=sqrt(g[1]/g[4])*(1.+log(g[4])*.14)
			super.ev(g[0],minf(1.4,amp),g[2]/g[1]*(.92+.12*amp),g[3]/g[1],0.)
		return
	if hitq.size() and snd==hitq[-1][1] and impulse_frame==vt: return
	super.ev(snd,v,pitch_scale,pan,gap)
func tick(dt):
	if dt==0: return
	var step=mini(floori((vt-.5*dt)/span),cfg.steps.size()-1)
	age=vt-step*span
	if step!=idx:
		idx=step
		start()
	if advance(dt): pass
	elif mode=="cubes": cube_tick()
	else: soft_tick(dt)
	prog=vt/(span*cfg.steps.size())
	if vt+.5*dt>=span*cfg.steps.size(): endAt=0;tail=0
func disk(r,h,y,m):
	return put(cyl(r,h,r,128),m,Vector3.UP*y)
func plinth(r):
	disk(r*.92,.43,-.385,steel)
	disk(r*.97,.04,-.15,brass)
	disk(r,.13,-.065,steel)
var swarm_c
func cubes():
	frame(8.65,1.82,.45,.59)
	var side=roundi(pow(value,1./3))
	var a=(1.95+radius*.5)/side
	var dim=Vector3.ONE*a*.89
	var tray=mat(Color("ede8dc"),.39,.08)
	put(rbox(Vector3(6,.6,6),.11),tray,Vector3.DOWN*.3)
	rig.append(wall(Vector3(6,.6,6),Vector3.DOWN*.3,Basis.IDENTITY,null,.45,.08))
	for k in 4:
		var rot=Basis(Vector3.UP,k*PI/2)
		var pos=rot*Vector3(0,.18,2.95)
		put(rbox(Vector3(6,.36,.10),.035),steel,pos,rot)
		rig.append(wall(Vector3(6,10,.2),rot*Vector3(0,4.9,3),rot))
	swarm_c=swarm(rbox(dim,a*.055) if side<12 else box(dim),shp("box",dim),int(value),tinted(.27,.17),{snd="tok",mass=mass*1000/value,fr=scene.get("friction",.44),bo=scene.get("restitution",.22),thr=.6,full=9.,g=.6,ccd=side<10})
	for x in side:
		for z in side:
			for y in side:
				var p=Vector3(x-(side-1)*.5,y+.5,z-(side-1)*.5)*a
				p.y+=scene.drop
				var v=Vector3(p.x,-.35,p.z)*(.57+.095*scene.get("layout",1))
				swarm_c.add(Transform3D(Basis.IDENTITY,p),v,Vector3(.26,.14,.18) if side<5 else Vector3.ZERO,ink.lightened(.27*y/side))
	stats.count=swarm_c.n
func cube_tick():
	if hitq.size() and stats.peak==0: mark("burst",label.text,.85);stats.peak=hitq.size()
	if Engine.get_process_frames()%6==0:
		for p in swarm_c.pos:
			if not in_frame(p) or p.y>5.7 or p.y<-.01 or abs(p.x)>3.05 or abs(p.z)>3.05: stats.errors+=1
const N=20
var yv=PackedFloat64Array()
var vel=PackedFloat64Array()
var force=PackedFloat64Array()
var twin
func refract():
	return mat(Color(.4,.77,.86,.17),.08,.08,{transparency=1,refraction_enabled=true,refraction_scale=.012,rim_enabled=true,rim=.72})
var shade
var shell
var piston
var press
var head
var speed
var softness
var contact
var bounce
var kspring
var damping
func soft():
	press=mode=="pressure"
	softness=.65 if press else float(value)*.01 if mode!="materials" else 0.
	if mode=="elasticity": softness=.35
	if mode=="materials":
		softness={"Glass":.08,"Rubber":.48,"Steel":0.,"Jelly":.93,"Foam":.79}[value]
		ballmat={"Glass":refract(),"Rubber":mat(ink,.66),"Steel":steel,"Jelly":mat(Color("ef3961"),.08,.11,{clearcoat_enabled=true}),"Foam":mat(Color("fff0bc"),.96)}[value]
	kspring=16.*pow(215,1.-softness) if not press else 235.
	damping=.07+softness*softness*.98
	if mode=="elasticity": damping=.03+pow(1.-value*.01,2)*1.4
	if mode=="materials" and value=="Foam": damping=3.5
	contact=false
	bounce=0
	plinth(2.05 if press else 1.8)
	if press:
		frame(5.5,1.6,.31,.2)
		head=2.65
		speed=-.9
		piston=disk(1.94,.31,head+.155,steel)
		for q in [[1.78,.18,.4,brass],[1.36,11.,5.99,steel],[1.46,.13,.56,steel]]:
			var child=disk(q[0],q[1],head+q[2],q[3])
			child.reparent(piston)
	else: frame(5.35 if not tall else 4.8,1.88,.25,.25)
	yv.resize(N+1);vel.resize(N+1);force.resize(N+1)
	for i in N+1:
		yv[i]=2*radius*i/N+(.0 if press else scene.drop)
		vel[i]=0 if press else -.35
	shell=put(ArrayMesh.new(),ballmat)
	if mode=="jelly":
		frame(11.1,1.2,.1)
		twin=put(shell.mesh,mat(ink.inverted(),.17,.22))
		for i in N+1: vel[i]=-2.6;yv[i]-=.46
	if mode=="gap":
		frame(7.2,2.95,.18)
		var ring=TorusMesh.new()
		ring.inner_radius=radius*value*.01
		ring.outer_radius=ring.inner_radius+.36
		put(ring,steel,Vector3.UP*2.1)
		for i in N+1: yv[i]+=1.9
		kspring=62.
		damping=.9
	var gradient=Gradient.new()
	gradient.set_color(0,Color(0,0,0,.68))
	gradient.set_color(1,Color(0,0,0,0))
	var tex=GradientTexture2D.new()
	tex.gradient=gradient
	tex.fill=GradientTexture2D.FILL_RADIAL
	tex.fill_from=Vector2(.5,.5)
	tex.fill_to=Vector2(1,.5)
	var plane=PlaneMesh.new()
	plane.size=Vector2.ONE*3.45
	shade=put(plane,mat(Color.WHITE,1,0,{transparency=1,albedo_texture=tex,shading_mode=0}),Vector3.UP*.003)
	shade.cast_shadow=0
func soft_tick(dt):
	var steps=ceili(dt*maxf(3000.,damping*5.*sqrt(kspring*N*(N+1)/mass)))
	var h=dt/steps
	var rest=radius*2/N
	var m=mass/(N+1)
	for it in steps:
		for i in N+1: force[i]=-9.81*m if mode!="jelly" else -1.75*m
		if mode=="gap":
			for i in N+1:
				var dist=yv[i]-2.1
				if abs(dist)<.48:
					var width=sqrt(maxf(0,1.-pow(2.*i/N-1,2)))
					var squeeze=maxf(0,width-value*.01)*(1.-abs(dist)/.48)
					force[i]+=squeeze*(dist*4.-vel[i]*1.55)
					if squeeze>.05: ev("rubber",squeeze*.46,.78,0,.17)
		for i in N:
			var strain=(yv[i+1]-yv[i])/rest
			var f=kspring*N*rest*(strain-1.)/maxf(.10,strain)+damping*sqrt(m*kspring*N)*(vel[i+1]-vel[i])*2.
			force[i]+=f
			force[i+1]-=f
		if press:
			var push=age<span*.62
			var load=38.+value*11.
			speed+=h*((-load if push else 420.)-39.*speed)/3.
			speed=clampf(speed,-2.,2.3)
			head=minf(3.25,head+h*speed)
			if head>=3.25: speed=0.
		for i in N+1:
			vel[i]+=h*force[i]/m
			if mode=="elasticity" and yv[0]<.04: vel[i]*=exp(-h*(1.-value*.01)*26.)
			yv[i]+=h*vel[i]
		if yv[0]<0:
			if not press and not contact and vel[0]<-.38:
				var strength=minf(1.3,-vel[0]*.145)
				ev({"Glass":"glass","Rubber":"rubber","Steel":"plate","Jelly":"splash","Foam":"soft"}[value] if mode=="materials" else "plate" if softness<.2 else ("rubber" if softness<.7 else "soft"),strength,1.32-softness*.6)
				if softness>.45: ev("splash",strength*.45,.8)
				if not bounce: mark("burst",label.text,.85)
				bounce+=1
			contact=true
			yv[0]=0.;vel[0]=0.
		elif yv[0]>.012: contact=false
		if press and yv[N]>head:
			if not bounce:
				ev("tin",.55,.68);ev("soft",.85,.88);mark("burst",label.text,.85);bounce=1
			speed=(speed*3.+m*vel[N])/(3.+m)
			yv[N]=head;vel[N]=speed
	if press:
		piston.position.y=head+.155
		if abs(speed)>.15: ev("motor",.12+.08*abs(speed),.8+abs(speed)*.14,0,.115)
	shade.material_override.albedo_color=Color(1,1,1,.88/(1+4*yv[0]))
	stats.radius=maxf(stats.get("radius",0),radius)
	stats.peak=maxf(stats.peak,1-(yv[N]-yv[0])/(2*radius))
	surface(rest)
	if mode=="jelly":
		shade.visible=false
		shell.transform=Transform3D(Basis(Vector3.BACK,PI/2),Vector3.UP*1.3)
		twin.transform=Transform3D(Basis(Vector3.BACK,-PI/2),Vector3.UP*1.3)
		twin.mesh=shell.mesh
func surface(rest):
	var rr=[]
	for i in N+1:
		var a=maxi(0,i-2)
		var b=mini(N,i+2)
		var ratio=(yv[b]-yv[a])/((b-a)*rest)
		if not is_finite(ratio) or ratio<=0: stats.errors+=1
		var u=2.*i/N-1
		rr.append((1.+(.14*(1.-ratio)*(1.-u*u) if press else 0.))*radius*pow(maxf(0,1.-pow(abs(u),6 if press else scene.get("shape",2))),.5)/pow(maxf(.08,ratio),.41))
	if mode=="gap":
		for i in N+1:
			var dist=absf(yv[i]-2.1)
			rr[i]=minf(rr[i],radius*value*.01+maxf(0,dist-.2)*1.3)
	stats.radius=maxf(stats.radius,rr.max())
	if mode!="jelly" and age>.05 and (not in_frame(Vector3.UP*yv[N]) or not in_frame(Vector3.UP*yv[0])): stats.errors+=1
	if rr.max()>2.25: stats.errors+=1
	var s=SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in N+1:
		var a=maxi(0,i-1)
		var b=mini(N,i+1)
		for j in 64:
			var v=Vector3(cos(j*TAU/64),0,sin(j*TAU/64))
			s.set_normal((v*(yv[b]-yv[a])+Vector3.UP*(rr[a]-rr[b])).normalized() if i>0 and i<N else Vector3.UP*sign(i-1))
			s.add_vertex(v*rr[i]+Vector3.UP*yv[i])
			if i<N:
				var p=i*64+j
				var q=i*64+(j+1)%64
				for n in [p,q,p+64,q,q+64,p+64]: s.add_index(n)
	shell.mesh=s.commit()
