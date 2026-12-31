class_name Hub
extends LevelBase
## Station Meridian operations centre. Alone or with a squad: friends walk in while you are here, the host
## picks the mission at the chart table, and the hoist leaves once everybody is in the cage.
var hoist: Hoist
var talk := 0
var going := false
var up := false            ## built, so squadmates can be placed in it
var order := -1            ## the mission on the table, -1 until one is accepted

func events() -> Array: return super() + ["_orders", "_depart"]
# talk in here is private: each operator has their own conversations
func say(w: String, t: String, d := 0.0) -> void: hud.say(w, t, d)
func mark(p: Vector3, t: String) -> void: hud.markers = [[p, t]]
func unmark() -> void: hud.markers = []
func welcome() -> void: ev("_orders", [order, int(G.progress.diff)])
func _orders(i: int, d := 0) -> void:
	if Net.client(): if d != Net.diff and up: hud.toast("DIFFICULTY:  %s" % G.DIFF[d].name)
	if Net.client(): Net.diff = d
	var fresh := i >= 0 and i != order and up; order = i; hoist.lever.prompt = ("Deploy to Level %d" % G.MISSIONS[i].level if G.MISSIONS[i].level > 0 else "Take the night cage down") if i >= 0 else "Hoist lever"; _objective(); if fresh and Net.on: hud.toast("MISSION:  %s" % G.MISSIONS[i].title)

func start(_cp: int) -> void:
	var me := clampi(Net.roster.keys().find(Net.me()), 0, 3); var at := peek("hub", "cab%d" % (me + 1)) + Vector3.UP * .05 if Net.on else m0(); setup("hub", at); if OS.is_debug_build() and Net.on: print("CABIN ", me + 1, " at ", at.snapped(Vector3.ONE * .1))
	player.face(at + Vector3(0, 0, -4) if Net.on else m("cmd")); _cabins()
	player.disarm(true); player.collision_mask = 1 | 32; player.god = true; for t in ["dA", "dT", "dC", "dS", "dR"]: SlideDoor.wrap(tag(t))
	Snd.bed("amb", "amb_hub", -9); Snd.bed("music", "", 0, "Music")
	Interact.make(self, m("cmd") + Vector3.UP * 1.25, Vector3(.8, 1.4, .8), "Talk to Commander Vance", _vance); Interact.make(self, m("qm") + Vector3.UP * 1.25, Vector3(.8, 1.4, .8), "Trade salvage with Okafor", _okafor)
	Interact.make(self, m("term"), Vector3(1.9, .5, 1.0), "Mission briefing", _brief); Interact.make(self, m("bench"), Vector3(2.4, .8, .7), "Customise loadout", _bench)
	for i in 4: _cabin_locker(i)
	Interact.make(self, m("med"), Vector3(.7, 1.2, .6), "Med station", func(): Snd.play("heal", -4); hud.toast("VITALS NOMINAL")); Interact.make(self, m("fit") + Vector3.UP * 1.25, Vector3(1.4, 1.5, .8), "Fitting station: upgrades", func(): G.main.show_desk(UpgradeUI.new(), _objective))
	Interact.make(self, m("desk") + Vector3.UP * 1.1, Vector3(2.0, .7, .7), "Trade salvage with Okafor", _okafor)
	Interact.make(self, m("lift") + Vector3(0, 1.2, 0), Vector3(1.0, 1.6, 2.0), "Take the lift to the training wing", func(): _leave("tutorial")).gate = func(): return "" if not Net.on else "Training is for one at a time. Leave the squad first"
	var fl := SpotLight3D.new(); add_child(fl); fl.look_at_from_position(m("fit") + Vector3(-.3, 2.75, 1.5), m("fit") + Vector3(0, 1.0, 0)); fl.light_color = Color(.86, .94, 1); fl.light_energy = 5.0; fl.spot_range = 5.0; fl.spot_angle = 48
	hoist = Hoist.wrap(tag("cage")); hoist.top = 5.95; hoist.lever.hold = .8; hoist.lever.gate = _lever; hoist.lever.action = _deploy; hoist.lever.share("deploy")
	_range(); Clean.apply(self)
	doc(m("logA"), "Duty roster, day 214", "Hoist watch: Mercer.\nSeismic: Lund.\nMedical: [i]vacant since the 3rd[/i]\n\nReminder from Cmdr Vance: the red telephone is not a joke, it does not need a sign on it, and whoever keeps taking the sign down is correct.\n\nThe Maw widened 4 cm overnight. That is normal for a Tuesday.")
	doc(m("logB"), "Letter, unsent", "Ana,\n\nThey asked me to go down with Kilo as their fourth and I said yes before he finished the sentence. You know how I am.\n\nIt is not like a cave. In a cave you can tell the rock doesn't care about you.\n\nWhen the hoist stops there is about a second where everything is quiet, and then something down there goes quiet too. Like it was talking and we walked in.\n\nI will call Sunday.\n\nT.")
	if G.progress.mission2: _teo()
	Net.level_ready(); up = true; Net.sync_mates()
	if not Net.client(): ev("_orders", [int(G.progress.sel) if G.progress.accepted else -1, int(G.progress.diff)])
	if Net.on: _objective(); _invite(); return
	if not G.progress.intro: _intro()
	else: _objective(); if G.progress.mission1: say("Vance", "Good to see you standing. The table's yours when you want it." if G.progress.mission3 else "Good to see you standing. There's a new briefing on the table. Level %d." % G.MISSIONS[G.next()].level)
	
