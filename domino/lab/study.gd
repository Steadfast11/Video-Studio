extends "res://lab/study_base.gd"
var nodes=[]
var magnets=[]
var phase
var driver
var basket
var counter
var guides=[]
func extra():
	nodes=[];magnets=[];guides=[]
	phase=0.;speed=0.;counter=0
	match mode:
		"magnets","fieldstrength","angle","fracture": rigid()
		"spiral": spiral()
		"brushes","grass": fibers()
		"cloth","sharp": sheet()
		"bendload","stretch": beam()
		_: return false
	return true
func advance(dt):
	match mode:
		"magnets","fieldstrength","angle","fracture": rigid_tick()
		"spiral": roll(dt)
		"brushes","grass": comb(dt)
		"cloth","sharp": drape(dt)
		"bendload","stretch": flex(dt)
		_: return false
	return true
func rigid():
	frame(8.4,1.5,.36,.53)
	put(rbox(Vector3(6,.6,5),.12),mat(Color("e9e2d4"),.46),Vector3.DOWN*.3)
	rig.append(wall(Vector3(6,.6,5),Vector3.DOWN*.3))
	for k in 4:
		var rot=Basis(Vector3.UP,k*PI/2)
		var b=2.55 if k%2==0 else 3.05
		rig.append(wall(Vector3(6,9,.1),rot*Vector3(0,3,b),rot))
		put(box(Vector3(6 if k%2==0 else 5,.42,.08)),glass(Color(.6,.87,1),.28),rot*Vector3(0,.21,b),rot)
	if mode=="fracture":
		frame(8.65,1.4,.84,.45)
		var dim=Vector3(.42,.29,.34)
		var blocks=swarm(rbox(dim,.018),shp("box",dim),90,tinted(.44),{snd="stone",mass=mass,fr=scene.get("friction",.4),thr=.76})
		for i in 9:
			for j in 10:
				var b=blocks.add(Transform3D(Basis.IDENTITY,Vector3((j-4.5)*.423+(i%2)*.13,(i+.5)*.291,-.6)),Vector3.ZERO,Vector3.ZERO,ink.lightened(i*.032))
				P.body_set_state(blocks.rid[b],P.BODY_STATE_SLEEPING,true)
		swarm_c=swarm(ball(.39),shp("ball",.39),1,brass,{mass=value,snd="plate",ccd=true})
		swarm_c.add(Transform3D(Basis.IDENTITY,Vector3(0,1.12+.12*scene.layout,2.)),Vector3(0,.9,-7.))
	elif mode=="angle":
		var rot=Basis(Vector3.BACK,-deg_to_rad(value))
		var pos=Vector3(-.65,1.6*sin(deg_to_rad(value))+.1,0)
		rig.append(wall(Vector3(3.2,.18,1.3),pos,rot,steel,scene.get("friction",.32),scene.get("restitution",.23)))
		swarm_c=swarm(ball(.33),shp("ball",.33),1,ballmat,{snd="rubber",mass=mass,bo=.48,ccd=true})
		swarm_c.add(Transform3D(Basis.IDENTITY,pos+rot*Vector3(-1.12,.6,0)))
	else:
		frame(8.,.6,.12,1.1)
		var n=int(value) if mode=="magnets" else 4
		for j in n:
			var v=Vector3(cos(j*TAU/n),0,sin(j*TAU/n))*(.95+.1*scene.layout)
			magnets.append(v)
			put(cyl(.19,.25),brass,v+Vector3.UP*.125)
			rig.append(body(shp("cyl",Vector2(.19,.25)),Transform3D(Basis.IDENTITY,v+Vector3.UP*.125)))
		swarm_c=swarm(ball(.092,16),shp("ball",.092),96,steel,{snd="clink",mass=mass*.1,fr=.12,bo=.24,ccd=true})
		for i in 48+12*scene.layout:
			var a=i*TAU/(48+12*scene.layout)
			swarm_c.add(Transform3D(Basis.IDENTITY,Vector3(cos(a)*2.23,.22,sin(a)*2.23)))
func rigid_tick():
	if hitq.size() and not counter: mark("burst",label.text,.9);counter=1
	if mode=="fracture" and age>.06:
		for b in swarms[0].pos:
			if not in_frame(b) or b.y<-.05: stats.errors+=1
	for i in swarm_c.n:
		var p=swarm_c.pos[i]
		if not p.is_finite() or p.y<-.1 or (age>.06 and not in_frame(p)): stats.errors+=1
		stats.peak=maxf(stats.peak,swarm_c.vel(i).length())
		if magnets.size():
			var f=Vector3.ZERO
			for v in magnets:
				var d=v-p
				d.y=0
				f+=d.normalized()/(.13+d.length_squared())
			P.body_apply_central_force(swarm_c.rid[i],f.limit_length(4)*(.1*value if mode=="fieldstrength" else .45))
