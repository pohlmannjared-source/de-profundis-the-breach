class_name Mission
extends Tutorial
## Mission 1: Dead Air. Checkpoints: 0 hoist ride, 1 fuse found, 2 power on, 3 through the bulkhead, 4 rope released,
## 5 bottom of the rope, 6 back up with the recorder, 7 at the station.
var hoist: Hoist
var power := false
var fuse := false
var roped := false
var fuse_i: Interact
var winch_i: Interact
var mother: Creature
var gas_live := true
var rec_got := false
var rubble := []
var byp := []
var hunters := 0
var calm := 0.0
var lvl_t := 0.0
static var kept := {}
const BYP := Vector3(25.95, -.02, 27.85)   ## where Kilo closed off the fissure
var below := false        ## the lower level has been populated
var cracks := []          ## what waits in the walls of the drill chamber: [mark number, creatures]
var rec_by := -1          ## who carries the recorder: -1 not found yet, 0 lying somewhere, otherwise a peer id
var segs := []
var gen_i: Interact
var cd_t := 0.0           ## countdown shown while the hoist comes back
var cd_len := 0.0

func events() -> Array: return super() + ["_hoist", "_gate", "_ridef", "_spook", "_segs_gone", "_power_on", "_lights", "_swing", "_charge_set", "_cp", "_rec", "_quake", "collapse", "_boom", "_bell", "_landed", "_shake", "_music", "_leave", "_go_up", "_go_down_deep", "_got_fuse", "_rope_down", "_dust"]
func requests() -> Array: return super() + ["_ask_put", "on_shot"]
func _hoist(y: float, v: float) -> void: hoist.travel(y, v)
func _gate(on: bool) -> void: hoist.gate(on)
func _ridef(on: bool) -> void: hoist.ride = on
func _spook() -> void: player.stress = .5
func _segs_gone() -> void:
	for q in segs: q.queue_free()
	segs.clear()
func _lights(g: String, on: bool) -> void: L.set_group(g, on)
func _shake(k: float) -> void: player.shake = k
func _music(n: String, v: float) -> void: Snd.bed("music", n, v, "Music", .8)
func _swing() -> void: blast.swing()
func lost_mate(id: int) -> void: if rec_by == id: ev("_rec", [0, Transform3D(Basis.IDENTITY, Net.mates[id].global_position)])

func surface_at(_p: Vector3) -> String: return ""

func start(c: int) -> void:
	cp = c; dark = true; var at: Vector3 = [m0("start"), m0("pump"), m0("gen"), m0("door_in"), m0("winch"), m0("rap_bot"), m0("rap_top"), m0("station")][c]; setup("mission1", at + Vector3.UP * .05, 0.0); if Net.on: _spread(at + Vector3.UP * .05)
	player.face([Vector3(0, 0, 30), m("quarters"), m("cr_west"), m("camp"), m("sort"), m("cradle"), m("camp"), tag("callbox").global_position][c])
	if c > 0 and kept.get("level", "") == "mission1": player.inv = kept.inv.duplicate(); player.ammo = kept.ammo.duplicate(); player.battery = maxf(kept.battery, 45); player.mask_air = maxf(kept.mask, 40); player.stats = kept.stats.duplicate(); if player.inv.medkit < 1: player.inv.medkit = 1
	var nav := NavigationRegion3D.new(); if ResourceLoader.exists("res://assets/levels/mission1_nav.res"): nav.navigation_mesh = load("res://assets/levels/mission1_nav.res")
	add_child(nav); player.used.connect(func(w): used[w] = used.get(w, 0) + 1); G.noise.connect(_calm); Snd.bed("amb", "amb_deep", -8); L.set_group("power", false); L.set_group("wl_camp", true); L.set_group("wl_camp2", false)
	AutoDoor.fit(self, true)
	hoist = Hoist.wrap(tag("cage_m")); blast = Bulkhead.wrap(tag("door04")); _statics()
	var w := MeshInstance3D.new(); w = get_tree().get_first_node_in_group("water"); if w: Snd.loop3d("water", w, -14, 18)
	if c == 0: _ride_set()
	else:
		hoist.n.position.y = 34.0; hoist.goal = 34.0
		if c >= 1: _got_fuse(true)
		if c == 2 or c > 2 and kept.get("power", true): _power_on(true)
		if c >= 3: blast.swing()
		if c >= 4: _rope_down(true)
	if c == 7: collapse()
	Net.level_ready()
	if Net.client(): return # the host tells the story from here
	await Net.everyone_ready()
	if not is_instance_valid(self) or not is_inside_tree(): return
	if Net.on and c >= 6: ev("_rec", [1, Transform3D.IDENTITY])
	if c <= 2: _pop_west(c)
	if c in [3, 4]: _pop_sort(c)
	var c0 := _wander(m("cr_camp"), 3.0); c0.st = Creature.DORMANT; blast.opened.connect(func(loud): if loud and is_instance_valid(c0) and c0.alive: c0.stagger(3.0, Vector3.RIGHT))
	[_ride, _have_fuse, _to_door, _camp, _descend, _drill, _bypass, _hold_out][c].call()

func m0(n: String) -> Vector3: return peek("mission1", n)

func save_cp(n: int) -> void: ev("_cp", [n])
func _cp(n: int) -> void:
	cp = n
	if player.hp <= 0: # bled out, or still down: back in the fight at a checkpoint
		var o = Net.squad().filter(func(q): return q != player); if o.size() > 0: player.global_position = o[0].global_position + Vector3.UP * .05
		player.revive(60.0)
	kept = {"inv": player.inv.duplicate(), "ammo": player.ammo.duplicate(), "battery": player.battery, "mask": player.mask_air, "stats": player.stats.duplicate(), "power": power, "level": id, "side": player.side}; hud.toast("CHECKPOINT")
