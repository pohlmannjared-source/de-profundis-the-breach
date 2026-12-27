class_name ShaftMap
extends Control
## Cross-section of The Maw. The dots are the missions: click one, or step through them with up and down.
signal picked(i: int)
var level := 640
var choose := true         ## false when somebody else is choosing
var hover := -1

func _ready() -> void: focus_mode = Control.FOCUS_ALL if choose else Control.FOCUS_NONE; mouse_exited.connect(func(): hover = -1)
func _process(_d: float) -> void: queue_redraw()

## Depth to height. The upper strata get more room than their metres deserve, because that is where people go.
func depth_y(m: float) -> float:
	var k := 0.0; var a := [[0.0, 0.0], [1100.0, .55], [3000.0, .72], [6000.0, .87], [7500.0, 1.0]]
	for i in 4: if m >= a[i][0]: k = remap(minf(m, a[i + 1][0]), a[i][0], a[i + 1][0], a[i][1], a[i + 1][1])
	return 34.0 + (size.y - 50.0) * k
func dot(i: int) -> Vector2: return Vector2(size.x * .60, depth_y(G.MISSIONS[i].level))
func at(p: Vector2) -> int:
	for i in G.MISSIONS.size(): if absf(p.y - dot(i).y) < 13.0 and p.x > dot(i).x - 34.0: return i
	return -1
func now() -> int:
	for i in G.MISSIONS.size(): if G.MISSIONS[i].level == level: return i
	return 0

func _gui_input(e: InputEvent) -> void:
	if not choose: return
	if e is InputEventMouseMotion: hover = at(e.position); mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if hover >= 0 else Control.CURSOR_ARROW
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		var i := at(e.position); if i >= 0: accept_event(); _go(i)
	elif e.is_action_pressed("ui_down") or e.is_action_pressed("ui_up"):
		var i := now() + (1 if e.is_action_pressed("ui_down") else -1); if i >= 0 and i < G.MISSIONS.size(): accept_event(); _go(i)
func _go(i: int) -> void: if i != now(): Snd.play("ui", -4, 1.0, "UI"); picked.emit.call_deferred(i)

func _draw() -> void:
	var s := size; var t := Time.get_ticks_msec() * .001; var c := Color(.30, .85, .75); draw_rect(Rect2(Vector2.ZERO, s), Color(.01, .03, .032)); var L := [["INFRASTRUCTURE", 1100, Color(1, .72, .3)], ["KARST MAZE", 3000, c], ["FOSSILIZED VOID", 6000, c], ["ANOMALY", 7500, Color(.8, .2, .2)]]; var y0 := 34.0; var cx := s.x * .60
	for i in 26: draw_line(Vector2(0, i * s.y / 25), Vector2(s.x, i * s.y / 25), Color(c, .06))
	for q in L:
		var y1 := depth_y(q[1]); draw_line(Vector2(0, y1), Vector2(s.x, y1), Color(q[2], .35)); draw_string(G.font_b, Vector2(12, y0 + 24), q[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, q[2]); draw_string(G.mono, Vector2(12, y0 + 42), "to -%d m" % q[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(q[2], .7)); y0 = y1
	var pl := PackedVector2Array(); var pr := PackedVector2Array()
	for i in 90: var f := i / 89.0; var y := 30.0 + f * (s.y - 40); var w := 20.0 + f * 40.0 + sin(f * 31.0) * 8.0 + sin(f * 77.0) * 4.0; pl.append(Vector2(cx - w, y)); pr.append(Vector2(cx + w + sin(f * 50.0) * 7.0, y))
	draw_polyline(pl, Color(c, .8), 2, true); draw_polyline(pr, Color(c, .8), 2, true); var last := dot(G.MISSIONS.size() - 1); draw_line(Vector2(cx, 30), Vector2(cx, last.y + 20), Color(1, 1, 1, .4), 1)
	for i in G.MISSIONS.size():
		var q: Dictionary = G.MISSIONS[i]; var on: bool = q.level == level; var hv: bool = i == hover and not on; var p := dot(i); var k := fmod(t * .6, 1.0); var col := Color(1, .45, .12) if on else Color.WHITE if hv else c
		if not choose and not on: continue
		var tx := Vector2(cx + 46, p.y + 6); var tw := G.font_b.get_string_size(q.title, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x
		draw_rect(Rect2(tx.x - 7, p.y - 13, tw + 14, 26), Color(.01, .03, .032, .92)); draw_line(p + Vector2(9, 0), Vector2(tx.x - 8, p.y), Color(col, .55), 1.0); if on or hv: draw_rect(Rect2(tx.x - 7, p.y - 13, tw + 14, 26), Color(col, .8), false, 1.0)
		draw_string(G.font_b, tx, q.title, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color(1, .72, .35) if on else col); draw_circle(p, 12.0, Color(.01, .03, .032)); draw_arc(p, 9.0, 0, TAU, 28, col, 2.0, true)
		if on: draw_arc(p, 9 + k * 20, 0, TAU, 32, Color(1, .4, .1, 1 - k), 2, true)
		if on or G.progress[q.id]: draw_circle(p, 5.5 if on else 4.0, col)
	draw_string(G.mono, Vector2(12, 20), "THE MAW / SECTION A-A", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(c, .8)); if choose: draw_string(G.font, Vector2(12, s.y - 12), "Click a level to read its briefing", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(1, 1, 1, .55))
	if has_focus(): draw_rect(Rect2(Vector2.ONE, s - Vector2.ONE * 2), Color(1, .72, .3, .35), false, 1.0)
