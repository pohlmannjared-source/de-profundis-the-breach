class_name OperatorModel
extends Node3D
## Assembles an operator from an Appearance and poses it. The model faces +Z.

var look := {}
var sk: Skeleton3D
var ids := {}
var rest: Array[Transform3D] = []
var newg := {}
var mats := {}
var holders := {}
var pose := "idle"
var t := randf() * 40.0
var dirt := .4
var blood := 0.0
var weapon: Node3D
var tag: Label3D
var alive := true

var loco := false         ## driven by another player: walks, crouches and aims
var move := Vector2.ZERO  ## metres per second, x to the operator's left, y forward
var crouch := 0.0
var pitch := 0.0          ## where they look, up is positive
var aim := 0.0
var swing := 0.0          ## 0..1 through a blow
var rig := ""             ## "", rope, carry, down
var phase := 0.0

static var _marks := {}
const DIR := "res://assets/operator/"
const FIXED := {"op_head": "head", "op_collar": "chest", "op_belt": "pelvis", "op_handL": "handL", "op_handR": "handR", "op_bootL": "footL", "op_bootR": "footR", "op_kneeL": "shinL", "op_kneeR": "shinR", "op_thighL": "thighL", "op_thighR": "thighR", "op_bandL": "uarmL", "op_bandR": "uarmR", "op_elbowL": "farmL", "op_elbowR": "farmR"}
const EASE := {"op_band": 1.07, "op_thigh": 1.035, "op_elbow": 1.07, "op_knee": 1.05}
## How a weapon is carried: where its origin sits, where it points, how far the body turns behind it.
const CARRY := {"shotgun": [Vector3(-.030, 1.235, .345), Vector3(.66, -.40, .64), -.45], "carbine": [Vector3(-.030, 1.245, .335), Vector3(.66, -.40, .64), -.45], "smg": [Vector3(-.030, 1.235, .345), Vector3(.60, -.38, .70), -.40], "marksman": [Vector3(-.030, 1.245, .325), Vector3(.66, -.42, .62), -.45], "lmg": [Vector3(-.045, 1.140, .330), Vector3(.62, -.30, .72), -.45], "axe": [Vector3(.02, 1.080, .300), Vector3(.62, .62, .30), -.25], "fireaxe": [Vector3(.02, 1.080, .300), Vector3(.62, .62, .30), -.25], "machete": [Vector3(-.26, 1.10, .30), Vector3(.12, .70, .70), -.10], "wrench": [Vector3(-.26, 1.10, .30), Vector3(.12, .70, .70), -.10], "knife": [Vector3(-.26, 1.10, .30), Vector3(.12, .70, .70), -.10], "bat": [Vector3(.02, 1.080, .300), Vector3(.62, .62, .30), -.25], "spear": [Vector3(.02, 1.080, .300), Vector3(.30, .90, .20), -.25], "sledge": [Vector3(.02, 1.080, .300), Vector3(.62, .62, .30), -.25], "pistol": [Vector3(.0, 1.165, .400), Vector3(.05, -.50, 1), -.10]}
const LIMB := {"aL": ["uarmL", "farmL", "handL"], "aR": ["uarmR", "farmR", "handR"], "lL": ["thighL", "shinL", "footL"], "lR": ["thighR", "shinR", "footR"]}
## Joint targets in model space: x to the operator's left, y up, z forward. "e" is where the elbow or knee points.
const POSE := {
	"idle": {"pel": Vector3(0, .990, 0), "aL": [Vector3(.300, .885, .075), Vector3(.5, 0, -1)], "aR": [Vector3(-.300, .885, .075), Vector3(-.5, 0, -1)], "lL": [Vector3(.150, .095, -.035), Vector3(.12, 0, 1)], "lR": [Vector3(-.165, .095, .03), Vector3(-.2, 0, 1)], "fL": .16, "fR": -.30},
	"armed": {"pel": Vector3(0, .975, 0), "yaw": -.22, "chest": Vector3(.06, 0, 0), "aL": [Vector3(.115, 1.150, .405), Vector3(.9, -1, -.1)], "aR": [Vector3(-.170, 1.115, .215), Vector3(-1, -.7, -.5)], "lL": [Vector3(.165, .095, .10), Vector3(.12, 0, 1)], "lR": [Vector3(-.175, .095, -.12), Vector3(-.3, 0, 1)], "fL": .10, "fR": -.55, "hL": Vector3(-.55, .25, .5), "hR": Vector3(.35, -.1, 1)},
	"folded": {"pel": Vector3(0, .990, 0), "chest": Vector3(-.03, 0, 0), "aL": [Vector3(-.055, 1.140, .315), Vector3(1, -.5, .1)], "aR": [Vector3(.055, 1.195, .335), Vector3(-1, -.5, .1)], "lL": [Vector3(.170, .095, -.03), Vector3(.2, 0, 1)], "lR": [Vector3(-.170, .095, .04), Vector3(-.2, 0, 1)], "fL": .30, "fR": -.30, "hL": Vector3(-1, .15, .1), "hR": Vector3(1, .05, -.1)},
	"console": {"pel": Vector3(0, .970, -.05), "spine": Vector3(.16, 0, 0), "chest": Vector3(.14, 0, 0), "head": Vector3(-.05, 0, 0), "aL": [Vector3(.225, 1.055, .420), Vector3(.8, .1, -1)], "aR": [Vector3(-.225, 1.055, .420), Vector3(-.8, .1, -1)], "lL": [Vector3(.150, .095, .04), Vector3(.1, 0, 1)], "lR": [Vector3(-.160, .095, -.13), Vector3(-.1, 0, 1)], "fL": .1, "fR": -.2, "hL": Vector3(-.1, -.25, 1), "hR": Vector3(.1, -.25, 1)},
	"dead": {"pel": Vector3(0, .115, 0), "hips": Vector3(-.80, 0, 0), "spine": Vector3(.22, .05, .06), "chest": Vector3(.16, .12, .10), "neck": Vector3(.38, .05, .12), "head": Vector3(.34, .15, .22), "aL": [Vector3(.400, .115, .170), Vector3(.8, .3, -1)], "aR": [Vector3(-.250, .175, .230), Vector3(-1, .4, -.4)], "lL": [Vector3(.290, .075, .690), Vector3(.35, 1, .1)], "lR": [Vector3(-.280, .060, .800), Vector3(-.5, .8, 0)], "fL": .5, "fR": -.8, "fp": -1.15, "hL": Vector3(.2, -.2, 1), "hR": Vector3(.7, -.3, .7)},
	# flat on the face, one arm thrown out ahead, one trapped underneath the hip
	"prone": {"pel": Vector3(0, .150, 0), "hips": Vector3(1.52, 0, .05), "spine": Vector3(.02, .04, -.05), "chest": Vector3(-.02, .05, -.07), "neck": Vector3(-.10, -.10, -.10), "head": Vector3(-.12, -.62, -.10), "aL": [Vector3(.390, .055, .800), Vector3(1, .1, -.2)], "aR": [Vector3(-.340, .055, .060), Vector3(-1, .1, .3)], "lL": [Vector3(.190, .110, -.850), Vector3(.9, -.2, .2)], "lR": [Vector3(-.260, .110, -.760), Vector3(-1, -.1, .4)], "fL": .5, "fR": -.8, "fp": 1.0, "twist": 1.15, "hL": Vector3(.15, -.05, 1), "hR": Vector3(.1, -.05, -1)},
	# held upright against a wall by something that is not letting go
	# sitting on a chair, asleep on the desk in front, by the look of it
	"desk": {"pel": Vector3(0, .575, -.04), "hips": Vector3(.26, 0, 0), "spine": Vector3(.40, .04, 0), "chest": Vector3(.34, .03, .04), "neck": Vector3(.24, .10, .06), "head": Vector3(.16, .30, .20), "aL": [Vector3(.300, .815, .520), Vector3(1, .2, -.5)], "aR": [Vector3(-.200, .815, .560), Vector3(-1, .2, -.5)], "lL": [Vector3(.150, .095, .300), Vector3(.15, .5, 1)], "lR": [Vector3(-.160, .095, .220), Vector3(-.15, .5, 1)], "fL": .15, "fR": -.2, "hL": Vector3(-.5, -.1, 1), "hR": Vector3(.5, -.1, 1)},
	# sitting back in it, chin on the chest
	"lean": {"pel": Vector3(0, .575, .02), "hips": Vector3(-.16, 0, 0), "spine": Vector3(-.02, 0, .03), "chest": Vector3(.04, .02, .04), "neck": Vector3(.40, .08, .08), "head": Vector3(.34, .10, .12), "aL": [Vector3(.170, .690, .300), Vector3(1, -.1, -.6)], "aR": [Vector3(-.330, .480, .040), Vector3(-1, 0, -.4)], "lL": [Vector3(.150, .095, .420), Vector3(.15, .5, 1)], "lR": [Vector3(-.170, .095, .340), Vector3(-.2, .5, 1)], "fL": .2, "fR": -.3, "hL": Vector3(-.2, -.3, 1), "hR": Vector3(0, -1, .1)},
	"web": {"pel": Vector3(0, .905, -.02), "hips": Vector3(-.05, .10, .03), "spine": Vector3(.05, 0, .05), "chest": Vector3(.09, .05, .06), "neck": Vector3(.42, .05, .10), "head": Vector3(.40, .12, .16), "aL": [Vector3(.600, 1.500, -.060), Vector3(.3, -1, .1)], "aR": [Vector3(-.610, 1.420, -.060), Vector3(-.3, -1, .1)], "lL": [Vector3(.175, .125, .02), Vector3(.4, 0, 1)], "lR": [Vector3(-.150, .160, .05), Vector3(-.5, 0, 1)], "fL": .45, "fR": -.35, "fp": .55, "hL": Vector3(.3, .7, .5), "hR": Vector3(-.5, .3, .6)}}

