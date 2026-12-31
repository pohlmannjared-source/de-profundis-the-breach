extends Node
## Co-op over a LAN or a virtual LAN such as Hamachi. The host runs the story and the creatures; everyone runs
## their own operator. Nothing here does anything in single-player: `on` stays false.

signal changed            ## someone joined, left, or changed their kit
signal failed(why: String)
signal found_changed

const PORT := 24640       ## UDP. The only port that matters for playing
const FIND_PORT := 24641  ## UDP. Only used to list games by itself; joining by address does not need it
const MAX := 4
const VERSION := "0.15.0"

var on := false
var host := false
var roster := {}          ## peer id -> {name, app, load, ready}
var mates := {}           ## peer id -> Squadmate, while a level is running
var actor := 1            ## who triggered the action being run right now
var diff := 0             ## how hard the host has made it, for those who joined
var echo := false         ## true while carrying out something every machine does for itself
var found := {}           ## address -> {name, n, t}
var size := 1             ## squad size when the mission started; difficulty is set from this
var last_ip := ""

var _udp: PacketPeerUDP
var _srv: UDPServer
var _find_t := 0.0
var _send_t := 0.0
var _cr_t := 0.0
var _loaded := {}
var _next_id := 1
var _puppets := {}
var _seq := 0
var _joining := 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	multiplayer.peer_connected.connect(_on_peer)
	multiplayer.peer_disconnected.connect(_on_gone)
	multiplayer.connected_to_server.connect(_on_joined)
	multiplayer.connection_failed.connect(func(): _end("Could not reach that address."))
	multiplayer.server_disconnected.connect(func(): _end("The host closed the game, or the connection dropped."))

func me() -> int: return multiplayer.get_unique_id() if on else 1
func client() -> bool: return on and not host

# ------------------------------------------------------------------ connecting
func host_game() -> String:
	leave()
	var p := ENetMultiplayerPeer.new()
	var e := p.create_server(PORT, MAX - 1)
	if e != OK: return "Port %d is already in use. Is another copy of the game hosting?" % PORT
	p.host.compress(ENetConnection.COMPRESS_RANGE_CODER)
	multiplayer.multiplayer_peer = p; on = true; host = true; roster = {1: card()}
	_srv = UDPServer.new()
	if _srv.listen(FIND_PORT) != OK: _srv = null
	changed.emit(); return ""

func join(addr: String) -> String:
	leave(); addr = addr.strip_edges(); var port := PORT
	if addr.count(":") == 1: port = int(addr.get_slice(":", 1)); addr = addr.get_slice(":", 0)
	if addr == "": return "Type the host's address first."
	var p := ENetMultiplayerPeer.new()
	if p.create_client(addr, port) != OK: return "That is not an address."
	p.host.compress(ENetConnection.COMPRESS_RANGE_CODER)
	multiplayer.multiplayer_peer = p; on = true; host = false; last_ip = addr; _joining = 12.0; return ""

func leave() -> void:
	if multiplayer.multiplayer_peer and on: multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	on = false; host = false; roster = {}; mates = {}; _puppets = {}; _loaded = {}; size = 1; actor = 1; echo = false; _joining = 0.0
	if _srv: _srv.stop(); _srv = null

func _end(why: String) -> void:
	if not on: return
	leave(); failed.emit(why)

func card() -> Dictionary: return {"name": G.appearance.callsign, "app": Appearance.encode(G.appearance), "load": {"primary": G.loadout.primary, "att": G.loadout.att}, "ready": false}

func _patient(id: int) -> void: ## a slow PC can be busy loading for many seconds; do not drop it for that
	var p = multiplayer.multiplayer_peer
	if p is ENetMultiplayerPeer and p.get_peer(id): p.get_peer(id).set_timeout(48, 20000, 45000)

func _on_peer(id: int) -> void: if host or id == 1: _patient(id)
func _on_joined() -> void: _joining = 0.0; _hello.rpc_id(1, VERSION, card())

