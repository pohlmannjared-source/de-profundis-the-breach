class_name AutoDoor
extends Node3D
## Powered door in an open doorway: two leaves that run into the wall. It opens for anybody who comes near, an operator, a survivor or one of
## them, and shuts behind them. The motor is heard a few metres off. Without power it stands open.
## It never blocks the way: the leaves are solid only while the door is fully shut with nobody near, and creature paths are laid as if it were open.
const NEAR := 3.1
const WIDE := .86
const LOUD := 4.0                        ## metres: enough to turn a head in the same room, not to wake the next one
var n: Node3D
var l: MeshInstance3D
var r: MeshInstance3D
var powered := true
var k := 0.0                             ## 0 shut, 1 open
var want := false
var hold := 0.0
var look := 0.0
var solid: Array[CollisionShape3D] = []

## Every automatic door of a level. dead: these never move. off: there is no power yet, see `power`
static func fit(level: LevelBase, off := false) -> Array:
	var out := []
	for g in level.L.tags.get("auto", []): out.append(_wrap(g, not off))
	for g in level.L.tags.get("autodead", []): out.append(_wrap(g, false))
	return out
static func power(level: LevelBase, on := true) -> void:
	for g in level.L.tags.get("auto", []):
		for d in g.get_children(): if d is AutoDoor: d.set_power(on)

static func _wrap(node: Node3D, on: bool) -> AutoDoor:
	var d := AutoDoor.new(); d.n = node; d.l = node.find_children("LeafL", "MeshInstance3D", true, false)[0]; d.r = node.find_children("LeafR", "MeshInstance3D", true, false)[0]; d.powered = on; d.k = 0.0 if on else 1.0; node.add_child(d); return d

func _ready() -> void:
	look = randf() * .1
	for q in [[l, -.455], [r, .455]]:
		var b := StaticBody3D.new(); b.set_meta("surf", "metal"); b.set_meta("no_mantle", true); var c := CollisionShape3D.new(); var x := BoxShape3D.new(); x.size = Vector3(.92, 2.34, .07); c.shape = x; b.add_child(c); q[0].add_child(b); b.position = Vector3(q[1], 1.18, 0); solid.append(c)
	set_power(powered); _place()

func set_power(on: bool) -> void:
	powered = on
	for m in n.find_children("Frame*", "MeshInstance3D", true, false):
		for i in m.mesh.get_surface_count():
			var mt: Material = m.mesh.surface_get_material(i)
			if mt and mt.resource_name == "green": m.set_surface_override_material(i, null if on else load("res://materials/dial_off.tres"))

func _near(group: String) -> bool:
	for c in get_tree().get_nodes_in_group(group): if c.global_position.distance_to(global_position) < NEAR and absf(c.global_position.y - global_position.y) < 2.2: return true
	return false

func _physics_process(dt: float) -> void:
	look -= dt; hold -= dt
	if look <= 0.0:
		look = .1; var who = null
		for p in Net.squad(): if p.global_position.distance_to(global_position) < NEAR: who = p
		var lv: Node = G.level; var sv = lv.get("survivor") if is_instance_valid(lv) else null
		var other: bool = who != null or is_instance_valid(sv) and sv.global_position.distance_to(global_position) < NEAR or _near("creature")
		if other or not powered: hold = 1.4
		var w := not powered or hold > 0.0
		if w != want:
			want = w
			if powered and k < .98 or powered and not w: Snd.here("slide", global_position + Vector3.UP * 2.2, -13, 1.22 if w else 1.10, 16, 2.0)
			if w and powered and who != null and not Net.client(): G.make_noise(global_position + Vector3.UP, LOUD, who)
	var o := k; k = move_toward(k, 1.0 if want else 0.0, dt * (2.3 if want else 1.15))
	if k != o: _place()

func _place() -> void:
	var e := k * k * (3.0 - 2.0 * k); l.position.x = -WIDE * e; r.position.x = WIDE * e
	for c in solid: c.set_deferred("disabled", k > .02)
