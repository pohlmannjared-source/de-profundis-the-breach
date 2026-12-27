class_name Survivor
extends CharacterBody3D
## Someone who has been down here too long. Follows the nearest operator, or stays put. Coughs at the worst moments.
## The host moves him; squadmates see a copy. Offers creatures the same few things a Player does.

const LOOK := {"helmet": 3, "mask": 3, "vest": 0, "pack": 4, "suit": 4, "gear": 2, "accent": 4, "skin": 2, "eyes": 1, "build": 0, "emblem": 0, "number": 4, "callsign": "TEO"}
const BLEED := 40.0
var op: OperatorModel
var agent := NavigationAgent3D.new()
var talk: Interact
var help: Interact
var found := false
var following := false
var down := false
var hp := 100.0
var bleed := 0.0
var stress := .3
var still_t := 0.0
var rope := {}
var height := 1.72
var cough_t := 30.0
var god := false
var lift := 0.0
var step := 0.0
var send := 0.0
var stuck := 0.0
var last := Vector3.ZERO
var net := PackedFloat32Array()
signal lost
signal hit

static func create(at: Vector3, face: float) -> Survivor:
	var s := Survivor.new(); s.position = at; s.rotation.y = face; return s

func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; collision_layer = 0; collision_mask = 1 | 32; floor_max_angle = deg_to_rad(55); floor_snap_length = .4
	var c := CollisionShape3D.new(); var cs := CapsuleShape3D.new(); cs.radius = .27; cs.height = 1.55; c.shape = cs; c.position.y = .80; add_child(c)
	op = OperatorModel.create(LOOK); op.loco = true; op.dirt = .9; op.blood = .15; add_child(op); op.rotation.y = PI; op.crouch = 1.0
	agent.path_desired_distance = .6; agent.target_desired_distance = 1.2; agent.radius = .35; agent.path_max_distance = 3.0; agent.avoidance_enabled = false; add_child(agent); last = position
	talk = Interact.make(self, global_position, Vector3(.8, 1.5, .8), "Teo: stay here", func(): G.level.ev("_teo_order", [not following])).share("teo"); talk.position = Vector3(0, 1.0, 0); talk.enabled = false
	help = Interact.make(self, global_position, Vector3(1.1, .9, 1.1), "Get Teo back up", func(): G.level.ev("_teo_up"), 3.5).share("teo_up"); help.busy = "Patching up Teo"; help.position = Vector3(0, .45, 0); help.enabled = false

func order(f: bool) -> void: following = f; talk.prompt = "Teo: stay here" if f else "Teo: follow me"
func up() -> void: down = false; hp = 45.0; help.enabled = false; talk.enabled = true; Snd.here("heal", global_position, -4)

## Creatures call this on the host.
func hurt(d: float, _from: Vector3, _raw := false, _quiet := false) -> void:
	if hp <= 0 or god or not found or Net.client(): return
	hp -= d * .75; Snd.at("impact_flesh", global_position + Vector3.UP, 0); hit.emit()
	if hp <= 0: hp = 0; down = true; bleed = BLEED; talk.enabled = false; help.enabled = true; G.level.toast("TEO IS DOWN"); Snd.at("cough1", global_position + Vector3.UP * .5, 2, .8, 40, 6)

func _float(dt: float, wd: float) -> void:
	var up := maxf(0.0, wd - 1.30)
	if up > 0.0 or lift > 0.0: up = minf(up, maxf(0.0, G.level.headroom(self, 1.0) - 1.88))
	lift = move_toward(lift, up, dt * (5.0 if lift > up else 1.5)); op.position.y = lift

func leader() -> Node3D:
	var b: Node3D = null; var bd := 1e9
	for p in Net.squad(): var d: float = p.global_position.distance_to(global_position); if d < bd: bd = d; b = p
	return b

