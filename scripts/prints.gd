class_name Prints
extends Node3D
## Boot prints in the dust. Anything that is really there leaves them; nothing your mind makes up ever does.
const MAX := 110
var last := {}        ## actor -> [where his last print is, which foot]
var pool: Array[Decal] = []
var k := 0
static var _tex: Texture2D

static func boot() -> Texture2D:
	if _tex: return _tex
	var img := Image.create(64, 128, false, Image.FORMAT_RGBA8)
	for y in 128:
		for x in 64:
			var sole := Vector2((x - 32) / 24.0, (y - 44) / 42.0).length() < 1.0
			var heel := Vector2((x - 32) / 20.0, (y - 105) / 20.0).length() < 1.0
			var a := 0.0
			if sole or heel: a = .9 if (y + absi(x - 32) / 2) % 13 > 4 else .45
			img.set_pixel(x, y, Color(.008, .006, .004, a))
	_tex = ImageTexture.create_from_image(img); return _tex

func lay(at: Vector3, dir: Vector3, foot := 0, strength := 1.0) -> void:
	var d: Decal
	if pool.size() < MAX:
		d = Decal.new(); d.size = Vector3(.14, .24, .31); d.texture_albedo = boot(); d.upper_fade = .05; d.lower_fade = .05; add_child(d); pool.append(d)
	else: d = pool[k % MAX]
	k += 1
	var f := Vector3(dir.x, 0, dir.z).normalized(); if f.length() < .5: f = Vector3.FORWARD
	var side := Vector3(-f.z, 0, f.x) * (.11 if foot % 2 == 0 else -.11)
	d.modulate.a = strength; d.global_position = at + side + Vector3.UP * .03; d.rotation.y = atan2(-f.x, -f.z)

func _physics_process(_dt: float) -> void:
	for a in Net.squad() + get_tree().get_nodes_in_group("creature"):
		var p: Vector3 = a.global_position
		if not last.has(a): last[a] = [p, 0]; continue
		var move: Vector3 = p - last[a][0]
		if Vector2(move.x, move.z).length() < .72: continue
		if move.length() < 3.0 and absf(move.y) < .4: lay(p, move, last[a][1])
		last[a] = [p, last[a][1] + 1]
