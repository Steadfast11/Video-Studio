extends "res://lab/stages/stage.gd"
# Luck only. One marble at a time falls through the pegs. Red box: out. The red boxes move.
var N=7; var dx=1.32; var red=[]; var M=[]; var q=[]; var fly=[]; var gap=0.0; var on=false; var y0=5.2; var ct=0.0; var reds=2; var round_=0
func build():
	title="LUCKY DROP"; rule="Red box and you are out"; low=-99.0; waits=true; shelf=Vector3(0,-2.9,1.5); drop=27.0; perch=Vector3(0,-2.2,2.2); var w=N*dx; var bh=1.35; lift=1.9; reds=3 if solo else 1+int(hard*1.6)+int(need>1); var back=T.mat(pal[0].lerp(Color.WHITE,.18),.6)
	T.put(T.rbox(Vector3(w+.6,9.4,.3),.1),back,o+Vector3(0,2.3,-.72)); T.wall(Vector3(14,14,.2),o+Vector3(0,4.5,-.56)); T.wall(Vector3(14,14,.2),o+Vector3(0,4.5,.56)); for s in [-1,1]: slab(Vector3(.3,9.4,1.2),Vector3(s*(w/2+.15),2.3,0),T.metal("steel"))
	for r in 5: for c in N+1:
		var x=(c-N/2.0)*dx+(dx/2 if r%2 else 0.0)
		if absf(x)>w/2-.25: continue
		var p=Vector3(x,y0-r*1.12,0); var b=Basis(Vector3.RIGHT,PI/2); T.put(T.cyl(.11,1.1,-1,24),T.metal("gold" if r%2 else "chrome"),o+p,b); T.body(T.shp("cyl",Vector2(.11,1.1)),Transform3D(b,o+p),0,.05,.38)
	for i in N+1: slab(Vector3(.1,bh,1.1),Vector3((i-N/2.0)*dx,-1.0,0),T.metal("steel"),Basis.IDENTITY,.1,.2)
	for i in N: var m=T.mat(Color.WHITE,.4,0,{emission_enabled=true}); M.append(m); T.put(T.rbox(Vector3(dx*.88,.3,1.0),.05),m,o+Vector3((i-(N-1)/2.0)*dx,-1.6,0)); T.put(T.box(Vector3(dx*.9,bh,.04)),m,o+Vector3((i-(N-1)/2.0)*dx,-1.0,-.5))
	T.body(T.shp("box",Vector3(w,.3,1.2)),Transform3D(Basis(),o+Vector3(0,-1.6,0)),0,.8,.05); paint()
func paint():
	red=[]; while red.size()<reds: var i=T.R.randi()%N; if not red.has(i): red.append(i)
	for i in N: var c=Color(1,.10,.07) if red.has(i) else Color(.12,.75,.35); M[i].albedo_color=c; M[i].emission=c; M[i].emission_energy_multiplier=1.1 if red.has(i) else .35
func place(i,n): return Vector3((i-(n-1)/2.0)*minf(.85,8.6/n),7.35+(.0 if n<=11 else .0),.0)
func begin(): on=true; q=shuffled(L.filter(func(m): return not m.dead)); gap=.2
func stop(): on=false
func tick(dt):
	if not on: return
	gap-=dt; ct+=dt
	if fly.is_empty() and q.is_empty():
		if L.filter(func(m): return m.mode=="hop" or m.mode=="out").size(): return
		round_+=1; reds=mini(N-2,reds+1); for m in L: if m.mode=="safe": T.hop(m,o+place(L.find(m),L.size()),.6,1.0,Callable())
		begin(); gap=.9; paint(); T.twist("MORE RED BOXES"); return
	if gap<0 and q.size() and fly.size()<(3 if solo else 2):
		var m=q.pop_front(); gap=.55 if solo else 1.1; m.ct=0.0; fly.append(m); if ct>2.4: ct=0; paint(); T.ev("pop",.3,1.2)
		T.focus=m; T.hop(m,o+Vector3(T.R.randf_range(-3.4,3.4),6.4,0),.35,.5,func(): T.release(m,m.p,Vector3(T.R.randf_range(-1,1),-1.5,0)); P.body_set_axis_lock(m.b,PhysicsServer3D.BODY_AXIS_LINEAR_Z,true))
	for m in fly.duplicate():
		if m.mode!="play": continue
		var p=m.p-o; m.ct+=dt
		if p.y<-.9 and (m.v.length()<2.2 or p.y<-1.0):
			var i=clampi(int(p.x/dx+N/2.0),0,N-1); P.body_set_axis_lock(m.b,PhysicsServer3D.BODY_AXIS_LINEAR_Z,false); fly.erase(m)
			if red.has(i): T.ev("boom",.35,1.5); T.out(m); T.eject(m)
			else: T.ev("ding",.35,1.0+i*.04); T.save(m)
			if not on: return
		elif m.ct>3.5: P.body_apply_central_impulse(m.b,Vector3(T.R.randf_range(-1,1),.5,0)*3); m.ct=2.6
func view(): return [Vector3(0,4.2,13.4),Vector3(0,2.7,0)]
