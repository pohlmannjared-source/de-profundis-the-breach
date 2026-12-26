class_name SlideDoor
extends Node3D
## Powered sliding door. Opens for the player when unlocked.
var n: Node3D
var l: MeshInstance3D
var r: MeshInstance3D
var locked := false
var k := 0.0
var was := false
static func wrap(node: Node3D, lock := false) -> SlideDoor:
	var d := SlideDoor.new(); d.n = node; node.add_child(d); d.l = node.find_children("LeafL", "MeshInstance3D", true, false)[0]; d.r = node.find_children("LeafR", "MeshInstance3D", true, false)[0]; d.locked = lock; return d
func _physics_process(dt: float) -> void:
	var p: Node3D = G.player if is_instance_valid(G.player) else null; var want: bool = not locked and p != null and p.global_position.distance_to(global_position) < 2.6
	if want != was: was = want; Snd.here("slide", global_position + Vector3.UP, -4)
	var o := k; k = move_toward(k, 1.0 if want else 0.0, dt * 1.7)
	if k != o: var e := k * k * (3 - 2 * k); l.position.x = -.86 * e; r.position.x = .86 * e
