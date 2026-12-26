class_name TitleScene
extends Node3D
## Background for the title: the hoist sinking down the shaft, forever.
var over := false
var dark := true
var segs: Array[Node3D] = []
var cam := Camera3D.new()
var t := 0.0
var cage: Node3D
func start(_c: int) -> void:
	var L := LevelLoader.new(); add_child(L); var e := L.make_env("mission1"); G.env_quality(e); e.ambient_light_energy = .05; var we := WorldEnvironment.new(); we.environment = e; add_child(we); cage = LevelLoader.fetch("cage").instantiate(); add_child(cage)
	for i in 6: var s: Node3D = LevelLoader.fetch("shaftseg").instantiate(); add_child(s); s.position.y = -30 + i * 10; s.scale = Vector3(1.9, 1.0, 1.9); segs.append(s); if i % 2 == 0: var l := OmniLight3D.new(); l.position = Vector3(1.9, 2.5, 1.6); l.light_color = Color(1, .62, .3); l.light_energy = 2.5; l.omni_range = 9; l.light_energy = 4.5; l.omni_range = 13; s.add_child(l)
	var o := OmniLight3D.new(); o.position = Vector3(0, 2.3, 0); o.light_color = Color(1, .7, .4); o.light_energy = 3.5; o.omni_range = 6; o.shadow_enabled = true; add_child(o)
	for x in [-1.3, 1.3]: var s := SpotLight3D.new(); s.position = Vector3(x, 3.0, 1.6); s.rotation = Vector3(-.5, PI, 0); s.spot_range = 14; s.spot_angle = 30; s.light_energy = 5; s.light_color = Color(.85, .92, 1); add_child(s)
	cam.fov = 70; add_child(cam); cam.current = true; Snd.bed("music", "mus_menu", -5, "Music"); Snd.bed("amb", "hoist", -19); _process(0)
func _process(dt: float) -> void:
	t += dt; cage.rotation.z = sin(t * .7) * .004; cage.position.y = sin(t * 5.1) * .006
	for s in segs: s.position.y += dt * 1.6; if s.position.y > 28: s.position.y -= 60
	cam.position = Vector3(-1.5 + sin(t * .13) * .25, 2.7 + sin(t * .17) * .25, 4.1); cam.look_at(Vector3(-2.0, 1.75, 0))
