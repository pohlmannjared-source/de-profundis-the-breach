class_name Mission4
extends Deep
## Mission 4: The Quiet Floor. Checkpoints: 0 ride, 1 through reception, 2-4 one, two and three files copied, 5 out on the shelf.
## Forty of them asleep under the desks. Steady noise does not wake them, sudden noise does: a running machine hides footsteps, and the motor of the last door.

const COVERS := [
	{"name": "VENTILATION FANS", "ask": "Start the ventilation fans", "at": "plantsw", "mid": "cv1", "r": 27.0, "t": 55.0, "snd": "fan", "db": 4.0, "pitch": .9, "say": "covers Records and the tape archive"},
	{"name": "CENTRIFUGE", "ask": "Start the centrifuge", "at": "labsw", "mid": "cv2", "r": 15.0, "t": 45.0, "snd": "spin", "db": 2.0, "pitch": 1.0, "say": "covers Biology"},
	{"name": "KITCHEN EXTRACTION", "ask": "Start the kitchen extraction", "at": "kitsw", "mid": "cv3", "r": 22.0, "t": 50.0, "snd": "fan", "db": 4.0, "pitch": 1.25, "say": "covers the canteen and the director's office"},
	{"name": "PUBLIC ADDRESS", "ask": "Play the morning address", "at": "secsw", "mid": "cv4", "r": 15.0, "t": 60.0, "snd": "tannoy", "db": 0.0, "pitch": 1.0, "say": "covers the south corridor and the clean room door"}]
const FILES := [
	{"tag": "term1", "at": "t1", "paper": "l1", "name": "THE MASTER INDEX", "where": "tape archive, east of Records"},
	{"tag": "term2", "at": "t2", "paper": "l2", "name": "THE FEEDING RECORD", "where": "Biology, at the far west end"},
	{"tag": "term3", "at": "t3", "paper": "l3", "name": "THE DIRECTOR'S FILE", "where": "director's office, past the canteen"}]
const COPY := 12.0             ## seconds a file takes. The drives only whirr: nothing on the floor can hear them
const MOTOR := 18.0

var on := [0.0, 0.0, 0.0, 0.0]         ## seconds each machine has left
var cov_i := []
var hum := []
var files := [false, false, false]
var copy := [0.0, 0.0, 0.0]            ## seconds left of a copy under way
var term_i := []
var noisy := []
var beat := 0.0
var code_i: Interact
var clean: Bulkhead
var last: Bulkhead
var motor := 0.0
var second: Hoist
var bell_i: Interact
var woken := false
var spun := 0.0

func events() -> Array: return super() + ["_cover", "_copy", "_got", "_motor", "_clean_open", "_last_open", "_ring", "_alarm"]
func done() -> int: return files.count(true)

func start(c: int) -> void:
	LV = "mission4"; Creature.covers = []; var mine: bool = c > 0 and kept.get("level", "") == LV; var at: String = ["start", "rec_in", "t1", "lab", "sec", "out"][c]
	if mine and kept.has("at4") and c in [2, 3, 4]: at = kept.at4
	_begin(LV, c, at, [Vector3(0, 0, 30), m0("records"), m0("records"), m0("t2"), m0("clean"), m0("edge")][c])
	if mine and kept.has("files"): files = kept.files.duplicate()
	else: for i in 3: files[i] = c >= i + 2
	clean = Bulkhead.wrap(tag("dclean")); last = Bulkhead.wrap(tag("dlast")); second = Hoist.wrap(tag("cage_e")); second.n.position.y = 34.0; second.goal = 34.0; second.lever.enabled = false; second.ride = false; second.gate(false, true)
	second.top = 60.0; env.ambient_light_energy = .05; _papers(); _desks(); _machines(); _doors()
	if c == 5: clean.swing(); last.swing()
	_first_one()
	Net.level_ready()
	if Net.client(): return
	await Net.everyone_ready()
	if not is_instance_valid(self) or not is_inside_tree(): return
	if c < 5: _tuck_in()
	[_arrive, _work, _work, _work, _work, _shelf][c].call()

func _exit_tree() -> void: super(); Creature.covers = []

