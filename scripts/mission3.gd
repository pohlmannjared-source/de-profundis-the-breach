class_name Mission3
extends Deep
## Mission 3: Load-Bearing. Checkpoints: 0 ride, 1-3 supports braced, 4 drill face, 5 the choice is made, 6 out through the raise.
## The ground moves about once a minute. While it does nothing down here can hear you.
const N := ["jack1", "jack2", "jack3"]
var who := {"jack1": 0, "jack2": 0, "jack3": 0}   ## 0 on the ground, a peer id while carried, -1 when it is under a support
var under_s := ["", "", ""]                        ## which jack stands under each support
var strokes := [0, 0, 0]
var pick := {}
var base_i := []
var shaking := 0.0
var shake_len := 13.0
var roof := 0.0
var roof_sent := 0.0
var popped := {}
var caps := false
var breach := ""
var vent: Bulkhead
var box_i: Interact
var leave_i: Interact

func events() -> Array: return super() + ["_load", "_set_jack", "_stroke", "_tremor", "_rocks", "_roof", "_vent_open", "_got_caps", "_choice", "_blast_all", "_too_late"]
func requests() -> Array: return super() + ["_ask_put"]
func braced() -> int: return strokes.filter(func(x): return x >= 3).size()

func start(c: int) -> void:
	LV = "mission3"; Creature.deaf = false; var mine: bool = kept.get("level", "") == LV; var at: String = ["start", "a1", "c1", "d1", "cav", "vent", "ventout"][c]
	if c in [1, 2, 3] and mine and kept.has("at"): at = kept.at
	_begin(LV, c, at, [Vector3(0, 0, 30), m0("b1"), m0("b2"), m0("b3"), m0("box"), m0("g1"), m0("h3")][c]); blast = Bulkhead.wrap(tag("dmain")); vent = Bulkhead.wrap(tag("dvent")); warm.append(tag("heat1").global_position); player.put_down = _put_down.bind(null)
	_papers(); _jacks()
	var done: Array = kept.strokes if mine and c > 0 and kept.has("strokes") else [3 if c >= 1 else 0, 3 if c >= 2 else 0, 3 if c >= 3 else 0]
	var free := N.duplicate()
	for i in 3:
		if done[i] >= 3: _set_jack(i, free.pop_front(), true); for z in 3: _stroke(i, true)
	if mine and c > 0 and kept.has("lay"): for j in free: if kept.lay.has(j): tag(j).global_transform = kept.lay[j]; _place_pick(j)
	caps = c > 0 and mine and kept.get("caps", false)
	if c >= 4: blast.swing()
	if c >= 6: vent.swing()
	if c >= 5: breach = kept.get("breach", "open") if mine else "open"
	_doors(); _breach_things(); Net.level_ready()
	if Net.client(): return
	await Net.everyone_ready()
	if not is_instance_valid(self) or not is_inside_tree(): return
	G.noise.connect(_strain)
	if c < 6: _tremors()
	[_arrive, _props, _props, _props, _face, _run, _last_leg][c].call()

func _exit_tree() -> void: super(); Creature.deaf = false

func _cp(n: int) -> void:
	super(n); kept.strokes = strokes.duplicate(); kept.caps = caps; kept.breach = breach; var lay := {}
	for j in N: if who[j] >= 0: var o := Net.who(who[j]) if who[j] > 0 else null; lay[j] = tag(j).global_transform if o == null else Transform3D(Basis.IDENTITY, o.global_position)
	kept.lay = lay
	if n in [1, 2, 3]: var b := 9e9; for i in 3: var d := m(["b1", "b2", "b3"][i]).distance_to(player.global_position); if d < b: b = d; kept.at = ["a1", "c1", "d1"][i]

