extends Node
func _ready():
	for q in ["shots", "reach", "bot"]: if load("res://tools/%s.gd" % q) == null: print("BAD ", q)
	for f in DirAccess.get_files_at("res://scripts"):
		if f.ends_with(".gd"):
			var s = load("res://scripts/" + f)
			if s == null or not s.can_instantiate(): print("BAD ", f)
	get_tree().quit()
