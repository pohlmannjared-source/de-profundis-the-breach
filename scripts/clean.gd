class_name Clean
## The station is looked after: the same models as below, but painted, washed and dry. Only the hub and the
## training wing use this. Works on copies, so nothing in the mine changes.
static var _done := {}
const PAINTED := {"concrete": [.94, Color(.50, .51, .50)], "ceil": [.97, Color(.74, .75, .74)], "plaster": [.9, Color(.70, .70, .68)]}

static func apply(root: Node) -> void:
	for n in root.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = n; if mi.mesh == null: continue
		if mi.material_override: mi.material_override = tidy(mi.material_override); continue
		for i in mi.mesh.get_surface_count():
			var was := mi.get_active_material(i); var now := tidy(was)
			if now != was: mi.set_surface_override_material(i, now)
	for o in root.find_children("*", "OperatorModel", true, false): # and clean overalls on the people who work here
		if o.mats.has("opsuit"): o.mats.opsuit.set_shader_parameter("dirt", .06)

static func tidy(m: Material) -> Material:
	var s := m as ShaderMaterial; if s == null or s.shader == null or s.has_meta("tidy"): return m
	var kind := s.shader.resource_path.get_file(); var id := s.resource_name if s.resource_name != "" else str(s.get_instance_id())
	if not kind in ["worn.gdshader", "surface.gdshader", "cloth.gdshader", "tread.gdshader"] or id in ["rock", "brood", "bone", "slime"] or id.begins_with("op"): return m
	if s.shader.resource_path.contains("::"): return m
	if _done.has(id): return _done[id]
	var c: ShaderMaterial = s.duplicate(); c.set_meta("tidy", true); _done[id] = c
	match kind:
		"worn.gdshader":
			c.set_shader_parameter("clean", 1.0); c.set_shader_parameter("rust", 0.0); c.set_shader_parameter("grime", .07); c.set_shader_parameter("bump", .25)
			c.set_shader_parameter("wear", minf(_f(s, "wear", 1.0), .10))
			if id == "rusty": c.set_shader_parameter("paint", Color(.34, .37, .39)); c.set_shader_parameter("rough", .48); c.set_shader_parameter("metal", 0.0)
		"surface.gdshader":
			if s.get_shader_parameter("ground") == true: _done[id] = m; return m
			c.set_shader_parameter("clean", 1.0); c.set_shader_parameter("wet", 0.0); c.set_shader_parameter("bump", _f(s, "bump", 1.0) * .22)
			if PAINTED.has(id): c.set_shader_parameter("paint_amt", PAINTED[id][0]); c.set_shader_parameter("paint", PAINTED[id][1])
		"tread.gdshader": c.set_shader_parameter("clean", 1.0)
		"cloth.gdshader": c.set_shader_parameter("dirt", .08)
	return c

static func _f(s: ShaderMaterial, p: String, d: float) -> float: var v: Variant = s.get_shader_parameter(p); return float(v) if v != null else d
