class_name Creature
extends CharacterBody3D
## Blind hunter. It knows only what it hears: every sound in the level arrives through G.noise.

enum {DORMANT, WANDER, LISTEN, HUNT, ATTACK, STAGGER, DEAD, SCRIPT, CLIMB, FLANK, AMBUSH}
enum {ADULT, RUNT, MATRIARCH, INFECTED, LONGMAN}
## Three of a kind. Runts are the young: quick, frail, never alone. The matriarch is slow, enormous and hears everything.
const KINDS := [
	{"hp": 187.5, "size": 1.0, "run": 4.7, "dmg": [22, 29], "reach": 2.0, "hear": 1.0, "pitch": 1.0, "swing": .8, "stun": 1.0, "rest": [.5, .9]},
	{"hp": 57.0, "size": .58, "run": 5.7, "dmg": [7, 11], "reach": 1.35, "hear": .85, "pitch": 1.55, "swing": .55, "stun": 1.6, "rest": [.7, 1.5]},
	{"hp": 930.0, "size": 1.52, "run": 3.9, "dmg": [44, 58], "reach": 2.8, "hear": 1.35, "pitch": .80, "swing": 1.05, "stun": .25, "rest": [.8, 1.2]},
	{"hp": 158.0, "size": 1.0, "run": 4.15, "dmg": [17, 23], "reach": 1.75, "hear": .5, "pitch": 1.0, "swing": .86, "stun": 1.25, "rest": [.55, 1.0]}] # somebody infected: see infected.gd
var kind := ADULT
var vx := "cr_"           ## whose voice: prefix of its sounds
var K: Dictionary = KINDS[0]
var lod := 0
var st := WANDER
var hp := 125.0
var alive := true
var rig := CreatureRig.new()
var agent := NavigationAgent3D.new()
var home := Vector3.ZERO
var roam := 6.0
var target := Vector3.ZERO
var heard_t := 0.0
var timer := 0.0
var cd := 0.0
var speed_run := 4.7
var hearing := 1.0
var voice_t := randf_range(3, 8)
var hit_done := false
var smell := 0.0
var glass := false        ## behind glass in the tutorial
var tough := 1.0
var stuck_t := 0.0
var last_pos := Vector3.ZERO
var climb_to := 0.0
var path_dir := Vector3.FORWARD
var script_to := Vector3.ZERO
var script_v := 3.6
var held := false          ## waiting out of sight until told
var script_done: Callable
var after := Vector3.ZERO      ## what an ambusher is waiting for
var looked := 0                ## places searched since it last heard anything
var tick_t := 0.0
signal killed
var nid := 0               ## network id
var puppet := false       ## a copy on a client's machine, moved by the host
var by := 1               ## who hit it last
var stun_cd := 0.0
var sent_dead := 0
var seen := 0
var net_p := Vector3.ZERO
var net_r := Vector3.ZERO
var net := PackedFloat32Array()
var roof := 9.0            ## how far it can rise here before it meets rock
var roof_t := 0.0
var lift := 0.0            ## how far above the bottom it swims
var wd := 0.0
var rip := 0.0
var parts := []
var jolt := 0.0
var drowsy := false        ## sound asleep: stirs first, and only wakes if it goes on
var sleeper := false       ## goes back to sleep when things have been quiet
var stir := 0.0
var up_t := 0.0
static var covers := []    ## machines running steadily: [middle, radius]. In there, other noises hardly carry
static func hush(p: Vector3, r: float) -> float: ## what a noise is still worth to somebody listening at p
	for c in covers: if p.distance_to(c[0]) < c[1]: return r * (.24 if r <= 30.0 else .32 if r <= 45.0 else .75)
	return r
static var deaf := false   ## the ground is moving: none of them can hear or bear to walk

static func make(k: int) -> Creature:
	var c: Creature = LongMan.new() if k == LONGMAN else Infected.new() if k == INFECTED else Creature.new(); c.kind = k; return c
static func spawn(pos: Vector3, state := WANDER, face := 0.0, k := ADULT) -> Creature:
	var c := make(k); c.position = pos; c.st = state; c.rotation.y = face; G.level.add_child(c); return c