func _calm(_p: Vector3, r: float, s: Node) -> void: if s == player and r > 4: calm = 0.0

func _statics() -> void:
	item(m("am1"), "ammobox", _ammo(), 1, "Take ammunition"); item(m("am2"), "ammobox", _ammo(), 1, "Take ammunition"); item(m("am3"), "ammobox", _ammo(), 2, "Take ammunition"); item(m("med1"), "medkit", "medkit", 1, "Take trauma kit"); item(m("med2"), "medkit", "medkit", 1, "Take trauma kit"); item(m("med3") + Vector3.UP * .02, "medkit", "medkit", 1, "Take trauma kit"); item(m("bat1"), "battery", "battery", 1, "Take battery")
	for k in ["am4", "am5", "am6", "am7", "am8"]: item(m(k), "ammobox", _ammo(), 2, "Take ammunition")
	for k in ["med4", "med5", "med6"]: item(m(k), "medkit", "medkit", 1, "Take trauma kit")
	for k in ["bat2", "bat3"]: item(m(k), "battery", "battery", 1, "Take battery")
	pistol_ammo(["med1", "am4", "med4", "am6", "am8"]); noisemakers(["am2", "bat2", "med5", "am7"]); salvage()
	doc(m("log4"), "Pump station 2, shift book", "Pumps off since the 9th. No sense keeping water out of a place nobody will sleep in.\n\nKilo took a fuse out of the generator so nobody could start it by accident. Priya said the noise [i]teaches them where we live[/i].\n\nSpare is on this table. If you need it that badly, you already know what it will cost.")
	doc(m("log5"), "Crew quarters, note under a mug", "The little ones came first. We thought: vermin. Benno put out food.\n\nThey don't bite hard. That isn't what they are for. They find you, and then they [i]call[/i].")
	doc(m("log6"), "Winch box, taped inside the lid", "WINCH: PULL TO LOWER ROPE. IT SCREAMS LIKE HELL.\n\nWe wind the rope up when we are not on it. Something tried to use it.")
	doc(m("log7"), "Torn page, very steady handwriting", "She is asleep and the young are on her back. I have been here since yesterday, I think.\n\nShe can't see me. She is so large. She hears my watch, so I have stopped it.\n\nThey dragged the recorder in here because it ticks. They thought it was alive.")
	var fz: Node3D = LevelLoader.fetch("fuse").instantiate(); add_child(fz); fz.global_position = m("fuse"); fz.rotation.y = .4; fuse_i = Interact.make(self, m("fuse") + Vector3.UP * .12, Vector3(.6, .4, .5), "Take the fuse", func(): ev("_got_fuse", [false]), 0, true).share("fuse"); _taken(fuse_i, fz)
	winch_i = Interact.make(self, tag("winchbox").global_position + Vector3(-.3, 0, 0), Vector3(.8, 1.1, .9), "Release the winch (very loud)", _winch, 1.8, true).share("winch"); lever_tick(winch_i, tag("winchbox"))
	doc(m("log1"), "Generator hall, wall clipboard", "[i]Handwritten[/i]\n\nTo whoever restarts this: it is very loud. You will be able to hear it from the hoist. So will they.\n\nStart it, then get out of this room. Don't stand here feeling clever.\n\n- Priya, Survey Kilo")
	doc(m("log2"), "Kilo log, day 5", "Rope is in. Sixteen metres to the old drill chamber floor.\n\nBenno says the clicking stops when we stop. We tested it. We all stood still, and it stopped. Then it started again on its own, closer, and Benno hadn't moved.\n\nRecorder goes in tomorrow. Two hours, then home.\n\nThere's bad air in the north fissure. Methane, going by the smell of nothing at all. We've blocked it off.")
	doc(m("log3"), "Kilo log, last page", "Priya is keeping very still. She's good at it.\n\nI think it knows we're here. I think it's being polite.\n\nIf you're reading this: the recorder is running. Take it. It was worth it, the floor is [i]")
	var cb := tag("callbox").global_position; var ci := Interact.make(self, cb + Vector3(-.3, 0, 0), Vector3(.7, 1.1, .8), "Call the hoist", _call, 1.4, true).share("call"); lever_tick(ci, tag("callbox"))
	ci.gate = func(): return "" if rec_got else "Not without the recorder"
	gen_i = Interact.make(self, tag("gen").to_global(Vector3(-.45, 1.2, .35)), Vector3(.9, .8, .6), "Fit the fuse and start the generator (very loud)", func(): _power(); if blast.open: toast("POWER RESTORED"), 2.2, true).share("gen"); gen_i.gate = func(): return "" if fuse else "The main fuse has been taken out"
	lever_tick(gen_i, tag("gen"), 0.0, .9); _rec_setup()
	# Kilo boarded up the north fissure. The ground takes the boards down
	var bw: Node3D = LevelLoader.fetch("barricade").instantiate(); add_child(bw); bw.global_position = BYP; bw.rotation.y = deg_to_rad(18.4); byp.append(bw); var bs := StaticBody3D.new(); bs.set_meta("surf", "wood"); bs.set_meta("no_mantle", true); bw.add_child(bs)
	for q in [[Vector3(4.6, 3.6, .40), Vector3(0, 1.7, -.05)], [Vector3(3.8, .45, .5), Vector3(0, .2, .32)]]: var c := CollisionShape3D.new(); var x := BoxShape3D.new(); x.size = q[0]; c.shape = x; c.position = q[1]; bs.add_child(c)
	var rl := OmniLight3D.new(); bw.add_child(rl); rl.position = Vector3(-.55, 2.28, .35); rl.light_color = Color(1, .10, .05); rl.light_energy = .7; rl.omni_range = 4.0; L.flickers.append(rl); rl.set_meta("e", .7)
	var f := FogVolume.new(); f.size = Vector3(11, 3.4, 7); var fm := FogMaterial.new(); fm.density = .22; fm.albedo = Color(.55, .62, .35); f.material = fm; add_child(f); f.global_position = m("gas") + Vector3.UP; gasfog = f; Snd.loop3d("gas", f, -9, 15)
	for t in ["wl_station", "wl_j1", "wl_door"]: L.set_lamp(tag(t), t == "wl_station")
	_door_setup(); _rope_setup()

