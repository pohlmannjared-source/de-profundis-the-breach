class_name Player
extends CharacterBody3D
## First-person operator: movement, noise, light, weapons, shield, gear, stress and air.

signal died
signal fired(weapon: String)
signal used(what: String)

var hud: HUD
var head := Node3D.new()
var cam := Camera3D.new()
var vm := Node3D.new()              ## viewmodel root, child of the camera
var col := CollisionShape3D.new()
var ray := RayCast3D.new()
var torch := SpotLight3D.new()
var nvg_light := OmniLight3D.new()
var flash := OmniLight3D.new()
var spill := OmniLight3D.new()      ## soft bounce off nearby rock
var vm_light := OmniLight3D.new()   ## lights only the weapon and hands (render layer 2)

var frozen := false
var look_locked := false            ## only while dead or watching the snake camera
var riding := false                 ## carried by the hoist with movement locked
var no_weapons := false
var ui := false                     ## a menu is open while the world keeps running (co-op)
var down := false                   ## co-op: bleeding out, waiting for a squadmate
var gone := false                   ## co-op: bled out, watching until the next checkpoint
var bleed := 0.0
var hp := 100.0
var stress := 0.0
var o2 := 100.0
var battery := 100.0
var mask_air := 100.0
var mask_on := false
var nvg_on := false
var torch_on := false
var crouching := false
var crouch_toggle := false
var height := 1.72
var lean := 0.0
var in_low_o2 := false
var in_gas := false
var wd := 0.0                       ## depth of water at the feet
var under := false                  ## eyes below the surface
var chill := 0.0                    ## 0..100, water takes your warmth
var swim_t := 0.0
var carrying: Node3D = null
var put_down: Callable                ## what F does with nothing in view while carrying
var noise_level := 0.0
var last_noise_t := 0.0
var still_t := 0.0
var god := false
var pack: Array = []                ## salvage carried: [kind, value]
var safe := Vector3.ZERO            ## last firm ground stood on
var safe_t := 0.0
var calm_t := 0.0                   ## time since the last wound
var rise := 0.0                     ## progress of getting up by yourself
var stats := {"shots": 0, "hits": 0, "kills": 0, "dmg": 0.0, "time": 0.0}

var inv := {}
var slots: Array[String] = []
var side := "pistol"               ## what hangs on the belt: a sidearm, or something to swing
var cur := 0
var ammo := {}
var models := {}
var hands := {}
var shield_node: Node3D
var shield_hp := 100.0
var shield_up := 0.0
var ads := 0.0
var fire_cd := 0.0
var state := ""                     ## "", reload, pump, melee, switch, heal
var st := 0.0
var st_len := 1.0
var st_flags := {}
var hit_stop := 0.0              ## the blade stuck for an instant in what it met
var cam_swing := Vector3.ZERO
var melee_pose: Array = []       ## where the weapon was last drawn, so a swing starts from there
var recoil := Vector2.ZERO
var kick := Vector3.ZERO
var sway := Vector2.ZERO
var bob := 0.0
var step_acc := 0.0
var hold_t := 0.0
var focus: Interact = null
var rope := {}
var flinch := Vector2.ZERO
var w_drop := 0.0
var heart_t := 0.0
var halluc_t := 25.0
var breath_t := 0.0
var shake := 0.0
var trig := false

func _ready() -> void:
	collision_layer = 2; collision_mask = 1 | 16 | 32
	var cs := CapsuleShape3D.new(); cs.radius = .30; cs.height = 1.8; col.shape = cs; col.position.y = .9; add_child(col); floor_snap_length = .35; floor_constant_speed = true; floor_max_angle = deg_to_rad(52); physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(head); head.position.y = height; head.add_child(cam); cam.near = .03; cam.far = 160.0; cam.fov = G.settings.fov; cam.add_child(vm); cam.current = true
	ray.target_position = Vector3(0, 0, -2.5); ray.collision_mask = 8 | 1; ray.collide_with_areas = true; cam.add_child(ray)
	torch.spot_range = 26; torch.spot_angle = 27; torch.spot_attenuation = .85; torch.spot_angle_attenuation = .7; torch.light_color = Color(1, .95, .87); torch.shadow_enabled = true; torch.shadow_bias = .05; torch.light_size = .02; torch.light_volumetric_fog_energy = .55; torch.visible = false; torch.position = Vector3(.14, -.10, -.12); cam.add_child(torch)
	nvg_light.omni_range = 60; nvg_light.omni_attenuation = .5; nvg_light.light_energy = 2.6; nvg_light.light_color = Color(.8, 1, .9); nvg_light.light_volumetric_fog_energy = 0.0; nvg_light.light_specular = .1; nvg_light.visible = false; cam.add_child(nvg_light)
	flash.omni_range = 9; flash.light_color = Color(1, .72, .4); flash.light_energy = 0; cam.add_child(flash)
	torch.light_cull_mask = 1; nvg_light.light_cull_mask = 1; cam.add_child(spill); spill.omni_range = 7.5; spill.light_energy = 0; spill.light_cull_mask = 1; spill.light_specular = 0; spill.light_volumetric_fog_energy = 0; spill.light_color = Color(1, .93, .84)
	cam.add_child(vm_light); vm_light.position = Vector3(-.35, .35, .15); vm_light.omni_range = 2.2; vm_light.light_cull_mask = 2; vm_light.light_energy = .12; vm_light.light_volumetric_fog_energy = 0; vm_light.light_color = Color(1, .95, .88)
	hud = HUD.new(); add_child(hud); hud.player = self; G.player = self
	G.settings_changed.connect(func(): cam.fov = G.settings.fov); G.noise.connect(_on_noise)
	equip(G.loadout); hp = G.max_hp()

func equip(l: Dictionary) -> void:
	for c in vm.get_children(): c.queue_free()
	models.clear(); hands.clear(); slots.clear(); state = ""; shield_node = null
	inv = l.gear.duplicate(); inv.nvg = l.nvg; inv.rebreather = l.rebreather; inv.armour = G.ARMOUR[int(l.armour)][2]
	base_kg = G.weight(l); heft()
	if l.primary != "shield": slots.append(l.primary)
	side = l.get("side", "pistol"); slots.append(side); if l.get("axe", false): slots.append("axe")
	for s in slots:
		var m := WeaponModel.create(s, l.att.get(s, {})); vm.add_child(m); m.no_shadow(); m.visible = false; models[s] = m
		var h: Node3D = LevelLoader.fetch("hands_" + s).instantiate(); m.add_child(h); hands[s] = {}
		for q in h.find_children("*", "MeshInstance3D", true, false): hands[s][String(q.name)] = q; q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ammo[s] = G.WEAPONS[s].mag
	if l.primary == "shield":
		shield_node = WeaponModel.create("shield", {}); vm.add_child(shield_node); shield_node.no_shadow(); shield_hp = 100.0
		var hg: Node3D = LevelLoader.fetch("hand_grip").instantiate(); shield_node.add_child(hg); hg.position = Vector3(0, .475, .095); hg.rotation = Vector3(0, 0, PI / 2)
		for q in hg.find_children("*", "MeshInstance3D", true, false): q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if hands[side].has("HandL"): hands[side].HandL.visible = false
	for g in vm.find_children("*", "MeshInstance3D", true, false): g.layers = 2
	_dress()
	cur = 0; _show_cur(); hud.dirty = true

## Something picked up on the way takes the place of what was on the belt, until you are home.
func take_side(id: String) -> void:
	if id == side: return
	var i := slots.find(side); models[side].queue_free(); models.erase(side); hands.erase(side); side = id; slots[i] = id; var m := WeaponModel.create(id, G.loadout.att.get(id, {})); vm.add_child(m); m.no_shadow(); models[id] = m; var h: Node3D = LevelLoader.fetch("hands_" + id).instantiate(); m.add_child(h); hands[id] = {}
	for q in h.find_children("*", "MeshInstance3D", true, false): hands[id][String(q.name)] = q; q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for g in m.find_children("*", "MeshInstance3D", true, false): g.layers = 2
	if not ammo.has(id): ammo[id] = G.WEAPONS[id].mag
	_dress(); state = ""; cur = i; _show_cur(); _start("switch", .45); hud.dirty = true

var base_kg := 0.0
func heft() -> void: w_drop = clampf((base_kg + Salvage.kg(pack)) / G.cap(), .3, 1.40); hud.dirty = true ## every kilo makes you slower and louder
func stow(k: String, v: int) -> void: pack.append([k, v]); heft(); Snd.play("pickup"); hud.toast("%s   %s      PACK %d / %d" % [Salvage.title(k).to_upper(), Salvage.money(v), Salvage.used(pack), G.space()]); used.emit("salvage")
func lose_pack() -> void: ## dead: it stays here
	if G.level is Mission: Net.ask("_sal_bag", [pack, safe if safe != Vector3.ZERO else global_position, Net.me(), G.appearance.callsign])
	pack = []; heft()
func _drop_one() -> void: ## put down whatever is worth least
	if pack.is_empty(): hud.toast("NOTHING IN THE PACK"); return
	if not G.level is Mission or riding or rope.size() > 0: return
	var b := 0; for i in pack.size(): if int(pack[i][1]) < int(pack[b][1]): b = i
	var q: Array = pack[b]; pack.remove_at(b); heft(); Snd.play("pickup", -4, .8); hud.toast("LEFT THE %s" % Salvage.title(q[0]).to_upper()); Net.ask("_sal_drop", [q[0], q[1], global_position - basis.z * .6 + Vector3.UP * .2])

