class_name Sewer
extends Node3D
## The storm sewer behind a sluice gate. It stands full to the crown until the gate goes up, then empties itself into the level,
## and never quite stops running. Nobody can follow it in: there are bars across the mouth.

const LONG := 14.0
const FULL := 2.62             ## how deep it stands against the closed gate
const TAKES := 17.0            ## as long as the rooms take to rise or fall

var leaf: MeshInstance3D
var y0 := 0.0
var q := 1.0                   ## which way is in, along x
var rest := .24                ## what goes on running afterwards
var run := .3
var level: Callable            ## the water it comes down into, as a height in the world
var t := -1.0
var head := FULL
var mt: ShaderMaterial
var spray: CPUParticles3D
var weep: CPUParticles3D
var mist: CPUParticles3D
var hiss: AudioStreamPlayer3D
var loud: AudioStreamPlayer3D
var gone := false

static func behind(lv: LevelBase, gate: Node3D, in_: float, run_: float, spread: float, rest_: float, lvl: Callable) -> Sewer:
	var s := Sewer.new(); s.q = in_; s.run = run_; s.rest = rest_; s.level = lvl; s.leaf = gate.find_children("Gate", "MeshInstance3D", true, false)[0]; lv.add_child(s); s.global_position = gate.global_position; s._make(spread); return s

func _path(s: float) -> Array: ## the same line the brickwork follows, measured from the leaf: a point on it, and the way across
	var m := s - .58
	if m <= 8.0: return [Vector3(q * s, 0, 0), Vector3(0, 0, 1)]
	var a := (m - 8.0) / 5.0; return [Vector3(q * (.58 + 8.0 + 5.0 * sin(a)), 0, -5.0 * (1.0 - cos(a))), Vector3(sin(a) * q, 0, cos(a))]

func _make(spread: float) -> void:
	y0 = leaf.position.y; var v := PackedVector3Array(); var n := PackedVector3Array(); var u := PackedVector2Array(); var u2 := PackedVector2Array(); var ix := PackedInt32Array(); var row := []; var cross := [[-1.0, 0.0]]
	for i in 13: cross.append([-1.0 + i / 6.0, 1.0])
	cross.append([1.0, 0.0]); var steps := []
	for i in 49: var k := 1.0 - i / 48.0; steps.append([0.0, k * k * LONG * .5 + k * LONG * .5])
	for i in 33: steps.append([1.0, i / 32.0])
	for i in 25: steps.append([2.0, i / 24.0])
	for s in steps:
		var c: Array = _path(s[1]) if s[0] == 0.0 else [Vector3.ZERO, Vector3(0, 0, 1)]
		for x in cross: v.append(Vector3(c[0].x, -s[1], c[0].z) if s[0] == 0.0 else Vector3.ZERO); n.append(c[1]); u.append(Vector2(x[0], x[1])); u2.append(Vector2(s[0], s[1]))
	var w := cross.size()
	for i in steps.size() - 1:
		for j in w - 1: var a := i * w + j; ix.append_array([a, a + 1, a + w, a + 1, a + w + 1, a + w])
	var arr := []; arr.resize(Mesh.ARRAY_MAX); arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_NORMAL] = n; arr[Mesh.ARRAY_TEX_UV] = u; arr[Mesh.ARRAY_TEX_UV2] = u2; arr[Mesh.ARRAY_INDEX] = ix; var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi := MeshInstance3D.new(); mi.mesh = am; mt = ShaderMaterial.new(); mt.shader = load("res://shaders/torrent.gdshader"); mt.set_shader_parameter("water_n", load("res://assets/textures/water_n.png")); mi.material_override = mt; mi.custom_aabb = AABB(Vector3(-20, -4, -8), Vector3(40, 8, 16)); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.visibility_range_end = 45.0; add_child(mi)
	mt.set_shader_parameter("run", run); mt.set_shader_parameter("w1", spread); mt.set_shader_parameter("side", -q)
	var b := StaticBody3D.new(); b.set_meta("surf", "metal"); b.set_meta("no_mantle", true); var c := CollisionShape3D.new(); var bx := BoxShape3D.new(); bx.size = Vector3(2.40, 3.0, .14); c.shape = bx; c.position.y = 1.5; b.add_child(c); leaf.add_child(b)
	weep = _drops(46, .010, Color(.75, .78, .70, .75), .45); weep.emission_box_extents = Vector3(.02, .02, 1.12); weep.position = Vector3(-q * .06, .07, 0); weep.initial_velocity_min = .8; weep.initial_velocity_max = 2.6; weep.emitting = true
	spray = _drops(150, .045, Color(.80, .83, .76, .55), .55); mist = _drops(60, .8, Color(.60, .64, .58, .022), 1.7); mist.gravity = Vector3(0, -.25, 0); mist.spread = 70.0
	hiss = Snd.loop3d("water", self, -11, 13, 2.2); _flow()

