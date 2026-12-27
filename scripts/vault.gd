class_name Vault
extends Node3D
## An assay vault: the best haul in the mission behind a door that takes a minute and a half of drilling. The drill can be heard
## a long way off, it jams, and they keep coming for as long as it runs. It can be stopped at any time and picks up where it was.

const TIME := 80.0                       ## seconds of drilling, jams not counted
const JAMS := [.31, .69]
const WAVES := [.10, .36, .60, .84]
const LOUD := 38.0                       ## how far it carries: short of what brings the roof in on Mission 3
## Where company comes from: dry ground, a corridor or two away
const FROM := {"mission1": ["q1", "q4", "p3", "cr_west"], "mission2": ["a4", "r2", "d5", "d4"], "mission3": ["c1", "h2", "c2", "c5"], "mission4": ["fr1", "fr2", "fr3", "fr4"]}

var lv: LevelBase
var leaf: MeshInstance3D
var bit: MeshInstance3D
var use: Interact
var shut: CollisionShape3D
var on := false
var jammed := false
var open := false
var p := 0.0
var jams := 0                            ## cleared so far
var waves := 0
var told := false
var beat := 0.0
var t := 0.0
var hum: AudioStreamPlayer3D
var sparks: CPUParticles3D
var lamp: OmniLight3D
var screen: Label3D
var last_n := ""

static func fit(level: LevelBase) -> Vault:
	if not level.L.tags.has("vault"): return null
	var v := Vault.new(); v.lv = level; level.tag("vault").add_child(v); return v

func _ready() -> void:
	var n: Node3D = get_parent(); leaf = n.find_children("Leaf", "MeshInstance3D", true, false)[0]; bit = n.find_children("Bit", "MeshInstance3D", true, false)[0]; bit.reparent(leaf)
	var b := StaticBody3D.new(); b.set_meta("surf", "metal"); b.set_meta("no_mantle", true); leaf.add_child(b); shut = _box(b, Vector3(1.24, 2.14, .18), Vector3(.62, 1.08, -.08)); _box(b, Vector3(.30, .5, .70), Vector3(.42, 1.12, .42))
	screen = Label3D.new(); screen.font = G.mono; screen.font_size = 40; screen.pixel_size = .0011; screen.modulate = Color(1, .72, .30); leaf.add_child(screen); screen.position = Vector3(.44, 1.605, .160)
	lamp = OmniLight3D.new(); lamp.light_color = Color(1, .55, .18); lamp.omni_range = 5.0; lamp.light_energy = 0.0; leaf.add_child(lamp); lamp.position = Vector3(.5, 1.75, .9)
	sparks = CPUParticles3D.new(); sparks.emitting = false; sparks.amount = 40; sparks.lifetime = .45; sparks.direction = Vector3(0, .25, 1); sparks.spread = 38.0; sparks.initial_velocity_min = 1.2; sparks.initial_velocity_max = 3.6; sparks.scale_amount_min = .5
	var m := BoxMesh.new(); m.size = Vector3(.006, .006, .022); var mt := StandardMaterial3D.new(); mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mt.albedo_color = Color(3.0, 1.5, .4); m.material = mt; sparks.mesh = m; sparks.particle_flag_align_y = false; leaf.add_child(sparks); sparks.position = Vector3(.42, 1.05, .05)
	use = Interact.make(lv, leaf.to_global(Vector3(.52, 1.25, .45)), Vector3(.95, 1.2, .8), "Start the drill", _used, .8).share("vault"); use.rotation.y = n.rotation.y; use.says = _says
	p = Salvage.taken.get("vault_p", 0.0); for j in JAMS: if p > j: jams += 1
	for w in WAVES: if p > w: waves += 1
	told = p > 0.0
	if Salvage.taken.has("vault"): _opened(true)

func _box(b: StaticBody3D, s: Vector3, at: Vector3) -> CollisionShape3D: var c := CollisionShape3D.new(); var q := BoxShape3D.new(); q.size = s; c.shape = q; b.add_child(c); c.position = at; return c

