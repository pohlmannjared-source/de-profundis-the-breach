extends Node3D
# dev-only: loads a level, places props, takes pictures. args after --: level x,y,z,tx,ty,tz ...
func _ready():
	var t := Time.get_ticks_msec()
	RenderingServer.render_loop_enabled = false
	var a := OS.get_cmdline_user_args(); var L = load("res://scripts/level_loader.gd").new(); add_child(L); L.build(a[0], self)
	var env := WorldEnvironment.new(); env.environment = L.make_env(a[0]); add_child(env); env.environment.volumetric_fog_enabled = false; get_viewport().positional_shadow_atlas_size = 1024
	var cam := Camera3D.new(); cam.fov = 72; add_child(cam); cam.current = true
	var sp := SpotLight3D.new(); sp.light_energy = 6; sp.spot_range = 22; sp.spot_angle = 28; sp.light_color = Color(1,.95,.86); sp.position = Vector3(.2,-.15,0)
	if a[0] != "hub": cam.add_child(sp)
	print("built ", Time.get_ticks_msec() - t)
	for k in range(1, a.size()):
		var f := a[k].split(","); cam.look_at_from_position(Vector3(float(f[0]),float(f[1]),float(f[2])), Vector3(float(f[3]),float(f[4]),float(f[5])))
		await get_tree().process_frame; await get_tree().process_frame
		for i in 2: RenderingServer.force_draw(false)
		get_viewport().get_texture().get_image().save_jpg("/tmp/v%d.jpg" % k); print("shot ", k, " ", Time.get_ticks_msec() - t)
	get_tree().quit()
