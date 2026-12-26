class_name CreatureRig
extends Node3D
## Procedural animation for the creature: four-legged gait with two-bone IK, breathing, head and jaw.
## The skeleton faces +Z, so this node is turned around under its body, which faces -Z.

var sk: Skeleton3D
var rest_g: Array[Transform3D] = []
var ids := {}
var newg := {}
var phase := 0.0
var t := randf() * 50.0
var speed := 0.0          ## metres per second along the ground
var turn := 0.0
var alert := 0.0          ## 0 calm, 1 hunting
var jaw := .25            ## 0 shut, 1 wide open
var strike := 0.0         ## 0..1 through an attack swing
var dead := 0.0
var flinch := 0.0
var crouch := 0.0
var look := Vector2.ZERO  ## yaw, pitch of the head
var step_cb: Callable
var size := 1.0
var _fs := [false, false, false, false]

const LEG := {"FL": ["uarmL", "farmL", "handL", "fingL"], "FR": ["uarmR", "farmR", "handR", "fingR"], "HL": ["thighL", "shinL", "footL", "toeL"], "HR": ["thighR", "shinR", "footR", "toeR"]}
const BASE := {"FL": Vector3(.27, .158, .32), "FR": Vector3(-.27, .158, .32), "HL": Vector3(.185, .222, -.56), "HR": Vector3(-.185, .222, -.56)}
const OFF := {"FL": 0.0, "HR": .08, "FR": .5, "HL": .58}

func _ready() -> void:
	var m: Node3D = load("res://assets/creature/creature.glb").instantiate(); add_child(m); rotation.y = PI
	sk = m.find_children("*", "Skeleton3D", true, false)[0]
	for i in sk.get_bone_count(): ids[sk.get_bone_name(i)] = i; rest_g.append(sk.get_bone_global_rest(i))
	for q in m.find_children("*", "MeshInstance3D", true, false): q.extra_cull_margin = 1.0; q.lod_bias = 1.6; q.visibility_range_end = 45.0

## Pale, thin-skinned young; the matriarch is dark and carries the next brood on her back.
func dress(kind: int) -> void:
	if kind == 0: return
	for q in sk.find_children("*", "MeshInstance3D", true, false):
		for i in q.mesh.get_surface_count():
			var m: Material = q.mesh.surface_get_material(i)
			if m is StandardMaterial3D and m.resource_name.begins_with("creature"): var d: StandardMaterial3D = m.duplicate(); d.albedo_color = Color(1.02, .82, .76) if kind == 1 else Color(.62, .50, .47); d.roughness = m.roughness * (.7 if kind == 1 else .9); q.set_surface_override_material(i, d)
	if kind == 2: var a := BoneAttachment3D.new(); a.bone_name = "chest"; sk.add_child(a); var b: Node3D = LevelLoader.fetch("brood").instantiate(); a.add_child(b); b.transform = rg("chest").affine_inverse(); for x in b.find_children("*", "MeshInstance3D", true, false): x.visibility_range_end = 45.0

func rg(n: String) -> Transform3D: return rest_g[ids[n]]

func _put(n: String, g: Transform3D) -> void:
	var i: int = ids[n]; newg[n] = g; var p := sk.get_bone_parent(i); var pg := Transform3D.IDENTITY
	if p >= 0: pg = newg.get(sk.get_bone_name(p), rest_g[p])
	var l := pg.affine_inverse() * g; sk.set_bone_pose_position(i, l.origin); sk.set_bone_pose_rotation(i, l.basis.orthonormalized().get_rotation_quaternion())

func _follow(n: String, extra := Basis.IDENTITY) -> void: ## keep the rest offset from the parent and add a rotation in skeleton space
	var i: int = ids[n]; var pn := sk.get_bone_name(sk.get_bone_parent(i)); var g: Transform3D = newg[pn] * (rg(pn).affine_inverse() * rg(n)); g.basis = extra * g.basis; _put(n, g)

func _process(dt: float) -> void:
	if not is_visible_in_tree(): return
	t += dt * (1.0 + alert * .8); var mv := clampf(absf(speed) / 1.4, 0, 1); var run := clampf((absf(speed) - 1.6) / 2.6, 0, 1); var live := 1.0 - dead
	var stride := lerpf(.62, 1.75, run); phase = fposmod(phase + dt * speed / (stride * size), 1.0)
	newg.clear()
	var bobv := (sin(phase * TAU * 2.0) * lerpf(.012, .055, run) * mv + sin(t * 1.6) * .008) * live - crouch * .20
	var pitch := (sin(phase * TAU * 2.0 + .9) * lerpf(.02, .13, run) * mv) * live - strike_curve() * .42; var roll := sin(phase * TAU) * .05 * mv * live
	var fall := dead * dead * (3.0 - 2.0 * dead)
	var rb := Basis(Vector3.FORWARD, -fall * 1.42) * Basis(Vector3.RIGHT, 0); var rg0 := Transform3D(rb, Vector3(fall * .30, -fall * .02, 0)); _put("root", rg0 * rg("root"))
	var piv := Vector3(0, .85, -.46); var body := Transform3D(Basis(Vector3.RIGHT, pitch) * Basis(Vector3.BACK, roll) * Basis(Vector3.UP, sin(phase * TAU) * .07 * mv), Vector3(0, bobv, 0))
	var pel := rg("pelvis"); pel = Transform3D(Basis.IDENTITY, piv) * body * Transform3D(Basis.IDENTITY, -piv) * pel; _put("pelvis", rg0 * pel)
	var sway := sin(phase * TAU + .6) * .06 * mv; var br := sin(t * 1.6) * .015 * live
	_follow("spine1", Basis(Vector3.UP, -sway + turn * .10) * Basis(Vector3.RIGHT, br + run * .05 * sin(phase * TAU * 2.0))); _follow("spine2", Basis(Vector3.UP, -sway * .6 + turn * .12) * Basis(Vector3.RIGHT, -br)); _follow("chest", Basis(Vector3.UP, sway + turn * .14) * Basis(Vector3.RIGHT, br - run * .06 * sin(phase * TAU * 2.0)))
	var tw := (sin(t * 5.3) * sin(t * 1.7) + sin(t * 13.0) * .25 * alert) * .10 * live; var ly := look.x * live + tw + flinch * .5 * sin(t * 40.0) * live; var lp := look.y * live + sin(t * 2.3) * .05 * live - alert * .10 + strike_curve() * .25 - fall * .3
	_follow("neck", Basis(Vector3.UP, ly * .5) * Basis(Vector3.RIGHT, lp * .5)); _follow("head", Basis(Vector3.UP, ly * .5) * Basis(Vector3.BACK, tw * 1.6 + sin(t * .9) * .10 * live) * Basis(Vector3.RIGHT, lp * .5))
	var j := maxf(jaw, strike_curve()) + sin(t * 7.0) * .04 * alert * live; _follow("jaw", newg["head"].basis.orthonormalized() * rg("head").basis.orthonormalized().inverse() * Basis(Vector3.RIGHT, (j - .72) * .85) * rg("head").basis.orthonormalized() * newg["head"].basis.orthonormalized().inverse())
	var k := 0
	for l in LEG: _leg(l, k, mv, run, stride, live, fall, rg0); k += 1
	if dead >= 1.0: set_process(false) # settled: a body does not move again

