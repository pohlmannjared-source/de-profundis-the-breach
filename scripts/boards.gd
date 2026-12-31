class_name Boards
extends Node3D
## A doorway somebody has nailed shut. An axe goes through it; anything else takes longer; bare hands take longest and everybody hears.
var key := ""
var left := 5
var planks: Array = []
var body := StaticBody3D.new()
var pry: Interact
var part := 0.0            ## damage towards the next plank
var bash := 0.0
signal cleared

static func fit(level: LevelBase, t: String) -> Boards:
	var b := Boards.new(); b.key = t; level.tag(t).add_child(b); return b

func _ready() -> void:
	for i in 5: planks.append(get_parent().find_children("P%d" % (i + 1), "MeshInstance3D", true, false)[0])
	body.set_meta("surf", "wood"); body.set_meta("no_mantle", true); var c := CollisionShape3D.new(); var s := BoxShape3D.new(); s.size = Vector3(2.0, 2.4, .10); c.shape = s; c.position = Vector3(0, 1.2, .02); body.add_child(c); add_child(body); body.set_script(load("res://scripts/boards_body.gd")); body.set("b", self)
	pry = Interact.make(self, global_transform * Vector3(0, 1.25, .25), Vector3(1.9, 1.6, .7), "Pull the boards off by hand", func(): G.level.ev("_board", [key, maxi(0, left - 2)]), 3.2).share("pry_" + key); pry.busy = "Pulling the boards off"; pry.silent = true; var n := [0.0]
	pry.tick = func(k: float): if absf(k - n[0]) > .24: n[0] = k; Snd.here("board", global_position + Vector3.UP, -8, randf_range(.9, 1.1)); G.make_noise(global_position + Vector3.UP, 16.0, G.player)

## Host: something hit it. d is in planks.
func strike(d: float) -> void:
	if left <= 0: return
	part += d; Snd.at("board", global_position + Vector3.UP, 0, randf_range(.88, 1.08), 34, 5)
	if part >= 1.0: var n := int(part); part -= n; G.level.ev("_board", [key, maxi(0, left - n)])

func put(n: int) -> void: ## everywhere
	while left > n:
		left -= 1; var i: int = [2, 3, 1, 4, 0][4 - left]; var p: MeshInstance3D = planks[i]; p.visible = false; var b := RigidBody3D.new(); b.collision_layer = 0; b.collision_mask = 1; b.mass = 3.0; var c := CollisionShape3D.new(); var s := BoxShape3D.new(); s.size = Vector3(2.2, .18, .04); c.shape = s; b.add_child(c); var m := MeshInstance3D.new(); m.mesh = p.mesh; b.add_child(m); m.position = -p.mesh.get_aabb().get_center(); G.level.add_child(b)
		b.global_transform = p.global_transform * Transform3D(Basis.IDENTITY, p.mesh.get_aabb().get_center()); var out := global_basis.z * (1.0 if randf() < .5 else -1.0); b.linear_velocity = out * randf_range(.8, 2.0) + Vector3.UP * .8; b.angular_velocity = Vector3(randf_range(-2, 2), randf_range(-2, 2), randf_range(-2, 2)); get_tree().create_timer(7.0).timeout.connect(func(): if is_instance_valid(b): b.freeze = true)
	Snd.here("board_break", global_position + Vector3.UP, 0, randf_range(.92, 1.06), 40, 5)
	if left <= 0: body.queue_free(); pry.queue_free(); set_physics_process(false); cleared.emit()

func _physics_process(dt: float) -> void: ## the infected want to be on the other side of it too
	if Net.client() or left <= 0: return
	bash -= dt; if bash > 0.0: return
	bash = .3
	for c in get_tree().get_nodes_in_group("infected"):
		if c.alive and not c.puppet and c.st == Creature.HUNT and c.global_position.distance_to(global_position) < 1.5: bash = 1.5; c.rig.strike = .3; strike(.55); G.make_noise(global_position + Vector3.UP, 12.0, c); return
