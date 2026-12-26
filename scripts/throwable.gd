class_name Throwable
extends RigidBody3D
## Noisemaker, flare or chem-light.

var kind := "flare"
var t := 0.0
var light: OmniLight3D
var next := 1.2
var landed := false

func _ready() -> void:
	collision_layer = 0; collision_mask = 1; mass = .3; continuous_cd = true; contact_monitor = true; max_contacts_reported = 2; angular_damp = 2.5; linear_damp = .3
	var m: Node3D = LevelLoader.fetch({"flare": "flare", "chem": "chemlight", "noisemaker": "noisemaker"}[kind]).instantiate(); add_child(m); m.position.y = -.05
	var c := CollisionShape3D.new(); var s := CapsuleShape3D.new(); s.radius = .035; s.height = .14; c.shape = s; add_child(c); body_entered.connect(_hit); add_to_group("thrown")
	if kind != "noisemaker":
		light = OmniLight3D.new(); add_child(light); light.position.y = .18; light.light_color = Color(1, .22, .12) if kind == "flare" else Color(.35, 1, .45); light.omni_range = 13 if kind == "flare" else 4.5; light.light_energy = 5.0 if kind == "flare" else .9; light.shadow_enabled = kind == "flare" and G.settings.gfx >= 1; light.light_volumetric_fog_energy = 2.0
		if kind == "flare": Snd.here("flare", global_position, -4); Snd.loop3d("gas", self, -14, 14)

func _hit(_b: Node) -> void:
	if landed: return
	landed = true; Snd.here("step_metal2", global_position, -8, 1.6); G.make_noise(global_position, 9.0 if kind != "chem" else 4.0, self)

func _physics_process(dt: float) -> void:
	t += dt
	if kind == "noisemaker":
		next -= dt
		if next <= 0 and t < 11.0: next = 3.0; Snd.here("noisemaker", global_position, -11, 1.0, 50, 4.5)
		if t > 1.2 and t < 11.0 and int(t * 2.0) != int((t - dt) * 2.0): G.make_noise(global_position, 26.0, self)
	elif kind == "flare":
		light.light_energy = (5.0 + sin(t * 31.0) * .8 + sin(t * 17.0) * .6) * clampf((55.0 - t) / 6.0, 0, 1); if t > 55.0: queue_free()
		if G.level and G.level.has_method("on_fire"): G.level.on_fire(global_position)
	else: light.light_energy = .9 * clampf((300.0 - t) / 60.0, 0, 1)