func _physics_process(dt: float) -> void:
	if G.level == null: return
	var wd: float = G.level.depth_at(global_position); _float(dt, wd)
	if Net.client(): _copy(dt); return
	var v := Vector3.ZERO; var l := leader(); var crouch := not found
	if down:
		bleed -= dt; if bleed <= 0.0 and not G.level.over: bleed = 9999.0; lost.emit()
	elif found and following and l:
		var d := l.global_position.distance_to(global_position); crouch = l.height < 1.3 and d < 9.0
		var goal := l.global_position; var h_: Hoist = G.level.hoist; var ride: bool = h_ != null and absf(h_.n.position.y) < .1 and h_.inside(l.global_position)
		if ride: goal = h_.n.to_global(Vector3(-1.05, .05, -.75)) # into the cage with you, back corner
		if (global_position.distance_to(goal) > .45) if ride else d > (2.1 if still_t > 0 else 1.7):
			if agent.target_position.distance_to(goal) > .3: agent.target_position = goal
			var n := agent.get_next_path_position() - global_position; n.y = 0
			if n.length() < .06 or agent.is_navigation_finished() or ride: n = goal - global_position; n.y = 0
			var sp := (1.45 if crouch else 4.3 if d > 6.0 or ride and global_position.distance_to(goal) > 3.0 else 2.75) * (1.0 if wd < .25 else lerpf(.82, .6, clampf(wd / 1.4, 0, 1))); v = n.normalized() * sp
			stuck = stuck + dt if last.distance_to(global_position) < sp * dt * .25 else maxf(0.0, stuck - dt); last = global_position
			if stuck > 1.0 and is_on_floor(): stuck = .4; velocity.y = 3.4
			if d > 32.0 or stuck > 6.0: _catch_up(l)
	velocity.x = move_toward(velocity.x, v.x, dt * 12.0); velocity.z = move_toward(velocity.z, v.z, dt * 12.0); velocity.y = velocity.y - 12.0 * dt if not is_on_floor() else minf(velocity.y, 3.4) - .3
	move_and_slide(); if global_position.y < -20 and l: _catch_up(l)
	var h := Vector2(velocity.x, velocity.z); if h.length() > .3: rotation.y = lerp_angle(rotation.y, atan2(-h.x, -h.y), minf(1, dt * 7)); still_t = 0.0
	else: still_t += dt; if found and l and l.global_position.distance_to(global_position) < 7: var q := l.global_position - global_position; rotation.y = lerp_angle(rotation.y, atan2(-q.x, -q.z), minf(1, dt * 2))
	height = move_toward(height, 1.02 if crouch else 1.72, dt * 3.0); _pose(h, dt)
	step += h.length() * dt
	if step > (1.15 if crouch else 1.7): step = 0.0; G.make_noise(global_position + Vector3.UP * .4, 1.6 if crouch else 5.0 if wd < .1 else 8.0, self)
	if found and not down:
		var cosy: bool = G.level.warm.any(func(q): return q.distance_to(global_position) < 4.0); cough_t -= dt * (0.0 if cosy else 1.7 if wd > .3 else 1.0); hp = minf(100.0, hp + dt * (6.0 if cosy else .4))
		if cough_t <= 0.0: cough_t = randf_range(26, 44); cough()
	send -= dt; if send <= 0.0: send = .1; Net.npc(PackedFloat32Array([global_position.x, global_position.y, global_position.z, rotation.y, h.x, h.y, height, hp, float(down), bleed]))

func cough() -> void: Snd.at("cough%d" % (randi() % 3), global_position + Vector3.UP * 1.5, 1, 1.0, 45, 6); G.make_noise(global_position + Vector3.UP * .4, 21.0, self)

func _catch_up(l: Node3D) -> void: ## lost behind a rock: put him back at your heels rather than leave you to search
	stuck = 0.0
	for a in 12:
		var p := l.global_position + Vector3(cos(a * .52), 0, sin(a * .52)) * 1.6
		if G.player._fits(p, 1.5) and G.player._floor_at(p, .5, .7) and not G.player._hit(l.global_position + Vector3.UP, p + Vector3.UP): global_position = p; velocity = Vector3.ZERO; return
	global_position = l.global_position

func _pose(h: Vector2, dt: float) -> void:
	var lv := basis.inverse() * Vector3(h.x, 0, h.y); op.move = Vector2(-lv.x, -lv.z); op.crouch = move_toward(op.crouch, clampf((1.72 - height) / .70, 0, 1), dt * 5.0); op.rig = "down" if down else ""

func feed(a: PackedFloat32Array) -> void: if a.size() == 10: net = a; hp = a[7]; down = a[8] > .5; bleed = a[9]; height = a[6]
func _copy(dt: float) -> void:
	if net.is_empty(): return
	var g := Vector3(net[0], net[1], net[2]); global_position = g if g.distance_to(global_position) > 3.0 else global_position.lerp(g + Vector3(net[4], 0, net[5]) * .08, 1.0 - exp(-dt * 11.0)); rotation.y = lerp_angle(rotation.y, net[3], 1.0 - exp(-dt * 11.0)); _pose(Vector2(net[4], net[5]), dt)
