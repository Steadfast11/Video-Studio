extends "res://lab/base.gd"
# Marble race on a wall course. Sections are shuffled every time. Long videos run several heats and a final.
const NAMES=["Red","Orange","Yellow","Lime","Green","Teal","Sky","Blue","Purple","Pink","White","Black"]; const COL=[Color(.9,.12,.12),Color(.98,.48,.08),Color(.98,.82,.12),Color(.6,.88,.15),Color(.08,.55,.22),Color(.05,.65,.62),Color(.4,.78,.98),Color(.12,.25,.85),Color(.5,.2,.8),Color(.98,.5,.72),Color(.95,.95,.95),Color(.07,.07,.08)]
var sw; var n=10; var spin=[]; var fin=-60.0; var order=[]; var rows=[]; var camY=0.0; var started=false; var gate:RID; var gateN; var R0=.2; var wd=4.6; var pal; var who=[]; var res=[]; var heat=0; var heats=1; var pts={}; var stuck=[]; var y=0.0; var m1; var m2; var m3; var title:Label; var held=0.0; var bump=[]; var statics=[]; var nodes=[]; var slow=false
var first_at=-1.0
var last_leader=-1
var changes=0
var last_pass=-1.0
var finishes=[]
var second_gap=-1.0
var lead_changes=[]
var margins=[]
var recoveries=0
var table:Label
func build():
	var P_={toy=[Color(.55,.80,.95),Color(.98,.96,.9),Color(.98,.45,.3),Color(.2,.35,.75)],mint=[Color(.72,.9,.8),Color(.99,.98,.95),Color(.1,.45,.4),Color(.98,.7,.2)],wood=[Color(.93,.86,.74),Color(.86,.66,.42),Color(.45,.25,.14),Color(.8,.3,.2)],night=[Color(.04,.05,.12),Color(.13,.15,.28),Color(.2,.9,.8),Color(1,.3,.6)]}; pal=P_[cfg.get("palette","toy")]; n=int(cfg.get("n",10)); heats=int(cfg.get("heats",1))
	studio(pal[0],pal[0]*.9,Color(1,1,1),Color(1,.96,.9),2.4,.5,1.7,Vector3(-.45,.9,.8)); m1=mat(pal[1],.6); m2=mat(pal[2],.35,0,{clearcoat_enabled=true}); m3=mat(pal[3],.35,0,{clearcoat_enabled=true}); if pal[0].get_luminance()<.1: m2=glow(pal[2],1.2); m3=glow(pal[3],1.2)
	sw=swarm(ball(R0,40),shp("ball",R0),n*heats+2,tinted(.1,0,{clearcoat_enabled=true}),{snd="clink",thr=1.5,full=12.0,bo=.42,fr=.15,lock=true,floorY=-400.0,mass=.5}); who=range(12); for i in 11: var j=R.randi_range(i,11); var t=who[i]; who[i]=who[j]; who[j]=t
	who=who.slice(0,n); if tall: var pn=ColorRect.new(); hud.add_child(pn); pn.color=Color(0,0,0,.0); pn.position=Vector2(0,0); pn.size=Vector2(W,10)
	for i in n: rows.append(text("",48 if tall else 40,.0,Color.WHITE,30,HORIZONTAL_ALIGNMENT_LEFT,500)); pts[who[i]]=0
	var ink=Color.WHITE if pal[0].get_luminance()<.5 else Color(.1,.12,.2); title=text("",54,.125 if tall else .05,ink); hook(cfg.get("hook","Pick a colour. Who wins?"),.07 if tall else .11,ink,66,3.0); table=raw("",38,Vector2(.32,.22),ink)
	table.visible=not tall and heats>1
	start(); cam.fov=40
func st_(s,p,b=Basis.IDENTITY,m=null,bo=.35): statics.append(wall(s,p,b,null,.2,bo)); if m: nodes.append(put(rbox(s,minf(.08,minf(s.x,s.y)*.4)),m,p,b))
func peg(p,r,m,bo=.6): var b=Basis(Vector3.RIGHT,PI/2); statics.append(body(shp("cyl",Vector2(r,.9)),Transform3D(b,p),0,.1,bo)); nodes.append(put(cyl(r,.9,-1,40),m,p,b))
func wheel(p,L,arms,sp,m): 
	var b=P.body_create(); P.body_set_mode(b,1); P.body_set_space(b,space); P.body_set_param(b,PhysicsServer3D.BODY_PARAM_BOUNCE,.3); var N=Node3D.new(); root.add_child(N); N.position=p; nodes.append(N); for a in arms: var q=Basis(Vector3.BACK,a*PI/arms); P.body_add_shape(b,shp("box",Vector3(L*2,.16,.8)),Transform3D(q)); put(rbox(Vector3(L*2,.16,.8),.06),m,Vector3.ZERO,q,N)
	put(cyl(.2,.95),m1,Vector3.ZERO,Basis(Vector3.RIGHT,PI/2),N); spin.append({b=b,n=N,p=p,s=sp,a=R.randf()*3})
