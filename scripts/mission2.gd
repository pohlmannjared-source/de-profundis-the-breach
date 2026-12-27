class_name Mission2
extends Deep
## Mission 2: Black Water. Checkpoints: 0 ride, 1 gate one, 2 gate two, 3 Teo found, 4 gate three, 5 boiler house.
## Three sluice gates. Each one opens a road and drowns another.
const WL := { ## where the water stands at each checkpoint
	"west": [-.80, -.08, -.08, -.08, -1.62, -1.62], "east": [-.10, -1.80, -.30, -.30, -.30, -.30], "cistern": [-.60, -.60, -2.90, -2.90, -.35, -.35], "drain": [-.42, -.42, -.42, -.42, -.42, -.42], "sump": [-1.45, -1.45, -1.45, -1.45, -1.45, -1.45]}
var gates := [null, null, null]
var opened := [false, false, false]
var grate: Node3D
var shafts := false
var under_env := false
var rafts := []
var sewers := []         ## what stands behind the three gates

func events() -> Array: return super() + ["_way_home", "_sluice", "_teo_found", "_teo_order", "_teo_up", "_teo_lost"]

func start(c: int) -> void:
	LV = "mission2"; var at: String = ["start", "g1", "g2", "teodoor", "g3", "boiler"][c]; _begin("mission2", c, at, [Vector3(0, 0, 30), m0("sh1"), m0("hall"), m0("teo"), m0("relay"), m0("a5")][c]); cold = true; blast = Bulkhead.wrap(tag("dbar")); north = Bulkhead.wrap(tag("nbar")); south = Bulkhead.wrap(tag("sbar")); peeked = true
	for k in ["heat1", "heat2", "heat3", "heat4"]: warm.append(tag(k).global_position); Snd.loop3d("gas", tag(k), -12, 12)
	for w in get_tree().get_nodes_in_group("water"): _set_level(w, WL[w.get_meta("id")][c])
	grate = _make_grate(); _sewers(); _wheels(); _papers(); _drums(true)
	radio = StrongDoor.wrap(tag("teovault"))
	for i in 3:
		if c >= [1, 2, 4][i]: _sluice(i, true)
	survivor = Survivor.create(m("teo") + Vector3.UP * .1, PI); add_child(survivor); survivor.lost.connect(func(): ev("_teo_lost"))
	if c >= 3: survivor.global_position = m(at) + Vector3(.9, .1, .5); _teo_found(true)
	if c == 5: blast.swing(); north.swing()
	var p := blast.global_position; door_ways(blast, p + Vector3(.55, 1.2, 0), p + Vector3(.42, .85, -.66), Vector3.RIGHT)
	for q in [[north, Vector3(0, 1.2, .55), Vector3(0, 1.2, -.45)], [south, Vector3(0, 1.2, .55), Vector3(0, 1.2, -.45)]]: # the two back ways in: shut until the gates let go of them
		for at_ in [q[1], q[2]]:
			var bk: Bulkhead = q[0]; var i := Interact.make(self, bk.n.to_global(at_), Vector3(.9, .9, .5), "Boiler house door", Callable()); i.gate = func(): return "Bolted from inside. The interlock lets go when sluice gate 3 has drained" if not opened[2] else "Bolted from inside"
			bk.opened.connect(func(_l): i.enabled = false)
			if bk.open: i.enabled = false
	Net.level_ready()
	if Net.client(): return
	await Net.everyone_ready()
	if not is_instance_valid(self) or not is_inside_tree(): return
	_tapping(); [_arrive, _east, _culvert, _wake_teo, _home, _last_leg][c].call()

## The boiler house stays shut until the third gate has drained: no way round the mission through its back doors.
var radio: StrongDoor     ## Teo is behind it
var north: Bulkhead       ## to the west gallery: opens for the way home
var south: Bulkhead       ## to the drain tunnel: opens with gate three
func door_gate() -> String: return "" if opened[2] else "Interlocked. Sluice gate 3 has to drain first"
func charge_gate() -> String: return door_gate()

