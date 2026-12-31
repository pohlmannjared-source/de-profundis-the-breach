class_name Camp
extends Hub
## The army camp at the head of the shaft. Alone or with a squad: friends walk in while you are here,
## the host takes the orders at the command tent, and the cage leaves once everybody is in it.
var mats := {}
var lockers_i := []

func start(_cp: int) -> void:
	var me := clampi(Net.roster.keys().find(Net.me()), 0, 3); var at: Vector3 = (peek("hub", "cab%d" % (me + 1)) if Net.on else peek("hub", "start")) + Vector3.UP * .05
	setup("hub", at); mats = Town.dress(self, get_node("Shell"), "hub"); _night()
	player.face(m("hoist") + Vector3.UP * 2.0)
	player.disarm(true); player.collision_mask = 1 | 32; player.god = true
	Snd.bed("amb", "amb_hub", -12); Snd.bed("wind", "wind", -14); Snd.bed("music", "", 0, "Music")
	Interact.make(self, m("cmd") + Vector3.UP * 1.25, Vector3(.8, 1.4, .8), "Talk to Captain Rusk", _vance)
	Interact.make(self, m("qm") + Vector3.UP * 1.25, Vector3(.8, 1.4, .8), "See Sergeant Okafor, quartermaster", _okafor); Interact.make(self, m("desk") + Vector3.UP * 1.0, Vector3(.9, .8, 1.8), "Buy and fit kit", _okafor)
	Interact.make(self, m("term"), Vector3(1.4, .6, 2.2), "Read the orders", _brief); Interact.make(self, m("bench"), Vector3(.8, 1.0, 2.4), "Customise loadout", _bench)
	for i in 4: _footlocker(i)
	Interact.make(self, m("med"), Vector3(.7, 1.2, .9), "Med station", func(): Snd.play("heal", -4); hud.toast("VITALS NOMINAL"))
	Interact.make(self, m("fit") + Vector3.UP * 1.1, Vector3(1.0, 1.5, 1.4), "Fitting station: upgrades", func(): G.main.show_desk(UpgradeUI.new(), _objective))
	Interact.make(self, m("height"), Vector3(.5, .9, .3), "Look at the height post", _height)
	hoist = Hoist.wrap(tag("cage")); hoist.top = 10.6; hoist.lever.hold = .8; hoist.lever.gate = _lever; hoist.lever.action = _deploy; hoist.lever.share("deploy")
	Net.level_ready(); up = true; Net.sync_mates()
	if not Net.client(): ev("_orders", [int(G.progress.sel) if G.progress.accepted else -1, int(G.progress.diff)])
	if Net.on: _objective(); _invite(); return
	if not G.progress.intro: _intro()
	else:
		_objective()
		if G.progress.mission2 and G.progress.pruitt == "left": say("Radio", "... thirty-one ... present ...")
		elif G.progress.mission2: say("Captain Rusk", "Back on your feet. Good. The next order is still being written.")

func _night() -> void:
	env.background_color = Color(.006, .009, .016); env.ambient_light_color = Color(.36, .46, .66); env.ambient_light_energy = .55; env.tonemap_exposure = 1.5; env.volumetric_fog_density = .009; env.fog_enabled = false
	var moon := DirectionalLight3D.new(); moon.rotation = Vector3(-.75, -.6, 0); moon.light_color = Color(.55, .66, .95); moon.light_energy = .65; moon.shadow_enabled = true; add_child(moon)
	L.set_group("always", true)

func _footlocker(i: int) -> void:
	var it := Interact.make(self, m("locker%d" % (i + 1)) + Vector3(0, .45, 0), Vector3(.9, .6, .5), "Your footlocker: change kit", func(): G.main.show_operator(func(): player._dress(); Net.update_card()))
	var mine := func(): return clampi(Net.roster.keys().find(Net.me()), 0, 3) if Net.on else 0
	it.gate = func(): return "" if i == mine.call() else "Not yours. Yours is number %d from the left" % (mine.call() + 1)
	var l := Label3D.new(); l.font = G.font_b; l.font_size = 48; l.pixel_size = .0016; l.outline_size = 0; l.modulate = Color(.75, .74, .66); l.text = str(i + 1); add_child(l); l.global_position = m("locker%d" % (i + 1)) + Vector3(0, .30, -.23); l.rotation.y = PI

