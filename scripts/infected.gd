class_name Infected
extends Creature
## Station people who ate what came up from below. They still have an eye: they see light, and whoever is standing in it. They hear badly.
## In the dark, with the torch off, you can pass one at arm's length. The claw does the damage: take the arm off and it has to make do.

const COS := .18               ## how far to the side they see
var ir: InfectedRig
var look := -1                 ## which clothes, -1 for any
var armed := false             ## has the wrench
var lost := false              ## has lost the arm
var limb := 1.0
var beat: Array = []           ## places it still walks between, as it did at work
var beat_i := 0
var sees := 0.0                ## 0..1, how sure it is that somebody is there
var look_t := randf() * .15
var was := -1
var lured := {}
var pause := 0.0
var feign := false             ## lying among the dead
var lines: Array = []          ## things it says to itself
var line_t := randf_range(5, 14)

func _init() -> void: rig.free(); ir = InfectedRig.new(); rig = ir; vx = "in_"

func _ready() -> void:
	K = KINDS[INFECTED].duplicate(true); kind = INFECTED; var D := G.dif(); hp = K.hp * D.hp; speed_run = K.run * D.run * randf_range(.92, 1.08); hearing = K.hear * D.hear; K.pitch = randf_range(.88, 1.12)
	add_to_group("creature"); add_to_group("infected"); if not puppet: nid = Net.new_id(); add_to_group("creature_net"); tough *= 1.0 + .35 * (Net.size - 1)
	collision_layer = 4; collision_mask = 1 | 32; floor_max_angle = deg_to_rad(55); floor_snap_length = .4
	var c := CollisionShape3D.new(); var s := CapsuleShape3D.new(); s.radius = .27; s.height = 1.55; c.shape = s; c.position.y = .82; add_child(c)
	add_child(rig); rig.size = randf_range(.97, 1.06); rig.scale = Vector3.ONE * rig.size; rig.step_cb = _on_step; home = position; target = position; last_pos = position
	if look < 0: look = [0, 0, 1, 2][randi() % 4]
	ir.dress(look); ir.hold(armed); if lost: ir.lose()
	agent.path_desired_distance = .55; agent.target_desired_distance = .6; agent.radius = .35; agent.path_max_distance = 3.0; agent.avoidance_enabled = false; add_child(agent)
	for h in [["head", Vector3(0, 1.53, -.24), .15], ["body", Vector3(0, 1.20, -.06), .22], ["hips", Vector3(0, .86, 0), .19], ["legs", Vector3(0, .42, 0), .17], ["arm", Vector3(.40, 1.12, -.14), .15], ["arm", Vector3(.46, .82, -.26), .13]]:
		var a := Area3D.new(); a.collision_layer = 4; a.collision_mask = 0; a.monitoring = false; a.set_meta("part", h[0]); var cc := CollisionShape3D.new(); var sp := SphereShape3D.new(); sp.radius = h[2]; cc.shape = sp; a.add_child(cc); a.position = h[1]; add_child(a); parts.append([a, a.position.y])
	if puppet: net_p = position; collision_mask = 0
	else: G.noise.connect(_hear); if feign: ir.mode = "feign"; ir.up = 0.0; st = DORMANT

func code() -> float: return float(kind + 10 * look + 100 * int(lost) + 1000 * int(armed) + 10000 * int(ir.hit_l) + 100000 * ["", "feign", "work", "lie"].find(ir.mode))
func uncode(v: int) -> void:
	var lk := v / 10 % 10; if lk != look: look = lk; ir.dress(look)
	if v / 100 % 10 and not lost: _off()
	if bool(v / 1000 % 10) != armed: armed = not armed; ir.hold(armed)
	ir.hit_l = v / 10000 % 10 == 1; var md: String = ["", "feign", "work", "lie"][clampi(v / 100000 % 10, 0, 3)]; if md != ir.mode: ir.mode = md

func _on_step(_l: String) -> void:
	if not alive: return
	var s: String = "step_water" if wd > .06 else "step_metal" if G.level.has_method("surface_at") and G.level.surface_at(global_position) == "metal" else "step_rock"
	Snd.here(s + str(randi() % 4), global_position, -8 if st == HUNT else -15, randf_range(.74, .86), 26, 3.0)

