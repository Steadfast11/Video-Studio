extends "res://lab/base.gd"
# A ball inside turning rings with a gap. Modes: escape (break out), multiply (every escape makes two more), grow (every bounce makes it bigger).
var rg=[]; var B=[]; var mode="escape"; var cnt:Label; var G=-11.0; var Rm=3.0; var hue=0.0; var trail:MultiMesh; var tn=0; var parts_=[]; var pm:MultiMesh; var pi_=0; var out=0; var goal=0; var bounce=0; var e=1.0; var tbuf=[]; const TN=1400; var gapA=.62; var T=0.0; var done2=false
func build():
	mode=cfg.get("mode","escape"); hue=cfg.get("hue",.55); studio(Color.from_hsv(hue,.6,.035),Color(.03,.03,.05),Color.from_hsv(hue,.5,1),Color.from_hsv(fmod(hue+.4,1),.5,1),4,.6,.6); env.glow_intensity=.8; env.glow_bloom=.08; env.glow_hdr_threshold=1.0; face("Futura",700); var nR=int(cfg.get("rings",10)) if mode=="escape" else 1
	for i in nR:
		var r=1.15+i*(.26 if nR<=14 else .2) if mode=="escape" else 3.0; var g=gapA*(1.15/r*.55+.45) if mode=="escape" else (.6 if mode=="multiply" else 0.0); var c=Color.from_hsv(fmod(hue+i*.045,1),.75,1); var m=put(arc(r,g),glow(c,1.5)); rg.append({r=r,g=g,a=R.randf()*TAU,w=(.75+.35*R.randf())*(1 if i%2 else -1)*(1.0 if mode=="escape" else .7),m=m,c=c,ok=true}); Rm=r
	trail=field(ball(1.0,12),TN,tinted(1,0,{shading_mode=0,transparency=1,blend_mode=1})); pm=field(ball(.035,8),900,tinted(1,0,{shading_mode=0})); for i in 900: pm.set_instance_transform(i,Transform3D(Basis(),Vector3(0,900,0)))
	for i in TN: trail.set_instance_transform(i,Transform3D(Basis(),Vector3(0,900,0)))
	addb(Vector2(R.randf_range(-.3,.3),.3),Vector2(R.randf_range(-2,2),1),.13 if mode!="grow" else .16); goal=int(cfg.get("goal",300)); var cc=Color.from_hsv(hue,.25,1); cnt=text(str(nR) if mode=="escape" else ("0" if mode=="grow" else "1"),180,.075,cc); hook(cfg.get("hook",{escape="Can it break out of every ring?",multiply="One gets out, two come back",grow="It grows every time it bounces"}[mode]),.17,cc,56,3.0)
	camP=Vector3(0,0,Rm*(5.6 if tall else 3.6)); camT=Vector3.ZERO; cam.fov=40
func arc(r:float,g:float)->ArrayMesh:
	var s=SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES); var n=160; var tw=.035
	for i in n: for k in 8:
		var q=[]
		for d in [[0,0],[1,0],[1,1],[0,1]]: var a=g/2+(TAU-g)*(i+d[0])/n; var f=(k+d[1])*TAU/8; var nn=Vector3(cos(a)*cos(f),sin(a)*cos(f),sin(f)); q.append([Vector3(cos(a)*r,sin(a)*r,0)+nn*tw,nn])
		for d in [0,1,2,0,2,3]: s.set_normal(q[d][1]); s.add_vertex(q[d][0])
	return s.commit()
