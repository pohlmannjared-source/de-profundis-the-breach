extends Node
# dev-only: floods a level on foot with the game's own collision. Reports markers nobody can reach and anything a climb opens up that it should not.
# args: level=<name> walk [doors] ; "doors" removes doors and gates first
const S := .25
var P: Player
var fits := {}
func fit(p: Vector3, h: float) -> bool:
	var k := [Vector3i((p * 20).round()), h > 1.2]
	if not fits.has(k): fits[k] = P._fits(p, h)
	return fits[k]
func flr(p: Vector3) -> Dictionary: # thin rays can slip through seams that a body cannot
	var h := P._floor_at(p, .58, 3.2); var h2 := P._floor_at(p + Vector3(.037, 0, .029), .58, 3.2)
	if h.is_empty(): h = h2
	elif h2 and h2.position.y > h.position.y + .3: h = h2
	if h: h.position = Vector3(p.x, h.position.y, p.z)
	return h
func key(p: Vector3) -> Vector3i: return Vector3i(roundi(p.x / S), roundi(p.y / .25), roundi(p.z / S))
func flood(starts: Array, mantle: bool) -> Dictionary:
	var seen := {}; var q := []; for s in starts:
		var f := P._floor_at(s, .8, 3.0)
		if f: var z := Vector3(roundf(f.position.x / S) * S, f.position.y, roundf(f.position.z / S) * S); seen[key(z)] = z; q.append(z)
	var i := 0; var dirs := []; for a in 8: dirs.append(Vector3(sin(a * PI / 4), 0, cos(a * PI / 4)))
	while i < q.size():
		var c: Vector3 = q[i]; i += 1
		if i % 3000 == 0: await get_tree().process_frame
		for d in dirs:
			var n: Vector3 = c + d * S * (1.0 if absf(d.x) < .01 or absf(d.z) < .01 else 1.41421); var f := flr(n)
			if f:
				var t: Vector3 = f.position; var dy := t.y - c.y; var k := key(t)
				if not seen.has(k):
					var mid := c.lerp(t, .5); mid.y = maxf(c.y, t.y) + .02
					if fit(t + Vector3.UP * .03, 1.0) and fit(mid, 1.0) and (dy < .22 or fit(c + Vector3.UP * (dy + .05), 1.0)):
						seen[k] = t; q.append(t); par[k] = key(c); if dy < -.9: drops.append([c, t])
			if mantle:
				var l := P.find_ledge(c + Vector3.UP * .01, d)
				if l.size() > 0:
					var g := Vector3(roundf(l.c.x / S) * S, l.c.y, roundf(l.c.z / S) * S); var gf := P._floor_at(g, .3, .4); var e: Vector3 = gf.position if gf and fit(gf.position + Vector3.UP * .03, 1.0) else l.c; var k2 := key(e)
					if not seen.has(k2): seen[k2] = e; q.append(e); how[k2] = [c, l]; par[k2] = key(c)
	return seen
