extends "res://lab/stages/stage.gd"
# A steel bowl with a hole. Everyone circles, speed runs out, the hole takes the slow ones.
var h=2.3; var R0=5.2; var hole=.62; var on=false; var kick=6.0
func build():
	title="THE WHIRLPOOL"; rule="Stay out of the hole"; low=-1.2; perch=Vector3(0,3.4,0); var s=SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES); var N=96; var K=26
	for i in N: for k in K:
		var q=[]
		for d in [[0,0],[1,0],[1,1],[0,1]]: var r=lerpf(hole,R0,float(k+d[1])/K); var a=(i+d[0])*TAU/N; var sl=2*h*r/(R0*R0); q.append([Vector3(cos(a)*r,y_(r),sin(a)*r),Vector3(-cos(a)*sl,1,-sin(a)*sl).normalized()])
		for d in [0,2,1,0,3,2]: s.set_normal(q[d][1]); s.add_vertex(q[d][0])
	var me=s.commit(); var m=T.mat(Color(.72,.74,.78).lerp(pal[2],.35),.22,.55,{cull_mode=BaseMaterial3D.CULL_DISABLED}); T.put(me,m,o); T.body(T.tri(me),Transform3D(Basis(),o),0,.25,.1)
	var rim=TorusMesh.new(); rim.inner_radius=R0-.08; rim.outer_radius=R0+.14; rim.rings=96; T.put(rim,T.glow(pal[2],1.5),o+Vector3(0,y_(R0),0)); var r2=TorusMesh.new(); r2.inner_radius=hole-.05; r2.outer_radius=hole+.06; T.put(r2,T.glow(Color(1,.1,.06),2.5),o+Vector3(0,y_(hole),0))
	T.wall(Vector3(.1,.1,.1),o+Vector3(0,-30,0))
func y_(r): return h*(r*r)/(R0*R0)
func place(i,n): var p=rings(i,n,4.3); return Vector3(p.x,y_(Vector2(p.x,p.z).length())+T.MR+.05,p.z)
func begin():
	on=true
	for m in L: var p=m.p-o; P.body_set_state(m.b,PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY,Vector3(-p.z,0,p.x).normalized()*T.R.randf_range(5.0,6.4))
func stop(): on=false
func tick(dt):
	if not on:
		for m in live(): pull(m,o+Vector3(cos(m.i*2.4),0,sin(m.i*2.4))*4.0,9.0,dt)
		return
	var dmp=.03+t*.0045+hard*.03 if solo else .008+t*.0026+hard*.012; kick-=dt
	for m in live(): P.body_apply_central_impulse(m.b,-Vector3(m.v.x,0,m.v.z)*dmp*dt)
	if kick<0:   # the bowl gives one of them a push
		kick=T.R.randf_range(3.5,5.5); var l=live(); if l.size(): var m=l[T.R.randi()%l.size()]; P.body_apply_central_impulse(m.b,Vector3(T.R.randf_range(-1,1),.4,T.R.randf_range(-1,1))*2.6); T.ev("plate",.3,1.2,(m.p.x-o.x)*.1)
func view(): return [Vector3(0,9.6,10.2),Vector3(0,.2,.2)]
