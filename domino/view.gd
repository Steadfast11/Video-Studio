extends Node3D
# contact sheet of all models, each scaled to height 1
func box(n:Node, t:Transform3D, b:Array):
	if n is Node3D: t = t * n.transform
	if n is MeshInstance3D and n.mesh: 
		var a = t * n.get_aabb(); b[0] = a if b[0]==null else b[0].merge(a)
	for c in n.get_children(): box(c,t,b)
func _ready():
	var files=[]
	for f in DirAccess.get_files_at("res://assets/ov"): if f.ends_with(".glb"): files.append("res://assets/ov/"+f)
	for d in DirAccess.get_directories_at("res://assets/ph"): files.append("res://assets/ph/%s/%s.gltf"%[d,d])
	if OS.has_environment("ONLY"): var ks=OS.get_environment("ONLY").split(","); files=files.filter(func(f): return f.get_file().get_basename() in ks)
	var i=0
	for f in files:
		var s=load(f).instantiate(); var b=[null]; box(s,Transform3D.IDENTITY,b); var a:AABB=b[0]
		print(f.get_file()," ",a.size.snapped(Vector3.ONE*.001)," at ",a.position.snapped(Vector3.ONE*.001))
		var h=Node3D.new(); add_child(h); h.add_child(s); var k=1.0/max(a.size.y,max(a.size.x,a.size.z)); h.scale=Vector3.ONE*k
		s.position-=a.get_center()-Vector3(0,a.size.y/2,0); h.position=Vector3((i%8)*1.25,-(i/8)*1.35,0); h.rotation.y=-.5; i+=1
	var c=Camera3D.new(); add_child(c); c.projection=Camera3D.PROJECTION_ORTHOGONAL; c.size=6.9; c.position=Vector3(4.4,-2.6+.5,10)
	var l=DirectionalLight3D.new(); add_child(l); l.rotation=Vector3(-.7,-.5,0); l.light_energy=1.5
	var e=Environment.new(); e.background_mode=Environment.BG_COLOR; e.background_color=Color(.5,.5,.55); e.ambient_light_color=Color.WHITE; e.ambient_light_energy=.6; e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR; var w=WorldEnvironment.new(); w.environment=e; add_child(w)
	for q in 6: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OS.get_environment("OUT")); get_tree().quit()