## Four cabins off the crew room. In a squad each operator wakes up in their own, with their name and colour over the door.
var plates := []
func _mine() -> int: return clampi(Net.roster.keys().find(Net.me()), 0, 3) if Net.on else 0
## A locker in every cabin. Yours changes how you look, for you and for everyone who can see you. The others stay shut.
func _cabin_locker(i: int) -> void:
	var it := Interact.make(self, m("locker%d" % (i + 1)) + Vector3(0, 1.1, 0), Vector3(.95, 1.8, .7), "Your locker: change operator", func(): G.main.show_operator(func(): player._dress(); Net.update_card(); _plates(); say("Okafor", "Now I can tell you apart from the others.")))
	it.gate = func(): return "" if i == _mine() else "This locker belongs to %s" % plates[i][0].text if plates[i][0].text != "VACANT" else "Nobody has this cabin. Yours is number %d" % (_mine() + 1)
func _cabins() -> void:
	for i in 4:
		var c := m("cab%d" % (i + 1)); var l := Label3D.new(); l.font = G.font_b; l.font_size = 64; l.pixel_size = .0021; l.outline_size = 0; add_child(l); l.global_position = Vector3(c.x - .1, 2.62, 13.35); l.rotation.y = PI
		var s := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = Vector3(1.27, .035, .02); s.mesh = b; var mt := StandardMaterial3D.new(); mt.emission_enabled = true; s.material_override = mt; add_child(s); s.global_position = Vector3(c.x - .1, 2.35, 13.28)
		var nm := Label3D.new(); nm.font = G.font_b; nm.font_size = 40; nm.pixel_size = .00062; nm.outline_size = 0; nm.modulate = Color(.05, .05, .05); add_child(nm); nm.global_position = Vector3(c.x + .535, 1.50, 16.376); nm.rotation.y = PI; plates.append([l, mt, nm])
	Net.changed.connect(_plates); _plates()
func _plates() -> void:
	if not is_inside_tree(): return
	var ids: Array = Net.roster.keys() if Net.on else [1]
	for i in 4:
		var on_ := i < ids.size(); var a: Dictionary = Appearance.decode(Net.roster[ids[i]].app) if on_ and Net.on else G.appearance; var col := Appearance.accent_colour(a) if on_ else Color(.10, .11, .11); plates[i][0].text = String(a.callsign) if on_ else "VACANT"; plates[i][2].text = plates[i][0].text; plates[i][0].modulate = Color(.9, .9, .86) if on_ else Color(.35, .36, .35); plates[i][1].albedo_color = col; plates[i][1].emission = col; plates[i][1].emission_energy_multiplier = 1.6 if on_ else 0.0

func m0() -> Vector3: return Vector3(-5, .18, 4.4)

func _objective() -> void:
	_goal(); if G.progress.stash.size() > 0: hud.markers = hud.markers + [[m("desk") + Vector3.UP * 1.5, "SELL SALVAGE"]]