func _ammo() -> String: return G.WEAPONS[G.loadout.primary].get("ammo", "mags_p")

func _rock(p: Vector3, s: float) -> Node3D:
	var r: Node3D = LevelLoader.fetch("rubble").instantiate(); add_child(r); r.global_position = p; r.scale = Vector3.ONE * s; r.rotation = Vector3(randf_range(-.3, .3), randf() * TAU, randf_range(-.3, .3)); var b := StaticBody3D.new(); var c := CollisionShape3D.new(); var sp := SphereShape3D.new(); sp.radius = 1.15; c.shape = sp; c.position.y = .3; b.add_child(c); r.add_child(b); return r

func _ride_set() -> void:
	hoist.n.position.y = 58.0; hoist.goal = 58.0; hoist.gate(false, true); hoist.lever.enabled = false; var i := maxi(0, Net.roster.keys().find(Net.me())); player.global_position = Vector3([0.0, .8, -.8, 0.0][i % 4], 58.08, [-.2, -.2, -.2, .7][i % 4]); player.rotation.y = PI
	for k in 6: var s := Node3D.new(); add_child(s); s.position.y = 8.6 + k * 10; segs.append(s); var l := OmniLight3D.new(); l.position = Vector3(1.8, 4, 1.7); l.light_color = Color(1, .55, .25); l.light_energy = 2.2 if k % 2 == 0 else .6; l.omni_range = 8; s.add_child(l)

func _ride() -> void:
	objective("Dead Air", "Ride the hoist down to Level 640."); await wait(1.0); ev("_hoist", [0.0, 3.1]); say("Vance", "Hoist two moving. Radio check. You'll lose me below five hundred, so listen now."); say("Vance", "Kilo's camp is east of the station, behind Bulkhead 04. The door needs power, or a charge. Generator's west.");
	await wait(12); if not over: Snd.at("cr_scream1", Vector3(0, -6, 0), -4, .7, 90, 10); ev("_spook")
	await hoist.arrived; ev("_gate", [true]); await wait(.8); say("Mercer", "That's Level 640. Topside, she's down. I'm bringing the cage back up so nothing rides it. Call it when you've got the box."); objective("Restore power", "Find Generator Hall 2, west of the junction."); mark(m("j1") + Vector3.UP * 1.4, "JUNCTION")
	await until(func(): return Net.squad().size() > 0 and Net.squad().all(func(q): return q.global_position.distance_to(m("hoist")) > 3.2 and q.global_position.y < 3)); await wait(2.0); ev("_ridef", [false]); ev("_gate", [false]); await wait(1.4); ev("_hoist", [34.0, 4.0]); await until(func(): return hoist.n.position.y > 20 and anyone(func(q): return q.global_position.z > 9)); ev("_segs_gone")
	_wander(m("cr_west"), 4.0); await until(func(): return anyone(func(q): return q.global_position.z > 20.5)); var c := Creature.spawn(m("cr_glimpse0") + Vector3.UP * .1, Creature.SCRIPT, -PI / 2); c.script_to = m("cr_glimpse1"); Snd.at("cr_click1", m("j1"), 2); c.script_done = _slip_away.bind(c)
	c.hearing = 0; await until(func(): return near(m("j1"), 3.5)); mark(m("gen") + Vector3(1.4, 1.2, .8), "GENERATOR"); say("You", "West. Water in the tunnel. Of course there is."); if Net.size > 2: _wander(m("cr_gen"), 5.0)
	_gen_wait()

func _wander(p: Vector3, r := 6.0) -> Creature: var c := Creature.spawn(p + Vector3.UP * .1, Creature.WANDER, randf() * TAU); c.roam = r; _through(c, p, 0); return c

## Once a mission is under way nothing appears out of the air: it crawls out of the burrow that belongs to that spot,
## or out of the next one along if somebody is standing in front of it.
var burrows := []         ## [mark, far end, bend, mouth]
var last_hole := []
func _through(c: Creature, p: Vector3, i: int) -> void:
	if lvl_t < 4.0: return
	if burrows.is_empty(): for k in L.marks: if String(k).begins_with("ho_"): var n := String(k).substr(3); burrows.append([m(n), m("hv_" + n), m("hb_" + n), m(k)])
	if i == 0 or last_hole.is_empty():
		var own := burrows.filter(func(b): return b[0].distance_to(p) < .7); var l := burrows.filter(func(b): return absf(b[3].y - p.y) < 3.5 and b[3].distance_to(p) < 24.0); l.sort_custom(func(a, b): return a[3].distance_squared_to(p) < b[3].distance_squared_to(p)); l = (own + l).filter(func(b): return not anyone(func(q): return q.global_position.distance_to(b[3]) < 5.0)); last_hole = l[0] if l.size() else []
		if last_hole.size(): var o: Vector3 = last_hole[3]; _hole_noise(c, o)
	if last_hole.size(): c.burrow([last_hole[1], last_hole[2], last_hole[3]], p, i * .8)