func _cp(n: int) -> void:
	super(n); kept.files = files.duplicate()

## Carpet keeps your secrets. Tile does not.
func surface_at(p: Vector3) -> String:
	if absf(p.y) > .4: return ""
	if absf(p.x) < 7 and p.z > 13 and p.z < 24.2 or absf(p.x) < 15 and p.z > 24.2 and p.z < 47.1 or p.x > 2.3 and p.x < 12.5 and p.z > 74.3 and p.z < 84 or p.x > -13 and p.x < -2.3 and p.z > 70.3 and p.z < 82: return "rubber"
	return ""

func _papers() -> void:
	_supplies(["am1", "am2", "am3", "am4"], ["med1", "med2"], ["bat1", "bat2"]); noisemakers(["am2", "am3", "med2"]); salvage()
	doc(m("log1"), "Reception, visitors' book", "The last page has forty-one names, all signed in between 07:40 and 08:05. Nobody has signed out.\n\nAt the bottom, in a different pen:\n\n[i]Air handling will be off for ten minutes at 09:00 for a filter change. No need to leave your desks.[/i]")
	doc(m("log2"), "Records, a memo on yellow paper", "TO ALL STAFF\n\nThey sleep through anything that does not change: the fans, the fridges, the centrifuge. They wake for anything that [b]starts[/b].\n\nIf you must move furniture, run something duller first.")
	doc(m("log3"), "Biology, bench notebook", "Subject 3 will cross two hundred metres of dark for three taps, three taps, two.\n\nIt isn't their call. It's [b]ours[/b]. We taught it to them, with meat, in the first year.\n\nField teams are to be issued the same signal, so that if they are ever in difficulty\n\n[i]The rest of the sentence has been cut out with a blade.[/i]")
	doc(m("log4"), "Kitchen, menu", "TUESDAY\nSoup. Fish. Something with rice.\n\nLeftovers to Biology by 14:00, not the bin. Subject 5 has gone off the fish.")
	doc(m("log5"), "Security, handover sheet", "08:51  Drill at 930 through into open air. Whole floor felt it.\n08:55  Surface says stay put.\n08:58  Surface says stay put.\n09:00  Fans have stopped. Filter change.\n09:04  Very quiet in here. Rather tired")
	doc(m("log6"), "Director's desk, unsent letter", "Halden, you asked what I would do if it ever got out what we have down here.\n\nI would tell the truth, and I would take my coat, and I would walk up all one thousand and forty metres of it. I would like you to know that before you\n\n[i]Her pen has run on down the page and off the edge.[/i]")

## Now and then somebody left something in a drawer, or on a corner of the desk. The dice are the squad's, like every other find.
func _desks() -> void:
	var r := RandomNumberGenerator.new(); r.seed = Salvage.roll * 53 + G.depth(id); var i := 0
	while L.marks.has("dk%d" % i):
		var got := _roll(r, .045); var key := "dk_%d" % i; if got.size() and not Salvage.taken.has(key): _put_out(key, got, m("dk%d" % i))
		i += 1

const PAGES := [
	["The master index", "[b]MERIDIAN: SCHEDULE OF HOLDINGS[/b]\n\nItem 1. One animal, blind, adult. Walked into the lamps at Level 1,040 on the fourteenth of March and sat down.\n\n[b]That was eleven years ago.[/b]\n\nItems 2 to 212 follow. The mine above was bought the same summer. The purpose given on the deed is [i]geological survey[/i]."],
	["The feeding record", "[b]RESPONSE TO SIGNAL 3-3-2, BY YEAR[/b]\n\nYear 1:  one animal, forty metres\nYear 4:  eleven animals, two levels\nYear 9:  all animals. Also something below them that we have not seen, which answers [b]once a minute[/b] and is felt rather than heard.\n\nRecommendation: stop.\nReply from Oslo: [i]continue.[/i]"],
	["The director's file", "[b]FROM: HALDEN, OSLO.   PROTOCOL QUIET[/b]\n\nOn any breach, air to 1,040 is to be shut off from the surface. Staff are not to be told. They will not notice.\n\nCommander Vance is to be sent down for a [i]lost drilling platform[/i]. There is no drilling platform.\n\nHarrow Group are retained to recover all papers, and anyone who has read them."]]