@rpc("any_peer", "reliable") func _hello(v: String, c: Dictionary) -> void:
	if not host: return
	var id := multiplayer.get_remote_sender_id()
	var why := ""
	if v != VERSION: why = "The host has version %s and you have %s. Everyone needs the same download." % [VERSION, v]
	elif G.main.where != "hub" or G.level.get("going"): why = "That squad is already underground. Join when they are back at the camp."
	elif roster.size() >= MAX: why = "That squad is full."
	if why != "":
		_refused.rpc_id(id, why); await get_tree().create_timer(.6).timeout
		if on and multiplayer.get_peers().has(id): multiplayer.multiplayer_peer.disconnect_peer(id)
		return
	roster[id] = _tidy(c); _push(); _go.rpc_id(id, "hub", 0, roster.size(), Salvage.roll, int(G.progress.diff))

@rpc("authority", "reliable") func _refused(why: String) -> void: _end(why)

func _tidy(c: Dictionary) -> Dictionary: ## never trust what another machine sends
	var app := Appearance.clean(Appearance.decode(str(c.get("app", ""))))
	var ld: Dictionary = c.get("load", {}) if typeof(c.get("load")) == TYPE_DICTIONARY else {}
	var pr: String = str(ld.get("primary", "carbine")); if pr not in G.PRIMARIES: pr = "carbine"
	var at := G.DEFAULT.att.duplicate(true)
	if typeof(ld.get("att")) == TYPE_DICTIONARY:
		for w in at:
			if typeof(ld.att.get(w)) != TYPE_DICTIONARY: continue
			for s in at[w]:
				for o in G.ATTACH[s]: if o[0] == str(ld.att[w].get(s, "")): at[w][s] = o[0]
	return {"name": app.callsign, "app": Appearance.encode(app), "load": {"primary": pr, "att": at}, "ready": bool(c.get("ready", false))}

func _push() -> void: ## host: settle colours so no two operators share one, then tell everyone
	var taken := []
	for id in roster:
		var a := Appearance.decode(roster[id].app); a.accent = Appearance.distinct_accent(a.accent, taken); taken.append(a.accent); roster[id].app = Appearance.encode(a)
	_roster.rpc(roster); changed.emit(); sync_mates()

@rpc("authority", "reliable") func _roster(r: Dictionary) -> void: roster = r; changed.emit(); sync_mates()

## In the camp people come and go, and change what they wear.
func sync_mates() -> void:
	if not on or G.main.where != "hub" or not is_instance_valid(G.level) or not G.level.get("up"): return
	for id in roster:
		if id == me(): continue
		var m = mates.get(id); var o := Transform3D.IDENTITY; var had := is_instance_valid(m) if m != null else false
		if had:
			if m.card.app == roster[id].app and str(m.card.load) == str(roster[id].load): m.card = roster[id]; continue
			o = m.global_transform; m.queue_free()
		elif is_instance_valid(G.player): G.player.hud.toast("%s IS HERE" % roster[id].name)
		_add_mate(id); if had: mates[id].global_transform = o

func _add_mate(id: int) -> void: var s := Squadmate.new(); s.id = id; s.card = roster[id]; G.level.add_child(s); mates[id] = s; s.global_position = G.player.global_position

## Which place this machine is in, so nobody is drawn walking through a level they are not on.
func place() -> int: return 1 if G.main.where == "hub" else 2 + int(G.main.where.right(1)) if G.main.where.begins_with("mission") else 0

func update_card(ready := false) -> void: ## after changing kit or looks
	if not on: return
	var c := card(); c.ready = ready
	if host: roster[1] = c; _push()
	else: _card.rpc_id(1, c)

@rpc("any_peer", "reliable") func _card(c: Dictionary) -> void:
	var id := multiplayer.get_remote_sender_id()
	if host and roster.has(id) and G.main.where == "hub": roster[id] = _tidy(c); _push()

