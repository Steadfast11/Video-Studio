extends RefCounted
# One floor of the tower. A floor builds itself around `o`, plays with the marbles in `L`, and reports who fell.
# Rules every floor follows: the first `need` marbles to go are out. Marbles that are done early go to the safe shelf.
var T                       # the tower (tower.gd)
var P=PhysicsServer3D
var o=Vector3.ZERO          # centre of the floor
var L=[]                    # marbles on this floor
var need=2                  # how many still have to go
var t=0.0                   # seconds of play
var title=""; var rule=""
var low=-1.7                # below o.y+low a marble has fallen
var pool=-7.0               # height of the liquid under the floor
var drop=26.0               # distance to the next floor
var shelf=null              # where safe marbles wait, from o
var perch=Vector3.ZERO     # where the winner stands
var lift=1.0                # tall video: how far the picture moves down, to leave room for the names
var waits=false             # true: marbles stay held until the floor moves them
var pal                     # colours of this floor: [air, light, accent, pool dark, pool bright]
var hard=0.0                # 0 first floor .. 1 last floor
var solo=false              # true when one floor is the whole video: the last marble wins
func build(): pass
func begin(): pass
func phys(_dt): pass
func tick(_dt): pass
func stop(): pass           # the round is over: machines slow down
func view()->Array: return [Vector3(0,6.6,12.6),Vector3(0,-.4,0)]   # camera and target, from o
func place(i:int,n:int)->Vector3: return rings(i,n,(3.6 if n>26 else 3.3) if n>7 else 2.2)
func rings(i:int,n:int,r:float)->Vector3:   # circles of marbles, the next one inside the last one
	var c=int(TAU*r/.80)
	while i>=c and r>1.3: i-=c; n-=c; r-=.84; c=int(TAU*r/.80)
	var a=i*TAU/mini(c,maxi(n,1))+r; return Vector3(cos(a)*r,T.MR+.02,sin(a)*r)
# ---------- parts ----------
func deep()->float: return maxf(4.4,ceili((T.alive().size() if T.M.size() else T.cfg.cast.size())/3.0)*.8+.6)   # a start platform wide enough for everybody
func kin()->RID: var b=P.body_create(); P.body_set_mode(b,PhysicsServer3D.BODY_MODE_KINEMATIC); P.body_set_space(b,T.space); P.body_set_param(b,PhysicsServer3D.BODY_PARAM_FRICTION,.5); P.body_set_param(b,PhysicsServer3D.BODY_PARAM_BOUNCE,.3); P.body_set_state(b,PhysicsServer3D.BODY_STATE_TRANSFORM,Transform3D(Basis(),o)); return b
func move(b:RID,n:Node3D,x:Transform3D): P.body_set_state(b,PhysicsServer3D.BODY_STATE_TRANSFORM,x); n.transform=x
func node(p=Vector3.ZERO)->Node3D: var n=Node3D.new(); T.root.add_child(n); n.position=o+p; return n
func floor_mat(): return T.texmat(["concrete_floor_worn_001","asphalt_02","wood_table_001"][T.R.randi()%3],.35,Color(1.25,1.25,1.25).lerp(pal[2]*1.6,.25))
func disc(r:float,par=null,solid=true):
	var h=.5; T.put(T.cyl(r,h,-1,96),floor_mat(),(o if par==null else Vector3.ZERO)+Vector3(0,-h/2,0),Basis.IDENTITY,par)
	trim(r,par)
	if solid: T.body(T.shp("cyl",Vector2(r,h)),Transform3D(Basis(),o+Vector3(0,-h/2,0)),0,.6,.25)
func trim(r:float,par=null):
	var m=TorusMesh.new(); m.inner_radius=r-.06; m.outer_radius=r+.09; m.rings=96; m.ring_segments=12
	T.put(m,T.glow(pal[2],1.5),(o if par==null else Vector3.ZERO)+Vector3(0,-.06,0),Basis.IDENTITY,par)
func slab(s:Vector3,p:Vector3,m=null,b=Basis.IDENTITY,fr=.55,bo=.2)->RID:
	T.put(T.rbox(s,minf(.06,minf(s.x,minf(s.y,s.z))*.3)),m if m else floor_mat(),o+p,b); return T.body(T.shp("box",s),Transform3D(b,o+p),0,fr,bo)
# every marble has the same simple brain: stay near a point
func pull(m,to:Vector3,f:float,dt:float): var d=to-m.p; d.y=0; if d.length()>.01: P.body_apply_central_impulse(m.b,d.normalized()*minf(d.length(),1.0)*f*dt)
func live()->Array: return L.filter(func(m): return m.mode=="play")
func shuffled(a:Array)->Array:
	var q=a.duplicate(); for i in q.size(): var j=T.R.randi_range(i,q.size()-1); var x=q[i]; q[i]=q[j]; q[j]=x
	return q
