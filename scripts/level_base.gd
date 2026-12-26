class_name LevelBase
extends Node3D
## Shared by the hub, the training wing and the mission.

var L := LevelLoader.new()
var player: Player
var env: Environment
var dark := false
var id := ""
var hud: HUD
var over := false
var cp := 0
var why := ""             ## reason shown on the failure screen, if not the usual one
var cold := false         ## standing in water costs warmth here
var warm: Array = []      ## heaters: places to dry off
var _wt: Array = []       ## water planes: [node, half size]

func setup(level: String, at: Vector3, yaw := 0.0) -> void:
	id = level; G.level = self; add_child(L); L.build(level, self); env = L.make_env(level); var we := WorldEnvironment.new(); we.environment = env; add_child(we); G.env_quality(env); G.settings_changed.connect(_q)
	player = Player.new(); add_child(player); player.global_position = at; player.rotation.y = yaw; hud = player.hud; player.died.connect(_dead)

func _q() -> void: if env: G.env_quality(env)
## How far below the surface this point is. 0 when dry.
func depth_at(p: Vector3) -> float:
	if _wt.is_empty():
		for w in get_tree().get_nodes_in_group("water"): _wt.append([w, w.get_meta("size") * .5])
		if _wt.is_empty(): _wt.append([null, Vector2.ZERO])
	var b := 0.0
	for w in _wt:
		if w[0] == null: continue
		var o: Vector3 = w[0].global_position
		if absf(p.x - o.x) < w[1].x and absf(p.z - o.z) < w[1].y: b = maxf(b, o.y - p.y)
	return maxf(0.0, b - pocket(p)) if b > 0.0 else 0.0
func pocket(_p: Vector3) -> float: return 0.0 ## how much lower the water stands where air is trapped
func _exit_tree() -> void: if G.settings_changed.is_connected(_q): G.settings_changed.disconnect(_q)
static func peek(level: String, n: String) -> Vector3: ## marker position before the level is built
	return LevelLoader.v3(JSON.parse_string(FileAccess.get_file_as_string("res://assets/levels/%s.json" % level)).marks[n].p)
func m(n: String) -> Vector3: return L.marks[n]
func tag(n: String) -> Node3D: return L.tags[n][0]
func wait(t: float) -> void: await get_tree().create_timer(t, false).timeout
func until(c: Callable) -> void:
	while not c.call(): await get_tree().physics_frame
func near(p: Vector3, r: float) -> bool: return anyone(func(q): return q.global_position.distance_to(p) < r)
func anyone(f: Callable) -> bool: return Net.squad().any(f)

## Something that happens on every machine. In single-player it simply happens. In co-op only the host may start it.
func ev(fn: String, args := []) -> void:
	if Net.client(): return
	if Net.on: Net.send_ev(fn, args)
	var e := Net.echo; Net.echo = true; callv(fn, args); Net.echo = e

func events() -> Array: return ["_say", "_mark", "_obj", "_toast", "_wipe"]  ## what the host may trigger on clients
func requests() -> Array: return []                                           ## what clients may ask of the host
func _say(w: String, t: String, d: float) -> void: hud.say(w, t, d)
func _mark(a: Array) -> void: hud.markers = a
func _obj(t: String, l: String) -> void: hud.objective(t, l)
func _toast(t: String) -> void: hud.toast(t)
func _wipe() -> void: _dead()
func objective(t: String, l := "") -> void: ev("_obj", [t, l])
func toast(t: String) -> void: ev("_toast", [t])
func say(w: String, t: String, d := 0.0) -> void: ev("_say", [w, t, d])
func quiet() -> void: await until(func(): return not hud.busy())
func mark(p: Vector3, t: String) -> void: ev("_mark", [[[p, t]]])
func unmark() -> void: ev("_mark", [[]])

func item(mk: Vector3, model: String, what: String, n: int, text: String) -> Interact:
	var g: Node3D = LevelLoader.fetch(model).instantiate(); add_child(g); g.global_position = mk; g.rotation.y = randf() * TAU
	if model == "ammobox" or not Net.on: return Interact.make(self, mk + Vector3.UP * .12, Vector3(.4, .4, .4), text, func(): g.queue_free(); player.pick(what, n), 0, true)
	# in co-op ammunition boxes hold enough for each operator, but a trauma kit or battery goes to whoever takes it
	var i := Interact.make(self, mk + Vector3.UP * .12, Vector3(.4, .4, .4), text, func(): Net.give(Net.actor, what, n), 0, true).share("item_%.1f_%.1f" % [mk.x, mk.z]); _taken(i, g); return i

func _taken(i: Interact, g: Node3D) -> void:
	while is_instance_valid(i) and i.enabled: await get_tree().physics_frame
	if is_instance_valid(g): g.queue_free()

func doc(mk: Vector3, head: String, body: String) -> Interact:
	var q := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = Vector3(.21, .006, .29); q.mesh = b; q.material_override = load("res://materials/paper.tres"); add_child(q); q.global_position = mk; q.rotation.y = randf_range(-.5, .5)
	return Interact.make(self, mk + Vector3.UP * .06, Vector3(.45, .3, .45), "Read", func(): G.main.show_doc(head, body))

## Makes a prop's lever swing with hold progress. from/to are angles in radians.
func lever_tick(it: Interact, node: Node3D, from := -.75, to := .75) -> void:
	var f := node.find_children("Lever", "MeshInstance3D", true, false)
	if f.is_empty(): return
	var lv: MeshInstance3D = f[0]; lv.rotation.x = from
	it.tick = func(k: float): if is_instance_valid(lv): lv.rotation.x = lerpf(from, to, smoothstep(0.0, 1.0, k))

func _dead() -> void:
	if over: return
	over = true; hud.clear_say(); player.disarm(true); var t := create_tween(); t.set_parallel(); t.tween_property(player.head, "position:y", .28, .7).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BOUNCE); t.tween_property(player.head, "rotation:z", 1.2, .7); await wait(1.0); hud.fade_out(1.2); await wait(1.4); if not is_instance_valid(self): return
	G.main.show_dead(why if why != "" else "The whole squad stopped transmitting." if Net.on else "You stopped transmitting at -%d m." % G.depth(id))

func retry() -> void:
	if Net.on: Net.begin(id, cp)
	else: G.main.go(id, cp)
