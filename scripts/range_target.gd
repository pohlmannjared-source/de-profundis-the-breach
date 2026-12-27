class_name RangeTarget
extends Node3D
## A paper target on a carrier, with the health of the creature it stands for. Shows what each hit is worth and
## how many it took. Shot out, it turns edge-on and comes back fresh.
var kind := 0
var hp := 100.0
var full := 100.0
var hits := 0
var up := true
var t := 0.0
var slide := 0.0           ## metres it runs up and down its rail, 0 for one that stands still
var home := Vector3.ZERO
var board: Node3D
var areas := []
var tag := Label3D.new()
var holes: Array[MeshInstance3D] = []
static var hole: QuadMesh

static func make(at: Vector3, k: int, move := 0.0) -> RangeTarget:
	var q := RangeTarget.new(); q.kind = k; q.slide = move; G.level.add_child(q); q.global_position = at; q.rotation.y = PI / 2; q.home = at; return q

func _ready() -> void:
	full = Creature.KINDS[kind].hp; hp = full; add_to_group("range")
	board = LevelLoader.fetch(["rt2_adult", "rt2_runt", "rt2_matriarch"][kind]).instantiate(); add_child(board)
	# the scoring zones: head and chest on the silhouettes, the black and the bull on the round one. The bull stands proud of the black
	for a in [[["head", Vector3(0, 1.50, 0), Vector3(.22, .27, .10)], ["body", Vector3(0, .98, 0), Vector3(.52, .78, .06)]],
			[["head", Vector3(0, .672, 0), Vector3(.13, .13, .10)], ["body", Vector3(0, .672, 0), Vector3(.56, .56, .06)]],
			[["head", Vector3(0, 1.83, 0), Vector3(.33, .40, .10)], ["body", Vector3(0, 1.05, 0), Vector3(.78, 1.17, .06)]]][kind]:
		var q := Area3D.new(); q.collision_layer = 16; q.collision_mask = 0; q.set_meta("part", a[0]); q.set_meta("surf", "wood"); var c := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = a[2]; c.shape = b; q.add_child(c); add_child(q); q.position = a[1]; areas.append(q)
	tag.font = G.font_b; tag.font_size = 72; tag.pixel_size = .0042; tag.outline_size = 14; tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED; tag.no_depth_test = true; add_child(tag); tag.position = Vector3(0, [1.98, 1.24, 2.40][kind], 0); _say()

func _say(extra := "") -> void: tag.text = "%s   %d / %d%s" % [["ADULT", "RUNT", "MATRIARCH"][kind], int(ceil(maxf(hp, 0))), int(ceil(full)), extra]; tag.modulate = Color(1, .72, .30) if hp > 0 else Color(.5, 1, .6)

func bullet(d: float, pos: Vector3, _dir: Vector3, o: Object) -> void:
	if not up: return
	var hd: bool = o is Area3D and o.get_meta("part", "") == "head"; d *= 2.3 if hd else 1.0; hp -= d; hits += 1; t = 0.0; Snd.here("impact", pos, -8, 1.3); _say("\n-%d%s" % [int(round(d)), "   HEAD" if hd else ""])
	if o != null: _punch(to_local(pos))
	if hp <= 0:
		up = false; _say("\nDOWN IN %d" % hits); for a in areas: a.collision_layer = 0
		_turn(PI / 2 - .10, .28)

## a hole in the paper where it went through, until the paper is changed
func _punch(p: Vector3) -> void:
	if hole == null:
		hole = QuadMesh.new(); hole.size = Vector2(.024, .024); var m := StandardMaterial3D.new(); var g := GradientTexture2D.new(); g.fill = GradientTexture2D.FILL_RADIAL; g.fill_from = Vector2(.5, .5); g.fill_to = Vector2(1.0, .5); g.width = 32; g.height = 32; var gr := Gradient.new(); gr.offsets = PackedFloat32Array([0.0, .50, .56, .90, 1.0]); gr.colors = PackedColorArray([Color(.01, .01, .01), Color(.02, .02, .02), Color(.62, .58, .50), Color(.62, .58, .50, .7), Color(.6, .55, .5, 0)]); g.gradient = gr; m.albedo_texture = g; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.roughness = .95; hole.material = m
	var h: MeshInstance3D = holes.pop_front() if holes.size() >= 60 else MeshInstance3D.new()
	if h.get_parent() == null: h.mesh = hole; h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; board.add_child(h)
	h.position = Vector3(p.x, p.y, .0030 + holes.size() * .00002); h.rotation.z = randf() * TAU; holes.append(h)

func _turn(a: float, s: float) -> void: create_tween().tween_property(board, "rotation:y", a, s).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); Snd.here("slide", global_position + Vector3.UP * 1.5, -12, 1.7)

func _physics_process(dt: float) -> void:
	t += dt; tag.visible = hits > 0 or not up or is_instance_valid(G.player) and global_position.distance_to(G.player.global_position) < 13.0
	if slide > 0.0 and up: global_position = home + Vector3(sin(Time.get_ticks_msec() * .0006) * slide, 0, 0)
	if not up and t > 3.0: up = true; _fresh(); _turn(0.0, .35); for a in areas: a.collision_layer = 16
	elif up and hits > 0 and t > 6.0: _fresh() # walked away: start the count again

func _fresh() -> void: hp = full; hits = 0; _say(); _paper()
func _paper() -> void:
	for h in holes: h.queue_free()
	holes.clear()
