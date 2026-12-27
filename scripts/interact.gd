class_name Interact
extends Area3D
## Something the player can use with F. hold > 0 makes it a hold-to-use action that can be interrupted.

var prompt := "Use"
var hold := 0.0
var action: Callable
var tick: Callable        ## called every frame while held with (progress 0..1)
var enabled := true:       ## a switched-off one must not block the aim of whatever is behind it
	set(v):
		var c := v != enabled; enabled = v; collision_layer = 8 if v else 0
		if c: sync()
var one_shot := false
var busy := ""             ## what the player is told while holding, e.g. "Restoring power"
var silent := false       ## true when the action makes its own sound
var key := ""             ## set when the whole squad shares this one: the host carries it out
var says: Callable        ## a prompt that changes with the situation
var gate: Callable        ## returns "" when usable, or the reason it is not

static func make(parent: Node, pos: Vector3, size: Vector3, text: String, cb: Callable, hold_t := 0.0, once := false) -> Interact:
	var a := Interact.new(); a.prompt = text; a.action = cb; a.hold = hold_t; a.one_shot = once; a.collision_layer = 8; a.collision_mask = 0; a.monitoring = false
	var c := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = size; c.shape = b; a.add_child(c); parent.add_child(a); a.global_position = pos; return a

const DOING := {"Restore": "Restoring", "Start": "Starting", "Feed": "Feeding", "Turn": "Turning", "Set": "Setting", "Clip": "Clipping", "Call": "Calling", "Pick": "Picking", "Deploy": "Deploying", "Take": "Taking"}

func text() -> String: return says.call() if says.is_valid() else prompt
func busy_text() -> String:
	if busy != "": return busy
	var w := prompt.get_slice(" ", 0); return prompt.replace(w, DOING.get(w, w)).split(" (")[0].replace(" and climb", "")

func why_not() -> String: return gate.call() if gate.is_valid() else ""

func share(k: String) -> Interact: key = k; add_to_group("shared"); return self
func sync() -> void: if key != "" and Net.on and Net.host and is_inside_tree(): Net._inter.rpc(key, enabled)

func fire() -> void:
	if key != "" and Net.client(): Net._use.rpc_id(1, key); return
	if one_shot: enabled = false
	if action.is_valid(): action.call()