func _papers() -> void:
	_supplies(["am1", "am2", "am3", "am4", "am5", "am6", "am7"], ["med1", "med2", "med3", "med4"], ["bat1", "bat2", "bat3"]); pistol_ammo(["med1", "am3", "am4", "med4", "am7"]); noisemakers(["am1", "med2", "am5", "bat3"]); salvage()
	if not player.inv.rebreather: var g: Node3D = LevelLoader.fetch("rebreather").instantiate(); add_child(g); g.global_position = m("reb") + Vector3.UP * .02; Interact.make(self, m("reb") + Vector3.UP * .1, Vector3(.6, .5, .6), "Take the rebreather", func(): g.queue_free(); player.inv.rebreather = true; Snd.play("pickup"); hud.toast("REBREATHER"), 0, true)
	doc(m("log1"), "Junction, chalk on a clipboard", "WEST GALLERY: knee deep. Use it.\nEAST TUNNEL: under. Do not.\n\n[i]Different hand, underneath:[/i]\nSluice 1 is in the west house. Open it and the turbine hall drains, but the gallery fills behind you. Don't leave anything you want on that side.")
	doc(m("log2"), "Sluice house 1, operator's card", "TURN SLOWLY. She shrieks for the first quarter.\n\nBehind her is Storm Sewer 1. The first mining company bricked it in 1911 to keep the melt out of the workings, and it is full to the crown. So are 2 and 3. Nobody has been past the bars.\n\nWater carries it. You can hear this wheel in Relay 7. You can hear [i]anything[/i] in Relay 7, if you put your ear to the pipe.")
	doc(m("log3"), "Boiler house, on the table", "We sleep in shifts by the heaters. Ten minutes wet and your hands stop closing.\n\nAll three doors are on the sluice interlock. Until gate 3 drains, nobody gets in. Or out.\n\nThe one to the cistern is bolted from the far side. That was my idea. I would like to take it back.\n\n- Marguerite")
	doc(m("log4"), "Turbine hall, gate log", "0410  Gate 2 opened. Cistern dropping.\n0416  Hall coming up fast. Grille on the culvert has lifted.\n0417  They swim. [b]They swim.[/b]\n0418")
	doc(m("log5"), "Relay 7, message pad", "Kilo not answering. Asked Meridian for instructions.\n\nMeridian said stay on the set and keep the line open.\n\nThere is something on the line.")
	doc(m("log6"), "Radio room, a page of tallies", "Three, three, two. Kilo's hand signal for [i]come to me[/i].\n\nI hit the pipe every quarter hour so that somebody would know.\n\nThen I stopped, because my hands were bad.\n\nIt did not stop.")

func pocket(p: Vector3) -> float: # air caught in the roof of the culvert
	return 1.55 if Vector2(p.x - m("pocket").x, p.z - m("pocket").z).length() < 1.7 and p.y < -2.0 and opened[1] else 0.0

func _set_level(w: Node3D, y: float) -> void: w.global_position.y = y

func _make_grate() -> Node3D:
	var n := StaticBody3D.new(); n.set_meta("surf", "metal"); n.set_meta("no_mantle", true); add_child(n); n.global_position = Vector3(25, -1.15, 56.05); var c := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = Vector3(2.5, 2.7, .08); c.shape = b; n.add_child(c); var mt: Material = load("res://materials/rusty.tres")
	for i in 11: var r := MeshInstance3D.new(); var cy := CylinderMesh.new(); cy.top_radius = .022; cy.bottom_radius = .022; cy.height = 2.7; r.mesh = cy; r.material_override = mt; n.add_child(r); r.position = Vector3(-1.1 + i * .22, 0, 0)
	for y in [-1.1, 0.0, 1.1]: var q := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(2.4, .07, .05); q.mesh = bm; q.material_override = mt; n.add_child(q); q.position.y = y
	return n

## Each gate holds back a full storm sewer: run is how far its water crosses the flat before it drops into the room.
func _sewers() -> void:
	var pick_ := func(id_: String, p: Vector3) -> Node3D: var l := get_tree().get_nodes_in_group("water").filter(func(w): return w.get_meta("id") == id_); l.sort_custom(func(a, b): return a.global_position.distance_to(p) < b.global_position.distance_to(p)); return l[0]
	for d in [["gate1", -1.0, 3.15, 1.9, .28, "west"], ["gate2", 1.0, 8.55, 3.0, .28, "east"], ["gate3", 1.0, .40, 1.22, .24, "sump"]]:
		var g := tag(d[0]); var w: Node3D = pick_.call(d[5], g.global_position); sewers.append(Sewer.behind(self, g, d[1], d[2], d[3], d[4], func(): return w.global_position.y))