func strike_curve() -> float: return sin(clampf(strike, 0, 1) * PI) if strike > 0 else 0.0

func _leg(l: String, k: int, mv: float, run: float, stride: float, live: float, fall: float, rg0: Transform3D) -> void:
	var b: Vector3 = BASE[l]; var ph := fposmod(phase + OFF[l], 1.0); var duty := lerpf(.64, .46, run); var amp := stride * duty * .5 * mv; var f := b; var lift := 0.0
	if ph < duty: f.z += lerpf(amp, -amp, ph / duty)
	else: var s := (ph - duty) / (1.0 - duty); f.z += lerpf(-amp, amp, s * s * (3 - 2 * s)); lift = sin(s * PI); f.y += lift * lerpf(.09, .22, run) * mv
	var down := ph < duty; if down and not _fs[k] and mv > .3 and step_cb.is_valid(): step_cb.call(l)
	_fs[k] = down; f.x *= 1.0 - run * .22; f.y += sin(t * 1.3 + k * 2.0) * .0 
	if l[0] == "F":
		f.y += maxf(0.0, look.y) * .0
		var sc := strike_curve(); if sc > 0: var side := 1.0 if l == "FR" else .55; f = f.lerp(Vector3(b.x * lerpf(1.5, .1, clampf(strike * 1.6 - .3, 0, 1)), 1.05, 1.02), sc * side)
	var n: Array = LEG[l]; var up := rg(n[0]); var pn := sk.get_bone_name(sk.get_bone_parent(ids[n[0]])); var ug: Transform3D = newg[pn] * (rg(pn).affine_inverse() * up); var hip := ug.origin
	if fall > 0: var curl: Vector3 = ug * (up.affine_inverse() * rg(n[2]).origin); curl = hip + (curl - hip) * (.72 + .1 * sin(k * 2.1)) ; f = (f).lerp(curl, fall)
	var rh := up.origin; var rk := rg(n[1]).origin; var ra := rg(n[2]).origin; var la := rh.distance_to(rk); var lb := rk.distance_to(ra); var d := f - hip; var dl := clampf(d.length(), .12, (la + lb) * .995); var dir := d.normalized()
	# knee direction taken from the sculpted pose so joints always bend the right way
	var rd := (ra - rh).normalized(); var bend := (rk - rh) - rd * (rk - rh).dot(rd); bend = (newg[pn].basis.orthonormalized() * rg(pn).basis.orthonormalized().inverse()) * bend; bend = bend - dir * bend.dot(dir); if bend.length() < .01: bend = Vector3(0, 0, -1 if l[0] == "F" else 1)
	bend = bend.normalized(); var x := (la * la - lb * lb + dl * dl) / (2.0 * dl); var h := sqrt(maxf(0.0, la * la - x * x)); var knee := hip + dir * x + bend * h; var ank := hip + dir * dl
	_aim(n[0], hip, (rk - rh).normalized(), (knee - hip).normalized()); _aim(n[1], knee, (ra - rk).normalized(), (ank - knee).normalized())
	var tilt := Basis(Vector3.RIGHT, lift * (.7 if l[0] == "F" else .9) * mv - (strike_curve() * 1.0 if l[0] == "F" else 0.0)); var hb := rb_for(rg0, fall) * tilt * rg(n[2]).basis; _put(n[2], Transform3D(hb, ank)); _follow(n[3], Basis(Vector3.RIGHT, -lift * .35 * mv + strike_curve() * .5))

func rb_for(rg0: Transform3D, fall: float) -> Basis: return Basis.IDENTITY.slerp(rg0.basis.orthonormalized(), fall)

func _aim(n: String, at: Vector3, from: Vector3, to: Vector3) -> void:
	var a := from.cross(to); var q := Quaternion.IDENTITY; if a.length() > .0001: q = Quaternion(a.normalized(), from.angle_to(to))
	_put(n, Transform3D(Basis(q) * rg(n).basis, at))

func mouth() -> Vector3: return sk.global_transform * (newg.get("head", rg("head")) as Transform3D).origin