func helix(u):
	var a=u*TAU*value
	return Vector3(cos(a)*radius*1.55,4.55-4.25*u,sin(a)*radius*1.55)
func spiral():
	frame(5.9,2.25,.43,.28)
	plinth(1.8)
	var s=SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count=int(value)*80
	for i in count+1:
		var u=float(i)/count
		var t=(helix(u+.001)-helix(u-.001)).normalized()
		var v=t.cross(Vector3.UP).normalized()
		for j in 20:
			var n=v.rotated(t,j*TAU/20.)
			s.set_normal(n);s.add_vertex(helix(u)+.28*n)
			if i<count:
				var p=20*i+j
				var q=i*20+(j+1)%20
				for a in [p,p+20,q,q,p+20,q+20]: s.add_index(a)
	var tube=refract()
	tube.cull_mode=2
	tube.refraction_enabled=false
	tube.albedo_color=Color(.26,.62,.81,.19)
	put(s.commit(),tube)
	driver=put(ball(.235),ballmat)
	speed=2.45+value*.73
func roll(dt):
	var length=sqrt(pow(radius*1.55*TAU*value,2)+4.25*4.25)
	speed+=dt*(9.81*4.25/length*.714-.08*speed/mass)
	phase+=speed*dt/length
	if phase>1.:
		phase=1.
		if abs(speed)>.38: ev("glass",minf(1,abs(speed)*.21),1.1);mark("burst",label.text,.7)
		speed*=-.56
	driver.position=helix(phase)
	stats.peak=maxf(stats.peak,phase)
	if abs(speed)>.6: ev("tick",abs(speed)*.023,.9+abs(speed)*.11,driver.position.x*.3,.11)
func fibers():
	frame(6.55,1.,.42,.55)
	var brush=mode=="brushes"
	put(rbox(Vector3(4,.6,3),.09),steel,Vector3.DOWN*.3)
	var rod=BoxMesh.new()
	rod.size=Vector3.ONE
	var groups=mini(64,int(value))
	var w=clampf(1.35/sqrt(value),.006,.082)
	for i in groups:
		var count=int((value+groups-i-1)/groups)
		var f=field(rod,count,tinted(.39))
		var a=(i+.5)/groups*3.6-1.8
		var origin=Vector3(a,0,0)
		for j in count:
			var x=R.randf_range(-1.8,1.8)/groups
			var z=R.randf_range(-1.34,1.34)
			var h=1.62 if brush else R.randf_range(.85,1.45)
			var col=ink if brush else Color("71b82d")
			f.set_instance_transform(j,Transform3D(Basis.from_scale(Vector3(w,h,w)),Vector3(x,h*.5,z)))
			f.set_instance_color(j,col.lightened(R.randf_range(0,.28)) if not brush or i%10<6 else Color("ffc329"))
		guides.append([root.get_child(-1),origin,0.,0.])
	driver=put(cyl(.29,3.15),brass,Vector3.ZERO,Basis(Vector3.RIGHT,PI/2))
	stats.count=value
func comb(dt):
	var x=-2.26*cos(age*TAU/span)
	driver.position=Vector3(x,1.14 if mode=="brushes" else .84,0)
	for q in guides:
		var dist=x-q[1].x
		var load=sign(-sin(age*TAU/span))*maxf(0,1.-abs(dist)/.68)
		var k=38.+log(value)*4.
		q[3]+=dt*(load*104.-k*q[2]-7*q[3])/mass
		q[2]=clampf(q[2]+dt*q[3],-1.21,1.21)
		var axis=Vector2(-sin(q[2]),cos(q[2]))
		var delta=Vector2(dist,driver.position.y)
		if abs(axis.cross(delta))<.335 and delta.dot(axis)>0.:
			var tangent=asin(.335/delta.length())
			q[2]=atan2(-dist,delta.y)+tangent*sign(-sin(age*TAU/span))
			q[3]*=.6
		q[0].transform=Transform3D(Basis(Vector3.BACK,q[2]),q[1])
		stats.peak=maxf(stats.peak,abs(q[2]))
		if abs(load)>.45: ev("soft",.025*log(value),1.65-.06*log(value),x*.24,.09)
