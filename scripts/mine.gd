class_name Mine
extends Node3D
## Shock mine. Arms itself, then locks up whatever walks onto it. Good for three discharges; pick it up again if unused.
var key := ""
var t := 0.0
var left := 3
var rest := 1.6           ## seconds until it can go off
var glow: MeshInstance3D
var lamp := OmniLight3D.new()
var take: Interact

static func lay(at: Vector3, n: Vector3, yaw: float, k: String) -> Mine:
	var q := Mine.new(); q.key = k; G.level.add_child(q); var x := Vector3.RIGHT.rotated(Vector3.UP, yaw); var z := x.cross(n).normalized(); q.global_transform = Transform3D(Basis(n.cross(z).normalized(), n, z), at); return q

func _ready() -> void:
	add_to_group("mine"); var m: Node3D = LevelLoader.fetch("mine").instantiate(); add_child(m); glow = m.find_children("Glow", "MeshInstance3D", true, false)[0]; glow.visible = false; add_child(lamp); lamp.position.y = .25; lamp.light_color = Color(.3, .7, 1); lamp.omni_range = 5.0; lamp.light_energy = 0.0
	Snd.here.call_deferred("mine_set", global_position, -4, 1.0, 20, 3); _pick.call_deferred()

func _pick() -> void:
	take = Interact.make(self, global_position + Vector3.UP * .1, Vector3(.5, .35, .5), "Pick up the mine", func(): Net.give(Net.actor, "mine", 1), .5, true).share(key)

func _physics_process(dt: float) -> void:
	t += dt; rest -= dt; lamp.light_energy = move_toward(lamp.light_energy, .25 if rest <= 0.0 else 0.0, dt * 9.0)
	if rest <= 0.0 and not glow.visible and left > 0: glow.visible = true
	if take and not take.enabled and left > 0: queue_free(); return
	if left <= 0:
		if rest < -5.0: queue_free()
		return
	if Net.client() or rest > 0.0: return
	for c in get_tree().get_nodes_in_group("creature"):
		var d: Vector3 = c.global_position - global_position
		if c.alive and Vector2(d.x, d.z).length() < .75 + .35 * float(c.K.size) and absf(d.y) < 1.2 and c.st != Creature.DORMANT: Net.zap(key); fire(); return

func fire() -> void:
	left -= 1; rest = 4.0; glow.visible = false; lamp.light_energy = 9.0; Snd.here("zap", global_position, 1, randf_range(.95, 1.05), 40, 5)
	FX.burst(global_position + Vector3.UP * .1, Vector3.UP, 26, FX.mat("arc", Color(.45, .75, 1), 6.0, false), .02, 5.0, .45, -5.0, 80)
	if left <= 0 and take: take.enabled = false
	if Net.client(): return
	G.make_noise(global_position, 9.0, self)
	for c in get_tree().get_nodes_in_group("creature"): if c.global_position.distance_to(global_position) < 2.8: c.shock(6.0)
