extends "res://lab/base.gd"
# A coloured block, cut slice by slice. Each slice falls apart into small cubes.
var sw; var nx=9; var ny=9; var nz=22; var c=.2; var grid=[]; var blade; var k=0; var t=.5; var phase=0; var by=3.4; var cube; var block:MultiMesh; var cols=[]; var bb:RID; var per=1.45; var bz=0.0; var sn="soft"
func colf(x,y,z)->Color:
	var h=cfg.get("hue",.9); var u=float(y)/ny; var d=Vector2(x-(nx-1)/2.0,y-(ny-1)/2.0).length()/(nx*.5); match cfg.get("pattern","layers"):
		"layers": return Color.from_hsv(fmod(h+int(y/3)*.09,1),.45+.12*int(y/3),.98)
		"core": return Color(.98,.96,.92) if d>.78 else (Color.from_hsv(h,.65,.95) if d>.4 else Color.from_hsv(fmod(h+.5,1),.6,.95))
		"rainbow": return Color.from_hsv(fmod(h+float(z)/nz,1),.55,.98)
		"check": return Color.from_hsv(h,.6,.95) if (x/3+y/3+z/3)%2 else Color(.98,.95,.9)
		"marble": return Color.from_hsv(fmod(h+.12*sin(x*.7+z*.5)+.1*sin(y*.9-z*.3),1),.5,.97)
	return Color.WHITE
func build():
	var h=cfg.get("hue",.9); var bg=Color.from_hsv(fmod(h+.45,1),.28,.86) if cfg.get("bg","pastel")=="pastel" else Color.from_hsv(h,.5,.12); studio(bg,bg*.8,Color(1,1,1),Color(1,.95,.9),2.6,.6,1.7,Vector3(-.6,1,.35)); env.fog_enabled=true; env.fog_mode=1; env.fog_light_color=bg; env.fog_depth_begin=12; env.fog_depth_end=24; put(box(Vector3(200,.2,200)),mat(bg,.75),Vector3(0,-6.1,0)); body(shp("box",Vector3(200,2,200)),Transform3D(Basis(),Vector3(0,-7,0)),0,.7,.05)
	var bd=cfg.get("board","wood"); put(rbox(Vector3(nx*c+.9,.24,nz*c+1.7),.05),texmat("wood_table_001",.5,Color(1.5,1.3,1.1)) if bd=="wood" else metal("steel"),Vector3(0,.12,.55)); body(shp("box",Vector3(nx*c+.9,.24,nz*c+1.7)),Transform3D(Basis(),Vector3(0,.12,.55)),0,.6,.05)
	nz=int(cfg.get("slices",24)); var gm=cfg.get("gem",false); var m=tinted(.35 if not gm else .03,0,{subsurf_scatter_enabled=not gm,subsurf_scatter_strength=.5,clearcoat_enabled=gm}); cube=rbox(Vector3.ONE*c*.985,c*.09); block=field(cube,nx*ny*nz,m); sn="soft" if not gm else "glass"
	sw=swarm(cube,shp("box",Vector3.ONE*c*.96),nx*ny*nz,m,{snd=sn,thr=.9,full=9.0,fr=.5,bo=.04,mass=.3,pitch=1.0}); for z in nz: for y in ny: for x in nx: var i=(z*ny+y)*nx+x; cols.append(colf(x,y,z)); block.set_instance_transform(i,Transform3D(Basis(),pos_(x,y,z))); block.set_instance_color(i,cols[i])
	var bm=SurfaceTool.new(); bm.begin(Mesh.PRIMITIVE_TRIANGLES); var w=nx*c/2+.5; var v=[Vector3(-w,0,0),Vector3(w,0,0),Vector3(-w,.25,.02),Vector3(w,.25,.02),Vector3(-w,1.5,.02),Vector3(w,1.5,.02),Vector3(-w,.25,-.02),Vector3(w,.25,-.02),Vector3(-w,1.5,-.02),Vector3(w,1.5,-.02)]; for f in [[0,2,3,0,3,1],[2,4,5,2,5,3],[0,1,7,0,7,6],[6,7,9,6,9,8],[4,8,9,4,9,5]]: for e in f: bm.add_vertex(v[e])
	bm.generate_normals(); var bmt=metal("chrome"); bmt.cull_mode=BaseMaterial3D.CULL_DISABLED; bmt.roughness=.22; bmt.albedo_color=Color(.7,.72,.76); blade=put(bm.commit(),bmt); put(rbox(Vector3(w*2+.3,.34,.26),.08),mat(Color(.1,.1,.11),.4) if bd!="wood" else texmat("wood_table_001",1.2,Color(.8,.5,.35)),Vector3(0,1.6,0),Basis.IDENTITY,blade)
	per=float(cfg.get("pace",1.45)); bz=pos_(0,0,nz-1).z-c/2; hook(cfg.get("hook","Wait for the last slice"),.12,Color.WHITE if bg.v<.5 else Color(.15,.12,.16),66,2.6); bb=body(shp("box",Vector3(nx*c,ny*c,nz*c)),Transform3D(Basis(),Vector3(0,.24+ny*c/2,0)),0,.5,.02); cam.fov=34; facts={cubes=nx*ny*nz,slices=nz,pattern=cfg.get("pattern","layers")}
func pos_(x,y,z): return Vector3((x-(nx-1)/2.0)*c,.24+(y+.5)*c,(z-(nz-1)/2.0)*c)
func tick(dt):
	hooks(); t-=dt; var top=.24+ny*c+.35; prog=float(k)/nz; var want=pos_(0,0,nz-1-k).z-c/2
	if phase==0: bz=lerpf(bz,want,1-exp(-dt*14)); by=lerpf(by,top,1-exp(-dt*12))
	if phase==0:
		if t<0 and k<nz: phase=1; bz=want; by=top; ev("whoosh",.12,1.5)
	elif phase==1:
		by-=dt*(5.2 if k<nz-1 else 1.3); if R.randf()<.5: ev(sn,.25,R.randf_range(.55,.75),0,.04)
		if by<.27:
			by=.25; phase=2; t=.12; ev("tok",.5,.7); shake+=.012; P.free_rid(bb); var d=(nz-k-1)*c; if d>0: bb=body(shp("box",Vector3(nx*c,ny*c,d)),Transform3D(Basis(),Vector3(0,.24+ny*c/2,-nz*c/2+d/2)),0,.5,.02)
			var z=nz-1-k; for y in ny: for x in nx: var i=(z*ny+y)*nx+x; block.set_instance_transform(i,Transform3D(Basis().scaled(Vector3.ONE*.001),Vector3(0,900,0))); sw.add(Transform3D(Basis(),pos_(x,y,z)),Vector3(R.randfn()*.1,0,.45+y*.2+R.randf()*.2),Vector3(.3+y*.12,0,R.randfn()*.4),cols[i])
			k+=1
	elif t<0: phase=0; t=per-.75-maxf(0,k-4)*.012; if k>=nz: t=99; finish(2.4)
	blade.position=Vector3(0,by,bz); var q=sin(vt*.22)*.35+.75; var zc=lerpf(nz*c*.28,-nz*c*.12,prog); camT=Vector3(0,1.05,zc+.5); var ds=10.2 if tall else 7.6; camP=camT+Vector3(sin(q)*ds*.8,ds*.42,cos(q)*ds*.85)
