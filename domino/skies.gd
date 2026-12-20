extends SceneTree
func _init():
	var o={}
	for f in DirAccess.get_files_at("res://assets/hdri"):
		if not f.ends_with(".exr"): continue
		var im=Image.load_from_file(ProjectSettings.globalize_path("res://assets/hdri/"+f)); if im.is_compressed(): im.decompress()
		var W=im.get_width();var H=im.get_height();var best=-1.0;var b=Vector2i.ZERO;var hor=Vector3.ZERO;var n=0;var mean=0.0;var mn=0
		for y in range(0,H/2,4): for x in range(0,W,4):
			var c=im.get_pixel(x,y);var l=c.r+c.g+c.b; mean+=min(l/3,4.0);mn+=1
			if l>best: best=l;b=Vector2i(x,y)
			if y>H*.48: hor+=Vector3(c.r,c.g,c.b);n+=1
		hor/=n; o[f.get_basename()]={u=float(b.x)/W,el=90.0-180.0*b.y/H,peak=best,mean=mean/mn,horizon=[hor.x,hor.y,hor.z]}; print(f," ",o[f.get_basename()])
	var w=FileAccess.open("res://skies.json",FileAccess.WRITE);w.store_string(JSON.stringify(o," "));w.close();quit()