func _hole_noise(c: Creature, o: Vector3) -> void:
	await get_tree().physics_frame; await get_tree().physics_frame
	if is_instance_valid(c) and c.hole.size() and anyone(func(q): return q.global_position.distance_to(o) < 40.0): Snd.at("rocks", o, -9, 1.4, 40, 4); ev("_dust", [o])

## Runts: `n` of them around a point. More people, bigger litters.
func _pack(at: String, n: int, state := Creature.WANDER) -> Array:
	var a := []
	for i in n + (Net.size - 1) / 2 + int(round(n * float(G.dif().more) * .8)):
		var p := m(at) + Vector3(cos(i * 2.4), 0, sin(i * 2.4)) * (.5 + .28 * i); var h := player._hit(m(at) + Vector3.UP * .8, p + Vector3.UP * .8); if h: p = m(at)
		var c := Creature.spawn(p + Vector3.UP * .1, state, randf() * TAU, Creature.RUNT); c.roam = 4.0; a.append(c); _through(c, m(at), i)
	return a

## Those far behind lose interest and wander off, so the way back is not a wall of them.
func _cull(keep: int, above := -99.0) -> void:
	var far := get_tree().get_nodes_in_group("creature").filter(func(c): return c != mother and c.alive and not c.held and c.global_position.y > above and not anyone(func(q): return Vector2(q.global_position.x - c.global_position.x, q.global_position.z - c.global_position.z).length() < (40.0 if absf(q.global_position.y - c.global_position.y) < 8.0 else 8.0))); far.shuffle()
	for c in far.slice(keep): c.queue_free()

func _hunt(cs: Array, to: Vector3) -> void: for c in cs: c.st = Creature.HUNT; c.target = to; c.heard_t = 0.0

func _pop_west(c: int) -> void: ## crew quarters, pump station and the flooded tunnel
	_pack("q3", 2, Creature.DORMANT); _wander(m("q1"), 4.0); _pack("q2", 2)
	if c == 0: _pack("p2", 2, Creature.DORMANT)

func _pop_sort(_c: int) -> void: ## the sorting hall
	_pack("s1", 2); _wander(m("s5"), 5.0)

func _pop_nest() -> void: ## everything below, in place before anybody can see it
	if below: return
	below = true; var a := _wander(m("cr_d1"), 3); a.st = Creature.DORMANT; _pack("n8", 2); _wander(m("n7"), 5.0)
	_pack("n6", 2, Creature.DORMANT); _pack("n3", 3)
	mother = Creature.spawn(m("n1") + Vector3.UP * .1, Creature.DORMANT, 1.2, Creature.MATRIARCH); mother.roam = 4.0
	if Net.size > 2: _wander(m("n2"), 5.0)

## The drill chamber: black cracks in the walls, and things asleep at the back of them. You hear them first.
func _in_crack(i: int, runts: int) -> void:
	var p := m("cv%d" % i) + Vector3.UP * .1; var y := (m("co%d" % i) - p); var cs := []
	for k in maxi(1, runts): var c := Creature.spawn(p + y.normalized() * .75 * k, Creature.SCRIPT, atan2(-y.x, -y.z), Creature.RUNT if runts else Creature.ADULT); c.script_to = c.global_position; c.held = true; cs.append(c)
	cracks.append([i, cs])
func _crawl_out() -> void: ## host, once somebody is standing in there
	var T := [7.0, 9.0, 12.0]
	for q in cracks:
		await wait(T.pop_front()); if over: return
		var at := m("co%d" % q[0]) + Vector3.UP * .5; q[1] = q[1].filter(func(c): return is_instance_valid(c) and c.alive and c.held and c.st == Creature.SCRIPT); if q[1].is_empty(): continue
		Snd.at("rocks", at, -11, 1.5, 40, 4); Snd.at("cr_click%d" % (randi() % 3), m("cv%d" % q[0]), 1, .85, 45, 6); ev("_dust", [at]); await wait(2.4)
		for c in q[1]:
			if not is_instance_valid(c) or not c.alive: continue
			c.held = false; c.script_v = 1.25; c.script_to = m("co%d" % q[0]) - (m("cv%d" % q[0]) - m("co%d" % q[0])).normalized() * .9; c.script_done = func(): c.home = c.global_position; c.roam = 5.0
			await wait(1.3)
func _dust(p: Vector3) -> void: FX.burst(p + Vector3.UP * .5, Vector3.DOWN, 14, FX.mat("smoke", Color(.12, .11, .10, .55)), .7, .8, 2.0, .2, 90, true)

func _gen_wait() -> void:
	await until(func(): return fuse or power or blast.open or near(m("gen"), 4.5))
	if not fuse and not blast.open:
		say("You", "Somebody pulled the main fuse. Took it with them, too."); objective("Find a fuse", "The pump station uses the same kind.\nGo south from the flooded tunnel, or through the crew quarters."); mark(m("pump") + Vector3.UP * 1.4, "PUMP STATION")
		await until(func(): return fuse or blast.open)
	if blast.open: _no_power()
	else: save_cp(1); _have_fuse()

func _have_fuse() -> void:
	objective("Restore power", "Take the fuse to Generator Hall 2.\nThe generator is loud. Know your way out first."); mark(m("gen") + Vector3(1.4, 1.2, .8), "GENERATOR")
	await until(func(): return power or blast.open)
	if power: await wait(.1); save_cp(2); _to_door()
	else: _no_power()

func _no_power() -> void: say("You", "Who needs power."); save_cp(3); await wait(1.0); _pop_sort(3); _camp() # came in with a charge instead