func _ready() -> void:
	K = KINDS[kind]; var z: float = K.size; var D := G.dif(); hp = K.hp * D.hp; speed_run = K.run * D.run; hearing = K.hear * D.hear
	add_to_group("creature"); if not puppet: nid = Net.new_id(); add_to_group("creature_net"); tough *= 1.0 + .35 * (Net.size - 1)
	collision_layer = 4; collision_mask = 1 | 32; floor_max_angle = deg_to_rad(58); floor_snap_length = .5
	var c := CollisionShape3D.new(); var s := CapsuleShape3D.new(); s.radius = clampf(.33 * z, .22, .44); s.height = clampf(1.15 * z, .62, 1.55); c.shape = s; c.position.y = s.height * .5 + .045; add_child(c)
	add_child(rig); rig.size = z * randf_range(1.0, 1.08); rig.scale = Vector3.ONE * rig.size; rig.dress(kind); rig.step_cb = _on_step; home = position; target = position; last_pos = position
	agent.path_desired_distance = .6; agent.target_desired_distance = .7; agent.radius = .4; agent.path_max_distance = 3.0; agent.avoidance_enabled = false; add_child(agent)
	# head is a separate, softer target
	for h in [["head", Vector3(0, .98, -.66), .17], ["body", Vector3(0, .95, -.05), .27], ["hips", Vector3(0, .82, .38), .17]]:
		var a := Area3D.new(); a.collision_layer = 4; a.collision_mask = 0; a.monitoring = false; a.set_meta("part", h[0]); var cc := CollisionShape3D.new(); var sp := SphereShape3D.new(); sp.radius = h[2] * z; cc.shape = sp; a.add_child(cc); a.position = h[1] * z; add_child(a); parts.append([a, a.position.y])
	if puppet: net_p = position; collision_mask = 0
	else: G.noise.connect(_hear)

func _on_step(_l: String) -> void:
	if alive and wd > .12: Snd.here("step_water" + str(randi() % 4), global_position + Vector3.UP * lift, -7 if st == HUNT else -13, clampf(K.pitch, .8, 1.3) * randf_range(.75, .95), 34, 4.0)
	elif alive: Snd.here("cstep" + str(randi() % 4), global_position, (-7 if st == HUNT else -20 if st == FLANK else -12) + (4 if kind == MATRIARCH else -7 if kind == RUNT else 0), clampf(K.pitch, .8, 1.4) * randf_range(.9, 1.1), 30, 3.5)

func _hear(pos: Vector3, r: float, src: Node) -> void:
	if not alive or src == self or deaf or st in [SCRIPT, CLIMB]: return
	if covers.size(): r = hush(global_position, r)
	var d := global_position.distance_to(pos); var rr := r * hearing * (1.05 if drowsy else .6 if st == DORMANT else 1.0)
	var carried: bool = wd > .10 and G.level.depth_at(pos + Vector3.DOWN * .4) > .10 # water passes it on
	if carried: d *= .45
	if d > rr: return
	if d > 7.0 and not glass and not carried: # sound has to come round corners
		var p := NavigationServer3D.map_get_path(get_world_3d().navigation_map, global_position, pos, true); if p.size() > 1:
			var l := 0.0
			for i in p.size() - 1: l += p[i].distance_to(p[i + 1])
			if l > rr * 1.5: return
	if drowsy and st == DORMANT:
		if r < 34.0:
			stir += (.22 + .8 * clampf(1.0 - d / rr, 0, 1)) * (1.4 if r > 14.0 else 1.0); looked = 0
			if stir < 1.0: Snd.at(vx + "sniff", rig.mouth(), -6, K.pitch, 16, 2.5); after = pos; return
		_wake()
	if src is Player or src is Squadmate: Pack.note(pos)
	if st == FLANK or st == AMBUSH: # keeps still for anything that is not close enough to jump on
		after = pos; if d < (6.5 if st == AMBUSH else 4.0): _spring(pos)
		return
	looked = 0; var near := clampf(1.0 - d / rr, 0, 1); target = pos + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * (1.0 - near) * 2.5; heard_t = 0.0
	if st == STAGGER or st == ATTACK: return
	if near > .22 or r > 20 or st == HUNT:
		if st != HUNT: Pack.rally.call_deferred(self, pos)
		if st != HUNT: Snd.at(vx + "scream" + str(randi() % 2), global_position, 0, K.pitch * randf_range(.9, 1.08), 70, 8); voice_t = 3.0
		st = HUNT; timer = 0.0
	else:
		if st != LISTEN: Snd.at(vx + "click" + str(randi() % 3), global_position, -2, K.pitch, 40, 5)
		st = LISTEN; timer = randf_range(4, 6)

