extends Node
## dev-only: plays Mission 2 by going where the story wants. "leave" on the command line leaves him.
func w(t: float) -> void: await get_tree().create_timer(t, true).timeout
func L(): return G.level
func go(p: Vector3) -> void: G.player.global_position = p + Vector3.UP * .05; G.player.velocity = Vector3.ZERO
func find(key: String) -> Interact:
	for i in get_tree().get_nodes_in_group("shared"): if i.key == key: return i
	return null
func say(s: String) -> void: print("NS ", s, "  t=%.0f hp=%.0f" % [L().lvl_t, G.player.hp])
func till(c: Callable, mx: float, what: String) -> void:
	var t := 0.0
	while t < mx and not c.call(): await w(.5); t += .5
	say(("ok  " if c.call() else "BAD ") + what)
func button(text: String) -> Button:
	for b in G.main.find_children("*", "Button", true, false): if b.text == text and b.is_visible_in_tree(): return b
	return null
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; Engine.time_scale = 4.0; await w(2.0); var l = L(); var leave := "leave" in OS.get_cmdline_user_args()
	for k in ["h1", "bunks", "court", "dhouse"]: say("at " + k); go(l.m(k)); await w(14.0)
	say("door h3 '%s'" % find("door_h3").why_not()); find("key").fire(); await till(func(): return l.cp == 1, 30, "key, cp1")
	go(l.m("door_h3")); await w(1.0); find("door_h3").fire(); await w(8.0)
	go(l.m("h3") + Vector3(-1.5, 0, 0)); await till(func(): return l.first != null, 30, "first man shows"); var a: Vector3 = l.first.global_position
	await till(func(): return not is_instance_valid(l.first), 120, "he walks off from %s" % a.snapped(Vector3.ONE))
	await w(12.0); go(l.m("long_mid")); await till(func(): return is_instance_valid(l.first) and l.first.errand == Vector3.INF, 40, "second showing")
	var man: LongMan = l.first; G.player.face(man.global_position + Vector3.UP); G.player.hp = 100; await till(func(): return G.player.hp < 100, 60, "he reaches us (%.1f m away)" % man.global_position.distance_to(G.player.global_position)); say("distance at hit %.2f" % man.global_position.distance_to(G.player.global_position))
	G.player.hp = 100; var n := 0
	while not man.broken and n < 12: man.blow("wrench", false, man.man.bone("farmR").origin, -G.player.global_basis.z, "arm"); n += 1; await w(.7)
	say("broken after %d" % n); await till(func(): return l.cp == 2, 20, "cp2"); G.player.hp = 100; go(l.m("court")); await till(func(): return not is_instance_valid(man), 90, "he leaves")
	await w(8.0); go(l.m("h4") + Vector3(.5, 0, 0)); await till(func(): return find("pruitt") and l.pruitt != null and l.hud.l_obj.text.contains("PRUITT"), 40, "found him")
	for i in 14: if l.decided == "" and not l.choosing: find("pruitt").fire(); await w(3.0)
	await till(func(): return l.choosing, 10, "asked to choose"); G.player.global_position = l.m("h4")
	var b := button("LEAVE HIM" if leave else "DO WHAT HE ASKS"); say("button %s" % (b != null)); b.pressed.emit(); await till(func(): return l.decided == ("left" if leave else "down"), 10, "decided " + l.decided)
	if not leave: find("putdown").fire(); await till(func(): return l.done_it, 30, "done")
	await till(func(): return l.cp == 3, 30, "cp3")
	await w(6.0); say("bar from far side '%s'" % find("door_bar").why_not()); go(l.m("bar") + Vector3(0, -1.0, -.8)); await w(.5); say("bar from the lane '%s'" % find("door_bar").why_not()); find("door_bar").fire()
	go(l.m("court") + Vector3(-2, 0, 2)); await till(func(): return is_instance_valid(l.second), 30, "another man")
	var s0: Vector3 = l.second.global_position; G.player.face(l.second.global_position + Vector3.UP); await w(12.0); say("he moved %.1f m, now %.1f from us" % [s0.distance_to(l.second.global_position), l.second.global_position.distance_to(G.player.global_position)])
	G.player.hp = 100; go(l.m("cage") + Vector3.UP * .1); await w(1.0); say("lever '%s'" % l.hoist.lever.why_not()); l.mind.strain = .5; say("pruitt vision %s" % l.mind.force("pruitt")); l.hoist.lever.fire(); await w(14.0); say("over=%s done=%s pruitt=%s sel=%d" % [l.over, G.progress.mission2, G.progress.pruitt, G.progress.sel])
	get_tree().quit()
