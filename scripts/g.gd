extends Node
## Global state: settings, save data, loadout, the noise bus and small helpers.

signal noise(pos: Vector3, radius: float, src: Node)
signal settings_changed

const SAVE := "user://de_profundis.json"
const CAP := 34.0  ## kg a single operator can carry

const WEAPONS := {
	"carbine": {name="DP-5 Carbine", desc="5.56 automatic. Accurate and controllable. Unsuppressed, every shot tells the whole level where you are.", kg=3.6, dmg=34.0, rpm=640.0, mag=30, pellets=1, spread=.55, recoil=1.0, noise=62.0, auto=true, reload=2.3, snd="carbine", ammo="mags_c", ammo_name="mags"},
	"shotgun": {name="BR-12 Breacher", desc="12-gauge pump. Stops anything in a tunnel, once. Loads one shell at a time.", kg=3.9, dmg=17.0, rpm=72.0, mag=6, pellets=9, spread=3.0, recoil=3.0, noise=75.0, auto=false, reload=.62, snd="shotgun", ammo="shells", ammo_name="shells"},
	"smg": {name="WSP-9 Hush", desc="9 mm with a silencer built in. Quiet, light and very fast. Shreds runts. An adult needs half a magazine.", kg=2.6, dmg=19.0, rpm=900.0, mag=40, pellets=1, spread=1.0, recoil=.50, noise=13.0, auto=true, reload=1.9, snd="smg", ammo="mags_s", ammo_name="mags", quiet=true},
	"marksman": {name="MR-9 Longwall", desc="7.62 semi-automatic, ten rounds. One to the head drops an adult, five put down a matriarch. There is nobody on the level who does not hear it.", kg=5.2, dmg=95.0, rpm=150.0, mag=10, pellets=1, spread=.22, recoil=3.2, noise=90.0, auto=false, reload=2.7, snd="marksman", ammo="mags_m", ammo_name="mags"},
	"lmg": {name="HG-60 Anvil", desc="Belt-fed 7.62, a hundred rounds. For holding one place against everything. You will leave something else behind to carry it, and the roof feels every round.", kg=9.8, dmg=30.0, rpm=620.0, mag=100, pellets=1, spread=1.7, recoil=1.15, noise=80.0, auto=true, reload=6.0, snd="lmg", ammo="belt", ammo_name="boxes"},
	"axe": {name="Miner's Pick", desc="Kills anything asleep with one silent blow, bar the matriarch. Awake, an adult takes two, and a miss leaves you wide open.", kg=3.1, melee=true, mag=1, ammo="", ammo_name=""},
	"shield": {name="Breacher Shield", desc="Ballistic shield with one torch. Raise it and nothing gets through the front. You fight with the sidearm.", kg=8.2},
	"pistol": {name="SP-9 Tact", desc="9 mm sidearm. The only gun you can use on a rope or with your hands full.", kg=.9, dmg=27.0, rpm=380.0, mag=15, pellets=1, spread=.8, recoil=.8, noise=46.0, auto=false, reload=1.7, snd="pistol", ammo="mags_p", ammo_name="mags"},
}
const PRIMARIES := ["carbine", "smg", "marksman", "lmg", "shotgun", "shield"]
const ATTACH := {
	"optic": [["none", "Iron sights", 0.0], ["reddot", "Red dot", .15], ["scope", "3x scope", .35]],
	"muzzle": [["none", "Bare muzzle", 0.0], ["suppressor", "Suppressor", .45]],
	"under": [["none", "None", 0.0], ["foregrip", "Vertical grip", .12]],
	"light": [["none", "Helmet torch only", 0.0], ["light", "Weapon light", .18]],
}
const ALLOWED := {"carbine": ["optic", "muzzle", "under", "light"], "shotgun": ["optic", "light"], "pistol": ["muzzle", "light"], "smg": ["optic", "light"], "marksman": ["optic", "light"], "lmg": ["optic", "light"], "axe": [], "shield": []}
const GEAR := {
	"mags_c": ["Carbine magazine", .48, 8], "mags_s": ["SMG magazine", .36, 9], "mags_m": ["Marksman magazine", .46, 9], "belt": ["Belt box, 100 rounds", 2.7, 4], "shells": ["12-gauge shells x4", .20, 9], "mags_p": ["Pistol magazine", .25, 6], "medkit": ["Trauma kit", .9, 4], "flare": ["Flare", .22, 6],
	"chem": ["Chem-light", .04, 10], "noisemaker": ["Noisemaker", .35, 4], "charge": ["Breaching charge", 1.6, 2], "battery": ["Battery", .3, 4], "frag": ["Frag grenade", .42, 4], "mine": ["Shock mine", 1.1, 3], }