func course():
	y=0.0; var secs=["pegs","zig","wheels","funnel","bump","gates","steps"]; var L=int(cfg.get("sections",5)); var prev=""
	for k in L:
		var s=prev; while s==prev: s=secs[R.randi()%secs.size()]
		prev=s; match s:
			"pegs":
				for r in 7: for c in 6: if absf((c-2.5)*.92+(.46 if r%2 else 0.0))<wd/2-.2: peg(Vector3((c-2.5)*.92+(.46 if r%2 else 0.0),y-1-r*.8,0),.11,m2 if r%2 else m3)
				y-=6.8
			"zig":
				for r in 5: var sg=1 if r%2 else -1; st_(Vector3(wd*.80,.16,.9),Vector3(sg*wd*.10,y-1-r*1.35,0),Basis(Vector3.BACK,sg*.24),m2 if r%2 else m3,.15)
				y-=7.6
			"wheels":
				for r in 2: wheel(Vector3(-1.15,y-1.6-r*3.0,0),.95,2,1.9,m2); wheel(Vector3(1.15,y-1.6-r*3.0,0),.95,2,-2.3,m3)
				wheel(Vector3(0,y-3.1,0),.55,2,3.0,m2); y-=6.6
			"funnel":
				for q in [-1,1]: st_(Vector3(2.5,.16,.9),Vector3(q*1.42,y-1.6,0),Basis(Vector3.BACK,q*.62),m3,.2)
				peg(Vector3(0,y-3.6,0),.42,m2,.9); for q in [-1,1]: st_(Vector3(1.3,.16,.9),Vector3(q*1.75,y-4.9,0),Basis(Vector3.BACK,q*.5),m2)
				y-=6.0
			"bump":
				for q in [[-1.3,1.2,.5],[1.2,1.7,.55],[0,3.0,.65],[-1.5,4.3,.42],[1.5,4.2,.48],[0,5.4,.36]]: peg(Vector3(q[0],y-q[1],0),q[2],m2 if q[2]>.49 else m3,1.05)
				y-=6.6
			"gates":
				for r in 3: var g=R.randf_range(-1.3,1.3); var a=g-.42+wd/2; var b=wd/2-g-.42; st_(Vector3(a,.16,.9),Vector3(-wd/2+a/2,y-1.2-r*1.9,0),Basis(Vector3.BACK,-.09),m3,.2); st_(Vector3(b,.16,.9),Vector3(wd/2-b/2,y-1.2-r*1.9,0),Basis(Vector3.BACK,.09),m2,.2)
				y-=6.0
			"steps":
				var sg=1 if R.randf()<.5 else -1; for r in 8: st_(Vector3(.62,.16,.9),Vector3(sg*(-wd/2+.35+r*.475),y-1-r*.62,0),Basis(Vector3.BACK,-sg*.12),m2 if r%2 else m3,.5)
				y-=6.2
	fin=y-1.0; y-=9; nodes.append(put(box(Vector3(wd,-y+14,.2)),m1,Vector3(0,y/2+5,-.6))); wall_(Vector3(40,-y+60,.2),Vector3(0,y/2,-.52)); wall_(Vector3(40,-y+60,.2),Vector3(0,y/2,.52))
	for q in [-1,1]: wall_(Vector3(.3,-y+14,1.1),Vector3(q*(wd/2+.15),y/2+5,0)); nodes.append(put(rbox(Vector3(.3,-y+14,1.1),.1),m1,Vector3(q*(wd/2+.15),y/2+5,0)))
	wall_(Vector3(wd,.4,1),Vector3(0,y+.2,0)); nodes.append(put(box(Vector3(wd,.4,1)),m3,Vector3(0,y+.2,0)))
	for i in 18: for k in 2: nodes.append(put(box(Vector3(wd/18,.25,.02)),mat(Color.WHITE if (i+k)%2 else Color(.05,.05,.05),.6),Vector3(-wd/2+(i+.5)*wd/18,fin-k*.25,-.48)))
func wall_(s,p): statics.append(wall(s,p,Basis.IDENTITY,null,.1,.3))
func start():
	for r in statics: P.free_rid(r)
	for q in nodes: q.queue_free()
	for q in spin: P.free_rid(q.b)
	first_at=-1.0; last_leader=-1; last_pass=-1.0; changes=0; second_gap=-1.0
	Engine.time_scale=1.0
	statics=[]; nodes=[]; spin=[]; order=[]; started=false; held=0; slow=false; sw.clear(); heat+=1; course(); gate=wall(Vector3(wd,.2,1),Vector3(0,1.0,0)); gateN=put(box(Vector3(wd,.12,.9)),m2,Vector3(0,1.0,0)); camY=1.5; stuck=[]
	for i in n: var k=sw.add(Transform3D(Basis(),Vector3(-wd/2+.45+(i%5)*.9+R.randf_range(-.1,.1),1.5+(i/5)*.6,0)),Vector3.ZERO,Vector3.ZERO,COL[who[i]]); stuck.append(0.0)
	title.text="" if heats==1 else ("FINAL RACE" if heat==heats else "Race %d of %d"%[heat,heats]); if heat>1: title.modulate.a=1