func _on_gone(id: int) -> void:
	var n: String = roster.get(id, {}).get("name", "")
	roster.erase(id); _loaded.erase(id)
	if mates.has(id):
		if host and G.level and G.level.has_method("lost_mate"): G.level.lost_mate(id)
		if is_instance_valid(mates[id]): mates[id].queue_free()
		mates.erase(id)
		if G.player: G.player.hud.toast("%s LOST SIGNAL" % n)
		if host: wipe_check()
	if host: _push()
	else: changed.emit()

# ------------------------------------------------------------------ finding games
static func addresses() -> Array: ## this machine's IPv4 addresses, the useful ones first
	var out := []
	for a in IP.get_local_addresses():
		if a.count(".") != 3 or a.begins_with("127.") or a.begins_with("169.254."): continue
		var kind := "LAN"
		if a.begins_with("25."): kind = "Hamachi"
		elif a.begins_with("26."): kind = "Radmin VPN"
		elif a.begins_with("100."): kind = "Tailscale"
		out.append([a, kind])
	out.sort_custom(func(x, y): return int(x[1] == "LAN") < int(y[1] == "LAN")); return out

func look(active: bool) -> void:
	if active and _udp == null: _udp = PacketPeerUDP.new(); _udp.set_broadcast_enabled(true); _udp.bind(0); _find_t = 0.0; found = {}
	elif not active and _udp: _udp.close(); _udp = null

func _find(dt: float) -> void:
	if _srv:
		_srv.poll()
		while _srv.is_connection_available():
			var c := _srv.take_connection()
			if c.get_packet().get_string_from_utf8() == "DPB?": c.put_packet(("DPB!|%s|%d|%s" % [roster[1].name, roster.size(), VERSION]).to_utf8_buffer())
	if _udp == null: return
	_find_t -= dt
	if _find_t <= 0.0:
		_find_t = 1.5; var to := {"255.255.255.255": 1}
		for a in addresses(): var q: PackedStringArray = a[0].split("."); to[("%s.255.255.255" % q[0]) if a[1] != "LAN" else "%s.%s.%s.255" % [q[0], q[1], q[2]]] = 1
		for a in to: _udp.set_dest_address(a, FIND_PORT); _udp.put_packet("DPB?".to_utf8_buffer())
		for a in found.keys(): if Time.get_ticks_msec() - found[a].t > 6000: found.erase(a); found_changed.emit()
	while _udp.get_available_packet_count() > 0:
		var s := _udp.get_packet().get_string_from_utf8().split("|"); var ip := _udp.get_packet_ip()
		if s.size() == 4 and s[0] == "DPB!" and ip != "":
			var fresh := not found.has(ip); found[ip] = {"name": s[1].left(12), "n": int(s[2]), "v": s[3], "t": Time.get_ticks_msec()}
			if fresh: found_changed.emit()

# ------------------------------------------------------------------ starting a level together
func begin(level: String, cp: int) -> void:
	if host: size = roster.size(); _loaded = {}; _go.rpc(level, cp, size, Salvage.roll, int(G.progress.diff)); G.main.go(level, cp)

@rpc("authority", "reliable") func _go(level: String, cp: int, n: int, roll: int, d: int) -> void: size = n; diff = d; Salvage.roll = roll; G.main.go(level, cp)


func level_ready() -> void: ## called once this machine's level stands
	if not on: return
	mates = {}; _puppets = {}; _seq = 0
	for id in roster:
		if id != me(): _add_mate(id)
	if host: _loaded[1] = true
	else: _is_loaded.rpc_id(1)

@rpc("any_peer", "reliable") func _is_loaded() -> void:
	_loaded[multiplayer.get_remote_sender_id()] = true
	if host and is_instance_valid(G.level) and G.level.has_method("welcome"): G.level.welcome() # tell whoever has just walked in what is going on

func everyone_ready() -> void: ## host: hold the story until the slowest PC is in
	var t := 0.0
	while on and host and t < 120.0 and not roster.keys().all(func(i): return _loaded.has(i)):
		G.player.hud.toast("WAITING FOR THE SQUAD"); await get_tree().process_frame; t += get_process_delta_time()

