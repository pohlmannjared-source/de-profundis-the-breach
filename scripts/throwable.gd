class_name Throwable
extends RigidBody3D
## Noisemaker, flare or chem-light.

var kind := "flare"
var t := 0.0
var light: OmniLight3D
var next := 1.2
var landed := false
var by := 1               ## who threw it

func _ready() -> void:
	collision_layer = 0; collision_mask = 1; mass = .3; continuous_cd = true; contact_monitor = true; max_contacts_reported = 2; angular_damp = 2.5; linear_damp = .3
	var m: Node3D = LevelLoader.fetch({"flare": "flare", "chem": "chemlight", "noisemaker": "noisemaker", "frag": "frag"}[kind]).instantiate(); add_child(m); m.position.y = -.05
	var c := CollisionShape3D.new(); var s := CapsuleShape3D.new(); s.radius = .035; s.height = .14; c.shape = s; add_child(c); body_entered.connect(_hit); add_to_group("thrown")
	if kind == "frag": Snd.here("pin", global_position, -4)
	elif kind != "noisemaker":
		light = OmniLight3D.new(); add_child(light); light.position.y = .18; light.light_color = Color(1, .22, .12) if kind == "flare" else Color(.35, 1, .45); light.omni_range = 13 if kind == "flare" else 4.5; light.light_energy = 5.0 if kind == "flare" else .9; light.shadow_enabled = kind == "flare" and G.settings.gfx >= 1; light.light_volumetric_fog_energy = 2.0
		if kind == "flare": Snd.here("flare", global_position, -4); Snd.loop3d("gas", self, -14, 14)

func _hit(_b: Node) -> void:
	if landed: return
	landed = true; Snd.here("step_metal2", global_position, -8, 1.6); G.make_noise(global_position, {"chem": 4.0, "frag": 2.2}.get(kind, 9.0), self)

func _physics_process(dt: float) -> void:
	t += dt
	if kind == "frag":
		if t > 3.4: _blow()
	elif kind == "noisemaker":
		next -= dt
		if next <= 0 and t < 11.0: next = 3.0; Snd.here("noisemaker", global_position, -11, 1.0, 50, 4.5)
		if t > 1.2 and t < 11.0 and int(t * 2.0) != int((t - dt) * 2.0): G.make_noise(global_position, 26.0, self)
	elif kind == "flare":
		light.light_energy = (5.0 + sin(t * 31.0) * .8 + sin(t * 17.0) * .6) * clampf((55.0 - t) / 6.0, 0, 1); if t > 55.0: queue_free()
		if G.level and G.level.has_method("on_fire"): G.level.on_fire(global_position)
	else: light.light_energy = .9 * clampf((300.0 - t) / 60.0, 0, 1)

## Everybody sees the blast. The host decides what it does to them; each machine only ever hurts the person who threw it.
func _blow() -> void:
	set_physics_process(false); var p := global_position + Vector3.UP * .12; FX.explosion(p, .85); G.make_noise(p, 96.0, self)
	var me: Player = G.player
	if is_instance_valid(me):
		var d := me.global_position.distance_to(p); me.shake = maxf(me.shake, clampf(2.6 - d * .16, 0, 2.2)); if by == Net.me() and d < 5.5 and me._hit(p, me.global_position + Vector3.UP).is_empty(): me.hurt((5.5 - d) * 24.0, p)
	if not Net.client():
		for c in get_tree().get_nodes_in_group("creature"):
			var to: Vector3 = c.global_position + Vector3.UP * (.5 + c.lift); var d := to.distance_to(p); if d > 6.5: continue
			var open: bool = get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * .5, to + Vector3.UP * .2, 1)).is_empty(); c.by = by; c.take(240.0 * (1.0 - d / 7.0) * (1.0 if open else .25), to, (to - p).normalized(), false); if c.alive: c.stagger(1.4, (to - p).normalized())
		for q in get_tree().get_nodes_in_group("range"): var d: float = q.global_position.distance_to(p); if d < 6.5: q.bullet(240.0 * (1.0 - d / 7.0), q.global_position + Vector3.UP, Vector3.UP, null)
		if G.level.has_method("on_fire"): G.level.on_fire(p)
		if G.level.has_method("on_blast"): G.level.on_blast(p)
	queue_free()