## Sleeves take the colour of the operator's suit.
func _dress() -> void:
	var f: ShaderMaterial = load("res://materials/fabric.tres").duplicate(); f.set_shader_parameter("col", Color(Appearance.SUIT[G.appearance.suit][1]).darkened(.25))
	for m in vm.find_children("Hand*", "MeshInstance3D", true, false) + vm.find_children("Arm*", "MeshInstance3D", true, false):
		for i in m.mesh.get_surface_count():
			if m.mesh.surface_get_material(i).resource_name == "fabric": m.set_surface_override_material(i, f)

func disarm(on: bool) -> void: no_weapons = on; vm.visible = not on

func wid() -> String: return slots[cur]
func wm() -> WeaponModel: return models[wid()]
func _show_cur() -> void:
	for s in models: models[s].visible = s == wid()
	hud.scope = 0.0
	if shield_node: shield_node.visible = shield_hp > 0 and wid() not in G.TWO_HANDED
	_torch_refresh()

## Looking is separate from `frozen`, so the view stays free in cutscenes, lifts and rides.
func _input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and not look_locked: look(e.screen_relative * .0021 * G.settings.sens * lerpf(1.0, .62 if wm().optic != "scope" else .32, ads))

func face(to: Vector3) -> void:
	var d := to - global_position; rotation.y = atan2(-d.x, -d.z); head.rotation.x = 0.0

func look(d: Vector2) -> void:
	if G.settings.invert: d.y = -d.y
	rotation.y -= d.x; head.rotation.x = clampf(head.rotation.x - d.y, -1.48, 1.48); sway = (sway - d * .55).limit_length(.07)

func act(n: String) -> bool: return not frozen and not ui and Input.is_action_just_pressed(n)
func held(n: String) -> bool: return not frozen and not ui and Input.is_action_pressed(n)

var _p0 := Vector3.ZERO
var _p1 := Vector3.ZERO
func _physics_process(dt: float) -> void:
	stats.time += dt; _p0 = _p1; if riding or rope.size() > 0: mant = {}
	if riding: velocity = Vector3.ZERO
	elif rope.size() > 0: _rope_move(dt)
	elif mant.size() > 0: _mantle_move(dt)
	else: _walk(dt)
	safe_t -= dt; if safe_t <= 0.0 and is_on_floor() and not riding and rope.is_empty(): safe_t = .4; safe = global_position
	_vitals(dt); _p1 = global_position; if _p0.distance_to(_p1) > .8: _p0 = _p1

func _walk(dt: float) -> void:
	var iv := Vector2.ZERO if frozen or ui else Input.get_vector("left", "right", "fwd", "back")
	if act("crouch_t"): crouch_toggle = not crouch_toggle
	var want: bool = held("crouch") or crouch_toggle
	if crouching and not want and _blocked_above(): want = true
	crouching = want
	var h := .42 if down else 1.02 if crouching else 1.72; height = move_toward(height, h, dt * 4.2); var cs: CapsuleShape3D = col.shape; cs.height = maxf(.62, height + .08); col.position.y = cs.height * .5
	var mult := 1.12 - w_drop * .34; if carrying: mult *= .72
	wd = water_depth(); under = wd > height + .02; if wd > .05: mult *= lerpf(.80, .56, clampf(wd / 1.4, 0, 1))
	if wd > 1.28: _swim(dt, iv, mult); return
	var sprinting: bool = held("sprint") and iv.y < -.1 and not crouching and ads < .3 and shield_up < .3 and not carrying and state != "heal"
	var sp: float = (1.55 if crouching else (5.0 if sprinting else 2.9)) * mult * lerpf(1.0, .55, maxf(ads, shield_up)); if state == "heal": sp *= .4
	sp *= 1.0 - busy * .75
	var dir := (basis * Vector3(iv.x, 0, iv.y)).limit_length(1.0); var acc := 14.0 if is_on_floor() else 2.0
	var hv := Vector2(velocity.x, velocity.z).move_toward(Vector2(dir.x, dir.z) * sp, acc * dt * maxf(1.0, sp * .6)); velocity.x = hv.x; velocity.z = hv.y # as one vector: turning a corner is not a way to go faster
	if is_on_floor():
		ledge_t -= dt
		if ledge_t <= 0.0: ledge_t = .12; ledge = find_ledge(global_position, -basis.z) if not frozen else {}
		if act("jump"):
			var l := find_ledge(global_position, -basis.z)
			if l.size() > 0 and carrying: hud.toast("HANDS FULL")
			elif l.size() > 0 and state != "heal": _mantle_start(l); return
			elif not crouching and not carrying: velocity.y = 3.7; emit_noise(5.0)
	else: velocity.y -= 11.5 * dt
	step_hold -= dt
	if is_on_floor() and dir.length() > .1: _step_up(dir.normalized())
	if step_hold > 0.0 and velocity.y < 0.0: velocity.y = 0.0
	var vy := velocity.y; var air := not is_on_floor() and step_hold <= 0.0; var full := Vector2(velocity.x, velocity.z); var pay := 0.0
	if owed > 0.0 and full.length() > .1: pay = minf(owed, full.length() * dt * .8); owed -= pay; var sl := 1.0 - pay / (full.length() * dt); velocity.x *= sl; velocity.z *= sl # the ground gained by lifting a foot onto something is given back over the next few frames
	move_and_slide()
	if pay > 0.0 and not is_on_wall(): velocity.x = full.x; velocity.z = full.y
	if full.length() < .1: owed = 0.0
	if air and is_on_floor() and vy < -3.0: _step(true); if vy < -8.0: hurt((-vy - 8.0) * 14.0, global_position, true)
	var v := Vector2(velocity.x, velocity.z).length()
	if v > .4 and is_on_floor():
		still_t = 0.0; bob += dt * v * 2.05; step_acc += v * dt
		if step_acc > (1.15 if crouching else 1.65 if not sprinting else 2.05): step_acc = 0.0; _step(false, sprinting)
	else: still_t += dt
	var tl: float = 0.0 if frozen or carrying else Input.get_axis("lean_l", "lean_r"); lean = move_toward(lean, tl, dt * 4.5)

## Out of your depth. The kit is heavy: you sink unless you hold jump, and walk along the bottom if you like.
func _swim(dt: float, iv: Vector2, mult: float) -> void:
	var dir := (basis * Vector3(iv.x, 0, iv.y)).limit_length(1.0); var sp := 2.5 * mult / .56 * (.62 + .25 * float(held("sprint"))); sp *= 1.0 - busy * .75
	velocity.x = move_toward(velocity.x, dir.x * sp, 6.0 * dt); velocity.z = move_toward(velocity.z, dir.z * sp, 6.0 * dt); var up := held("jump"); var top := 1.42; var wall := false
	if up and iv.y < 0: # against a ledge you can haul yourself higher
		wall = not _hit(global_position + Vector3.UP * .7, global_position + Vector3.UP * .7 - basis.z * .75).is_empty()
		if wall: top = .80
	var vy := (clampf((wd - top) * 4.0, -.6, 1.7) if up else -1.6 if held("crouch") else -.65); if not up and iv.length() > .1 and (is_on_wall() or is_on_floor() and get_floor_normal().y < .93): vy = 1.1 # push off the rock and carry on
	velocity.y = move_toward(velocity.y, vy, 5.0 * dt)
	ledge_t -= dt
	if up and ledge_t <= 0.0 and not carrying and not frozen:
		ledge_t = .12; var l := find_ledge(global_position, -basis.z)
		if l.size() > 0 and wall: _mantle_start(l); return
	move_and_slide(); var v := velocity.length()
	if v > .6 and (iv.length() > .1 or up): still_t = 0.0; bob += dt * 1.6; swim_t += v * dt; if swim_t > 2.2: swim_t = 0.0; Snd.play("step_water" + str(randi() % 4), -15 if under else -9, .8); emit_noise(5.0 if under else 8.5); if not under: FX.ripple(global_position + Vector3.UP * wd, 1.2)
	else: still_t += dt
	lean = move_toward(lean, 0, dt * 4.5); if not used_swim: used_swim = true; hud.toast("HOLD  [%s]  TO SWIM UP" % G.key("jump"))
var used_swim := false

func _chill(dt: float) -> void:
	if G.level == null or not G.level.cold: return
	var by: bool = G.level.warm.any(func(q): return q.distance_to(global_position) < 3.4)
	if wd > .30 and not god: chill = minf(100.0, chill + dt * (.55 + 1.0 * clampf((wd - .5) / 1.0, 0, 1)))
	else: chill = maxf(0.0, chill - dt * (15.0 if by else 3.2))
	if chill > 70.0: shake = maxf(shake, .12 * (chill - 70.0) / 30.0)
	if chill >= 100.0: hurt(dt * 2.6, global_position, true, true)

# ------------------------------------------------------------------ small ledges
const STEP := .41                   ## anything lower than this you just walk up
var step_hold := 0.0
var owed := 0.0
var step_off := 0.0                 ## the eyes catch up smoothly with the feet
## Kerbs, sills, stairs and stones: if the way ahead is blocked low down and clear above, put the feet on top.
func _step_up(d: Vector3) -> void:
	var reach := .38
	var kc := KinematicCollision3D.new()
	if not test_move(global_transform, d * .06, kc) or kc.get_normal().y > .64: return # a slope is not a step: the feet manage that alone
	var c := global_position + d * reach; var h := _hit(c + Vector3.UP * (STEP + .06), c + Vector3.UP * .03)
	if h.is_empty(): c = global_position + d * (reach + .12); h = _hit(c + Vector3.UP * (STEP + .06), c + Vector3.UP * .03)
	if h.is_empty() or h.normal.y < .7 or h.collider.has_meta("no_mantle") or h.collider.collision_layer & 32: return
	var up: float = h.position.y - global_position.y
	if up < .03 or up > STEP: return
	var hi := global_transform.translated(Vector3.UP * (up + .02))
	if test_move(global_transform, Vector3.UP * (up + .02)) or test_move(hi, d * .12): return
	global_position += Vector3.UP * (up + .02) + d * .10; owed += .10; step_off -= up + .02; step_hold = .14; velocity.y = 0.0; _p1 = global_position; _p0 = global_position

