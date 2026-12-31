class_name Convict
extends Node3D
## One of the men who was sent down before you. He walks on captured motion; his head, eyes and hands are his own.
signal step(at: Vector3)
var id := 1
var sk: Skeleton3D
var ap: AnimationPlayer
var meta := {}
var limbs: Limbs
var gait := "walk"
var cur := ""
var foot := {"L": 1.0, "R": 1.0}

static func tex(i: int, n: String) -> Texture2D: return load("res://men/c%d/%s.png" % [i, n])

func _init(i := 1) -> void: id = i
func _ready() -> void:
	var m: Node3D = load("res://men/c%d/convict%d.glb" % [id, id]).instantiate(); add_child(m); m.rotation.y = PI
	sk = m.find_children("*", "Skeleton3D", true, false)[0]; ap = m.find_children("*", "AnimationPlayer", true, false)[0]; meta = JSON.parse_string(FileAccess.get_file_as_string("res://men/c%d/meta.json" % id))
	for a in ap.get_animation_list(): ap.get_animation(a).loop_mode = Animation.LOOP_LINEAR
	ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE
	for g in sk.find_children("*", "MeshInstance3D", true, false):
		g.extra_cull_margin = 1.0
		for s in g.mesh.get_surface_count(): g.set_surface_override_material(s, mat(String(g.mesh.surface_get_material(s).resource_name).trim_prefix("g_")))
		if "lash" in String(g.name) or "brow" in String(g.name): g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	limbs = Limbs.new(); sk.add_child(limbs); gait = "drag" if id in [3, 6] else "walk"; go("idle", 0.0)

func mat(k: String) -> Material:
	var m := StandardMaterial3D.new(); m.resource_name = k
	if k in ["skin", "suit", "gear"]:
		var s := ShaderMaterial.new(); s.shader = load("res://man.gdshader"); s.set_shader_parameter("alb", tex(id, k + "_a")); s.set_shader_parameter("nrm", tex(id, k + "_n")); s.set_shader_parameter("rgh", tex(id, k + "_r")); s.set_shader_parameter("cloth", k == "suit"); s.set_shader_parameter("gear", k == "gear")
		s.set_shader_parameter("det", load("res://tex/%s_n.png" % ("detail" if k == "skin" else "fabric"))); s.set_shader_parameter("tile", 30.0 if k != "skin" else 20.0); s.set_shader_parameter("fine", .45 if k == "suit" else .16 if k == "gear" else .30); s.set_shader_parameter("depth", 1.25 if k != "skin" else 1.55); return s
	elif k.begins_with("eyes"):
		m.albedo_texture = tex(id, "eye"); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR; m.alpha_scissor_threshold = .5; m.roughness = .16; m.metallic_specular = .5; m.albedo_color = Color(.70, .68, .66)
		var c := ShaderMaterial.new(); c.shader = load("res://cornea.gdshader"); c.set_shader_parameter("t", m.albedo_texture); m.next_pass = c
	elif k.begins_with("brow") or k == "lash": m.albedo_texture = tex(id, "brow" if k != "lash" else "lash"); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.albedo_color = Color(.24, .21, .19, .97 if k != "lash" else .45); m.roughness = .75; m.metallic_specular = .2; m.cull_mode = BaseMaterial3D.CULL_DISABLED
	elif k == "teeth": m.albedo_texture = tex(id, "teeth"); m.albedo_color = Color(.42, .36, .27); m.roughness = .25
	elif k == "tongue": m.albedo_texture = tex(id, "tongue"); m.albedo_color = Color(.45, .40, .40); m.roughness = .25
	elif k == "patch": m.albedo_texture = tex(id, "patch"); m.roughness = .92; m.metallic_specular = .2
	elif k == "shoe": m.albedo_texture = tex(id, "shoe_a"); m.roughness = .9
	elif k.begins_with("led"): m.albedo_color = Color(.3, 0, 0); m.emission_enabled = true; m.emission = Color(1, .05, .02); m.emission_energy_multiplier = 3.0
	else: m.albedo_color = Color(.030, .030, .032); m.metallic = .6; m.roughness = .38
	return m

func go(a: String, blend := .6, rate := 1.0) -> void:
	if a != cur: cur = a; ap.play(a, blend)
	ap.speed_scale = rate

func bone(n: String) -> Transform3D: return sk.global_transform * sk.get_bone_global_pose(sk.find_bone(n))
func speed() -> float: return float(meta[gait].speed)
func _process(_dt: float) -> void:
	for s in ["L", "R"]:
		var y := bone("toes" + s).origin.y - global_position.y
		if y < .055 and foot[s] > .075: foot[s] = y; step.emit(bone("toes" + s).origin)
		elif y > foot[s] or y < .055: foot[s] = maxf(y, foot[s]) if y > .055 else minf(y, foot[s])

