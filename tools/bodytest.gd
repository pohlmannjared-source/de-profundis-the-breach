extends "res://tools/econtest.gd"
# dev-only: every body has something at its back, or lies flat
func _go() -> void:
	var L = G.level; P().god = true; await w(.6); var bad := 0
	for q in L.L.bodies:
		if q[2] == "web": continue
		var o = q[0]; var p: Vector3 = o.global_position; q[1].collision_layer = 0; var r := ""; var miss := 0
		if q[2] == "dead":
			var f: Vector3 = o.global_basis.z.normalized(); var s: Vector3 = o.global_basis.x.normalized()
			for y in [.30, .50, .70, .85]:
				for k in [-.14, 0.0, .14]:
					var a: Vector3 = p + Vector3.UP * y + s * k + f * .30; var h = P()._hit(a, a - f * 1.6); var d: float = a.distance_to(h.position) - .30 if h else 9.0; r += "%.2f " % d; if absf(d - o.back() * o.scale.z) > .20 or not (h.collider.get_child(0).shape is ConcavePolygonShape3D): miss += 1
		else:
			for k in [-.8, 0.0, .8]: var a: Vector3 = p + o.global_basis.z.normalized() * float(k); var h = P()._hit(a + Vector3.UP * .5, a + Vector3.DOWN * .8); r += "%.2f " % ((h.position.y - p.y) if h else 9.0)
		q[1].collision_layer = 1; if miss > 0: bad += 1
		print("#  ", q[2], " ", p.snapped(Vector3.ONE * .1), "  ", r, "  <<<" if miss > 0 else "")
	ok(bad == 0, "%d bodies" % L.L.bodies.size())
func mission1() -> void: await _go()
func mission2() -> void: await _go()
func mission3() -> void: await _go()
func mission4() -> void: await _go()