func _papers() -> void:
	_supplies(["am1", "am2", "am3", "am4", "am5", "am6", "am7", "am8", "am9"], ["med1", "med2", "med3", "med4", "med5"], ["bat1", "bat2", "bat3"]); pistol_ammo(["am1", "am3", "med2", "am6", "am8"]); noisemakers(["med1", "am4", "med3", "am7", "am9"]); salvage()
	doc(m("log1"), "Ground control stores, sign-out sheet", "3 x hydraulic jack, 22 kg. [b]Return clean.[/b]\n\nThree frames are carrying this level: Hall 1, Hall 2 west, Hall 3 east. Interlock on the drill incline stays shut until all three read load.\n\nPump on the shake. You can hear yourself think, and nothing else can hear you.")
	doc(m("log2"), "Crew mess, pinned to the wall", "TREMOR LOG\nevery 60 s, give or take\n14 s long\n\nIt never used to have a period. Rock doesn't have a [i]period[/i].")
	doc(m("log3"), "Crew mess, letter home", "They lie down when it shakes. I have watched them. They put their heads against the floor.\n\nI used to think they were frightened.\n\nI think they are [i]listening to it[/i].")
	doc(m("log4"), "Magazine, stock card", "Detonators: 40 issued, 40 returned. One box left out on the crates by the door because my hands were shaking.\n\nBlasting box is wired and waiting at the breach. Somebody only has to bring the caps, and mean it.")
	doc(m("log5"), "Drill cavern, shift report", "02:10  Cutterhead free-spinning. No rock in front of it.\n02:14  Backed off. There's a hole.\n02:15  Lamp on forty metres of line. Line goes slack before the lamp stops shining.\n02:31  Something pulled the line. Twice. Like you'd ring a bell.")
	doc(m("log6"), "At the edge, written on the back of a glove", "seal it and you kill everyone below\n\nleave it and\n\n[i]The rest has been rubbed out.[/i]")

# ---- jacks: 22 kilos each, both hands, one at a time
func _jacks() -> void:
	for j in N:
		var it := Interact.make(self, Vector3.ZERO, Vector3(.7, 1.1, .7), "Pick up the jack (22 kg)", func(): if who[j] == 0 and not who.values().has(Net.actor): ev("_load", [j, Net.actor, Transform3D.IDENTITY]), .9).share(j); pick[j] = it; _place_pick(j)
		it.gate = func(): return "Hands full" if player.carrying else ""
	for i in 3:
		var s := tag("s%d" % (i + 1)); var p := s.to_global(Vector3(.25, .9, 0)); var it := Interact.make(self, p, Vector3(1.3, 1.8, 1.3), "Stand the jack under the frame", Callable(), 1.6).share("base%d" % i); it.action = _work.bind(i); it.busy = "Setting the jack"; base_i.append(it); it.silent = false; var last := [0.0]
		it.gate = func(): return "Bring a jack from the stores, by the hoist" if under_s[i] == "" and player.carrying == null else ""
		it.tick = func(x): if under_s[i] != "" and (x - last[0] > .22 or x < last[0]): last[0] = x; Snd.here("wheel", p, -2, .8, 40, 5); G.make_noise(p, 30.0, player)

func _place_pick(j: String) -> void: pick[j].enabled = who[j] == 0; pick[j].global_position = tag(j).global_position + Vector3.UP * .5 if who[j] == 0 else Vector3(0, -80, 0)

func _load(j: String, w: int, t: Transform3D) -> void:
	var n := tag(j); who[j] = w
	if w == Net.me(): player.carrying = n; player.select(player.slots.find(player.side)); Snd.play("pickup", 0, .6)
	else:
		if player.carrying == n: player.carrying = null; player.select(0)
		n.scale = Vector3.ONE
		if w == 0: n.global_transform = t; Snd.here("shield_hit", t.origin, -8, .7)
	for b in n.find_children("*", "StaticBody3D", true, false): b.collision_layer = 1 if w == 0 else 0
	_place_pick(j)

func _put_down(_r: Node3D) -> void: super(null)
func _ask_put(t: Transform3D) -> void: for j in N: if who[j] == Net.actor: ev("_load", [j, 0, t])
func lost_mate(id: int) -> void: for j in N: if who[j] == id: ev("_load", [j, 0, Transform3D(Basis.IDENTITY, Net.mates[id].global_position)])
func _process(_dt: float) -> void: # squadmates carrying
	for j in N: if who[j] > 0 and who[j] != Net.me() and Net.mates.has(who[j]): var o: Node3D = Net.mates[who[j]]; tag(j).global_transform = Transform3D(Basis(Vector3.UP, o.rotation.y), o.global_position + Vector3.UP * (o.height - 1.15) - o.global_basis.z * .42)