# ------------------------------------------------------------------ mantle
const MANTLE_MIN := .42             ## lower than this and an ordinary step or jump does it
const MANTLE_MAX := 1.30            ## about chest height; mesh screens (1.4) and shelving stay barriers
var mant := {}                      ## the climb under way: a, c, top, t, len, last
var mant_w := 0.0                   ## 0..1, how far the gun has dropped out of the way
var ledge := {}                     ## what is climbable right now, for the on-screen hint
var ledge_t := 0.0

func _hit(a: Vector3, b: Vector3) -> Dictionary: return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 1 | 32))

func _fits(feet: Vector3, h: float) -> bool: ## room for a body of this height standing here
	var s := CapsuleShape3D.new(); s.radius = .27; s.height = h; var q := PhysicsShapeQueryParameters3D.new(); q.shape = s; q.collision_mask = 1 | 4 | 32; q.transform.origin = feet + Vector3.UP * (h * .5 + .05); return get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()

func _floor_at(p: Vector3, up: float, down: float) -> Dictionary:
	var h := _hit(p + Vector3.UP * up, p + Vector3.DOWN * down); return h if h and h.normal.y > .7 else {}

## Looks for something to climb in front of `feet`. Returns {} unless the whole move is safe: a solid edge,
## headroom all the way, and firm ground (or a wide enough top) to finish on. Never lets go over a drop.
func find_ledge(feet: Vector3, fwd: Vector3) -> Dictionary:
	var f := Vector3(fwd.x, 0, fwd.z).normalized(); var d := 9.0
	for h in [.36, .62, .90, 1.16]:
		var r := _hit(feet + Vector3.UP * h, feet + Vector3.UP * h + f * .85)
		if r:
			if r.collider.has_meta("no_mantle") or r.collider.collision_layer & 32: return {}
			d = minf(d, Vector2(r.position.x - feet.x, r.position.z - feet.z).length())
	if d > 1.0: return {}
	var top := {}
	for e in [.05, .16, .28]:
		var q: Vector3 = feet + f * (d + e); top = _hit(q + Vector3.UP * (MANTLE_MAX + .25), q + Vector3.UP * .2)
		if top and top.normal.y > .7 and not (top.collider.has_meta("no_mantle") or top.collider.collision_layer & 32): break
		top = {}
	if top.is_empty(): return {}
	var h: float = top.position.y - feet.y
	if h < MANTLE_MIN or h > MANTLE_MAX: return {}
	var up := Vector3.UP * (h + .04)
	if not _fits(feet + up, 1.0) or not _fits(feet + f * d + up, 1.0): return {}
	# over it: the far side drops back to about our own level
	for i in 8:
		var s := d + .2 + i * .14; var g := _hit(feet + f * s + Vector3.UP * (h + .25), feet + f * s + Vector3.DOWN * .75)
		if g and g.position.y > top.position.y + .12: break
		if g and g.position.y > top.position.y - .30: continue
		var land := feet + f * (s + .34); var fl := _floor_at(land, h - .05, .7)
		if fl.is_empty() or absf(fl.position.y - feet.y) > .65 or not _fits(feet + f * s + up, 1.0): break
		land.y = fl.position.y + .01
		if _fits(land, 1.0): return {"a": feet, "c": land, "top": h, "over": true, "f": f}
		break
	# onto it: only if the top holds both feet
	var on := feet + f * (d + .34); on.y = top.position.y
	for o in [Vector3(.15, 0, .15), Vector3(-.15, 0, .15), Vector3(.15, 0, -.15), Vector3(-.15, 0, -.15), Vector3.ZERO]:
		var g := _floor_at(on + o, .25, .16)
		if g.is_empty(): return {}
		on.y = maxf(on.y, g.position.y)
	on.y += .01
	if on.y - feet.y > MANTLE_MAX + .1 or not _fits(on, 1.0): return {}
	return {"a": feet, "c": on, "top": h, "over": false, "f": f}

func _mantle_start(l: Dictionary) -> void:
	mant = l; mant.t = 0.0; mant.len = (.62 + float(l.top) * .22) * (.85 + w_drop * .30); mant.last = global_position; velocity = Vector3.ZERO; ledge = {}
	Snd.play("melee", -9, .8); emit_noise(4.0 + 3.0 * w_drop); used.emit("mantle")

func _mantle_move(dt: float) -> void:
	if global_position.distance_to(mant.last) > .2: mant = {}; return # something else moved us: a checkpoint, a lift, a script
	mant.t += dt; var k := clampf(mant.t / mant.len, 0, 1); var a: Vector3 = mant.a; var c: Vector3 = mant.c
	var p := a.lerp(c, smoothstep(.16, 1.0, k)); var peak: float = a.y + mant.top + .05
	p.y = lerpf(a.y, peak, smoothstep(0, .48, k)); p.y = lerpf(p.y, c.y, smoothstep(.66 if mant.over else .55, 1.0, k))
	height = move_toward(height, 1.02 if k < .7 else 1.3, dt * 4.0); var cs: CapsuleShape3D = col.shape; cs.height = height + .08; col.position.y = cs.height * .5; still_t = 0.0; lean = move_toward(lean, 0, dt * 6)
	if k > .42 and not mant.has("s"): mant.s = 1; Snd.play("step_rock" + str(randi() % 4), -9, .8)
	global_position = p; mant.last = p
	if k >= 1.0: velocity = Vector3.ZERO if frozen else mant.f * 1.4; crouching = true; mant = {}; _step(true) # stands up by itself where there is headroom

func _blocked_above() -> bool:
	var q := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * .9, global_position + Vector3.UP * 1.85, 1); return not get_world_3d().direct_space_state.intersect_ray(q).is_empty()

func water_depth() -> float:
	return G.level.depth_at(global_position) if is_instance_valid(G.level) and G.level is LevelBase else 0.0

func surface() -> String:
	if wd > .05: return "water"
	if G.level and G.level.has_method("surface_at"):
		var s: String = G.level.surface_at(global_position); if s != "": return s
	var q := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * .3, global_position + Vector3.DOWN * .4, 1); var r := get_world_3d().direct_space_state.intersect_ray(q)
	return r.collider.get_meta("surf", "rock") if r else "rock"

func _step(land := false, sprint := false) -> void:
	var s := surface(); var n: String = {"rock": "step_rock", "wood": "step_rock", "metal": "step_metal", "water": "step_water", "rubber": "step_rock", "snow": "step_rock"}.get(s, "step_rock")
	var base: float = {"rock": 5.0, "wood": 5.0, "metal": 8.5, "water": 9.5, "rubber": 2.4, "snow": 2.8}.get(s, 5.0)
	var k := 2.4 if land else (.26 if crouching else (2.5 if sprint else 1.0)); k *= .8 + w_drop * .35
	Snd.play(n + str(randi() % 4), linear_to_db(clampf(k * .30, .05, .9)) - (6.0 if s in ["rubber", "snow"] else 0.0), randf_range(.92, 1.08) * (.62 if s == "snow" else 1.0)); emit_noise(base * k)
	if s == "water": FX.ripple(global_position + Vector3.UP * wd, 1.0 if not sprint else 1.6); if land or sprint: Snd.play("splash", -9 if land else -15, randf_range(.9, 1.1))

func emit_noise(r: float) -> void:
	noise_level = maxf(noise_level, r); last_noise_t = stats.time; G.make_noise(global_position + Vector3.UP * .4, r, self)

func _on_noise(pos: Vector3, r: float, src: Node) -> void:
	if src != self and pos.distance_to(global_position) < r: noise_level = maxf(noise_level, r * .4)

# ------------------------------------------------------------------ rope
func attach_rope(pt: Vector3, top_y: float, bot_y: float, on_bottom: Callable, on_top: Callable) -> void:
	rope = {"x": pt.x, "z": pt.z, "top": top_y, "bot": bot_y, "b": on_bottom, "t": on_top, "v": 0.0, "ph": 0.0}; velocity = Vector3.ZERO; height = 1.72; head.position.y = height; crouch_toggle = false; crouching = false
	if carrying == null: select(slots.find(side))
	Snd.play("lever", -6)

func _rope_move(dt: float) -> void:
	var iv := 0.0 if frozen or ui else Input.get_axis("back", "fwd"); var fast := held("sprint"); var lim := (1.9 if iv > 0 else 3.4 if fast else 2.2) * (.72 if carrying else 1.0)
	rope.v = move_toward(rope.v, iv * lim, dt * 5.0); rope.ph += dt * (1.1 + absf(rope.v)); var y: float = clampf(global_position.y + rope.v * dt, rope.bot, rope.top)
	var sw := Vector3(sin(rope.ph * .8), 0, cos(rope.ph * .63)) * .16; var t := Vector3(rope.x, y, rope.z) + sw; global_position = global_position.lerp(Vector3(t.x, y, t.z), minf(1.0, dt * 6.0)); global_position.y = y
	if absf(rope.v) > .4: step_acc += absf(rope.v) * dt; still_t = 0.0; if step_acc > 1.5: step_acc = 0.0; Snd.play("step_metal" + str(randi() % 4), -16, randf_range(1.2, 1.5)); emit_noise(6.0 if fast else 3.0)
	if y <= rope.bot + .02 and rope.v <= 0.0 and iv < 0.0: _rope_end(rope.b)
	elif y >= rope.top - .02 and iv > 0.0 and rope.v > 0.0: _rope_end(rope.t)

