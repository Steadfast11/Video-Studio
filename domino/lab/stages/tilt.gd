extends "res://lab/stages/stage.gd"
# A big plate on a ball. It leans more and more, and never the same way twice.
var b:RID; var n:Node3D; var on=false; var A=Vector2.ZERO; var goal=Vector2.ZERO; var chg=0.0; var amp=.06; var R0=4.5; var ice=false
func build():
	title="THE TILT"; rule="Hold on as long as you can"; low=-3.4; ice=T.R.randf()<.4; if ice: title="ICE TILT"
	b=kin(); P.body_add_shape(b,T.shp("cyl",Vector2(R0,.4)),Transform3D(Basis(),Vector3(0,-.2,0))); P.body_set_param(b,PhysicsServer3D.BODY_PARAM_FRICTION,.15 if ice else .7); n=node()
	T.put(T.cyl(R0,.4,-1,96),T.mat(Color(.72,.9,1),.05,0,{clearcoat_enabled=true,metallic_specular=.9}) if ice else floor_mat(),Vector3(0,-.2,0),Basis.IDENTITY,n); trim(R0,n)
	T.put(T.ball(1.3),T.metal("gold"),o+Vector3(0,-1.75,0)); T.put(T.cyl(.35,9,.9),T.metal("steel"),o+Vector3(0,-7,0))
func begin(): on=true; chg=.3
func stop(): on=false; goal=Vector2.ZERO
func phys(dt):
	A=A.lerp(goal,1-exp(-dt*(1.5+t*.03))); var ax=Vector3(A.y,0,-A.x); var an=ax.length(); move(b,n,Transform3D(Basis(ax.normalized(),an) if an>.0001 else Basis(),o))
func tick(dt):
	if not on: return
	chg-=dt; amp=minf(.5,.07+t*.0085+hard*.05)
	if chg<0: chg=maxf(.7,T.R.randf_range(1.6,2.8)-t*.02); var a=T.R.randf()*TAU; goal=Vector2(cos(a),sin(a))*amp*T.R.randf_range(.7,1.15); T.ev("wood",.25,.5)
	for m in live(): pull(m,o+Vector3(cos(m.i*2.4),0,sin(m.i*2.4))*1.2,3.2+1.2*sin(m.i*1.7+t),dt)
func view(): return [Vector3(0,5.6,12.6),Vector3(0,-.5,0)]