func _machines() -> void:
	for i in 4:
		var q: Dictionary = COVERS[i]; var it := Interact.make(self, m(q.at), Vector3(.9, .9, .9), q.ask, func(): ev("_cover", [i, float(q.t)]), .7).share("cov%d" % i); cov_i.append(it); hum.append(null)
		it.says = func(): return "%s   (%d s, %s)" % [q.ask, int(q.t), q.say]
		it.gate = func(): return "Running" if on[i] > 1.0 else ""
	for i in 3:
		var f: Dictionary = FILES[i]; var t := tag(f.tag); var it := Interact.make(self, t.global_position + Vector3.UP * 1.15, Vector3(1.5, 1.1, 1.3), "Copy the file", func(): ev("_copy", [i]), 1.0).share("term%d" % i); it.busy = "Threading the tape"; term_i.append(it); noisy.append(null)
		it.says = func(): return "Copy %s   (%d s)" % [String(f.name).to_lower(), int(COPY)]
		it.gate = func(): return "Copying" if copy[i] > 0.0 else ""
		if files[i]: it.enabled = false; _page(i)

func _page(i: int) -> void: doc(m(FILES[i].paper), PAGES[i][0], PAGES[i][1])

func _cover(i: int, t: float) -> void: ## everywhere: a machine runs up, and later down
	on[i] = t; var q: Dictionary = COVERS[i]; var p := m(q.at); Snd.here("lever", p, -4); if is_instance_valid(hum[i]): hum[i].queue_free()
	var n := Node3D.new(); add_child(n); n.global_position = m(q.mid) + Vector3.UP * 2.2 if i != 1 else p; var s := Snd.loop3d(q.snd, n, -30, q.r * 1.7, 9); s.pitch_scale = .4; hum[i] = n; n.set_meta("s", s); var tw := n.create_tween(); tw.set_parallel(); tw.tween_property(s, "volume_db", q.db, 3.0); tw.tween_property(s, "pitch_scale", q.pitch, 3.0)
	_masks(); if not Net.client(): G.make_noise(p, 4.0, self)
	if i == 3: _address()
func _address() -> void:
	await wait(3.0); say("Public address", "Good morning, Level 1,040. This is Director Reyk. It is seven degrees below on the surface, so be glad you are not there."); say("Public address", "The canteen has fish. Subject Five has asked me to tell you it is not very nice."); say("Public address", "Air handling will be off for ten minutes at nine. No need to leave your desks. Have a quiet day.")
func _masks() -> void: Creature.covers = range(4).filter(func(i): return on[i] > 0.0).map(func(i): return [m(COVERS[i].mid), COVERS[i].r])

func _copy(i: int) -> void:
	copy[i] = COPY; var n := Node3D.new(); add_child(n); n.global_position = tag(FILES[i].tag).global_position + Vector3.UP; Snd.loop3d("printer", n, -20, 7, 1.5); noisy[i] = n; Snd.here("lever", n.global_position, -14)
func _got(i: int) -> void:
	files[i] = true; copy[i] = 0.0; term_i[i].enabled = false; if is_instance_valid(noisy[i]): noisy[i].queue_free()
	hud.bar.erase("f%d" % i); Snd.play("ui_ok", -4, 1, "UI"); hud.toast("%s COPIED   %d OF 3" % [FILES[i].name, done()]); _page(i); kept.at4 = FILES[i].at

# ---- doors
func _doors() -> void:
	code_i = Interact.make(self, clean.global_position + Vector3(.2, 1.25, -.55), Vector3(1.6, 1.4, .8), "Enter the release code", func(): ev("_motor"), 1.2, true).share("code"); code_i.says = func(): return "Enter the release code   (door motor: %d s, loud)" % int(MOTOR)
	code_i.gate = func(): return "" if done() >= 3 else "Release code: %d of 3 parts. One is printed on each file" % done()
	var w := Interact.make(self, last.global_position + Vector3(.2, 1.2, -.5), Vector3(1.4, 1.4, .8), "Turn the wheel", func(): ev("_last_open"), 4.0, true).share("lastw"); w.busy = "Turning the wheel"; var l := [0.0]; w.silent = true; w.tick = func(p): last.turn(p); if p - l[0] > .4 or p < l[0]: l[0] = p; Snd.here("wheel", last.global_position + Vector3.UP, -4)
	if cp == 5: code_i.enabled = false; w.enabled = false
	bell_i = Interact.make(self, tag("bell").global_position + Vector3(0, .1, .25), Vector3(.8, 1.1, .8), "Ring for the cage", func(): ev("_ring"), 1.2, true).share("bell")
	bell_i.gate = func(): return "" if cp >= 5 else "Not yet"
