class_name ShaftMap
extends Control
## Cross-section of The Maw for the briefing.
var level := 640
func _process(_d: float) -> void: queue_redraw()
func _draw() -> void:
	var s := size; var t := Time.get_ticks_msec() * .001; var c := Color(.30, .85, .75); draw_rect(Rect2(Vector2.ZERO, s), Color(.01, .03, .032)); var L := [["INFRASTRUCTURE LAYER", 1000, Color(1, .72, .3)], ["KARST MAZE", 3000, c], ["FOSSILIZED VOID", 6000, c], ["ANOMALY", 7500, Color(.8, .2, .2)]]; var y0 := 34.0
	for i in 26: draw_line(Vector2(0, i * s.y / 25), Vector2(s.x, i * s.y / 25), Color(c, .06))
	for q in L:
		var y1: float = 34.0 + (s.y - 50) * sqrt(q[1] / 7500.0); draw_line(Vector2(0, y1), Vector2(s.x, y1), Color(q[2], .35)); draw_string(G.font_b, Vector2(12, y0 + 24), q[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, q[2]); draw_string(G.mono, Vector2(12, y0 + 42), "to -%d m" % q[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(q[2], .7)); y0 = y1
	var pl := PackedVector2Array(); var pr := PackedVector2Array()
	for i in 90: var f := i / 89.0; var y := 30.0 + f * (s.y - 40); var w := 20.0 + f * 46.0 + sin(f * 31.0) * 8.0 + sin(f * 77.0) * 4.0; pl.append(Vector2(s.x * .66 - w, y)); pr.append(Vector2(s.x * .66 + w + sin(f * 50.0) * 7.0, y))
	draw_polyline(pl, Color(c, .8), 2, true); draw_polyline(pr, Color(c, .8), 2, true); draw_line(Vector2(s.x * .66, 30), Vector2(s.x * .66, 30 + (s.y - 40) * .42), Color(1, 1, 1, .4), 1)
	for q in G.MISSIONS:
		var on: bool = q.level == level
		if not on and not G.progress[q.id]: continue
		var p := Vector2(s.x * .66, 34.0 + (s.y - 50) * sqrt(q.level / 7500.0)); var k := fmod(t * .6, 1.0)
		if on: draw_arc(p, 6 + k * 26, 0, TAU, 32, Color(1, .4, .1, 1 - k), 2, true); draw_string(G.mono, p + Vector2(22, 6), "LEVEL %d" % q.level, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1, .7, .4))
		draw_circle(p, 5 if on else 3, Color(1, .45, .12) if on else Color(c, .8))
	draw_string(G.mono, Vector2(12, 20), "THE MAW / SECTION A-A", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(c, .8))
