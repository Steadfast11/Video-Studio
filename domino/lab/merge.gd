extends "res://lab/base.gd"
# Balls with numbers. Two equal ones touch and become one ball with the double number.
var V=[]; var goal=1024; var w=4.0; var hh=5.6; var next=0.6; var best=2; var cnt:Label; var gap=.42; var mats={}; var aim=0.0; var won=-1.0; var holder; var meshes={}; var depth=1.15; var style="metal"
func rad(v:int)->float: return .2*pow(1.195,log(v)/log(2)-1)*1.12
func build():
	goal=int(cfg.get("goal",1024)); style=cfg.get("style","metal"); var dark=style!="candy"; var bg=Color(.006,.006,.008) if style=="metal" else (Color(.02,.01,.05) if style=="neon" else Color(.98,.80,.74))
	studio(bg,Color(.06,.06,.07) if dark else Color(.8,.7,.68),Color(1,.95,.88),Color(.75,.85,1),6 if dark else 3,.7,1.5,Vector3(-.4,1,.8)); env.ssr_enabled=true; face("Avenir Next",800)
	var g=glass(Color(.8,.9,1),.10); var fl=mat(Color(.02,.02,.025) if dark else Color(.97,.84,.78),.75 if dark else .7,0,{metallic_specular=.15}); put(box(Vector3(60,.2,60)),fl,Vector3(0,-.32,0))
	wall(Vector3(w+.3,.2,depth+.3),Vector3(0,-.1,0),Basis.IDENTITY,metal("chrome" if dark else "rose")); for sx in [-1,1]: wall(Vector3(.1,hh,depth+.2),Vector3(sx*(w/2+.05),hh/2,0),Basis.IDENTITY,g); wall(Vector3(.4,30,9),Vector3(sx*(w/2+.2),hh+15,0))
	cnt=text("2",190,.075,Color(1,.87,.64) if dark else Color(.45,.2,.2)); hook(cfg.get("hook","Equal numbers pull each other. Can it reach %d?"%goal),.185,cnt.get_theme_color("font_color"),52,3.2)
	camT=Vector3(0,3.15,0); camP=Vector3(0,4.4,15.2) if tall else Vector3(0,4.2,11); cam.fov=40; camT.y=3.7 if tall else 3.0; holder=put(ball(.2),null,Vector3(0,hh+.9,0)); gap=cfg.get("gap",.24)
func matfor(v:int):
	if mats.has(v): return mats[v]
	var i=int(round(log(v)/log(2)))-1; var m
	if style=="metal": m=metal(["steel","copper","black","chrome","rose","gold"][i%6]); m.albedo_color=m.albedo_color.lerp(hsv(i,11,.6,1,.05),.35)
	elif style=="neon": m=glow(hsv(i,11,.85,1,.5),1.1)
	else: m=mat(hsv(i,11,.55,1,.97),.18,0,{clearcoat_enabled=true,clearcoat=.8})
	mats[v]=m; return m
func make(v:int,p:Vector3,vel:Vector3,pulse=0.0):
	var r=rad(v); var b=body(shp("ball",r),Transform3D(Basis(Quaternion(Vector3.UP,R.randf()*TAU)),p),2,.25,.22,pow(r,3)*60); P.body_set_axis_lock(b,PhysicsServer3D.BODY_AXIS_LINEAR_Z,true); P.body_set_state(b,PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY,vel)
	if not meshes.has(v): meshes[v]=ball(r)
	var n=Node3D.new(); root.add_child(n); var mi=put(meshes[v],matfor(v),Vector3.ZERO,Basis.IDENTITY,n); var l=Label3D.new(); l.text=str(v); l.font=font; l.font_size=180; l.outline_size=26; l.outline_modulate=Color(0,0,0,.55); l.pixel_size=r*(.0058 if v<100 else (.0046 if v<1000 else .0037)); l.position=Vector3(0,0,r*1.02); l.modulate=Color(1,.96,.88); l.no_depth_test=false; n.add_child(l); V.append({b=b,v=v,r=r,n=n,m=mi,l=l,born=st,pulse=pulse,pv=vel,hit=false})
func pickv()->int:
	var m=mini(5,maxi(1,int(log(best)/log(2))-2)); return int(pow(2,1+R.randi()%m)) if won<0 else 2