func _work(i: int) -> void: ## host: someone finished holding the button at support i
	if under_s[i] == "":
		for j in N: if who[j] == Net.actor: ev("_set_jack", [i, j, false]); return
	elif strokes[i] < 3: ev("_stroke", [i, false])

func _set_jack(i: int, j: String, quick: bool) -> void:
	if player.carrying == tag(j): player.carrying = null; player.select(0)
	who[j] = -1; _place_pick(j); under_s[i] = j; var s := tag("s%d" % (i + 1)); var n := tag(j); n.global_transform = Transform3D(s.global_basis.orthonormalized() * Basis(Vector3.UP, PI), s.to_global(Vector3(.25, .02, 0))); n.scale = Vector3.ONE * 1.35
	for b in n.find_children("*", "StaticBody3D", true, false): b.collision_layer = 1
	var it: Interact = base_i[i]; it.prompt = "Pump the jack (loud)  1 of 3"; it.hold = 2.8; it.busy = "Pumping"; it.silent = true
	if not quick: Snd.here("shield_hit", n.global_position, 0, .6); hud.toast("JACK SET.  NOW PUMP IT")

func _stroke(i: int, quick: bool) -> void:
	strokes[i] = mini(3, strokes[i] + 1); var it: Interact = base_i[i]; var k: int = strokes[i]; var ram: MeshInstance3D = tag(under_s[i]).find_children("Ram", "MeshInstance3D", true, false)[0]; var y := 1.80 * k / 3.0
	if quick: ram.position.y = y
	else: create_tween().tween_property(ram, "position:y", y, .9).set_trans(Tween.TRANS_SINE); Snd.here("creak%d" % (k % 2), it.global_position, 1, .9, 60, 7)
	if k >= 3: it.enabled = false; if not quick: hud.toast("SUPPORT BRACED   %d OF 3" % braced()); player.shake = maxf(player.shake, .6)
	it.prompt = "Pump the jack (loud)  %d of 3" % (k + 1)

# ---- the ground
func _tremors() -> void: ## host
	await wait(26.0 if cp == 0 else 14.0)
	while not over and breach == "":
		var T := 13.0; ev("_tremor", [T]); var t := 0.0
		while t < T - 1.0 and not over: await wait(1.25); t += 1.25; _fall(1 + int(randf() < .4))
		await wait(randf_range(40.0, 56.0))

func _fall(n: int) -> void: ## host: stones near each operator, now and then right over one
	var a := []
	for q in Net.squad():
		if q.global_position.y > 30: continue
		for i in n: var r := 0.0 if randf() < .22 else randf_range(1.8, 6.0); var an := randf() * TAU; a.append(q.global_position + Vector3(cos(an) * r, .3, sin(an) * r))
	if a.size() > 0: ev("_rocks", [a, 1.15])

func _tremor(T: float) -> void:
	shaking = T; shake_len = T; Creature.deaf = true; Snd.bed("tremor", "tremor", 0, "SFX", 1.2); if not used.has("trem"): used["trem"] = 1; say_once()
func say_once() -> void: hud.say("You", "They've gone still. They can't hear me over it.")

func _rocks(pts: Array, warn: float) -> void:
	for p in pts:
		var c := player._hit(p, p + Vector3.UP * 11.0)
		if c.is_empty(): continue
		_stone(c.position, p, warn + randf() * .3)

