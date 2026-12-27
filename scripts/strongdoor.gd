class_name StrongDoor
extends Node3D
## The radio room on Mission 2: barred from inside until whoever is in there decides to open it. It swings inwards and lies back against the wall.
const BACK := 2.78                       ## how far round it goes: the boltwork on its inner face has to clear the wall
var n: Node3D
var leaf: MeshInstance3D
var wheel: MeshInstance3D
var body: StaticBody3D
var open := false

static func wrap(node: Node3D) -> StrongDoor:
	var d := StrongDoor.new(); d.n = node; node.add_child(d); return d

func _ready() -> void:
	leaf = n.find_children("Leaf*", "MeshInstance3D", true, false)[0]; wheel = n.find_children("Wheel*", "MeshInstance3D", true, false)[0]; wheel.reparent(leaf)
	body = StaticBody3D.new(); body.set_meta("surf", "metal"); body.set_meta("no_mantle", true); var c := CollisionShape3D.new(); var x := BoxShape3D.new(); x.size = Vector3(1.52, 2.14, .20); c.shape = x; body.add_child(c); leaf.add_child(body); body.position = Vector3(.80, 1.08, .10)

## Everywhere at once: the host says when
func swing(quick := false) -> void:
	if open: return
	open = true; body.collision_layer = 0
	if quick: leaf.rotation.y = BACK; body.collision_layer = 16; return
	var o := leaf.global_position + Vector3.UP; Snd.here("wheel", o, 0, .9, 40, 5); var tw := create_tween(); tw.tween_property(wheel, "rotation:z", 7.5, 1.3).set_trans(Tween.TRANS_SINE); await tw.finished
	if not is_inside_tree(): return
	Snd.here("lever", o, 2, .7, 40, 5); Snd.here("door_open", o, -4, 1.0, 40, 5); tw = create_tween(); tw.tween_property(leaf, "rotation:y", BACK, 2.6).set_trans(Tween.TRANS_SINE); await tw.finished
	if is_inside_tree(): body.collision_layer = 16 # lying back against the wall it stops operators and bullets. Creatures walk by as if it were the wall