func _goal() -> void:
	if Net.on:
		if order < 0 and Net.host: hud.objective("Choose a mission", "Read the briefing at the chart table."); hud.markers = [[m("term") + Vector3.UP * .5, "BRIEFING"]]
		elif order < 0: hud.objective("Stand by", "%s is choosing the mission at the chart table.\nThe armoury is through the west door. Your locker is in your cabin." % Net.roster.get(1, {}).get("name", "The host")); hud.markers = [[m("bench") + Vector3.UP * .8, "ARMOURY"]]
		else: hud.objective("%s   (Level %d)" % [G.MISSIONS[order].title, G.MISSIONS[order].level], "Check your loadout in the armoury.\nWhen everyone is in the cage, pull the lever."); hud.markers = [[m("bench") + Vector3.UP * .8, "ARMOURY"], [m("hoist") + Vector3.UP * 2.2, "HOIST"]]
		return
	if not G.progress.tutorial and not G.progress.accepted: hud.objective("Report in", "Speak to Commander Vance.\nThen take the lift in the training wing."); hud.markers = [[m("cmd") + Vector3.UP * 2.1, "VANCE"]]
	elif not G.progress.accepted: hud.objective("Mission briefing", "Read the briefing at the chart table."); hud.markers = [[m("term") + Vector3.UP * .5, "BRIEFING"]]
	else: hud.objective("Deploy: Level %d" % G.MISSIONS[G.progress.sel].level, "Check your loadout in the armoury. Your locker is in cabin 1.\nPull the lever in the hoist when ready."); hud.markers = [[m("bench") + Vector3.UP * .8, "ARMOURY"], [m("hoist") + Vector3.UP * 2.2, "HOIST"]]

func _intro() -> void:
	G.progress.intro = true; G.save(); await wait(1.5); hud.card("[right][b]STATION MERIDIAN[/b]\n78.4 N  /  surface -31 C\nDay 77 of the breach[/right]"); say("Vance", "You're the replacement. Good. Come down here where I can see you."); _objective(); await wait(7); hud.card("")

func _vance() -> void:
	hud.clear_say()
	if not G.progress.tutorial and not Net.on:
		say("Vance", "Eleven weeks ago the ice opened under us. Oslo says it took a drilling platform with it. We've been going down through the old mine after it ever since."); say("Vance", "The things that live in there are blind. They don't need eyes. They heard you put your boots on this morning."); say("Vance", "Training wing is through the east door. Take the lift, do it properly. If you already know which end of a rope is which, the briefing is on the chart table."); mark(m("lift") + Vector3.UP * 1.6, "TRAINING"); hud.objective("Training", "Take the lift behind the east door.")
	elif not G.progress.accepted: say("Vance", "You passed. Lund says you flinched at the glass, but everyone flinches at the glass."); say("Vance", "Chart table. Read all of it. Twice."); _objective()
	elif not G.progress.mission1: say("Vance", ["Kilo were careful people. Think about that on the way down.", "If the radio starts screaming, that's the rock. If it stops, that's something else.", "Eighteen kilos of recorder. You carry it with both hands, so clear the way back first."][talk % 3]); talk += 1
	elif not G.progress.mission2: say("Vance", "We've played the recorder back four times. The tremors aren't random. They're a rhythm."); say("Vance", ["And now something at seven-eighty is tapping it back to us. Three, three, two.", "Lund wants me to say it's the pipes. I'd like you to go and tell me it's the pipes."][talk % 2]); talk += 1
	elif not G.progress.mission3: say("Vance", ["The boy hasn't slept. He says the drill at nine-thirty broke into something, and I believe him.", "The tremors are coming up from under that drill. Once a minute. You could set a watch by it."][talk % 2]); talk += 1
	elif not G.progress.mission4:
		if G.progress.breach == "sealed": say("Vance", "You closed it. I've written it up as the right decision. I would have written the other one up the same way.")
		else: say("Vance", "Your transponder landed, and then something picked it up. It has been standing still at one thousand and forty metres ever since.")
		say("Vance", "Here is what I can't write up. There is a floor below that drill, with its lights on, and it isn't on any drawing I was given. Go and see who pays the bill.")
	else: say("Vance", ["I was sent here to find a drilling platform. I had a photograph of it. I've looked at that photograph every night, and last night I found the join.", "Forty-one people, and we've been handing out their dinner bell as a distress signal.", "There's a name in that file. Harrow Group. They don't dig, and they don't do rescue. Sleep with your boots on."][talk % 3]); talk += 1

