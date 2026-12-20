extends "res://lab/base.gd"
# Colour war: balls paint tiles of other colours and bounce off them. Nobody controls it.
var N=34; var M=34; var g=PackedByteArray(); var hgt=PackedFloat32Array(); var mm:MultiMesh; var B=[]; var K=4; var C=[]; var cn=[]; var lab=[]; var T=50.0; var bars=[]; var sz=.25; var hot=PackedInt32Array(); var names=[]; var pwr=[]
const PAL={candy=[["Red",Color(.93,.2,.26)],["Blue",Color(.16,.42,.95)],["Yellow",Color(.99,.79,.16)],["Green",Color(.14,.72,.42)]],sunset=[["Orange",Color(.98,.45,.15)],["Purple",Color(.45,.18,.65)],["Pink",Color(.98,.45,.62)],["Navy",Color(.1,.16,.4)]],ocean=[["Coral",Color(.98,.45,.4)],["Teal",Color(.05,.6,.62)],["Sand",Color(.95,.84,.6)],["Night",Color(.08,.14,.3)]],duel=[["White",Color(.95,.94,.9)],["Black",Color(.08,.08,.1)]]}
func build():
	var p=PAL[cfg.get("palette","candy")]; K=p.size(); T=float(cfg.get("time",48)); N=int(cfg.get("n",24)); M=int(N*(1.35 if tall else 1.0)); if not tall: N=int(M*1.5)
	for q in p: C.append(q[1]); names.append(q[0]); cn.append(0)
	studio(Color(.93,.92,.89),Color(.8,.8,.78),Color(1,1,1),Color(1,.95,.9),2,.45,1.6,Vector3(-.6,1.0,.35)); sz=7.4/N if tall else 8.6/M; mm=field(rbox(Vector3(sz*.95,sz*.9,sz*.95),sz*.12),N*M,tinted(.42,0,{clearcoat_enabled=true,clearcoat=.3})); put(box(Vector3(200,.2,200)),mat(Color(.93,.92,.89),.9),Vector3(0,-1.2,0)); put(rbox(Vector3(N*sz+.4,.8,M*sz+.4),.15),mat(Color(.2,.2,.23),.5),Vector3(0,-.45,0))
	g.resize(N*M); hgt.resize(N*M); for i in N*M: var x=i%N; var y=i/N; var o=(0 if x<N/2 else 1) if K==2 else (0 if x<N/2 else 1)+(0 if y<M/2 else 2); g[i]=o; hgt[i]=0; cn[o]+=1; mm.set_instance_color(i,C[o]); seti(i)
	for k in K:
		var cx=N*(.25 if k%2==0 else .75); var cy=M*(.25 if k<2 else .75) if K>2 else M*.5; for q in int(cfg.get("balls",3)): add(k,Vector2(cx+R.randf()*2,cy+R.randf()*2))
		lab.append(text(names[k],44,.085,C[k] if C[k].get_luminance()<.6 else C[k].darkened(.35),(k+.5)*960.0/K-240 if tall else 40,1,480)); lab[k].add_theme_constant_override("shadow_outline_size",0)
		if not tall: lab[k].position=Vector2(60*U,(.2+k*.14)*H)
	hook(cfg.get("hook","Which colour takes over?"),.035,Color(.12,.12,.15),70,3.0); camP=Vector3(0,15.5,6.6) if tall else Vector3(0,12.0,5.5); camT=Vector3(0,0,-.25) if tall else Vector3(-1.2,0,0); cam.fov=42
func add(k,p): var a=R.randf()*TAU; var c=C[k]; B.append({k=k,p=p,v=Vector2(cos(a),sin(a))*cfg.get("speed",34.0),n=put(ball(sz*.62,32),mat(c.lightened(.35) if c.get_luminance()<.5 else c.darkened(.25),.1,.2,{clearcoat_enabled=true}))})
func seti(i): mm.set_instance_transform(i,Transform3D(Basis(),Vector3((i%N-(N-1)/2.0)*sz,hgt[i],(i/N-(M-1)/2.0)*sz)))
func tick(dt):
	hooks(); var left=T-vt; prog=vt/T; if left<0 and endAt<0: end()
	if endAt<0: for s in 6: step(dt/6)
	var nh=PackedInt32Array()
	for i in hot:
		hgt[i]*=exp(-dt*6)
		if absf(hgt[i])>.004: nh.append(i)
		else: hgt[i]=0
		seti(i)
	hot=nh; for b in B: b.n.position=Vector3((b.p.x-N/2.0)*sz,sz*.95,(b.p.y-M/2.0)*sz)
	for k in K: lab[k].text="%s\n%d%%"%[names[k],roundi(100.0*cn[k]/(N*M))]
	var evn=int(cfg.get("every",5)); if int(vt/evn)!=int((vt-dt)/evn) and endAt<0: # help arrives for a random colour
		var k=R.randi()%K
		if cn[k]>0:
			var c=[]
			for i in N*M: if g[i]==k: c.append(i)
			var i=c[R.randi()%c.size()]; add(k,Vector2(i%N+.5,i/N+.5)); ev("pop",.6); shake+=.03
func flip(i,k):
	cn[g[i]]-=1; g[i]=k; cn[k]+=1; mm.set_instance_color(i,C[k])
	if hgt[i]==0: hot.append(i)
	hgt[i]=sz*1.3
func step(h):
	for b in B:
		for ax in 2:
			var p=b.p; p[ax]+=b.v[ax]*h; var r=.45; var e=p; e[ax]+=signf(b.v[ax])*r; var lim=N if ax==0 else M
			if e[ax]<0 or e[ax]>=lim: b.v[ax]*=-1; continue
			var i=int(e.y)*N+int(e.x); if g[i]!=b.k: flip(i,b.k); b.v[ax]*=-1; b.v=b.v.rotated(R.randf_range(-.06,.06)); ev("tok",.16,[1.0,1.26,1.5,1.12][b.k]*R.randf_range(.97,1.03),(b.p.x/N-.5),.035)
			else: b.p=p
		var m=.35*b.v.length(); for ax in 2: if absf(b.v[ax])<m: b.v[ax]=m*(1 if b.v[ax]>=0 else -1); b.v=b.v.normalized()*cfg.get("speed",34.0)
func end():
	var w=0; for k in K: if cn[k]>cn[w]: w=k
	facts={winner=names[w],colours=names,percent=cn.map(func(c): return roundi(100.0*c/(N*M))),seconds=int(T)}; ev("cheer",.7); finish(2.6); for i in N*M: if g[i]==w: hgt[i]=sz*(1.0+.8*sin((i%N)*.6+(i/N)*.4)); hot.append(i)
