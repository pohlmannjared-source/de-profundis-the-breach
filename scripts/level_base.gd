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

## Air underground: a haze that swallows the far end of every tunnel, thicker near the ground and never quite even.
const HAZE := {"mission1": .034, "mission2": .034, "mission3": .017, "mission4": .008}
func murk(water: bool) -> void:
	var h: float = HAZE.get(id, 0.0); env.fog_enabled = water or h > 0.0; env.fog_light_energy = 1.0; env.fog_sky_affect = 1.0
	env.fog_light_color = Color(.02, .10, .085) if water else Color(.011, .013, .015); env.fog_density = .11 if water else h * (.35 if player and player.nvg_on else 1.0)
func _mist() -> void:
	murk(false); if not HAZE.has(id): return
	var lo := Vector3.INF; var hi := -Vector3.INF
	for k in L.marks: lo = lo.min(L.marks[k]); hi = hi.max(L.marks[k])
	var n := FastNoiseLite.new(); n.frequency = .055; n.fractal_octaves = 3; n.seed = 7; var t := NoiseTexture3D.new(); t.width = 48; t.height = 24; t.depth = 48; t.seamless = true; t.noise = n; var ramp := Gradient.new(); ramp.set_color(0, Color.BLACK); ramp.set_color(1, Color.WHITE); ramp.set_offset(0, .38); ramp.set_offset(1, .78); t.color_ramp = ramp
	var floors := [0.0]; for k in L.marks: if floors.all(func(f): return absf(f - L.marks[k].y) > 6.0): floors.append(L.marks[k].y)
	for f in floors: # one layer lying on each level that anybody walks on
		var v := FogVolume.new(); v.size = Vector3(hi.x - lo.x + 24, 5.0, hi.z - lo.z + 24); var fm := FogMaterial.new(); fm.density = .16 if id != "mission4" else .07; fm.albedo = Color(.62, .68, .72); fm.density_texture = t; fm.height_falloff = .55; fm.edge_fade = .1; v.material = fm; add_child(v); v.position = Vector3((lo.x + hi.x) * .5, float(f) + 1.4, (lo.z + hi.z) * .5)

func setup(level: String, at: Vector3, yaw := 0.0) -> void:
	id = level; G.level = self; add_child(L); L.build(level, self); env = L.make_env(level); var we := WorldEnvironment.new(); we.environment = env; add_child(we); G.env_quality(env); G.settings_changed.connect(_q)
	player = Player.new(); add_child(player); player.global_position = at; player.rotation.y = yaw; hud = player.hud; player.died.connect(_dead); _mist(); _settle()

## Nobody dies sitting up in the middle of a floor. Every body is put with its back flat against the nearest
## wall, crate or rock face that is tall enough, and laid face down where there is nothing to lean on.
func _settle() -> void:
	# rubble and the like are only roughly boxed in for walking round: nobody leans on the empty corner of a box
	for q in L.bodies: q[1].collision_layer = 0
	_settle_all()
	for q in L.bodies: if q[2] != "web": q[1].collision_layer = 1
func _backed(at: Vector3, n: Vector3) -> bool: ## really something there, from the belt to the shoulders and right across
	var s := n.cross(Vector3.UP)
	for y in [.28, .45, .62, .80]:
		for k in [-.17, 0.0, .17]:
			var a: Vector3 = at + n * .30 + s * k + Vector3.UP * y; var h := player._hit(a, a - n * .46); if h.is_empty(): return false
			var c: Node = h.collider.get_child(0) if h.collider.get_child_count() else null; if not (c is CollisionShape3D and c.shape is ConcavePolygonShape3D): return false
			if (h.position - a).length() < .19: return false
	return true