var how := {}
var par := {}
var drops := []
func has(s: Dictionary, p: Vector3) -> bool:
	for v in s.values(): if Vector2(v.x - p.x, v.z - p.z).length() < 1.3 and absf(v.y - p.y) < 1.9: return true
	return false
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; await get_tree().create_timer(1.5, true).timeout; P = G.player; var L = G.level; P.collision_layer = 0; P.set_physics_process(false); var st: Vector3 = P.global_position
	for c in get_tree().get_nodes_in_group("creature"): c.collision_layer = 0
	if "hoist" in L and L.hoist and G.main.where == "mission1": L.set_process(false); L.set_physics_process(false); L.hoist.set_physics_process(false); L.hoist.set_process(false); L.hoist.n.position.y = 0.0; st = Vector3(0, .1, 2.3)
	if "doors" in OS.get_cmdline_user_args():
		if G.level.get("blast"): G.level.blast.swing(); await get_tree().create_timer(3.0, true).timeout
		for n in get_tree().root.find_children("*", "StaticBody3D", true, false):
			var nm := String(n.get_parent().name); if nm.begins_with("Leaf") or nm.begins_with("Gate") or nm.begins_with("Wheel") or (String(n.get_parent().get_parent().name).to_lower().contains("slide") and nm.contains("eaf")): n.collision_layer = 0
	if "doors" in OS.get_cmdline_user_args(): for n in get_tree().root.find_children("*", "Node3D", true, false): if n is SlideDoor: n.set_physics_process(false); n.l.position.y = 50; n.r.position.y = 50
	await get_tree().physics_frame; await get_tree().physics_frame
	for a in 2: PhysicsServer3D.set_active(true)
	if false:
		var o: Vector3 = L.m("door_out"); var i_: Vector3 = L.m("door_in")
		for q in 15: var p: Vector3 = o.lerp(i_, q / 14.0); var f := flr(p); print("cells door %s floor %s fit %s" % [p.snapped(Vector3.ONE * .01), f.position.y if f else null, P._fits(p, 1.0)]); var s := CapsuleShape3D.new(); s.radius = .27; s.height = 1.0; var qq := PhysicsShapeQueryParameters3D.new(); qq.shape = s; qq.collision_mask = 37; qq.transform.origin = p + Vector3.UP * .55; for r in P.get_world_3d().direct_space_state.intersect_shape(qq, 3): print("cells    hits ", r.collider.get_parent().name, " ", r.collider.name)
	var mk: Dictionary = L.L.marks; var starts := [st]; if G.main.where == "mission1": starts.append(Vector3(0, .1, 0))
	var a0 := await flood(starts, false); var a1 := await flood(starts, true)
	if "doors" in OS.get_cmdline_user_args() and mk.has("rap_bot"): starts.append(mk.rap_bot); if mk.has("door_in"): starts.append(mk.door_in)
	if "doors" in OS.get_cmdline_user_args(): a0 = await flood(starts, false); a1 = await flood(starts, true)
	print("cells on foot %d, with climbing %d" % [a0.size(), a1.size()])
	var lost := []; var opened := []
	for k in mk:
		var h0 := has(a0, mk[k]); var h1 := has(a1, mk[k])
		if not h1: lost.append(k)
		elif not h0: opened.append(k)
	for k in lost:
		var bd := 99.0; for v in a1.values(): bd = minf(bd, v.distance_to(mk[k]))
		print("  nearest standing room to %s: %.1f m" % [k, bd])
	print("not reachable at all: ", lost); print("only by climbing: ", opened)
	for k in opened:
		var kk0 = null; for q in a1: if Vector2(a1[q].x - mk[k].x, a1[q].z - mk[k].z).length() < .6 and absf(a1[q].y - mk[k].y) < 1.5: kk0 = q; break
		var tr := ""; var n := 0
		while kk0 != null and n < 60: tr = "%s%s " % [("*" if how.has(kk0) else ""), a1[kk0].snapped(Vector3.ONE * .1)] + tr; kk0 = par.get(kk0); n += 1; if a0.has(kk0): break
		print("  path to %s: %s" % [k, tr])
	var sky := 0; var lowest := 0.0; var ex := []; for v in a1.values():
		lowest = minf(lowest, v.y)
		if P._hit(v + Vector3.UP * .3, v + Vector3.UP * 60).is_empty(): sky += 1; if ex.size() < 5: ex.append(v.snapped(Vector3.ONE * .1))
	print("cells with nothing overhead: ", sky, " ", ex, " lowest ", lowest)
	var groups := []; for k in a1:
		if a0.has(k) or a0.has(k + Vector3i(0, 1, 0)) or a0.has(k - Vector3i(0, 1, 0)): continue
		var v: Vector3 = a1[k]; var g0 = null
		for g in groups: if (g[0] as AABB).grow(.45).has_point(v): g0 = g; break
		if g0: g0[0] = (g0[0] as AABB).expand(v); g0[1] += 1
		else: groups.append([AABB(v, Vector3.ZERO), 1])
	for k in how:
		var a: Vector3 = how[k][0]; var b: Vector3 = how[k][1].c; if not a0.has(key(b)) and P._hit(a + Vector3.UP * 1.15, b + Vector3.UP * 1.15): print("  THROUGH? %s -> %s top %.2f over %s hits %s" % [a.snapped(Vector3.ONE * .01), b.snapped(Vector3.ONE * .01), how[k][1].top, how[k][1].over, P._hit(a + Vector3.UP * 1.15, b + Vector3.UP * 1.15).collider.get_parent().name])
	groups.sort_custom(func(x, y): return x[1] > y[1]); for g in groups.slice(0, 14): print("  new area cells=%d from %s to %s" % [g[1], g[0].position.snapped(Vector3.ONE * .1), g[0].end.snapped(Vector3.ONE * .1)])
	var dg := []; for d in drops:
		var g0 = null
		for g in dg: if (g[0] as AABB).grow(1.0).has_point(d[1]): g0 = g; break
		if g0: g0[0] = (g0[0] as AABB).expand(d[1])
		else: dg.append([AABB(d[1], Vector3.ZERO), d])
	for g in dg: print("  drop to %s..%s from %s, way back: %s" % [g[0].position.snapped(Vector3.ONE * .1), g[0].end.snapped(Vector3.ONE * .1), g[1][0].snapped(Vector3.ONE * .1), await flood_until(g[1][1], g[1][0])])
	# every perch, for real: stand on it and try to leave with the actual controls
	P.collision_layer = 2; P.set_physics_process(true); P.god = true; P.frozen = false; P.riding = false; L.set_process(false); L.set_physics_process(false); var stuck := []; var n_ := 0
	var ks := how.keys(); ks.shuffle()
	for k in ks.slice(0, 260):
		var c: Vector3 = how[k][1].c; if how[k][1].over: continue
		n_ += 1; var free_ := false
		for a in 8:
			P.global_position = c; P.velocity = Vector3.ZERO; P.rotation.y = a * PI / 4; P.mant = {}
			ev("fwd", true); ev("jump", true); for q in 50: await get_tree().physics_frame
			ev("fwd", false); ev("jump", false); if Vector2(P.global_position.x - c.x, P.global_position.z - c.z).length() > .9: free_ = true; break
		if not free_: stuck.append(c.snapped(Vector3.ONE * .1))
	print("perches tested %d, stuck on %d: %s" % [n_, stuck.size(), stuck]); get_tree().quit()
func ev(a: String, on: bool) -> void: var e := InputEventAction.new(); e.action = a; e.pressed = on; Input.parse_input_event(e)
func flood_until(a: Vector3, b: Vector3) -> bool:
	var seen := {key(a): a}; var q := [a]; var i := 0
	while i < q.size() and i < 9000:
		var c: Vector3 = q[i]; i += 1
		if c.distance_to(b) < .6: return true
		for n in 8:
			var d := Vector3(sin(n * PI / 4), 0, cos(n * PI / 4)); var f := flr(c + d * .3); var t = f.position if f else null
			if t == null or not fit(t + Vector3.UP * .03, 1.0): var l := P.find_ledge(c + Vector3.UP * .01, d); t = l.c if l.size() > 0 else null
			if t != null and not seen.has(key(t)): seen[key(t)] = t; q.append(t)
	return false
