class_name Mind
extends Node3D
## What the pull does to your head. Each machine has its own, so no two people see the same things.
## It wears on you with time below and in the dark, and eases under lamps and in company. Nothing here can hurt you:
## the worst it does is make the real and the unreal hard to tell apart. Every vision has a tell: it casts no shadow
## and leaves no print in the dust.

var strain := 0.0
var lv: Mission
var cd := 45.0
var walls := true      ## may a doorway brick itself up
var walkers := false   ## may a man who is not there come walking (only once you have met the real ones)
var last := ""
# one vision at a time of each sort
var steps_t := -1.0
var steps_gap := 0.0
var moved_t := 0.0
var ghost: Convict
var ghost_walks := false
var ghost_t := 0.0
var seen := 0.0
var wall: Node3D
var wall_t := 0.0
var _doubt := 0.0

func _init(level: Mission) -> void: lv = level
func tier() -> int: return 0 if strain < .1 else 1 if strain < .34 else 2 if strain < .62 else 3
func bump(v: float) -> void: strain = clampf(strain + v, 0.0, 1.0)
## At its worst even a real man seems to make no sound.
func doubt() -> bool: return tier() >= 3 and _doubt > 0.0

func _physics_process(dt: float) -> void:
	var pl: Player = lv.player
	if pl == null or lv.over or pl.down: return
	var p := pl.global_position
	var lit := lv.lit(p + Vector3.UP * 1.5)
	var d := .00022
	if lit: d -= .0008
	else: d += .0004 if pl.torch_on or pl.nvg_on else .0013
	if Net.on and Net.squad().any(func(q): return q != pl and q.global_position.distance_to(p) < 6.0): d -= .0005
	for c in get_tree().get_nodes_in_group("creature"):
		if c.global_position.distance_to(p) < 8.0 and _facing(c.global_position + Vector3.UP * 1.5): d += .011
	bump(d * dt)
	pl.stress = maxf(pl.stress, strain * .55); pl.halluc_t = 99.0
	_doubt = _doubt - dt if _doubt > -20.0 else randf_range(5.0, 12.0)
	cd -= dt
	if cd <= 0.0: cd = randf_range(45.0, 80.0) - strain * 30.0 if _something() else 6.0
	_steps(dt, pl); _ghost(dt, pl); _wall(dt, pl)

func _something() -> bool:
	var t := tier(); if t == 0: return false
	var from := ["steps", "voice"]
	if t >= 2: from.append_array(["figure", "figure", "wall"] if walls else ["figure", "figure"])
	if t >= 3 and walkers: from.append_array(["walker", "walker"])
	if G.progress.get("pruitt", "") != "" and G.level.id != "mission2": from.append_array(["pruitt", "pruitt"])
	elif G.progress.get("pruitt", "") != "" and lv.get("done_it"): from.append_array(["pruitt", "pruitt", "pruitt"])
	from.erase(last)
	return force(from.pick_random())

## Make one happen now. False if there was nowhere to put it.
func force(kind: String) -> bool:
	var pl: Player = lv.player; if pl == null or pl.down: return false
	var ok := false
	match kind:
		"steps": if steps_t < 0.0: steps_t = 0.0; ok = true
		"voice":
			Snd.play("radio_in", -6); Snd.play("whisper", -9, randf_range(.72, .9)); lv.hud.say("Radio", "... Number %d ... %s" % [int(G.appearance.number), ["are you there ...", "come down ...", "roll call ...", "we kept your bed ..."].pick_random()], 3.5); ok = true
		"figure", "walker": ok = _raise(kind == "walker", pl)
		"wall": ok = _brick(pl)
		"pruitt": # what you did with him comes back to you, one way or the other
			if G.progress.get("pruitt", "") == "left":
				Snd.here("voice1", pl.global_position + pl.global_basis.z * 3.0 + Vector3.UP * 1.5, 0, .68, 20, 3.0); lv.hud.say("Pruitt", ["Present.", "Are you still there?", "I'm trying to stay awake.", "Thirty-one. Present.", "You could have. You were right there."].pick_random(), 3.0); ok = true
			else:
				ok = _raise(false, pl)
				if ok: Snd.play("whisper", -10, .7); lv.hud.say("Voice", "... thank you ...", 2.5)
	if ok: last = kind
	return ok

func _facing(at: Vector3) -> bool:
	var pl: Player = lv.player; var to := at - pl.cam.global_position
	return to.normalized().dot(-pl.cam.global_basis.z) > .82 and pl._hit(pl.cam.global_position, at).is_empty()

