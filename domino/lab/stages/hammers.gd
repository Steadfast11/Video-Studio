extends "res://lab/stages/stage.gd"
# A narrow road with swinging hammers. Cross it or fly off.
var Hm=[]; var on=false; var q=[]; var gap=0.0; var W0=2.1; var sl=.11; var wave=0
func build():
	title="HAMMER ROAD"; rule="Cross before you get hit"; low=-2.6; shelf=Vector3(0,2.2,-4.6); W0=lerpf(2.3,1.7,hard); var b=Basis(Vector3.BACK,-sl); slab(Vector3(11.6,.4,W0),Vector3(0,-.2,0),null,b,.5,.2); slab(Vector3(2.4,.4,deep()),Vector3(-6.7,.45,0)); slab(Vector3(2.4,.4,4.2),Vector3(6.8,-.95,0))
	var n=4+int(hard*2); var st=T.metal("black"); var hd=T.metal("gold"); var le=3.5
	T.put(T.cyl(.09,12.6,-1,20),T.metal("steel"),o+Vector3(0,4.5,0),Basis(Vector3.BACK,PI/2)); for x in [-6.3,6.3]: T.put(T.cyl(.11,5.6,-1,20),T.metal("steel"),o+Vector3(x,1.7,-2.3)); T.put(T.cyl(.09,2.3,-1,20),T.metal("steel"),o+Vector3(x,4.5,-1.15),Basis(Vector3.RIGHT,PI/2))
	for i in n:
		var x=lerpf(-4.1,4.3,float(i)/(n-1)); var k=kin(); P.body_set_param(k,PhysicsServer3D.BODY_PARAM_BOUNCE,.7); P.body_add_shape(k,T.shp("cyl",Vector2(.52,1.0)),Transform3D(Basis(Vector3.RIGHT,PI/2),Vector3(0,-le-x*sin(-sl)*-1.0,0))); var nd=node(Vector3(x,4.5,0))
		T.put(T.cyl(.07,le,-1,16),st,Vector3(0,-le/2,0),Basis.IDENTITY,nd); T.put(T.cyl(.52,1.0,-1,48),hd,Vector3(0,-le-x*sin(sl),0),Basis(Vector3.RIGHT,PI/2),nd); Hm.append({b=k,n=nd,p=Vector3(x,4.5,0),f=T.R.randf()*TAU,s=(T.R.randf_range(1.7,2.5)+hard*.6)*(1.0 if solo else .62+.25*hard),last=0.0})
func place(i,n): return Vector3(-6.7+(i%3-1)*.75,.65+T.MR+.02,((i/3)-(ceili(n/3.0)-1)/2.0)*.78)
func begin(): on=true; q=shuffled(L); gap=.2
func stop(): on=false
func phys(_dt):
	for h in Hm: var a=sin(T.st*h.s+h.f)*.95; move(h.b,h.n,Transform3D(Basis(Vector3.RIGHT,a),o+h.p))
func tick(dt):
	for h in Hm:
		var c=sin(T.st*h.s+h.f); if signf(c)!=signf(h.last): T.ev("whoosh",.10,.7+.1*h.s,h.p.x*.12,.12)
		h.last=c
	if not on: return
	gap-=dt
	if gap<0 and q.size(): var m=q.pop_front(); m.go=true; gap=maxf(.45,(1.25 if solo else 1.75)-hard*.4-wave*.3); T.focus=m
	for m in live():
		var p=m.p-o
		if m.get("go",false):
			P.body_apply_central_impulse(m.b,Vector3((2.6+T.R.randf()*1.2-m.v.x)*1.6,0,(-p.z*1.5-m.v.z*.4))*dt*1.6)
			if p.x>5.9 and p.y>-1.6: m.go=false; T.save(m)
	if q.is_empty() and live().is_empty() and need>0:   # everybody made it: again, faster
		wave+=1; for h in Hm: h.s*=1.3
		for m in L: if m.mode=="safe": m.go=false; T.hop(m,o+place(L.find(m),L.size()),.7,2.0,func(): T.release(m,o+place(L.find(m),L.size()),Vector3.ZERO)); q.append(m)
		gap=1.6; T.twist("AGAIN. FASTER.")
func view(): var f=T.focus; var x=0.0 if not T.tall else (-4.4 if f==null else clampf((f.p.x-o.x)*.8,-4.4,4.4)); return [Vector3(1.5+x,4.4,11.6),Vector3(.2+x,.5,0)]
