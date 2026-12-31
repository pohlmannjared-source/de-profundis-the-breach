class_name LevelLoader
extends Node3D
## Builds a level from its .glb shell plus a .json layout of props, lights and markers.

const HERO := ["cage", "door", "slidedoor", "walkway", "obswindow", "table", "cart", "drill", "bench", "shelf", "shelfb", "shelfc", "console", "generator", "tripod", "seat", "charttable", "support", "tbm", "rockpillar", "turbine", "sluice", "lockers", "bunk"]
var found := {}           ## lockers and bunks, for whoever wants to look inside
var bodies: Array = []    ## the dead: [model, collider, pose]
var marks := {}
var d_marks := {}         ## with which way each one faces
var tags := {}           ## tag -> Array[Node3D]
var light_groups := {}   ## group -> Array[Light3D]
var flickers: Array[Light3D] = []
var _cache := {}

static func fetch(n: String) -> PackedScene:
	return load("res://assets/models/%s.glb" % n)

func build(level: String, parent: Node3D) -> void:
	var shell: Node3D = load("res://assets/levels/%s.glb" % level).instantiate()
	parent.add_child(shell); shell.name = "Shell"
	for m in shell.find_children("*", "MeshInstance3D", true, false):
		m.visibility_range_end = (60.0 if level != "mission4" else 175.0) if String(m.name).begins_with("Cave") else 45.0 if String(m.name).begins_with("Flesh") else 0.0
		if String(m.name).begins_with("Vents"): m.visibility_range_end = 45.0
		if String(m.name).begins_with("Canvas"): m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF # tents glow, and show who is standing inside
	for b in shell.find_children("*", "StaticBody3D", true, false): b.set_meta("surf", "rock")
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/levels/%s.json" % level))
	d_marks = d.marks; for k in d.marks: marks[k] = v3(d.marks[k].p)
	for p in d.props: _prop(p, parent)
	for l in d.lights: _light(l, parent)
	for w in d.waters:
		var mi := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(w.s[0], w.s[1]); mi.mesh = pm
		mi.material_override = load("res://materials/water.tres"); mi.position = v3(w.p); mi.add_to_group("water"); mi.set_meta("size", pm.size); mi.set_meta("id", w.get("id", "")); parent.add_child(mi)

static func v3(a: Array) -> Vector3: return Vector3(a[0], a[1], a[2])

## Named people in the world. Anyone else gets a look generated from where they are.
const PEOPLE := {
	"cmd": {"helmet": 3, "mask": 3, "vest": 1, "pack": 4, "suit": 2, "gear": 0, "accent": 0, "skin": 3, "eyes": 0, "build": 2, "emblem": 3, "number": 1, "callsign": "VANCE"},
	"qm": {"helmet": 1, "mask": 3, "vest": 0, "pack": 2, "suit": 1, "gear": 2, "accent": 4, "skin": 5, "eyes": 0, "build": 1, "emblem": 1, "number": 12, "callsign": "OKAFOR"},
	"watch": {"helmet": 3, "mask": 3, "vest": 0, "pack": 4, "suit": 2, "gear": 3, "accent": 1, "skin": 0, "eyes": 3, "build": 0, "emblem": 0, "number": 24, "callsign": "LUND"},
	"mercer": {"helmet": 1, "mask": 1, "vest": 1, "pack": 0, "suit": 7, "gear": 1, "accent": 4, "skin": 1, "eyes": 2, "build": 1, "emblem": 2, "number": 9, "callsign": "MERCER"},
	"obs1": {"helmet": 3, "mask": 3, "vest": 0, "pack": 4, "pattern": 0, "suit": 2, "gear": 4, "accent": 1, "skin": 3, "eyes": 1, "build": 0, "emblem": 0, "number": 3, "callsign": "HAAS"},
	"obs2": {"helmet": 3, "mask": 3, "vest": 0, "pack": 4, "pattern": 0, "suit": 1, "gear": 4, "accent": 7, "skin": 1, "eyes": 0, "build": 2, "emblem": 0, "number": 8, "callsign": "IDRIS"},
	"obs3": {"helmet": 3, "mask": 3, "vest": 0, "pack": 4, "pattern": 0, "suit": 5, "gear": 4, "accent": 3, "skin": 0, "eyes": 3, "build": 1, "emblem": 0, "number": 5, "callsign": "MOE"}}

