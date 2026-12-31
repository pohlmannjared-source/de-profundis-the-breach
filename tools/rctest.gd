extends Node
## dev-only: plays Mission 1 by going where the story wants and using what it asks for
func w(t: float) -> void: await get_tree().create_timer(t, true).timeout
func L(): return G.level
func go(p: Vector3) -> void: G.player.global_position = p + Vector3.UP * .05; G.player.velocity = Vector3.ZERO
func find(key: String) -> Interact:
	for i in get_tree().get_nodes_in_group("shared"): if i.key == key: return i
	return null
func say(s: String) -> void: print("RC ", s, "  t=%.0f strain=%.2f" % [L().lvl_t, L().mind.strain])
func till(c: Callable, mx: float, what: String) -> void:
	var t := 0.0
	while t < mx and not c.call(): await w(.5); t += .5
	say(("ok  " if c.call() else "BAD ") + what)
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; Engine.time_scale = 4.0; await w(2.0); var l = L()
	go(l.m("camp")); await till(func(): return l.hud.markers.size() > 0 and l.hud.markers[0][1] == "SERGEANT'S TIN", 80, "asked to find the fuse")
	find("tin").fire(); await till(func(): return l.asked, 10, "tin opened")
	go(l.m("wash")); await w(20.0); say("fuse gate '%s'" % find("fuse").why_not()); find("fuse").fire(); await till(func(): return l.fuse and l.cp == 1, 30, "fuse, cp1")
	go(l.m("lamproom")); await w(30.0); find("fusebox").fire(); await till(func(): return l.fitted, 10, "fuse fitted"); say("gen says '%s' gate '%s'" % [find("gen").text(), find("gen").why_not()])
	for i in 2:
		go(l.m("can%d" % i) + Vector3(0, 0, 1.0)); find("can%d" % i).fire(); await w(1.0); say("carrying=%s other='%s'" % [G.player.carrying != null, find("can%d" % (1 - i)).why_not()])
		if i == 0:
			l._drop(); await w(.5); say("dropped carrying=%s can enabled=%s" % [G.player.carrying != null, find("can0").enabled]); find("can0").fire(); await w(.5)
		go(l.m("lamproom")); await w(.5); find("gen").fire(); await till(func(): return l.poured == i + 1, 10, "poured %d" % (i + 1))
	await w(8.0); say("gen gate '%s'" % find("gen").why_not()); find("gen").fire(); await till(func(): return l.power and l.cp == 2, 30, "generator, cp2")
	await w(20.0)
	for i in [1, 2, 0]:
		go(l.m(["sw_a", "sw_b", "sw_c"][i]) + Vector3(0, -1.3, .8 if i == 2 else -.6)); await w(.5); find("sw%d" % i).fire(); await till(func(): return l.thrown[i], 10, "switch %d" % i); await w(8.0)
	go(l.m("yard")); await till(func(): return l.stalled, 60, "generator stalls"); await w(5.0); say("cage here=%s prints=%d" % [l.here_, l.prints.pool.size()])
	find("gen").fire(); await till(func(): return not l.stalled and l.cp == 3, 20, "restarted, cp3")
	go(l.m("start")); await till(func(): return find("call").why_not() == "" and l.hud.markers.size() > 0 and l.hud.markers[0][1] == "CALL", 40, "can call cage"); find("call").fire(); say("lever '%s'" % l.hoist.lever.why_not())
	await till(func(): return l.here_, 160, "cage arrives"); say("dead bulbs left=%d prints=%d" % [l.dead_bulbs.size(), l.prints.pool.size()])
	go(l.m("cage") + Vector3.UP * .1); await w(2.0); say("lever in cage: '%s'" % l.hoist.lever.why_not()); l.hoist.lever.fire(); await w(14.0); say("over=%s done=%s cash=%d" % [l.over, G.progress.mission1, G.progress.cash])
	get_tree().quit()