## What the captured motion does not know about: you.
class Limbs extends SkeletonModifier3D:
	var at := Vector3.ZERO        ## what he looks at, in the world
	var stare := 0.0               ## 0..1, head
	var reach := 0.0               ## 0..1, right hand
	var grip := Vector3.ZERO
	var blink := 0.0
	var next := 2.0
	var yaw := 0.0
	var pit := 0.0
	var eye := Vector2.ZERO
	var dart := Vector2.ZERO
	var dart_t := 0.0
	func b(s: Skeleton3D, n: String) -> int: return s.find_bone(n)
	func turn(s: Skeleton3D, n: String, q: Basis) -> void:
		var i := b(s, n); var g := s.get_bone_global_pose(i); g.basis = q * g.basis; s.set_bone_global_pose(i, g)
	func _process_modification_with_delta(dt: float) -> void:
		var s := get_skeleton(); if s == null: return
		var inv := s.global_transform.affine_inverse(); var h := s.get_bone_global_pose(b(s, "head")); var rest := s.get_bone_global_rest(b(s, "head")); var now := h.basis * rest.basis.inverse(); var ec := h * (rest.affine_inverse() * ((s.get_bone_global_rest(b(s, "eyeL")).origin + s.get_bone_global_rest(b(s, "eyeR")).origin) * .5))
		var to := (inv * at - ec).normalized(); var f := now * Vector3(0, 0, 1)
		var wy := clampf(atan2(to.x, to.z), -1.25, 1.25); var wp := clampf(-asin(clampf(to.y, -1, 1)), -.6, .75); var fy := atan2(f.x, f.z); var fp := -asin(clampf(f.y, -1, 1))
		yaw = lerpf(yaw, wrapf(wy - fy, -PI, PI) * stare, 1.0 - exp(-dt * 3.2)); pit = lerpf(pit, (wp - fp) * stare, 1.0 - exp(-dt * 3.2))
		for k in [["chest", .16], ["neck", .36], ["head", .48]]: turn(s, k[0], Basis(Vector3.UP, yaw * k[1]) * Basis(Basis(Vector3.UP, fy) * Vector3.RIGHT, pit * k[1]))
		# eyes: on you, with the small jumps living eyes make
		dart_t -= dt; if dart_t < 0.0: dart_t = randf_range(.25, 1.6); dart = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * .035
		h = s.get_bone_global_pose(b(s, "head")); now = h.basis * rest.basis.inverse(); var l := now.inverse() * (inv * at - h * (rest.affine_inverse() * s.get_bone_global_rest(b(s, "eyeL")).origin)).normalized(); var w := Vector2(clampf(atan2(l.x, l.z), -.5, .5), clampf(-asin(clampf(l.y, -1, 1)), -.35, .4)) * clampf(stare * 3.0, 0, 1) + dart; eye = eye.lerp(w, 1.0 - exp(-dt * 28.0))
		for n in ["eyeL", "eyeR"]: var i := b(s, n); var g := s.get_bone_global_pose(i); g.basis = now * Basis.from_euler(Vector3(eye.y, eye.x, 0)) * s.get_bone_global_rest(i).basis; s.set_bone_global_pose(i, g)
		next -= dt; if next < 0.0: next = randf_range(3.0, 9.0) if stare < .5 else randf_range(7.0, 14.0); blink = 1.0
		blink = maxf(0.0, blink - dt * 5.5); var c := sin(clampf(blink, 0, 1) * PI); var ax := now * Vector3.RIGHT
		for n in ["lidUL", "lidUR"]: turn(s, n, Basis(ax, c * .62 + eye.y * .45 - .0))
		for n in ["lidDL", "lidDR"]: turn(s, n, Basis(ax, -c * .10 + eye.y * .2))
		if reach > .001: _arm(s, inv)
	func _arm(s: Skeleton3D, inv: Transform3D) -> void:
		var u := b(s, "uarmR"); var a := b(s, "farmR"); var d := b(s, "handR"); var U := s.get_bone_global_pose(u); var A := s.get_bone_global_pose(a); var H := s.get_bone_global_pose(d); var e := smoothstep(0.0, 1.0, reach); var goal := H.origin.lerp(inv * grip, e); goal.y += sin(e * PI) * .05
		var la := U.origin.distance_to(A.origin); var lb := A.origin.distance_to(H.origin); var v := goal - U.origin; var L := clampf(v.length(), .1, (la + lb) * .985); var dir := v.normalized(); var x := (la * la - lb * lb + L * L) / (2.0 * L); var hh := sqrt(maxf(la * la - x * x, 0.0)); var pole := (A.origin - U.origin).slide(dir).normalized().lerp(Vector3(-.5, -.8, 0).slide(dir).normalized(), e * .8).normalized(); var mid := U.origin + dir * x + pole * hh; var end := U.origin + dir * L
		var q1 := Quaternion((A.origin - U.origin).normalized(), (mid - U.origin).normalized()); s.set_bone_global_pose(u, Transform3D(Basis(q1) * U.basis, U.origin)); A = s.get_bone_global_pose(a); H = s.get_bone_global_pose(d)
		var q2 := Quaternion((H.origin - A.origin).normalized(), (end - mid).normalized()); s.set_bone_global_pose(a, Transform3D(Basis(q2) * A.basis, mid)); H = s.get_bone_global_pose(d)
		var fd := (s.get_bone_global_pose(b(s, "f31R")).origin - H.origin).normalized(); var want := (dir + Vector3(0, .35, 0)).normalized(); var q3 := Quaternion(fd, fd.slerp(want, e * .85).normalized()); s.set_bone_global_pose(d, Transform3D(Basis(q3) * H.basis, H.origin))