func _settle_all() -> void:
	for q in L.bodies:
		if q[2] == "web": continue
		var o: OperatorModel = q[0]; var b: StaticBody3D = q[1]; b.collision_layer = 0; var f := player._hit(o.global_position + Vector3.UP * .45, o.global_position + Vector3.DOWN * 1.5); var p: Vector3 = f.position if f else o.global_position; var best := {}
		if q[2] == "dead":
			for i in 48:
				var d := Vector3(cos(i * TAU / 48), 0, sin(i * TAU / 48)); var lo := player._hit(p + Vector3.UP * .32, p + Vector3.UP * .32 + d * 2.8); var hi := player._hit(p + Vector3.UP * .78, p + Vector3.UP * .78 + d * 3.0)
				if lo.is_empty() or hi.is_empty() or absf(hi.normal.y) > .45: continue
				var a := Vector2(lo.position.x - p.x, lo.position.z - p.z).length(); var c := Vector2(hi.position.x - p.x, hi.position.z - p.z).length(); var n := Vector3(hi.normal.x, 0, hi.normal.z).normalized(); if n.dot(-d) < .55 or c - a > .30 or a - c > .22: continue
				var at := Vector3(hi.position.x, p.y, hi.position.z); var s := c + absf(a - c) * 1.5
				if player._hit(at + n * .35 + Vector3.UP * .30, at + n * 1.25 + Vector3.UP * .30): continue # no room for the legs
				if not _backed(at, n): continue
				if best.is_empty() or s < best.s: best = {"s": s, "at": at, "n": n}
		if best.size():
			o.rotation.y = atan2(best.n.x, best.n.z); var to: Vector3 = best.at + best.n * (o.back() * o.scale.z - .035); var g := player._hit(to + Vector3.UP * .5, to + Vector3.DOWN * .8); o.global_position = g.position if g else to
		else: # face down, along whichever way is flattest
			if q[2] == "dead": o.pose = "prone"; o._pose(0.0); q[2] = "prone"; var c: CollisionShape3D = b.get_child(0); c.shape = c.shape.duplicate(); c.shape.height = 1.7; c.shape.radius = .2; c.position.y = .2; c.rotation.x = PI / 2
			var y0 := o.rotation.y; var w := 1e9
			for i in 12:
				var y := y0 + i * TAU / 12; var d := Vector3(sin(y), 0, cos(y)); var hs := []; var bump := false
				for k in [-.85, -.4, .4, .85]: var h := player._hit(p + d * float(k) + Vector3.UP * .7, p + d * float(k) + Vector3.DOWN * .8); hs.append(h.position.y - p.y if h else 9.0); bump = bump or player._hit(p + Vector3.UP * .25, p + d * float(k) + Vector3.UP * .25).size() > 0
				var s: float = (hs.max() - hs.min()) + absf(hs[0] + hs[3]) * .5 + (5.0 if bump else 0.0) + i * .012; if s < w: w = s; o.rotation.y = y; o.set_meta("tilt", atan2(hs[3] - hs[0], 1.7))
			o.global_position = p; o.rotation.x = -float(o.get_meta("tilt")) if absf(o.get_meta("tilt")) < .4 else 0.0
		b.global_position = o.global_position; b.rotation = o.rotation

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
## Clear height over a body lying in the water here: the lowest roof above it, and a little way ahead, behind and beside.
func headroom(n: Node3D, size: float) -> float:
	var s := n.get_world_3d().direct_space_state; var o := n.global_position; var f := -n.global_basis.z; var r := n.global_basis.x; var b := 9.0
	for d in [Vector3.ZERO, f * .55 * size, f * 1.15 * size, f * -.65 * size, r * .34 * size, r * -.34 * size]:
		var a: Vector3 = o + Vector3.UP * .35 + d
		var w := s.intersect_ray(PhysicsRayQueryParameters3D.create(o + Vector3.UP * .35, a, 1)) if d != Vector3.ZERO else {}
		if w: a = w.position - (d as Vector3).normalized() * .06 # a wall in between: look up just short of it
		var h := s.intersect_ray(PhysicsRayQueryParameters3D.create(a, a + Vector3.UP * 8.0, 1)); if h: b = minf(b, h.position.y - o.y)
	return b

