extends "res://lab/base.gd"
# Every object falls on the same tower of glass floors. Energy decides how many it breaks.
var ids=[]; var i=-1; var o; var b:RID; var node; var F=[]; var gap=2.6; var sh=[]; var shm=[]; var N=46; var cnt:Label; var broken=0; var state="next"; var wait=.4; var y0=4.0; var mass=1.0; var res=[]; var lst=[]; var camY=4.0; var slabs; var gl; var pv=Vector3.ZERO; var crack; var stuck=0.0; var bg="sky"
const KG={duck=.15,book=2.2,alarm=.9,phone=.24,queen=.6,horse=4.0,gnome=9.0,tv=14.0,jerrycan=18.0,tyre=11.0,wine=1.4,nutcracker=1.5,extinguisher=13.0,microscope=6.0,bust=45.0,hydrant=75.0,winebarrel=225.0,barrel=190.0,guitar=3.5,arcade=120.0,vending=320.0,clock=60.0,cabinet=95.0,gas=24.0,lantern=1.6,moai=900.0,bus=1500.0}
func build():
	ids=cfg.ids; var look=cfg.get("look","sky"); if look=="dark": studio(Color(.01,.015,.03),Color(.04,.06,.1),Color(.5,.75,1),Color(1,.6,.35),6,.7,1.6)
	elif look=="mint": studio(Color(.66,.86,.8),Color(.6,.8,.75),Color(1,1,1),Color(1,.95,.85),3.5,.85,2.0)
	else: sky(look); env.fog_enabled=false
	gl=glass(Color(.62,.85,.95),.2); gl.emission_enabled=true; gl.emission=Color(.35,.6,.7); gl.emission_energy_multiplier=.10
	var st_=metal("steel"); for x in [-1,1]: for z in [-1,1]: put(box(Vector3(.16,400,.16)),st_,Vector3(x*2.4,-170,z*2.4))
	slabs=field(box(Vector3(4.7,.09,4.7)),N,gl); for k in N: F.append({y=-k*gap,ok=true})
	# one fracture pattern, cut from a square plate
	var rings=[0.0,.35,.85,1.5,2.35]; var A=[]; for a in 9: A.append((a+R.randf_range(-.25,.25))*TAU/9)
	for r in 4: for a in 9:
		var a2=A[(a+1)%9]; var a1=A[a]; var q=[]; for e in [[rings[r],a1],[rings[r+1],a1],[rings[r+1],a2],[rings[r],a2]]: 
			var p=Vector2(cos(e[1]),sin(e[1]))*e[0]; if r==3 and e[0]>2: p=p/maxf(absf(p.x),absf(p.y))*2.35
			q.append(p)
		var ct=(q[0]+q[1]+q[2]+q[3])/4; var h=PackedVector3Array(); for e in q: h.append(Vector3(e.x-ct.x,.04,e.y-ct.y)); h.append(Vector3(e.x-ct.x,-.04,e.y-ct.y))
		var m=SurfaceTool.new(); m.begin(Mesh.PRIMITIVE_TRIANGLES); for f in [[0,2,4,0,4,6],[1,5,3,1,7,5],[0,1,3,0,3,2],[2,3,5,2,5,4],[4,5,7,4,7,6],[6,7,1,6,1,0]]: for e in f: m.add_vertex(h[e])
		m.generate_normals(); sh.append(swarm(m.commit(),shp("hull",h),N*2,gl,{snd="glass",thr=3.0,full=40.0,bo=.2,fr=.3,mass=.3,floorY=-260.0})); shm.append(ct)
	font.font_weight=800; cnt=text("0",190,.06); hook(cfg.get("hook","How many glass floors can each one break?"),.155,Color.WHITE,54,3.0); cam.fov=44 if tall else 40
	var x0=-0.0; for k in ids.size(): lst.append(text("",42,(.215 if tall else .25)+k*(.028 if tall else .05),Color(1,1,1,.95),0 if tall else 60,HORIZONTAL_ALIGNMENT_LEFT,900))
