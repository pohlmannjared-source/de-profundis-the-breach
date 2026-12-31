extends "res://tools/weptest.gd"
func mission1() -> void:
	for i in 3:
		var a: Vector3 = G.level.m("co%d" % (i + 1)) + Vector3.UP * .6; var b: Vector3 = G.level.m("cv%d" % (i + 1)) + Vector3.UP * .6; var h := P()._hit(a, b + (b - a).normalized() * 3.0); print("#crack ", i + 1, " open for ", a.distance_to(h.position) if h else 99, " of ", a.distance_to(b))
	for q in G.level.L.bodies: print("#body ", q[2], " ", q[0].global_position.snapped(Vector3.ONE * .01))
