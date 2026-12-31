extends Node
# dev-only: carries the recorder to the platform, puts it down and picks it up again and again with the real F key
func w(t: float) -> void: await get_tree().create_timer(t, true).timeout
func f() -> void:
	for on in [true, false]: var e := InputEventAction.new(); e.action = "use"; e.pressed = on; Input.parse_input_event(e); await w(.12)
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; await w(1.5); var L = G.level; var P: Player = G.player; P.god = true; P.riding = false; P.frozen = false; L.rec_got = true; L.take_recorder(); L._call(); await w(.3); var r: Node3D = L.tag("recorder"); var bad := 0
	for c in [Vector3(0, .1, 3.0), Vector3(-1.4, .1, 2.6), Vector3(1.2, .1, 4.2), Vector3(0, .1, 2.0), Vector3(1.5, .1, 2.2)]:
		for ang in [0.0, 1.6, 3.1, 4.7]:
			P.global_position = c; P.velocity = Vector3.ZERO; P.rotation.y = ang; P.head.rotation.x = -.7; await w(.25); await f(); await w(.1); var down := P.carrying == null
			var d := r.global_position + Vector3.UP * .2 - P.cam.global_position; P.rotation.y = atan2(-d.x, -d.z); P.head.rotation.x = atan2(d.y, Vector2(d.x, d.z).length()); await w(.12); var hint: String = P.hud.l_prompt.text; await f(); await w(.1); var up := P.carrying == r
			if not (down and up): bad += 1; print("BAD at %s ang %.1f down=%s up=%s hint='%s' rec=%s" % [c, ang, down, up, hint, r.global_position])
			if not up: P.carrying = r
	print("DONE recorder bad=", bad); get_tree().quit()