func _fell() -> void: ## face down or on the back, whichever has the room
	ir.side = 1 if G.player == null or (global_position - G.player.global_position).dot(-global_basis.z) > 0.0 == false else -1

func _process(dt: float) -> void: ## muttering. Subtitled, because it is nearly words
	if puppet or not alive or lines.is_empty() or st not in [WANDER, DORMANT]: return
	line_t -= dt
	if line_t <= 0.0: line_t = randf_range(11, 24); var p := Net.prey(self); if p and p.global_position.distance_to(global_position) < 13.0: Snd.at("in_click" + str(randi() % 3), rig.mouth(), 0, K.pitch, 26, 4); G.level.say("Somebody", lines.pick_random())

# ------------------------------------------------------------------ eyes
static func torch(p: Node3D) -> bool: return p.torch_on if p is Player else p.torch.visible if p is Squadmate else false
## How far away it could make this person out, given the light.
func reach_of(p: Node3D) -> float:
	var r := 3.0; if torch(p): r = 32.0
	elif G.level.lit(p.global_position + Vector3.UP): r = 22.0
	if float(p.height) < 1.3: r *= .62
	if p.still_t > 1.0 and not torch(p): r *= .75
	return r * (1.35 if st == HUNT else 1.0) * lerpf(1.0, float(G.dif().hear), .5)
func _look(dt: float) -> void:
	look_t -= dt; if look_t > 0.0: return
	look_t = .12; var best: Node3D = null; var bd := 1e9; var eye := global_position + Vector3.UP * 1.5; var f := -global_basis.z.rotated(Vector3.UP, rig.look.x * .8)
	var sv = G.level.get("survivor"); var all := Net.squad(); if is_instance_valid(sv) and sv.hp > 0 and sv.found: all.append(sv)
	for p in all:
		if p is Player and p.god and false: continue
		var to: Vector3 = p.global_position + Vector3.UP * float(p.height) * .8 - eye; var d := to.length(); if d > (reach_of(p) if not p is Survivor else 12.0) or d > bd: continue
		if d > 1.6 and f.dot(to / d) < (COS if st != HUNT else -.2): continue
		if not get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(eye, eye + to, 1)).is_empty(): continue
		best = p; bd = d
	if best:
		sees = minf(1.0, sees + .12 / (.18 + bd * .034)); rig.look.x = lerpf(rig.look.x, clampf(wrapf(atan2(-(best.global_position - global_position).x, -(best.global_position - global_position).z) - rotation.y, -PI, PI), -1.1, 1.1), .5)
		if st == HUNT: target = best.global_position; heard_t = 0.0
		elif sees >= 1.0: _seen(best.global_position)
		elif sees > .4 and st in [WANDER, DORMANT] and not feign: st = LISTEN; target = best.global_position; timer = randf_range(3, 5); looked = 0; Snd.at("in_click" + str(randi() % 3), rig.mouth(), 0, K.pitch, 34, 4)
		return
	sees = maxf(0.0, sees - .05)
	if st in [WANDER, LISTEN, DORMANT] and not feign: # a light nobody is holding
		for t in get_tree().get_nodes_in_group("thrown"):
			if t.kind not in ["flare", "chem"] or lured.has(t.get_instance_id()): continue
			var to: Vector3 = t.global_position + Vector3.UP * .3 - eye; if to.length() > (30.0 if t.kind == "flare" else 9.0) or not get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(eye, eye + to, 1)).is_empty(): continue
			lured[t.get_instance_id()] = 1; st = LISTEN; target = t.global_position; timer = randf_range(9, 14); looked = 2; ir.mode = ""; Snd.at("in_click" + str(randi() % 3), rig.mouth(), 0, K.pitch, 34, 4); return

func _seen(at: Vector3) -> void:
	sees = 1.0; if st in [HUNT, ATTACK, STAGGER]: return
	st = HUNT; target = at; heard_t = 0.0; timer = 0.0; feign = false; ir.mode = ""; Snd.at("in_scream" + str(randi() % 2), rig.mouth(), 0, K.pitch, 60, 7); voice_t = 3.0
	for c in get_tree().get_nodes_in_group("infected"): # the others look where it is looking
		if c != self and c.alive and not c.puppet and c.st in [WANDER, LISTEN] and c.global_position.distance_to(global_position) < 14.0: c.st = LISTEN; c.target = at; c.timer = 6.0; c.looked = 0

