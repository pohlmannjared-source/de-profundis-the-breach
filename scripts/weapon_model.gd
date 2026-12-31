class_name WeaponModel
extends Node3D
## Assembles a weapon from its parts and fitted attachments. Forward is -Z, bore line is y = 0.

var id := ""
var parts := {}
var rest := {}
var muzzle := Vector3.ZERO
var sight := .0635
var optic := "none"
var suppressed := false
var lamp: SpotLight3D
var lamp_mesh: MeshInstance3D

const MOUNT := {
	"carbine": {"top": Vector3(0, .033, .0), "muzzle": Vector3(0, 0, -.420), "under": Vector3(0, -.026, -.325), "light": Vector3(.006, 0, -.31)},
	"shotgun": {"top": Vector3(0, .0395, -.01), "muzzle": Vector3(0, .012, -.52), "light": Vector3(.002, -.004, -.42)},
	"smg": {"top": Vector3(0, .029, -.01), "muzzle": Vector3(0, -.001, -.352), "light": Vector3(.002, -.004, -.20)},
	"marksman": {"top": Vector3(0, .036, -.01), "muzzle": Vector3(0, 0, -.636), "light": Vector3(.004, 0, -.36)},
	"lmg": {"top": Vector3(0, .050, .02), "muzzle": Vector3(0, 0, -.606), "light": Vector3(.006, -.006, -.36)},
	"pistol": {"top": Vector3.ZERO, "muzzle": Vector3(0, .018, -.106), "light": Vector3(-.024, -.031, -.065)}}

static func create(wid: String, att: Dictionary) -> WeaponModel:
	var w := WeaponModel.new(); w.id = wid
	var g: Node3D = LevelLoader.fetch(wid).instantiate(); w.add_child(g)
	for m in g.find_children("*", "MeshInstance3D", true, false):
		w.parts[String(m.name)] = m; w.rest[String(m.name)] = m.position
	if w.parts.has("Shell"): w.parts.Shell.visible = false
	if wid in ["shield", "axe"] or (wid in G.SIDES and wid != "pistol"): return w
	var mt: Dictionary = MOUNT[wid]; w.muzzle = mt.muzzle; w.sight = {"carbine": .0625, "shotgun": .050, "pistol": .0362, "smg": .052, "marksman": .0655, "lmg": .0585}[wid]; w.suppressed = wid == "smg"
	var o: String = att.get("optic", "none"); w.optic = o
	if w.parts.has("Irons"): w.parts.Irons.visible = o == "none"
	if o != "none":
		var n: Node3D = LevelLoader.fetch("att_" + o).instantiate(); w.add_child(n); n.position = mt.top; w.sight = mt.top.y + (.0345 if o == "reddot" else .036)
		if wid == "lmg" and o == "none": pass
		if o == "scope":
			for m in n.find_children("Lens*", "MeshInstance3D", true, false): m.material_override = load("res://materials/lens_scope.tres")
	if att.get("muzzle", "none") == "suppressor":
		var n: Node3D = LevelLoader.fetch("att_suppressor").instantiate(); w.add_child(n); n.position = mt.muzzle; w.muzzle = mt.muzzle + Vector3(0, 0, -.17); w.suppressed = true
		if wid == "pistol": n.scale = Vector3(.9, .9, .85)
	if att.get("under", "none") == "foregrip":
		var n: Node3D = LevelLoader.fetch("att_foregrip").instantiate(); w.add_child(n); n.position = mt.under
	if att.get("light", "none") == "light":
		var n: Node3D = LevelLoader.fetch("att_light").instantiate(); w.add_child(n); n.position = mt.light
		w.lamp_mesh = n.find_children("Lamp*", "MeshInstance3D", true, false)[0]
	return w

## Rests the weapon on its side on a surface, muzzle to the left, whatever is fitted to it.
func lay_flat(on: Vector3, turn := 0.0) -> void:
	global_transform = Transform3D(Basis(Vector3.UP, turn) * Basis(Vector3.DOWN, Vector3.FORWARD, Vector3.RIGHT), on); var lo := INF
	for m in find_children("*", "MeshInstance3D", true, false):
		if not m.is_visible_in_tree(): continue
		for i in m.mesh.get_surface_count():
			for v in m.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]: lo = minf(lo, (m.global_transform * v).y)
	global_position.y += on.y - lo + .001

func set_lamp(on: bool) -> void:
	if lamp_mesh: lamp_mesh.set_surface_override_material(0, null if on else load("res://materials/dial_off.tres"))

func no_shadow() -> void:
	for m in find_children("*", "MeshInstance3D", true, false): m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