## What Okafor charges. Anything not on this list is standard issue.
const PRICE := {"shotgun": 600, "smg": 900, "shield": 800, "marksman": 1500, "lmg": 2200, "axe": 500, "scope": 450, "suppressor": 700, "foregrip": 250, "plates": 1200, "frag": 500, "mine": 650}
## Work done at the fitting station, one price per step.
const UPGRADES := {
	"health": {name = "Conditioning", what = "Maximum health", cost = [400, 900, 1600], now = ["100", "115", "130", "150"], text = "Altitude, cold water and somebody shouting. You can lose more before you go down."},
	"regen": {name = "Clotting agent", what = "Slow recovery out of combat", cost = [700, 1400, 2400], now = ["None", "Up to half health", "Up to three quarters", "All the way"], text = "Ten seconds after the last hit, wounds begin to close on their own. Trauma kits are still faster."},
	"carry": {name = "Load frame", what = "Salvage space and weight limit", cost = [400, 900, 1700], now = ["5 slots, 34 kg", "7 slots, 37 kg", "9 slots, 40 kg", "11 slots, 43 kg"], text = "A frame that puts the weight on your hips. More room for salvage, and more kit before you are too heavy."},
	"revive": {name = "Second wind", what = "Get yourself back up", cost = [1500], now = ["No", "Once per descent"], text = "An injector wired to a pulse monitor. Once each trip down, hold the interact key and get up again. Works alone and in a squad."},
	"loot": {name = "Looter", what = "Extra ammunition found", cost = [400, 900, 1500], now = ["None", "1 box in 3 has one more", "2 boxes in 3 have one more", "Every box has one more"], text = "Pockets, false bottoms, the box behind the box. You learn where people hide things."},
}
static func fits(g: String, primary: String) -> bool: ## is this ammunition for the gun being carried (or not ammunition at all)?
	return g == "mags_p" or g not in ["mags_c", "mags_s", "mags_m", "belt", "shells"] or WEAPONS[primary].get("ammo", "") == g
const ARMOUR := [["None", 0.0, 0.0], ["Plate carrier", 6.5, .30], ["Heavy plates", 11.0, .50]]
const TOGGLES := {"nvg": ["Night vision", .7], "rebreather": ["Rebreather", 2.4], "axe": ["Miner's pick", 3.1]}
const DEFAULT := {"primary": "carbine", "att": {"carbine": {"optic": "reddot", "muzzle": "none", "under": "none", "light": "light"}, "shotgun": {"optic": "none", "light": "light"}, "pistol": {"muzzle": "none", "light": "light"}, "smg": {"optic": "reddot", "light": "light"}, "marksman": {"optic": "scope", "light": "light"}, "lmg": {"optic": "none", "light": "light"}, "axe": {}, "shield": {}},
	"gear": {"mags_c": 4, "mags_s": 5, "mags_m": 4, "belt": 1, "shells": 5, "mags_p": 2, "medkit": 2, "flare": 2, "chem": 4, "noisemaker": 2, "charge": 1, "battery": 1, "frag": 0, "mine": 0}, "armour": 1, "nvg": true, "rebreather": true, "axe": false}

