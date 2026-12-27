class_name RangeTarget
extends Node3D
## A plywood creature with the health of the real one. Shows what each hit is worth and how many it took.
var kind := 0
var hp := 100.0
var full := 100.0
var hits := 0
var up := true
var t := 0.0
var slide := 0.0           ## metres side to side, 0 for one that stands still
var home := Vector3.ZERO
var board: Node3D
var areas := []
var tag := Label3D.new()

static func make(at: Vector3, k: int, move := 0.0) -> RangeTarget:
	var q := RangeTarget.new(); q.kind = k; q.slide = move; G.level.add_child(q); q.global_position = at; q.rotation.y = PI / 2; q.home = at; return q

func _ready() -> void:
	full = Creature.KINDS[kind].hp; hp = full; var z: float = [1.0, .62, 1.5][kind]; add_to_group("range")
	board = LevelLoader.fetch(["rt_adult", "rt_runt", "rt_matriarch"][kind]).instantiate(); add_child(board)
	for a in [["head", Vector3(.62, .97, 0), Vector3(.30, .30, .06)], ["body", Vector3(-.02, .78, 0), Vector3(.92, .40, .06)], ["body", Vector3(-.38, .32, 0), Vector3(.22, .64, .06)], ["body", Vector3(.42, .34, 0), Vector3(.22, .60, .06)]]:
		var q := Area3D.new(); q.collision_layer = 16; q.collision_mask = 0; q.set_meta("part", a[0]); q.set_meta("surf", "wood"); var c := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = a[2] * z; c.shape = b; q.add_child(c); add_child(q); q.position = a[1] * z; areas.append(q)
	tag.font = G.font_b; tag.font_size = 72; tag.pixel_size = .0042; tag.outline_size = 14; tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED; tag.no_depth_test = true; add_child(tag); tag.position = Vector3(0, 1.32 * z + .12, 0); _say()

func _say(extra := "") -> void: tag.text = "%s   %d / %d%s" % [["ADULT", "RUNT", "MATRIARCH"][kind], int(ceil(maxf(hp, 0))), int(ceil(full)), extra]; tag.modulate = Color(1, .72, .30) if hp > 0 else Color(.5, 1, .6)

func bullet(d: float, pos: Vector3, _dir: Vector3, o: Object) -> void:
	if not up: return
	var hd: bool = o is Area3D and o.get_meta("part", "") == "head"; d *= 2.3 if hd else 1.0; hp -= d; hits += 1; t = 0.0; Snd.here("impact", pos, -8, 1.3); _say("\n-%d%s" % [int(round(d)), "   HEAD" if hd else ""])
	if hp <= 0:
		up = false; _say("\nDOWN IN %d" % hits); for a in areas: a.collision_layer = 0
		create_tween().tween_property(board, "rotation:x", -PI / 2 + .06, .5).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT); Snd.here("bash", global_position, -6, .8)

func _physics_process(dt: float) -> void:
	t += dt; tag.visible = hits > 0 or not up or is_instance_valid(G.player) and global_position.distance_to(G.player.global_position) < 13.0
	if slide > 0.0 and up: global_position = home + Vector3(0, 0, sin(Time.get_ticks_msec() * .0011) * slide)
	if not up and t > 3.0: up = true; hp = full; hits = 0; _say(); for a in areas: a.collision_layer = 16
	elif up and hits > 0 and t > 6.0: hp = full; hits = 0; _say() # walked away: start the count again
	if up and board.rotation.x != 0.0 and t < 4.0 and t >= 3.0: board.rotation.x = move_toward(board.rotation.x, 0.0, dt * 4.0)
	elif up and t >= 4.0: board.rotation.x = 0.0