func _rope_end(cb: Callable) -> void:
	rope = {}; Snd.play("lever", -8, 1.3)
	if cb.is_valid(): cb.call()

# ------------------------------------------------------------------ vitals
func _vitals(dt: float) -> void:
	noise_level = move_toward(noise_level, 0.0, dt * maxf(6.0, noise_level * 2.2))
	if riding or rope.size() > 0 or mant.size() > 0: wd = water_depth(); under = false
	_chill(dt); calm_t += dt; var rg := G.up("regen"); if rg > 0 and calm_t > 10.0 and hp > 0 and hp < G.max_hp() * [0, .5, .75, 1.0][rg]: hp = minf(G.max_hp(), hp + dt * [0, .7, 1.1, 1.6][rg])
	if (in_low_o2 or under) and not (mask_on and mask_air > 0): o2 = maxf(0, o2 - dt * 8.0)
	else: o2 = minf(100, o2 + dt * 16)
	if o2 <= 0: hurt(dt * 9.0, global_position, true, true)
	if mask_on: mask_air = maxf(0, mask_air - dt * (.55 if in_low_o2 or under else .30)); if mask_air <= 0 and not st_flags.has("mw"): hud.toast("REBREATHER EMPTY"); st_flags.mw = 1
	var use := (.16 if torch_on else 0.0) + (.20 if nvg_on else 0.0); battery = maxf(0, battery - use * dt)
	if battery <= 0 and (torch_on or nvg_on): torch_on = false; nvg_on = false; _torch_refresh(); hud.toast("BATTERY DEAD  -  [%s] SWAP" % G.key("battery")); Snd.play("torch")
	var dark := 1.0 if not torch_on and not nvg_on and G.level and G.level.get("dark") == true else 0.0; var near := 99.0
	for c in get_tree().get_nodes_in_group("creature"): if c.alive: near = minf(near, c.global_position.distance_to(global_position))
	var tgt := clampf(dark * .22 + clampf(1.0 - near / 14.0, 0, 1) * .75 + maxf(0.0, 100.0 - hp) * .0035 + (.3 if o2 < 60 else 0.0), 0, 1); stress = move_toward(stress, tgt, dt * (.16 if tgt > stress else .045))
	Snd.muffle(.9 if under else maxf(.10 if mask_on else 0.0, stress * .22 + (1.0 - o2 / 100.0) * .8))
	heart_t -= dt; if stress > .42 and heart_t <= 0: heart_t = lerpf(1.25, .52, stress); Snd.play("heart", lerpf(-22, -9, stress))
	breath_t -= dt
	if breath_t <= 0:
		breath_t = 4.1 if mask_on else lerpf(5.5, 2.4, stress)
		if mask_on: Snd.play("mask_breath", -12)
		elif stress > .5 or o2 < 70: Snd.play("breath", -14)
		if stress > .72: emit_noise(2.6)
	halluc_t -= dt * (stress * 2.0 if stress > .45 else 0.0)
	if halluc_t <= 0: halluc_t = randf_range(14, 34); Snd.here(["whisper", "cr_click0", "cr_click2", "step_rock1", "cr_growl1"].pick_random(), global_position - basis.z.rotated(Vector3.UP, randf_range(1.8, 4.4)) * -randf_range(3, 7), -8)

func hurt(d: float, from: Vector3, raw := false, quiet := false) -> void:
	if hp <= 0 or god: return
	if not raw:
		if blocks(from):
			shield_hp = maxf(0, shield_hp - d * .55); Snd.play("shield_hit", -1); kick += Vector3(0, -.02, .10); shake = maxf(shake, .5); emit_noise(22); hud.hurt_from(from, true); used.emit("block")
			if shield_hp <= 0: hud.toast("SHIELD BROKEN"); shield_node.visible = false
			return
		if guard > .6 and (-basis.z).dot(((from - global_position) * Vector3(1, 0, 1)).normalized()) > .35: d *= .35; wind = maxf(0.0, wind - 24.0); wind_t = 1.0; Snd.play("shield_hit", -6, 1.3); kick += Vector3(0, .02, .08); used.emit("guard")
		d *= 1.0 - float(inv.armour)
	hp -= d; stats.dmg += d; calm_t = 0.0
	if not quiet: hud.hurt_from(from, false); Snd.play("impact_flesh", 0); shake = maxf(shake, .8); flinch += Vector2(randf_range(-.05, .05), randf_range(-.02, .06)); stress = minf(1, stress + .14)
	else: hud.pain = maxf(hud.pain, .25); hud.harm(); if int(stats.time / 1.6) != int((stats.time - get_physics_process_delta_time()) / 1.6): Snd.play("cough%d" % (randi() % 3) if not under else "breath", -10)
	if state == "heal": state = ""
	if hp <= 0 and (Net.on or _wind()): _go_down(); return
	if hp <= 0: hp = 0; frozen = true; look_locked = true; Snd.play("sting"); died.emit()

# ------------------------------------------------------------------ co-op: down, up again, or watching
const BLEED := 45.0
func _wind() -> bool: return G.up("revive") > 0 and not Salvage.risen and G.level is Mission
func can_rise() -> bool: return down and not gone and _wind()
## Down, with an injector in your arm: hold F. In single-player it is that or nothing.
func _second_wind(dt: float) -> void:
	if not can_rise() or bleed <= 0.0: rise = 0.0; return
	rise = rise + dt if Input.is_action_pressed("use") and not ui else maxf(0.0, rise - dt * 2.0)
	if rise < 2.4: return
	rise = 0.0; Salvage.risen = true; revive(G.max_hp() * .5); calm_t = 0.0; shake = 1.0; hud.toast("SECOND WIND.  THERE IS NOT ANOTHER ONE"); used.emit("rise")
	for c in get_tree().get_nodes_in_group("creature"): if c.global_position.distance_to(global_position) < 4.5: c.stagger(2.6, (c.global_position - global_position).normalized())
func _go_down() -> void:
	hp = 0; down = true; rise = 0.0; bleed = BLEED if Net.on else 14.0; frozen = true; mant = {}; state = ""; vm.visible = false; Snd.play("sting", -4)
	if rope.size() > 0: global_position.y = rope.bot + .1; rope = {}
	if carrying and put_down.is_valid(): put_down.call()
	create_tween().tween_property(self, "height", .42, .6).set_ease(Tween.EASE_IN)
	if Net.host: Net.wipe_check()

func revive(to: float) -> void:
	hp = to; down = false; gone = false; frozen = false; bleed = 0.0; crouch_toggle = false; vm.visible = not no_weapons; cam.top_level = false; cam.transform = Transform3D.IDENTITY; Snd.play("heal", -6); hud.dirty = true

func _fallen(dt: float) -> void:
	_second_wind(dt)
	if down and not gone:
		bleed -= dt; height = maxf(.42, height - dt)
		if bleed <= 0.0 and not Net.on: down = false; look_locked = true; died.emit(); return
		if bleed <= 0.0: gone = true; lose_pack(); hud.toast("YOU ARE OUT UNTIL THE NEXT CHECKPOINT"); if Net.host: Net.wipe_check()
	if gone: # look over a squadmate's shoulder
		var m = Net.squad().filter(func(p): return p != self)
		if m.size() > 0: var o: Node3D = m[0]; var b := Basis.from_euler(Vector3(head.rotation.x * .6, rotation.y, 0)); var eye := o.global_position + Vector3.UP * 1.65; var want := eye + b * Vector3(.35, .15, 1.9); var h := _hit(eye, want); cam.top_level = true; cam.global_transform = Transform3D(b, want if h.is_empty() else eye.lerp(h.position, .85))

func net_state() -> PackedFloat32Array: ## what squadmates need to draw this operator
	var hoist = G.level.get("hoist"); var inside: bool = hoist != null and is_instance_valid(hoist) and hoist.inside(global_position); var p: Vector3 = hoist.n.to_local(global_position) if inside else global_position
	var v := Vector3(velocity.x, 0, velocity.z) if rope.is_empty() and mant.is_empty() else Vector3.ZERO; var f := 0
	if torch_on: f |= 1
	if nvg_on: f |= 2
	if crouching: f |= 4
	if ads > .4: f |= 8
	if state == "reload": f |= 16
	if shield_up > .5: f |= 32
	if rope.size() > 0: f |= 64
	if down: f |= 128
	if gone: f |= 256
	if mask_on: f |= 512
	if carrying: f |= 1024
	if inside: f |= 2048
	if mant.size() > 0: f |= 4096
	if no_weapons: f |= 8192
	if can_rise(): f |= 16384
	if state in ["swing", "heavy", "chop", "melee"]: f |= 32768
	return PackedFloat32Array([p.x, p.y, p.z, rotation.y, head.rotation.x, height, v.x, v.z, f, {"pistol": 0, "axe": 2, "machete": 3, "wrench": 4, "fireaxe": 5, "knife": 6, "bat": 7, "spear": 8, "sledge": 9}.get(wid(), 1), hp, stress, still_t, Net.place()])

func blocks(from: Vector3) -> bool:
	if shield_node == null or shield_hp <= 0 or shield_up < .6: return false
	var d := from - global_position; d.y = 0; return (-basis.z).dot(d.normalized()) > .25