## The story so far, chosen at the chart table in the operations centre.
const MISSIONS := [
	{"id": "mission1", "title": "DEAD AIR", "level": 640, "tasks": ["Restore power at Generator Hall 2", "Get through Bulkhead 04", "Find Kilo's camp", "Go down their rope and recover the recorder", "Get back to the hoist"],
		"text": "Survey Kilo went down to Level 640 nineteen days ago to put a seismic recorder in the floor of the old drill chamber. Four people. Their last transmission was eleven seconds long and nobody was speaking.\n\n[b]Get the recorder.[/b] It weighs eighteen kilos and it knows what the ground was doing when they stopped talking.", "haz": "Total darkness, dead air, methane. Hostile fauna: [b]blind[/b], hunts by sound."},
	{"id": "mission2", "title": "BLACK WATER", "level": 780, "tasks": ["Drain a way through with the sluice gates", "Follow the tapping to Relay 7", "Bring back whoever is making it"],
		"text": "There is tapping on the pipes at Level 780. Three, three, two. It started the night Kilo went quiet, and it has not stopped to sleep.\n\nThe pumping station down there is under water. Three sluice gates still work by hand. [b]Each one opens a road and drowns another.[/b]", "haz": "Deep, freezing water. Get dry by a heater. [b]Sound carries twice as far through water[/b], for you and for them. Rebreather strongly advised."},
	{"id": "mission3", "title": "LOAD-BEARING", "level": 930, "tasks": ["Carry the hydraulic jacks to three failing supports", "Brace all three to release the interlock", "Find what the drill broke into", "Decide what to do about it"],
		"text": "Level 930 is a mine held up by three steel frames, and all three are giving way. The door to the drill face will not open until they are braced.\n\nEvery shot you fire goes into the roof. [b]The ground shakes about once a minute. While it does, they are as deaf as you are.[/b] That is when you make your noise.", "haz": "Rockfall: watch for dust before the stone. Detonators may still be in the magazine off the east hall."},
	{"id": "mission4", "title": "THE QUIET FLOOR", "level": 1040, "tasks": ["Get in through reception without waking anybody", "Copy three research files", "Open the last door: its motor is loud, so cover it"],
		"text": "The mine is supposed to end at 930. Mercer has found a stop on the hoist a hundred and ten metres below that. It is on nobody's drawings, and it has been drawing power every day for eleven weeks.\n\nSomebody built a whole floor down there. [b]Nobody has answered the telephone.[/b] Find out who they were and what they were doing, and bring back the paperwork.", "haz": "Dozens asleep, wall to wall. [b]A single shot will wake the floor.[/b] They sleep through steady noise and wake for sudden noise. Bring a suppressor, and don't use it."}]
static func depth(level: String) -> int:
	for q in MISSIONS: if q.id == level: return q.level
	return 0
func next() -> int: ## first mission not done yet
	for i in MISSIONS.size(): if not progress[MISSIONS[i].id]: return i
	return MISSIONS.size() - 1

var appearance: Dictionary = Appearance.DEFAULT.duplicate()
var loadout: Dictionary = DEFAULT.duplicate(true)
## How hard they are on you. The first row is the game as it always was.
## hp, dmg, hear, run: the creatures. more: extra bodies. ammo: magazines in a box. pay: what the salvage is worth.
const DIFF := [
	{"name": "EASY", "hp": 1.0, "dmg": 1.0, "hear": 1.0, "run": 1.0, "more": 0.0, "ammo": 2, "pay": 1.0, "text": "The standard descent. They are dangerous, but they give you room to make a mistake."},
	{"name": "NORMAL", "hp": 1.2, "dmg": 1.25, "hear": 1.12, "run": 1.04, "more": .34, "ammo": 2, "pay": 1.25, "text": "Tougher, sharper ears, and larger packs. Salvage is worth a quarter more."},
	{"name": "HARD", "hp": 1.45, "dmg": 1.6, "hear": 1.28, "run": 1.08, "more": .67, "ammo": 1, "pay": 1.6, "text": "They hit hard and there are many. Ammunition boxes hold half. Salvage is worth 60% more."},
	{"name": "NIGHTMARE", "hp": 1.8, "dmg": 2.2, "hear": 1.45, "run": 1.13, "more": 1.0, "ammo": 1, "pay": 2.2, "text": "Three or four hits and you are dead. They hear nearly everything. Salvage is worth more than double."}]