func _part(g: Node3D, n: String) -> MeshInstance3D: return g.find_children(n, "MeshInstance3D", true, false)[0]

func _wheels() -> void:
	for i in 3:
		var g := tag("gate%d" % (i + 1)); var wh := _part(g, "Wheel"); var it := Interact.make(self, wh.global_position, Vector3(.9, .9, .9), "Open sluice gate %d (very loud)" % (i + 1), Callable(), 4.5, true).share("gate%d" % i); it.busy = "Opening gate %d" % (i + 1); it.silent = true; gates[i] = it; var last := [0.0]; var r0 := wh.rotation.z
		it.tick = func(p): wh.rotation.z = r0 - p * TAU * 1.5; if p - last[0] > .22 or p < last[0]: last[0] = p; Snd.here("wheel", wh.global_position, 0, .7, 40, 5); Snd.here("creak%d" % (randi() % 2), wh.global_position, -2, 1, 50, 6); G.make_noise(wh.global_position, 24.0, player)
		it.action = func(): ev("_sluice", [i, false])
	gates[2].gate = func(): return "" if survivor and survivor.found else "Find out who is tapping first"

## A gate goes up. Two bodies of water move.
func _sluice(i: int, quick: bool) -> void:
	if opened[i]: return
	opened[i] = true; gates[i].enabled = false
	if i == 2: south.swing()
	var g := tag("gate%d" % (i + 1)); var leaf := _part(g, "Gate")
	if i == 1:
		if quick: grate.queue_free(); grate = null
		else: var tg := create_tween(); tg.tween_interval(5.0); tg.tween_property(grate, "global_position:y", 1.9, 5.0); Snd.here("creak1", grate.global_position, 4, .8, 70, 10)
	if quick: leaf.position.y += 2.7; sewers[i].let_go(true); return
	sewers[i].let_go(false)
	var wh := _part(g, "Wheel"); var t := create_tween(); t.set_parallel(); t.tween_property(leaf, "position:y", leaf.position.y + 2.7, 6.5).set_trans(Tween.TRANS_SINE); t.tween_property(wh, "rotation:z", wh.rotation.z - TAU * 5, 6.5).set_trans(Tween.TRANS_SINE); Snd.here("rumble", g.global_position, 3, 1, 90, 12); Snd.here("creak1", g.global_position, 3, .8, 60, 8); player.shake = maxf(player.shake, .7)
	for w in get_tree().get_nodes_in_group("water"):
		var y: float = WL[w.get_meta("id")][[1, 2, 4][i]]
		if absf(y - w.global_position.y) > .01: create_tween().tween_property(w, "global_position:y", y, 17.0).set_trans(Tween.TRANS_SINE); if w.global_position.distance_to(player.global_position) < 60.0: Snd.loop3d("rush", w, -8, 34, 8)
	_hush.call_deferred()
func _hush() -> void: ## the moving water falls quiet again
	await wait(20.0); for w in get_tree().get_nodes_in_group("water"): for c in w.get_children(): if c is AudioStreamPlayer3D: var t := create_tween(); t.tween_property(c, "volume_db", -60.0, 4.0); t.tween_callback(c.queue_free)

## Three, three, two: always from the direction of Relay 7.
func _tapping() -> void:
	await wait(14.0)
	while cp < 3 and not over and survivor and not survivor.found:
		var q := Net.squad(); if q.size() > 0: var p: Vector3 = q[0].global_position; var d := m("teo") - p; Snd.at("tapping", p + d.normalized() * minf(13.0, d.length()) + Vector3.UP, lerpf(1, -11, clampf(d.length() / 110.0, 0, 1)), 1, 70, 9)
		await wait(randf_range(13, 20))