func _motor() -> void: motor = MOTOR; Snd.loop3d("drill", clean, -2, 45, 6).set_meta("motor", true); Snd.here("lever", clean.global_position + Vector3.UP, 2)
func _clean_open() -> void:
	motor = 0.0; hud.bar.erase("m"); for c in clean.get_children(): if c is AudioStreamPlayer3D: c.queue_free()
	clean.swing()
func _last_open() -> void: last.swing(); Snd.play("whisper", -4, .7); Snd.bed("amb", "amb_deep", -3); player.shake = .4

func _call_gate() -> String: return "Mercer has the cage. You have not finished here"

# ---- everyone who sleeps here
func _tuck_in() -> void: ## host
	var from := player.global_position; var i := 0
	while L.marks.has("z%d" % i): _sleeper("z%d" % i, Creature.RUNT, from); i += 1
	i = 0
	while L.marks.has("y%d" % i): _sleeper("y%d" % i, Creature.ADULT, from); i += 1
	mother = _sleeper("mid", Creature.MATRIARCH, from)
func _sleeper(k: String, kind: int, from: Vector3) -> Creature:
	var p := m(k); if p.distance_to(from) < 4.5: return null
	var c := Creature.spawn(p + Vector3.UP * .06, Creature.DORMANT, float(hash(k) % 628) * .01, kind); c.drowsy = true; c.sleeper = true; c.roam = 3.0; c.rig.crouch = 2.15; return c

func _arrive() -> void:
	_ride_down([["Mercer", "There's a stop on this drum that isn't on my panel. A hundred and ten metres under the drill. Who builds a stop and doesn't label it?"], ["Vance", "It isn't on my drawings either. But it has been drawing power every day since I got here. Somebody's lights are on."], ["Vance", "Go in quietly. I want paper, not bodies."]], "Ten-forty. There's carpet. Why is there carpet?")
	objective("The Quiet Floor", "Go in through reception."); mark(m("recep") + Vector3.UP * 1.3, "RECEPTION"); await until(func(): return anyone(func(q): return q.global_position.z > 15.0)); unmark(); say("You", "Hello? ...No. No, she's been gone a while."); await until(func(): return anyone(func(q): return q.global_position.z > 20.0))
	say("You", "Nobody ran. Nobody even stood up."); card("SLEEPERS", "They are asleep, dozens of them. [b]They stir before they wake[/b]: if one sniffs or lifts its head, stop.\n\nCarpet is quiet, tile is not. Crouch near them. A single shot will wake the whole floor.")
	await until(func(): return anyone(func(q): return q.global_position.z > 25.2)); save_cp(1); _work()

func _work() -> void:
	if cp <= 1: say("You", "Under the desks. All of them. Under all of the desks."); say("Vance", "...say again? Under the... all right. Copy the files and get out. Any file. All of them."); await wait(6.0); card("COVER", "Copying a file makes no noise. Getting to it does. [b]Steady noise hides footsteps[/b]: start a machine and you can move faster while it runs.\n\nThe fans in PLANT cover this room and the archive. Each machine cuts out after about a minute.")
	while done() < 3:
		var l := []; var t := ""
		for i in 3: if not files[i]: l.append([tag(FILES[i].tag).global_position + Vector3.UP * 1.6, "FILE"]); t += "\n- %s" % FILES[i].where
		objective("Copy the research files   %d of 3" % done(), "The machines on this floor can cover your footsteps." + t); ev("_mark", [l]); var n := done(); await until(func(): return done() > n); await wait(1.0); save_cp(1 + done()); _react(files.find(true) if n == 0 else -1)
	objective("The last door", "South, at the end of the corridor. The code is on the files.\nThe motor is loud. The public address in Security would cover it."); mark(clean.global_position + Vector3.UP * 1.4, "CLEAN ROOM"); await until(func(): return clean.open)
	mark(last.global_position + Vector3.UP * 1.4, "LAST DOOR"); say("You", "Air. That isn't station air."); objective("The last door", "Turn the wheel."); await until(func(): return last.open); objective("The last door", "Step outside."); mark(m("ledge") + Vector3.UP * 1.2, "OUT"); await until(func(): return anyone(func(q): return q.global_position.z > 96.5)); save_cp(5); _shelf()

