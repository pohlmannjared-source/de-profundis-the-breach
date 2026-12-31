class_name Pack
extends Object
## How they hunt together. They only know what they have heard, but they tell each other: one keeps coming, the
## others go quiet, get round in front and wait. You can hear it being arranged: three quick clicks is "here",
## two in answer from somewhere else is "going round", and after that the soft double tick is something waiting.

const REACH := 26.0
static var last := -99.0          ## when anybody last called
static var calls := 0             ## for the tests
static var heard: Array = []      ## the last sounds that mattered: [position, time]

static func now() -> float: return Engine.get_physics_frames() / 60.0
static func note(p: Vector3) -> void:
	if heard.size() and heard[-1][0].distance_to(p) < 1.2 and now() - heard[-1][1] < 1.0: return
	heard.append([p, now()]); if heard.size() > 6: heard.pop_front()
## Where somebody who made these sounds is likely to be in a few seconds.
static func ahead(p: Vector3) -> Vector3:
	for i in range(heard.size() - 1, -1, -1):
		var h: Array = heard[i]; var dt: float = now() - h[1]; var d: Vector3 = p - h[0]; d.y = 0
		if dt > 9.0 or dt < 0.0: break
		if d.length() > 2.5: return p + d.normalized() * clampf(d.length() / maxf(dt, .5) * 4.0, 3.0, 9.0)
	return p

static func _can(c: Creature) -> bool: return c.alive and not c.puppet and not c.glass and not c.held and c.kind not in [Creature.MATRIARCH, Creature.INFECTED, Creature.LONGMAN]

## `c` has just heard something worth killing. Everyone awake and near enough gets a part to play.
static func rally(c: Creature, pos: Vector3) -> void:
	if not is_instance_valid(c) or not _can(c) or now() - last < 9.0 and now() >= last: return
	var all := c.get_tree().get_nodes_in_group("creature").filter(func(q): return _can(q) and q.st in [Creature.WANDER, Creature.LISTEN, Creature.HUNT] and q.global_position.distance_to(c.global_position) < REACH and absf(q.global_position.y - c.global_position.y) < 5.0)
	if all.size() < 2: return
	last = now(); calls += 1; all.sort_custom(func(a, b): return a.global_position.distance_squared_to(pos) < b.global_position.distance_squared_to(pos))
	# the young are noisy and quick: they drive. The adults go round
	all.sort_custom(func(a, b): return int(a.kind == Creature.ADULT) < int(b.kind == Creature.ADULT) if a.kind != b.kind else a.global_position.distance_squared_to(pos) < b.global_position.distance_squared_to(pos))
	var go: int = clampi(all.size() / 2, 1, 2); var ring := all.slice(all.size() - go); var drive := all.slice(0, all.size() - go); c.say(3, 0.0)
	for q in drive: if q.st != Creature.HUNT: q.st = Creature.LISTEN; q.target = pos; q.timer = randf_range(5, 7); q.heard_t = 0.0
	var from: Vector3 = drive[0].global_position; var used := []; var to := ahead(pos); var i := 0
	for q in ring:
		var s := _spot(q, pos, to, from, used); if s == Vector3.INF: continue
		used.append(s); q.st = Creature.FLANK; q.target = s; q.timer = 16.0; q.after = pos; q.say(2, .9 + .8 * i); i += 1

## Somewhere out of sight, off to the side or in front of where the prey is going, that can be reached without walking past it.
static func _spot(c: Creature, pos: Vector3, to: Vector3, from: Vector3, used: Array) -> Vector3:
	var map := c.get_world_3d().navigation_map; var sp := c.get_world_3d().direct_space_state; var best := Vector3.INF; var bs := -1e9; var away := (to - from); away.y = 0; away = away.normalized()
	for r in [5.5, 8.5, 12.0]:
		for i in 12:
			var d := Vector3(cos(i * TAU / 12), 0, sin(i * TAU / 12)); var p := NavigationServer3D.map_get_closest_point(map, to + d * float(r)); if absf(p.y - pos.y) > 2.5 or p.distance_to(to) < 4.0 or used.any(func(u): return u.distance_to(p) < 5.0): continue
			var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * .8, pos + Vector3.UP * 1.4, 1); var hid := not sp.intersect_ray(q).is_empty(); var q2 := PhysicsRayQueryParameters3D.create(p + Vector3.UP * .8, to + Vector3.UP * 1.4, 1); var hid2 := not sp.intersect_ray(q2).is_empty()
			var s := d.dot(away) * 3.0 + (4.0 if hid else 0.0) + (1.5 if hid2 else 0.0) - absf(float(r) - 8.0) * .2 - c.global_position.distance_to(p) * .08 + randf() * .8
			if s <= bs: continue
			var path := NavigationServer3D.map_get_path(map, c.global_position, p, true); if path.size() < 2 or path[-1].distance_to(p) > 1.5: continue
			var l := 0.0; var close := 99.0
			for k in path.size() - 1: l += path[k].distance_to(path[k + 1]); close = minf(close, Geometry3D.get_closest_point_to_segment(pos, path[k], path[k + 1]).distance_to(pos))
			if l > 42.0 or close < 3.2: continue
			bs = s; best = p
	return best

## One springs, they all do.
static func spring(c: Creature, pos: Vector3) -> void:
	for q in c.get_tree().get_nodes_in_group("creature"):
		if q != c and _can(q) and q.st in [Creature.FLANK, Creature.AMBUSH] and q.global_position.distance_to(c.global_position) < REACH: q.st = Creature.HUNT; q.target = pos; q.heard_t = 0.0; q.timer = 0.0

## They have lost it: look round the next corner, each somewhere different, instead of standing about.
static func search(c: Creature) -> Vector3:
	var map := c.get_world_3d().navigation_map; var others := c.get_tree().get_nodes_in_group("creature").filter(func(q): return q != c and q.alive).map(func(q): return q.target); var base := ahead(heard[-1][0]) if heard.size() and now() - heard[-1][1] < 25.0 and heard[-1][0].distance_to(c.global_position) < 18.0 else c.global_position; var best := c.global_position; var bs := -1e9
	for i in 10:
		var p := NavigationServer3D.map_get_closest_point(map, base + Vector3(cos(i * .63 + randf()), 0, sin(i * .63 + randf())) * randf_range(3.5, 8.0)); if absf(p.y - c.global_position.y) > 2.0: continue
		var s := randf() * 2.0; for o in others: s -= maxf(0.0, 5.0 - (o as Vector3).distance_to(p)) * .6
		s -= maxf(0.0, 2.5 - p.distance_to(c.global_position)) * 2.0; if s > bs: bs = s; best = p
	return best