func _arrive() -> void:
	objective("Black Water", "Ride the hoist down to Level 780.")
	await _ride_down([["Mercer", "Seven-eighty. Pumping station. The pumps have been off for a while, so mind your boots."], ["Vance", "There's tapping on the pipes. Three, three, two. It's been going since Kilo went quiet."], ["Vance", "It could be one of ours. It could be the pipes. Go and find out which."]], "That's the bottom. There's water in both directions. Call me when you want out.")
	objective("Follow the tapping", "It comes from Relay 7, beyond the cistern.\nThe east tunnel is under water. Find a way to drain it."); mark(m("j1") + Vector3.UP * 1.4, "JUNCTION"); _wander(m("a2"), 4.0); _pack("a4", 3)
	await until(func(): return opened[0] or near(m("j1"), 5.0)); if not opened[0]: say("You", "East is drowned. West I can wade."); mark(m("sh1") + Vector3.UP * 1.2, "SLUICE HOUSE 1")
	await until(func(): return opened[0] or anyone(func(q): return depth_at(q.global_position) > .4)); card("WATER", "Sound travels [b]twice as far[/b] when you and they are both in it. Watch for rings on the surface.\n\nThe cold drains you. Heaters and dry ground bring you back."); 
	await until(func(): return opened[0] or near(m("g1"), 7.0)); if not opened[0]: objective("Sluice gate 1", "Open it to drain the turbine hall.\nThe west gallery will flood behind you."); mark(_part(tag("gate1"), "Wheel").global_position, "GATE 1")
	await until(func(): return opened[0]); G.make_noise(m("g1"), 65.0, self); objective("Sluice gate 1", "The water is moving. So is everything in it."); unmark(); await wait(3.0); _rouse(["a4", "a2"], m("g1")); await wait(7.0); save_cp(1); _east()

func _east() -> void:
	say("Mercer", "Your east side is dropping. Whatever you did, it worked."); objective("The turbine hall", "East of the junction. The gallery you came by is chest deep now.\nThere is a heater in the junction."); mark(m("hall") + Vector3.UP * 1.3, "TURBINE HALL")
	_wander(m("b1"), 5.0); _pack("b2", 3, Creature.DORMANT); _wander(m("b3"), 5.0)
	await until(func(): return opened[1] or near(m("hall"), 4.0)); if not opened[1]: say("You", "Big room. Wet floor. Lovely."); objective("Sluice gate 2", "It is on the platform in the far corner of the hall.\nOpening it empties the cistern into this room."); mark(_part(tag("gate2"), "Wheel").global_position, "GATE 2")
	await until(func(): return opened[1]); G.make_noise(m("g2"), 70.0, self); unmark(); objective("Sluice gate 2", "The hall is filling. They can swim."); await wait(4.0); _rouse(["b2", "b1", "b4"] if Net.size > 1 else ["b2", "b1"], m("g2"), 3); await wait(9.0); save_cp(2); _culvert()

func _culvert() -> void:
	say("You", "The grille's up. That's the way through, then. Under."); objective("The culvert", "Swim through to the cistern. It is flooded to the roof.\nThere is a pocket of air halfway. A rebreather lasts much longer than you do."); mark(m("culv") + Vector3.UP * .4, "CULVERT"); card("SWIMMING", "Hold %s to swim up, %s to go down faster.\nYou have about [b]twelve seconds[/b] of breath.\n%s puts your rebreather on." % [k("jump"), k("crouch"), k("mask")])
	_pack("c1", 2, Creature.DORMANT); _wander(m("c2"), 5.0); _wander(m("c3"), 5.0).st = Creature.DORMANT; _pack("d1", 2, Creature.DORMANT)
	await until(func(): return near(m("culv"), 3.0) or near(m("cist"), 4.0) or near(m("relay"), 6.0)); mark(m("pocket") + Vector3.UP * 2.0, "AIR"); await until(func(): return near(m("pocket"), 2.6) or near(m("cist"), 4.0) or near(m("relay"), 6.0)); mark(m("cist") + Vector3.UP * 1.2, "CISTERN"); await until(func(): return near(m("cist"), 2.6) or near(m("relay"), 6.0))
	say("You", "I'm through. The tapping's louder. Much louder."); objective("Relay 7", "Cross the drained cistern to the walkway on the south side.\nThey sleep down there. Go softly."); mark(m("relay") + Vector3.UP * 1.3, "RELAY 7"); await until(func(): return near(m("relay"), 3.0) or near(m("teodoor"), 5.0)); objective("The radio room", "Somebody barricaded themselves in."); mark(m("teodoor") + Vector3.UP * 1.3, "RADIO ROOM"); await until(func(): return near(m("teodoor"), 3.0) or near(m("teo"), 5.0))
	ev("_teo_found", [false]); say("Teo", "Don't shoot. Please don't shoot. I'm Teo. I'm with Kilo. I was with Kilo."); await wait(6.0); save_cp(3); _wake_teo()

