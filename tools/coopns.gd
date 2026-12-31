extends Node
## dev-only: two copies play Mission 2 together
var role := "host"
var bad := 0
func arg(k: String, d: String) -> String:
	for x in OS.get_cmdline_user_args(): if x.begins_with(k + "="): return x.substr(k.length() + 1)
	return d
func w(t: float) -> void: await get_tree().create_timer(t, true).timeout
func L(): return G.level
func ok(c: bool, s: String) -> void: print("NS ", role, " ", "ok  " if c else "BAD ", s); if not c: bad += 1
func till(c: Callable, mx: float, what: String) -> bool:
	var t := 0.0
	while t < mx:
		if is_instance_valid(G.level) and is_instance_valid(G.player) and c.call(): ok(true, "%s (%.0fs)" % [what, t]); return true
		await w(.2); t += .2
	ok(false, "TIMED OUT: " + what); return false
func go(p: Vector3) -> void: G.player.global_position = p + Vector3.UP * .05; G.player.velocity = Vector3.ZERO
func find(key: String) -> Interact:
	for i in get_tree().get_nodes_in_group("shared"): if i.key == key: return i
	return null
func men() -> Array: return get_tree().get_nodes_in_group("creature")
func button(text: String) -> Button:
	for b in G.main.find_children("*", "Button", true, false): if b.text == text and b.is_visible_in_tree(): return b
	return null
func both(mk: String) -> void: go(L().m(mk) + Vector3(-.3 if role == "host" else .3, 0, 0))
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; role = arg("role", "host"); var host := role == "host"; await w(1.0)
	G.appearance.callsign = "ALPHA" if host else "BRAVO"; G.appearance.number = 7 if host else 12; G.progress.mission1 = true
	if host: ok(Net.host_game() == "", "hosting"); G.main.go("hub")
	else: await w(2.0); Net.join("127.0.0.1")
	await till(func(): return L() is Camp and L().up and Net.mates.size() == 1, 60, "both in camp")
	await w(2.0)
	if host: G.progress.accepted = true; L().ev("_orders", [1, 0])
	await till(func(): return L().order == 1, 20, "orders for mission 2 shared")
	go(L().m("hoist") + Vector3(-.5 if host else .5, .1, 0)); await w(3.0)
	if host: await till(func(): return L()._lever() == "", 20, "both in the cage"); L().hoist.lever.fire()
	await till(func(): return L() is NarrowStreet and Net.mates.size() == 1, 60, "both in the mission")
	await w(3.0)
	for k in ["h1", "bunks", "court", "dhouse"]: both(k); await w(14.0 if host else 14.0)
	if not host: find("key").fire()
	await till(func(): return L().key_got, 30, "key for both")
	await w(2.0)
	if not host: find("door_h3").fire()
	await till(func(): return not L().gates.h3[1].enabled, 30, "door open for both")
	await w(3.0); go(L().m("h3") + Vector3(-1.5, 0, -.5 if host else .5))
	await till(func(): return men().size() == 1, 40, "first man seen by both")
	await till(func(): return men().is_empty(), 100, "he leaves for both")
	await w(14.0); both("long_mid")
	await till(func(): return men().size() == 1, 40, "second showing for both")
	await w(2.0); G.player.god = true # the test stands still and would be beaten down
	if not host:
		var man: LongMan = men()[0]
		for i in 8:
			if is_instance_valid(man): man.blow("wrench", true, man.man.bone("farmR").origin, Vector3.FORWARD, "arm")
			await w(.8)
	await till(func(): return men().is_empty() or men()[0].broken, 40, "arm broken for both")
	await till(func(): return L().cp == 2, 30, "cp2")
	await w(10.0); both("h4")
	await till(func(): return L().hud.l_obj.text.contains("PRUITT"), 60, "Pruitt found")
	if not host:
		for i in 12:
			if L().decided == "" and not L().choosing and is_instance_valid(find("pruitt")): find("pruitt").fire(); await w(2.0)
	await till(func(): return L().choosing and button("LEAVE HIM") != null, 60, "both asked")
	button("DO WHAT HE ASKS" if host else "LEAVE HIM").pressed.emit()
	await till(func(): return L().decided == "left", 30, "a tie leaves him")
	await till(func(): return L().cp == 3, 30, "cp3")
	await w(3.0); go(L().m("court") + Vector3(-2 if host else -1, 0, 2))
	await till(func(): return men().size() == 1, 40, "last man for both"); G.player.god = true
	await w(2.0); both("cage"); await w(3.0)
	if host: await till(func(): return L()._lever() == "", 30, "both in the cage again"); L().hoist.lever.fire()
	await till(func(): return G.progress.mission2, 40, "paid and done")
	print("NS ", role, " DONE bad=", bad); await w(4.0 if host else 1.0); get_tree().quit()
