extends Node
## Global state: settings, save data, loadout, the noise bus and small helpers.

signal noise(pos: Vector3, radius: float, src: Node)
signal settings_changed

const SAVE := "user://de_profundis.json"
const CAP := 34.0  ## kg a single operator can carry

const WEAPONS := {
	"carbine": {name="DP-5 Carbine", desc="5.56 automatic. Accurate and controllable. Unsuppressed, every shot tells the whole level where you are.", kg=3.6, dmg=34.0, rpm=640.0, mag=30, pellets=1, spread=.55, recoil=1.0, noise=62.0, auto=true, reload=2.3, snd="carbine", ammo="mags_c", ammo_name="mags"},
	"shotgun": {name="BR-12 Breacher", desc="12-gauge pump. Stops anything in a tunnel, once. Loads one shell at a time.", kg=3.9, dmg=17.0, rpm=72.0, mag=6, pellets=9, spread=3.0, recoil=3.0, noise=75.0, auto=false, reload=.62, snd="shotgun", ammo="shells", ammo_name="shells"},
	"shield": {name="Breacher Shield", desc="Ballistic shield with one torch. Raise it and nothing gets through the front. You fight with the sidearm.", kg=8.2},
	"pistol": {name="SP-9 Tact", desc="9 mm sidearm. The only gun you can use on a rope or with your hands full.", kg=.9, dmg=27.0, rpm=380.0, mag=15, pellets=1, spread=.8, recoil=.8, noise=46.0, auto=false, reload=1.7, snd="pistol", ammo="mags_p", ammo_name="mags"},
}
const ATTACH := {
	"optic": [["none", "Iron sights", 0.0], ["reddot", "Red dot", .15], ["scope", "3x scope", .35]],
	"muzzle": [["none", "Bare muzzle", 0.0], ["suppressor", "Suppressor", .45]],
	"under": [["none", "None", 0.0], ["foregrip", "Vertical grip", .12]],
	"light": [["none", "Helmet torch only", 0.0], ["light", "Weapon light", .18]],
}
const ALLOWED := {"carbine": ["optic", "muzzle", "under", "light"], "shotgun": ["optic", "light"], "pistol": ["muzzle", "light"], "shield": []}
const GEAR := {
	"mags_c": ["Carbine magazine", .48, 8], "shells": ["12-gauge shells x4", .20, 9], "mags_p": ["Pistol magazine", .25, 6], "medkit": ["Trauma kit", .9, 4], "flare": ["Flare", .22, 6],
	"chem": ["Chem-light", .04, 10], "noisemaker": ["Noisemaker", .35, 4], "charge": ["Breaching charge", 1.6, 2], "battery": ["Battery", .3, 4], }
const ARMOUR := [["None", 0.0, 0.0], ["Plate carrier", 6.5, .30], ["Heavy plates", 11.0, .50]]
const TOGGLES := {"nvg": ["Night vision", .7], "rebreather": ["Rebreather", 2.4]}
const DEFAULT := {"primary": "carbine", "att": {"carbine": {"optic": "reddot", "muzzle": "none", "under": "none", "light": "light"}, "shotgun": {"optic": "none", "light": "light"}, "pistol": {"muzzle": "none", "light": "light"}, "shield": {}},
	"gear": {"mags_c": 4, "shells": 5, "mags_p": 2, "medkit": 2, "flare": 2, "chem": 4, "noisemaker": 2, "charge": 1, "battery": 1}, "armour": 1, "nvg": true, "rebreather": true}

## The story so far. Missions unlock in order at the operations centre.
const MISSIONS := [
	{"id": "mission1", "title": "DEAD AIR", "level": 640, "tasks": ["Restore power at Generator Hall 2", "Get through Bulkhead 04", "Find Kilo's camp", "Go down their rope and recover the recorder", "Get back to the hoist"],
		"text": "Survey Kilo went down to Level 640 nineteen days ago to put a seismic recorder in the floor of the old drill chamber. Four people. Their last transmission was eleven seconds long and nobody was speaking.\n\n[b]Get the recorder.[/b] It weighs eighteen kilos and it knows what the ground was doing when they stopped talking.", "haz": "Total darkness, dead air, methane. Hostile fauna: [b]blind[/b], hunts by sound."},
	{"id": "mission2", "title": "BLACK WATER", "level": 780, "tasks": ["Drain a way through with the sluice gates", "Follow the tapping to Relay 7", "Bring back whoever is making it"],
		"text": "There is tapping on the pipes at Level 780. Three, three, two. It started the night Kilo went quiet, and it has not stopped to sleep.\n\nThe pumping station down there is under water. Three sluice gates still work by hand. [b]Each one opens a road and drowns another.[/b]", "haz": "Deep, freezing water. Get dry by a heater. [b]Sound carries twice as far through water[/b], for you and for them. Rebreather strongly advised."},
	{"id": "mission3", "title": "LOAD-BEARING", "level": 930, "tasks": ["Carry the hydraulic jacks to three failing supports", "Brace all three to release the interlock", "Find what the drill broke into", "Decide what to do about it"],
		"text": "Level 930 is a mine held up by three steel frames, and all three are giving way. The door to the drill face will not open until they are braced.\n\nEvery shot you fire goes into the roof. [b]The ground shakes about once a minute. While it does, they are as deaf as you are.[/b] That is when you make your noise.", "haz": "Rockfall: watch for dust before the stone. Detonators may still be in the magazine off the east hall."}]
static func depth(level: String) -> int:
	for q in MISSIONS: if q.id == level: return q.level
	return 0
func unlocked(i: int) -> bool: return i == 0 or progress.get(MISSIONS[i - 1].id, false)
func next() -> int: ## first mission not done yet
	for i in MISSIONS.size(): if not progress[MISSIONS[i].id]: return i
	return MISSIONS.size() - 1

var appearance: Dictionary = Appearance.DEFAULT.duplicate()
var loadout: Dictionary = DEFAULT.duplicate(true)
var progress := {"tutorial": false, "accepted": false, "mission1": false, "mission2": false, "mission3": false, "sel": 0, "breach": "", "deepest": 0, "runs": 0, "intro": false}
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
		"melee": KEY_V, "w1": KEY_1, "w2": KEY_2, "medkit": KEY_H, "mask": KEY_B, "noisemaker": KEY_G, "flare": KEY_X, "chem": KEY_Z, "battery": KEY_J, "pause": KEY_ESCAPE, "info": KEY_TAB}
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

func weight(l: Dictionary = loadout) -> float:
	var w: float = 6.0 + WEAPONS[l.primary].kg + WEAPONS.pistol.kg + ARMOUR[int(l.armour)][1]
	for g in l.gear:
		if g == "mags_c" and l.primary != "carbine" or g == "shells" and l.primary != "shotgun": continue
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
	_merge(progress, d.get("progress", {})); _merge(settings, d.get("settings", {})); _merge(loadout, d.get("loadout", {})); appearance = Appearance.clean(d.get("appearance", {}) if typeof(d.get("appearance")) == TYPE_DICTIONARY else {})
	for g in loadout.gear: loadout.gear[g] = int(loadout.gear[g])
	progress.sel = clampi(int(progress.sel), 0, MISSIONS.size() - 1); loadout.armour = int(loadout.armour); settings.gfx = int(settings.gfx)
	if not WEAPONS.has(loadout.primary): loadout.primary = "carbine"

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
