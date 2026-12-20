extends "res://lab/stages/stage.gd"
# Everyone stands on a brick wall. Every shot is heavier than the one before.
var sw; var on=false; var S=[]; var gap=1.0; var k=0; var nx=12; var ny=6; var bs=Vector3(.78,.5,.55); var c
func build():
	title="STAND ON THE WALL"; rule="Do not fall with the bricks"; low=-1.2; slab(Vector3(nx*bs.x+.5,.5,bs.z*2+.5),Vector3(0,-.25,0)); c=[Color(.62,.25,.15),Color(.8,.72,.6),Color(.35,.5,.68)][T.R.randi()%3]
	sw=T.swarm(T.rbox(bs*.985,.03),T.shp("box",bs*.985),nx*ny*2+4,T.tinted(.85),{snd="stone",thr=1.7,full=15.0,fr=.7,bo=.05,mass=5.0,floorY=o.y-8.0})
	for z in 2: for y in ny: for x in nx: sw.add(Transform3D(Basis(),o+Vector3((x-(nx-1)/2.0)*bs.x+(.19 if y%2 else -.19),(y+.5)*bs.y,(z-.5)*bs.z)),Vector3.ZERO,Vector3.ZERO,c.darkened(T.R.randf()*.35))
	for r in sw.rid: P.body_set_state(r,PhysicsServer3D.BODY_STATE_SLEEPING,true)
func place(i,n): return Vector3((i-(n-1)/2.0)*minf(.78,8.4/n),ny*bs.y+T.MR+.02,(.16 if i%2 else -.16))
func begin(): on=true; gap=.6
func stop(): on=false
func tick(dt):
	for s in S: s.n.transform=P.body_get_state(s.b,PhysicsServer3D.BODY_STATE_TRANSFORM)
	if not on: return
	gap-=dt; for m in live(): pull(m,Vector3(m.p.x,0,o.z),3.0,dt)
	if gap>0: return
	k+=1; gap=maxf(1.7,3.0-k*.08); var kg=(10.0 if solo else 3.0)*pow(1.45,k); var r=clampf((.24 if solo else .16)+k*(.055 if solo else .045),.16,.95); var b=T.body(T.shp("ball",r),Transform3D(Basis(),o+Vector3(T.R.randf_range(-7,7),3.5,15)),2,.4,.1,kg); P.body_set_enable_continuous_collision_detection(b,true); P.body_set_param(b,PhysicsServer3D.BODY_PARAM_GRAVITY_SCALE,.4)
	var l=live(); var tx=(l[T.R.randi()%l.size()].p.x-o.x if l.size() else 0.0); var to=o+Vector3(tx,T.R.randf_range(.8,ny*bs.y-.3),0); var from=P.body_get_state(b,PhysicsServer3D.BODY_STATE_TRANSFORM).origin
	P.body_set_state(b,PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY,(to-from).normalized()*25.0+Vector3(0,.9,0)); S.append({b=b,n=T.put(T.ball(r,40),T.metal(["black","chrome","gold"][k%3]),from)}); T.ev("boom",.45+minf(.4,k*.04),1.25-k*.04); T.shake+=.05; T.note("%d KG"%int(kg))
func view(): return [Vector3(3.8,3.6,12.2),Vector3(0,1.5,0)]
