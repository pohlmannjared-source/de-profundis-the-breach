class_name InfectedRig
extends CreatureRig
## Somebody who used to work here, on two legs that no longer agree with each other. Poses are worked out every frame, like the creature's.
## The skeleton faces +Z and uses the operators' bone names. Rest pose: hunched, the changed arm hanging.

const DIR := "res://assets/infected/"
const LIMB := {"aL": ["uarmL", "farmL", "handL"], "aR": ["uarmR", "farmR", "handR"], "lL": ["thighL", "shinL", "footL"], "lR": ["thighR", "shinR", "footR"]}
## What they were wearing: cloth colour, skin colour, whether the tools and the hair are still there
const LOOKS := [
	{"cloth": Color(1.15, 1.1, 1.05), "skin": Color(1, 1, 1), "bits": true},      # maintenance, as found
	{"cloth": Color(1.6, 1.9, 1.2), "skin": Color(.92, .90, .96), "bits": true},     # stores
	{"cloth": Color(3.6, 1.9, .9), "skin": Color(1.05, .92, .88), "bits": true},      # hoist crew, orange
	{"cloth": Color(7.5, 7.6, 7.2), "skin": Color(1.0, .95, .92), "bits": false},       # white coat
	{"cloth": Color(4.6, 6.2, 5.6), "skin": Color(.95, 1.0, .95), "bits": false}]       # a patient's gown
static var _mats := {}
var J := {}
var look_n := 0
var mode := ""             ## "", lie, work, feign, sit
var side := 1              ## which way they fall
var weapon: Node3D
var stump: MeshInstance3D
var arm: Array = []
var lost := false
var hit_l := false         ## this swing is the wrench, not the claw
var up := 1.0              ## 0 on the floor, 1 on their feet
var limp := randf_range(.6, 1.2)
var foot0 := {}

func _ready() -> void:
	var m: Node3D = load(DIR + "infected.glb").instantiate(); add_child(m); rotation.y = PI; sk = m.find_children("*", "Skeleton3D", true, false)[0]
	for i in sk.get_bone_count(): ids[sk.get_bone_name(i)] = i; rest_g.append(sk.get_bone_global_rest(i))
	J = JSON.parse_string(FileAccess.get_file_as_string(DIR + "infected.json"))
	foot0 = {"lL": Basis(Vector3.UP, J.footL[1]).inverse(), "lR": (Basis(Vector3.UP, J.footR[1]) * Basis(Vector3.RIGHT, J.footR[0])).inverse()}
	for q in m.find_children("*", "MeshInstance3D", true, false):
		q.extra_cull_margin = 1.5; q.visibility_range_end = 45.0; q.lod_bias = 1.3; var n := String(q.name)
		if n.begins_with("Arm"): arm.append(q)
		if n.begins_with("Stump"): stump = q; q.visible = false
	side = 1 if randf() < .5 else -1; dress(0)

static func mat(kind: String, col: Color) -> StandardMaterial3D:
	var k := kind + col.to_html(); if _mats.has(k): return _mats[k]
	var m := StandardMaterial3D.new(); m.resource_name = kind; m.albedo_color = col
	if kind in ["infbits", "infmetal"]: m.vertex_color_use_as_albedo = true; m.roughness = .5 if kind == "infbits" else .34; m.metallic = 0.0 if kind == "infbits" else .85; m.cull_mode = BaseMaterial3D.CULL_DISABLED
	else:
		m.albedo_texture = load(DIR + kind + "_a.png"); m.normal_enabled = true; m.normal_texture = load(DIR + kind + "_n.png"); var o: Texture2D = load(DIR + kind + "_orm.png")
		m.roughness_texture = o; m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN; m.roughness = 1.0; m.ao_enabled = true; m.ao_texture = o; m.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED; m.ao_light_affect = .5
		if kind == "infsuit": m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mats[k] = m; return m

func dress(n: int) -> void:
	look_n = clampi(n, 0, LOOKS.size() - 1); var q: Dictionary = LOOKS[look_n]
	for g in sk.find_children("*", "MeshInstance3D", true, false):
		for i in g.mesh.get_surface_count():
			var k := String(g.mesh.surface_get_material(i).resource_name).get_slice(".", 0); g.set_surface_override_material(i, mat(k, q.cloth if k == "infsuit" else q.skin if k in ["infskin", "infhead"] else Color.WHITE))

func hold(on: bool) -> void: ## the wrench
	if on and weapon == null:
		weapon = LevelLoader.fetch("wrench").instantiate(); var a := BoneAttachment3D.new(); a.bone_name = "handL"; sk.add_child(a); a.add_child(weapon)
		var w: Array = J.wrench; var M := Transform3D(Basis(Vector3(w[0][0], w[1][0], w[2][0]), Vector3(w[0][1], w[1][1], w[2][1]), Vector3(w[0][2], w[1][2], w[2][2])), Vector3(w[0][3], w[1][3], w[2][3]))
		weapon.transform = rg("handL").affine_inverse() * M * Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3.ZERO)
		for x in weapon.find_children("*", "MeshInstance3D", true, false): x.visibility_range_end = 45.0
	elif not on and weapon: weapon.get_parent().queue_free(); weapon = null