static func create(app: Dictionary, p := "idle") -> OperatorModel:
	var o := OperatorModel.new(); o.look = Appearance.clean(app); o.pose = p; o.alive = p not in ["dead", "prone", "web", "desk", "lean"]; return o
## How far the shoulders (or the pack on them) reach behind the hips.
func back() -> float:
	var zs := PackedFloat32Array(); var c: Transform3D = newg["chest"]
	for q in _holder("chest").find_children("*", "MeshInstance3D", true, false):
		var t: Transform3D = c * _to(q)
		for i in q.mesh.get_surface_count():
			var v: PackedVector3Array = q.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]
			for j in range(0, v.size(), 9): var p := t * v[j]; if p.y > .30 and p.y < 1.0: zs.append(p.z)
	if zs.size() < 20: return -(c.origin.z) + .15
	zs.sort(); return -zs[int(zs.size() * .03)] # the odd aerial does not count
func _to(q: Node3D) -> Transform3D: ## from a part to the bone it hangs on
	var t := q.transform; var n := q.get_parent() as Node3D
	while n and not n is BoneAttachment3D: t = n.transform * t; n = n.get_parent() as Node3D
	return t

func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var b: Node3D = load(DIR + "op_body.glb").instantiate(); add_child(b); sk = b.find_children("*", "Skeleton3D", true, false)[0]
	for i in sk.get_bone_count(): ids[sk.get_bone_name(i)] = i; rest.append(sk.get_bone_global_rest(i))
	for m in b.find_children("*", "MeshInstance3D", true, false): m.extra_cull_margin = .6
	apply(look)