func _teo_found(quick: bool) -> void:
	radio.swing(quick)
	survivor.found = true; survivor.talk.enabled = true; survivor.order(true); survivor.cough_t = 30.0; if not quick: Snd.play("sting", -8)

func _wake_teo() -> void:
	objective("Teo", "He is weak and he coughs. They will hear it.\n%s tells him to wait, or to follow. If he goes down you have forty seconds." % G.key("use")); mark(survivor.global_position + Vector3.UP * 2.0, "TEO"); say("Teo", "The way you came is drowned, isn't it. There's a third gate, next door. It drains the west side."); say("Teo", "It fills the cistern again. She'll wake up. She always comes when the water does.")
	await quiet(); objective("Sluice gate 3", "In the valve loft beside the radio room.\nEmpty the last sewer and the west gallery goes down after it. That is your way out."); mark(_part(tag("gate3"), "Wheel").global_position, "GATE 3"); await until(func(): return opened[2]); G.make_noise(m("g3"), 60.0, self); unmark(); await wait(5.0); _hunt(_pack("d1", 3), m("g3")); await wait(6.0); save_cp(4); _home()

func _home() -> void:
	if cp == 4 and get_tree().get_nodes_in_group("creature").size() < 3: _pack("d1", 2)
	mother = Creature.spawn(m("c3") + Vector3.UP * .1, Creature.WANDER, 0, Creature.MATRIARCH); mother.roam = 9.0; _pack("d4", 2, Creature.DORMANT); _wander(m("d5"), 3.0).st = Creature.DORMANT; Snd.at("cr_scream1", mother.global_position, 2, .8, 90, 14)
	say("Teo", "That was the interlock letting go. Two ways to the boiler house now. Along the walkway, past her. Or the drain tunnel, out the west side. It's low and it's wet."); objective("Get Teo to the heaters", "Walkway: short and dry, but she is in the water beside it. The door at the end takes time to open.\nDrain tunnel: west side of the relay. Longer, wet, and they sleep in it."); mark(m("boiler") + Vector3.UP * 1.4, "BOILER HOUSE")
	await until(func(): return near(m("boiler"), 6.5) and survivor.hp > 0 and survivor.global_position.distance_to(m("boiler")) < 8.5); save_cp(5); _last_leg()

func _way_home() -> void: north.swing()
func _last_leg() -> void:
	_cull(2); if not blast.open: ev("_swing")
	ev("_way_home")
	say("Teo", "Give me a minute by the fire. Just a minute."); say("Teo", "I stopped, you know. The tapping. Two days ago. My hands went."); say("You", "I heard it ten minutes ago."); say("Teo", "Yes."); objective("Back to the hoist", "Warm up first. Then north through Sluice House 1 and along the drained gallery."); mark(m("sh1") + Vector3.UP * 1.3, "SLUICE HOUSE 1")
	_pack("a4", 2); await until(func(): return near(m("sh1"), 6.0) or near(m("j1"), 9.0) or near(m("station"), 9.0)); _pack("a2", 3); _wander(m("r1"), 4.0); mark(tag("callbox").global_position + Vector3(-.3, .5, 0), "CALL BOX")
	await until(func(): return near(m("j1"), 5.0) or near(m("station"), 9.0)); objective("Call the hoist", "The call box is by the shaft. Keep Teo close.")

func _call_gate() -> String:
	if not (survivor and survivor.found): return "Not yet. Somebody is still down here"
	return "" if survivor.global_position.distance_to(m("station")) < 14.0 else "Bring Teo here first"

func _call() -> void: _stand(52.0, ["r1", "j1", "r1", "r2", "j1", "r1"], 9, "j1", "Cage is coming! Who's that coughing? Is that one of ours?")

func _aboard() -> String:
	if survivor.down: return "Teo is down. Get him up"
	return "" if hoist.inside(survivor.global_position) else "Teo is not in the cage yet"

func _landed() -> void: super(); hud.objective("Extract", "Get Teo into the cage. Then pull the lever.")

func _decide() -> void:
	if _lever_gate() != "": return
	hoist.lever.enabled = false; unmark(); ev("_leave"); await wait(1.4); say("Teo", "Kilo weren't the first ones down here. There's a drill at nine-thirty. It broke into something."); await wait(2.0)
	G.main.show_choice("PRESS ON, OR EXTRACT?", "Teo is alive. He is shivering too hard to hold the rail, and he keeps looking at the floor of the cage.\n\nThe drill he talks about is a hundred and fifty metres below you. Mercer can send a second cage for him. You have %d%% vitals and %d trauma kits." % [int(player.hp), player.inv.medkit], "TAKE TEO HOME", func(): ev("_go_up"), "SEND HIM UP. GO DEEPER.", func(): ev("_go_down_deep"))

