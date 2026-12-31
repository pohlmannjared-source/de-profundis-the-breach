class_name Appearance
extends RefCounted
## Everything that makes one operator look different from another.
## Kept as small whole numbers plus a callsign, so a multiplayer lobby can send it as one short code (see encode/decode).

const PARTS := {
	"helmet": ["Assault helmet", "Crew hard hat", "Heavy helmet, visor", "Hood and headset"],
	"mask": ["Full-face respirator", "Twin-lens gas mask", "Goggles and half mask", "Balaclava, clear glasses"],
	"vest": ["Chest rig", "Plate carrier", "Breacher armour", "CBRN harness"],
	"pack": ["Rebreather bottles", "Rope and climbing", "Field engineer", "Trauma bag", "No pack"],
	"pattern": ["Plain", "Splinter", "Tiger stripe", "Digital", "US Army camo"],
	"build": ["Slight", "Standard", "Heavy-set"], "emblem": ["Moth", "Crossed picks", "Anchor", "Closed eye", "Teeth", "Bat", "Candle", "Ammonite"], }
const SUIT := [["Dust", "8a7a58"], ["Olive", "5b6040"], ["Slate", "4d5860"], ["Night", "24282d"], ["Rust", "7b3f25"], ["Arctic", "b4b9b8"], ["Deep blue", "2b3f5c"], ["Hazard", "9c5a1e"], ["Bordeaux", "592630"], ["Pine", "27473a"]]
const GEAR := [["Black", "1c1d1f"], ["Olive", "4a4f33"], ["Coyote", "77623f"], ["Grey", "5a5f61"], ["White", "a9aaa4"], ["Brown", "4a3526"], ["Navy", "26324a"], ["Red clay", "6d3426"]]
## Identity colours are picked to stay apart from each other in torchlight.
const ACCENT := [["Orange", "ff7a14"], ["Cyan", "19c8f0"], ["Lime", "8cf01e"], ["Magenta", "f02ca0"], ["Yellow", "ffd21a"], ["Red", "f5281e"], ["Violet", "8a4bff"], ["White", "f2f4f0"], ["Teal", "12d8a0"], ["Blue", "2a62ff"]]
const SKIN := ["f0cdb6", "dba884", "b97f5a", "93603f", "68412b", "432a1e"]
const EYES := [["Brown", "4a2a14"], ["Hazel", "6d5226"], ["Green", "3f6b46"], ["Blue", "3f6f9c"], ["Grey", "77828a"]]
const COUNT := {"helmet": 4, "mask": 4, "vest": 4, "pack": 5, "suit": 10, "gear": 8, "accent": 10, "pattern": 5, "skin": 6, "eyes": 5, "build": 3, "emblem": 8, "number": 100}
const ORDER := ["helmet", "mask", "vest", "pack", "suit", "gear", "accent", "pattern", "skin", "eyes", "build", "emblem", "number"]
const DEFAULT := {"helmet": 0, "mask": 2, "vest": 1, "pack": 4, "suit": 0, "gear": 2, "accent": 4, "pattern": 4, "skin": 1, "eyes": 0, "build": 1, "emblem": 0, "number": 7, "callsign": "ROOK"}
const PRESETS := {
	"ARMY": {"helmet": 0, "mask": 2, "vest": 1, "pack": 4, "suit": 0, "gear": 2, "accent": 4, "pattern": 4},
	"POINT": {"helmet": 2, "mask": 2, "vest": 2, "pack": 4, "suit": 3, "gear": 0, "accent": 5, "pattern": 0},
	"RECON": {"helmet": 0, "mask": 0, "vest": 0, "pack": 1, "suit": 1, "gear": 1, "accent": 1, "pattern": 3},
	"ENGINEER": {"helmet": 1, "mask": 1, "vest": 1, "pack": 2, "suit": 7, "gear": 3, "accent": 4, "pattern": 0},
	"MEDIC": {"helmet": 3, "mask": 3, "vest": 3, "pack": 3, "suit": 5, "gear": 4, "accent": 8, "pattern": 1}}
const ABC := "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-"

static func clean(d: Dictionary) -> Dictionary: ## never trust a save file or another player's data
	var o := DEFAULT.duplicate()
	for k in COUNT: if d.has(k) and (typeof(d[k]) == TYPE_INT or typeof(d[k]) == TYPE_FLOAT): o[k] = clampi(int(d[k]), 0, COUNT[k] - 1)
	var s := ""
	for c in String(d.get("callsign", "")).to_upper().left(10): if ABC.contains(c): s += c
	o.callsign = s if s != "" else "ROOK"; return o

static func encode(d: Dictionary) -> String: ## e.g. "0012010110-07-ROOK"
	var a := clean(d); var s := ""
	for k in ORDER: if k != "number": s += ABC[a[k]]
	return "%s-%02d-%s" % [s, a.number, a.callsign]

static func decode(code: String) -> Dictionary: ## empty when the code is not valid
	var p := code.strip_edges().to_upper().split("-", true, 2)
	if p.size() < 3 or p[0].length() != ORDER.size() - 1 or not p[1].is_valid_int(): return {}
	var d := {"number": int(p[1]), "callsign": p[2]}; var i := 0
	for k in ORDER:
		if k == "number": continue
		var v := ABC.find(p[0][i]); i += 1
		if v < 0 or v >= COUNT[k]: return {}
		d[k] = v
	return clean(d)

static func random(seed_ := -1) -> Dictionary:
	var r := RandomNumberGenerator.new(); if seed_ >= 0: r.seed = seed_
	else: r.randomize()
	var d := {}
	for k in COUNT: d[k] = r.randi() % COUNT[k]
	d.build = [0, 1, 1, 2][r.randi() % 4]; d.callsign = ["ROOK", "MOLE", "ASH", "WREN", "TALLOW", "KESTREL", "FLINT", "SEXTON", "MARL", "HOLLOW", "PLUMB", "BADGER"][r.randi() % 12]; return clean(d)

## For the lobby: keeps the player's own accent unless a squadmate already has it, then gives the next free one.
static func distinct_accent(wanted: int, taken: Array) -> int:
	for i in ACCENT.size():
		var a := (wanted + i) % ACCENT.size()
		if not taken.has(a): return a
	return wanted

static func accent_colour(d: Dictionary) -> Color: return Color(ACCENT[clampi(d.accent, 0, 9)][1])