# ------------------------------------------------------------------ per-frame: weapons, view, gear
func _process(dt: float) -> void:
	var js := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y))
	if js.length() > .15 and not look_locked: look(js * js.length() * dt * 2.6 * G.settings.sens * lerpf(1.0, .5, ads))
	_view(dt); _interact(dt); _gear(); if down: _fallen(dt)
	if not no_weapons: _weapon(dt)
	fire_cd -= dt; flash.light_energy = move_toward(flash.light_energy, 0, dt * 70)

func _gear() -> void:
	if act("torch"): torch_on = not torch_on and battery > 0; Snd.play("torch"); _torch_refresh(); used.emit("torch")
	if act("nvg"):
		if not inv.nvg: hud.toast("NO NIGHT VISION IN LOADOUT")
		elif battery > 0: nvg_on = not nvg_on; Snd.play("nvg" if nvg_on else "torch"); _torch_refresh(); used.emit("nvg")
	if act("mask"):
		if not inv.rebreather: hud.toast("NO REBREATHER IN LOADOUT")
		else: mask_on = not mask_on; Snd.play("pickup"); breath_t = .6; used.emit("mask")
	if act("battery"):
		if inv.battery > 0 and battery < 95: inv.battery -= 1; battery = 100; Snd.play("mag_in"); hud.toast("BATTERY SWAPPED"); used.emit("battery")
	if act("medkit") and state == "" and rope.is_empty():
		if inv.medkit <= 0: hud.toast("NO TRAUMA KITS")
		elif hp > G.max_hp() - 4: hud.toast("YOU ARE NOT HURT")
		else: _start("heal", 2.8); Snd.play("heal")
	if act("noisemaker"): _throw("noisemaker")
	if act("flare"): _throw("flare")
	if act("chem"): _throw("chem")
	if act("frag"): _throw("frag")
	if act("mine"): _lay_mine()
	if act("drop"): _drop_one()

func _torch_refresh() -> void:
	if models.is_empty(): return
	var wl: bool = wm().lamp_mesh != null or shield_node != null; torch.visible = torch_on; torch.light_energy = 11.0 if wl else 5.5; torch.spot_range = 34 if wl else 20; torch.spot_angle = 33 if wl else 40; spill.light_energy = .42 if torch_on and wl else .26 if torch_on else 0.0; vm_light.light_energy = .55 if torch_on else .16; wm().set_lamp(torch_on)
	nvg_light.visible = nvg_on; if G.level is LevelBase: G.level.murk(under)

## A mine goes on firm ground in front of you, not on a wall and not in the air.
var mine_n := 0
func _lay_mine() -> void:
	if inv.get("mine", 0) <= 0: hud.toast("NONE LEFT"); return
	if not is_on_floor() or carrying or riding or no_weapons or busy > .1: return
	var p := global_position - basis.z * .85; var f := _floor_at(p, .6, .7)
	if f.is_empty() or _hit(global_position + Vector3.UP * .5, p + Vector3.UP * .5): hud.toast("NO ROOM FOR IT HERE"); return
	inv.mine -= 1; mine_n += 1; hud.dirty = true; var at: Vector3 = f.position; Net.toss.call_deferred("mine", at, Vector3(Net.me() % 100000, mine_n, rotation.y), f.normal); Mine.lay(at, f.normal, rotation.y, "mine_%d_%d" % [Net.me() % 100000, mine_n]); used.emit("mine")

func _throw(what: String) -> void:
	if what == "frag" and (no_weapons or carrying): return
	if inv.get(what, 0) <= 0: hud.toast("NONE LEFT"); return
	inv[what] -= 1; Net.toss.call_deferred(what, cam.global_position - cam.global_basis.z * .5, -cam.global_basis.z * (11.0 if what == "noisemaker" else 8.5) + Vector3.UP * 2.0 + velocity * .5, Vector3.ONE * 4.0); var t := Throwable.new(); t.kind = what; G.level.add_child(t); t.global_position = cam.global_position - cam.global_basis.z * .5; t.linear_velocity = -cam.global_basis.z * (11.0 if what == "noisemaker" else 8.5) + Vector3.UP * 2.0 + velocity * .5; t.angular_velocity = Vector3(randf(), randf(), randf()) * 9.0; Snd.play("melee", -8); used.emit(what); kick += Vector3(-.05, -.04, 0)

func select(i: int) -> void:
	if i < 0 or i >= slots.size() or i == cur or (carrying and slots[i] != side): return
	cur = i; _show_cur(); _start("switch", .45); Snd.play("pickup", -8, 1.2)

func _start(s: String, t: float) -> void: state = s; st = 0.0; st_len = t; st_flags = {}

## The trigger only counts if it was pressed fresh, during play. A click that closed a menu, refocused the window
## or happened during an interaction never fires, even if the button is still held when control returns.
var trig_ok := false
var trig_wait := .15
var using := false
func _guard(dt: float) -> void:
	var loose: bool = DisplayServer.get_name() != "headless" and (Input.mouse_mode != Input.MOUSE_MODE_CAPTURED or not DisplayServer.window_is_focused())
	if ui or frozen or using or loose: trig_ok = false; trig_wait = .15
	elif not Input.is_action_pressed("fire"): trig_wait -= dt; trig_ok = trig_ok or trig_wait <= 0.0
func _notification(n: int) -> void:
	if n == NOTIFICATION_UNPAUSED or n == NOTIFICATION_APPLICATION_FOCUS_IN: trig_ok = false; trig_wait = .15

func _weapon(dt: float) -> void:
	_guard(dt)
	var id := wid(); var w: Dictionary = G.WEAPONS[id]; var m := wm()
	if act("w1"): select(0)
	if act("w2"): select(slots.find(side))
	if act("w3"): select(slots.find("axe"))
	guard = move_toward(guard, 1.0 if held("aim") and w.get("side", false) and w.has("melee") and state == "" and shield_node == null and not carrying and wind > 5.0 else 0.0, dt * 6.0); wind_t -= dt; if wind_t <= 0.0: wind = minf(100.0, wind + dt * (34.0 if guard < .1 else 10.0))
	var aim := held("aim") and state != "melee" and mant.is_empty()
	mant_w = move_toward(mant_w, 0.0 if mant.is_empty() else 1.0, dt * 5.0); if mant_w > .15: fire_cd = maxf(fire_cd, .08)
	if shield_node: shield_node.visible = shield_hp > 0 and id not in G.TWO_HANDED and carrying == null # it goes on your back while that arm is full
	if hands[side].has("HandL"): hands[side].HandL.visible = shield_node == null and carrying == null
	if hands[side].has("ArmL"): hands[side].ArmL.visible = shield_node == null and carrying == null # one-handed, for the same reason
	var sh := shield_node != null and not carrying and id not in G.TWO_HANDED and shield_hp > 0 and shield_node.visible
	shield_up = move_toward(shield_up, 1.0 if sh and aim else 0.0, dt * 4.5); ads = move_toward(ads, 1.0 if aim and not sh and state in ["", "pump"] else 0.0, dt * (5.0 - w_drop * 1.4))
	if state != "":
		if hit_stop > 0.0: hit_stop -= dt
		else: st += dt
		_anim_state(id, w, m)
		if st >= st_len and state != "": _end_state(id, w)
	if w.get("side", false) and w.has("melee"): ads = 0.0; _side_ready(id, w, dt); return
	if w.get("melee", false): _axe_ready(); return
	var pull := held("fire") and trig_ok; var semi: bool = w.auto or not trig
	if pull and state == "reload" and id == "shotgun" and ammo[id] > 0 and not trig: state = ""; m.parts.Shell.visible = false
	if pull and semi and fire_cd <= 0 and state == "" and busy < .3:
		if ammo[id] > 0: _fire(id, w, m)
		elif not trig: Snd.play(_mech("dry"), -4); emit_noise(2); hud.toast("EMPTY  -  [%s] RELOAD" % G.key("reload"))
	trig = pull
	if act("reload") and state == "" and ammo[id] < w.mag:
		if inv.get(w.ammo, 0) > 0 or (id == "shotgun" and inv.get("loose", 0) > 0): _start("reload", w.reload); ads = 0; hud.dirty = true
		else: hud.toast("NO SPARE AMMO")
	if act("melee") and state == "": _start("melee", .55); Snd.play("melee", -4)

func _axe_ready() -> void:
	var pull := held("fire") and trig_ok
	if (pull and not trig or act("melee")) and state == "" and busy < .3 and fire_cd <= 0: _start("chop", 1.0); Snd.play("axe_swing", -5, randf_range(.94, 1.06))
	trig = pull

# ------------------------------------------------------------------ melee sidearms: a tap is a quick swing, holding winds up a heavy one, aim guards
var wind := 100.0                   ## breath left for swinging
var wind_t := 0.0
var wind_up := 0.0                  ## 0..1, how far back a heavy blow is drawn
var guard := 0.0
var hand := 1.0                     ## which way the next cut goes
func _side_ready(id: String, w: Dictionary, dt: float) -> void:
	var pull := held("fire") and trig_ok and rope.is_empty() and carrying == null
	if (state == "" or state in ["swing", "heavy"] and st > st_len * .72) and busy < .3 and fire_cd <= 0.0:
		if pull: wind_up = minf(1.0, wind_up + dt / float(w.get("charge", .45)))
		hud.charge = wind_up
		if wind_up > 0.0 and (not pull):
			hit_stop = 0.0
			var hv := wind_up >= .97; hud.charge = 0.0; var puff := wind < float(w.wind); wind = maxf(0.0, wind - float(w.wind) * (1.7 if hv else 1.0)); wind_t = .7; hand = -hand; wind_up = 0.0
			_start("heavy" if hv else "swing", float(w.dur) * (1.35 if hv else 1.0) * (1.55 if puff else 1.0)); if melee_pose.size(): st_flags.from = melee_pose.duplicate(); Snd.play("axe_swing", -5 if hv else -8, {"machete": 1.35, "wrench": 1.1, "fireaxe": .86, "knife": 1.6, "bat": 1.0, "spear": 1.2, "sledge": .7}[id] * randf_range(.95, 1.05)); if puff: Snd.play("breath", -8)
	elif not pull: wind_up = 0.0; hud.charge = 0.0
	trig = pull; if act("melee") and state == "" and rope.is_empty(): _start("melee", .55); Snd.play("melee", -4)