func _got_fuse(quick: bool) -> void:
	fuse = true; if fuse_i: fuse_i.enabled = false
	if not quick: Snd.play("pickup", -2, .8); hud.toast("FUSE TAKEN")

func _power() -> void: ## host only: the generator is loud, and something always comes
	if power: return
	var g := tag("gen"); ev("_power_on", [false]); await wait(.7); G.make_noise(g.global_position, 60.0, g); await wait(1.2)
	_hunt(_pack("cr_west", 3), m("gen")); await wait(2.5)
	for i in (1 if Net.size < 3 else 2) + 1: _hunt([_wander(m("cr_gen"))], m("gen")); await wait(3.5)

func _power_on(quick: bool) -> void:
	power = true; if gen_i: gen_i.enabled = false
	var g := tag("gen"); Snd.loop3d("genset", g, 0, 48, 6)
	if not quick: Snd.here("lever", g.global_position); await wait(.7); player.shake = .5
	L.set_group("power", true); for t in ["wl_j1", "wl_door"]: L.set_lamp(tag(t), true)
	AutoDoor.power(self)
	if not quick: await wait(1.2); Snd.play("sting", -4)

func _to_door() -> void:
	objective("Bulkhead 04", "Go east from the junction and get through the door."); mark(m("door_out") + Vector3.UP * 1.3, "BULKHEAD 04"); if cp == 2 and get_tree().get_nodes_in_group("creature").is_empty(): _wander(m("cr_gen"))
	await until(func(): return blast.open); save_cp(3); await wait(1.0); _pop_sort(3); _camp()

func door_gate() -> String: return "" if power else "Locked. No power."

func _door_setup() -> void:
	var p := blast.global_position; Interact.make(self, p + Vector3(-.45, .28, -.5), Vector3(.7, .55, .7), "Feed snake camera", func(): snake(p + Vector3(1.4, .30, 0), p + Vector3(8, .9, .5)), .8).gate = func(): return "" if not blast.open else "Already open"
	door_ways(blast, p + Vector3(-.55, 1.2, 0), p + Vector3(-.42, .85, .66), Vector3.LEFT)

func _camp() -> void:
	objective("Survey Kilo", "Search the camp."); mark(m("log2") + Vector3.UP * .4, "KILO'S LOG"); await until(func(): return anyone(func(q): return q.global_position.x > 22.5)); say("You", "Kilo's camp. One of them never left it."); ev("_lights", ["wl_camp2", true]); await until(func(): return near(m("log2"), 2.4) or near(m("rap_top"), 2.6)); await wait(1.5)
	say("You", "The rope's been wound up. They didn't want anything using it."); objective("Kilo's rope", "It is wound up on the winch.\nThe winch box is in the sorting hall, south of the camp."); mark(m("sort") + Vector3.UP * 1.4, "SORTING HALL")
	await until(func(): return roped or near(m("sort"), 5.0)); if not roped: mark(tag("winchbox").global_position + Vector3(-.3, .5, 0), "WINCH")
	await until(func(): return roped); save_cp(4); _descend()

## Host: the winch can be heard from one end of the level to the other.
func _winch() -> void:
	if roped: return
	ev("_rope_down", [false]); G.make_noise(m("winch"), 55.0, self); await wait(2.2); _hunt(_pack("s2", 3), m("winch")); await wait(4.0)
	for i in 1 + Net.size / 2: _hunt([_wander(m("s4"))], m("winch")); await wait(2.5)

func _rope_down(quick: bool) -> void:
	roped = true; if winch_i: winch_i.enabled = false
	rope_line(m("rap"), 2.3, m("rap_bot").y)
	if not quick: Snd.here("lever", m("winch"), 2); player.shake = .4; var w := Snd.loop3d("hoist", tag("winchbox"), 2, 60, 9); w.pitch_scale = 1.5; Snd.here("cr_scream0", m("s4"), -6, 1.0, 80, 9); await wait(4.5); if is_instance_valid(w): w.queue_free()

func _descend() -> void:
	objective("The drill chamber", "The rope is down. The shaft is at the back of Kilo's camp.\nIt's sixteen metres."); mark(m("rap_top") + Vector3.UP * 1.2, "ROPE"); await until(func(): return anyone(func(q): return q.rope.size() > 0)); unmark(); _cull(4); _pop_nest(); _fill_cracks()
	await until(func(): return anyone(func(q): return q.global_position.y < -15.4 and q.rope.is_empty())); save_cp(5); _drill()

func _fill_cracks() -> void: _in_crack(1, 0); _in_crack(2, 2); if Net.size > 1: _in_crack(3, 0)

func _slip_away(c: Creature) -> void: ## across the tunnel and into the wall
	c.st = Creature.SCRIPT; c.script_v = 3.0; c.script_to = m("ho_cr_h2"); await until(func(): return not is_instance_valid(c) or c._close(m("ho_cr_h2"), 1.0)); if not is_instance_valid(c) or not c.alive: return
	c.st = Creature.SCRIPT; c.script_done = Callable(); c.burrow([c.global_position, m("hb_cr_h2"), m("hv_cr_h2")], m("hv_cr_h2")); await until(func(): return not is_instance_valid(c) or c.hole.is_empty()); if is_instance_valid(c) and c.alive: c.queue_free()

func _rope_setup() -> void:
	var p := m("rap"); var t := m("rap_top"); var top := func(): player.global_position = t + Vector3(-.9, .1, 0); used["top"] = 1
	Interact.make(self, t + Vector3(-.1, .9, 0), Vector3(1.0, 1.6, 2.6), "Clip onto Kilo's rope", func(): player.attach_rope(p, .1, m("rap_bot").y + .05, Callable(), top), .8).gate = func(): return "" if roped else "The rope is wound up. Find the winch"
	Interact.make(self, m("rap_bot") + Vector3(0, 1.2, 0), Vector3(.5, 1.7, .5), "Clip on and climb", func(): player.attach_rope(p, .1, m("rap_bot").y + .05, Callable(), top), .6)