func _wake() -> void: ## and the ones beside it stir
	drowsy = false; stir = 0.0; up_t = 0.0
	for c in get_tree().get_nodes_in_group("creature"): if c != self and c.drowsy and c.global_position.distance_to(global_position) < 4.5: c.stir = minf(.95, c.stir + .3)

func _spring(pos: Vector3) -> void:
	st = HUNT; target = pos; heard_t = 0.0; timer = 0.0; Snd.at(vx + "scream" + str(randi() % 2), global_position, 1, K.pitch * randf_range(.95, 1.1), 70, 8); voice_t = 3.0; Pack.spring(self, pos)
## Talking to the others: quick clicks, loud enough for you as well.
func say(n: int, delay: float) -> void:
	if delay > 0.0: await get_tree().create_timer(delay, false).timeout
	for i in n:
		if not is_inside_tree() or not alive: return
		Snd.at(vx + "click" + str(i % 3), rig.mouth(), 3 if n == 3 else 1, K.pitch * (1.18 if n == 3 else .92), 55, 7); rig.look.x = (.5 if i % 2 == 0 else -.5); await get_tree().create_timer(.17 if n == 3 else .26, false).timeout

## Client side: a snapshot from the host.
func feed(a: PackedFloat32Array, seq: int) -> void:
	seen = seq; net = a; net_p = Vector3(a[1], a[2], a[3]); net_r = Vector3(a[4], a[5], a[6])
	if a[7] > .5 and alive: alive = false; _fell(); rig.jaw = .95; collision_layer = 0; remove_from_group("creature"); for x in get_children(): if x is Area3D: x.collision_layer = 0

func code() -> float: return float(kind) ## what the network needs to draw it: kind, and for some what they look like
func uncode(_v: int) -> void: pass
func _fell() -> void: pass

func _puppet(dt: float) -> void:
	if net.is_empty(): return
	var k := 1.0 - exp(-dt * 13.0); global_position = net_p if global_position.distance_to(net_p) > 3.0 else global_position.lerp(net_p, k); rotation = Vector3(lerp_angle(rotation.x, net_r.x, k), lerp_angle(rotation.y, net_r.y, k), lerp_angle(rotation.z, net_r.z, k))
	_float(dt); rig.flinch = move_toward(rig.flinch, 0, dt * 2.5); rig.size = net[14]; rig.scale = Vector3.ONE * net[14]
	if not alive: rig.dead = move_toward(rig.dead, 1.0, dt * 2.2); rig.speed = 0; rig.strike = 0; return
	rig.speed = lerpf(rig.speed, net[8], k); rig.alert = lerpf(rig.alert, net[9], k); rig.jaw = lerpf(rig.jaw, net[10], k); rig.strike = net[11] if net[11] < rig.strike else lerpf(rig.strike, net[11], minf(1, dt * 25)); rig.look.x = lerpf(rig.look.x, net[12], k); rig.crouch = lerpf(rig.crouch, net[13], k); st = HUNT if net[9] > .9 else WANDER

## Comes in through the rock: from the far end of a burrow, round the bend and out of the wall. What it does next is whatever it was told to do.
var hole := []             ## far end, bend, mouth, and where it was meant to be
var hole_t := 0.0
func burrow(way: Array, meant: Vector3, late := 0.0) -> void: hole = way + [meant]; hole_t = -late - .05; global_position = way[0] + Vector3.UP * .1; look_at(Vector3(way[1].x, global_position.y, way[1].z), Vector3.UP); last_pos = global_position
func _emerge(dt: float) -> void:
	if st == DORMANT: global_position = hole[-1] + Vector3.UP * .1; hole = []; return # asleep: it has been here all along
	hole_t += dt; heard_t = 0.0; rig.crouch = move_toward(rig.crouch, 1.5 if kind == ADULT else .8, dt * 6.0); rig.jaw = .35
	var to: Vector3 = hole[0]; var p: Node3D = Net.prey(self); var out := hole.size() < 2
	if p and p.global_position.distance_to(global_position) < 2.4 and hole.size() < 4 and _clear(p): out = true
	if hole_t > 9.0: global_position = hole[-2] + Vector3.UP * .15; out = true # wedged in there
	if out: home = global_position if st != WANDER else hole[-1]; hole = []; timer = maxf(timer, 1.0); return
	if hole_t < 0.0: velocity = Vector3(0, velocity.y - 14 * dt, 0); move_and_slide(); return
	if _close(to, .45): hole.pop_front(); return
	var d := to - global_position; d.y = 0; d = d.normalized(); _face(global_position + d, dt * 9.0); var v := 2.9 if kind == ADULT else 3.4; velocity.x = move_toward(velocity.x, d.x * v, dt * 12.0); velocity.z = move_toward(velocity.z, d.z * v, dt * 12.0); velocity.y = velocity.y - 14 * dt if not is_on_floor() else -.5
	move_and_slide(); rig.speed = lerpf(rig.speed, v, minf(1, dt * 9)); stuck_t = stuck_t + dt if last_pos.distance_to(global_position) < v * dt * .3 else 0.0; last_pos = global_position
	if stuck_t > .25: stuck_t = 0.0; velocity.y = 2.6 # over the lip