var told := {}
func _react(_i: int) -> void:
	for i in 3:
		if not files[i] or told.has(i): continue
		told[i] = true
		match i:
			0: say("You", "Eleven years. They've had one of these down here for eleven years."); say("Vance", "Read me the date again.")
			1: say("You", "Three, three, two. It isn't a distress call. It's a dinner bell."); say("Vance", "We issue that signal to every team we send down. I signed for the cards myself.")
			2: say("You", "Vance. There was never a drilling platform."); say("Vance", "...No. I'm beginning to see that."); say("Vance", "Forty-one people. They turned off the air and told them it was the filters.")

func _shelf() -> void:
	told = {0: 1, 1: 1, 2: 1}; objective("The end of the station", "Go to the edge."); mark(m("edge") + Vector3.UP * 1.2, "EDGE"); await until(func(): return anyone(func(q): return q.global_position.z > 103.0)); unmark(); say("You", "There's no wall. There's no other side."); await quiet(); say("You", "The station stops here. This is what it was built on top of."); await quiet()
	objective("Survey cage", "Ring for it. It still has a cable."); mark(tag("bell").global_position + Vector3.UP * .4, "BELL"); await until(func(): return not bell_i.enabled)
	unmark(); objective("Survey cage", "Wait for it."); say("Mercer", "I've got a bell ringing on a line I didn't know I had. Is that you?"); say("Vance", "Bring the files up yourself. Don't hand them to anybody. Not to Lund, not to me, not until we're in a room with a door."); say("Vance", "Oslo will have seen the power draw stop. If this is true, somebody is already on their way here to make it untrue.")
	await until(func(): return hoist == second and hoist.n.position.y < .05); ev("_landed"); mark(m0("edge") + Vector3(0, 1.3, 3.2), "CAGE")
	# somewhere below, once a minute
	while not over: await wait(9.0); ev("_shake", [.5]); Snd.at("rumble", m("edge") + Vector3(0, -14, 24), -2, .6, 120, 16)
func _ring() -> void: hoist = second; hoist.ride = false; hoist.travel(0.0, 2.6); Snd.here("beep", tag("bell").global_position, 0, .6); Snd.here("beep", tag("bell").global_position, 0, .8)
func _landed() -> void: super(); hud.objective("The Quiet Floor", "Get into the cage and pull the lever.")

func _decide() -> void:
	if _lever_gate() != "": return
	hoist.lever.enabled = false; unmark(); ev("_leave"); await wait(2.2); ev("_go_up")
func _leave() -> void: super(); hud.objective("The gates are shut", "Going up.")
func _go_up() -> void: hud.say("Mercer", "Got you. That's the end of the bit people built, then."); _end_up("END OF THE FIRST LAYER", "Three files, forty-one names, eleven years.\n\nThe last door on Level 1,040 opens outward. Past it there is no mine and no station, only the caves, going down.\n\nAt 04:10 a plane nobody ordered asked Station Meridian for permission to land. It did not wait for an answer.")

