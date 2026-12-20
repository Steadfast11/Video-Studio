extends "res://lab/base.gd"
# Ball board: every ball goes left or right at each peg. Thousands of random choices draw the same curve.
var sw; var N=1400; var rows=13; var k=0; var cnt:Label; var acc=0.0; var bins=15; var dx=.30; var curve=[]; var red=-1; var done2=false; var rest=0.0; var y0=0.0; var rate=52.0; var r=.05; var fly=[]; var fm:MultiMesh
func build():
	var P_={brass=[Color(.16,.07,.04),Color(.34,.17,.09),"gold",Color(.95,.8,.5)],mint=[Color(.80,.92,.86),Color(.97,.97,.94),"rose",Color(.1,.35,.3)],blue=[Color(.03,.06,.16),Color(.07,.13,.32),"chrome",Color(1,.8,.3)]}[cfg.get("palette","brass")]; N=int(cfg.get("balls",760)); studio(P_[0],P_[0]*.8+Color(.05,.05,.05),Color(1,.93,.82),Color(1,1,1),3.4,.6,1.7,Vector3(-.5,.8,.9)); rows=int(cfg.get("rows",13)); bins=rows+3
	var w=bins*dx; var top=rows*dx*.95; y0=top; var wood=texmat("wood_table_001",.35,P_[1]*2.2) if cfg.get("palette","brass")=="brass" else mat(P_[1],.5); var m=metal(P_[2]); var binH=3.3
	put(rbox(Vector3(w+.7,top+binH+2.6,.2),.06),wood,Vector3(0,(top-binH)/2+.9,-.26)); wall(Vector3(40,40,.2),Vector3(0,0,-.21)); wall(Vector3(40,40,.2),Vector3(0,0,.21))
	for a in rows: for c in a+1:
		var x=(c-a/2.0)*dx
		var p=Vector3(x,top-a*dx*.95,-.02); var b=Basis(Vector3.RIGHT,PI/2); put(cyl(.045,.26,-1,20),m,p,b); body(shp("cyl",Vector2(.045,.5)),Transform3D(b,p),0,.0,.0)
	for c in bins+1: var x=(c-bins/2.0)*dx; put(rbox(Vector3(.035,binH,.3),.012),m,Vector3(x,-binH/2-.1,0)); wall(Vector3(.035,binH,.5),Vector3(x,-binH/2-.1,0),Basis.IDENTITY,null,.1,.1)
	put(rbox(Vector3(w+.7,.18,.5),.05),m,Vector3(0,-binH-.2,0)); wall(Vector3(w+3,.4,1),Vector3(0,-binH-.3,0),Basis.IDENTITY,null,.5,.05)
	for q in [-1,1]: put(rbox(Vector3(2.4,.09,.36),.03),m,Vector3(q*1.17,top+1.35,0),Basis(Vector3.BACK,q*.62)); wall(Vector3(2.4,.09,.5),Vector3(q*1.27,top+1.35,0),Basis(Vector3.BACK,q*.62),null,.02,.2); wall(Vector3(.1,top+3,.5),Vector3(q*(w/2+.02),top/2,0))
	sw=swarm(ball(r,20),shp("ball",r),N+1,tinted(.08,.6,{clearcoat_enabled=true}),{snd="clink",thr=1.3,full=14.0,pitch=1.6,fr=.0,bo=.0,mass=.02,damp=1.1}); fm=field(ball(r,20),400,sw.node.material_override); cnt=text("0",170,.055,P_[3]); hook(cfg.get("hook","Every ball is random. Watch the shape."),.145,P_[3],54,3.4); red=int(N*.5); cam.fov=40; camT=Vector3(0,(top-binH)/2+.7,0); var ds=(w+1.2)/2/tan(deg_to_rad(20))*(H/W) if tall else (top+binH+3)/2/tan(deg_to_rad(20)); camP=camT+Vector3(1.5,1.0,ds*1.04); rate=N/float(cfg.get("time",23)); set_meta("ink",P_[3])
func tick(dt):
	hooks(); relax(cnt); acc+=dt*rate*clampf(vt/5,.06,1.2); prog=float(k)/N*.9
	while acc>1 and k<N:
		acc-=1; var c=Color(.95,.95,.97) if cfg.get("palette","brass")!="mint" else Color(.15,.5,.45); if k==red: c=Color(1,.05,.05)
		fly.append({a=0,x=0.0,nx=(R.randi()%2-.5)*dx,t=-R.randf()*.05,c=c,z=R.randf_range(-.07,.07),j=R.randf_range(-.03,.03)}); k+=1; cnt.text=str(k)
	var keep=[]; var ry=dx*.95; var D=.135; var z=0
	for q in fly:   # at every peg: left or right, like a coin toss
		q.t+=dt
		if q.t>D:
			q.t-=D; q.a+=1; q.x=q.nx; q.nx=q.x+(R.randi()%2-.5)*dx; if R.randf()<.12: ev("clink",.10+.1*R.randf(),R.randf_range(1.3,1.9),q.x*.2)
		var u=q.t/D; var y=y0-q.a*ry+.1-ry*(u*u*1.5-u*.5); var p=Vector3(lerpf(q.x,q.nx,u)+q.j*.4,y,q.z)
		if q.a>=rows: sw.add(Transform3D(Basis(),Vector3(q.x+q.j,p.y,q.z)),Vector3(0,-3,0),Vector3.ZERO,q.c); continue
		keep.append(q); fm.set_instance_transform(z,Transform3D(Basis(),p)); fm.set_instance_color(z,q.c); z+=1
	fly=keep; fm.visible_instance_count=z
	if k>=N: rest+=dt
	if rest>3.2 and not done2:
		done2=true; reveal(); finish(3.6); var ctr=0
		for p in sw.pos: if absf(p.x)<dx*1.5: ctr+=1
		facts={balls=N,rows=rows,middle=roundi(100.0*ctr/N)}
func reveal():   # the curve from the formula, through the piles
	var h=PackedFloat32Array(); h.resize(bins); for p in sw.pos: if p.y<0: h[clampi(int(p.x/dx+bins/2.0),0,bins-1)]+=1
	var mx=0.0; for p in sw.pos: if absf(p.x)<dx/2 and p.y<0: mx=maxf(mx,p.y+3.4)
	var s=0.0
	for p in sw.pos: s+=p.x*p.x
	s=sqrt(s/N); var m=glow(Color(1,.25,.1),2.5); var n=70; var pr=Vector3.ZERO
	for i in n+1:
		var x=lerpf(-bins*dx/2,bins*dx/2,float(i)/n); var p=Vector3(x,-3.4+mx*exp(-x*x/(2*s*s)),.3)
		if i: var d=p-pr; put(cyl(.028,d.length()*1.1,-1,10),m,(p+pr)/2,Basis(Vector3.BACK,d.angle_to(Vector3.UP)*(-1 if d.x>0 else 1)))
		pr=p
	ev("ding",.6); cnt.text="%d balls, one curve"%N; cnt.add_theme_font_size_override("font_size",int(80*U))
