class_name LongMan
extends Creature
## One of the men sent down before you. A normal face; arms, legs and body drawn out a little too far.
## He walks up slowly and reaches from further off than anyone should be able to. He cannot be shot down.
## Break an arm and he looks at it, looks at you, and goes back the way he came.

const REACH := 2.25
var man: Convict
var reach := 0.0
var arm := 0.0           ## 1 and it is broken
var broken := false
var cool := 0.0
var seen_t := 0.0
var awake := false
var gone_t := 0.0
var bent: Dangle
var arm_parts := []
var errand := Vector3.INF   ## set: he is only passing, on his way there
var walking := false
var stood := 0.0

func _ready() -> void:
	K = {"size": 1.0, "pitch": .7, "stun": 1.0, "hp": 1.0}; kind = LONGMAN; var D := G.dif(); speed_run = D.run; hearing = 1.0; hp = 1.0
	add_to_group("creature"); if not puppet: nid = Net.new_id(); add_to_group("creature_net")
	collision_layer = 4; collision_mask = 1 | 32; floor_max_angle = deg_to_rad(50); floor_snap_length = .4
	var c := CollisionShape3D.new(); var s := CapsuleShape3D.new(); s.radius = .26; s.height = 1.85; c.shape = s; c.position.y = .97; add_child(c)
	man = Convict.new(1); add_child(man); man.step.connect(_step)
	bent = Dangle.new(); man.sk.add_child(bent)
	agent.path_desired_distance = .55; agent.target_desired_distance = .6; agent.radius = .35; agent.path_max_distance = 3.0; agent.avoidance_enabled = false; add_child(agent)
	for h in [["head", .15], ["body", .24], ["hips", .2], ["arm", .14], ["arm", .13], ["arm", .14], ["arm", .13]]:
		var a := Area3D.new(); a.collision_layer = 4; a.collision_mask = 0; a.monitoring = false; a.set_meta("part", h[0]); var cc := CollisionShape3D.new(); var sp := SphereShape3D.new(); sp.radius = h[1]; cc.shape = sp; a.add_child(cc); add_child(a); parts.append([a, 0.0])
	home = position; last_pos = position; _follow_bones()
	if puppet: net_p = position; collision_mask = 0

func _step(at: Vector3) -> void:
	var mind = G.level.get("mind")
	if mind and mind.doubt(): return # you hear nothing. Is he there?
	Snd.here("cstep" + str(randi() % 4), at, -16, randf_range(.62, .72), 22, 3.0)

func _follow_bones() -> void: ## the places that can be hit go where his body goes
	var at := [man.bone("head").origin, man.bone("chest").origin, man.bone("pelvis").origin if man.sk.find_bone("pelvis") >= 0 else man.bone("chest").origin + Vector3.DOWN * .45, man.bone("farmR").origin, man.bone("handR").origin, man.bone("farmL").origin, man.bone("handL").origin]
	for i in parts.size(): (parts[i][0] as Area3D).global_position = at[i]