func _height() -> void:
	hud.clear_say(); hud.say("You", "Every one of us is measured before going down. Every one of us again coming up." if not G.progress.mission1 else "My number. This morning's mark, and a new one a finger's width above it.")

func _physics_process(_d: float) -> void:
	if player and player.global_position.y < -9.0 and not going: player.global_position = m("start")

func _goal() -> void:
	if Net.on:
		if order < 0 and Net.host: hud.objective("Take your orders", "Read them in the command tent."); hud.markers = [[m("term") + Vector3.UP * .6, "ORDERS"]]
		elif order < 0: hud.objective("Stand by", "%s is taking the orders.\nThe armoury is across the yard. Your footlocker is in the barracks tent." % Net.roster.get(1, {}).get("name", "The host")); hud.markers = [[m("bench") + Vector3.UP * .6, "ARMOURY"]]
		else: hud.objective("Deploy: %s" % G.MISSIONS[order].title, "Check your loadout in the armoury.\nWhen everyone is in the cage, pull the lever."); hud.markers = [[m("bench") + Vector3.UP * .6, "ARMOURY"], [m("hoist") + Vector3.UP * 3.0, "CAGE"]]
		return
	if not G.progress.accepted: hud.objective("Take your orders", "Read them in the command tent." + ("" if G.progress.drill or G.progress.mission1 else "\nBasic training is listed there too.")); hud.markers = [[m("term") + Vector3.UP * .6, "ORDERS"]]
	else: hud.objective("Deploy: %s" % G.MISSIONS[G.progress.sel].title, "Check your loadout in the armoury.\nPull the lever in the cage when ready."); hud.markers = [[m("bench") + Vector3.UP * .6, "ARMOURY"], [m("hoist") + Vector3.UP * 3.0, "CAGE"]]

func _intro() -> void:
	G.progress.intro = true; G.save(); await wait(1.5); hud.card("[right][b]4TH PENAL COMPANY[/b]\nSHAFT HEAD CAMP\n02:10[/right]"); say("Captain Rusk", "Convict %d. You have traded a cell for that shaft. Command tent, on your left." % G.appearance.number); _objective(); await wait(7); hud.card("")

func _vance() -> void:
	hud.clear_say()
	if not G.progress.accepted: say("Captain Rusk", "Orders are on the table. Read all of them."); _objective()
	elif not G.progress.mission1: say("Captain Rusk", ["The army knows more than it has told me. It has told me enough to keep me up here.", "Eight men made camp down there. I want their lamps on.", "If you hear your number, you answer to nobody but me."][talk % 3]); talk += 1
	elif G.progress.mission2: say("Captain Rusk", [["It was gas. Say it with me.", "Thirty-one is off the roll. That's the end of it."], ["You left him awake. Every morning he answers, and every morning I have to pretend the radio's faulty.", "It was gas. Gas doesn't say 'present'."]][int(G.progress.pruitt == "left")][talk % 2]); talk += 1
	else: say("Captain Rusk", ["No bodies. I'll write that up, and someone above me will not be surprised.", "You've been looking north all morning. Stop it."][talk % 2]); talk += 1

func _okafor() -> void:
	hud.clear_say(); say("Okafor", ["Army property. Bring it back.", "A wrench breaks an arm. That is what it's for down there.", "Spend your pay. You can't take it home for nine more years."][talk % 3]); talk += 1
	G.main.show_loadout(func(): Net.update_card(); _objective())

func _brief() -> void:
	if Net.client():
		if order < 0: hud.toast("%s TAKES THE ORDERS" % Net.roster.get(1, {}).get("name", "THE HOST"))
		else: G.main.show_brief(Callable(), order)
		return
	G.main.show_brief(func(): G.progress.accepted = true; G.save(); ev("_orders", [int(G.progress.sel), int(G.progress.diff)]); say("Captain Rusk", "Draw your kit. The cage is at the north end."))

func _depart() -> void:
	if going: return
	going = true; unmark(); hoist.lever.enabled = false; hoist.gate(false); player.riding = true; player.collision_mask = 0; say("Captain Rusk", "Cage is going down. Stay together and count yourselves."); await wait(2.2); hoist.travel(-14, 2.4); await wait(3.6); hud.fade_out(1.6); await wait(2.0); Deep.carry = {}
	if not Net.client(): Salvage.fresh()
	if not Net.on: G.main.go(G.MISSIONS[order].id)
	elif Net.host: Net.begin(G.MISSIONS[order].id, 0)
