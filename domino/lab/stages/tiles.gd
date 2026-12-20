extends "res://lab/stages/stage.gd"
# A floor of hexagons. A tile turns red, shakes and falls. Marbles run to the tiles that are left.
var H=[]; var next=1.5; var on=false; var s=.74
func build():
	title="FALLING FLOOR"; rule="Red tiles drop"; var n=4; var mesh=T.cyl(s*.97,.36,-1,6); var h=PackedVector3Array()
	for i in 6: for y in [-.18,.18]: h.append(Vector3(sin(i*TAU/6)*s*.97,y,cos(i*TAU/6)*s*.97))
	var sh=T.shp("hull",h)
	for q in range(-n,n+1): for r in range(-n,n+1):
		if absi(q+r)>n: continue
		var p=Vector3(s*sqrt(3)*(q+r/2.0),-.18,s*1.5*r); var c=pal[2].lerp(Color.WHITE,.55 if (q-r+30)%3 else .15); var m=T.mat(c,.35,0,{clearcoat_enabled=true,clearcoat=.5})
		H.append({b=T.body(sh,Transform3D(Basis(),o+p),0,.6,.2),n=T.put(mesh,m,o+p),m=m,p=o+p,st=0,t=0.0})
func begin(): on=true; next=.8
func stop(): on=false
func place(i,n): return rings(i,n,(3.8 if n>26 else 3.4) if n>7 else 2.4)+Vector3(0,.03,0)
func tick(dt):
	next-=dt; var ok=H.filter(func(h): return h.st==0)
	if on and next<0 and ok.size()>3:
		next=maxf(.16,(1.0-t*.028-hard*.25) if solo else (1.15-t*.022-hard*.2)); var c=ok[T.R.randi()%ok.size()]
		for z in 2: var d=ok[T.R.randi()%ok.size()]; if (d.p-o).length()>(c.p-o).length(): c=d   # edges go first
		if T.R.randf()<(.3 if solo or t>16 else .12) and live().size(): var v=live()[T.R.randi()%live().size()]; var near=ok.filter(func(h): return h.p.distance_to(v.p)<1.1); if near.size(): c=near[0]
		c.st=1; c.t=maxf(.55,(1.15 if solo else 1.7)-t*.012); c.m.albedo_color=Color(1,.12,.08); c.m.emission_enabled=true; c.m.emission=Color(1,.1,.05); T.ev("tick",.3,.8,(c.p.x-o.x)*.12)
	for h in H:
		if h.st==1:
			h.t-=dt; h.n.position=h.p+Vector3(T.R.randf_range(-.03,.03),0,T.R.randf_range(-.03,.03))
			if h.t<0: h.st=2; P.body_set_mode(h.b,2); P.body_set_state(h.b,PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY,Vector3(0,-2,0)); T.ev("stone",.35,T.R.randf_range(.7,1.0),(h.p.x-o.x)*.12)
		elif h.st==2:
			h.n.transform=P.body_get_state(h.b,PhysicsServer3D.BODY_STATE_TRANSFORM)
			if h.n.position.y<o.y-9: h.st=3; h.n.visible=false; P.free_rid(h.b)
	for m in live():   # the brain: look for a good tile, but not every moment
		m.think=m.get("think",0.0)-dt
		if m.think<0 or m.get("goal",{}).get("st",1)!=0:
			if m.think<0: m.think=T.R.randf_range(.25,.75)
			var b=1e9; for h in H:
				if h.st==0:
					var d=h.p.distance_to(m.p)+T.R.randf()*1.6+(h.p-o).length()*.15
					if d<b: b=d; m.goal=h
		if m.get("goal",{}).has("p"): pull(m,m.goal.p,9.0,dt)