func _tick(dt: float) -> void:
	var far := clampf((player.global_position.z - 94.5) / 5.0, 0.0, 1.0); env.ambient_light_energy = move_toward(env.ambient_light_energy, lerpf(.05, .42, far), dt * .16); env.ambient_light_color = Color(.42, .52, .60).lerp(Color(.26, .62, .58), far) # your eyes open up: it is enormous out here
	for i in 4:
		if on[i] <= 0.0: continue
		var was: float = on[i]; on[i] = maxf(0.0, on[i] - dt); var q: Dictionary = COVERS[i]; hud.bar["c%d" % i] = ["%s   0:%02d" % [q.name, int(ceilf(on[i]))], on[i] / float(q.t), Color(.45, .85, .75) if on[i] > 10.0 or fmod(on[i], .6) < .35 else Color(1, .35, .2)]
		if was > 4.0 and on[i] <= 4.0 and is_instance_valid(hum[i]): var s: AudioStreamPlayer3D = hum[i].get_meta("s"); var tw: Tween = hum[i].create_tween(); tw.set_parallel(); tw.tween_property(s, "volume_db", -34.0, 4.0); tw.tween_property(s, "pitch_scale", .3, 4.0)
		if on[i] <= 0.0: hud.bar.erase("c%d" % i); hum[i].queue_free(); _masks()
	spun = move_toward(spun, 1.0 if on[0] > 4.0 else 0.0, dt * .35)
	if spun > 0.0: for k in ["fan1", "fan2", "fan3", "fan4"]: (tag(k).find_children("Blades", "MeshInstance3D", true, false)[0] as Node3D).rotation.z += dt * spun * 17.0
	if far > 0.0: # everything down there breathes, very slowly
		for k in 6: var b := 1.0 + .022 * sin(Time.get_ticks_msec() * .00062 + k * 1.1); for n in L.tags.get("far%d" % k, []): n.scale.y = n.scale.x * b
	beat -= dt; var hit := beat <= 0.0; if hit: beat = 1.4
	for i in 3:
		if copy[i] <= 0.0: continue
		copy[i] = maxf(0.0, copy[i] - dt); hud.bar["f%d" % i] = ["COPYING   %d%%" % int(100.0 * (1.0 - copy[i] / COPY)), 1.0 - copy[i] / COPY]
		if Net.client(): continue
		if copy[i] <= 0.0: ev("_got", [i])
	if motor > 0.0:
		motor = maxf(0.0, motor - dt); hud.bar["m"] = ["DOOR MOTOR   %d%%" % int(100.0 * (1.0 - motor / MOTOR)), 1.0 - motor / MOTOR]
		if not Net.client():
			if hit: G.make_noise(clean.global_position + Vector3.UP, 28.0, self)
			if motor <= 0.0: ev("_clean_open")
	if not woken and not Net.client() and cp < 5 and get_tree().get_nodes_in_group("creature").filter(func(c): return c.st == Creature.HUNT).size() >= 4: woken = true; ev("_alarm")
func _alarm() -> void: hud.toast("THEY ARE AWAKE"); Snd.bed("music", "mus_hunt", -6, "Music", .6); hud.say("You", "That's done it."); await wait(28.0); Snd.bed("music", "", 0, "Music"); woken = false

## Behind the observation glass: the first of them anybody sees. It has boots on.
func _first_one() -> void:
	var r := InfectedRig.new(); add_child(r); r.position = Vector3(-20.6, .01, 51.9); r.rotation.y = 1.9; r.dress(1); r.dead = 1.0; r.up = 0.0
	for q in [[Vector3(-20.5, .01, 51.8), 1.7], [Vector3(-19.7, .01, 52.3), .8], [Vector3(-21.4, .01, 51.3), .9]]: FX.decal(q[0], Vector3.UP, q[1], Color(.09, .006, .004, .92), 1e9)
	FX.decal(Vector3(-20.2, 1.2, 53.12), Vector3(0, 0, -1), .6, Color(.12, .01, .006, .8), 1e9); var l := OmniLight3D.new(); l.light_color = Color(.8, 1.0, .85); l.light_energy = .7; l.omni_range = 3.6; add_child(l); l.position = Vector3(-20.6, 2.5, 51.7)
	await until(func(): return over or anyone(func(q): return Vector2(q.global_position.x + 20.6, q.global_position.z - 54.6).length() < 2.4)); if over or not is_inside_tree(): return
	if not Net.client(): say("You", "That isn't one of the blind ones. It's got eyes. It's got [i]boots[/i] on.")
