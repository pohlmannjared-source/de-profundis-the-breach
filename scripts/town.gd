class_name Town
extends RefCounted
## The buried town: photographed brick and timber put on the modelled streets, and simple solid boxes to walk against.

static func surf(n: String, kind: int, tint := Color.WHITE) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://surf.gdshader"); m.set_shader_parameter("alb", load("res://tex/%s_a.png" % n)); m.set_shader_parameter("nrm", load("res://tex/%s_n.png" % n)); m.set_shader_parameter("noi", load("res://tex/noise.png")); m.set_shader_parameter("kind", kind); m.set_shader_parameter("tint", tint); m.set_shader_parameter("depth", 1.2)
	if kind != 2: m.set_shader_parameter("orh", load("res://tex/%s_orh.png" % n))
	return m

static func plain(col: Color, rough := .7, metal := 0.0, glow := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.albedo_color = col; m.roughness = rough; m.metallic = metal
	if glow > 0.0: m.emission_enabled = true; m.emission = col; m.emission_energy_multiplier = glow
	return m

static func cloth(col: Color) -> StandardMaterial3D:
	var m := plain(col, .95); m.normal_enabled = true; m.normal_texture = load("res://tex/fabric_n.png"); m.uv1_scale = Vector3(5, 5, 5); m.uv1_triplanar = true; m.metallic_specular = .15; return m
static func canvas() -> StandardMaterial3D:
	var m := cloth(Color(.17, .17, .11)); m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.uv1_scale = Vector3(1.6, 1.6, 1.6); return m

## Returns the materials, so the mission can switch the lamps.
static func dress(level: Node3D, shell: Node3D, file: String) -> Dictionary:
	var M := {"brick": surf("brick", 0), "ground": surf("ground", 1), "wood": surf("wood", 2, Color(.50, .39, .28)), "stone": surf("ground", 3, Color(.62, .60, .56)), "loose": surf("brick", 3, Color(.8, .78, .75)),
		"iron": plain(Color(.075, .058, .048), .62, .7), "cable": plain(Color(.022, .021, .020), .55), "bulbdead": plain(Color(.25, .23, .20), .12), "bulbon": plain(Color(1, .62, .28), .4, 0, 9.0), "bulboff": plain(Color(.25, .23, .20), .12),
		"black": plain(Color.BLACK, 1.0), "bulb_a": plain(Color(.25, .23, .20), .12), "bulb_b": plain(Color(.25, .23, .20), .12), "bulb_c": plain(Color(.25, .23, .20), .12), "water": plain(Color(.008, .012, .012), .04), "canvas": canvas(), "paint": plain(Color(.16, .17, .11), .6, .2), "sack": cloth(Color(.23, .20, .13)), "paper": plain(Color(.55, .50, .40), .9), "chalk": plain(Color(.62, .60, .55), 1.0)}
	M["mud"] = surf("ground", 4, Color(.72, .66, .55))
	for g in shell.find_children("*", "MeshInstance3D", true, false):
		for i in g.mesh.get_surface_count():
			var k := String(g.mesh.surface_get_material(i).resource_name).get_slice(".", 0); g.set_surface_override_material(i, M["loose"] if String(g.name) == "P_brick" else M.get(k, M["iron"]) if not (file == "hub" and k == "ground") else M["mud"])
		if "bulb" in String(g.name) or "chalk" in String(g.name): g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		g.visibility_range_end = 55.0
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/levels/%s.json" % file))
	for b in d.boxes:
		var o := StaticBody3D.new(); o.set_meta("surf", "rock"); o.set_meta("no_mantle", true); var c := CollisionShape3D.new(); var x := BoxShape3D.new(); x.size = LevelLoader.v3(b[1]); c.shape = x; o.add_child(c); o.position = LevelLoader.v3(b[0]); o.add_to_group("town_solid"); level.add_child(o)
	return M