func _go_up() -> void:
	survivor.reparent(hoist.n); hud.say("Mercer", "Three, three, two. That's what he keeps saying. Coming up."); _end_up("MISSION COMPLETE", "Teo is in the medical bay at Station Meridian with every blanket they own. He has a letter to post.\n\nThe tapping on the pipes at Level 780 has not stopped.")

func _go_down_deep() -> void:
	hoist.ride = true; player.riding = true; player.collision_mask = 0; survivor.visible = false; hoist.travel(-30, 3.0); hud.say("Mercer", "Your friend's in the second cage. You're going the wrong way again."); await wait(5.0); hud.fade_out(2.0); await wait(2.4); carry = {"inv": player.inv.duplicate(), "ammo": player.ammo.duplicate(), "battery": player.battery, "mask": player.mask_air, "stats": player.stats.duplicate(), "level": "mission3", "pack": player.pack.duplicate(true)}; _record()
	if not Net.on: G.main.go("mission3")
	elif Net.host: await wait(1.0); Net.begin("mission3", 0)

func _teo_order(f: bool) -> void: survivor.order(f); hud.toast("TEO: " + ("FOLLOWING" if f else "WAITING"))
func _teo_up() -> void: survivor.up(); hud.toast("TEO IS UP")
func _teo_lost() -> void:
	if over: return
	over = true; hud.clear_say(); player.disarm(true); player.frozen = true; hud.fade_out(1.6); await wait(2.0); if is_instance_valid(self): G.main.show_dead("Teo stopped breathing at -780 m. The tapping goes on.")

## Empty drums float on their sides, turn slowly, and settle on the floor when the water has gone.
var drums := []
func _drums(all := false) -> void:
	if drums.is_empty(): for q in L.tags.get("drum", []): drums.append([q, q.global_position, q.rotation.y, randf() * TAU])
	for q in drums:
		if not is_instance_valid(q[0]) or not all and q[1].distance_squared_to(player.global_position) > 2500.0: continue
		var s := depth_at(Vector3(q[1].x, -9, q[1].z)) - 9.0; var up: bool = s > q[1].y + .32; var y: float = s - .07 + sin(lvl_t * 1.1 + q[3]) * .025 if up else q[1].y + .29; var yaw: float = q[2] + (sin(lvl_t * .13 + q[3]) * .7 if up else sin(q[3]) * .7); var dr := Vector3(sin(lvl_t * .21 + q[3]), 0, cos(lvl_t * .17 + q[3])) * .16 if up else Vector3.ZERO
		var b := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, PI / 2 + (sin(lvl_t * .8 + q[3] * 2.0) * .05 if up else 0.0)) * Basis(Vector3.UP, sin(lvl_t * .4 + q[3]) * .5 if up else q[3]); q[0].global_transform = Transform3D(b, Vector3(q[1].x, y, q[1].z) + dr - b.y * .43)

func _tick(_dt: float) -> void:
	_drums()
	for i in range(1, 5): var r := tag("raft%d" % i); var d := depth_at(Vector3(r.global_position.x, -9, r.global_position.z)); if d > 0.0: var y: float = maxf(-9.0 + d - .02, [-1.05, -1.95, -2.95, -2.95][i - 1]); r.position.y = y + sin(lvl_t * .9 + i) * .02; r.rotation.z = sin(lvl_t * .7 + i * 2.0) * .02
	if player.under != under_env: under_env = player.under; murk(under_env); if under_env: Snd.play("splash", -10, .7)
	if survivor and survivor.found and not over: if survivor.down: hud.bar["t"] = ["TEO IS DOWN   0:%02d" % int(ceil(clampf(survivor.bleed, 0, 99))), survivor.bleed / Survivor.BLEED, Color(1, .35, .25)]
	else: hud.bar.erase("t")
	if survivor and not survivor.down: hud.bar.erase("t")
	if player.global_position.y < -14 and not over and not player.riding: player.global_position = m("cist") + Vector3.UP * .1