func _stone(top: Vector3, p: Vector3, warn: float) -> void:
	FX.burst(top + Vector3.DOWN * .2, Vector3.DOWN, 16, FX.mat("dust", Color(.35, .33, .30, .30)), .30, 1.6, 1.5, -2.2, 26.0, true); FX.burst(top + Vector3.DOWN * .2, Vector3.DOWN, 10, FX.mat("chip", Color(.2, .19, .17, 1)), .03, 1.0, 1.4, -8.0, 20.0); Snd.here("impact_rock" if ResourceLoader.exists("res://assets/audio/impact_rock.ogg") else "rocks", top, -14, 1.7, 22, 3)
	await wait(warn); var fl := player._hit(p + Vector3.UP * .4, p + Vector3.DOWN * 4.0); var y: float = fl.position.y if fl else p.y - .3; var r: Node3D = LevelLoader.fetch("rubble").instantiate(); add_child(r); r.global_position = top; r.scale = Vector3.ONE * randf_range(.22, .36); r.rotation = Vector3(randf() * TAU, randf() * TAU, 0); var t := create_tween(); t.tween_property(r, "global_position:y", y + .1, sqrt(maxf(.1, 2.0 * (top.y - y) / 11.0))).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD); await t.finished
	Snd.here("rocks", r.global_position, -5, randf_range(1.1, 1.4), 40, 5); FX.burst(r.global_position, Vector3.UP, 14, FX.mat("dust", Color(.35, .33, .30, .30)), .35, 2.0, 1.3, -.4, 70, true); player.shake = maxf(player.shake, .5)
	var d := player.global_position - r.global_position
	if Vector2(d.x, d.z).length() < 1.05 and absf(d.y) < 2.0: player.hurt(30.0, top, player.blocks(top) == false and true)
	await wait(7.0); if is_instance_valid(r): r.queue_free()

func _strain(p: Vector3, r: float, _s: Node) -> void: ## host: gunfire and charges go into the roof
	if p.y < -6 or over or r < 40.0 or cp >= 4: return
	roof = minf(100.0, roof + (45.0 if r > 92.0 else 11.0 if r > 85.0 else 9.0 if r > 76.0 else 6.5 if r > 55 else 4.0)); if roof < 100.0: return
	roof = 35.0; ev("_shake", [2.2]); Snd.at("rumble", p, 4, 1, 90, 12); toast("THE ROOF IS COMING IN"); for z in 4: _fall(3); await wait(.7)

## A grenade does not wait for the meter: some of the ceiling comes down there and then.
func on_blast(p: Vector3) -> void:
	if over: return
	var a := []; for i in 5: a.append(p + Vector3(randf_range(-3.5, 3.5), .3, randf_range(-3.5, 3.5)))
	ev("_rocks", [a, .5])

func _roof(v: float) -> void: roof = v

func _tick(dt: float) -> void:
	if shaking > 0.0:
		shaking -= dt; player.shake = maxf(player.shake, .30 * minf(1.0, shaking)); hud.bar["q"] = ["THE GROUND IS MOVING:  THEY ARE DEAF", shaking / shake_len, Color(.55, .85, .6)]
		if shaking <= 0.0: shaking = 0.0; Creature.deaf = false; hud.bar.erase("q"); Snd.bed("tremor", "", 0, "SFX", 1.5)
	if not Net.client(): roof = maxf(0.0, roof - dt * 1.5); if Net.on and absf(roof - roof_sent) > 3.0: roof_sent = roof; ev("_roof", [roof])
	if roof > 8.0 and cp < 4: hud.bar["r"] = ["ROOF LOAD", roof / 100.0, Color(1, .4, .2) if roof > 65 else HUD.AMBER]
	else: hud.bar.erase("r")
	if player.global_position.y < -21 and not over and not player.riding: player.hurt(999, player.global_position, true); player.global_position = m("edge") + Vector3.UP * .1

# ---- doors
func door_gate() -> String: return "" if braced() >= 3 else "Interlock: %d of 3 supports braced" % braced()
func _doors() -> void:
	var p := blast.global_position; peeked = true; door_ways(blast, p + Vector3(0, 1.2, -.45), p + Vector3(.62, .8, -.4), Vector3.FORWARD)
	for i in get_tree().get_nodes_in_group("shared"): if i.key == "charge": var g0: Callable = i.gate; i.gate = func(): return door_gate() if door_gate() != "" else g0.call()
	var v := vent.global_position; Interact.make(self, v + Vector3(0, 1.2, .45), Vector3(1.4, 1.4, .8), "Force the vent door", func(): ev("_vent_open"), 1.8, true).share("vent").gate = func(): return "" if breach != "" else "It only opens outwards, into Hall 3. Not yet"
func _vent_open() -> void: vent.swing()

