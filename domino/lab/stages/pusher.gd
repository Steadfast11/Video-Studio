extends "res://lab/stages/stage.gd"
# A coin machine. The wall moves, coins rain, and everything slides to the edge.
var b:RID; var n:Node3D; var on=false; var sw; var acc=0.0; var W0=8.6; var D=4.6; var cap=420; var ph=0.0; var sp=1.0
func build():
	title="THE COIN PUSHER"; rule="Do not go over the edge"; low=-1.2; slab(Vector3(W0,.5,D),Vector3(0,-.25,.3),T.mat(Color(.62,.65,.70).lerp(pal[2],.15),.35,.2),Basis.IDENTITY,.28,.1); var g=T.glass(Color(.8,.9,1),.12); for s in [-1,1]: T.wall(Vector3(.12,3.2,D+1.4),o+Vector3(s*(W0/2+.06),1.1,-.4),Basis.IDENTITY,g,.1,.2)
	b=kin(); P.body_add_shape(b,T.shp("box",Vector3(W0-.1,1.5,2.4))); P.body_set_param(b,PhysicsServer3D.BODY_PARAM_FRICTION,.1); n=node(); T.put(T.rbox(Vector3(W0-.1,1.5,2.4),.06),T.mat(pal[2],.3,0,{clearcoat_enabled=true}),Vector3.ZERO,Basis.IDENTITY,n)
	T.put(T.rbox(Vector3(W0+.6,6.4,.3),.1),T.mat(pal[0].lerp(Color.WHITE,.15),.5),o+Vector3(0,2.6,-3.9)); T.wall(Vector3(W0+.6,7,.3),o+Vector3(0,5.2,-2.6))
	var e=T.mat(Color(1,.1,.06),.4,0,{emission_enabled=true,emission=Color(1,.08,.04),emission_energy_multiplier=1.2}); T.put(T.box(Vector3(W0,.08,.12)),e,o+Vector3(0,-.02,D/2+.3))
	sw=T.swarm(T.cyl(.24,.07,-1,28),T.shp("cyl",Vector2(.24,.07)),cap,T.metal("gold"),{snd="coin",thr=1.5,full=10.0,fr=.22,bo=.1,mass=.25,floorY=o.y-7.5})
	for i in 110: sw.add(Transform3D(Basis(Vector3.UP,T.R.randf()*6),o+Vector3(T.R.randf_range(-W0/2+.4,W0/2-.4),.05+.08*(i/40),T.R.randf_range(-.6,D/2-.1))),Vector3.ZERO,Vector3.ZERO,Color.WHITE)
func z_(): return -2.45+(.5+.5*sin(ph-PI/2))*1.7
func place(i,nn): var c=clampi(ceili(nn/2.0),1,9); var r=i/c; return Vector3((i%c-(c-1)/2.0)*minf(1.0,7.6/c),T.MR+.12+(r/3)*.78,.35+(r%3)*.8)
func begin(): on=true
func stop(): on=false
func phys(dt): ph+=dt*(sp if on else 0.0); move(b,n,Transform3D(Basis(),o+Vector3(0,.76,z_())))
func tick(dt):
	if not on: return
	sp=1.15+t*.02+hard*.3 if solo else .85+t*.016+hard*.25; acc+=dt*(5.0+t*.25)
	while acc>1 and sw.n<cap: acc-=1; sw.add(Transform3D(Basis.from_euler(Vector3(T.R.randf()*6,0,T.R.randf()*6)),o+Vector3(T.R.randf_range(-W0/2+.5,W0/2-.5),5.5,T.R.randf_range(-.2,.9))),Vector3(0,-4,0),Vector3(T.R.randfn(),0,T.R.randfn())*4,Color.WHITE)
	var edge=minf(2.6,.5+t*.05) if solo else minf(2.4,.15+t*.035)
	for m in live(): P.body_apply_central_impulse(m.b,Vector3(T.R.randf_range(-1,1),0,edge*.55)*dt)
	if t>28: for m in live(): P.body_apply_central_impulse(m.b,Vector3(0,0,(t-28)*.12)*dt)
func view(): return [Vector3(-2.2,6.2,10.4),Vector3(0,.2,.4)]