# ------------------------------------------------------------------ things that happen to everyone, sent by the host
func send_ev(fn: String, args: Array) -> void: _ev.rpc(fn, args)

@rpc("authority", "reliable") func _ev(fn: String, args: Array) -> void:
	if not is_instance_valid(G.level) or not G.level.has_method("events") or fn not in G.level.events(): return
	echo = true; G.level.callv(fn, args); echo = false

## Client asks, host does. `fn` must be on the level's own list.
func ask(fn: String, args := []) -> void:
	if client(): _ask.rpc_id(1, fn, args)
	else: actor = 1; G.level.callv(fn, args)

@rpc("any_peer", "reliable") func _ask(fn: String, args: Array) -> void:
	if not host or not is_instance_valid(G.level) or not G.level.has_method("requests") or fn not in G.level.requests(): return
	actor = multiplayer.get_remote_sender_id(); G.level.callv(fn, args); actor = 1

@rpc("any_peer", "reliable") func _use(key: String) -> void: ## a client finished a shared interaction
	if not host: return
	for i in get_tree().get_nodes_in_group("shared"):
		if i.key == key:
			if i.enabled and G.level.has_method("events"): actor = multiplayer.get_remote_sender_id(); i.fire(); actor = 1
			i.sync(); return

@rpc("authority", "reliable") func _inter(key: String, en: bool) -> void:
	for i in get_tree().get_nodes_in_group("shared"): if i.key == key: i.enabled = en

func give(id: int, what: String, n: int) -> void: ## add to (or take from) someone's kit
	if not on or id == 1: _give(what, n)
	else: _give.rpc_id(id, what, n)
@rpc("authority", "reliable") func _give(what: String, n: int) -> void:
	if not is_instance_valid(G.player): return
	if n > 0: G.player.pick(what, n)
	else: G.player.inv[what] = maxi(0, int(G.player.inv.get(what, 0)) + n); G.player.hud.dirty = true

# ------------------------------------------------------------------ operators
func squad() -> Array: ## everyone still on their feet
	var a := []
	if is_instance_valid(G.player) and G.player.hp > 0: a.append(G.player)
	for m in mates.values(): if is_instance_valid(m) and m.hp > 0 and m.here: a.append(m)
	return a

func prey(c: Node3D) -> Node3D: ## whoever this creature can get to soonest
	var sv = G.level.get("survivor") if is_instance_valid(G.level) else null; var has: bool = sv != null and is_instance_valid(sv) and sv.hp > 0 and sv.found
	if not on and not has: return G.player if is_instance_valid(G.player) and not G.player.down else null
	var b: Node3D = G.player if not on and is_instance_valid(G.player) and G.player.hp <= 0 and not G.player.down else null; var bd := 1e9
	for p in squad() + ([sv] if has else []): var d: float = p.global_position.distance_to(c.global_position); if d < bd: bd = d; b = p
	return b

func who(id: int) -> Node3D: return G.player if id == me() else mates.get(id)

@rpc("any_peer", "unreliable_ordered") func _st(a: PackedFloat32Array) -> void:
	var m = mates.get(multiplayer.get_remote_sender_id())
	if m and is_instance_valid(m) and a.size() == 14: m.feed(a)

func shot(w: String, sup: bool, hit: Vector3, surf: String) -> void: if on: _shot.rpc(w, sup, hit, surf)
@rpc("any_peer", "unreliable") func _shot(w: String, sup: bool, hit: Vector3, surf: String) -> void:
	var m = mates.get(multiplayer.get_remote_sender_id())
	if m and is_instance_valid(m) and G.WEAPONS.has(w) and not G.WEAPONS[w].has("melee") and w != "shield": m.shoot(w, sup, hit, surf)