# ---- the breach
func _breach_things() -> void:
	if not caps: var g: Node3D = LevelLoader.fetch("ammobox").instantiate(); add_child(g); g.global_position = m("chg"); _taken(Interact.make(self, m("chg") + Vector3.UP * .1, Vector3(.6, .5, .6), "Take the detonators", func(): ev("_got_caps"), 0, true).share("caps"), g)
	box_i = Interact.make(self, tag("blastbox").global_position + Vector3.UP * .4, Vector3(.9, 1.0, .9), "Blow the breach shut", func(): ev("_choice", ["sealed"]), 3.0, true).share("box"); box_i.gate = func(): return "Wait" if cp < 4 else "" if caps else "No detonators. The magazine is off the east hall"
	leave_i = Interact.make(self, m("edge") + Vector3(.7, .9, .4), Vector3(1.3, 1.6, 1.3), "Drop the transponder in, and leave it open", func(): ev("_choice", ["open"]), 2.4, true).share("leave"); leave_i.gate = func(): return "Wait" if cp < 4 else ""
	if breach != "": box_i.enabled = false; leave_i.enabled = false
	var l := Snd.loop3d("rumble", tag("blastbox"), -10, 40, 8); l.pitch_scale = .7
func _got_caps() -> void: caps = true; hud.toast("DETONATORS"); Snd.play("pickup")

func _choice(b: String) -> void:
	breach = b; box_i.enabled = false; leave_i.enabled = false; Snd.play("sting")
	if b == "sealed": Snd.here("charge_set", tag("blastbox").global_position, 4)

func _arrive() -> void:
	objective("Load-Bearing", "Ride the hoist down to Level 930.")
	await _ride_down([["Mercer", "Nine-thirty. Watch your head. I mean that, the roof's been coming down since March."], ["Vance", "Three frames are holding that level up. Brace them and the interlock on the drill incline will let go."], ["Vance", "The ground shakes about once a minute. Lund says the timing is too good."]], "You're down. If the roof comes in I can't dig you out, so don't let it.")
	objective("Ground control stores", "Three hydraulic jacks, just south of the station."); mark(m("store") + Vector3.UP * 1.3, "STORES"); _wander(m("a1"), 5.0); _pack("a2", 2, Creature.DORMANT); popped["b1"] = 1
	await until(func(): return near(m("store"), 4.0) or who.values().any(func(x): return x > 0)); say("You", "Three jacks. Twenty-two kilos each. One at a time, then."); _props()

func _props() -> void:
	var said := false; var had := braced()
	while braced() < 3 and not over:
		var a := []; var nx := ["HALL 1", "HALL 2 WEST", "HALL 3 EAST"]
		for i in 3: if strokes[i] < 3: a.append([m("b%d" % (i + 1)) + Vector3.UP * 1.6, nx[i]])
		var held: bool = who.values().any(func(x): return x > 0)
		if not held: for j in N: if who[j] == 0: a.append([tag(j).global_position + Vector3.UP * 1.2, "JACK"])
		ev("_mark", [a]); objective("Brace the supports   %d of 3" % braced(), "Carry a jack to each frame, stand it under the header and pump it three times.\nPumping is loud. [color=#8fdc9a]Do it while the ground shakes.[/color] %s puts a jack down." % G.key("use"))
		if held and not said: said = true; card("LOAD-BEARING", "You have the sidearm and nothing else while you carry.\n\n[b]Gunfire loads the roof.[/b] Watch the meter. Dust falling means stone is next.")
		var sig := [braced(), held, who.duplicate()]
		while braced() == sig[0] and who.values().any(func(x): return x > 0) == sig[1] and who == sig[2]:
			await get_tree().physics_frame; _wake_halls(); if over: return
		if braced() > had: had = braced(); await wait(1.2); save_cp(had); _braced_one(had)
	if over: return
	ev("_mark", [[]]); say("You", "That's all three. Something heavy just let go of that door."); objective("The interlock", "The bulkhead at the head of the drill incline is released.\nIt is in the middle passage, between Hall 2 and Hall 3."); mark(m("dout") + Vector3.UP * 1.3, "BULKHEAD"); popped["b3"] = 1; _pack("e1", 2); _wander(m("e2"), 4.0)
	await until(func(): return blast.open); objective("The drill face", "Down the incline."); mark(m("cav") + Vector3.UP * 1.4, "DRILL CAVERN"); await until(func(): return near(m("cav"), 5.0)); save_cp(4); _face()