func phys(dt): for q in spin: q.a+=q.s*dt; P.body_set_state(q.b,PhysicsServer3D.BODY_STATE_TRANSFORM,Transform3D(Basis(Vector3.BACK,q.a),q.p))
func tick(dt):
	hooks(); held+=dt; for q in spin: q.n.basis=Basis(Vector3.BACK,q.a)
	if not started and held>(1.25 if heat==1 else .95): started=true; P.free_rid(gate); gateN.visible=false; ev("horn",.5)
	var o0=sw.n-n; var L=[]; for i in n:
		var k=o0+i; var p=sw.pos[k]; if p.y<fin and not order.has(i): order.append(i)
		if order.size()==1 and first_at<0:
			first_at=vt
			finishes.append(snappedf(vt,.01))
			mark("win",NAMES[who[i]],1.0)
			ev("cheer",.45)
			banner(NAMES[who[i]].to_upper()+" WINS",COL[who[i]],"Heat "+str(heat) if heats>1 else "",1.45)
		if order.size()==2 and second_gap<0: second_gap=snappedf(vt-first_at,.01)
		L.append(i); stuck[i]=stuck[i]+dt if started and not order.has(i) and sw.pv[k].length()<.35 else 0.0; if stuck[i]>.7: P.body_set_state(sw.rid[k],PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY,Vector3(R.randf_range(-2.5,2.5),3,0)); stuck[i]=0; recoveries+=1
	L.sort_custom(func(a,b): return rank(a,o0)<rank(b,o0)); var lead=sw.pos[o0+L[0]].y
	if started and order.is_empty() and lead<0 and L[0]!=last_leader and vt-last_pass>.36:
		if last_leader>=0: changes+=1
		last_pass=vt; last_leader=L[0]
	for i in n: var r=L.find(i); var row=rows[i]; row.text=("%d  %s"%[r+1,NAMES[who[i]]]) if not tall or r<3 else ""; var c=COL[who[i]]; row.add_theme_color_override("font_color",c.lightened(.12) if c.get_luminance()>.04 else Color(.2,.2,.22)); row.add_theme_color_override("font_outline_color",Color(1,1,1,.95) if c.get_luminance()<.42 else Color(.08,.1,.18,.95)); row.add_theme_constant_override("outline_size",int(10*U)); var ty=Vector2((60+r*308)*U,.095*H) if tall else Vector2(70*U,(.14+r*.055)*H); row.position=row.position.lerp(ty,.2) if vt>.1 else ty; row.modulate.a=clampf((vt-2.6)*2,0,1)
	var tgt=maxf(lead-1.0,fin+.2) if order.size()<n else fin; camY=lerpf(camY,tgt,1-exp(-dt*3.2)); camT=Vector3(0,camY,0); camP=Vector3(sin(vt*.25)*1.6,camY+.65,13.5 if tall else 7.6)
	var near=order.size()==0 and lead<fin+1.6; Engine.time_scale=lerpf(Engine.time_scale,.35 if near else 1.0,.12); prog=(heat-1+clampf(lead/fin,0,1))/heats
	if endAt>=0 or first_at<0: return
	if vt-first_at<1.25: return
	res.append(NAMES[who[order[0]]])
	lead_changes.append(changes)
	margins.append(second_gap)
	# Score only confirmed finishes. Anyone still on the track gets no points.
	for r in order.size(): pts[who[order[r]]]+=n-r
	var leaders=who.duplicate()
	leaders.sort_custom(func(a,b): return pts[a]>pts[b] if pts[a]!=pts[b] else L.find(who.find(a))<L.find(who.find(b)))
	var board="POINTS\n"
	for i in mini(3,n): board+="\n%s   %d"%[NAMES[leaders[i]],pts[leaders[i]]]
	table.text=board
	if heat<heats:
		bt=0
		start()
		return
	var champion=NAMES[leaders[0]]
	if heats>1: banner(champion.to_upper()+" WINS",COL[leaders[0]],str(pts[leaders[0]])+" POINTS",2.0)
	facts={winner=champion,racers=who.map(func(q): return NAMES[q]),races=heats,winners=res,finishes=finishes,passes=lead_changes,margins=margins,recoveries=recoveries}
	finish(2.0 if heats>1 else .22)
func rank(i,o0): return float(order.find(i))-1e6 if order.has(i) else sw.pos[o0+i].y