func _physics_process(dt: float) -> void:
	if puppet: _puppet(dt); return
	stun_cd -= dt; _float(dt)
	if alive and hole.size(): _emerge(dt); return
	if alive and st in [DORMANT, WANDER, LISTEN]: # nobody near: think four times a second is plenty
		var q: Node3D = Net.prey(self)
		if q and q.global_position.distance_squared_to(global_position) > 1600.0:
			lod += 1
			if lod % 8 != 0: return
			dt *= 8.0
	if not alive: rig.dead = move_toward(rig.dead, 1.0, dt * 2.2); velocity.x = 0; velocity.z = 0; velocity.y -= 12 * dt; move_and_slide(); return
	if drowsy and st == DORMANT: # nothing to do but breathe, unless something is standing on it
		stir = maxf(0.0, stir - dt * .10); rig.crouch = move_toward(rig.crouch, 2.15 - stir * 1.1, dt * 1.6); rig.jaw = .08 + stir * .3; rig.look.x = lerpf(rig.look.x, sin(rig.t * 1.4) * stir * .8, dt * 3.0); rig.speed = 0.0; up_t += dt
		if up_t < 1.2: velocity = Vector3(0, velocity.y - 12 * dt, 0); move_and_slide()
		var o: Node3D = Net.prey(self)
		if o and o.hp > 0 and Vector2(o.global_position.x - global_position.x, o.global_position.z - global_position.z).length() < .34 + .40 * float(K.size) and absf(o.global_position.y - global_position.y) < 1.2: stir += dt * 1.1; if stir >= 1.0: _wake(); st = LISTEN; target = o.global_position; timer = 4.0; Snd.at(vx + "growl0", rig.mouth(), 0, K.pitch, 30, 5)
		return
	if sleeper and not drowsy: # wanders about for a bit, then lies down again
		up_t = up_t + dt if st == WANDER else 0.0
		if up_t > 14.0: st = DORMANT; drowsy = true; stir = .2; up_t = 0.0; return
	heard_t += dt; timer -= dt; cd -= dt; voice_t -= dt; rig.flinch = move_toward(rig.flinch, 0, dt * 2.5); var p: Node3D = Net.prey(self); var pd := 99.0
	if p: pd = Vector2(p.global_position.x - global_position.x, p.global_position.z - global_position.z).length() + absf(p.global_position.y - global_position.y - lift) * .8
	if deaf and st in [WANDER, LISTEN, HUNT, FLANK, AMBUSH]: rig.crouch = move_toward(rig.crouch, .8, dt * 2.0); rig.look.x = sin(rig.t * 9.0) * .12; heard_t -= dt; timer += dt; _move(global_position, 0.0, dt); return
	if voice_t <= 0: voice_t = randf_range(3.5, 9.0) if st != HUNT else randf_range(1.5, 3.2); if st not in [DORMANT, FLANK, AMBUSH]: Snd.at(vx + "growl" + str(randi() % 2) if st == HUNT else vx + "click" + str(randi() % 3), rig.mouth(), -2 if kind != RUNT else -8, K.pitch * randf_range(.88, 1.12), 45, 5)
	var want := 0.0; var dest := global_position; rig.alert = move_toward(rig.alert, 1.0 if st in [HUNT, ATTACK] else (.45 if st in [LISTEN, FLANK, AMBUSH] else 0.0), dt * 2.0); rig.crouch = move_toward(rig.crouch, 1.0 if st == DORMANT else .85 if st == AMBUSH else .45 if st == FLANK else 0.0, dt * 1.2)
	match st:
		DORMANT: rig.jaw = .1
		WANDER:
			rig.jaw = .3; if timer <= 0: timer = randf_range(4, 9); target = home + Vector3(randf_range(-roam, roam), 0, randf_range(-roam, roam))
			dest = target; want = .9
		LISTEN:
			rig.jaw = .45; dest = target; want = 1.5; if _close(target, 1.2): want = 0.0; rig.look.x = sin(rig.t * 1.1) * .7; if fmod(timer, 2.6) < dt: Snd.at(vx + "sniff", rig.mouth(), -4, 1, 14, 2.5)
			if timer <= 0:
				if looked < 2 and not glass and p and pd < 32.0: looked += 1; target = Pack.search(self); timer = randf_range(5, 7) # not here: try round the corner
				else: st = WANDER; home = global_position; timer = 2.0
		FLANK: # round the outside, low and quiet
			rig.jaw = .2; dest = target; want = 3.1 if kind == ADULT else 3.6
			if _close(target, 1.0) or timer <= 0: st = AMBUSH; timer = randf_range(16, 26); tick_t = randf_range(1.5, 3.0)
		AMBUSH: # and wait
			rig.jaw = .15; _face(after, dt * 2.5); rig.look.x = sin(rig.t * .8) * .35; tick_t -= dt
			if tick_t <= 0.0: tick_t = randf_range(4.5, 7.0); Snd.at(vx + "click1", rig.mouth(), -7, K.pitch * .8, 20, 2.5); Snd.at.call_deferred(vx + "click2", rig.mouth(), -9, K.pitch * .8, 20, 2.5)
			if p and pd < 4.6 and _clear(p) and (p.still_t < .5 or pd < 2.2): _spring(p.global_position)
			elif timer <= 0: st = LISTEN; target = after; timer = randf_range(4, 6); looked = 0
		HUNT:
			rig.jaw = .7; if p and heard_t < .6 and pd < 9: target = target.lerp(p.global_position, minf(1, dt * 5))
			dest = target; want = speed_run * (.82 if wd > .5 else 1.0); if _close(target, 1.1) or heard_t > 11.0: st = LISTEN; timer = randf_range(5, 8); home = global_position
		ATTACK:
			rig.strike = clampf(1.0 - timer / float(K.swing), 0, 1); want = 1.2; if p: dest = p.global_position; _face(p.global_position, dt * 7)
			if rig.strike > .42 and not hit_done and p: hit_done = true; if pd < K.reach and not glass: p.hurt(randf_range(K.dmg[0], K.dmg[1]) * float(G.dif().dmg), global_position)
			if timer <= 0: rig.strike = 0; st = HUNT; cd = randf_range(K.rest[0], K.rest[1]); heard_t = 0; target = p.global_position if p else target
		STAGGER:
			rig.strike = 0; if jolt > 0.0: jolt -= dt; rig.flinch = randf(); rig.look.x = randf_range(-.4, .4); rig.jaw = .9
			if timer <= 0: st = HUNT; heard_t = 0
		SCRIPT:
			dest = script_to; want = script_v if not held else 0.0; rig.crouch = move_toward(rig.crouch, 1.0 if held or script_v < 2.0 else 0.0, dt * 3.0); if not held and _close(script_to, .9): st = WANDER; if script_done.is_valid(): script_done.call()
		CLIMB: _climb(dt, p); return
	# close enough to smell you, or to feel you breathe
	if p and p.hp > 0 and not glass and st not in [DORMANT, STAGGER, ATTACK, SCRIPT]:
		var reach: float = (.95 if p.still_t > .4 and p.stress < .75 else 1.45) * lerpf(1.0, K.size, .6); smell = move_toward(smell, 1.0 if pd < reach + .5 else 0.0, dt * (.9 if p.still_t > .4 else 3.0))
		if cd <= 0 and ((pd < float(K.reach) - .25 and st == HUNT and (heard_t < 2.0 or smell > .3)) or (pd < reach) or smell >= 1.0) and _clear(p): st = ATTACK; timer = K.swing; hit_done = false; Snd.at(vx + "attack", rig.mouth(), 1, K.pitch * randf_range(.9, 1.1), 50, 7)
	_move(dest, want, dt)