func _braced_one(n: int) -> void: ## the frame groans as it takes the weight, and that carries
	var i := 0; var b := 9e9
	for z in 3: if strokes[z] >= 3: var d: float = Net.squad().map(func(q): return q.global_position.distance_to(m("b%d" % (z + 1)))).min() if Net.squad().size() > 0 else 99.0; if d < b: b = d; i = z
	say("You", ["One.", "Two. It's stopped creaking. I liked it better when it creaked."][n - 1]) if n < 3 else null
	if shaking <= 0.0: G.make_noise(m("b%d" % (i + 1)), 34.0, self)
	await wait(3.0); _rouse([["a4", "a5"], ["c2", "c5"], ["d2", "d5"]][i], m("b%d" % (i + 1)))

func _wake_halls() -> void: ## each hall fills the first time somebody comes near
	if not popped.has("b2") and near(m("h2"), 9.0): popped["b2"] = 1; _wander(m("c1"), 5.0); _pack("c2", 3, Creature.DORMANT); _wander(m("c3"), 4.0).st = Creature.DORMANT; if Net.size > 2: _wander(m("c2"), 5.0)
	if not popped.has("b3") and near(m("h3"), 9.0): popped["b3"] = 1; _wander(m("d1"), 5.0); _pack("d2", 2); _wander(m("d3"), 4.0).st = Creature.DORMANT; if Net.size > 2: _wander(m("d2"), 5.0)
	if not popped.has("mid") and near(m("mid"), 9.0): popped["mid"] = 1; _pack("e1", 2)
	if not popped.has("b1") and near(m("h1"), 12.0): popped["b1"] = 1; _pack("a2", 2)

func _face() -> void:
	_cull(2); _wander(m("f1"), 5.0).st = Creature.DORMANT; _pack("f2", 3, Creature.DORMANT); _wander(m("f4"), 5.0)
	say("You", "So that's the drill. That is a very big drill."); objective("The breach", "The machine broke into something.\nSee what is on the other side."); mark(m("edge") + Vector3.UP * 1.2, "BREACH"); await until(func(): return near(m("edge"), 3.4) or breach != "")
	if breach == "":
		say("You", "No bottom. There's warm air coming up. It comes up, and then it goes back down."); await wait(4.0); Snd.at("tapping", m("edge") + Vector3(3, -9, 4), 3, .8, 70, 12); await wait(4.0); say("Vance", "...hear you. Do you... the box. If you can close it, close it. If there's anyone below it, you'll... your decision.")
		objective("Decide", "[b]Seal it:[/b] the blasting box is wired. It needs detonators from the magazine in Hall 3. You will have to run.\n[b]Leave it open:[/b] drop a transponder in so others can follow. What lives down there will have heard you.")
		ev("_mark", [[[tag("blastbox").global_position + Vector3.UP * .9, "SEAL IT"], [m("edge") + Vector3(.7, 1.3, .4), "LEAVE IT OPEN"]]])
	await until(func(): return breach != ""); save_cp(5); _run()

func _run() -> void:
	mark(m("vent") + Vector3.UP * 1.4, "VENT RAISE")
	if breach == "sealed":
		objective("RUN", "Up the vent raise, on the east side of the cavern.\nEverything behind you is coming down."); say("Mercer", "Whatever that was, get out from under it. Now!"); var T := 70.0 + 5.0 * (Net.size - 1); ev("_blast_all", [T]); _hunt(_pack("f3", 3), m("vent")); var t := 0.0; var nx := 3.0
		while t < T and not over and not _all_out():
			await get_tree().physics_frame; t += get_physics_process_delta_time(); nx -= get_physics_process_delta_time()
			if nx <= 0.0: nx = lerpf(2.6, .9, t / T); _fall(2)
			if anyone(func(q): return q.global_position.distance_to(m("vent")) < 9.0) and not used.has("vm"): used["vm"] = 1; mark(m("ventin") + Vector3.UP * 1.3, "VENT DOOR")
		if over: return
		ev("_too_late")
	else:
		objective("Get out", "It is open, and it is awake.\nUp the vent raise, on the east side of the cavern."); Snd.at("rumble", m("edge"), 3, .8, 90, 14); await wait(3.5); mother = Creature.spawn(m("up") + Vector3.UP * .2, Creature.HUNT, 0, Creature.MATRIARCH); mother.target = player.global_position; Snd.at("cr_scream1", m("up"), 4, .75, 110, 16); say("You", "Something let go of the line. It's coming up it."); _rouse(["q1", "up", "q1"], m("box"), 4); G.make_noise(m("edge"), 60.0, self)
		await until(func(): return near(m("vent"), 9.0) or _all_out()); mark(m("ventin") + Vector3.UP * 1.3, "VENT DOOR"); await until(_all_out)
	save_cp(6); _last_leg()