func _physics_process(dt: float) -> void:
	_follow_bones(); bent.k = move_toward(bent.k, 1.0 if broken else 0.0, dt * 6.0)
	if puppet: _puppet(dt); return
	cool = maxf(0.0, cool - dt)
	var p: Node3D = Net.prey(self)
	if broken: _leave_(p, dt); return
	if st == STAGGER:
		timer -= dt; reach = move_toward(reach, 0.0, dt * 2.0); velocity.x = move_toward(velocity.x, 0, dt * 8); velocity.z = move_toward(velocity.z, 0, dt * 8); velocity.y -= 14 * dt; move_and_slide(); man.go("idle", .2)
		if timer <= 0.0: st = WANDER
		_show(p); return
	if p == null: man.go("idle"); _show(p); return
	if errand != Vector3.INF: _pass(p, dt); return
	var d := global_position.distance_to(p.global_position); var watched := _watched(p)
	if not awake:
		seen_t += dt if watched else dt * .12
		if seen_t > 1.4 or d < 5.0: awake = true; Snd.at("in_click0", _face_at(), -8, .55, 24, 3.0)
		_show(p); man.go("idle"); return
	var clear := d < REACH and _clear(p)
	if clear:
		_face(p.global_position, dt * 5.0); velocity.x = 0; velocity.z = 0; velocity.y -= 14 * dt; move_and_slide(); man.go("idle", .4)
		if cool <= 0.0:
			if reach <= 0.0: Snd.at("in_growl0", _face_at(), -10, .55, 20, 3.0)
			reach = move_toward(reach, 1.0, dt / .9)
			if reach >= 1.0:
				p.hurt(24.0 * G.dif().dmg, _face_at()); Snd.at("impact_flesh", p.global_position + Vector3.UP * 1.3, -4, .7); cool = 1.6
		else: reach = move_toward(reach, 0.0, dt * 1.6)
	else:
		reach = move_toward(reach, 1.0 if d < 3.4 else 0.0, dt * .9)
		# slow while anyone is looking at him; not so slow when nobody is
		var v: float = man.speed() * (.85 if watched else 1.9) * speed_run; _move(p.global_position, v, dt)
		var moving := Vector2(velocity.x, velocity.z).length(); man.go(man.gait if moving > .1 else "idle", .5, clampf(moving / maxf(.05, man.speed()), .5, 2.0))
	_show(p)

func _leave_(p: Node3D, dt: float) -> void:
	reach = move_toward(reach, 0.0, dt * 2.0); gone_t += dt
	if gone_t < 3.2: velocity.x = 0; velocity.z = 0; velocity.y -= 14 * dt; move_and_slide(); man.go("idle", .5); _show(p); return
	_move(home, man.speed() * 1.1, dt); man.go(man.gait, .6); man.limbs.stare = move_toward(man.limbs.stare, 0.0, dt)
	var far := Net.squad().all(func(q): return q.global_position.distance_to(global_position) > 7.0 and not _watched(q))
	if (far and (_close(home, 1.2) or gone_t > 14.0)) or gone_t > 45.0: queue_free()

## Standing there. Then turning his back and walking away, as if you were not worth it yet.
func _pass(p: Node3D, dt: float) -> void:
	stood += dt; velocity.y -= 14 * dt
	if not walking:
		velocity.x = 0; velocity.z = 0; move_and_slide(); man.go("idle"); man.limbs.at = p.global_position + Vector3.UP * 1.55; man.limbs.stare = 1.0
		if stood > 6.0 or stood > 1.5 and (_watched(p) or Net.squad().any(func(q): return q.global_position.distance_to(global_position) < 7.0)): walking = true; gone_t = .01
		return
	gone_t += dt; man.limbs.stare = move_toward(man.limbs.stare, 0.0, dt); _move(errand, man.speed() * 1.25, dt); man.go(man.gait, .6, 1.25)
	if (_close(errand, 1.4) or gone_t > 12.0) and Net.squad().all(func(q): return not _watched(q)) or gone_t > 25.0: queue_free()

func _face_at() -> Vector3: return man.bone("head").origin
func _watched(p: Node3D) -> bool:
	var eye: Vector3 = p.global_position + Vector3.UP * 1.6; var to := _face_at() - eye; var f: Vector3 = -p.global_basis.z
	return Vector2(to.x, to.z).normalized().dot(Vector2(f.x, f.z).normalized()) > .72 and _clear(p)

func _show(p: Node3D) -> void:
	if p: man.limbs.at = p.global_position + Vector3.UP * 1.55; man.limbs.grip = p.global_position + Vector3.UP * 1.45 - (p.global_position - global_position).normalized() * .15
	man.limbs.stare = 1.0 if awake and p else 0.0; man.limbs.reach = reach
	rig.speed = Vector2(velocity.x, velocity.z).length(); rig.strike = reach; rig.alert = 1.0 if broken else 0.0; rig.crouch = 1.0 if awake else 0.0