func _says() -> String:
	if jammed: return "Clear the jam"
	if on: return "Stop the drill"
	return "Start the drill   (loud, %d seconds)" % int(ceilf((1.0 - p) * TIME)) if p <= 0.0 else "Restart the drill   (%d%% done)" % int(p * 100)

func _used() -> void: ## host
	if open: return
	if jammed: jams += 1; _tell(true, false)
	else: _tell(not on, false)
	if not told: told = true; lv.say("Mercer", "What is that? I can hear it in the shaft. Whatever you are doing, they can hear it too.")

func _tell(run: bool, jam: bool) -> void: lv.ev("_vault", [run, jam, p, jams])

## Everywhere: the drill has started, stopped or jammed
func state(run: bool, jam: bool, at: float, cleared: int) -> void:
	if open: return
	var was := on; var stuck := jammed; on = run; jammed = jam; p = at; jams = cleared; Salvage.taken["vault_p"] = p; var o := leaf.to_global(Vector3(.42, 1.05, .4))
	use.hold = 2.6 if jammed else .3 if on else .8; use.busy = "Backing the bit out" if jammed else "Stopping" if on else "Starting the drill"
	sparks.emitting = on
	if on and not is_instance_valid(hum): hum = Snd.loop3d("drill", leaf, 3, 60, 6)
	if not on and is_instance_valid(hum): var h := hum; hum = null; var tw := create_tween(); tw.tween_property(h, "pitch_scale", .35, .5); tw.parallel().tween_property(h, "volume_db", -30.0, .55); tw.tween_callback(h.queue_free)
	if jammed and not stuck: Snd.here("creak0", o, 5, 1.7, 60, 8); Snd.here("shield_hit", o, 0, 1.3, 50, 6); lv.hud.toast("THE DRILL HAS JAMMED")
	elif on and not was: Snd.here("lever", o, 0)
	elif was and not on: Snd.here("lever", o, -3, .8)

func _process(dt: float) -> void:
	if open: return
	t += dt; lamp.light_energy = move_toward(lamp.light_energy, (.9 + randf() * 1.1) if on else (.8 if fmod(t, 1.0) < .5 else .1) if jammed else 0.0, dt * 14.0); lamp.light_color = Color(1, .10, .05) if jammed else Color(1, .55, .18)
	var txt := "JAM" if jammed else "%d%%" % int(p * 100.0) if p > 0.0 else "READY"; if txt != last_n: last_n = txt; screen.text = txt
	if on:
		p = minf(1.0, p + dt / TIME); bit.rotation.z -= dt * 34.0; bit.position.z = lerpf(.14, .05, p) + sin(t * 70.0) * .0012
		if is_instance_valid(hum): hum.pitch_scale = 1.0 + .05 * sin(t * 1.7) + .04 * sin(t * 5.3)
	if (on or jammed or p > 0.0) and lv.player.global_position.distance_to(global_position) < 45.0: lv.hud.pins["vault"] = [leaf.to_global(Vector3(.42, 1.6, .5)), "DRILL JAMMED" if jammed else "DRILL  %d%%" % int(p * 100) if on else "DRILL STOPPED  %d%%" % int(p * 100)]
	else: lv.hud.pins.erase("vault")
	if not on or Net.client(): return
	Salvage.taken["vault_p"] = p; beat -= dt
	if beat <= 0.0: beat = 2.0; G.make_noise(leaf.to_global(Vector3(.42, 1.05, .6)), LOUD, self)
	if jams < JAMS.size() and p >= JAMS[jams]: _tell(false, true); return
	if waves < WAVES.size() and p >= WAVES[waves] and not Creature.deaf: waves += 1; _company()
	if p >= 1.0: lv.ev("_vault_open")