func _all_out() -> bool: return Net.squad().size() > 0 and Net.squad().all(func(q): return q.global_position.z < 83.4 and q.global_position.y > -1.2)

func _blast_all(T: float) -> void:
	cd_name = "THE CAVERN IS COMING DOWN"; cd_len = T; cd_t = T; var c := m("edge") + Vector3(4, 2, 5); for i in 3: FX.explosion(c + Vector3(randf_range(-3, 3), randf_range(-2, 2), randf_range(-3, 3)), 2.0)
	player.shake = 2.5; Snd.bed("tremor", "tremor", 1, "SFX", .5); Snd.bed("music", "mus_hunt", -4, "Music", .5); while cd_t > 0.0 and not over: player.shake = maxf(player.shake, .35 + .5 * (1.0 - cd_t / cd_len)); await get_tree().physics_frame

func _too_late() -> void: ## the way back is rock now, whoever is still behind the door is under it
	cd_t = 0.0; cd_name = "HOIST ARRIVING"; Snd.bed("tremor", "", 0, "SFX", 2.5); Snd.bed("music", "", 0, "Music", 2.0); player.shake = 2.2; Snd.here("rocks", m("ventin"), 6, .7, 90, 14)
	if player.global_position.z > 83.6 or player.global_position.y < -1.2: player.hurt(9999, player.global_position + Vector3.UP, true)
	for o in [Vector3(0, 0, .6), Vector3(.7, .9, .9), Vector3(-.7, .8, .8), Vector3(0, 1.7, 1.0), Vector3(.2, .4, 2.0)]: _rock(m("ventin") + o + Vector3(0, 0, -2.6), 1.15)
	for q in get_tree().get_nodes_in_group("creature"): if not q.puppet and q.global_position.z > 85.0: q.queue_free()

func _last_leg() -> void:
	_cull(1); if breach == "sealed": say("You", "It's shut. Whatever was down there can stay there."); say("Vance", "Anyone who was down there, too.")
	else: say("You", "It's still open. God help whoever has to go down it."); say("Vance", "That will be us.")
	objective("Back to the hoist", "Through Hall 3 and Hall 1. Call the cage from the box by the shaft."); mark(m("h3") + Vector3.UP * 1.3, "HALL 3"); _wander(m("d5"), 5.0); _pack("d1", 2); await until(func(): return near(m("h3"), 8.0)); _pack("a2", 2); _wander(m("a1"), 5.0); if breach == "open": _wander(m("d2"), 3.0)
	mark(tag("callbox").global_position + Vector3(-.3, .5, 0), "CALL BOX")

func _call_gate() -> String: return "" if cp >= 6 else "Not until the breach is dealt with"
func _call() -> void: queen_t = 18.0 if breach == "open" else 7.0; _stand(58.0, ["a6", "h1", "a6", "a1", "a6"], 11, "h1", "On its way! Fifty-eight seconds. Lund's reading six of them moving. No. More than six.")
func _landed() -> void: super(); hud.objective("Extract", "Everyone into the cage. Then pull the lever.")
func _decide() -> void:
	if _lever_gate() != "": return
	hoist.lever.enabled = false; unmark(); ev("_leave"); await wait(1.2); ev("_go_up")
func _leave() -> void: super(); hud.objective("The gates are shut", "Going up.")
func _go_up() -> void:
	G.progress.breach = breach; hud.say("Mercer", "I've got you. Eyes shut, it's sunny up here."); _end_up("MISSION COMPLETE", "The breach at Level 930 is under eleven thousand tonnes of rock. The tremors have not stopped. They have moved." if breach == "sealed" else "The transponder fell for a long time before it hit anything. Then something picked it up and carried it indoors.")
