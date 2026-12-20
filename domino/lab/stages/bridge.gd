extends "res://lab/stages/stage.gd"
# Glass bridge. In every row one pane holds and the others break. The next marble remembers the way.
var rows=7; var lanes=2; var G=[]; var bad=[]; var known=[]; var order=[]; var who=null; var r=-1; var wait=0.0; var on=false; var sh=[]; var gl; var dx=1.3; var fast=1.0
func build():
	title="THE GLASS BRIDGE"; rule="One pane holds. The other breaks."; low=-1.4; waits=true; shelf=Vector3(0,2.0,-4.6); lanes=2 if T.R.randf()<.6 else 3; rows=maxi(9,need+3) if not solo else maxi(7,need+1); dx=9.4/(rows+1); var q=minf(dx*.86,1.15)
	gl=T.glass(Color(.7,.9,1),.3); gl.emission_enabled=true; gl.emission=pal[2]; gl.emission_energy_multiplier=.18
	slab(Vector3(2.6,.5,deep()),Vector3(-6.2,-.25,0)); slab(Vector3(2.6,.5,4.6),Vector3(6.2,-.25,0)); for z in [-1,1]: T.put(T.cyl(.05,9.9,-1,16),T.metal("steel"),o+Vector3(0,-.12,z*(lanes*.62+.12)),Basis(Vector3.BACK,PI/2))
	for i in rows:
		var row=[]; for l in lanes: var p=Vector3(-4.7+dx*(i+1),-.06,(l-(lanes-1)/2.0)*1.24); row.append({p=o+p,ok=true,n=T.put(T.rbox(Vector3(q,.09,1.08),.03),gl,o+p)})
		G.append(row); bad.append(0); known.append(-1)
	var left=need; while left>0: var i=T.R.randi()%rows; if bad[i]<lanes-1: bad[i]+=1; left-=1
	var hv=PackedVector3Array(); for a in 3: for y in [-.04,.04]: hv.append(Vector3(cos(a*TAU/3)*.17,y,sin(a*TAU/3)*.17))
	var sm=SurfaceTool.new(); sm.begin(Mesh.PRIMITIVE_TRIANGLES); for f in [[1,3,5],[0,4,2],[0,2,3],[0,3,1],[2,4,5],[2,5,3],[4,0,1],[4,1,5]]: for e in f: sm.add_vertex(hv[e])
	sm.generate_normals(); sh=T.swarm(sm.commit(),T.shp("hull",hv),26*(need+1),gl,{snd="glass",thr=3.0,full=30.0,mass=.1,floorY=o.y-8.0})
func place(i,n): return Vector3(-6.2+(i%3-1)*.8,T.MR+.02,((i/3)-(ceili(n/3.0)-1)/2.0)*.8)
func begin():
	on=true; order=L.duplicate(); for i in order.size(): var j=T.R.randi_range(i,order.size()-1); var x=order[i]; order[i]=order[j]; order[j]=x
	wait=.5
func stop(): on=false
func tick(dt):
	if not on: return
	wait-=dt
	if wait>0: return
	if who==null:
		if order.is_empty(): return
		who=order.pop_front(); r=-1; T.focus=who
	r+=1
	if r>=rows: T.save(who); who=null; wait=.35; return
	var l=known[r]; var sure=l>=0
	if not sure: var c=range(lanes).filter(func(i): return G[r][i].ok); l=c[T.R.randi()%c.size()]
	var g=G[r][l]; var breaks=not sure and bad[r]>0; var d=.26 if sure else .46; var m=who
	T.hop(m,g.p+Vector3(0,T.MR+.05,0),d,.9 if sure else 1.3,func(): land(m,g,l,breaks,r)); wait=d+(.06 if sure else (1.0 if not breaks else .85))*(1.0 if not solo else .75)
	if breaks: who=null
func land(m,g,l,breaks,row):
	if not breaks:
		if known[row]<0: T.ev("ding",.3,1.0+row*.05); g.n.material_override=T.mat(Color(.25,.95,.45),.15,0,{emission_enabled=true,emission=Color(.1,.7,.25),emission_energy_multiplier=.5})
		known[row]=l; T.ev("glass",.25,1.2,(g.p.x-o.x)*.1); return
	bad[row]-=1; g.ok=false; g.n.visible=false; T.ev("shatter",.85,1.0,(g.p.x-o.x)*.1); T.shake+=.05; T.slowmo=.5
	for i in 24: sh.add(Transform3D(Basis.from_euler(Vector3(T.R.randf(),T.R.randf(),T.R.randf())*6),g.p+Vector3(T.R.randf_range(-.5,.5),0,T.R.randf_range(-.45,.45))),Vector3(T.R.randf_range(-1.4,1.4),T.R.randf_range(-2,1.5),T.R.randf_range(-1.4,1.4)),Vector3(T.R.randfn(),T.R.randfn(),T.R.randfn())*6)
	T.release(m,g.p+Vector3(0,T.MR-.1,0),Vector3(0,-1.5,0))
func view(): var k=.35 if not T.tall else .85; var x=(clampf((who.p.x-o.x)*k,-7.0*k,7.0*k) if who!=null else (0.0 if not T.tall else -4.6+minf(t,1.0))); return [Vector3(x-1.5,4.6,10.6),Vector3(x,-.3,0)]