func _operator(p: Dictionary, parent: Node3D) -> void:
	var ps: String = {"op_stand": "folded", "op_console": "console", "op_dead": "dead", "op_prone": "prone", "op_web": "web", "op_desk": "desk", "op_lean": "lean"}[p.n]; var gone := ps in ["dead", "prone", "web", "desk", "lean"]; var who: String = p.t if p.t != null else ("watch" if ps == "console" else "mercer" if ps == "folded" else ""); var app: Dictionary
	var sat := ps in ["desk", "lean"]
	if PEOPLE.has(who): app = PEOPLE[who]
	elif sat: var h_ := hash(str(p.p)); app = Appearance.random(h_ & 0xffff); app.helmet = 3; app.mask = 3; app.vest = 0; app.pack = 4; app.pattern = 0; app.suit = [5, 5, 1, 2][h_ % 4]; app.gear = 4
	else: # the dead of Survey Kilo: same expedition suits, different people
		app = Appearance.random(hash(str(p.p)) & 0xffff); app.suit = 4 if gone else app.suit; app.accent = [0, 1, 4, 7][hash(str(p.p)) % 4]; app.helmet = [1, 0, 1, 3][hash(str(p.p)) % 4]; app.pack = [4, 1, 4, 2][hash(str(p.p)) % 4] if ps != "web" else 4
	var o := OperatorModel.create(app, ps); o.dirt = .15 if sat else .95 if gone else .35; o.blood = .45 if gone and not sat else 0.0; parent.add_child(o); o.position = v3(p.p); o.rotation.y = deg_to_rad(p.r)
	for m in o.find_children("*", "GeometryInstance3D", true, false): m.visibility_range_end = 20.0 if sat else 40.0
	if p.t != null: tags[p.t] = [o]
	var b := StaticBody3D.new(); b.set_meta("surf", "flesh" if gone else "wood"); var c := CollisionShape3D.new(); var cs := CapsuleShape3D.new(); cs.radius = .28; cs.height = 1.8 if ps != "dead" else .7; c.shape = cs; c.position.y = .9 if ps != "dead" else .3; if ps == "prone": cs.radius = .2; c.position.y = .2; c.rotation.x = PI / 2
	b.add_child(c); parent.add_child(b); b.position = o.position; b.rotation = o.rotation # kept off the model: its build scale would skew the shape
	if gone and not sat: bodies.append([o, b, ps])
	if sat: c.position.y = .62; cs.height = 1.2; cs.radius = .26

func _prop(p: Dictionary, parent: Node3D) -> void:
	if String(p.n).begins_with("op_"): _operator(p, parent); return
	var n: Node3D = fetch(p.n).instantiate(); parent.add_child(n)
	if p.n in ["lockers", "bunk"]:
		if not found.has(p.n): found[p.n] = []
		found[p.n].append(n)
	if String(p.n).begins_with("shelf"):
		if not found.has("shelves"): found["shelves"] = []
		n.set_meta("layout", p.n)
		found["shelves"].append(n)
	n.position = v3(p.p); n.rotation = Vector3(deg_to_rad(p.rx), deg_to_rad(p.r), 0); n.scale = Vector3(p.get("sx", p.s), p.s, p.s)
	if p.t != null:
		if not tags.has(p.t): tags[p.t] = []
		tags[p.t].append(n)
	if p.n == "door": _door_collision(n)
	elif p.c == 1: add_collision(n, p.n)
	if p.n in ["worklight", "bulkhead", "fluoro"]: # lights sit inside these housings
		for m in n.find_children("*", "MeshInstance3D", true, false): m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for m in n.find_children("*", "MeshInstance3D", true, false): m.visibility_range_end = 45.0 if p.n != "sleepfar" else 0.0; m.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED

## Blast doors: solid jambs, lintel and leaf, but no lip at the sill to trip over once it is open.
func _door_collision(n: Node3D) -> void:
	var leaf: Node3D = n.find_children("Leaf", "MeshInstance3D", true, false)[0]
	for b in [[n, Vector3(.46, 2.6, .40), Vector3(-1.09, 1.3, .03)], [n, Vector3(.50, 2.6, .40), Vector3(1.12, 1.3, .03)], [n, Vector3(2.6, .5, .40), Vector3(0, 2.60, .03)], [leaf, Vector3(1.98, 2.46, .20), Vector3(.86, 1.21, -.03)]]:
		var s := StaticBody3D.new(); s.set_meta("surf", "metal"); s.set_meta("no_mantle", true); var c := CollisionShape3D.new(); var x := BoxShape3D.new(); x.size = b[1]; c.shape = x; s.add_child(c); b[0].add_child(s); s.position = b[2]