func _holder(bone: String) -> BoneAttachment3D:
	if not holders.has(bone): var h := BoneAttachment3D.new(); h.bone_name = bone; sk.add_child(h); holders[bone] = h
	return holders[bone]

static func _ease(k: float) -> Transform3D: return Transform3D(Basis.from_scale(Vector3(k, 1, k)), Vector3.ZERO) ## webbing sits just clear of the cloth folds

func _add(file: String, bone: String) -> void:
	var n: Node3D = load(DIR + file + ".glb").instantiate(); _holder(bone).add_child(n); n.transform = _ease(EASE.get(file.left(-1), 1.0)) * rest[ids[bone]].affine_inverse() * n.transform; n.add_to_group("op_part"); _paint(n)

## Rebuilds the gear and colours from an appearance.
func apply(app: Dictionary) -> void:
	look = Appearance.clean(app)
	for h in holders.values(): for c in h.get_children(): h.remove_child(c); c.queue_free()
	_materials()
	var desk_job := pose in ["desk", "lean"] ## no webbing, pads or armour on people who worked in an office
	for f in FIXED: if not desk_job or not ["belt", "knee", "elbow", "thigh", "band"].any(func(q): return String(f).contains(q)): _add(f, FIXED[f])
	if not desk_job: _add("op_helm%d" % (look.helmet + 1), "head")
	_add("op_mask%d" % (look.mask + 1), "head"); if not desk_job: _add("op_vest%d" % (look.vest + 1), "chest")
	if look.vest == 2: _add("op_pauldronL", "uarmL"); _add("op_pauldronR", "uarmR")
	if look.pack < 4: _add("op_pack%d" % (look.pack + 1), "chest"); _add("op_straps", "chest")
	_paint(sk); if not desk_job: _badges()
	var _z := 0; var w: float = [.945, 1.0, 1.06][look.build]; scale = Vector3(w, [.985, 1.0, 1.015][look.build], w)
	if weapon: arm(weapon.get_meta("id"), weapon.get_meta("att"))
	_pose(0.0)

