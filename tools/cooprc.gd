extends Node
## dev-only: two copies play Mission 1 together
var role := "host"
var bad := 0
func arg(k: String, d: String) -> String:
	for x in OS.get_cmdline_user_args(): if x.begins_with(k + "="): return x.substr(k.length() + 1)
	return d
func w(t: float) -> void: await get_tree().create_timer(t, true).timeout
func L(): return G.level
func ok(c: bool, s: String) -> void: print("RC ", role, " ", "ok  " if c else "BAD ", s); if not c: bad += 1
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
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; role = arg("role", "host"); var host := role == "host"; await w(1.0)
	G.appearance.callsign = "ALPHA" if host else "BRAVO"; G.appearance.number = 7 if host else 12
	if host: ok(Net.host_game() == "", "hosting"); G.main.go("hub")
	else: await w(2.0); Net.join("127.0.0.1")
	await till(func(): return L() is Camp and L().up and Net.mates.size() == 1, 60, "both in camp")
	await w(2.0)
	if host: G.progress.accepted = true; L().ev("_orders", [0, 0])
	await till(func(): return L().order == 0, 20, "orders shared")
	go(L().m("hoist") + Vector3(-.5 if host else .5, .1, 0)); await w(3.0)
	if host: await till(func(): return L()._lever() == "", 20, "both in the cage"); L().hoist.lever.fire()
	await till(func(): return L() is RollCall and Net.mates.size() == 1, 60, "both in the mission")
	await w(3.0)
	if host:
		go(L().m("camp")); await till(func(): return L().hud.markers.size() > 0 and L().hud.markers[0][1] == "SERGEANT'S TIN", 80, "asked for the fuse"); find("tin").fire()
	else:
		go(L().m("wash")); await till(func(): return L().asked, 100, "tin opened, seen by both"); await w(1.0); find("fuse").fire()
	await till(func(): return L().fuse, 60, "fuse shared")
	if host:
		await w(1.0); go(L().m("lamproom")); find("fusebox").fire()
	await till(func(): return L().fitted, 30, "fuse fitted for both")
	if not host:
		go(L().m("can0")); await w(1.5); find("can0").fire(); await till(func(): return G.player.carrying != null, 20, "client carries a can")
		go(L().m("lamproom")); await w(1.5); find("gen").fire()
	await till(func(): return L().poured == 1, 40, "client's can poured for both")
	if host:
		go(L().m("can1")); await w(1.5); find("can1").fire(); await till(func(): return G.player.carrying != null, 20, "host carries a can"); L()._drop(); await w(1.0); find("can1").fire(); await w(1.0); go(L().m("lamproom")); await w(.5); find("gen").fire()
	await till(func(): return L().poured == 2 and G.player.carrying == null, 40, "both cans poured")
	if host: await w(2.0); find("gen").fire()
	await till(func(): return L().power, 30, "generator on for both")
	if not host:
		for i in 3: await w(2.0); go(L().m(["sw_a", "sw_b", "sw_c"][i]) + Vector3(0, -1.3, .8 if i == 2 else -.6)); await w(1.0); find("sw%d" % i).fire()
	await till(func(): return L().thrown.count(true) == 3, 60, "three switches for both")
	go(L().m("lamproom") + Vector3(-.5 if host else .5, 0, 0))
	await till(func(): return L().stalled, 90, "stall for both")
	if not host: await w(3.0); find("gen").fire()
	await till(func(): return not L().stalled, 40, "restarted for both")
	await w(2.0); go(L().m("start") + Vector3(-.5 if host else .5, 0, 0)); await w(3.0)
	if not host: await till(func(): return find("call").why_not() == "", 90, "can call"); find("call").fire()
	await till(func(): return L().coming, 30, "cage called for both")
	await till(func(): return L().here_, 200, "cage back for both")
	await w(2.0); go(L().m("cage") + Vector3(-.5 if host else .5, .1, 0)); await w(3.0)
	if host: await till(func(): return L()._lever() == "", 30, "both in the cage again"); L().hoist.lever.fire()
	await till(func(): return G.progress.mission1, 40, "paid and done")
	print("RC ", role, " DONE bad=", bad); await w(4.0 if host else 1.0); get_tree().quit()