func addb(p,v,r): var c=Color.from_hsv(fmod(hue+.5+B.size()*.037,1),.45,1); B.append({p=p,v=v,r=r,n=put(ball(1.0,32),glow(c,2.2)) if B.size()<900 else null,c=c,lv=0})
func burst(q): for i in 90: var a=R.randf()*TAU; parts_.append({p=Vector2(cos(a),sin(a))*q.r,v=Vector2(cos(a),sin(a))*R.randf_range(.5,3)+Vector2(-sin(a),cos(a))*q.w*q.r,t=0.0,c=q.c,i=pi_}); pi_=(pi_+1)%900
func tick(dt):
	hooks(); relax(cnt);
	if done2 and mode=="grow": return
	for q in rg: if q.ok: q.a+=q.w*dt; q.m.rotation.z=q.a
	var sub=8; var h=dt/sub; var born=[]
	for s in sub:
		for b in B:
			b.v.y+=G*h*(1.0 if mode!="grow" else .8); b.p+=b.v*h; var d=b.p.length()
			for q in rg:
				if not q.ok: continue
				if d+b.r<q.r-.03: break
				if d>q.r+b.r: continue
				var an=wrapf(b.p.angle()-q.a,-PI,PI); var half=q.g/2-asin(clampf((b.r+.02)/q.r,0,1))*.55
				if absf(an)<half and q.g>0:
					if d>q.r:
						if mode=="escape": q.ok=false; q.m.visible=false; burst(q); ev("pop",.7,1.1,b.p.x*.15); ev("note",.5,pow(2,(rg.size()-left())%8/6.0-.6),0); shake+=.03; cnt.text=str(left()); pop(cnt,1.4)
						elif not b.has("gone"): b.gone=true; born.append(b)
					break
				var n=b.p/d; var vn=b.v.dot(n)
				if vn>0 and d<q.r: 
					b.v-=n*vn*2; b.p=n*(q.r-b.r-.032); if mode!="grow": bounce+=1
					var tg=Vector2(-n.y,n.x); b.v+=tg*q.w*.22; var sp=b.v.length(); var want=clampf(sp,4.2,7.4) if mode=="escape" else (clampf(sp,5.5,8.5) if mode=="multiply" else clampf(sp*1.02,7.5,12.0)); b.v=b.v.normalized()*want
					if mode=="grow":
						if done2 or vt-T<.07: break
						T=vt
						bounce+=1
						b.r=minf(b.r*1.045,q.r*.985)
						cnt.text=str(bounce)
						pop(cnt,1.1)
						b.v=b.v.rotated(R.randf_range(-.12,.12))
					if B.size()<60 or R.randf()<.05: ev("note",clampf(.5/sqrt(B.size()),.06,.5),pow(2,[0,2,4,7,9,12,14,16][bounce%8]/12.0-.7),b.p.x*.15,.03)
				break
	if mode=="multiply":
		for b in born: out+=1; ev("pop",clampf(1.0/sqrt(born.size()+B.size()*.1),.1,.6),R.randf_range(.9,1.3),b.p.x*.1); if B.size()<goal: for k in 2: addb(Vector2(R.randf_range(-.6,.6),R.randf_range(.2,1.2)),Vector2(R.randf_range(-3,3),R.randf_range(0,3)),.11)
		var dead=B.filter(func(b): return b.p.y<-12)
		for b in dead:
			if b.n: b.n.queue_free()
			B.erase(b)
		var inn=B.filter(func(b): return not b.has("gone")).size(); if cnt.text!=str(inn): cnt.text=str(inn); pop(cnt,1.06)
		prog=log(maxf(inn,1))/log(goal); if B.size()>=goal and not done2: done2=true; finish(4.5); facts={mode=mode,balls=goal}
		if born.size() and B.size()<12: T=vt
		if vt-T>9 and B.size()<12: rg[0].g=minf(rg[0].g+.15,1.0); rg[0].m.mesh=arc(rg[0].r,rg[0].g); T=vt
	for b in B: if b.n: b.n.position=Vector3(b.p.x,b.p.y,0); b.n.scale=Vector3.ONE*b.r
	if B.size()<40: for b in B: tbuf.append([b.p,b.r,vt,b.c])
	while tbuf.size() and (vt-tbuf[0][2]>.55 or tbuf.size()>TN): tbuf.pop_front()
	trail.visible_instance_count=tbuf.size(); for i in tbuf.size(): var q=tbuf[i]; var a=1-(vt-q[2])/.55; trail.set_instance_transform(i,Transform3D(Basis().scaled(Vector3.ONE*q[1]*a*.9),Vector3(q[0].x,q[0].y,-.25))); var c=Color.from_hsv(fmod(hue+q[2]*.12,1),.7,1); c.a=.10*a; trail.set_instance_color(i,c)
	for q in parts_: q.t+=dt; q.v.y+=G*.5*dt; q.p+=q.v*dt; pm.set_instance_transform(q.i,Transform3D(Basis().scaled(Vector3.ONE*maxf(.001,1-q.t)),Vector3(q.p.x,q.p.y,0))); pm.set_instance_color(q.i,q.c)
	parts_=parts_.filter(func(q): return q.t<1)
	if mode=="escape":
		prog=1-float(left())/rg.size(); if left()==0 and not done2: done2=true; ev("cheer",.5); finish(2.5); facts={mode=mode,rings=rg.size(),seconds=int(vt)}
		for q in rg: if q.ok: q.g=minf(q.g+dt*.012,1.4)
		if int(vt*2)!=int((vt-dt)*2): for q in rg: if q.ok: q.m.mesh=arc(q.r,q.g)
	if mode=="grow":
		prog=B[0].r/rg[0].r; if B[0].r>=rg[0].r*.97 and not done2: done2=true; shake=.2; ev("boom",.8,1.2); finish(.85); mark("full",str(bounce),1); facts={mode=mode,bounces=bounce}
func left(): return rg.filter(func(q): return q.ok).size()
