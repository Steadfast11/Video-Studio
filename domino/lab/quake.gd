extends "res://lab/base.gd"
# EARTHQUAKE TABLE. Towers with a different build stand on one shaking table. The shaking gets stronger. Which one falls last?
# The number on screen is the real peak acceleration of the table; the word next to it is the USGS intensity scale for that value.
const KD={   # name, sizes of one floor, blocks, colour
	jenga=["THIN BLOCKS","wood",Color(.86,.66,.4)],brick=["BRICKS","stone",Color(.66,.27,.17)],cubes=["BIG CUBES","stone",Color(.75,.76,.8)],pyramid=["PYRAMID","stone",Color(.90,.72,.42)],slabs=["GLASS SLABS","glass",Color(.6,.9,1,.4)],gold=["GOLD BARS","plate",Color(1,.75,.28)],cross=["CROSSED BEAMS","wood",Color(.45,.26,.15)]}
const MMI=[[.0,"NOT FELT"],[.039,"MODERATE"],[.092,"STRONG"],[.18,"VERY STRONG"],[.34,"SEVERE"],[.65,"VIOLENT"],[1.24,"EXTREME"]]
var TW=[]; var tb:RID; var tn:Node3D; var g_=0.0; var cnt:Label; var wd:Label; var ph=Vector2.ZERO; var x=Vector2.ZERO; var hz=1.6; var alive_=0; var won=-1.0; var order=[]; var dx=3.0; var lastw=""; var q0=0.0
func build():
	autoslow=true; dof=.06; face("Avenir Next Condensed",800); var lk=cfg.get("look","dusk"); if cfg.has("sky"): sky(cfg.sky,.9); env.fog_enabled=false; put(box(Vector3(400,.2,400)),texmat(cfg.get("ground","concrete_floor_worn_001"),.16),Vector3(0,-1.6,0))
	else: var C={dusk=[Color(.16,.10,.14),Color(1,.65,.45),Color(.6,.6,1)],white=[Color(.86,.87,.88),Color(1,1,1),Color(1,.95,.9)],deep=[Color(.02,.06,.09),Color(.5,.9,1),Color(1,.7,.4)]}[lk]; studio(C[0],C[0]*1.1+Color(.05,.05,.05),C[1],C[2],4.2,.7,1.9,Vector3(-.5,.9,.7)); put(box(Vector3(300,.2,300)),mat(C[0]*1.1,.5),Vector3(0,-1.6,0)); env.fog_enabled=true; env.fog_mode=1; env.fog_light_color=C[0]; env.fog_depth_begin=24; env.fog_depth_end=60
	var ids=cfg.ids; var n=ids.size(); dx=(7.8 if tall else 12.0)/n; var w=n*dx+.8; tb=P.body_create(); P.body_set_mode(tb,1); P.body_set_space(tb,space); P.body_add_shape(tb,shp("box",Vector3(w,.5,3.6)),Transform3D(Basis(),Vector3(0,-.25,0))); P.body_set_param(tb,PhysicsServer3D.BODY_PARAM_FRICTION,.8); tn=Node3D.new(); root.add_child(tn); put(rbox(Vector3(w,.5,3.6),.06),metal("steel"),Vector3(0,-.25,0),Basis.IDENTITY,tn); put(rbox(Vector3(w+.04,.12,3.64),.03),glow(Color(1,.55,.1),1.3),Vector3(0,-.12,0),Basis.IDENTITY,tn)
	for s in [-1,1]: for z in [-1,1]: put(cyl(.16,1.2),metal("chrome"),Vector3(s*(w/2-.5),-1.0,z*1.3))
	body(shp("box",Vector3(400,1,400)),Transform3D(Basis(),Vector3(0,-2.0,0)),0,.7,.1)
	for i in n: tower_(i,ids[i],(i-(n-1)/2.0)*dx)
	alive_=n; cnt=raw("0.00 g",150,Vector2(0,.06 if tall else .03),Color(1,.86,.3)); wd=raw("",54,Vector2(0,.142 if tall else .19),Color.WHITE); hook(cfg.get("hook","WHICH ONE FALLS LAST?"),.185 if tall else .25,Color.WHITE,78,2.8); cam.fov=44 if tall else 36; camT=Vector3(0,3.2 if tall else 2.6,0); camP=Vector3(1.5,3.8,19.5 if tall else 16.5)