func diff_n() -> int: return clampi(Net.diff if Net.client() else int(progress.diff), 0, DIFF.size() - 1) ## the host decides for the squad
func dif() -> Dictionary: return DIFF[diff_n()] if level is Mission else DIFF[0]
var progress := {"tutorial": false, "diff": 0, "accepted": false, "mission1": false, "mission2": false, "mission3": false, "mission4": false, "sel": 0, "breach": "", "deepest": 0, "runs": 0, "intro": false, "econ": true, "cash": 0, "owned": [], "stash": [], "sold": 0, "up": {"health": 0, "regen": 0, "carry": 0, "revive": 0, "loot": 0}}
var settings := {"sens": 1.0, "fov": 78.0, "master": .9, "sfx": 1.0, "music": .8, "gfx": 2, "scale": 1.0, "fullscreen": true, "vsync": true, "invert": false, "subs": true, "bright": 1.0}
var player: Node = null
var level: Node = null
var main: Node = null
var font: Font
var font_b: Font
var mono: Font

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	font = load("res://assets/fonts/BarlowCondensed-Medium.ttf"); font_b = load("res://assets/fonts/BarlowCondensed-SemiBold.ttf"); mono = load("res://assets/fonts/ShareTechMono-Regular.ttf")
	_binds(); load_save()

func _binds() -> void:
	var k := {"fwd": KEY_W, "back": KEY_S, "left": KEY_A, "right": KEY_D, "sprint": KEY_SHIFT, "crouch": KEY_CTRL, "crouch_t": KEY_C, "jump": KEY_SPACE, "lean_l": KEY_Q, "lean_r": KEY_E, "use": KEY_F, "torch": KEY_T, "nvg": KEY_N, "reload": KEY_R,
		"melee": KEY_V, "drop": KEY_K, "w1": KEY_1, "w2": KEY_2, "w3": KEY_3, "frag": KEY_4, "mine": KEY_5, "medkit": KEY_H, "mask": KEY_B, "noisemaker": KEY_G, "flare": KEY_X, "chem": KEY_Z, "battery": KEY_J, "pause": KEY_ESCAPE, "info": KEY_TAB}
	for n in k:
		if InputMap.has_action(n): continue
		InputMap.add_action(n); var e := InputEventKey.new(); e.physical_keycode = k[n]; InputMap.action_add_event(n, e)
	for m in {"fire": MOUSE_BUTTON_LEFT, "aim": MOUSE_BUTTON_RIGHT}:
		InputMap.add_action(m); var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT if m == "fire" else MOUSE_BUTTON_RIGHT; InputMap.action_add_event(m, e)
	for ax in [["left", JOY_AXIS_LEFT_X, -1.0], ["right", JOY_AXIS_LEFT_X, 1.0], ["fwd", JOY_AXIS_LEFT_Y, -1.0], ["back", JOY_AXIS_LEFT_Y, 1.0]]:
		var e := InputEventJoypadMotion.new(); e.axis = ax[1]; e.axis_value = ax[2]; InputMap.action_add_event(ax[0], e)
	var pad := {"fire": ["a", JOY_AXIS_TRIGGER_RIGHT], "aim": ["a", JOY_AXIS_TRIGGER_LEFT], "use": ["b", JOY_BUTTON_X], "reload": ["b", JOY_BUTTON_B], "jump": ["b", JOY_BUTTON_A], "crouch_t": ["b", JOY_BUTTON_RIGHT_STICK], "sprint": ["b", JOY_BUTTON_LEFT_STICK], "w1": ["b", JOY_BUTTON_Y], "torch": ["b", JOY_BUTTON_DPAD_UP], "nvg": ["b", JOY_BUTTON_DPAD_DOWN], "medkit": ["b", JOY_BUTTON_DPAD_LEFT], "mask": ["b", JOY_BUTTON_DPAD_RIGHT], "lean_l": ["b", JOY_BUTTON_LEFT_SHOULDER], "lean_r": ["b", JOY_BUTTON_RIGHT_SHOULDER], "pause": ["b", JOY_BUTTON_START]}
	for n in pad:
		if pad[n][0] == "b": var e := InputEventJoypadButton.new(); e.button_index = pad[n][1]; InputMap.action_add_event(n, e)
		else: var e := InputEventJoypadMotion.new(); e.axis = pad[n][1]; e.axis_value = 1.0; InputMap.action_add_event(n, e)