func _cleave(id: String, w: Dictionary, hv: bool) -> void:
	var c := cam.global_position; var f := -cam.global_basis.z; var got := []; var wall := {}
	var fan := [Vector2.ZERO, Vector2(-.18, 0), Vector2(.18, 0), Vector2(0, -.2), Vector2(0, .12), Vector2(-.36, -.05), Vector2(.36, -.05), Vector2(0, -.42), Vector2(-.25, -.3), Vector2(.25, -.3)]
	if int(w.wide) > 1: fan += [Vector2(-.6, -.05), Vector2(.6, -.05), Vector2(-.85, -.1), Vector2(.85, -.1)]
	for a in fan:
		if got.size() >= int(w.wide): break
		var d: Vector3 = (f + cam.global_basis.x * a.x + cam.global_basis.y * a.y).normalized(); var q := PhysicsRayQueryParameters3D.create(c, c + d * float(w.reach), 1 | 4 | 16 | 32); q.exclude = [get_rid()]; q.collide_with_areas = true; var h := get_world_3d().direct_space_state.intersect_ray(q)
		if h.is_empty(): continue
		var o: Object = h.collider; var t: Object = o if o.has_method("bullet") else (o.get_parent() if o.get_parent() and o.get_parent().has_method("bullet") else null)
		if t and not got.any(func(g): return g[0] == t): got.append([t, o, h.position, d])
		elif t == null and a == Vector2.ZERO: wall = h
	used.emit("swing")
	for g in got:
		var t: Object = g[0]; shake = .5 if hv else .32; kick += Vector3(0, 0, .03)
		hit_stop = .11 if hv else .055
		if t.has_method("hew"): t.hew(id, hv); Snd.play("axe_rock", -4, randf_range(.7, .8)); emit_noise(20.0 if w.get("wood", false) else 14.0); continue
		FX.impact(g[2], -g[3], "flesh"); Snd.play("axe_hit" if id not in ["wrench", "bat", "sledge"] else "bash", -3, randf_range(.92, 1.08) * (1.3 if id == "knife" else 1.2 if id in ["machete", "spear"] else .7 if id == "sledge" else .85 if id == "fireaxe" else 1.0))
		if t is Creature: t.blow(id, hv, g[2], g[3], String((g[1] as Object).get_meta("part", "body")))
		else: t.bullet(float(w.dmg) * (1.7 if hv else 1.0), g[2], g[3], g[1])
	if got.size(): stats.hits += 1; emit_noise(float(w.noise)); return
	if wall.is_empty(): emit_noise(1.5); kick += Vector3(0, -.03, -.02); return
	hit_stop = .04; st_flags.bounce = st / st_len
	var s: String = wall.collider.get_meta("surf", "rock"); Snd.play("axe_rock", -6, randf_range(1.0, 1.2)); FX.impact(wall.position, wall.normal, s); emit_noise(15.0); shake = .4; fire_cd = .2; kick += Vector3(0, 0, .05)

## The blow lands. Something asleep dies without a sound; anything else gets a very bad cut.
func _chop() -> void:
	var c := cam.global_position; var f := -cam.global_basis.z; var best := {}
	for a in [Vector2.ZERO, Vector2(0, -.22), Vector2(-.2, -.1), Vector2(.2, -.1), Vector2(0, -.45), Vector2(-.3, -.3), Vector2(.3, -.3)]:
		var d: Vector3 = (f + cam.global_basis.x * a.x + cam.global_basis.y * a.y).normalized(); var q := PhysicsRayQueryParameters3D.create(c, c + d * 2.3, 1 | 4 | 16 | 32); q.exclude = [get_rid()]; q.collide_with_areas = true; var h := get_world_3d().direct_space_state.intersect_ray(q)
		if h.is_empty(): continue
		var o: Object = h.collider; var t: Object = o if o.has_method("bullet") else (o.get_parent() if o.get_parent() and o.get_parent().has_method("bullet") else null)
		if t: best = {"t": t, "o": o, "p": h.position, "d": d}; break
		if a == Vector2.ZERO: best = {"p": h.position, "n": h.normal, "s": o.get_meta("surf", "rock")}
	used.emit("chop")
	if best.is_empty(): emit_noise(1.5); fire_cd = .55; kick += Vector3(0, -.05, -.02); return
	if best.has("t"):
		Snd.play("axe_hit", -3, randf_range(.92, 1.05)); shake = .35; FX.impact(best.p, -best.d, "flesh")
		if best.t is Creature: best.t.chop(best.p, best.d)
		else: best.t.bullet(95.0, best.p, best.d, best.o)
		emit_noise(3.5) # after the blow, so it is not the thud that wakes it
	else: Snd.play("axe_rock" if best.s != "wood" else "bash", -3, randf_range(.94, 1.06)); FX.impact(best.p, best.n, best.s); emit_noise(17.0); shake = .5; fire_cd = .45; kick += Vector3(0, 0, .06)

func _fire(id: String, w: Dictionary, m: WeaponModel) -> void:
	ammo[id] -= 1; fire_cd = 60.0 / w.rpm; stats.shots += 1; fired.emit(id)
	var sup := m.suppressed; Snd.play(w.snd + ("_sup" if sup else ""), -3.0 if not sup else -6.0, randf_range(.96, 1.04), "Cave"); emit_noise(w.noise * (.30 if sup and not w.has("quiet") else 1.0))
	var mz: Vector3 = m.global_transform * m.muzzle
	if not sup: flash.position = cam.to_local(mz); flash.light_energy = 7.0; FX.burst(mz, -cam.global_basis.z, 5, FX.mat("mflash", Color(1, .66, .28), 5.0), .10, 3.0, .05, 0, 25)
	FX.burst(mz, -cam.global_basis.z, 3, FX.mat("smoke2", Color(.5, .5, .5, .10)), .12, 1.0, .8, .5, 30, true)
	var spread: float = deg_to_rad(w.spread * lerpf(2.6, .35 if id != "shotgun" else .9, ads) * (1.0 + stress * 1.2) * (1.35 if Vector2(velocity.x, velocity.z).length() > 1.5 else 1.0) * (1.5 if rope.size() > 0 else 1.0)); var hitany := false; var net_hit := Vector3.ZERO; var net_surf := ""
	for i in int(w.pellets):
		var a := randf() * TAU; var r := sqrt(randf()) * spread; var d := (cam.global_basis * Vector3(cos(a) * r, sin(a) * r, -1.0)).normalized()
		var q := PhysicsRayQueryParameters3D.create(cam.global_position, cam.global_position + d * 90.0, 1 | 4 | 16 | 32); q.collide_with_areas = true; q.exclude = [get_rid()]; var h := get_world_3d().direct_space_state.intersect_ray(q)
		if h.is_empty(): continue
		var o: Object = h.collider; var tgt: Object = o if o.has_method("bullet") else (o.get_parent() if o.get_parent() and o.get_parent().has_method("bullet") else null)
		if tgt: tgt.bullet(w.dmg, h.position, d, o); hitany = true
		if i == 0: net_hit = h.position; net_surf = "flesh" if tgt and tgt.is_in_group("creature") else o.get_meta("surf", "rock")
		FX.impact(h.position, h.normal, "flesh" if tgt and tgt.is_in_group("creature") else o.get_meta("surf", "rock")); if i == 0 and not hitany: Snd.here("impact_metal" if o.get_meta("surf", "rock") == "metal" else "impact", h.position, -6, randf_range(.9, 1.1))
	if hitany: stats.hits += 1
	Net.shot(id, sup, net_hit, net_surf)
	if G.level.has_method("on_shot"): G.level.on_shot(mz)
	var grip := .72 if G.loadout.att.get(id, {}).get("under", "none") == "foregrip" else 1.0; var rc: float = w.recoil * grip * lerpf(1.0, .72, ads)
	recoil += Vector2(randf_range(-.006, .006), .0125) * rc; kick += Vector3(0, .006, .032) * minf(rc, 2.2); if id == "lmg" and ads < .5 and Vector2(velocity.x, velocity.z).length() > 1.0: recoil.x += randf_range(-.010, .010)
	shake = maxf(shake, .10 * rc); get_tree().create_timer(.35).timeout.connect(func(): Snd.play("casing", -16, randf_range(.9, 1.1)))
	if id == "shotgun": _start("pump", .55); Snd.play("pump", -6)
	hud.dirty = true

## The sound of this gun's own parts where there is a recording of them.
func _mech(n: String) -> String: var q := "%s_%s" % [wid(), n]; return q if ResourceLoader.exists("res://assets/audio/%s.ogg" % q) else n