## Is anybody standing here lit up by the lamps of the level? Creatures do not care. The infected do.
var _lamps: Array = []
func lit(p: Vector3) -> bool:
	if _lamps.is_empty(): for g in L.light_groups.values(): _lamps.append_array(g)
	for l in _lamps:
		if is_instance_valid(l) and l.visible and l.light_energy > .35:
			var r: float = (l.omni_range if l is OmniLight3D else l.spot_range) * .62
			if l.global_position.distance_squared_to(p) < r * r: return true
	return false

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

func events() -> Array: return ["_say", "_mark", "_obj", "_toast", "_wipe", "_sal_got", "_sal_put", "_locker", "_vault", "_vault_open"]  ## what the host may trigger on clients
func requests() -> Array: return ["_sal_drop", "_sal_bag"]                                           ## what clients may ask of the host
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
	_laid.append(mk); if what == "belt": n = 1; model = "beltbox" # a hundred rounds is a hundred rounds
	var g: Node3D = LevelLoader.fetch(model).instantiate(); add_child(g); g.global_position = mk; g.rotation.y = randf() * TAU
	var under_ := player._hit(mk + Vector3.UP * .30, mk + Vector3.DOWN * 1.2) # flat on whatever is there, whatever its height
	if under_: g.global_position.y = under_.position.y - _foot(g); if under_.normal.y > .8: g.basis = Basis(Quaternion(Vector3.UP, under_.normal)) * g.basis
	if model in ["ammobox", "beltbox", "pistolbox"] or not Net.on: return Interact.make(self, mk + Vector3.UP * .12, Vector3(.4, .4, .4), text, func(): g.queue_free(); player.pick(what, n), 0, true)
	# in co-op ammunition boxes hold enough for each operator, but a trauma kit or battery goes to whoever takes it
	var i := Interact.make(self, mk + Vector3.UP * .12, Vector3(.4, .4, .4), text, func(): Net.give(Net.actor, what, n), 0, true).share("item_%.1f_%.1f" % [mk.x, mk.z]); _taken(i, g); return i

func _foot(n: Node3D) -> float: ## how far the lowest point of a model is from its origin
	var y := INF
	for q in n.find_children("*", "MeshInstance3D", true, false): var a: AABB = q.get_aabb(); var t := n.global_transform.affine_inverse() * (q as Node3D).global_transform; for i in 8: y = minf(y, (t * a.get_endpoint(i)).y)
	return y if y < INF else 0.0

## Puts something small down beside a marked spot: on the same crate or table if there is room, else on the floor.
func beside(mk: Vector3, model: String, what: String, n: int, text: String, turn := 0) -> Interact: return item(spot(mk, turn), model, what, n, text)
var _laid: Array = []     ## where small things already lie
func spot(mk: Vector3, turn := 0, gap := .20) -> Vector3:
	var best := mk
	for d in [.24, .34, .46, .70, .95]:
		for a in 10:
			var q: Vector3 = mk + Vector3(cos((a + turn) * TAU / 10.0), 0, sin((a + turn) * TAU / 10.0)) * float(d); var hit := player._hit(q + Vector3.UP * .35, q + Vector3.DOWN * 1.6)
			if hit.is_empty() or hit.normal.y < .94 or d < .5 and absf(hit.position.y - mk.y) > .07: continue
			var ok := not _laid.any(func(l): return l.distance_to(hit.position) < gap)
			for o in [Vector3(gap * .45, 0, 0), Vector3(gap * -.45, 0, 0), Vector3(0, 0, gap * .45), Vector3(0, 0, gap * -.45)]: var e := player._hit(q + o + Vector3.UP * .35, q + o + Vector3.DOWN * 1.7); if e.is_empty() or absf(e.position.y - hit.position.y) > .03: ok = false
			if ok: return hit.position + Vector3.UP * .002
	return best
func pistol_ammo(marks_: Array) -> void: for i in marks_.size(): beside(m(marks_[i]), "pistolbox", "mags_p", 1, "Take pistol ammunition", i)
func noisemakers(marks_: Array) -> void: for i in marks_.size(): beside(m(marks_[i]), "noisemaker", "noisemaker", 1, "Take noisemaker", i + 4)