func _drops(k: int, size: float, col: Color, life: float) -> CPUParticles3D:
	var p := CPUParticles3D.new(); p.emitting = false; p.amount = k; p.lifetime = life; var m := QuadMesh.new(); m.size = Vector2.ONE * size; m.material = FX.mat("sewer%d" % k, col); (m.material as StandardMaterial3D).roughness = .4; p.mesh = m; p.local_coords = false; p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; p.direction = Vector3(-q, .25, 0); p.spread = 24.0; p.gravity = Vector3(0, -9, 0); p.scale_amount_min = .4; p.scale_amount_max = 1.3; p.visibility_range_end = 40.0
	var g := Gradient.new(); g.set_color(0, Color.WHITE); g.set_color(1, Color(1, 1, 1, 0)); p.color_ramp = g; add_child(p); return p

func let_go(quick: bool) -> void: ## everywhere: the gate is on its way up
	if gone: return
	gone = true; t = TAKES if quick else 0.0; weep.emitting = false; if is_instance_valid(hiss): hiss.volume_db = -7
	if not quick: loud = Snd.loop3d("rush", self, 6, 60, 8)
	_flow()

func strength() -> float: return clampf((head - rest) / (FULL - rest), 0.0, 1.0) if gone else 0.0
func _flow() -> void:
	if gone: head = lerpf(FULL, rest, smoothstep(.06, 1.0, t / TAKES))
	var up := maxf(0.0, leaf.position.y - y0); var lv: float = level.call() - global_position.y; if gone and lv > -.02: head = maxf(head, lv + .10)
	var f := strength() * .92 + (.08 if gone else 0.0); mt.set_shader_parameter("head", head); mt.set_shader_parameter("gate", up); mt.set_shader_parameter("level", lv); mt.set_shader_parameter("flow", f if up > .01 else 0.0)
	var j := minf(up, head * .74); var d := maxf(0.0, -lv); var x := run + (.7 + 1.7 * sqrt(j)) * sqrt(2.0 * d / 9.8) if d > .03 else run * .75; var on := gone and up > .05
	spray.position = Vector3(-q * x, lv + .05, 0); spray.emission_box_extents = Vector3(.25 + .5 * f, .03, w1_() * .9); spray.initial_velocity_min = .4 + f; spray.initial_velocity_max = 1.2 + 3.2 * f; spray.emitting = on and f > .11; spray.direction = Vector3(-q * .6, 1, 0); spray.spread = 40.0
	mist.position = spray.position + Vector3.UP * .2; mist.emission_box_extents = Vector3(.6, .1, w1_()); mist.initial_velocity_min = .2; mist.initial_velocity_max = .5 + 1.6 * f; mist.emitting = on and f > .22; mist.direction = Vector3(-q, .7, 0)
	if is_instance_valid(loud): loud.volume_db = lerpf(-26.0, 7.0, sqrt(f) if on else .5); loud.pitch_scale = .82 + .2 * f
func w1_() -> float: return mt.get_shader_parameter("w1")

func _process(dt: float) -> void:
	if gone and t < TAKES + 1.0:
		t += dt; _flow()
		if t >= TAKES + 1.0 and is_instance_valid(loud): loud.queue_free()