## The letter in the ready room was his.
func _teo() -> void:
	var o := OperatorModel.create(Survivor.LOOK, "folded"); o.dirt = .1; add_child(o); o.global_position = m("med") + Vector3(0, -m("med").y + .02, 0); var c := _clear_spot(o.global_position); o.global_position = c; var d := Vector3(0, 0, 0) - c; o.rotation.y = atan2(d.x, d.z)
	Interact.make(self, c + Vector3.UP * 1.25, Vector3(.8, 1.4, .8), "Talk to Teo", func(): hud.clear_say(); say("Teo", ["You came down. Nobody comes down.", "I found my letter where I left it. I'm going to change the ending.", "Don't let anyone tap on anything. Please.", "It learned the signal off me. I think about that. I think about what else I taught it." if not G.progress.mission4 else "So it didn't learn it off me. They already knew it. I was ringing for them, five days, with my own hands."][talk % 4]); talk += 1)

func _clear_spot(p: Vector3) -> Vector3: ## somewhere to stand near the med station, out of the furniture
	for r in [.9, 1.2, 1.6, 2.0]:
		for a in 12: var q: Vector3 = p + Vector3(cos(a * .52), 0, sin(a * .52)) * float(r); var f := player._floor_at(q, .6, .8); if f and player._fits(f.position + Vector3.UP * .02, 1.6): return f.position
	return p

func _okafor() -> void:
	hud.clear_say(); G.main.show_desk(TradeUI.new(), func(): _objective(); say("Okafor", ["Suppressor if you want to be quiet, shotgun if you've stopped caring.", "Take the rebreather. I don't care how good your lungs are.", "Weight is noise. Noise is teeth. Pack like you mean it."][talk % 3]); talk += 1)

func _brief() -> void:
	if Net.client():
		if order < 0: hud.toast("%s PICKS THE MISSION" % Net.roster.get(1, {}).get("name", "THE HOST"))
		else: G.main.show_brief(Callable(), order)
		return
	G.main.show_brief(func(): G.progress.accepted = true; G.save(); ev("_orders", [int(G.progress.sel), int(G.progress.diff)]); say("Vance", "Okafor will sort your kit out. Hoist is through the north door."))

## Host: how friends get in, shown until the first of them does.
func _invite() -> void:
	if not Net.host: return
	var l := ""
	for a in Net.addresses(): l += "\n[b]%s[/b]   %s" % [a[0], a[1]]
	hud.card("[b][font_size=30]YOUR SQUAD CAN JOIN NOW[/font_size][/b]\nThey pick PLAY, MULTIPLAYER and type:%s\n\n%s opens the menu, where you can copy it." % [l, G.key("pause")]); await until(func(): return Net.roster.size() > 1); hud.card("")

func _lever() -> String:
	if order < 0: return "No mission yet. Check the briefing table"
	if not Net.on: return ""
	var inn := Net.squad().filter(func(q): return hoist.inside(q.global_position)).size()
	return "" if inn >= Net.roster.size() else "Waiting for the squad: %d of %d in the cage" % [inn, Net.roster.size()]

func _bench() -> void: G.main.show_loadout(func(): Net.update_card(); _objective())

func _leave(w: String) -> void:
	if going: return
	going = true; player.frozen = true; Snd.play("lever", -3); hud.fade_out(1.0); await wait(1.2); G.main.go(w)

func _deploy() -> void: if not going and _lever() == "": ev("_depart")
func _depart() -> void:
	if going: return
	going = true; unmark(); hoist.lever.enabled = false; hoist.gate(false); player.riding = true; player.collision_mask = 0; say("Vance", ["Hoist two, you are cleared to descend. Bring them home, or bring me the box.", "Hoist two, cleared to descend. If it's a person, bring them. If it isn't, don't.", "Hoist two, cleared to descend. Look, decide, and come back and tell me.", "Hoist two, cleared to descend. Quietly, please. All of you."][order]); if G.progress.sold == 0: say("Okafor", "And if you see samples, spare parts, tapes: carry out what you can. I pay."); await wait(2.2); hoist.travel(-14, 2.4); await wait(3.2); hud.fade_out(1.6); await wait(2.0); Deep.carry = {}; if not Net.client(): Salvage.fresh()
	if not Net.on: G.main.go(G.MISSIONS[order].id)
	elif Net.host: Net.begin(G.MISSIONS[order].id, 0)

