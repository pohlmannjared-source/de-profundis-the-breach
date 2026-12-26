class_name Bulkhead
extends Node3D
## Pressure door: turn the wheel quietly, or take it off its hinges with a charge.
var n: Node3D
var leaf: MeshInstance3D
var wheel: MeshInstance3D
var open := false
signal opened(loud: bool)
static func wrap(node: Node3D) -> Bulkhead:
	var d := Bulkhead.new(); d.n = node; node.add_child(d); d.leaf = node.find_children("Leaf", "MeshInstance3D", true, false)[0]; d.wheel = node.find_children("Wheel", "MeshInstance3D", true, false)[0]; return d
func turn(p: float) -> void: wheel.rotation.z = -p * TAU * 2.0
func swing(quiet := true) -> void:
	if open: return
	open = true; Snd.here("door_open", global_position + Vector3.UP, 0); G.make_noise(global_position, 11.0 if quiet else 40.0, self); var t := create_tween(); t.tween_property(leaf, "rotation:y", deg_to_rad(-112), 2.6).set_trans(Tween.TRANS_SINE); opened.emit(false)
func blast() -> void:
	if open: return
	open = true; for b in leaf.find_children("*", "StaticBody3D", true, false): b.queue_free()
	var c := n.to_global(Vector3(0, 1.2, .3)); FX.explosion(c, 1.2); G.make_noise(c, 95.0, self); var p: Player = G.player; if p: var d := p.global_position.distance_to(c); p.shake = clampf(3.0 - d * .2, 0, 2.2); if d < 5.5: p.hurt((5.5 - d) * 26.0, c)
	var t := create_tween(); t.set_parallel(); t.tween_property(leaf, "position", leaf.position + Vector3(.7, .10, -3.4), .55).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC); t.tween_property(leaf, "rotation", Vector3(-PI / 2 + .03, .4, 0), .6).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT); opened.emit(true)