# ---- being hit
func take(_d: float, pos: Vector3, _dir: Vector3, hd: bool) -> void:
	Snd.here("impact_flesh", pos, -3, .8)
	if not broken: awake = true; st = STAGGER; timer = maxf(timer, 1.1 if hd else .25)
func blow(w: String, hv: bool, pos: Vector3, dir: Vector3, part: String) -> void:
	if puppet: Net.blow(nid, w, hv, pos, dir, part); return
	if broken: return
	var q: Dictionary = G.WEAPONS[w]; var unseen := 1.0 if awake else 1.8 # a blow he never saw coming
	Snd.at("impact_flesh", pos, 0, .75); awake = true; st = STAGGER; timer = .9 if hv else .55; velocity += Vector3(dir.x, 0, dir.z) * (2.2 if hv else 1.3); reach = 0.0; cool = maxf(cool, .8)
	arm += (.4 if part == "arm" else .2) * float(q.get("breaks", 1.0)) * (float(q.get("power", 1.7)) * .94 if hv else 1.0) * unseen
	if arm >= 1.0:
		broken = true; gone_t = 0.0; Snd.at("board_break", pos, 2, .8, 30, 4.0); Snd.at("in_hurt", _face_at(), -4, .6, 30, 4.0)
		if G.level.has_method("broke"): G.level.broke()
func chop(pos: Vector3, dir: Vector3) -> void:
	if puppet: Net.chop(nid, pos, dir); return
	blow("axe", true, pos, dir, "body")
func shock(t: float) -> void: stagger(t, Vector3.ZERO)
func stagger(t: float, _dir: Vector3) -> void:
	if not broken: st = STAGGER; timer = maxf(timer, minf(t, 2.0))
func die(_dir := Vector3.ZERO, _hush := false) -> void: pass
func _hear(_pos: Vector3, _r: float, _src: Node) -> void: pass

# ---- what the others see
func code() -> float: return float(LONGMAN)
func _puppet(dt: float) -> void:
	if net.is_empty(): return
	var k := 1.0 - exp(-dt * 13.0); global_position = net_p if global_position.distance_to(net_p) > 3.0 else global_position.lerp(net_p, k); rotation.y = lerp_angle(rotation.y, net_r.y, k)
	reach = lerpf(reach, net[11], k); broken = net[9] > .5; awake = net[13] > .5
	man.go(man.gait if net[8] > .1 else "idle", .5, clampf(net[8] / maxf(.05, man.speed()), .5, 2.0))
	var near_: Node3D = null; var bd := 1e9
	for q in Net.squad(): var d: float = q.global_position.distance_to(global_position); if d < bd: bd = d; near_ = q
	if near_: man.limbs.at = near_.global_position + Vector3.UP * 1.55; man.limbs.grip = near_.global_position + Vector3.UP * 1.45
	man.limbs.stare = 1.0 if awake and not broken else 0.0; man.limbs.reach = reach

## The broken arm: folded the wrong way at the elbow, swinging from the shoulder.
class Dangle extends SkeletonModifier3D:
	var k := 0.0
	func _process_modification_with_delta(_dt: float) -> void:
		var s := get_skeleton(); if s == null or k <= 0.0: return
		var t := Time.get_ticks_msec() * .001
		var u := s.find_bone("uarmR"); var f := s.find_bone("farmR")
		var G0 := s.get_bone_global_pose(u); G0.basis = Basis(Vector3.BACK, (-.18 + sin(t * 2.3) * .04) * k) * G0.basis; s.set_bone_global_pose(u, G0)
		var G1 := s.get_bone_global_pose(f); G1.basis = Basis(Vector3.RIGHT, (.95 + sin(t * 2.9) * .12) * k) * Basis(Vector3.BACK, .55 * k) * G1.basis; s.set_bone_global_pose(f, G1)