func _drill() -> void:
	_cull(4, -8.0); if not below: _pop_nest(); _fill_cracks()
	_crawl_out(); objective("The recorder", "Kilo set it up at the east end of the drill chamber.\nThey are down here. Go quietly."); mark(m("cradle") + Vector3.UP * .6, "RECORDER")
	await until(func(): return near(m("cradle"), 3.2) or rec_by >= 0 or near(m("nestin"), 6.0))
	if rec_by < 0: say("You", "The cradle's empty. Something dragged it. Something that thought it was alive."); objective("The nest", "Follow the drag marks down and find the recorder.\n[color=#ff6a4d]Something very large is asleep in there. Do not wake it.[/color]"); mark(m("rec") + Vector3.UP * .6, "SIGNAL")
	await until(func(): return rec_by >= 0); say("You", "Got it. It's still warm."); objective("Get out", "Carry the recorder back up the rope.\nWhoever carries it only has the pistol. %s puts it down." % G.key("use")); mark(m("rap_bot") + Vector3.UP * 1.2, "ROPE")
	await wait(2.5); Snd.at("rumble", m("rec"), 4, 1.0, 80, 12); ev("_shake", [1.4]); G.make_noise(m("rec"), 19.0, self); await wait(3.0); if is_instance_valid(mother) and mother.alive: Snd.at("cr_scream1", mother.global_position, 0, .82, 90, 12)
	await until(func(): return tag("recorder").global_position.y > -3.0); await until(func(): return anyone(func(q): return q.global_position.y > -1.0 and q.rope.is_empty())); save_cp(6); _cull(3); _bypass()

# ---- the recorder: one of it, carried by one operator, put down with F anywhere and picked up again wherever it lies
var rec_i: Interact
func _rec_setup() -> void:
	var r := tag("recorder"); rec_i = Interact.make(self, r.global_position + Vector3.UP * .2, Vector3(.85, .8, .85), "Pick up the recorder", func(): if rec_by <= 0: ev("_rec", [Net.actor, Transform3D.IDENTITY]), 1.4).share("rec"); player.put_down = _put_down.bind(r)

func _rec(who: int, t: Transform3D) -> void:
	var r := tag("recorder"); var first := rec_by < 0; rec_by = who; rec_got = true; rec_i.hold = 0.0
	if first: for x in r.find_children("*", "MeshInstance3D", true, false): x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; x.visibility_range_end = 60.0
	if who == Net.me(): player.carrying = r; player.select(player.slots.find(player.side)); Snd.play("pickup", 0, .7)
	else:
		if player.carrying == r: player.carrying = null; player.select(0)
		r.scale = Vector3.ONE
		if who == 0: r.global_transform = t; Snd.here("lever", t.origin, -6, .8)
	rec_i.enabled = who == 0; rec_i.global_position = (t.origin + Vector3.UP * .2) if who == 0 else Vector3(0, -60, 0)

func _put_down(_r: Node3D) -> void:
	if not player.carrying: return
	var f := player.global_position - player.global_basis.z * .8; var chest := player.global_position + Vector3.UP * .8
	if player._hit(chest, f + Vector3.UP * .8): f = player.global_position # facing a wall: set it at our feet instead
	var fl := player._floor_at(f, .8, 3.0)
	if fl: f = fl.position
	Net.ask("_ask_put", [Transform3D(Basis(Vector3.UP, player.rotation.y), f)])

func _ask_put(t: Transform3D) -> void: if rec_by == Net.actor or not Net.on: ev("_rec", [0, t])

func take_recorder() -> void: ev("_rec", [1, Transform3D.IDENTITY])

func _process(_dt: float) -> void: # a squadmate is carrying it
	if rec_by > 0 and rec_by != Net.me() and Net.mates.has(rec_by): var o: Node3D = Net.mates[rec_by]; var r := tag("recorder"); r.global_transform = Transform3D(Basis(Vector3.UP, o.rotation.y), o.global_position + Vector3.UP * (o.height - .78) - o.global_basis.z * .42)

func _bypass() -> void:
	if not rec_got: take_recorder()
	objective("Get out", "Return to the hoist."); mark(m("door_out") + Vector3.UP, "BULKHEAD 04"); await until(func(): return anyone(func(q): return q.global_position.x < 30.5)); quake(); await wait(3.6); say("You", "The east tunnel's gone. There's air coming from the north side."); objective("Find another way", "A fissure has opened on the north side of the camp.\n[color=#ff6a4d]Dead air and methane. Mask on. Do not fire.[/color]"); mark(m("byp") + Vector3.UP * .8, "FISSURE")
	_wander(m("cr_e2"), 3.0); _pack("cr_e1", 2); await until(func(): return near(m("crawl"), 7.5)); if not player.mask_on: say("You", "I can't smell anything. That's the problem.")
	mark(m("gas") + Vector3.UP, "THROUGH")
	await until(func(): return anyone(func(q): return q.global_position.x < 13.5 and q.global_position.y > -5)); mark(m("exit") + Vector3.UP, "TUNNEL"); await until(func(): return near(m("exit"), 3.0)); save_cp(7); _hold_out()

