extends "res://lab/base.gd"
# The same drop on different worlds, with their real gravity.
const WD={pluto=["Pluto",.62,Color(.78,.66,.55),"sand_03",Color(.02,.02,.04)],moon=["Moon",1.62,Color(.62,.62,.64),"concrete_floor_worn_001",Color(.01,.01,.015)],mars=["Mars",3.72,Color(.85,.42,.24),"sand_03",Color(.62,.38,.28)],earth=["Earth",9.81,Color(.75,1,.6),"grass_path_3",Color(.35,.6,.95)],venus=["Venus",8.87,Color(.9,.68,.3),"aerial_sand",Color(.85,.62,.25)],neptune=["Neptune",11.15,Color(.3,.5,1),"snow_02",Color(.08,.2,.65)],jupiter=["Jupiter",24.79,Color(.92,.75,.58),"aerial_sand",Color(.65,.48,.36)],titan=["Titan",1.35,Color(.9,.65,.3),"sand_03",Color(.6,.42,.15)],sun=["Sun",274.0,Color(1,.6,.1),"",Color(1,.45,.05)]}
var L=[]; var h0=0.0; var t0=-1.0; var objs=[]; var rd=0; var rounds=[]; var hd:Label; var big:Label; var sc=1.0; var t=0.0; var e=.62; var res=[]; var fin=0.0; const LH=9.0
func build():
	var ws=cfg.get("worlds",["moon","mars","earth","jupiter","sun"]); objs=cfg.get("objects",["duck"]); rounds=cfg.get("heights",[10,100]); studio(Color(.02,.02,.03),Color(.25,.25,.28),Color(1,.97,.92),Color(.9,.95,1),2.4,.7,1.9,Vector3(-.4,1,.9)); env.ssao_intensity=1.2; var n=ws.size(); var lw=(6.9 if tall else 13.5)/n
	for i in n:
		var q=WD[ws[i]]; var x=(i-(n-1)/2.0)*lw; var gm=texmat(q[3],.8,q[2]*1.2) if q[3]!="" else glow(q[2],2.2); put(box(Vector3(lw*.95,.7,2.6)),gm,Vector3(x,-.35,0)); var sh=ShaderMaterial.new(); sh.shader=Shader.new(); sh.shader.code="shader_type spatial; render_mode unshaded; uniform vec3 c; varying vec3 w; void vertex(){w=VERTEX;} void fragment(){ float u=clamp(w.y/11.+.5,0.,1.); vec3 k=c*mix(1.25,.35,u); vec2 g=floor(w.xy*9.); float s=fract(sin(dot(g,vec2(12.9,78.2)))*43758.5); if(c.b<.06&&s>.985) k+=.6*s; ALBEDO=k; }"; sh.set_shader_parameter("c",Vector3(q[4].r,q[4].g,q[4].b)); put(box(Vector3(lw*.95,11.0,.1)),sh,Vector3(x,5.2,-1.3))
		var o=model(objs[0],lw*.62,12000,true); var nd=put(o.mesh,null,Vector3(x,LH,0)); var px=lambda_x(x); var nm=text(q[0],40 if n<=5 else 32,.0,Color.WHITE); var tm=text("",46 if n<=5 else 36,.0,Color(1,.9,.6)); var sp=text("",30,.0,Color(1,1,1,.85)); L.append({g=q[1],x=x,n=nd,o=o,nm=nm,tm=tm,sp=sp,hit=-1.0,b=0,rot=Vector3(R.randfn(),R.randfn(),R.randfn())*.5,name=q[0]})
	hd=text("",120,.05); hook(cfg.get("hook","Same drop, different gravity"),.12,Color.WHITE,56,3.0); cam.fov=34; camT=Vector3(0,4.7,0); camP=Vector3(0,5.2,24.0 if tall else 19); cam.position=camP; cam.look_at(camT); for q in L: var s=cam.unproject_position(Vector3(q.x,-.95,1.3)); for k in 3: var l=[q.nm,q.tm,q.sp][k]; l.autowrap_mode=0; l.size=Vector2(300*U,60*U); l.position=Vector2(s.x-150*U,s.y+(12+[0,50,108][k])*U)
	begin()
func lambda_x(x): return x
func begin(): h0=float(rounds[rd]); hd.text="%d m drop"%h0; pop(hd,1.2); t0=-1.3; sc=(LH-.0)/h0; fin=-1.0; for q in L: q.hit=-1.0; q.b=0; q.tm.text="0.0 s"; q.sp.text=""; q.n.basis=Basis()
func at(q,tt)->float:   # height after bounces, exact
	var T=sqrt(2*h0/q.g); if tt<T: return h0-.5*q.g*tt*tt
	var v=sqrt(2*q.g*h0); tt-=T; var b=1; while b<9:
		v*=e; var d=2*v/q.g; if tt<d: q.nb=b; return v*tt-.5*q.g*tt*tt
		tt-=d; b+=1
	q.nb=b; return 0.0
func tick(dt):
	hooks(); relax(hd); t0+=dt; var tt=maxf(t0,0); var Tm=0.0; for q in L: Tm=maxf(Tm,sqrt(2*h0/q.g))
	var all=true
	for q in L:
		q.nb=0; var y=at(q,tt); var half=q.o.size.y/2; q.n.position=Vector3(q.x,y*sc*(LH-half)/LH+half,0); var T=sqrt(2*h0/q.g); if tt<T: q.tm.text="%.2f s"%tt if t0>0 else "0.00 s"; all=false
		else: q.tm.text="%.2f s"%T
		if q.nb<8 and t0>0: q.n.basis=Basis.from_euler(q.rot*minf(tt,T+1.5)*.8*(1 if tt<T+1.5 else 0)) if tt<T else q.n.basis.slerp(Basis(),.1)
		if q.nb>q.b: q.b=q.nb; var v=sqrt(2*q.g*h0)*pow(e,q.b-1); ev({"wood":"wood","rubber":"rubber"}.get(q.o.snd,q.o.snd) if q.o.id!="duck" else "rubber",clampf(.25+v/90,.1,1.1)*pow(.8,q.b-1),clampf(1.25-v/240,.5,1.25),q.x*.2); if q.b==1: q.hit=tt; q.sp.text="%d km/h"%roundi(v*3.6); pop(q.sp,1.3); shake+=minf(.14,v/1600); if v>60: ev("boom",clampf(v/500,.2,.9),1.2)
		relax(q.sp)
	prog=(rd+clampf(tt/(Tm+2),0,1))/rounds.size()
	if all: fin=maxf(fin,0)+dt
	if fin>2.4:
		rd+=1; if rd>=rounds.size(): finish(.6); fin=-1e9; facts={object=info(objs[0]).label,heights=rounds,worlds=L.map(func(q): return [q.name,snappedf(sqrt(2*h0/q.g),.01),roundi(sqrt(2*q.g*h0)*3.6)])}
		else: begin()