func add_collision(n: Node3D, key: String) -> void:
	for m in n.find_children("*", "MeshInstance3D", true, false):
		if String(m.name).begins_with("Gate") or String(m.name) in ["Wheel", "Lever", "Lamp", "Ram"] or key == "lockers" and String(m.name).begins_with("Door"): continue
		var b := StaticBody3D.new(); b.set_meta("surf", "wood" if key in ["crate", "seat", "bench"] else "metal"); var c := CollisionShape3D.new()
		var id: String = key + "/" + String(m.name)
		if not _cache.has(id):
			if key in HERO: _cache[id] = [m.mesh.create_trimesh_shape(), Vector3.ZERO]
			else:
				var bx := BoxShape3D.new(); var ab: AABB = m.mesh.get_aabb(); bx.size = ab.size.max(Vector3.ONE * .02); _cache[id] = [bx, ab.get_center()]
		c.shape = _cache[id][0]; c.position = _cache[id][1]; b.add_child(c); m.add_child(b)

func _light(l: Dictionary, parent: Node3D) -> void:
	var o: Light3D
	if l.d != null:
		var s := SpotLight3D.new(); s.spot_range = l.r; s.spot_angle = l.a; s.spot_attenuation = 1.1; o = s
	else:
		var q := OmniLight3D.new(); q.omni_range = l.r; q.omni_attenuation = 1.2; o = q
	parent.add_child(o); o.position = v3(l.p)
	if l.d != null: o.look_at(v3(l.d), Vector3.UP)
	o.light_color = Color(l.c[0], l.c[1], l.c[2]); o.light_energy = l.e * (1.0 if float(l.r) < 20.0 else 1.6); o.light_size = .06; o.shadow_enabled = l.s == 1; o.shadow_bias = .04; o.shadow_normal_bias = 1.2
	o.distance_fade_enabled = float(l.r) < 20.0; # the lights of a great cavern are meant to be seen from the other side of it
	o.distance_fade_begin = 26.0; o.distance_fade_length = 6.0; o.distance_fade_shadow = 20.0; o.light_volumetric_fog_energy = 1.2 if float(l.r) < 20.0 else .22; o.set_meta("e", o.light_energy)
	var g: String = l.g
	if not light_groups.has(g): light_groups[g] = []
	light_groups[g].append(o)
	if l.f == 1: flickers.append(o)

func set_group(g: String, on: bool) -> void:
	for l in light_groups.get(g, []): l.visible = on
	for n in tags.get(g, []): set_lamp(n, on)

func set_lamp(n: Node3D, on: bool) -> void:
	for m in n.find_children("*", "MeshInstance3D", true, false):
		for i in m.mesh.get_surface_count():
			var mt: Material = m.mesh.surface_get_material(i)
			if mt and mt.resource_name == "lamp": m.set_surface_override_material(i, null if on else load("res://materials/dial_off.tres"))

func _process(_d: float) -> void:
	var t := Time.get_ticks_msec() * .001
	for i in flickers.size():
		if not is_instance_valid(flickers[i]): continue
		var l := flickers[i]; var n := sin(t * 11.0 + i * 5.0) * sin(t * 27.3 + i) + sin(t * 3.1 + i * 2.0)
		l.light_energy = l.get_meta("e") * (.12 if n > 1.05 else .75 + .25 * sin(t * 40.0 + i))

func make_env(level: String) -> Environment:
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color.BLACK
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; var hub := level == "hub" or level == "tutorial"
	e.ambient_light_color = Color(.55, .66, .70) if hub else Color(.42, .52, .60); e.ambient_light_energy = .24 if hub else .035
	e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.tonemap_exposure = 1.25; e.ssao_enabled = true; e.ssao_radius = .7; e.ssao_intensity = 2.4; e.ssao_power = 1.4
	e.glow_enabled = true; e.glow_intensity = .55; e.glow_bloom = .02; e.glow_hdr_threshold = 1.1; e.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT if false else Environment.GLOW_BLEND_MODE_SCREEN
	e.volumetric_fog_enabled = true; e.volumetric_fog_density = .004 if hub else .014 if level == "mission4" else .034; e.volumetric_fog_albedo = Color(.75, .8, .85); e.volumetric_fog_anisotropy = .35; e.volumetric_fog_length = 40.0; e.volumetric_fog_ambient_inject = 0.0
	e.adjustment_enabled = true; e.adjustment_contrast = 1.08; e.adjustment_saturation = .92
	return e