func _anim_state(id: String, w: Dictionary, m: WeaponModel) -> void:
	var t := st / st_len
	match state:
		"reload":
			if id == "shotgun":
				m.parts.Shell.visible = t < .8; m.parts.Shell.position = Vector3(-.02, -.10, .02).lerp(Vector3(0, -.030, -.03), smoothstep(.05, .75, t)); hands[id].HandL.position = Vector3(-.01, -.10, .24).lerp(Vector3(0, -.045, .22), smoothstep(.05, .75, t))
				if t > .7 and not st_flags.has("a"): st_flags.a = 1; Snd.play("shell", -4, randf_range(.95, 1.05)); emit_noise(3)
				return
			var mg: MeshInstance3D = m.parts.Mag; var r: Vector3 = m.rest.Mag; var out := smoothstep(.16, .34, t) - smoothstep(.46, .66, t); mg.position = r + Vector3(-.03, -.24, .05) * out; mg.visible = not (t > .36 and t < .46)
			var hl: MeshInstance3D = hands[id].HandL; if hl.visible or shield_node == null: var grab := smoothstep(.04, .16, t) - smoothstep(.70, .84, t); hl.position = ({"carbine": Vector3(-.01, -.115, .175), "marksman": Vector3(-.01, -.12, .185), "lmg": Vector3(-.05, -.09, .20), "smg": Vector3(-.01, -.14, .105)}.get(id, Vector3(0, -.05, .01))) * grab + Vector3(-.03, -.24, .05) * out
			if t > .18 and not st_flags.has("a"): st_flags.a = 1; Snd.play(_mech("mag_out"), -3); emit_noise(3.5)
			if t > .62 and not st_flags.has("b"): st_flags.b = 1; Snd.play(_mech("mag_in") if id != "lmg" else "belt", -2); emit_noise(3.5); kick += Vector3(0, .012, 0)
			if t > .84 and not st_flags.has("c"): st_flags.c = 1; Snd.play(_mech("bolt"), -3)
			if m.parts.has("Cover"): m.parts.Cover.rotation.x = 1.15 * (smoothstep(.06, .18, t) - smoothstep(.74, .82, t)) # feed cover up while the belt goes in
			var bn := "Bolt" if m.parts.has("Bolt") else "Slide"; m.parts[bn].position = m.rest[bn] + Vector3(0, 0, .04) * sin(clampf((t - .82) / .14, 0, 1) * PI)
		"pump":
			var k := sin(clampf((t - .15) / .7, 0, 1) * PI); m.parts.Pump.position = m.rest.Pump + Vector3(0, 0, .085 * k); hands.shotgun.HandL.position = Vector3(0, 0, .085 * k)
		"melee":
			if t > .35 and not st_flags.has("a"): st_flags.a = 1; _melee_hit()
		"swing", "heavy":
			if t > float(w.hit) and not st_flags.has("a"): st_flags.a = 1; _cleave(id, w, state == "heavy")
		"chop":
			if t > .40 and not st_flags.has("a"): st_flags.a = 1; _chop()

func _melee_hit() -> void:
	var q := PhysicsRayQueryParameters3D.create(cam.global_position, cam.global_position - cam.global_basis.z * 1.9, 1 | 4 | 16); q.exclude = [get_rid()]; q.collide_with_areas = true; var h := get_world_3d().direct_space_state.intersect_ray(q); emit_noise(8)
	if h.is_empty(): return
	var o: Object = h.collider; var tgt: Object = o if o.has_method("bullet") else (o.get_parent() if o.get_parent() and o.get_parent().has_method("bullet") else null)
	if tgt: tgt.bullet(55.0 if shield_node else 30.0, h.position, -cam.global_basis.z, o); if tgt.has_method("stagger"): tgt.stagger(1.3 if shield_node else .7, -cam.global_basis.z)
	Snd.play("bash", -3); shake = .3; used.emit("melee")

func _end_state(id: String, w: Dictionary) -> void:
	var was := state; state = ""
	if was == "reload":
		if id == "shotgun":
			if inv.get("loose", 0) <= 0: inv.shells -= 1; inv.loose = 4
			inv.loose -= 1; ammo[id] += 1; hud.dirty = true; wm().parts.Shell.visible = false
			if ammo[id] < w.mag and (inv.loose > 0 or inv.shells > 0) and not held("fire"): _start("reload", w.reload)
			else: hands[id].HandL.position = Vector3.ZERO; used.emit("reload")
		else: inv[w.ammo] -= 1; ammo[id] = w.mag; hud.dirty = true; hands[id].HandL.position = Vector3.ZERO; used.emit("reload")
	elif was == "heal": inv.medkit -= 1; hp = minf(G.max_hp(), hp + 65); stress = maxf(0, stress - .25); hud.dirty = true; used.emit("medkit")
	if id == "shotgun": wm().parts.Pump.position = wm().rest.Pump; if was == "pump": hands.shotgun.HandL.position = Vector3.ZERO

func _view(dt: float) -> void:
	var t: float = stats.time; var v := Vector2(velocity.x, velocity.z).length() if rope.is_empty() else 0.0; var mv := clampf(v / 3.0, 0, 1.5)
	step_off = lerpf(step_off, 0.0, minf(1.0, dt * 11.0)); head.position.y = height + step_off + sin(bob * 2.0) * .022 * mv; head.position.x = cos(bob) * .016 * mv + lean * .42; head.position.z = 0.0; head.position += basis.inverse() * ((_p0.lerp(_p1, Engine.get_physics_interpolation_fraction()) - global_position).limit_length(.8)); head.rotation.z = -lean * .24 + (sin(t * .9) * .02 if rope.size() > 0 else 0.0)
	recoil = recoil.lerp(Vector2.ZERO, minf(1, dt * 7.0)); flinch = flinch.lerp(Vector2.ZERO, minf(1, dt * 5.0)); shake = move_toward(shake, 0, dt * 1.6); var trem := stress * .0035 * (1.0 - .4 * ads)
	cam.rotation = Vector3(recoil.y * 1.6 + flinch.y + sin(t * 13.0) * trem + randf_range(-1, 1) * shake * .012, -recoil.x + flinch.x + cos(t * 11.0) * trem + randf_range(-1, 1) * shake * .012, randf_range(-1, 1) * shake * .01)
	cam.rotation += cam_swing
	var id := wid(); var m := wm(); var zoom := 1.0 if m.optic != "scope" else 2.6 if id != "marksman" else 3.8; var tf: float = G.settings.fov; cam.fov = lerpf(tf, rad_to_deg(2.0 * atan(tan(deg_to_rad(tf) * .5) / (1.22 if zoom == 1.0 else zoom))), ads * ads * (3 - 2 * ads))
	kick = kick.lerp(Vector3.ZERO, minf(1, dt * 11.0)); sway = sway.lerp(Vector2.ZERO, minf(1, dt * 8.0)); var e := ads * ads * (3.0 - 2.0 * ads)
	var hip: Vector3 = {"carbine": Vector3(.105, -.125, -.27), "shotgun": Vector3(.11, -.130, -.27), "pistol": Vector3(.085, -.135, -.40), "smg": Vector3(.100, -.120, -.31), "marksman": Vector3(.105, -.130, -.25), "lmg": Vector3(.120, -.150, -.24), "axe": Vector3(.20, -.30, -.42), "machete": Vector3(.19, -.21, -.40), "wrench": Vector3(.19, -.21, -.39), "fireaxe": Vector3(.21, -.28, -.42), "knife": Vector3(.17, -.19, -.38), "bat": Vector3(.19, -.24, -.40), "spear": Vector3(.17, -.21, -.30), "sledge": Vector3(.22, -.30, -.42)}[id]; var ap := Vector3(0, -m.sight, {"carbine": -.21, "shotgun": -.21, "pistol": -.36, "smg": -.23, "marksman": -.20, "lmg": -.20, "axe": -.42}.get(id, -.42))
	if m.optic == "scope": ap.z = -.165
	if id == "axe" or (id in G.SIDES and id != "pistol"): ap = hip
	if shield_node: hip = Vector3(.20, -.15, -.40).lerp(Vector3(.27, -.115, -.42), shield_up)
	var p := hip.lerp(ap, e); var r := Vector3(0, .035, 0).lerp(Vector3.ZERO, e); var amp := lerpf(1.0, .10, e)
	p += Vector3(cos(bob) * .012 * mv, -absf(sin(bob)) * .014 * mv + sin(t * 1.5) * .0022, 0) * amp + Vector3(sway.x * .30, -sway.y * .30, 0) * lerpf(1, .2, e) + kick; r += Vector3(kick.z * 1.7 - sway.y * .8 * amp, sway.x * 1.0 * amp, sway.x * .8 * amp)
	var spr := 1.0 if held("sprint") and v > 3.4 and state == "" else 0.0; w_spr = move_toward(w_spr, spr, dt * 5.0); p += Vector3(-.03, -.05, .04) * w_spr; r += Vector3(-.35, .55, .1) * w_spr
	# walls push the weapon back instead of letting it clip through
	var q := PhysicsRayQueryParameters3D.create(cam.global_position, cam.global_position - cam.global_basis.z * .85, 1); var hh := get_world_3d().direct_space_state.intersect_ray(q); var near: float = 0.0 if hh.is_empty() else clampf((.85 - cam.global_position.distance_to(hh.position)) / .5, 0, 1); w_wall = lerpf(w_wall, near, minf(1, dt * 10)); p += Vector3(-.02, -.06, .16) * w_wall; r += Vector3(.55, .2, 0) * w_wall
	var k := st / maxf(st_len, .01)
	if state == "reload":
		var s := smoothstep(0, .12, k) - smoothstep(.86, 1, k)
		if id == "shotgun": s = 1.0
		p += Vector3(-.03, -.015, .02) * s; r += Vector3(.22, .12, -.38 if id != "shotgun" else .30) * s
	elif state == "chop": # up over the shoulder, then down through it
		var up_ := smoothstep(0, .30, k) - smoothstep(.34, .44, k); var dn_ := smoothstep(.34, .44, k) - smoothstep(.62, 1.0, k); p += Vector3(.05, .17, .10) * up_ + Vector3(-.24, .02, -.26) * dn_; r += Vector3(.55, -.10, -.35) * up_ + Vector3(-1.75, .35, .45) * dn_
	elif state == "switch": var sw_ := 1.0 - smoothstep(0, 1, k); p += Vector3(.02, -.22, .05) * sw_; r += Vector3(-.7, 0, 0) * sw_
	elif state == "melee" and not MeleeAnim.REST.has(id): var ml_ := sin(k * PI); p += Vector3(-.10, .03, -.20 if shield_node == null else -.05) * ml_; r += Vector3(.1, .9, .3) * ml_
	elif state == "heal": var hl_ := smoothstep(0, .15, k) - smoothstep(.85, 1, k); p += Vector3(.05, -.30, .05) * hl_; r += Vector3(-.6, 0, 0) * hl_
	if id == "axe": r += Vector3(.98, .16, .34)
	if carrying: p += Vector3(.02, -.03, 0) * (1.0 - e)
	var low := maxf(busy, mant_w)
	if low > 0.0: # gun drops out of the way and rocks while the hands are working
		var bz := low * low * (3.0 - 2.0 * low); p += Vector3(.05, -.20 + sin(t * 9.0) * .006, .06) * bz; r += Vector3(-.55, .1, .12 + sin(t * 9.0) * .02) * bz
	m.position = p; m.rotation = r
	cam_swing = Vector3.ZERO
	if MeleeAnim.REST.has(id): _melee_view(id, m, p - hip, r - Vector3(0, .035, 0), hip, k, t)
	hud.scope = smoothstep(.80, .96, ads) if m.optic == "scope" else 0.0; m.visible = hud.scope < .5; if hud.scope > 0.0: hud.scope_off = Vector2(sway.x, sway.y) * 900.0 + Vector2(-recoil.x, recoil.y) * 0.0; hud.scope_x = 3 if id != "marksman" else 4
	if shield_node and shield_node.visible: var sb_ := sin(k * PI) if state == "melee" else 0.0; shield_node.position = Vector3(-.40, -1.22, -.50).lerp(Vector3(-.03, -.955, -.47), shield_up) + Vector3(cos(bob) * .01 * mv, -absf(sin(bob)) * .012 * mv, 0) + kick * .6 + Vector3(.12, .05, -.28) * sb_; shield_node.rotation = Vector3(-.03, .30, .08).lerp(Vector3(0, 0, 0), shield_up)
	if carrying: carrying.global_transform = cam.global_transform * Transform3D(Basis.from_euler(Vector3(.05, PI, 0)).scaled(Vector3.ONE * .8), Vector3(-.17, -.52, -.52))
	hud.post(stress, nvg_on, mask_on, o2)