## Host: more of them, drawn by the noise. Never out of thin air next to somebody, and never more than can be dealt with.
func _company() -> void:
	var lvl: Mission = lv as Mission; if lvl == null: return
	var near_ := 0.0
	for c in get_tree().get_nodes_in_group("creature"): if c.alive and c.global_position.distance_to(global_position) < 34.0: near_ += .4 if c.kind == Creature.RUNT else 1.0
	if near_ > 2.5 + Net.size: return
	var l: Array = FROM[lv.id].map(func(k): return lv.m(k)).filter(func(q): return not lv.anyone(func(s): return s.global_position.distance_to(q) < 13.0)); if l.is_empty(): return
	l.sort_custom(func(a, b): return a.distance_squared_to(global_position) < b.distance_squared_to(global_position)); var at: Vector3 = l[(waves - 1) % mini(2, l.size())]; var key := ""
	for k in FROM[lv.id]: if lv.m(k) == at: key = k
	var cs: Array = lvl._pack(key, 2) if waves % 2 == 1 else [lvl._wander(at)]; if waves > 2 and Net.size > 1: cs.append(lvl._wander(at))
	lvl._hunt(cs, leaf.to_global(Vector3(.42, 0, 1.4))); Snd.at("cr_scream" + str(randi() % 2), at, 0, randf_range(.85, 1.1), 70, 9)

func opened() -> void: _opened(false)
func _opened(quick: bool) -> void:
	open = true; on = false; jammed = false; use.enabled = false; Salvage.taken["vault"] = true; lv.hud.pins.erase("vault"); sparks.emitting = false; lamp.light_energy = 0.0; screen.text = "OPEN"; if is_instance_valid(hum): hum.queue_free()
	_loot()
	if quick: leaf.rotation.y = -1.72; return
	var o := leaf.global_position + Vector3.UP; Snd.here("shield_hit", o, 3, .6, 60, 8); Snd.here("door_open", o, 2, .85, 60, 8); lv.hud.toast("THE VAULT IS OPEN"); for c in shut.get_parent().get_children(): c.disabled = true
	var tw := create_tween(); tw.tween_interval(.5); tw.tween_property(leaf, "rotation:y", -1.72, 3.2).set_trans(Tween.TRANS_SINE); await tw.finished
	while is_inside_tree() and lv.player.global_position.distance_to(leaf.to_global(Vector3(.62, 0, 0))) < 1.15: await get_tree().physics_frame # never shut anybody inside it
	if is_inside_tree(): for c in shut.get_parent().get_children(): c.disabled = false

## More than one pack will hold: choose. The dice are the squad's, like every other find.
func _loot() -> void:
	var r := RandomNumberGenerator.new(); r.seed = Salvage.roll * 77 + G.depth(lv.id); var l := ["case", "gold", "gold", ["fossil", "drum"][r.randi() % 2]]
	for i in 4:
		var k: String = l[i]; var v := int(roundf(Salvage.KINDS[k][4] * Salvage.DEEPER[lv.id] * r.randf_range(.95, 1.14) / 5.0) * 5.0); var key := "vlt_%d" % i
		if not Salvage.taken.has(key) and not lv.finds.has(key): lv._find(key, k, v, lv.m("vlt%d" % (i + 1)))
	# and along the shelves: smaller things, and what the people who filled the place kept for a bad day
	var s := [["gold", 6], ["core", 7], ["board", 9], [["jar", "tape", "core"][r.randi() % 3], 12]]
	for i in s.size():
		var k: String = s[i][0]; var v := int(roundf(Salvage.KINDS[k][4] * Salvage.DEEPER[lv.id] * r.randf_range(.90, 1.14) / 5.0) * 5.0); var key := "vlt_%d" % (i + 4)
		if not Salvage.taken.has(key) and not lv.finds.has(key) and lv.L.marks.has("vlt%d" % s[i][1]): lv._find(key, k, v, lv.m("vlt%d" % s[i][1]))
	if lv is Mission: lv.item(lv.m("vlt5"), "ammobox", lv.call("_ammo"), 2, "Take ammunition")
	if lv is Mission and lv.L.marks.has("vlt11"): lv.item(lv.m("vlt8"), "medkit", "medkit", 1, "Take trauma kit"); lv.item(lv.m("vlt11"), "pistolbox", "mags_p", 2, "Take pistol ammunition"); lv.item(lv.m("vlt10"), "battery", "battery", 1, "Take battery")