func _hear(pos: Vector3, r: float, src: Node) -> void:
	if not alive or src == self or st in [SCRIPT, HUNT, ATTACK, STAGGER] or r < 6.0 or src is Creature: return
	var d := global_position.distance_to(pos); if d > r * hearing: return
	if feign: if d < 4.0: _rise(pos); return
	if r > 40.0 and d < 24.0: _seen(pos); return
	st = LISTEN; target = pos; timer = randf_range(5, 8); looked = 0; ir.mode = ""

func _rise(at: Vector3) -> void: ## it was never dead
	if not feign: return
	feign = false; ir.mode = ""; st = STAGGER; timer = 1.25; target = at; Snd.at("in_growl" + str(randi() % 2), rig.mouth(), 2, K.pitch, 40, 5)

# ------------------------------------------------------------------ hands
func _physics_process(dt: float) -> void:
	if puppet: super(dt); return
	if alive and not glass and st not in [SCRIPT]:
		if feign:
			var o: Node3D = Net.prey(self)
			if o and o.hp > 0 and o.global_position.distance_to(global_position) < 2.3 and not (o is Player and o.god): _rise(o.global_position)
		else: _look(dt)
		if st == WANDER and beat.size() > 0: _rounds(dt)
	was = st; super(dt)
	if st == ATTACK and was != ATTACK:
		ir.hit_l = lost or (armed and randf() < .5); K.dmg = [17, 23] if not ir.hit_l else [15, 20] if armed else [7, 11]; K.reach = 1.8 if not ir.hit_l or armed else 1.45
	elif st == HUNT and was == STAGGER and target.distance_to(global_position) < .1: st = LISTEN; timer = 4.0

func _rounds(dt: float) -> void: ## the shift goes on
	if pause > 0.0:
		pause -= dt; timer = 1.0; target = global_position; ir.mode = "work" if armed or look == 3 else ""
		if pause <= 0.0: beat_i = (beat_i + 1) % beat.size(); ir.mode = ""
		return
	target = beat[beat_i]; timer = 5.0
	if _close(target, 1.0): pause = randf_range(4, 9)

func _cut(q: Dictionary, hv: bool, part: String) -> void:
	if lost: return
	limb -= float(q.limb) * (1.0 if hv else .55) * (1.0 if part == "arm" else .30)
	if limb <= 0.0: _off(); stagger(.9, global_basis.z); Snd.at("in_hurt", rig.mouth(), 3, K.pitch * 1.1, 50, 6)

func _off() -> void: ## everywhere
	if lost: return
	lost = true; ir.lose(); speed_run *= .94; var a: Node3D = load(InfectedRig.DIR + "inf_arm.glb").instantiate()
	for m in a.find_children("*", "MeshInstance3D", true, false): for i in m.mesh.get_surface_count(): var k := String(m.mesh.surface_get_material(i).resource_name).get_slice(".", 0); m.set_surface_override_material(i, InfectedRig.mat(k, InfectedRig.LOOKS[look].skin if k == "infskin" else Color.WHITE)); m.visibility_range_end = 40.0
	var b := RigidBody3D.new(); b.collision_layer = 0; b.collision_mask = 1; b.mass = 4.0; b.linear_damp = .4; b.angular_damp = 1.5; var c := CollisionShape3D.new(); var s := CapsuleShape3D.new(); s.radius = .05; s.height = .8; c.shape = s; c.rotation.x = 0.0; b.add_child(c); b.add_child(a); G.level.add_child(b)
	b.global_transform = Transform3D(global_basis * Basis(Vector3.RIGHT, PI), global_position + global_basis * Vector3(.42, 1.05, -.1)); b.linear_velocity = global_basis * Vector3(1.4, 1.6, -.6); b.angular_velocity = Vector3(randf_range(-6, 6), 2, randf_range(-6, 6)); FX.burst(b.global_position, Vector3.UP, 16, FX.mat("blood", Color(.12, .004, .004, .9)), .05, 2.6, .5, 6.0, 60); FX.decal(global_position + Vector3.UP * .05, Vector3.UP, .6, Color(.10, .005, .005, .85), 90.0)
	get_tree().create_timer(60.0).timeout.connect(func(): if is_instance_valid(b): b.freeze = true)
	for q in parts: if q[0].get_meta("part") == "arm": q[0].collision_layer = 0