# ---- salvage: the same finds for everyone in the squad, whoever takes one has it
var finds := {}           ## key -> [Interact, model]
func salvage() -> void:
	Salvage.enter(id); var r := RandomNumberGenerator.new(); r.seed = Salvage.roll * 31 + G.depth(id)
	for tier in 3:
		var l: Array = Salvage.SPOTS[id][tier].duplicate()
		for i in range(l.size() - 1, 0, -1): var j := r.randi_range(0, i); var t = l[i]; l[i] = l[j]; l[j] = t
		for i in Salvage.COUNT[tier]:
			var k: String = Salvage.FIND[tier][r.randi() % Salvage.FIND[tier].size()]; var v := int(roundf(Salvage.KINDS[k][4] * Salvage.DEEPER[id] * r.randf_range(.88, 1.14) / 5.0) * 5.0); var key := "sal_%d_%d" % [tier, i]; var p := spot(m(l[i]), i * 3 + tier, .36); _laid.append(p)
			if not Salvage.taken.has(key): _find(key, k, v, p)
	for key in Salvage.loose: _lay(key, Salvage.loose[key])
	_search(r); vault = Vault.fit(self)
	Shelves.fill(self, r)
	if vault: doc(spot(m("am1"), 6, .34), "Assay office, standing order", VAULT_NOTE[id])

var vault: Vault
func _vault(run: bool, jam: bool, at: float, cleared: int) -> void: if vault: vault.state(run, jam, at, cleared)
func _vault_open() -> void: if vault: vault.opened()
const VAULT_NOTE := {
	"mission1": "The assay vault on this level is behind the pumps in PUMP STATION 2. Bars and sealed samples go in at the end of every shift.\n\nThe combination went up in the cage with Hallam and Hallam did not come back.\n\nMaintenance have clamped a drill to the door. They say a minute and a half. They also say it jams, and that you can hear it from the hoist.",
	"mission2": "Until the level is pumped dry the assay vault stays shut. It is in the west wall of the BOILER HOUSE, which is the only room I trust to stay above water.\n\nThere is a drill on the door for emergencies. It is not subtle. If you start it, have somebody watch both doorways.",
	"mission3": "Assay vault: west wall of the CREW MESS, past the tables. I know. It was the only wall that would take the weight.\n\nDrill is on the door. Run it when the ground shakes and nobody will hear you. Run it when it doesn't and everybody will.",
	"mission4": "The assay vault is in PLANT, behind the fans, because plant is the only room on this floor where nobody is trying to think.\n\nThere is a drill on it. Do not run the drill without the fans. Do not run the drill [i]with[/i] the fans, if you can help it."}

# ---- lockers and top bunks: mostly nothing, sometimes something. The same for the whole squad
const STASH := [["pistol", 24], ["ammo", 22], ["battery", 12], ["chem", 11], ["noisemaker", 10], ["flare", 9], ["medkit", 6], ["tape", 4], ["board", 2]]
var stash := {}           ## key -> [what, value] still to be found
var doors := {}           ## key -> [door, side it opens]
func _search(r: RandomNumberGenerator) -> void:
	var n := 0
	for g in L.found.get("lockers", []):
		for j in 3:
			var key := "lk_%d_%d" % [n, j]; var got := _roll(r, .28); if got.size(): stash[key] = got
			var dr: Node3D = g.find_children("Door%d" % (j + 1), "MeshInstance3D", true, false)[0]; doors[key] = [dr, g, j]
			if Salvage.taken.has(key): dr.rotation.y = -1.85; continue
			var i := Interact.make(self, g.to_global(Vector3(-.42 + j * .42, 1.1, .30)), Vector3(.36, 1.5, .36), "Open the locker", func(): _opened(key), .45, true).share(key); i.busy = "Opening the locker"; i.rotation.y = g.rotation.y; i.gate = func(): return "" if g.to_local(player.global_position).z > 0.0 else "Not from this side"
		n += 1
	n = 0
	for g in L.found.get("bunk", []):
		var got := _roll(r, .24); var key := "bk_%d" % n; n += 1
		if got.is_empty() or Salvage.taken.has(key): continue
		var p: Vector3 = g.to_global(Vector3(r.randf_range(-.05, .55), 2.1, r.randf_range(-.12, .12))); var h := player._hit(p, p + Vector3.DOWN * 1.2); if h and h.position.y > g.global_position.y + 1.2: _put_out(key, got, h.position)