# ---- somebody walking behind you, who stops when you stop
func _steps(dt: float, pl: Player) -> void:
	if steps_t < 0.0: return
	steps_t += dt; var moving := Vector2(pl.velocity.x, pl.velocity.z).length() > .8
	if moving: moved_t = .42
	else: moved_t -= dt
	steps_gap -= dt
	if moved_t > 0.0 and steps_gap <= 0.0: steps_gap = .56; Snd.here("cstep" + str(randi() % 4), pl.global_position + pl.global_basis.z * 4.0, -9, randf_range(.7, .8), 18, 3.0)
	if steps_t > 18.0 or steps_t > 6.0 and pl.still_t > 1.6: steps_t = -1.0

# ---- a man who is not there
func _raise(walks: bool, pl: Player) -> bool:
	if ghost: return false
	var spots := []
	for k in lv.L.marks:
		if not (k.begins_with("v") and k.substr(1).is_valid_int()): continue
		var at: Vector3 = lv.L.marks[k]; var dist := at.distance_to(pl.global_position)
		if dist < 9.0 or dist > 30.0: continue
		var to := at + Vector3.UP * 1.6 - pl.cam.global_position
		if to.normalized().dot(-pl.cam.global_basis.z) > .3 and pl._hit(pl.cam.global_position, at + Vector3.UP * 1.6).is_empty(): spots.append(at)
	if spots.is_empty(): return false
	ghost = Convict.new(1); add_child(ghost); ghost.global_position = spots.pick_random(); ghost_walks = walks; ghost_t = 0.0; seen = 0.0
	var to2 := pl.global_position - ghost.global_position; ghost.rotation.y = atan2(-to2.x, -to2.z)
	for g in ghost.find_children("*", "GeometryInstance3D", true, false): g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return true

func _ghost(dt: float, pl: Player) -> void:
	if ghost == null: return
	ghost_t += dt; ghost.limbs.at = pl.cam.global_position; ghost.limbs.stare = 1.0
	var head := ghost.global_position + Vector3.UP * 1.6; var dist := pl.global_position.distance_to(ghost.global_position)
	if _facing(head): seen += dt
	if ghost_walks:
		var to := pl.global_position - ghost.global_position; to.y = 0
		ghost.global_position += to.normalized() * minf(ghost.speed() * .9 * dt, to.length()); ghost.rotation.y = atan2(-to.x, -to.z); ghost.go("walk", .5)
		ghost.limbs.grip = pl.cam.global_position; ghost.limbs.reach = clampf((3.6 - dist) / 1.4, 0.0, 1.0)
	if seen > (5.0 if ghost_walks else 1.5) or dist < (2.2 if ghost_walks else 8.0) or ghost_t > 30.0:
		if seen > 0.0 or ghost_walks: Snd.play("sting", -16, .7); bump(.02)
		ghost.queue_free(); ghost = null

# ---- a door you came through is a wall, until you touch it
func _brick(pl: Player) -> bool:
	if wall: return false
	var fwd := -pl.global_basis.z
	for k in lv.L.marks:
		if not (k.begins_with("d") and k.substr(1).is_valid_int()): continue
		var at: Vector3 = lv.L.marks[k]; var to := at - pl.global_position
		if to.length() < 4.0 or to.length() > 13.0 or absf(to.y) > 1.0 or Vector2(to.x, to.z).normalized().dot(Vector2(fwd.x, fwd.z)) > -.35: continue
		if pl._hit(pl.global_position + Vector3.UP * 1.3, at + Vector3.UP * 1.3): continue
		if Net.squad().any(func(q): return q.global_position.distance_to(at) < 3.0): continue
		var yaw := deg_to_rad(float(lv.L.d_marks[k].r)); var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for side in [1.0, -1.0]:
			var q := [Vector3(-1.3 * side, 0, .05 * side), Vector3(1.3 * side, 0, .05 * side), Vector3(1.3 * side, 2.85, .05 * side), Vector3(-1.3 * side, 2.85, .05 * side)]
			for i in [0, 2, 1, 0, 3, 2]: st.set_normal(Vector3(0, 0, side)); st.set_uv(Vector2(q[i].x * side / 2.1, -q[i].y / 2.1)); st.add_vertex(q[i])
		st.generate_tangents()
		var mi := MeshInstance3D.new(); mi.mesh = st.commit(); mi.material_override = lv.get("mats").brick; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi); mi.global_position = at; mi.rotation.y = yaw
		wall = mi; wall_t = 0.0; return true
	return false

func _wall(dt: float, pl: Player) -> void:
	if wall == null: return
	wall_t += dt
	var local := wall.to_local(pl.global_position)
	if absf(local.z) < 1.1 and absf(local.x) < 1.6 or wall_t > 90.0:
		if wall_t <= 90.0: Snd.play("whisper", -14, .6); bump(.02)
		wall.queue_free(); wall = null