# ---- the firing range: whatever you carry works in here, and never runs out
var hot := false
func in_range(p: Vector3) -> bool: return p.x < -16.95 and p.z > -1.7 and p.z < 6.1
func _range() -> void:
	for q in [[-27.0, 4.8, Creature.RUNT, 0.0], [-31.0, 2.6, Creature.ADULT, 0.0], [-36.0, .4, Creature.ADULT, 0.0], [-34.0, 1.6, Creature.RUNT, 4.0], [-40.0, 3.8, Creature.ADULT, 0.0], [-44.0, -.6, Creature.MATRIARCH, 0.0]]: RangeTarget.make(Vector3(q[0], 0, q[1]), q[2], q[3])
	for q in [["marksman", 1.775, -1.45, 1, -.12], ["lmg", 1.39, -1.44, 1, -.08], ["smg", 1.00, -1.45, 1, 0.0], ["carbine", 1.775, 5.85, -1, .06], ["shotgun", 1.39, 5.84, -1, .06]]:
		var g := WeaponModel.create(q[0], G.DEFAULT.att[q[0]]); add_child(g); g.global_position = Vector3(-18.2 - float(q[4]) * q[3], q[1], q[2]); g.rotation.y = PI / 2 * q[3]
		Interact.make(self, Vector3(-18.2, q[1] - .02, q[2]), Vector3(1.1, .30, .35), "Try the " + G.WEAPONS[q[0]].name, _try.bind(q[0]))
	Interact.make(self, m("ammo") + Vector3.UP * .1, Vector3(.9, .55, .7), "Fill every magazine", func(): Snd.play("mag_in"); hud.toast("FULL LOAD"); for w in player.ammo: player.ammo[w] = G.WEAPONS[w].mag; player.hud.dirty = true)
	Interact.make(self, Vector3(-18.2, .92, 5.8), Vector3(1.1, .28, .35), "Try the Miner's Pick", _try.bind("axe"))
	for q in [["fireaxe", 1.775, -.14], ["machete", 1.39, .10], ["wrench", 1.00, .06]]: # on three planks, left of the guns
		var g := WeaponModel.create(q[0], {}); add_child(g); g.global_position = Vector3(-19.80 + q[2], q[1], -1.47); g.rotation.y = PI / 2; var pl := MeshInstance3D.new(); var bx := BoxMesh.new(); bx.size = Vector3(1.0, .11, .07); pl.mesh = bx; pl.material_override = load("res://materials/wood.tres"); add_child(pl); pl.global_position = Vector3(-19.98, q[1], -1.56); Interact.make(self, Vector3(-19.98, q[1] - .02, -1.45), Vector3(.9, .24, .35), "Try the " + G.WEAPONS[q[0]].name, _try.bind(q[0]))

func _try(w: String) -> void: ## in here only: your own loadout is not touched
	var l: Dictionary = G.loadout.duplicate(true)
	if w == "axe": l.axe = true
	elif w in G.SIDES: l.side = w
	else: l.primary = w
	player.equip(l); player.disarm(false); if w == "axe" or w in G.SIDES: player.select(player.slots.find(w))
	Snd.play("pickup"); hud.toast(G.WEAPONS[w].name.to_upper())

func _hot(on: bool) -> void:
	hot = on; player.equip(G.loadout); player.disarm(not on); if on: hud.card("[b][font_size=30]FIRING RANGE[/font_size][/b]\nEvery weapon is on the walls. Ammunition is free.\nEach target takes as much as the real thing. Bull and head count more.\n\n[b]1 2 3[/b] weapons    [b]4[/b] frag    [b]5[/b] mine\nBuy what you like at the bench in the armoury.")
	else: hud.card("")

func _physics_process(_d: float) -> void:
	if player == null: return
	if not going and in_range(player.global_position) != hot: _hot(not hot)
	if hot:
		if player.no_weapons: player.disarm(false) # back from a menu
		for g in ["mags_c", "mags_s", "mags_m", "belt", "shells", "mags_p", "frag", "mine", "noisemaker", "flare", "chem"]: player.inv[g] = maxi(3, int(player.inv.get(g, 0)))
	if player.global_position.y < -9.0 and not going: player.global_position = m0()
