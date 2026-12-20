extends "res://lab/stages/stage.gd"
# The final. Marbles charge at each other on a ring that gets smaller.
var on=false; var seg=[]; var cut=0; var R0=3.6; var rr=[3.6,2.9,2.2]
func build():
	title="THE FINAL"; rule="Push the other one off"; low=-1.6; R0=rr[0]
	for k in 3:
		var r=rr[k]; var m=T.mat(Color(.9,.88,.82) if k%2 else pal[2],.35,0,{clearcoat_enabled=true}); var ri=rr[k+1] if k<2 else 0.0
		if k<2:
			var N=14; var parts=[]; for i in N: parts.append(wedge(ri,r,i*TAU/N,TAU/N,m))
			seg.append({p=parts,m=m})
		else: T.put(T.cyl(r,.5,-1,96),m,o+Vector3(0,-.25,0)); T.body(T.shp("cyl",Vector2(r,.5)),Transform3D(Basis(),o+Vector3(0,-.25,0)),0,.5,.2); trim(r)
func wedge(r0,r1,a0,da,m):
	var s=SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES); var pts=PackedVector3Array(); var n=4
	for i in n:
		var q=[]; for d in [i,i+1]: var t_=a0+da*d/n; for r in [r0,r1]: for yy in [0.0,-.5]: q.append(Vector3(cos(t_)*r,yy,sin(t_)*r))
		for f in [[0,2,6,0,6,4],[2,3,7,2,7,6],[0,4,5,0,5,1],[1,7,3,1,5,7]]: for e in f: s.add_vertex(q[e])
		for e in q: pts.append(e)
	s.generate_normals(); m.cull_mode=BaseMaterial3D.CULL_DISABLED; return {b=T.body(T.shp("hull",pts),Transform3D(Basis(),o),0,.5,.2),n=T.put(s.commit(),m,o)}
func place(i,n):
	if n>14: return rings(i,n,3.1)
	var a=i*TAU/n; var r=1.5 if n<6 else 2.4; return Vector3(cos(a)*r,T.MR+.02,sin(a)*r)
func begin(): on=true
func stop(): on=false
func tick(dt):
	for k in mini(cut,seg.size()): for w in seg[k].p: if w.n.visible: w.n.transform=P.body_get_state(w.b,PhysicsServer3D.BODY_STATE_TRANSFORM); if w.n.position.y<o.y-12: w.n.visible=false
	if not on: return
	var at_=[11.0,23.0]
	if cut<2 and t>at_[cut]-1.6: var s=seg[cut].m; s.emission_enabled=true; s.emission=Color(1,.12,.05)*(1.0 if fmod(t,.36)<.18 else .0)
	if cut<2 and t>at_[cut]:
		for w in seg[cut].p: P.body_set_mode(w.b,2); P.body_set_state(w.b,PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY,Vector3(0,-1.5,0))
		cut+=1; R0=rr[cut]; T.ev("boom",.6); T.shake+=.08
	var l=live()
	for m in l:
		var p=m.p-o; var r=Vector2(p.x,p.z).length(); m.cd=m.get("cd",T.R.randf_range(.2,.9))-dt; pull(m,o,(3.0+6.0*clampf((r-R0*.55)/(R0*.45),0,1)),dt)
		if m.cd<0 and l.size()>1 and p.y<T.MR+.3:
			m.cd=T.R.randf_range(.8,1.5); var b=1e9; var e=null; for q in l: if q!=m and q.p.distance_to(m.p)<b: b=q.p.distance_to(m.p); e=q
			var d=(e.p-m.p); d.y=0; P.body_apply_central_impulse(m.b,d.normalized()*T.R.randf_range(3.2,5.4)*(1+t*.02)); T.ev("whoosh",.14,1.3,p.x*.1,.1)
func view(): return [Vector3(0,4.4,9.2),Vector3(0,0,0)]
