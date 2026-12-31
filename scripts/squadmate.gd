class_name Squadmate
extends Node3D
## Another player's operator as seen on this machine. Offers the few things creatures and level scripts ask of a Player.

var id := 0
var card := {}
var op: OperatorModel
var shield: WeaponModel
var torch := SpotLight3D.new()
var flash := OmniLight3D.new()
var help: Interact
var hp := 100.0
var stress := 0.0
var still_t := 0.0
var height := 1.72
var rope := {}            ## non-empty while on a rope, like Player.rope
var down := false
var carrying := false
var mant := {}
var pitch := 0.0
var flags := 0
var to := Vector3.ZERO
var vel := Vector3.ZERO
var yaw := 0.0
var wpn := ""
var local := false        ## `to` is relative to the hoist cage
var seen := 0.0
var step := 0.0
var rise := false         ## down, but able to get up alone
var got := false
var here := true          ## in the same level as this machine

func _ready() -> void:
	visible = false; add_to_group("mate"); physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	op = OperatorModel.create(Appearance.decode(card.app)); op.loco = true; add_child(op); op.rotation.y = PI # the model faces +Z, players look along -Z
	op.show_tag(true)
	torch.spot_range = 26; torch.spot_angle = 30; torch.light_energy = 8.0; torch.light_color = Color(1, .95, .87); torch.shadow_enabled = G.settings.gfx >= 2; torch.light_volumetric_fog_energy = .8; add_child(torch); torch.position = Vector3(.12, 1.45, -.35)
	flash.omni_range = 9; flash.light_color = Color(1, .72, .4); flash.light_energy = 0; add_child(flash); flash.position = Vector3(.05, 1.35, -.9)
	if card.load.primary == "shield": shield = WeaponModel.create("shield", {}); add_child(shield)
	help = Interact.make(self, global_position, Vector3(1.1, .9, 1.1), "Get %s back up" % card.name, func(): Net.revive(id), 4.0); help.busy = "Patching up %s" % card.name; help.position = Vector3(0, .45, 0); help.enabled = false

func primary() -> String: return card.load.primary

func feed(a: PackedFloat32Array) -> void:
	here = int(a[13]) == Net.place(); flags = int(a[8]); local = flags & 2048; to = Vector3(a[0], a[1], a[2]); yaw = a[3]; pitch = a[4]; height = a[5]; vel = Vector3(a[6], 0, a[7]); hp = a[10]; stress = a[11]; still_t = a[12]; seen = 0.0
	rope = {"on": 1} if flags & 64 else {}; carrying = flags & 1024; var was := hp <= 0 and down; var hope := rise; rise = bool(flags & 16384); down = flags & 128; mant = {"on": 1} if flags & 4096 else {}
	if (down != was or hope and not rise) and Net.host: Net.wipe_check()
	var w: String = ["pistol", primary() if primary() != "shield" else "pistol", "axe", "machete", "wrench", "fireaxe", "knife", "bat", "spear", "sledge"][clampi(int(a[9]), 0, 9)]
	if flags & (64 | 128 | 1024 | 8192): w = "" # hands busy, or nothing drawn
	if w != wpn: wpn = w; op.arm(w, card.load.att.get(w, {}))
	if not got: got = true; global_position = goal(); rotation.y = yaw

func goal() -> Vector3:
	if local and "hoist" in G.level and G.level.hoist: return G.level.hoist.n.to_global(to)
	return to

func _process(dt: float) -> void:
	seen += dt; if not got or not is_instance_valid(G.player): return
	var g := goal() + vel * minf(seen, .15); var d := g - global_position
	if d.length() > 3.0: global_position = g
	else: global_position += d * (1.0 - exp(-dt * (30.0 if local else 14.0)))
	rotation.y = lerp_angle(rotation.y, yaw, 1.0 - exp(-dt * 16.0))
	var lv := basis.inverse() * vel; op.move = Vector2(-lv.x, -lv.z) if rope.is_empty() else Vector2.ZERO # model space: +x is the operator's left, +y forward
	op.crouch = move_toward(op.crouch, clampf((1.72 - height) / .70, 0, 1), dt * 6.0); op.pitch = lerp_angle(op.pitch, pitch, minf(1, dt * 14)); op.aim = move_toward(op.aim, 1.0 if flags & 8 else 0.0, dt * 6.0)
	op.swing = move_toward(op.swing, 1.0 if flags & 32768 else 0.0, dt * (7.0 if flags & 32768 else 4.0))
	op.rig = "down" if down else "rope" if rope.size() > 0 else "carry" if carrying else ""
	torch.visible = flags & 1 and not down; torch.rotation.x = op.pitch; torch.position.y = height - .27; flash.light_energy = move_toward(flash.light_energy, 0, dt * 70)
	if shield:
		shield.visible = wpn not in G.TWO_HANDED and not flags & (64 | 128 | 1024 | 256 | 8192); var k := 1.0 if flags & 32 else 0.0; shield.position = shield.position.lerp(Vector3(-.26, height - 1.52, -.36).lerp(Vector3(-.06, height - 1.36, -.52), k), minf(1, dt * 10)); shield.rotation.y = lerpf(shield.rotation.y, .35 * (1.0 - k), minf(1, dt * 10))
	visible = here and not flags & 256
	help.enabled = down and not flags & 256; if op.tag: op.tag.text = "%s  %s" % [card.name, "DOWN" if down else "%02d" % op.look.number]; op.tag.position.y = (height + .38 if not down else .9); op.tag.visible = global_position.distance_to(G.player.global_position) < 26.0
	var sp := vel.length()
	if here and sp > .5 and rope.is_empty() and mant.is_empty() and not local:
		step += sp * dt
		if step > (1.15 if height < 1.3 else 1.65 if sp < 3.6 else 2.05): step = 0.0; Snd.here("step_rock" + str(randi() % 4), global_position, -17 if height < 1.3 else (-4 if sp > 3.6 else -9), randf_range(.92, 1.08), 26, 3.0)

func shoot(w: String, sup: bool, hit: Vector3, surf: String) -> void:
	var o := global_transform * Vector3(.05, height - .37, -.8)
	Snd.here(G.WEAPONS[w].snd + ("_sup" if sup else ""), o, 0 if not sup else -5, randf_range(.96, 1.04), 90 if not sup else 30, 9)
	if not sup: flash.light_energy = 7.0; FX.burst(o, -global_basis.z, 5, FX.mat("mflash", Color(1, .66, .28), 5.0), .10, 3.0, .05, 0, 25)
	if surf != "" and hit.distance_to(o) < 95: FX.impact(hit, (o - hit).normalized(), surf)

## Creatures call this on the host; the real operator lives on another machine and works out shield and armour there.
func hurt(d: float, from: Vector3, raw := false, _quiet := false) -> void: if Net.host and hp > 0: Net.hurt(id, d, from, raw)