var heights=PackedFloat32Array()
var rate=PackedFloat32Array()
var resolution
var pitch
var indices=PackedInt32Array()
var vertices=PackedVector3Array()
func sheet():
	frame(5.45,1.68,.49,.62)
	resolution=roundi(sqrt(value)) if mode=="cloth" else 48
	pitch=3.3/resolution
	var n=resolution+1
	var count=n*n
	heights.resize(count);rate.resize(count);vertices.resize(count)
	heights.fill(3.2);rate.fill(-.42)
	indices.clear()
	for i in n:
		for j in n:
			var p=i*n+j
			vertices[p]=Vector3(i*pitch-1.65,3.2,j*pitch-1.65)
			if i<resolution and j<resolution: indices.append_array(PackedInt32Array([p,p+n,p+1,p+1,p+n,p+n+1]))
	plinth(1.31)
	if mode=="cloth": put(ball(radius),brass,Vector3.UP*radius)
	else: put(cyl(1.05,1.85,value*.01),steel,Vector3.UP*.925)
	ballmat.cull_mode=2
	shell=put(ArrayMesh.new(),ballmat)
	stats.faces=resolution*resolution
func drape(dt):
	var n=resolution+1
	var count=n*n
	var sub=ceili(dt*maxf(90,4./pitch))
	var h=dt/sub
	for it in sub:
		for i in count:
			var lap=0.
			if i>=n: lap+=heights[i-n]-heights[i]
			if i<count-n: lap+=heights[i+n]-heights[i]
			if i%n>0: lap+=heights[i-1]-heights[i]
			if i%n<n-1: lap+=heights[i+1]-heights[i]
			rate[i]+=h*(lap*2.6/(mass*pitch*pitch)-9.81-rate[i]*.93)
		for i in count:
			var v=vertices[i]
			var r=sqrt(v.x*v.x+v.z*v.z)
			var floor_y=.018
			if r<1.31: floor_y=.022
			if mode=="cloth" and r<radius+pitch*.72:
				var inner=maxf(0,r-pitch*.72)
				floor_y=radius+sqrt(maxf(0,radius*radius-inner*inner))+.018
			if mode=="sharp": floor_y=maxf(floor_y,1.85*clampf((1.05-r)/(1.05-value*.01),0,1)+.012)
			heights[i]+=h*rate[i]
			if heights[i]<floor_y:
				if rate[i]<-.65:
					ev("soft" if mode=="cloth" else "rubber",-rate[i]*.17,1.+.06*log(resolution),v.x*.3,.065)
					if not counter: mark("burst",label.text,.9);counter=1
				heights[i]=floor_y
				rate[i]*=-.24
			vertices[i].y=heights[i]
			if not is_finite(heights[i]): stats.errors+=1
	var a=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=vertices
	a[Mesh.ARRAY_INDEX]=indices
	var normals=PackedVector3Array()
	normals.resize(count)
	for i in count:
		normals[i]=Vector3(heights[maxi(0,i-n)]-heights[mini(count-1,i+n)],2*pitch,heights[maxi(i-i%n,i-1)]-heights[mini(i-i%n+n-1,i+1)]).normalized()
	a[Mesh.ARRAY_NORMAL]=normals
	shell.mesh=ArrayMesh.new()
	shell.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	stats.peak=maxf(stats.peak,3.2-heights[0])
func beam():
	frame(5.6,1.75,.26,.29)
	plinth(2.16)
	var stretch=mode=="stretch"
	if stretch:
		put(cyl(.55,.25),steel,Vector3.UP*3.6)
	else:
		for x in [-1.84,1.84]:
			put(cyl(.15,1.86),steel,Vector3(x,.93,0))
	for i in 40: nodes.append(put(box(Vector3(.14,1,.48)),ballmat))
	driver=put(ball(.34),brass)
func flex(dt):
	var spring=115.*mass
	for it in 10:
		speed+=dt*.1*(9.81-(spring*phase+6.*speed)/value)
		phase+=speed*dt*.1
		if phase>1.35:
			ev("plate",abs(speed)*.18,.8)
			speed*=-.36;phase=1.35
	var stretch=mode=="stretch"
	var prev=Vector3.ZERO
	for j in 41:
		var u=j/40.
		var t=minf(u,1.-u)
		var q=Vector3.UP*(3.49-u*(1.12+phase)) if stretch else Vector3((u-.5)*3.68,1.93-phase*t*(3-4*t*t),0)
		if j:
			var d=q-prev
			nodes[j-1].transform=Transform3D(Basis(Vector3.BACK,atan2(-d.x,d.y))*Basis.from_scale(Vector3(1,d.length()+.003,1)),(q+prev)*.5)
		prev=q
	driver.position=prev-Vector3.UP*.34 if stretch else Vector3.UP*(2.34-phase)
	stats.peak=maxf(stats.peak,phase)
	if abs(speed)>.25: ev("rubber",minf(.46,abs(speed)*.08),.75+phase*.3,0,.14)