func lose() -> void: ## the changed arm comes off above the elbow
	if lost: return
	lost = true; for a in arm: a.visible = false
	if stump: stump.visible = true

func _turn(n: String, e: Vector3) -> void:
	var i: int = ids[n]; var pn := sk.get_bone_name(sk.get_bone_parent(i)); var g: Transform3D = newg[pn] * (rg(pn).affine_inverse() * rest_g[i]); g.basis = Basis.from_euler(e) * g.basis; _put(n, g)

static func _arc(a: Vector3, b: Vector3) -> Quaternion:
	var c := a.cross(b); return Quaternion(c.normalized(), a.angle_to(b)) if c.length() > .00001 else Quaternion.IDENTITY

func _limb(l: String, goal: Vector3, pole: Vector3, foot := Basis.IDENTITY) -> void:
	var n: Array = LIMB[l]; var r0 := rg(n[0]); var r1 := rg(n[1]); var r2 := rg(n[2]); var pn := sk.get_bone_name(sk.get_bone_parent(ids[n[0]])); var root: Vector3 = (newg[pn] * (rg(pn).affine_inverse() * r0)).origin
	var la := r0.origin.distance_to(r1.origin); var lb := r1.origin.distance_to(r2.origin); var d := goal - root; var dl := clampf(d.length(), .12, (la + lb) * .997); var dir := d.normalized(); var x := (la * la - lb * lb + dl * dl) / (2.0 * dl); var h := sqrt(maxf(0.0, la * la - x * x)); var bend := (pole - dir * pole.dot(dir)).normalized(); var mid := root + dir * x + bend * h; var end := root + dir * dl
	var q0 := _arc((r1.origin - r0.origin).normalized(), (mid - root).normalized()); _put(n[0], Transform3D(Basis(q0) * r0.basis, root)); var q1 := _arc(q0 * (r2.origin - r1.origin).normalized(), (end - mid).normalized()) * q0; _put(n[1], Transform3D(Basis(q1) * r1.basis, mid))
	if l[0] == "a": _put(n[2], Transform3D(Basis(q1) * foot * r2.basis, end))
	else: _put(n[2], Transform3D(foot * (foot0[l] as Basis) * r2.basis, end))