func toss(kind: String, p: Vector3, v: Vector3, av: Vector3) -> void: if on: _toss.rpc(kind, p, v, av)
@rpc("any_peer", "reliable") func _toss(kind: String, p: Vector3, v: Vector3, av: Vector3) -> void:
	if kind == "mine" and is_instance_valid(G.level) and mates.has(multiplayer.get_remote_sender_id()): Mine.lay(p, av, v.z, "mine_%d_%d" % [int(v.x), int(v.y)]); return
	if kind in ["noisemaker", "flare", "chem", "frag"] and is_instance_valid(G.level) and mates.has(multiplayer.get_remote_sender_id()): var t := Throwable.new(); t.kind = kind; t.by = multiplayer.get_remote_sender_id(); G.level.add_child(t); t.global_position = p; t.linear_velocity = v; t.angular_velocity = av

func noise(p: Vector3, r: float) -> void: _noise.rpc_id(1, p, r)
@rpc("any_peer", "unreliable") func _noise(p: Vector3, r: float) -> void:
	var m = mates.get(multiplayer.get_remote_sender_id())
	if host and m and is_instance_valid(m): G.noise.emit(p, minf(r, 120.0), m)

func snd(n: String, p: Vector3, v: float, pi: float, d: float, u: float) -> void: _snd.rpc(n, p, v, pi, d, u)
@rpc("authority", "unreliable") func _snd(n: String, p: Vector3, v: float, pi: float, d: float, u: float) -> void:
	if is_instance_valid(G.level) and G.main.where != "title" and ResourceLoader.exists("res://assets/audio/%s.ogg" % n.get_file()): Snd.here(n, p, v, pi, d, u)

## Where the survivor is, ten times a second.
func npc(a: PackedFloat32Array) -> void: if on and host: _npc.rpc(a)
@rpc("authority", "unreliable_ordered") func _npc(a: PackedFloat32Array) -> void:
	var s = G.level.get("survivor") if is_instance_valid(G.level) else null
	if s != null and is_instance_valid(s): s.feed(a)

func hurt(id: int, d: float, from: Vector3, raw: bool) -> void: _hurt.rpc_id(id, d, from, raw)
@rpc("authority", "reliable") func _hurt(d: float, from: Vector3, raw: bool) -> void: if is_instance_valid(G.player): G.player.hurt(d, from, raw)

func revive(id: int) -> void: _revived.rpc_id(id)
@rpc("any_peer", "reliable") func _revived() -> void:
	if is_instance_valid(G.player) and G.player.down: G.player.revive(35.0); G.player.hud.toast("%s GOT YOU UP" % roster.get(multiplayer.get_remote_sender_id(), {}).get("name", "SOMEONE"))

func credit(id: int) -> void:
	if id == me():
		if is_instance_valid(G.player): G.player.stats.kills += 1
	elif on and host and mates.has(id): _credit.rpc_id(id)
@rpc("authority", "reliable") func _credit() -> void: if is_instance_valid(G.player): G.player.stats.kills += 1

func wipe_check() -> void: ## host: is anyone left standing?
	if on and host and is_instance_valid(G.level) and G.level.has_method("events") and not G.level.over and _loaded.size() >= roster.size() and squad().is_empty() and not (is_instance_valid(G.player) and G.player.can_rise()) and not mates.values().any(func(q): return is_instance_valid(q) and q.here and q.flags & 16384): G.level.ev("_wipe")

# ------------------------------------------------------------------ creatures
func new_id() -> int: _next_id += 1; return _next_id