func _materials() -> void:
	mats.clear(); var suit := Color(Appearance.SUIT[look.suit][1]); var gear := Color(Appearance.GEAR[look.gear][1]); var acc := Appearance.accent_colour(look)
	for n in ["opsuit", "opcloth", "opweb", "ophard", "opaccent", "opglow", "skinh", "iris"]: mats[n] = load("res://materials/%s.tres" % n).duplicate()
	mats.opsuit.set_shader_parameter("col", suit); mats.opsuit.set_shader_parameter("pattern", look.pattern); mats.opsuit.set_shader_parameter("dirt", dirt); mats.opsuit.set_shader_parameter("blood", blood)
	mats.opcloth.set_shader_parameter("col", gear); mats.opweb.set_shader_parameter("col", gear.darkened(.35)); mats.ophard.set_shader_parameter("paint", gear.lerp(Color(.35, .35, .34), .10)); mats.opaccent.set_shader_parameter("paint", acc.darkened(.12))
	mats.opglow.emission = acc; mats.opglow.albedo_color = acc.darkened(.6); mats.opglow.emission_energy_multiplier = .75 if alive else .35
	var sc := Color(Appearance.SKIN[look.skin]); mats.skinh.albedo_color = sc if alive else sc.lerp(Color(.42, .45, .44), .55); mats.iris.albedo_color = Color(Appearance.EYES[look.eyes][1])

func _paint(n: Node) -> void:
	for m in n.find_children("*", "MeshInstance3D", true, false):
		if m.mesh == null: continue
		for i in m.mesh.get_surface_count():
			var s: Material = m.mesh.surface_get_material(i)
			if s and mats.has(s.resource_name): m.set_surface_override_material(i, mats[s.resource_name])

func _badges() -> void: ## number on both armbands, emblem on both shoulders: the same places whatever gear is worn
	if _marks.is_empty(): _marks = JSON.parse_string(FileAccess.get_file_as_string(DIR + "op_marks.json"))
	for k in ["L", "R"]:
		var bone: String = "uarm" + k; var d: Dictionary = _marks[k]; var up := -_g(d.ax).normalized()
		var l := Label3D.new(); l.text = "%02d" % look.number; l.font = G.font_b; l.font_size = 96; l.pixel_size = .00050; l.shaded = true; l.double_sided = false; l.outline_size = 0; l.modulate = Color(.02, .02, .02) if Appearance.accent_colour(look).get_luminance() > .28 else Color(.95, .95, .95); l.alpha_cut = Label3D.ALPHA_CUT_DISCARD
		_stick(l, bone, _g(d.num[0]), _g(d.num[1]), up)
		var s := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(.066, .066); s.mesh = q; var m := StandardMaterial3D.new(); var at := AtlasTexture.new(); at.atlas = load(DIR + "emblems.png"); m.albedo_texture = at.atlas; m.uv1_scale = Vector3(.25, .5, 1); m.uv1_offset = Vector3((look.emblem % 4) * .25, (look.emblem / 4) * .5, 0); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR; m.alpha_scissor_threshold = .45; m.albedo_color = Appearance.accent_colour(look); m.roughness = .8; m.emission_enabled = true; m.emission = Appearance.accent_colour(look); m.emission_energy_multiplier = .10; q.material = m
		_stick(s, bone, _g(d.emb[0]), _g(d.emb[1]), up)

static func _g(a: Array) -> Vector3: return Vector3(a[0], a[2], -a[1])

func _stick(n: Node3D, bone: String, p: Vector3, out: Vector3, up: Vector3) -> void:
	var z := out.normalized(); var x := up.cross(z).normalized(); var y := z.cross(x); _holder(bone).add_child(n); var g := rest[ids[bone]].affine_inverse() * Transform3D(Basis(x, y, z), p); g.origin = _ease(EASE.op_band) * g.origin; n.transform = g

