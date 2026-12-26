class_name Target
extends Node3D
## Steel silhouette. Falls when hit hard enough.
var n: Node3D
var hp := 20.0
var up := true
var body: Area3D
signal down
static func wrap(node: Node3D) -> Target:
	var t := Target.new(); t.n = node; node.add_child(t); t.body = Area3D.new(); t.body.collision_layer = 16; t.body.collision_mask = 0; t.body.set_meta("surf", "metal"); var c := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = Vector3(.56, 1.28, .08); c.shape = b; t.body.add_child(c); t.add_child(t.body); t.body.position.y = 1.0; return t
func bullet(d: float, pos: Vector3, _dir: Vector3, _o: Object) -> void:
	if not up: return
	hp -= d; Snd.at("impact_metal", pos, 0, randf_range(.9, 1.2)); if hp <= 0: up = false; body.collision_layer = 0; create_tween().tween_property(n, "rotation:x", -PI / 2 + .05, .5).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT); down.emit()
func reset() -> void: hp = 20; up = true; body.collision_layer = 16; create_tween().tween_property(n, "rotation:x", 0.0, .4)