func _clear(p: Node3D) -> bool:
	var q := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * (.8 + lift), p.global_position + Vector3.UP * .8, 1); return get_world_3d().direct_space_state.intersect_ray(q).is_empty()

## In water it swims: the body rides near the surface, and rings spread from it.
func _float(dt: float) -> void:
	wd = G.level.depth_at(global_position) if is_instance_valid(G.level) else 0.0
	if wd <= 0.0 and lift <= 0.0: return
	var up := maxf(0.0, wd - .95 * float(K.size)) if alive else 0.0
	if (up > 0.0 or lift > 0.0) and is_instance_valid(G.level): # never through the roof: in a drowned tunnel it goes along the bottom
		roof_t -= dt; if roof_t <= 0.0: roof_t = .06; roof = maxf(0.0, G.level.headroom(self, float(K.size)) - 1.28 * float(K.size))
		up = minf(up, roof)
	lift = move_toward(lift, up, dt * (5.0 if lift > roof else 1.4 if alive else .35)); rig.position.y = lift
	for a in parts: a[0].position.y = a[1] + lift
	rip -= dt * (.35 + rig.speed)
	if alive and wd > .06 and rip <= 0.0: rip = 1.5; if is_instance_valid(G.player) and G.player.global_position.distance_squared_to(global_position) < 900.0: FX.ripple(Vector3(global_position.x, global_position.y + wd, global_position.z), .8 + .5 * float(K.size))

