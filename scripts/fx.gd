class_name FX
extends Object
## Short-lived visual effects.

static var _m := {}

static func mat(id: String, col: Color, emit := 0.0, tex := true) -> StandardMaterial3D:
	if _m.has(id): return _m[id]
	var m := StandardMaterial3D.new(); m.albedo_color = col; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; m.vertex_color_use_as_albedo = true
	if emit > 0: m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; m.emission_enabled = true; m.emission = col; m.emission_energy_multiplier = emit
	if tex:
		var g := GradientTexture2D.new(); var gr := Gradient.new(); gr.set_color(0, Color.WHITE); gr.set_color(1, Color(1, 1, 1, 0)); g.gradient = gr; g.fill = GradientTexture2D.FILL_RADIAL; g.fill_from = Vector2(.5, .5); g.fill_to = Vector2(.5, 0); g.width = 64; g.height = 64; m.albedo_texture = g
	_m[id] = m; return m

static func burst(pos: Vector3, dir: Vector3, n: int, m: Material, size: float, speed: float, life: float, grav := -6.0, spread := 40.0, grow := false) -> void:
	if not is_instance_valid(G.level): return
	var p := CPUParticles3D.new(); var q := QuadMesh.new(); q.size = Vector2.ONE * size; q.material = m; p.mesh = q; p.amount = n; p.one_shot = true; p.explosiveness = .95; p.lifetime = life; p.direction = dir; p.spread = spread; p.initial_velocity_min = speed * .3; p.initial_velocity_max = speed; p.gravity = Vector3(0, grav, 0); p.damping_min = 1.0; p.damping_max = 3.0; p.scale_amount_min = .4; p.scale_amount_max = 1.2
	var c := Curve.new(); c.max_value = 3.0; c.add_point(Vector2(0, .5 if grow else 1.0)); c.add_point(Vector2(1, 2.4 if grow else .2)); p.scale_amount_curve = c
	var g := Gradient.new(); g.set_color(0, Color.WHITE); g.set_color(1, Color(1, 1, 1, 0)); p.color_ramp = g
	G.level.add_child(p); p.global_position = pos; p.emitting = true; p.get_tree().create_timer(life + .3).timeout.connect(p.queue_free)

static func impact(pos: Vector3, n: Vector3, surf: String) -> void:
	if surf == "flesh":
		burst(pos, n, 14, mat("blood", Color(.16, .01, .01, .9)), .05, 3.0, .5, -9.0, 45.0); burst(pos, n, 4, mat("mist", Color(.12, .02, .02, .35)), .18, .8, .5, -.5, 60, true); return
	burst(pos, n, 10, mat("dust", Color(.35, .33, .30, .30)), .14, 1.3, .9, -.4, 45.0, true); burst(pos, n, 8, mat("chip", Color(.2, .19, .17, 1)), .016, 4.0, .7, -9.0, 50.0)
	if surf == "metal": burst(pos, n, 12, mat("spark", Color(1, .7, .3), 5.0), .014, 6.0, .35, -9.0, 55.0)
	decal(pos, n, .10 if surf != "metal" else .06, Color(.02, .02, .02, .9))

static func decal(pos: Vector3, n: Vector3, size: float, col: Color, life := 40.0) -> void:
	var d := Decal.new(); d.size = Vector3(size, .12, size); d.texture_albedo = mat("dust", Color.WHITE).albedo_texture; d.modulate = col; d.upper_fade = .2; d.lower_fade = .2; d.cull_mask = 1; G.level.add_child(d); d.global_position = pos
	var up := n; var x := up.cross(Vector3.UP if absf(up.y) < .95 else Vector3.RIGHT).normalized(); d.global_basis = Basis(x, up, x.cross(up)).orthonormalized().scaled(Vector3.ONE); d.rotate_object_local(Vector3.UP, randf() * TAU); d.distance_fade_enabled = true; d.distance_fade_begin = 18.0
	d.get_tree().create_timer(life).timeout.connect(d.queue_free)

## A ring spreading on water: the only thing that gives away what moves under it.
static func ripple(pos: Vector3, big := 1.0) -> void:
	if not is_instance_valid(G.level) or DisplayServer.get_name() == "headless": return
	if not _m.has("ripple"):
		var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.roughness = .1; m.albedo_color = Color(.55, .62, .60, .5); var g := GradientTexture2D.new(); var gr := Gradient.new(); gr.offsets = PackedFloat32Array([0.0, .55, .72, .80, .88, 1.0]); gr.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, .06), Color(1, 1, 1, .9), Color(1, 1, 1, .1), Color(1, 1, 1, .5), Color(1, 1, 1, 0)]); g.gradient = gr; g.fill = GradientTexture2D.FILL_RADIAL; g.fill_from = Vector2(.5, .5); g.fill_to = Vector2(1, .5); g.width = 128; g.height = 128; m.albedo_texture = g; _m["ripple"] = m
	var q := MeshInstance3D.new(); var p := PlaneMesh.new(); p.size = Vector2.ONE; q.mesh = p; q.material_override = _m.ripple; q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; G.level.add_child(q); q.global_position = pos + Vector3.UP * .012; q.scale = Vector3.ONE * .3; var t := q.create_tween(); t.set_parallel(); t.tween_property(q, "scale", Vector3.ONE * 2.6 * big, 1.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE); t.tween_property(q, "transparency", 1.0, 1.6); t.chain().tween_callback(q.queue_free)

static func explosion(pos: Vector3, big := 1.0) -> void:
	burst(pos, Vector3.UP, 26, mat("fire", Color(1, .55, .18), 4.0), .9 * big, 7.0 * big, .5, 1.0, 180.0, true); burst(pos, Vector3.UP, 40, mat("smoke", Color(.12, .11, .10, .55)), 1.3 * big, 4.0 * big, 3.2, .3, 180.0, true); burst(pos, Vector3.UP, 40, mat("spark", Color(1, .7, .3), 5.0), .03, 14.0 * big, 1.1, -9.0, 180.0)
	var l := OmniLight3D.new(); l.light_color = Color(1, .7, .4); l.light_energy = 14 * big; l.omni_range = 16 * big; G.level.add_child(l); l.global_position = pos; var t := l.create_tween(); t.tween_property(l, "light_energy", 0.0, .5); t.tween_callback(l.queue_free)
	Snd.here("explosion", pos, 6.0, 1.0, 120.0, 14.0)
