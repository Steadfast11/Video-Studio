extends "res://lab/stages/stage.gd"
# A race down a wall. New sections every time. The last ones to finish are out.
var W0=5.6; var fin=0.0; var top=8.0; var spin=[]; var on=false; var gate:RID; var gn; var lead=0.0; var stuck={}
func build():
	title="THE RACE"; rule="The slowest are out"; low=-999.0; var y=top; var a=T.mat(pal[2],.3,0,{clearcoat_enabled=true}); var b=T.mat(pal[1].lerp(pal[2],.25),.3,0,{clearcoat_enabled=true}); var all=["pegs","zig","wheels","funnel","bump"]; var n=3; var prev=""
	for k in n:
		var s=prev; while s==prev: s=all[T.R.randi()%all.size()]
		prev=s; match s:
			"pegs":
				for r in 6: for c in 6:
					var x=(c-2.5)*1.02+(.5 if r%2 else 0.0)-.25
					if absf(x)<W0/2-.3: peg(x,y-1-r*.86,.13,a if r%2 else b)
				y-=6.2
			"zig": for r in 3: var g=1 if r%2 else -1; bar(Vector3(W0*.76,.18,1.1),g*W0*.12,y-1-r*2.15,g*.2,a if r%2 else b)
			"wheels": for r in 2: wheel(-1.4,y-1.7-r*3.0,1.15,1.9,a); wheel(1.4,y-1.7-r*3.0,1.15,-2.2,b)
			"funnel":
				for g in [-1,1]: bar(Vector3(2.8,.18,1.1),g*1.75,y-1.6,g*.6,b); bar(Vector3(1.5,.18,1.1),g*2.1,y-4.7,g*.5,a)
				peg(0,y-3.5,.5,a,.9)
			"bump": for q in [[-1.6,1.3,.55],[1.5,1.8,.6],[0,3.1,.72],[-1.8,4.4,.48],[1.8,4.4,.5]]: peg(q[0],y-q[1],q[2],a if q[2]>.54 else b,1.0)
		if s=="zig" or s=="wheels" or s=="bump" or s=="funnel": y-=6.4
	fin=y-.8; var h=top-fin+6; T.put(T.box(Vector3(W0,h,.2)),T.mat(pal[0].lerp(Color.WHITE,.3),.6),o+Vector3(0,(top+fin)/2+1,-.72)); T.wall(Vector3(8,h+4,.2),o+Vector3(0,(top+fin)/2+2,-.6)); T.wall(Vector3(8,h+4,.2),o+Vector3(0,(top+fin)/2+2,.6))
	for g in [-1,1]: T.wall(Vector3(.3,h+4,1.3),o+Vector3(g*(W0/2+.15),(top+fin)/2+2,0)); T.put(T.rbox(Vector3(.3,h,1.3),.1),T.metal("steel"),o+Vector3(g*(W0/2+.15),(top+fin)/2+1,0))
	for i in 14: for k in 2: T.put(T.box(Vector3(W0/14,.3,.03)),T.mat(Color.WHITE if (i+k)%2 else Color(.04,.04,.04),.6),o+Vector3(-W0/2+(i+.5)*W0/14,fin-k*.3,-.6))
	gate=T.wall(Vector3(W0,.2,1.2),o+Vector3(0,top+.4,0)); gn=T.put(T.rbox(Vector3(W0,.14,1.1),.05),a,o+Vector3(0,top+.4,0)); shelf=Vector3(0,fin-2.0,.4); perch=Vector3(0,fin-1.2,1.2); pool=fin-6.5; drop=19.5-pool
func peg(x,y,r,m,bo=.6): var b=Basis(Vector3.RIGHT,PI/2); T.put(T.cyl(r,1.1,-1,40),m,o+Vector3(x,y,0),b); T.body(T.shp("cyl",Vector2(r,1.2)),Transform3D(b,o+Vector3(x,y,0)),0,.1,bo)
func bar(s,x,y,a,m): slab(s,Vector3(x,y,0),m,Basis(Vector3.BACK,a),.15,.25)
func wheel(x,y,l,s,m):
	var b=kin(); var n=node(Vector3(x,y,0)); for a in 2: var q=Basis(Vector3.BACK,a*PI/2); P.body_add_shape(b,T.shp("box",Vector3(l*2,.18,1.0)),Transform3D(q)); T.put(T.rbox(Vector3(l*2,.18,1.0),.06),m,Vector3.ZERO,q,n)
	T.put(T.cyl(.22,1.15),T.metal("gold"),Vector3.ZERO,Basis(Vector3.RIGHT,PI/2),n); spin.append({b=b,n=n,p=Vector3(x,y,0),s=s,a=T.R.randf()*3})
func place(i,n): var c=7 if n>7 else n; return Vector3((i%c-(c-1)/2.0)*.76,top+.5+T.MR+.04+(i/c)*.78,0)
func begin():
	for m in L: m.lowest=99.0; m.since=0.0
	on=true; P.free_rid(gate); gn.visible=false; T.ev("horn",.5); for m in L: P.body_set_axis_lock(m.b,PhysicsServer3D.BODY_AXIS_LINEAR_Z,true)
func stop(): on=false; for m in L: P.body_set_axis_lock(m.b,PhysicsServer3D.BODY_AXIS_LINEAR_Z,false)
func phys(dt): for q in spin: q.a+=q.s*dt; move(q.b,q.n,Transform3D(Basis(Vector3.BACK,q.a),o+q.p))
func tick(dt):
	if not on: return
	var l=live(); lead=0.0 if l.is_empty() else l.map(func(m): return m.p.y-o.y).min(); var n=l.size()
	for m in l:
		stuck[m.i]=stuck.get(m.i,0.0)+dt if m.v.length()<.4 else 0.0
		m.lowest=minf(m.get("lowest",99.0),m.p.y-o.y); if m.p.y-o.y<=m.lowest+.02: m.since=0.0
		m.since=m.get("since",0.0)+dt; if stuck[m.i]>.7 or m.since>6.0: stuck[m.i]=0.0; m.since=2.0; P.body_set_state(m.b,PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY,Vector3(T.R.randf_range(-3.4,3.4),T.R.randf_range(2.5,4.5),0))
		if m.p.y-o.y<fin:
			T.ev("ding",.35); T.save(m); n-=1
			if n<=need: break
	if n<=need: for m in live(): T.out(m); T.eject(m)
func view(): var y=clampf(lead+(2.0 if T.tall else -.6),fin+(2.2 if T.tall else 1.0),top); return [Vector3(sin(t*.25)*2.2,y+1.2,13.2),Vector3(0,y,0)]