func _close(a: Vector3, r: float) -> bool: return Vector2(a.x - global_position.x, a.z - global_position.z).length() < r

func _face(a: Vector3, k: float) -> void:
	var d := a - global_position; d.y = 0; if d.length() < .05: return
	var y := atan2(-d.x, -d.z); var df := wrapf(y - rotation.y, -PI, PI); rotation.y += df * minf(1.0, k); rig.turn = lerpf(rig.turn, clampf(df, -1, 1), .15); if st != LISTEN: rig.look.x = lerpf(rig.look.x, clampf(df, -.8, .8), .15)

func _move(dest: Vector3, want: float, dt: float) -> void:
	var dir := Vector3.ZERO
	if want > 0 and not _close(dest, .35):
		if agent.target_position.distance_to(dest) > .4: agent.target_position = dest
		var nx := agent.get_next_path_position(); dir = nx - global_position; dir.y = 0
		if dir.length() < .08 or agent.is_navigation_finished(): dir = dest - global_position; dir.y = 0
		dir = dir.normalized(); path_dir = path_dir.slerp(dir, minf(1, dt * 8)) if path_dir.dot(dir) > -.98 else dir
		_face(global_position + path_dir, dt * (7.0 if want > 2 else 4.0)); var al := maxf(0.0, (-basis.z).dot(dir)); want *= .25 + .75 * al
	else: want = 0.0
	var h := Vector2(velocity.x, velocity.z).move_toward(Vector2(-basis.z.x, -basis.z.z) * want, dt * (13.0 if want > 2 else 6.0)); velocity.x = h.x; velocity.z = h.y; velocity.y = velocity.y - 14 * dt if not is_on_floor() else -.5
	move_and_slide(); rig.speed = lerpf(rig.speed, Vector2(velocity.x, velocity.z).length(), minf(1, dt * 9))
	if want > .5: stuck_t = stuck_t + dt if last_pos.distance_to(global_position) < want * dt * .25 else 0.0; if stuck_t > .7: stuck_t = 0; velocity.y = 3.0; if st == WANDER: timer = 0
	last_pos = global_position

func bullet(d: float, pos: Vector3, dir: Vector3, part: Object) -> void:
	var hd: bool = part is Area3D and part.get_meta("part", "") == "head"
	if puppet:
		if alive: rig.flinch = 1.0; Snd.here("impact_flesh", pos, -2, randf_range(.9, 1.1)); Net.creature_hit(nid, d, pos, dir, hd, 0.0)
		return
	by = 1; take(d, pos, dir, hd)

func take(d: float, pos: Vector3, dir: Vector3, hd: bool) -> void:
	if not alive or glass: return
	hp -= d * (2.3 if hd else 1.0) / tough; rig.flinch = 1.0; Snd.here("impact_flesh", pos, -2, randf_range(.9, 1.1)); FX.decal(global_position + Vector3(randf_range(-.4, .4), .05, randf_range(-.4, .4)), Vector3.UP, randf_range(.2, .5), Color(.10, .005, .005, .85), 90.0)
	if hp <= 0: die(dir)
	else:
		if randf() < .30: Snd.at(vx + "hurt", rig.mouth(), 0, K.pitch * randf_range(.9, 1.15), 50, 6)
		if st == CLIMB: hp -= 0
		elif (d > 50 or hd or kind == RUNT) and stun_cd <= 0.0: stagger(.35, dir); stun_cd = .8 * (Net.size - 1) # several guns must not pin it in place forever
		elif st != ATTACK and st != STAGGER:
			st = HUNT; heard_t = 0; var p := Net.who(by); if p and is_instance_valid(p): target = p.global_position

