extends Node
func _ready():
	get_tree().auto_accept_quit=false; DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS,true); DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true); DisplayServer.window_set_position(Vector2i(0,4000))   # the small window must not be in the way, and nobody can close it by accident in the middle of a render
	var c=JSON.parse_string(FileAccess.get_file_as_string(OS.get_environment("CHAIN"))); var s=load("res://lab/%s.gd"%c.type)
	if s==null or not s.can_instantiate(): push_error("bad script"); get_tree().quit(1); return
	var n=s.new(); n.cfg=c; add_child(n)
