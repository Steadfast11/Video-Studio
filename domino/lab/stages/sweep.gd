extends "res://lab/stages/stage.gd"
# A sweeping arm that gets faster. A marble hops when it sees the arm in time. Half way the arm turns around.
var arm:RID; var an:Node3D; var a=0.0; var w=.75; var arms=1; var dir=1.0; var flipped=false; var R0=4.6; var on=false
func build():
	title="THE SWEEPER"; rule="Jump or get swept away"; disc(R0); arms=1+int(T.R.randf()<.35+hard*.4); arm=kin(); an=node()
	var red=T.mat(Color(.95,.12,.1),.28,0,{clearcoat_enabled=true})
	for q in arms:
		var b=Basis(Vector3.UP,q*TAU/arms); P.body_add_shape(arm,T.shp("box",Vector3(R0+.3,.28,.28)),Transform3D(b,b*Vector3((R0+.3)/2,.36,0)))
		T.put(T.cyl(.14,R0+.3),red,b*Vector3((R0+.3)/2,.36,0),b*Basis(Vector3.BACK,PI/2),an); T.put(T.ball(.2,24),T.metal("chrome"),b*Vector3(R0+.3,.36,0),Basis.IDENTITY,an)
	T.put(T.cyl(.34,1.0),T.metal("steel"),Vector3(0,.5,0),Basis.IDENTITY,an); T.body(T.shp("cyl",Vector2(.34,1.0)),Transform3D(Basis(),o+Vector3(0,.5,0)))
func begin(): on=true; w=.8+hard*.5 if solo else .42+hard*.25
func stop(): on=false
func phys(dt): a+=w*dir*dt; move(arm,an,Transform3D(Basis(Vector3.UP,-a),o))
func tick(dt):
	if not on: w=maxf(0,w-dt*2.0); return
	w=minf(w+dt*((.05+.03*hard) if solo else (.034+.022*hard+t*.0012)),5.5)
	if t>(13.0 if solo else 17.0) and not flipped: flipped=true; dir=-1.0; w*=.75; T.twist("IT TURNS AROUND")
	for m in live():
		var p=m.p-o; var r=Vector2(p.x,p.z).length(); var ph=fposmod((atan2(p.z,p.x)-a)*dir,TAU/arms)*r/(w*maxf(r,.6)); m.hop=m.get("hop",0.0)-dt
		pull(m,o+Vector3(cos(m.i*2.4)*2.7,0,sin(m.i*2.4)*2.7),1.6,dt)
		if ph<.26 and ph>.06 and m.hop<0 and absf(m.v.y)<.6 and p.y<1.1:
			m.hop=.4
			if T.R.randf()<(.97 if solo or t>14 else .995)-minf(.5,maxf(0,w-(0.0 if solo else .7))*.13): P.body_set_state(m.b,PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY,Vector3(m.v.x*.4,T.R.randf_range(3.9,4.7),m.v.z*.4)); T.ev("boing",.06,T.R.randf_range(.9,1.4),p.x*.12,.1)