## A pick blow. Whoever is asleep never knows.
func chop(pos: Vector3, dir: Vector3) -> void:
	if puppet:
		if alive: rig.flinch = 1.0; Net.chop(nid, pos, dir)
		return
	if not alive or glass: return
	if st == DORMANT and kind != MATRIARCH: rig.flinch = 1.0; FX.decal(global_position + Vector3.UP * .05, Vector3.UP, .6, Color(.10, .005, .005, .85), 90.0); die(dir, true)
	else: take(240.0 if st == DORMANT else 100.0, pos, dir, false)

## One of the melee sidearms. Weaker than the pick on something asleep, but it does not need to be asleep.
func blow(w: String, hv: bool, pos: Vector3, dir: Vector3, part: String) -> void:
	if puppet:
		if alive: rig.flinch = 1.0; Net.blow(nid, w, hv, pos, dir, part)
		return
	if not alive or glass: return
	var q: Dictionary = G.WEAPONS[w]; var d: float = float(q.dmg) * (float(q.get("power", 1.7)) if hv else 1.0) * (2.6 if st == DORMANT else 1.0); _cut(q, hv, part)
	if st == DORMANT and kind != MATRIARCH and d >= hp / tough: die(dir, true); return
	take(d * (1.0 if part != "head" else .72), pos, dir, part == "head")
	if alive and float(q.stag) > 0.0: stagger(float(q.stag) * (1.7 if hv else 1.0) * (1.8 if part == "head" else 1.0), dir)
func _cut(_q: Dictionary, _hv: bool, _part: String) -> void: pass

## Electricity: everything in reach locks up. The matriarch shakes it off sooner.
func shock(t: float) -> void:
	if puppet or not alive or glass or st in [CLIMB, SCRIPT]: return
	st = STAGGER; timer = t * (.4 if kind == MATRIARCH else 1.0); jolt = timer; rig.strike = 0; velocity = Vector3.ZERO; hp -= 12.0; if hp <= 0: die()

func stagger(t: float, dir: Vector3) -> void:
	if puppet: Net.creature_hit(nid, 0.0, global_position, dir, false, t); return
	if not alive or st == CLIMB or K.stun < .5 and t < .6: return # a rifle does not stop the matriarch
	timer = maxf(t * K.stun, timer if st == STAGGER else 0.0); st = STAGGER; velocity += Vector3(dir.x, 0, dir.z) * 3.0; rig.strike = 0

func die(_dir := Vector3.ZERO, hush := false) -> void:
	alive = false; _fell(); Net.credit(by)
	rig.strike = 0; rig.jaw = .95; rig.speed = 0; Snd.at(vx + "die" if not hush else "cstep0", global_position, 1 if not hush else -10, K.pitch * randf_range(.9, 1.05), 60 if not hush else 12, 7); collision_layer = 0; rotation.x = 0; rotation.z = 0; for a in get_children(): if a is Area3D: a.collision_layer = 0
	remove_from_group("creature"); killed.emit()

## Goes up a shaft wall towards someone hanging on a rope.
func _climb(dt: float, p: Node3D) -> void:
	rig.jaw = .8; rig.alert = 1; var goal: float = p.global_position.y - .6 if p else climb_to; var v := 2.1 if global_position.y < goal else 0.0; global_position.y += v * dt; rig.speed = lerpf(rig.speed, v * 1.2, .1)
	if p and absf(global_position.y + .8 - p.global_position.y) < 1.1:
		cd -= 0; rig.strike += dt * 1.3
		if rig.strike > .45 and not hit_done: hit_done = true; p.hurt(randf_range(14, 19), global_position); Snd.at(vx + "attack", global_position, 0)
		if rig.strike >= 1.0: rig.strike = 0; hit_done = false; if p.rope.is_empty(): st = HUNT; rotation.x = 0
	else: rig.strike = 0
	if p and p.rope.is_empty(): rotation.x = 0; st = HUNT; target = p.global_position; heard_t = 0