func key(a: String) -> String:
	for e in InputMap.action_get_events(a):
		if e is InputEventKey: return OS.get_keycode_string(e.physical_keycode).to_upper()
		if e is InputEventMouseButton: return "LMB" if e.button_index == 1 else "RMB"
	return "?"

func make_noise(pos: Vector3, radius: float, src: Node = null) -> void:
	if Net.client(): # only the host's creatures listen; send on what this operator does and nothing else
		if src == player and not Net.echo: Net.noise(pos, radius)
		if src != player: return
	noise.emit(pos, radius, src)

# ---- money, and what it buys
func up(k: String) -> int: return clampi(int(progress.up.get(k, 0)), 0, UPGRADES[k].cost.size())
func own(id: String) -> bool: return not PRICE.has(id) or id in progress.owned
func own_att(w: String, a: String) -> bool: return own(a) or w == "marksman" and a == "scope" ## that one comes with the rifle
func cap() -> float: return CAP + 3.0 * up("carry")
func space() -> int: return 5 + 2 * up("carry")
func max_hp() -> float: return [100.0, 115.0, 130.0, 150.0][up("health")]
func buy(id: String) -> bool:
	if own(id) or progress.cash < PRICE[id]: return false
	progress.cash -= PRICE[id]; progress.owned.append(id); save(); return true
func upgrade(k: String) -> bool:
	var n := up(k); if n >= UPGRADES[k].cost.size() or progress.cash < UPGRADES[k].cost[n]: return false
	progress.cash -= UPGRADES[k].cost[n]; progress.up[k] = n + 1; save(); return true
func sell(i: int) -> int:
	var v := int(progress.stash[i][1]); progress.stash.remove_at(i); progress.cash += v; progress.sold += 1; save(); return v
## Takes out of a loadout whatever has not been paid for.
func legal(l: Dictionary) -> Dictionary:
	if not own(l.primary): l.primary = "carbine"
	for w in l.att:
		for s in l.att[w]: if not own_att(w, l.att[w][s]): l.att[w][s] = "none"
	if int(l.armour) == 2 and not own("plates"): l.armour = 1
	if not own("axe"): l.axe = false
	for g in ["frag", "mine"]: if not own(g): l.gear[g] = 0
	return l
## A save from before money existed: keep what is in the locker, and be paid for the work already done.
func _back_pay() -> void:
	var o: Array = progress.owned; var use := [loadout.primary]
	for w in [loadout.primary, "pistol"]: use += loadout.att.get(w, {}).values()
	if int(loadout.armour) == 2: use.append("plates")
	for q in use: if PRICE.has(q) and q not in o: o.append(q)
	for q in MISSIONS: if progress[q.id]: progress.cash += 700