func quake() -> void: ev("_quake"); G.make_noise(m("camp"), 20.0, self); await wait(1.1); ev("collapse")
func _quake() -> void:
	Snd.play("rumble", 3); Snd.here("rocks", m("byp"), 4, .9, 60, 8); player.shake = 2.4; await wait(1.1); Snd.here("rocks", m("collapse"), 6, .8, 80, 12); FX.burst(m("byp") + Vector3.UP, Vector3.UP, 40, FX.mat("smoke", Color(.12, .11, .10, .55)), 1.2, 3.0, 3.5, .2, 180, true); player.shake = 2.0

func collapse() -> void:
	for b in byp: if is_instance_valid(b): b.queue_free()
	if byp.size(): var br: Node3D = LevelLoader.fetch("barricade_broken").instantiate(); add_child(br); br.global_position = BYP; br.rotation.y = deg_to_rad(18.4)
	byp.clear()
	for o in [Vector3(0, 0, 0), Vector3(.4, .9, -.6), Vector3(-.3, .8, .8), Vector3(.1, 1.7, 0), Vector3(1.4, .2, .5), Vector3(-1.3, .1, -.5)]: _rock(m("collapse") + o, 1.5)

func on_shot(p: Vector3) -> void:
	if not gas_live or p.distance_to(m("gas")) >= 5.2: return
	if Net.client(): Net.ask("on_shot", [p])
	else: _ignite()
func on_fire(p: Vector3) -> void: if gas_live and not Net.client() and p.distance_to(m("gas")) < 5.0: _ignite()
func _ignite() -> void: ## host
	var g := m("gas"); ev("_boom"); G.make_noise(g, 90, self)
	for c in get_tree().get_nodes_in_group("creature"): if c.global_position.distance_to(g) < 9: c.die()
func _boom() -> void:
	gas_live = false; var g := m("gas"); for i in 4: FX.explosion(g + Vector3(randf_range(-3, 3), randf_range(.2, 1.8), randf_range(-1.5, 1.5)), 1.4)
	if is_instance_valid(gasfog): gasfog.queue_free()
	var dd := player.global_position.distance_to(g); player.shake = 2.5; if dd < 10: player.hurt(260.0 * (1.0 - dd / 10.5), g, true)

func _hold_out() -> void:
	if not rec_got: take_recorder(); collapse()
	objective("Call the hoist", "The call box is by the shaft."); mark(tag("callbox").global_position + Vector3(-.3, .5, 0), "CALL BOX")

## Waves while the cage comes down. More operators: a longer wait, more of them, closer together.
func _call() -> void:
	unmark(); Snd.at("lever", tag("callbox").global_position); say("Mercer", "I hear you! Cage is coming. Forty-five seconds. That bell is going to bring all of them." if Net.size < 2 else "I hear you! Cage is coming, but slow with that many of you. That bell is going to bring all of them."); objective("Hold", "Survive until the hoist arrives.\nWhoever has the recorder can put it down with %s." % G.key("use")); G.make_noise(m("station"), 80.0, self)
	var n := Net.size; var T := 45.0 + 7.0 * (n - 1); ev("_bell", [T]); var t := 0.0; var from := ["cr_h1", "cr_h2", "cr_h1", "cr_e2", "cr_h1", "cr_h2"]; var wave := []; var total := 8 + 3 * (n - 1) + int(6 * G.dif().more); var cap := 3.0 + n + 2.0 * float(G.dif().more); var queen := false
	for i in total: wave.append([2.0 + (T - 9.0) * i / float(total - 1 if total > 1 else 1), from[i % 6]])
	while t < T:
		await get_tree().physics_frame; var dt := get_physics_process_delta_time(); t += dt
		if wave.size() and t > wave[0][0]:
			var w: Array = wave.pop_front(); var sq := Net.squad()
			var load_ := 0.0
			for q in get_tree().get_nodes_in_group("creature"): if near(q.global_position, 38): load_ += .4 if q.kind == Creature.RUNT else 1.0
			if sq.size() > 0 and load_ < cap: var cs: Array = _pack(w[1], 3) if (total - wave.size()) % 3 == 0 else [_wander(m(w[1]))]; _hunt(cs, sq.pick_random().global_position); Snd.at("cr_scream" + str(randi() % 2), cs[0].global_position, 0, randf_range(.85, 1.1), 90, 10)
		if t > T - 6.0 and not queen: # she has followed you up
			queen = true; if not is_instance_valid(mother) or not mother.alive or mother.global_position.y < -5: var q := Creature.spawn(m("cr_h1") + Vector3.UP * .1, Creature.HUNT, 0, Creature.MATRIARCH); q.target = m("station"); Snd.at("cr_scream1", q.global_position, 3, .8, 90, 14); say("You", "That's not one of the small ones.")
		if int(t) % 6 == 0 and int(t - dt) % 6 != 0: G.make_noise(m("station"), 60.0, self)
	ev("_landed"); say("Mercer", "Cage is down! Get in, get in!"); objective("Extract", "Get in the cage with the recorder and pull the lever." if n < 2 else "Everyone into the cage, with the recorder. Then pull the lever."); mark(m("hoist") + Vector3.UP * 1.3, "HOIST")

var al: AudioStreamPlayer3D
func _bell(T: float) -> void: Snd.bed("music", "mus_hunt", -4, "Music", .5); al = Snd.loop3d("alarm", tag("callbox"), -4, 60, 7); hoist.travel(0.0, 34.0 / T); cd_len = T; cd_t = T
func _landed() -> void:
	cd_t = 0.0; hud.bar = {}; hoist.speed = 0.0; hoist.n.position.y = 0; hoist.goal = 0; Snd.here("shield_hit", hoist.n.global_position, 2, .7); if is_instance_valid(al): al.queue_free()
	hoist.gate(true); hoist.lever.prompt = "Close the gates"; hoist.lever.hold = 0.0; hoist.lever.gate = _lever_gate; hoist.lever.action = _decide; hoist.lever.share("lever"); hoist.lever.enabled = true
	_resupply()

