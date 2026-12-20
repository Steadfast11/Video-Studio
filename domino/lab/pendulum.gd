extends "res://lab/base.gd"
# Pendulum wave. Exact physics: ball i swings N0+i times in one loop, so the end meets the start.
var n=18; var T=44.0; var N0=24; var balls=[]; var strs=[]; var L=[]; var last=[]; var amp=.42; var top=7.2; var sp=.52; var view=0
func build():
	var pal={ember=[Color(.012,.01,.012),Color(.05,.035,.03),Color(1,.62,.3),Color(1,.25,.12)],ice=[Color(.005,.012,.02),Color(.03,.05,.07),Color(.5,.8,1),Color(.75,.9,1)],cream=[Color(.86,.82,.75),Color(.75,.7,.64),Color(1,.95,.88),Color(1,.8,.65)],forest=[Color(.03,.07,.055),Color(.06,.12,.1),Color(.8,1,.75),Color(1,.8,.4)]}[cfg.get("palette","ember")]
	n=int(cfg.get("n",18)); T=float(cfg.get("loop",44)); N0=int(cfg.get("n0",24)); view=int(cfg.get("view",0)); studio(pal[0],pal[1],pal[2],pal[3],7,.7,1.2,Vector3(-.3,1,.5)); env.ssr_enabled=true; env.ssr_max_steps=96; env.fog_enabled=true; env.fog_mode=Environment.FOG_MODE_DEPTH; env.fog_light_color=pal[0]; env.fog_depth_begin=14; env.fog_depth_end=34; env.fog_sky_affect=0
	var fl=mat(pal[0]*.8,.14,.1,{metallic_specular=.7}); put(box(Vector3(200,.1,200)),fl,Vector3(0,-.05,0)); var mt=cfg.get("ball","chrome"); var fr=metal("black") if pal[0].get_luminance()<.3 else metal("steel")
	for sx in [-1,1]: put(cyl(.07,top),fr,Vector3(0,top/2,sx*(n*sp/2+.5)))
	put(cyl(.06,n*sp+1.1),fr,Vector3(0,top,0),Basis(Vector3.RIGHT,PI/2)); var sm=mat(Color(.75,.75,.75),.5)
	for i in n:
		var per=T/float(N0+i); var l=9.81*pow(per/TAU,2); L.append(l*cfg.get("stretch",4.6)); last.append(1.0); var m=metal(mt) if METAL.has(mt) else (glow(hsv(i,n,.8,1),1.6) if mt=="neon" else mat(hsv(i,n,.72,.95),.12,0,{clearcoat_enabled=true}))
		balls.append(put(ball(.215),m)); strs.append([put(cyl(.008,1,-1,8),sm),put(cyl(.008,1,-1,8),sm)])
	hook(cfg.get("hook","Watch until they line up again"),.13,Color.WHITE if pal[0].get_luminance()<.4 else Color(.15,.12,.1))
	facts={balls=n,loop=T,swings=N0}
func tick(_dt):
	hooks(); prog=vt/T
	for i in n:
		var per=T/float(N0+i); var c=cos(TAU*vt/per); var a=amp*c; var z=(i-(n-1)/2.0)*sp; var p=Vector3(sin(a)*L[i],top-cos(a)*L[i],z); balls[i].position=p
		for q in 2:
			var o=Vector3(0,top,z+(q-.5)*.36); var d=p-o; var y=d.normalized(); var x=y.cross(Vector3.BACK).normalized(); strs[i][q].transform=Transform3D(Basis(x,y*d.length(),x.cross(y)),(p+o)/2)
		if signf(c)!=last[i]:
			last[i]=signf(c); var sc=[0,2,4,7,9]; ev("note",.20,pow(2,(sc[i%5]+12*(i/5)-14)/12.0),(i-(n-1)/2.0)/n*1.2,0)
	var k=vt/T*TAU; var dist=14.5 if tall else 13.5; var az=([.42+.16*sin(k),-.30+.2*sin(k),.1+.14*sin(k)] if tall else [.8+.4*sin(k),1.35+.25*sin(k),.3+.3*sin(k)])[view]; var hh=[4.6+1.4*sin(k),3.0,9.0+1.5*sin(k)][view]; camT=Vector3(0,4.3 if tall else 4.0,0); camP=Vector3(sin(az)*dist,hh,cos(az)*dist); cam.fov=46 if tall else 40
	if vt>=T-.5/fps: finish(0)