func reset():
	for k in N: F[k].ok=true; slabs.set_instance_transform(k,Transform3D(Basis(),Vector3(0,F[k].y,0)))
	for s in sh: s.reset()
	if b.is_valid(): P.free_rid(b); node.queue_free()
	for f in F: f.b=body(shp("box",Vector3(4.7,.09,4.7)),Transform3D(Basis(),Vector3(0,f.y,0)),0,.6,.15) if not f.has("b") or not f.b.is_valid() else f.b
	i+=1; var id=ids[i]; var c=info(id); var hh=clampf(pow(c.h,.45)*1.15,.55,2.7); o=model(id,hh,30000); mass=KG.get(id,20.0); node=put(o.mesh,null); b=body(shp("hull",o.hull),Transform3D(Basis.from_euler(Vector3(R.randf_range(-.25,.25),R.randf()*TAU,R.randf_range(-.25,.25))),Vector3(R.randf_range(-.2,.2),y0+1.6,0)),2,.6,.12,mass); P.body_set_param(b,PhysicsServer3D.BODY_PARAM_LINEAR_DAMP_MODE,1); P.body_set_param(b,PhysicsServer3D.BODY_PARAM_LINEAR_DAMP,0)
	broken=0; cnt.text="0"; state="fall"; camY=y0; lst[i].text=c.label; stuck=0; pv=Vector3.ZERO
func cost(k): return 38.0*pow(1.15,k)   # joules: every floor is a bit thicker than the one above
func phys(dt):
	if state!="fall": return
	var x:Transform3D=P.body_get_state(b,PhysicsServer3D.BODY_STATE_TRANSFORM); var v:Vector3=P.body_get_state(b,PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY); var lo=1e9; for p in o.hull: lo=minf(lo,(x*p).y)
	for k in range(broken,N):
		var f=F[k]; if f.y>lo+.05 or not f.ok: continue
		if lo+v.y*dt*1.6>f.y+.05 or v.y>-.6: break
		var E=.5*mass*v.length_squared(); if E<cost(k): break
		f.ok=false; P.free_rid(f.b); f.b=RID(); slabs.set_instance_transform(k,Transform3D(Basis().scaled(Vector3.ONE*.001),Vector3(0,900,0))); broken=k+1; var nv=sqrt(maxf(0,v.length_squared()-2*cost(k)/mass)); nv=lerpf(nv,v.length(),.0)
		P.body_set_state(b,PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY,v.normalized()*nv); var sp=minf(v.length(),18.0)
		for q in sh.size(): var ct=shm[q]; var d=1/(1+ct.length()*1.6); sh[q].add(Transform3D(Basis(),Vector3(ct.x,f.y,ct.y)),Vector3(ct.x*R.randf_range(.3,1.4),-sp*.75*d+R.randf_range(-.5,1.5),ct.y*R.randf_range(.3,1.4)),Vector3(ct.y,R.randf_range(-1,1),-ct.x)*sp*.28*R.randf_range(.3,1))
		ev("shatter",clampf(.35+sp*.035,.3,.95),R.randf_range(.9,1.15)*clampf(1.2-k*.012,.75,1.2),0,.02); shake+=clampf(mass/900.0,.004,.10); v=v.normalized()*nv; break
func tick(dt):
	hooks(); relax(cnt)
	if state=="next":
		wait-=dt; if wait<0:
			if i+1>=ids.size(): finish(2.2); state="end"; facts={result=res,objects=ids.map(func(q): return info(q).label)}; return
			reset()
		else: return
	if not b.is_valid(): return
	var x=P.body_get_state(b,PhysicsServer3D.BODY_STATE_TRANSFORM); var v=P.body_get_state(b,PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY); node.transform=x
	if cnt.text!=str(broken): cnt.text=str(broken); pop(cnt,1.25); lst[i].text="%s   %d"%[o.label,broken]
	if state=="fall":
		if (v-pv).length()>2.0 and v.length()<3: ev(o.snd,clampf(.3+mass/500.0,.3,1.0),clampf(1.3-mass/400.0,.5,1.3))
		stuck=stuck+dt if v.length()<.7 and x.origin.y<y0+1.2 else 0.0; if stuck>.65 or x.origin.y<-N*gap-5: state="next"; wait=.75; res.append([o.label,broken]); prog=(i+1.0)/ids.size()
	pv=v; camY=lerpf(camY,x.origin.y-v.y*-.10,1-exp(-dt*9)); var dist=13.5 if tall else 12.5; camT=Vector3(0,camY-1.2,0); camP=Vector3(sin(.55+i*.5)*dist,camY+3.2,cos(.55+i*.5)*dist)