## Puts a weapon in the operator's hands and switches to the armed pose.
func arm(wid: String, att: Dictionary) -> void:
	if weapon: weapon.queue_free()
	weapon = null; pose = "idle"
	if wid == "": return
	var id := "pistol" if wid == "shield" else wid; weapon = WeaponModel.create(id, att); weapon.set_meta("id", wid); weapon.set_meta("att", att); add_child(weapon); pose = "armed"; _grips(id)

## Gloves closed around the weapon replace the relaxed ones while armed.
func _grips(id: String) -> void:
	var h: Node3D = LevelLoader.fetch("hands_" + id).instantiate()
	for m in h.find_children("*", "MeshInstance3D", true, false):
		var a := ArrayMesh.new(); var box := AABB()
		for i in m.mesh.get_surface_count():
			var mt: Material = m.mesh.surface_get_material(i); if mt.resource_name == "fabric": continue
			a.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, m.mesh.surface_get_arrays(i)); a.surface_set_material(a.get_surface_count() - 1, mt)
			if mt.resource_name == "rubber": # the cuff: this is where the wrist belongs
				var pts: PackedVector3Array = m.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]; box = AABB(pts[0], Vector3.ZERO)
				for q in pts: box = box.expand(q)
		var n := MeshInstance3D.new(); n.mesh = a; weapon.add_child(n); weapon.set_meta(String(m.name), box.get_center())
	h.free()

## Floating callsign for squadmates.
func show_tag(on: bool) -> void:
	if on and tag == null: tag = Label3D.new(); tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED; tag.font = G.font_b; tag.font_size = 48; tag.pixel_size = .0022; tag.position.y = 2.08; tag.no_depth_test = false; add_child(tag)
	if tag: tag.visible = on; tag.text = "%s  %02d" % [look.callsign, look.number]; tag.modulate = Appearance.accent_colour(look)

func _process(dt: float) -> void:
	if not alive or not is_visible_in_tree(): return
	t += dt; _pose(dt)

func _put(n: String, g: Transform3D) -> void:
	var i: int = ids[n]; newg[n] = g; var p := sk.get_bone_parent(i); var pg := Transform3D.IDENTITY
	if p >= 0: pg = newg.get(sk.get_bone_name(p), rest[p])
	var l: Transform3D = pg.affine_inverse() * g; sk.set_bone_pose_position(i, l.origin); sk.set_bone_pose_rotation(i, l.basis.orthonormalized().get_rotation_quaternion())

func _turn(n: String, e: Vector3) -> void: ## follow the parent, then rotate about the model's own axes
	var i: int = ids[n]; var pn := sk.get_bone_name(sk.get_bone_parent(i)); var g: Transform3D = newg[pn] * (rest[ids[pn]].affine_inverse() * rest[i]); g.basis = Basis.from_euler(e) * g.basis; _put(n, g)

func _pose(_dt: float) -> void:
	if loco: _loco(_dt); return
	var P: Dictionary = POSE[pose]; newg.clear(); for k in ["handL", "handR"]: if holders.has(k): holders[k].visible = weapon == null
	if weapon: P = P.duplicate(); P.yaw = CARRY[weapon.id][2]
	var br := sin(t * 1.35) if alive else 0.0; var sw := sin(t * .53) if alive else 0.0; var z := Vector3.ZERO
	_put("root", rest[ids.root]); var pel := rest[ids.pelvis]; pel.origin = P.pel + Vector3(sw * .007, br * .0015, 0); pel.basis = Basis.from_euler(P.get("hips", z) + Vector3(0, float(P.get("yaw", 0.0)) * .2, sw * .006)) * pel.basis; _put("pelvis", pel)
	_turn("spine", P.get("spine", z) + Vector3(br * .004, float(P.get("yaw", 0.0)) * .35, -sw * .008)); _turn("chest", P.get("chest", z) + Vector3(-br * .010, float(P.get("yaw", 0.0)) * .45, 0)); _turn("neck", P.get("neck", z) + Vector3(br * .006, -float(P.get("yaw", 0.0)) * .5, 0))
	var hl := Vector3(sin(t * .31) * .05, sin(t * .23) * .14 + sin(t * .71) * .05, 0) if alive else z; _turn("head", P.get("head", z) + hl + Vector3(0, -float(P.get("yaw", 0.0)) * .5, 0))
	if weapon:
		var c: Array = CARRY[weapon.id]; weapon.transform = Transform3D(Basis.looking_at(c[1], Vector3(.06, 1, 0)), c[0] + Vector3(sw * .006, br * .004, 0))
	for l in LIMB:
		var goal: Vector3 = P[l][0]
		if l[0] == "a": goal = weapon.transform * (weapon.get_meta("Hand" + l[1]) as Vector3) if weapon and weapon.has_meta("Hand" + l[1]) else goal + Vector3(sw * .004, br * .004, 0)
		_limb(l, goal, P[l][1], P)