func tower_(i,id,cx):
	var k=KD[id]; var B=[]; var y=0.0; var Ht=float(cfg.get("height",6.0)); var w=dx*.52; var lv=0
	var m=glass(k[2],.4) if k[2].a<1 else (metal("gold") if id=="gold" else tinted(.75 if k[1]!="stone" else .85)); var sz={};
	match id:
		"jenga": while y<Ht: for a in 3: B.append([Vector3(w/3*.96,.3,w*.96) if lv%2 else Vector3(w*.96,.3,w/3*.96),Vector3((a-1)*w/3 if lv%2 else 0.0,y+.15,0.0 if lv%2 else (a-1)*w/3)]); if a==2: y+=.3; lv+=1
		"cross": while y<Ht: for a in 2: B.append([Vector3(.28,.32,w) if lv%2 else Vector3(w,.32,.28),Vector3((a-.5)*(w-.28) if lv%2 else 0.0,y+.16,0.0 if lv%2 else (a-.5)*(w-.28))]); if a==1: y+=.32; lv+=1
		"brick": while y<Ht: for a in 2: for b in 2: B.append([Vector3(w/2*.97,.26,w/2*.97) if true else Vector3.ONE,Vector3((a-.5)*w/2+(.06 if lv%2 else -.06),y+.13,(b-.5)*w/2)]); if a==1 and b==1: y+=.26; lv+=1
		"cubes": while y<Ht: B.append([Vector3(w*.8,w*.8,w*.8),Vector3(R.randf_range(-.03,.03),y+w*.4,R.randf_range(-.03,.03))]); y+=w*.8
		"slabs": while y<Ht: B.append([Vector3(w*.95,.22,w*.95),Vector3(R.randf_range(-.03,.03),y+.11,R.randf_range(-.03,.03))]); y+=.22
		"gold": while y<Ht: for a in 2: B.append([Vector3(w*.47,.28,w*.95) if lv%2 else Vector3(w*.95,.28,w*.47),Vector3((a-.5)*w*.48 if lv%2 else 0.0,y+.14,0.0 if lv%2 else (a-.5)*w*.48)]); if a==1: y+=.28; lv+=1
		"pyramid": while y<Ht: var ww=w*lerpf(1.35,.25,y/Ht); B.append([Vector3(ww,.34,ww),Vector3(0,y+.17,0)]); y+=.34
	var L=[]
	for q in B: var s=q[0]; var p=q[1]+Vector3(cx,0,0); var c=k[2].darkened(R.randf()*.25) if k[2].a==1 else k[2]; var mm=m if k[2].a<1 or id=="gold" else mat(c,.8); var b=body(shp("box",s),Transform3D(Basis(),p),2,.55,.03,s.x*s.y*s.z*8.0); L.append({b=b,n=put(rbox(s,.025),mm,p),p0=p-Vector3(cx,0,0),pv=Vector3.ZERO})
	var lb=text(k[0],42 if tall else 40,0,Color.WHITE,0,HORIZONTAL_ALIGNMENT_CENTER,340); TW.append({id=id,L=L,x=cx,ok=true,l=lb,name=k[0],snd=k[1],h=y})
func phys(dt):
	if vt<1.2: return
	var a=g_*9.81; ph.x+=TAU*hz*dt; ph.y+=TAU*hz*.73*dt; var am=a/pow(TAU*hz,2); x=Vector2(sin(ph.x)*am,sin(ph.y)*am*.55); P.body_set_state(tb,PhysicsServer3D.BODY_STATE_TRANSFORM,Transform3D(Basis(),Vector3(x.x,0,x.y)))
func tick(dt):
	hooks(); relax(cnt); tn.position=Vector3(x.x,0,x.y); if won<0 and vt>1.2: g_=minf(2.2,.03*exp((vt-1.2)*float(cfg.get("rate",.145)))); hz=1.9-.55*clampf(g_,0,1)
	cnt.text="%.2f g"%g_; var w=""; for q in MMI: if g_>=q[0]: w=q[1]
	wd.modulate.a=clampf((vt-2.7)*3,0,1); wd.text=w; if w!=lastw: if vt>1.5: pop(cnt,1.25); ev("boom",.2+.1*g_,.7); mark("step",w,.4)
	lastw=w; if vt>1.2: shake=maxf(shake,g_*.022); q0-=dt
	if q0<0 and g_>.05: q0=.22; ev("boom",clampf(g_*.28,.02,.35),R.randf_range(.45,.6),0,.1)
	for t in TW:
		var moved=0
		for b in t.L:
			var tr=P.body_get_state(b.b,PhysicsServer3D.BODY_STATE_TRANSFORM); b.n.transform=tr; var v=P.body_get_state(b.b,PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY); var d=(v-b.pv).length(); b.pv=v; if d>1.6: ev(t.snd,clampf(d/12,.05,.7),R.randf_range(.75,1.15),t.x*.12)
			if tr.origin.y<b.p0.y-.5: moved+=1
		if t.ok and moved>=maxi(2,int(t.L.size()*.22)):
			if alive_>1: t.ok=false; alive_-=1; order.append([t.name,snappedf(g_,.01)]); t.l.text="%s\nFELL AT %.2f g"%[t.name,g_]; t.l.modulate=Color(1,.35,.28); banner(t.name+" FALLS",Color(1,.4,.25),"",1.4); ev("boom",.8,.8); ev("aww",.2,1,0,2); shake+=.12; fk=4.0; slowmo=.8; mark("out",t.name,1.0)
		var sp=cam.unproject_position(Vector3(t.x,-.95,1.8)); t.l.position=Vector2(sp.x-170*U,sp.y)
	if alive_==1 and won<0: won=vt; var w_=TW.filter(func(q): return q.ok)[0]; w_.l.modulate=Color(.4,1,.55); banner(w_.name+" WINS",Color(.4,1,.55),"still standing at %.2f g"%g_,99.0); ev("cheer",.7); facts={winner=w_.name,order=order,g=snappedf(g_,.01),towers=TW.map(func(q): return q.name)}; mark("win",w_.name,1.0); finish(3.4)
	if won>0: g_=maxf(0,g_-dt*1.2)
	prog=float(TW.size()-alive_)/(TW.size()-1); var a=sin(vt*.22)*.28; var ds=19.5 if tall else 16.5; camP=Vector3(sin(a)*ds,3.8,cos(a)*ds)
	if vt>70 and won<0: facts={winner="",order=order,g=snappedf(g_,.01),towers=TW.map(func(q): return q.name)}; won=vt; finish(1.0)