func _process(dt: float) -> void:
	if not is_visible_in_tree(): return
	t += dt * (1.0 + alert * .6); newg.clear(); var live := 1.0 - dead; var mv := clampf(absf(speed) / 1.1, 0, 1) * live; var run := clampf((absf(speed) - 1.7) / 2.2, 0, 1); var stride := lerpf(1.05, 1.95, run); phase = fposmod(phase + dt * speed / (stride * size), 1.0)
	var want_up := 0.0 if mode in ["lie", "feign"] else 1.0; up = move_toward(up, want_up, dt * (.75 if want_up > .5 else 3.0))
	var down := clampf(maxf(dead * dead * (3.0 - 2.0 * dead), 1.0 - smoothstep(0.0, 1.0, up)), 0.0, 1.0); var kn := sin(down * PI) # half way down they are on their knees
	var sc := strike_curve(); var wind := smoothstep(0.0, .28, strike) - smoothstep(.30, .46, strike) if strike > 0 else 0.0; var blow := smoothstep(.30, .46, strike) - smoothstep(.60, 1.0, strike) if strike > 0 else 0.0
	var br := sin(t * (1.5 + alert)) * live; var tw := (sin(t * 5.1) * sin(t * 1.3) + sin(t * 17.0) * .2 * alert) * .10 * live; var s := sin(phase * TAU)
	# hips: low and lurching, and all the way to the floor when it is over
	var P := rg("pelvis"); var y := .905 - .05 * alert - crouch * .22 - absf(s) * lerpf(.03, .055, run) * mv - (.035 * limp * mv if fposmod(phase, 1.0) > .5 else 0.0)
	var back := side > 0; var stand := Vector3(s * .028 * mv, y + br * .003, .01 + run * .03); var lay := Vector3(0, .125 if back else .150, 0); P.origin = stand.lerp(lay, down) + Vector3(0, 0, .10 * kn)
	var hp_ := Vector3(.10 + alert * .10 + run * .16 + crouch * .25, sin(phase * TAU) * .10 * mv - wind * .18 * (1 if hit_l else -1) + blow * .22 * (1 if hit_l else -1), s * .07 * mv).lerp(Vector3(-1.50 if back else 1.50, .06, .05), down); P.basis = Basis.from_euler(hp_) * P.basis
	_put("root", rg("root")); _put("pelvis", P)
	var a := 1.0 if hit_l else -1.0; var fl := flinch * live
	_turn("spine", Vector3(.02 + alert * .08 + run * .10 + br * .012 + blow * .22 - wind * .10 - fl * .16 + kn * .3, -s * .05 * mv - wind * .20 * a + blow * .28 * a, -.03 * mv) * (1.0 - down * .7)); _turn("chest", Vector3(br * -.016 + blow * .20 - wind * .14 - fl * .12, s * .06 * mv - wind * .22 * a + blow * .30 * a, tw * .3) * (1.0 - down * .6))
	var ly := look.x * live + tw * .6; var lp := look.y * live; _turn("neck", Vector3(-.10 * run - alert * .06 + lp * .5 + (.10 if back else -.30) * down, ly * .5 + .25 * down * side, tw * .5)); _turn("head", Vector3(-.12 * run - alert * .05 + lp * .5 + sin(t * .8) * .04 * live + (.10 if back else -.35) * down, ly * .5 + .35 * down * side, tw * 1.4 + sin(t * .6) * .10 * live - .18 * alert * live + .18 * down))
	# legs. The right one drags
	for l in ["lL", "lR"]:
		var q := 1.0 if l == "lL" else -1.0; var ph := fposmod(phase + (0.0 if q > 0 else .5), 1.0); var duty := lerpf(.62, .44, run); var amp := stride * duty * .5 * mv * (1.0 if q > 0 else .86); var off := 0.0; var lift := 0.0
		if ph < duty: off = lerpf(amp, -amp, ph / duty)
		else: var z := (ph - duty) / (1.0 - duty); off = lerpf(-amp, amp, z * z * (3.0 - 2.0 * z)); lift = sin(z * PI) * lerpf(.09, .20, run) * mv * (1.0 if q > 0 else lerpf(.30, .9, run))
		var k := 0 if q > 0 else 1; var dn := ph < duty; if dn and not _fs[k] and mv > .3 and step_cb.is_valid(): step_cb.call(l)
		_fs[k] = dn
		var g := Vector3(q * (.135 + crouch * .04), .098 + lift, (.07 if q > 0 else -.09) * (1.0 - mv * .7) + off); var fb := Basis.from_euler(Vector3(lift * 2.2 + (.35 * clampf(-off / maxf(amp, .01) - .5, 0, .5) * mv if dn else 0.0), q * (.14 if q > 0 else .34), 0))
		if down > 0.0:
			var gl := Vector3(q * (.15 if q > 0 else .22), .10, .80 if back else -.80); gl.z *= 1.0 if q > 0 else .93; g = g.lerp(gl, down); g.y += .06 * kn; fb = fb.slerp(Basis.from_euler(Vector3(-1.25 if back else 1.15, q * .5, 0)), down)
		_limb(l, g, Vector3(q * .18, .5 * down, 1.0) if back or down < .5 else Vector3(q * .7, -.3, .3), fb)
	# arms. The left holds whatever it was holding; the claw goes where it wants
	var ch: Transform3D = newg["chest"]; var C := ch * rg("chest").affine_inverse(); var sl := s * mv * lerpf(.10, .24, run)
	for l in ["aL", "aR"]:
		var q := 1.0 if l == "aL" else -1.0; var g := rg("handL" if q > 0 else "handR").origin; var pole := Vector3(q * .8, -.3, -.6)
		if q > 0: g = g + Vector3(.02, -.16 + .10 * alert, .04 - sl) if weapon or alert > .2 else Vector3(.34, .80, .06 - sl)
		else: g = g + Vector3(-.03, .10 * alert, .10 * alert + sl)
		if alert > 0.0: g += Vector3(-q * .06, .16 if q < 0 else .06, .18) * alert * live + Vector3(sin(t * 7.0 + q), cos(t * 6.1 + q), 0) * .018 * alert * live
		if strike > 0.0 and (hit_l == (q > 0)):
			g = g.lerp(Vector3(q * .46, 1.78, -.10), wind).lerp(Vector3(-q * .16, 1.02, .74), blow)
		elif mode == "work" and q > 0: g = Vector3(.10 + sin(t * 1.7) * .22, 1.06, .46 + cos(t * 1.7) * .06)
		if fl > 0.0: g += Vector3(q * .10, .12, -.08) * fl
		g = C * g if down < .02 else (C * g).lerp(Vector3(q * (.52 if q > 0 else .62), .07, (-.12 if q > 0 else -.55) * (1.0 if back else -1.2)), down); if down > .3: pole = Vector3(q, .3, 0)
		_limb(l, g, pole)
	if ids.has("fingR"): _turn("fingR", Vector3(.25 * sin(t * 2.3) * live - .6 * wind + .5 * blow, 0, 0))
	if dead >= 1.0 and down >= 1.0: set_process(false)

func mouth() -> Vector3: return sk.global_transform * (newg.get("head", rg("head")) as Transform3D).origin