## Everything another player can do with their body, from a handful of numbers.
func _loco(dt: float) -> void:
	newg.clear(); for k in ["handL", "handR"]: if holders.has(k): holders[k].visible = weapon == null
	var z := Vector3.ZERO; var br := sin(t * 1.35); var isdown := rig == "down"
	if isdown:
		var D: Dictionary = POSE.dead; _put("root", rest[ids.root]); var pd := rest[ids.pelvis]; pd.origin = D.pel + Vector3(0, br * .004, 0); pd.basis = Basis.from_euler(D.hips) * pd.basis; _put("pelvis", pd)
		_turn("spine", D.spine + Vector3(br * .02, 0, 0)); _turn("chest", D.chest + Vector3(-br * .02, 0, 0)); _turn("neck", D.neck); _turn("head", D.head + Vector3(sin(t * .7) * .08, sin(t * .43) * .20, 0))
		for l in LIMB: _limb(l, D[l][0], D[l][1], D)
		return
	var sp := move.length(); var run := clampf((sp - 2.6) / 2.4, 0, 1); var mv := clampf(sp / 1.2, 0, 1); var stride := lerpf(lerpf(1.25, .85, crouch), 2.1, run); phase = fposmod(phase + dt * sp / stride, 1.0); var dir := move / sp if sp > .05 else Vector2.ZERO
	var bobv := -absf(sin(phase * TAU)) * lerpf(.018, .05, run) * mv; var armed := weapon != null; var yw := (float(CARRY[weapon.id][2]) if armed else 0.0) * lerpf(1.0, .75, aim); var hang := rig == "rope"
	_put("root", rest[ids.root]); var pel := rest[ids.pelvis]; pel.origin = Vector3(sin(phase * TAU) * .018 * mv, .975 - crouch * .36 + bobv + br * .0015, -crouch * .10); pel.basis = Basis.from_euler(Vector3(crouch * .16 + run * .10 * dir.y, yw * .2 + dir.x * .12, sin(phase * TAU) * .05 * mv)) * pel.basis; _put("pelvis", pel)
	var lean := -pitch * .22; _turn("spine", Vector3(crouch * .24 + run * .08 * dir.y + lean + br * .004, yw * .35, 0)); _turn("chest", Vector3(crouch * .10 + lean - br * .010, yw * .45 - sin(phase * TAU) * .06 * mv, 0)); _turn("neck", Vector3(-crouch * .20 - pitch * .22, -yw * .5, 0)); _turn("head", Vector3(-crouch * .22 - run * .1 - pitch * .30, -yw * .5, aim * .10))
	var P := {"fL": .12, "fR": -.18}
	for l in ["lL", "lR"]:
		var s := 1.0 if l == "lL" else -1.0; var ph := fposmod(phase + (0.0 if s > 0 else .5), 1.0); var duty := lerpf(.62, .42, run); var amp := stride * duty * .5 * mv; var off := 0.0; var lift := 0.0
		if ph < duty: off = lerpf(amp, -amp, ph / duty)
		else: var q := (ph - duty) / (1.0 - duty); off = lerpf(-amp, amp, q * q * (3.0 - 2.0 * q)); lift = sin(q * PI) * lerpf(.10, .24, run) * mv
		var stand := Vector3(s * (.13 + crouch * .05), .095, (.10 if s > 0 else -.12) * (1.0 - mv * .7) + (.10 if s > 0 else -.16) * crouch)
		if hang: stand = Vector3(s * .10, .42 + s * .10, .16)
		_limb(l, stand + Vector3(dir.x * off, lift, dir.y * off), Vector3(s * .25, 0, 1), P)
	if armed:
		var c: Array = CARRY[weapon.id]; var sh: Vector3 = (newg["chest"] as Transform3D).origin - rest[ids.chest].origin; var fw: Vector3 = (c[1] as Vector3).normalized().slerp(Vector3(-.35, -.55, 1).normalized(), swing).slerp(Vector3(0, sin(pitch), cos(pitch)), aim).normalized(); var at: Vector3 = (c[0] as Vector3).lerp(Vector3(-.055, 1.455, .36 if weapon.id != "pistol" else .50) + Vector3(0, sin(pitch) * .30, -absf(sin(pitch)) * .08), aim)
		weapon.transform = Transform3D(Basis.looking_at(fw, Vector3(.06 * (1.0 - aim), 1, 0)), at + sh + Vector3(0, sin(phase * TAU * 2.0) * .012 * mv, 0))
	for l in ["aL", "aR"]:
		var s := 1.0 if l == "aL" else -1.0; var goal: Vector3; var pole := Vector3(s * .8, -.7, -.4); var Q := {}
		var ch: Transform3D = newg["chest"]; var dc := ch.origin - rest[ids.chest].origin
		if armed and weapon.has_meta("Hand" + l[1]): goal = weapon.transform * (weapon.get_meta("Hand" + l[1]) as Vector3)
		elif hang: goal = Vector3(s * .02, 1.86 + s * .16, .24) + dc; pole = Vector3(s, -.2, .2)
		elif rig == "carry": goal = Vector3(s * .19, 1.06, .42) + dc; Q = {"h" + l[1]: Vector3(-s * .5, 0, 1)}
		else: var sw := -sin(phase * TAU) * s * mv * lerpf(.16, .30, run); goal = Vector3(s * .30, .90 + absf(sw) * .3 + run * .16, .07 + sw + run * .10) + dc; pole = Vector3(s * .5, 0, -1)
		_limb(l, goal, pole, Q)