func _roll(r: RandomNumberGenerator, chance: float) -> Array:
	var yes := r.randf() < chance; var x := r.randi() % 100; var v := r.randf_range(.88, 1.14); if not yes: return [] # always the same number of throws
	for q in STASH:
		x -= q[1]
		if x < 0: return [q[0], int(roundf(Salvage.KINDS[q[0]][4] * Salvage.DEEPER[id] * v / 5.0) * 5.0) if Salvage.KINDS.has(q[0]) else 1]
	return []
func _put_out(key: String, got: Array, p: Vector3) -> void:
	match got[0]:
		"tape", "board": if not Salvage.taken.has("s_" + key): _find("s_" + key, got[0], got[1], p)
		"ammo": item(p, "ammobox", call("_ammo"), 1, "Take ammunition")
		"pistol": item(p, "pistolbox", "mags_p", 1, "Take pistol ammunition")
		"chem": item(p, "chemlight", "chem", 2, "Take chem-lights")
		_: item(p, got[0], got[0], 1, "Take %s" % {"battery": "battery", "noisemaker": "noisemaker", "flare": "flare", "medkit": "trauma kit"}[got[0]])

func _opened(key: String) -> void: G.make_noise((doors[key][0] as Node3D).global_position, 5.5, player); ev("_locker", [key]) ## host
func _locker(key: String) -> void:
	if not doors.has(key) or Salvage.taken.has(key): return
	Salvage.taken[key] = true; var d: Array = doors[key]; Snd.here("creak%d" % (randi() % 2), d[0].global_position, -9, randf_range(1.5, 1.8), 18, 2.5); create_tween().tween_property(d[0], "rotation:y", -1.85, .55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if stash.has(key): _put_out(key, stash[key], d[1].to_global(Vector3(-.42 + d[2] * .42, 1.372, .02)))
	elif Net.actor == Net.me() or not Net.on: hud.toast("NOTHING")

func _find(key: String, k: String, v: int, p: Vector3) -> void:
	var g: Node3D = LevelLoader.fetch(Salvage.KINDS[k][1]).instantiate(); add_child(g); g.global_position = p; g.rotation.y = float(hash(key) % 628) * .01; var big := Salvage.slots(k) > 1
	var i := Interact.make(self, p + Vector3.UP * .13, Vector3(.46, .42, .46), "Take it", func(): ev("_sal_got", [key, Net.actor]), .9 if big else .35, true).share(key); finds[key] = [i, g, k, v]; i.busy = "Packing the %s" % Salvage.title(k).to_lower()
	i.gate = func(): return "Pack full (%d of %d).  %s, %s, is not worth more than what you have" % [Salvage.used(player.pack), G.space(), Salvage.title(k), Salvage.money(v)] if Salvage.swap(player.pack, G.space(), k, v) == null else ""
	i.says = func():
		var s = Salvage.swap(player.pack, G.space(), k, v); var t := "Take the %s   %s   %s" % [Salvage.title(k).to_lower(), Salvage.money(v), "two slots" if big else "one slot"]
		return t if s == null or s.is_empty() else "%s   (leave %s)" % [t, " and ".join(s.map(func(q): return Salvage.title(player.pack[q][0]).to_lower() + " " + Salvage.money(player.pack[q][1])))]

func _lay(key: String, a: Array) -> void: ## something put down by a player
	if a[0] != "bag": _find(key, a[0], a[1], a[2]); return
	var p: Vector3 = a[2]; var g: Node3D = LevelLoader.fetch("s_bag").instantiate(); add_child(g); g.global_position = p; g.rotation.y = float(hash(key) % 628) * .01; var l := OmniLight3D.new(); l.light_color = Color(1, .10, .05); l.omni_range = 3.2; l.light_energy = 1.1; l.position = Vector3(.13, .52, .03); g.add_child(l)
	var tw := l.create_tween().set_loops(); tw.tween_property(l, "light_energy", 0.0, .12); tw.tween_interval(1.1); tw.tween_property(l, "light_energy", 1.4, .06); tw.tween_interval(.12)
	var own_: bool = a[3] == Net.me(); var i := Interact.make(self, p + Vector3.UP * .22, Vector3(.6, .6, .6), "Go through %s pack   %s" % ["your old" if own_ else "%s's" % a[4], Salvage.money(Salvage.worth(a[1]))], func(): ev("_sal_got", [key, Net.actor]), 1.2, true).share(key); i.busy = "Emptying the pack"; finds[key] = [i, g, "bag", a[1]]
	i.gate = func(): return "" if a[1].any(func(q): return Salvage.used(player.pack) + Salvage.slots(q[0]) <= G.space()) else "Pack full (%d of %d)" % [Salvage.used(player.pack), G.space()]
	hud.pins[key] = [p + Vector3.UP * .5, "YOUR PACK" if own_ else "%s'S PACK" % a[4]]

func _sal_got(key: String, who: int) -> void: ## everywhere: this one is gone, and `who` has it
	if not finds.has(key): return
	var f: Array = finds[key]; finds.erase(key); hud.pins.erase(key); Salvage.taken[key] = true; var was: Array = Salvage.loose.get(key, []); Salvage.loose.erase(key); var at: Vector3 = f[1].global_position; f[0].queue_free(); f[1].queue_free()
	if who != Net.me(): Snd.here("pickup", at, -6); return
	if f[2] != "bag":
		var s = Salvage.swap(player.pack, G.space(), f[2], f[3])
		if s == null: Net.ask.call_deferred("_sal_drop", [f[2], f[3], at]); return # somebody was quicker, or it no longer fits
		var out: Array = s.map(func(q): return player.pack[q]); s.sort(); s.reverse()
		for q in s: player.pack.remove_at(q)
		for q in out: Net.ask.call_deferred("_sal_drop", [q[0], q[1], at])
		player.stow(f[2], f[3]); return
	var l: Array = f[3].duplicate(); l.sort_custom(func(a, b): return float(a[1]) / Salvage.slots(a[0]) > float(b[1]) / Salvage.slots(b[0])); var rest := []
	for q in l:
		if Salvage.used(player.pack) + Salvage.slots(q[0]) <= G.space(): player.stow(q[0], q[1])
		else: rest.append(q)
	if rest.size(): Net.ask.call_deferred("_sal_bag", [rest, at, was[3] if was.size() > 3 else 0, was[4] if was.size() > 4 else "Someone"])

func _sal_put(key: String, a: Array) -> void:
	if a[0] == "bag": # one pack each: the last one is all there is to find
		for k in Salvage.loose.keys():
			if Salvage.loose[k][0] == "bag" and Salvage.loose[k][3] == a[3]:
				Salvage.loose.erase(k); hud.pins.erase(k); if finds.has(k): finds[k][0].queue_free(); finds[k][1].queue_free(); finds.erase(k)
		if a[1].is_empty(): return
	Salvage.loose[key] = a; _lay(key, a)

## Host: a player has put something down. Never trust what it is said to be worth.
func _sal_drop(k: String, v: int, p: Vector3) -> void:
	if not Salvage.KINDS.has(k) or not p.is_finite(): return
	Salvage.count += 1; ev("_sal_put", ["drop_%d" % Salvage.count, [k, clampi(v, 0, 2000), _rest(p, .30)]])
func _sal_bag(l: Array, p: Vector3, owner_: int, who: String) -> void:
	l = l.filter(func(q): return q is Array and q.size() == 2 and Salvage.KINDS.has(q[0])).map(func(q): return [q[0], clampi(int(q[1]), 0, 2000)]).slice(0, 12); if not p.is_finite(): return
	Salvage.count += 1; ev("_sal_put", ["drop_%d" % Salvage.count, ["bag", l, _rest(p, .30), owner_, who.left(12)]])
func _rest(p: Vector3, gap: float) -> Vector3: ## on the ground near here, clear of anything already lying there
	var f := player._hit(p + Vector3.UP * .5, p + Vector3.DOWN * 4.0); var b: Vector3 = f.position if f else p; var o := finds.values().map(func(q): return q[1].global_position)
	for k in 16:
		var q := b + Vector3(cos(k * 2.4), 0, sin(k * 2.4)) * .11 * k; var h := player._hit(q + Vector3.UP * .5, q + Vector3.DOWN * .8)
		if h and h.normal.y > .8 and not o.any(func(z): return z.distance_to(h.position) < gap) and not player._hit(b + Vector3.UP * .3, h.position + Vector3.UP * .3): return h.position
	return b

func _taken(i: Interact, g: Node3D) -> void:
	while is_instance_valid(i) and i.enabled: await get_tree().physics_frame
	if is_instance_valid(g): g.queue_free()

func doc(mk: Vector3, head: String, body: String) -> Interact:
	var q := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = Vector3(.21, .006, .29); q.mesh = b; q.material_override = load("res://materials/paper.tres"); add_child(q); var h := player._hit(mk + Vector3.UP * .25, mk + Vector3.DOWN * .9); if h: mk = h.position + h.normal * .004
	q.global_position = mk; q.rotation.y = randf_range(-.5, .5); if h: q.global_basis = Basis(Quaternion(Vector3.UP, h.normal)) * q.global_basis # it lies the way the ground does
	return Interact.make(self, mk + Vector3.UP * .06, Vector3(.45, .3, .45), "Read", func(): G.main.show_doc(head, body))

## Makes a prop's lever swing with hold progress. from/to are angles in radians.
func lever_tick(it: Interact, node: Node3D, from := -.75, to := .75) -> void:
	var f := node.find_children("Lever", "MeshInstance3D", true, false)
	if f.is_empty(): return
	var lv: MeshInstance3D = f[0]; lv.rotation.x = from
	it.tick = func(k: float): if is_instance_valid(lv): lv.rotation.x = lerpf(from, to, smoothstep(0.0, 1.0, k))

func _dead() -> void:
	if over: return
	over = true; player.lose_pack(); hud.clear_say(); player.disarm(true); var t := create_tween(); t.set_parallel(); t.tween_property(player.head, "position:y", .28, .7).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BOUNCE); t.tween_property(player.head, "rotation:z", 1.2, .7); await wait(1.0); hud.fade_out(1.2); await wait(1.4); if not is_instance_valid(self): return
	var pk := "\nYour pack is where you fell. Die again before you reach it and it is gone." if Salvage.loose.values().any(func(q): return q[0] == "bag" and q[3] == Net.me()) else ""; G.main.show_dead((why if why != "" else "The whole squad stopped transmitting." if Net.on else "You stopped transmitting at -%d m." % G.depth(id) if G.depth(id) > 0 else "You stopped answering, forty metres from your own bed.") + pk)

func retry() -> void:
	if Net.on: Net.begin(id, cp)
	else: G.main.go(id, cp)

func _spread(at: Vector3) -> void: ## squadmates start side by side, never inside a wall
	var i := Net.roster.keys().find(Net.me())
	for k in 24:
		var p := at + Vector3(cos(k * 2.4), 0, sin(k * 2.4)) * (.35 + k * .06) if k + i > 0 else at
		if k % maxi(1, Net.size) == i and player._fits(p, 1.6) and player._floor_at(p, .5, .6): player.global_position = p; return