func send_creatures() -> void:
	var a := PackedFloat32Array()
	var sq := squad()
	for c in get_tree().get_nodes_in_group("creature_net"):
		if (_seq + c.nid) % 10 != 0 and (c.drowsy and c.stir < .03 or not sq.any(func(q): return q.global_position.distance_squared_to(c.global_position) < 1300.0)): continue # far from everyone: a word now and then will do
		if not c.alive and c.rig.dead >= 1.0:
			c.sent_dead += 1
			if c.sent_dead > 30: continue
		var r: Vector3 = c.rotation; a.append_array([c.nid, c.global_position.x, c.global_position.y, c.global_position.z, r.x, r.y, r.z, 0.0 if c.alive else 1.0, c.rig.speed, c.rig.alert, c.rig.jaw, c.rig.strike, c.rig.look.x, c.rig.crouch, c.rig.scale.x, c.code()])
	_seq += 1
	if a.is_empty(): _cr.rpc(_seq, a) # still say so, or the last one to leave stays standing on everyone else's screen
	for i in range(0, a.size(), 160): _cr.rpc(_seq, a.slice(i, i + 160)) # ten to a packet, so none is too big for a VPN tunnel

@rpc("authority", "unreliable_ordered") func _cr(seq: int, a: PackedFloat32Array) -> void:
	if not is_instance_valid(G.level) or G.main.where == "title" or a.size() % 16 != 0: return
	for i in a.size() / 16:
		var o := i * 16; var id := int(a[o]); var c = _puppets.get(id)
		if c == null:
			if a[o + 7] > .5: continue
			c = Creature.make(clampi(int(a[o + 15]) % 10, 0, 4)); c.puppet = true; c.nid = id; c.position = Vector3(a[o + 1], a[o + 2], a[o + 3]); G.level.add_child(c); _puppets[id] = c
		if is_instance_valid(c): c.feed(a.slice(o, o + 16), seq); c.uncode(int(a[o + 15]))
	for id in _puppets.keys():
		var c = _puppets[id]
		if not is_instance_valid(c): _puppets.erase(id)
		elif c.alive and seq - c.seen > 45: c.queue_free(); _puppets.erase(id) # it left the level on the host

func creature_hit(id: int, d: float, p: Vector3, dir: Vector3, head: bool, stun: float) -> void: _chit.rpc_id(1, id, d, p, dir, head, stun)
@rpc("any_peer", "reliable") func _chit(id: int, d: float, p: Vector3, dir: Vector3, head: bool, stun: float) -> void:
	if not host: return
	for c in get_tree().get_nodes_in_group("creature"):
		if c.nid == id: c.by = multiplayer.get_remote_sender_id(); c.take(clampf(d, 0, 100), p, dir, head); if stun > 0: c.stagger(minf(stun, 1.5), dir)

func chop(id: int, p: Vector3, dir: Vector3) -> void: _chop.rpc_id(1, id, p, dir)
@rpc("any_peer", "reliable") func _chop(id: int, p: Vector3, dir: Vector3) -> void:
	if not host: return
	for c in get_tree().get_nodes_in_group("creature"): if c.nid == id: c.by = multiplayer.get_remote_sender_id(); c.chop(p, dir)

func blow(id: int, w: String, hv: bool, p: Vector3, dir: Vector3, part: String) -> void: _blow.rpc_id(1, id, w, hv, p, dir, part)
@rpc("any_peer", "reliable") func _blow(id: int, w: String, hv: bool, p: Vector3, dir: Vector3, part: String) -> void:
	if not host or w not in G.SIDES or w == "pistol": return
	for c in get_tree().get_nodes_in_group("creature"): if c.nid == id: c.by = multiplayer.get_remote_sender_id(); c.blow(w, hv, p, dir, part)

## Host: a mine went off. Everyone sees the same one do it.
func zap(k: String) -> void: if on and host: _zap.rpc(k)
@rpc("authority", "reliable") func _zap(k: String) -> void: for q in get_tree().get_nodes_in_group("mine"): if q.key == k: q.fire()

func _process(dt: float) -> void:
	_find(dt)
	if not on: return
	if _joining > 0.0:
		_joining -= dt
		if _joining <= 0.0: _end("No answer from that address."); return
	if not is_instance_valid(G.player) or G.main.where == "title" or mates.is_empty(): return
	_send_t -= dt; _cr_t -= dt
	if _send_t <= 0.0: _send_t = .05; _st.rpc(G.player.net_state())
	if host and _cr_t <= 0.0: _cr_t = .066; send_creatures()