func _limb(l: String, goal: Vector3, pole: Vector3, P: Dictionary) -> void:
	var n: Array = LIMB[l]; var r0: Transform3D = rest[ids[n[0]]]; var r1: Transform3D = rest[ids[n[1]]]; var r2: Transform3D = rest[ids[n[2]]]; var pn := sk.get_bone_name(sk.get_bone_parent(ids[n[0]])); var root: Vector3 = (newg[pn] * (rest[ids[pn]].affine_inverse() * r0)).origin
	var la := r0.origin.distance_to(r1.origin); var lb := r1.origin.distance_to(r2.origin); var d := goal - root; var dl := clampf(d.length(), .1, (la + lb) * .998); var dir := d.normalized(); var x := (la * la - lb * lb + dl * dl) / (2.0 * dl); var h := sqrt(maxf(0.0, la * la - x * x)); var bend := (pole - dir * pole.dot(dir)).normalized(); var mid := root + dir * x + bend * h; var end := root + dir * dl
	var q0 := _arc((r1.origin - r0.origin).normalized(), (mid - root).normalized()); if P.has("twist") and l[0] == "l": q0 = Quaternion((mid - root).normalized(), float(P.twist) * (1.0 if l == "lL" else -1.0)) * q0
	_put(n[0], Transform3D(Basis(q0) * r0.basis, root)); var q1 := _arc(q0 * (r2.origin - r1.origin).normalized(), (end - mid).normalized()) * q0; _put(n[1], Transform3D(Basis(q1) * r1.basis, mid))
	if l[0] == "a":
		var q2 := q1; var key := "h" + l[1]
		if P.has(key): q2 = _arc((end - mid).normalized(), (P[key] as Vector3).normalized()) * q1
		_put(n[2], Transform3D(Basis(q2) * r2.basis, end))
	elif P.has("fp"): _put(n[2], Transform3D(Basis(q1) * r2.basis, end)) # tall boots hold the ankle straight
	else: _put(n[2], Transform3D(Basis.from_euler(Vector3(float(P.get("fp", 0.0)), float(P.get("f" + l[1], 0.0)), 0)) * r2.basis, end))

func _arc(a: Vector3, b: Vector3) -> Quaternion:
	var c := a.cross(b); return Quaternion(c.normalized(), a.angle_to(b)) if c.length() > .00001 else Quaternion.IDENTITY