func weight(l: Dictionary = loadout) -> float:
	var w: float = 6.0 + WEAPONS[l.primary].kg + WEAPONS.pistol.kg + ARMOUR[int(l.armour)][1]
	for g in l.gear:
		if not fits(g, l.primary): continue
		w += GEAR[g][1] * l.gear[g]
	for t in TOGGLES: w += TOGGLES[t][1] if l[t] else 0.0
	for wp in [l.primary, "pistol"]:
		for s in l.att[wp]:
			for o in ATTACH[s]:
				if o[0] == l.att[wp][s]: w += o[2]
	return w

func load_save() -> void:
	if not FileAccess.file_exists(SAVE): return
	var d = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	if typeof(d) != TYPE_DICTIONARY: return
	progress.econ = false; _merge(progress, d.get("progress", {})); var old: bool = not progress.econ; progress.econ = true; _merge(settings, d.get("settings", {})); _merge(loadout, d.get("loadout", {})); appearance = Appearance.clean(d.get("appearance", {}) if typeof(d.get("appearance")) == TYPE_DICTIONARY else {})
	for g in loadout.gear: loadout.gear[g] = int(loadout.gear[g])
	progress.sel = clampi(int(progress.sel), 0, MISSIONS.size() - 1); loadout.armour = int(loadout.armour); settings.gfx = int(settings.gfx)
	if loadout.primary not in PRIMARIES: loadout.primary = "carbine"
	progress.diff = clampi(int(progress.diff), 0, DIFF.size() - 1); progress.cash = int(progress.cash); progress.sold = int(progress.sold); for k in progress.up: progress.up[k] = int(progress.up[k])
	progress.stash = progress.stash.filter(func(q): return q is Array and q.size() == 2 and Salvage.KINDS.has(q[0])).map(func(q): return [q[0], int(q[1])])
	if old: _back_pay()
	legal(loadout)
	if weight() > cap(): loadout.gear = legal(DEFAULT.duplicate(true)).gear # a locker from an older version: back to the standard pouch
	if weight() > cap(): loadout.armour = 1

func _merge(a: Dictionary, b) -> void:
	if typeof(b) != TYPE_DICTIONARY: return
	for k in b:
		if not a.has(k): continue
		if typeof(a[k]) == TYPE_DICTIONARY: _merge(a[k], b[k])
		else: a[k] = b[k]

func save() -> void:
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	if f: f.store_string(JSON.stringify({"progress": progress, "settings": settings, "loadout": loadout, "appearance": appearance}, "  "))

func apply_settings() -> void:
	for b in [["Master", settings.master], ["SFX", settings.sfx], ["Music", settings.music]]:
		var i := AudioServer.get_bus_index(b[0])
		if i >= 0: AudioServer.set_bus_volume_db(i, linear_to_db(maxf(b[1], .0001)))
	var vp := get_viewport(); vp.scaling_3d_scale = settings.scale; vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR2 if settings.scale < .99 else Viewport.SCALING_3D_MODE_BILINEAR
	var q: int = settings.gfx
	vp.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][q]; vp.positional_shadow_atlas_size = [1024, 2048, 4096, 8192][q]
	RenderingServer.positional_soft_shadow_filter_set_quality([RenderingServer.SHADOW_QUALITY_HARD, RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW, RenderingServer.SHADOW_QUALITY_SOFT_LOW, RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM][q]); vp.mesh_lod_threshold = [3.0, 1.5, 1.0, .5][q]
	if DisplayServer.get_name() != "headless" and not OS.has_feature("editor_hint") and not ("--" in OS.get_cmdline_args() or OS.get_cmdline_user_args().size() > 0):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if settings.fullscreen else DisplayServer.WINDOW_MODE_WINDOWED); DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if settings.vsync else DisplayServer.VSYNC_DISABLED)
	settings_changed.emit()

func env_quality(e: Environment) -> void:
	var q: int = settings.gfx
	e.volumetric_fog_enabled = q >= 1; e.ssao_enabled = q >= 1; e.ssil_enabled = q >= 3; e.glow_enabled = true; e.tonemap_exposure = 1.25 * float(settings.bright)
	if q >= 3: e.ssil_intensity = .8