## The cage never comes down empty: three magazines for whatever you carry, two for the pistol and a cell. One issue each.
func _resupply() -> void:
	var bx: Node3D = hoist.n.get_node_or_null("Resupply"); if bx == null: return
	var i := Interact.make(hoist.n, bx.global_position + Vector3.UP * .22, Vector3(.6, .5, .8), "Take your resupply", Callable(), .5, true); i.busy = "Restocking"
	i.action = func():
		var a := _ammo(); var n := 5 if a == "shells" else 3
		player.inv[a] = int(player.inv.get(a, 0)) + n; player.inv.mags_p = int(player.inv.get("mags_p", 0)) + 2; player.inv.battery = int(player.inv.get("battery", 0)) + 1
		var lid: Node3D = bx.find_children("Lid", "MeshInstance3D", true, false)[0]; create_tween().tween_property(lid, "rotation:x", deg_to_rad(-98), .5).set_trans(Tween.TRANS_SINE)
		Snd.play("pickup"); hud.toast("+%d %s   +2 PISTOL MAGS   +1 BATTERY" % [n, G.GEAR[a][0].to_upper()]); hud.dirty = true; player.used.emit("resupply")

func _lever_gate() -> String:
	if not hoist.inside(tag("recorder").global_position) and not (rec_by > 0 and rec_by == Net.me()): return "The recorder is still out there"
	var sq := Net.squad(); var inn := sq.filter(func(q): return hoist.inside(q.global_position)).size()
	if inn < sq.size() and sq.size() == 1: return "Get inside the cage first"
	return "" if inn >= sq.size() else "Waiting for the squad: %d of %d in the cage" % [inn, sq.size()]

func _decide() -> void: ## host
	if _lever_gate() != "": return
	hoist.lever.enabled = false; unmark(); ev("_leave"); await wait(1.8); var left: int = int(player.inv.get(G.WEAPONS[player.slots[0]].ammo, 0))
	G.main.show_choice("PRESS ON, OR EXTRACT?", "The gates are shut. Something is testing them.\n\nYou have the recorder, %d%% vitals, %d spare for your primary and %d trauma kits. There is a second signal a hundred and forty metres below you: tapping, on the pipes. It started when Kilo's stopped. You would go on with what you are carrying now." % [int(player.hp), left, player.inv.medkit], "EXTRACT WITH THE DATA", func(): ev("_go_up"), "WELD IT SHUT. GO DEEPER.", func(): ev("_go_down_deep"))

func _leave() -> void:
	hoist.gate(false); player.god = true; Snd.bed("music", "", 0, "Music"); over = true; if player.hp <= 0: player.global_position = Vector3(0, .1, .3); player.revive(20.0)
	if Net.client(): hud.objective("The gates are shut", "%s is deciding: extract, or go deeper." % Net.roster.get(1, {}).get("name", "The host"))

func _go_up() -> void:
	hoist.ride = true; player.riding = true; hoist.travel(40, 3.0); hud.say("Mercer", "Got you. Coming up."); await wait(5.0); hud.fade_out(2.0); await wait(2.3); G.progress.mission1 = true; G.progress.sel = G.next(); G.progress.runs += 1; G.progress.deepest = maxi(int(G.progress.deepest), 640); G.save(); G.main.show_debrief("MISSION COMPLETE", "The recorder made it to the surface. Nineteen days of data. Vance hasn't stopped listening to it.", player.stats)

func _go_down_deep() -> void:
	hoist.ride = true; player.riding = true; player.collision_mask = 0; hoist.travel(-30, 3.0); hud.say("Mercer", "That's the wrong way. Hey. That's the wrong way!"); await wait(5.5); hud.fade_out(2.0); await wait(2.4); G.progress.mission1 = true; G.progress.sel = G.next(); G.progress.runs += 1; G.progress.deepest = maxi(int(G.progress.deepest), 640); G.save()
	Deep.carry = {"inv": player.inv.duplicate(), "ammo": player.ammo.duplicate(), "battery": player.battery, "mask": player.mask_air, "stats": player.stats.duplicate(), "level": "mission2", "pack": player.pack.duplicate(true)}
	if not Net.on: G.main.go("mission2")
	elif Net.host: await wait(1.0); Net.begin("mission2", 0) # everyone is carried straight on

func _physics_process(dt: float) -> void:
	if player == null: return
	if cd_t > 0.0: cd_t = maxf(0, cd_t - dt); hud.bar = {"h": ["HOIST ARRIVING   0:%02d" % int(ceil(cd_t)), 1.0 - cd_t / cd_len]}
	calm += dt; lvl_t += dt; var p := player.global_position; var g := m("gas"); player.in_gas = gas_live and p.distance_to(g) < 5.2; player.in_low_o2 = p.y > -5 and (p.distance_to(g) < 5.6 or Vector2(p.x - m("crawl").x, p.z - m("crawl").z).length() < 5.0) and p.x < 23
	if int(lvl_t / 7.0) != int((lvl_t - dt) / 7.0) and randf() < .7: Snd.here("drip" + str(randi() % 3), p + Vector3(randf_range(-6, 6), 2, randf_range(-6, 6)), -8)
	if player.in_gas and int(lvl_t / 1.1) != int((lvl_t - dt) / 1.1): Snd.play("beep", -8, 1.3)
	if p.y < -24 and not over and not player.riding: player.global_position = m("rap_bot") + Vector3.UP
