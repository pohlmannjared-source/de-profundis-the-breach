extends Node3D
# dev-only: a lit floor to look at things on. args after --: stand <script name of a function here> ...
var cam := Camera3D.new()
func _ready() -> void:
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(.03, .035, .04); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(.6, .68, .75); e.ambient_light_energy = .35; e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.tonemap_exposure = 1.3; var w := WorldEnvironment.new(); w.environment = e; add_child(w)
	for l in [[Vector3(-2, 2.6, 2.4), Color(1, .92, .82), 5.0], [Vector3(2.4, 1.4, 1.4), Color(.6, .76, 1), 3.0], [Vector3(.4, 2.4, -2.4), Color.WHITE, 5.0]]: var o := OmniLight3D.new(); o.position = l[0]; o.light_color = l[1]; o.light_energy = l[2]; o.omni_range = 9; add_child(o)
	var f := MeshInstance3D.new(); var p := PlaneMesh.new(); p.size = Vector2(30, 30); f.mesh = p; f.material_override = load("res://materials/concrete.tres"); add_child(f); add_child(cam); cam.current = true; cam.fov = 40
	var a := OS.get_cmdline_user_args(); await call(a[0]); get_tree().quit()
func snap(n: String, from: Vector3, to: Vector3, fov := 40.0) -> void:
	cam.fov = fov; cam.look_at_from_position(from, to); for i in 4: await get_tree().process_frame
	await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("/tmp/st_%s.jpg" % n, .92); print("snap ", n)
func inf(x: float, z := 0.0) -> InfectedRig: var r := InfectedRig.new(); add_child(r); r.position = Vector3(x, 0, z); r.rotation.y = 0.0; r.set_process(false); return r
func step(r: CreatureRig, n := 40, dt := .05) -> void: for i in n: r._process(dt)
func infected() -> void:
	var s := [["idle", 0], ["walk", 1.1], ["run", 4.0], ["claw", 0], ["wrench", 0], ["dead", 0], ["prone", 0], ["noarm", 1.0], ["work", 0]]; var i := 0
	for q in s:
		var r := inf(-4.8 + i * 1.2); r.look_n = i % 5; r.dress([0, 0, 2, 0, 0, 1, 3, 0, 4][i]); r.speed = q[1]; r.t = 3.0
		match q[0]:
			"walk": r.hold(true)
			"run": r.alert = 1.0
			"claw": r.strike = .34; r.alert = 1.0
			"wrench": r.hold(true); r.hit_l = true; r.strike = .42; r.alert = 1.0
			"dead": r.dead = 1.0; r.side = 1
			"prone": r.dead = 1.0; r.side = -1
			"noarm": r.lose(); r.hold(true); r.alert = .6
			"work": r.mode = "work"; r.hold(true)
		step(r, 33); i += 1
	await snap("inf1", Vector3(-3.0, 1.5, 4.6), Vector3(-3.0, .85, 0), 46); await snap("inf2", Vector3(2.2, 1.6, 5.0), Vector3(2.4, .7, 0), 48); await snap("inf3", Vector3(-4.6, 1.55, 1.5), Vector3(-4.8, 1.3, 0), 40); await snap("inf4", Vector3(-3.0, 1.6, -4.6), Vector3(-3.0, .85, 0), 46)

func weps() -> void:
	var i := 0
	for n in ["fireaxe", "machete", "wrench"]:
		var g := WeaponModel.create(n, {}); add_child(g); g.position = Vector3(-.5 + i * .5, 1.2, 0); g.rotation = Vector3(PI / 2, .5, 0); i += 1
	await snap("w1", Vector3(0, 1.3, 1.5), Vector3(0, 1.25, 0), 50)