var nv=2
func tick(dt):
	hooks(); relax(cnt)
	for o in V:
		var x:Transform3D=P.body_get_state(o.b,PhysicsServer3D.BODY_STATE_TRANSFORM); o.p=x.origin; o.n.position=x.origin; o.m.basis=x.basis; var v=P.body_get_state(o.b,PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY); var d=(v-o.pv-Vector3(0,-9.81*dt,0)).length(); o.pv=v; if d>1.6: ev("tok" if style!="metal" else "clink",clampf(d/14,.04,.5),clampf(.42/o.r,.5,1.8),x.origin.x*.2)
		o.pulse*=exp(-9*dt); o.n.scale=Vector3.ONE*(1+o.pulse)
	for o in V:   # equal numbers pull each other
		if not o.has("p"): continue
		var bd=2.6; var bq=null
		for q in V:
			if q!=o and q.v==o.v and q.has("p"):
				var ds=o.p.distance_to(q.p)-o.r-q.r
				if ds<bd: bd=ds; bq=q
		if bq: P.body_apply_central_impulse(o.b,(bq.p-o.p).normalized()*pow(o.r,3)*60*dt*(16-4*bd))
	var done_=false
	for i in V.size():
		for j in range(i+1,V.size()):
			var a=V[i]; var c=V[j]
			if a.v==c.v and a.has("p") and c.has("p") and a.p.distance_to(c.p)<(a.r+c.r)*1.025 and st-maxf(a.born,c.born)>.07:
				var nv2=a.v*2; var p=(a.p+c.p)/2; p.x=clampf(p.x,-w/2+rad(nv2),w/2-rad(nv2)); p.y=maxf(p.y,rad(nv2))
				for o in [a,c]: P.free_rid(o.b); o.n.queue_free(); V.erase(o)
				make(nv2,p,Vector3(0,1.6,0),.28); var lg=log(nv2)/log(2); ev("note",.35+lg*.04,pow(2,[0,2,4,7,9][int(lg)%5]/12.0+int(lg)/5-1.2),p.x*.2,0); ev("pop",.25+.05*lg,clampf(1.7-lg*.1,.5,1.6),p.x*.2)
				for o in V:
					if not o.has("p"): continue
					var dd=o.p-p
					if dd.length()<1.6: P.body_apply_central_impulse(o.b,dd.normalized()*pow(o.r,3)*60*.8)
				if nv2>best: best=nv2; cnt.text=str(best); pop(cnt,1.5); shake+=.012*lg
				done_=true; break
		if done_: break
	prog=log(best)/log(goal)
	if best>=goal and won<0: won=vt; ev("cheer",.6); finish(2.8)
	next-=dt
	if next<.14 and holder.visible==false: nv=pickv(); aim=target(nv); holder.mesh=ball(rad(nv)); holder.material_override=matfor(nv); holder.visible=true
	holder.position.x=lerpf(holder.position.x,aim,1-exp(-22*dt))
	if next<0 and won<0:
		make(nv,Vector3(aim,hh+.9,0),Vector3(0,-5,0)); holder.visible=false; next=gap
		var hi=0.0
		for o in V: if o.has("p") and st-o.born>1.5: hi=maxf(hi,o.p.y)
		if hi>hh: next=1.2; big_clean()
	facts={goal=goal,best=best,seconds=int(vt)}
func big_clean(): # full: the smallest balls pop so the game can go on
	var m=V.map(func(o): return o.v).min()
	for o in V.duplicate():
		if o.v==m: P.free_rid(o.b); o.n.queue_free(); V.erase(o); ev("pop",.5,1.3)
func target(v:int)->float:
	var r=rad(v); var bx=R.randf_range(-w/2+r,w/2-r); var by=-1.0
	for o in V:
		if o.v==v and o.has("p"):
			var free=true
			for q in V:
				if q!=o and q.has("p") and q.p.y>o.p.y and absf(q.p.x-o.p.x)<(q.r+r)*.75: free=false
			if free and o.p.y>by: by=o.p.y; bx=o.p.x
	if by<0 and v>2: # no partner: keep big ones low, use the lowest place
		var bl=99.0
		for k in 15:
			var x=lerpf(-w/2+r,w/2-r,k/14.0); var t=0.0
			for q in V:
				if q.has("p") and absf(q.p.x-x)<q.r+r: t=maxf(t,q.p.y+sqrt(maxf(0,pow(q.r+r,2)-pow(q.p.x-x,2))))
			if t<bl: bl=t; bx=x
	return clampf(bx,-w/2+r,w/2-r)