## Where the weapon is during a swing. Quick cuts go left and right by turns; a heavy one comes straight down.
## Lays the keyed melee pose under the sway, bob and sprint that every weapon has.
func _melee_view(id: String, m: WeaponModel, extra_p: Vector3, extra_r: Vector3, hip: Vector3, k: float, t: float) -> void:
	var rest_q := Quaternion.from_euler(MeleeAnim.REST[id] + Vector3(0, .035, 0)); var P := [hip, rest_q, Vector3.ZERO]
	if state in ["swing", "heavy"]:
		var h: float = G.WEAPONS[id].hit; var at := k
		if st_flags.has("bounce"): var b: float = st_flags.bounce; at = maxf(0.0, b - (k - b) * .9) if k < b + (b * .55) else lerpf(b * .45, 1.0, clampf((k - b * 1.55) / maxf(.05, 1.0 - b * 1.55), 0, 1)) # off the wall and back
		P = MeleeAnim.sample(MeleeAnim.swing(id, state == "heavy", hand, h, hip, rest_q), at, h)
		if st_flags.has("from"): var F: Array = st_flags.from; var u_ := smoothstep(0.0, h * .55, k); P = [(F[0] as Vector3).lerp(P[0], u_), (F[1] as Quaternion).slerp(P[1], u_), (F[2] as Vector3).lerp(P[2], u_)]
	elif state == "melee": P = MeleeAnim.sample(MeleeAnim.shove(hip, rest_q), k)
	if wind_up > 0.0: # drawing back, over whatever is left of the last swing
		var d := MeleeAnim.drawn(id); var u := smoothstep(0.0, 1.0, wind_up); var full := 1.0 if wind_up >= .97 else 0.0
		var shiver := Vector3(sin(t * 37.0), cos(t * 31.0), 0) * .0022 * full
		P = [(P[0] as Vector3).lerp(d[0], u) + shiver, (P[1] as Quaternion).slerp(d[1], u), (P[2] as Vector3).lerp(d[2], u)]
	if guard > .001: P = [(P[0] as Vector3).lerp(Vector3(.10, -.12, -.40), guard), (P[1] as Quaternion).slerp(MeleeAnim.q(Vector3(-.80, .55, -.15), Vector3(0, .2, 1)), guard), P[2]]
	melee_pose = P
	m.position = (P[0] as Vector3) + extra_p; m.quaternion = Quaternion.from_euler(extra_r) * (P[1] as Quaternion); cam_swing = P[2]
	_arms(id, m)

## The sleeves are their own pieces: each starts at its wrist and runs back towards its own shoulder, however the
## hand is turned. Without this the whole forearm would swing about with the weapon.
const SHOULDER := {"ArmR": Vector3(.34, -.62, -.02), "ArmL": Vector3(-.14, -.66, -.06)}
func _arms(id: String, m: WeaponModel) -> void:
	for n in SHOULDER:
		if not hands[id].has(n): continue
		var a: MeshInstance3D = hands[id][n]
		if not a.has_meta("rest"): a.set_meta("rest", a.transform); a.set_meta("len", maxf(.1, -a.get_aabb().position.z))
		var held_: Transform3D = m.transform * (a.get_meta("rest") as Transform3D); var from := held_.basis.orthonormalized(); var to: Vector3 = SHOULDER[n] - held_.origin
		var turn := Quaternion(from * Vector3.FORWARD, to.normalized()); var long := clampf(to.length() / float(a.get_meta("len")), 1.0, 1.7)
		a.transform = m.transform.affine_inverse() * Transform3D(Basis(turn) * from * Basis.from_scale(Vector3(1, 1, long)), held_.origin)

var w_spr := 0.0
var w_wall := 0.0

var busy := 0.0                     ## 0..1, eases in while a hold action is under way
var hold_wait := false              ## after finishing, F has to be let go before it counts again
var hold_snd := 0.0

func _interact(dt: float) -> void:
	focus = null
	if ray.is_colliding() and ray.get_collider() is Interact and ray.get_collider().enabled and not frozen and mant.is_empty(): focus = ray.get_collider()
	var down := held("use")
	if not down: hold_wait = false
	if focus != last_focus:
		hold_t = 0.0; last_focus = focus
	var working := false
	if focus == null and carrying and put_down.is_valid() and rope.is_empty() and not riding and not frozen and is_on_floor():
		hud.prompt("[%s]  Put it down" % G.key("use"), 0)
		if act("use"): put_down.call()
	elif focus == null:
		hud.prompt("[%s]  Climb %s" % [G.key("jump"), "over" if ledge.over else "up"] if ledge.size() > 0 and mant.is_empty() and rope.is_empty() and not riding and not carrying else "", 0)
	elif focus.why_not() != "":
		hold_t = 0.0; hud.prompt(focus.why_not(), 0, true)
	elif focus.hold <= 0:
		hud.prompt("[%s]  %s" % [G.key("use"), focus.text()], 0)
		if act("use"): focus.fire()
	else:
		working = down and not hold_wait
		if working: hold_t += dt
		else: hold_t = move_toward(hold_t, 0.0, dt * 1.5)
		var k := clampf(hold_t / focus.hold, 0.0, 1.0)
		if focus.tick.is_valid() and (working or k > 0.0): focus.tick.call(k)
		if working:
			hud.prompt(focus.busy_text(), k)
			hold_snd -= dt
			if hold_snd <= 0.0 and not focus.silent: hold_snd = .42; Snd.play("step_metal" + str(randi() % 4), -17, randf_range(1.5, 1.9))
		else: hud.prompt("HOLD [%s]  %s" % [G.key("use"), focus.text()], k)
		if hold_t >= focus.hold:
			hold_t = 0.0; hold_wait = true; hud.done_flash = 1.0; Snd.play("ui_ok", -3, 1.0, "UI"); focus.fire()
	using = focus != null and down and focus.why_not() == ""; busy = move_toward(busy, 1.0 if working else 0.0, dt * 4.5)

var last_focus: Interact = null

const LOOT := ["mags_c", "mags_s", "mags_m", "belt", "shells", "mags_p"]
func pick(what: String, n := 1) -> void:
	if what in LOOT and G.level is Mission and randf() < [0.0, .34, .67, 1.0][G.up("loot")]: n += 1
	inv[what] = int(inv.get(what, 0)) + n; Snd.play("pickup"); hud.toast("+%d %s" % [n, G.GEAR[what][0].to_upper()]); hud.dirty = true; used.emit("pick_" + what)
