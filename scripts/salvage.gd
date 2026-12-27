class_name Salvage
extends Object
## What is worth carrying home. A pack holds only so much, it is only yours once the hoist is back at the surface,
## and if you die it stays where you fell.

## name, model, slots, kg, value at Level 640, what Okafor makes of it
const KINDS := {
	"tape": ["Voice tape", "s_tape", 1, .4, 110, "Somebody's last week. Lund listens to all of them, so you don't have to."],
	"core": ["Rock core", "s_core", 1, 1.3, 135, "See the black band? That isn't in any book. She pays by the centimetre."],
	"board": ["Control board", "s_board", 1, .6, 165, "Nobody makes these any more. Half the pumps up here run on dead men's spares."],
	"jar": ["Tissue sample", "s_jar", 1, .9, 220, "Don't shake it. Don't tap it. It taps back."],
	"motor": ["Pump motor", "s_motor", 2, 6.0, 400, "Heavy as sin. Keeps this place dry for a year."],
	"drum": ["Seismic drum", "s_drum", 2, 3.2, 500, "The last sheet's still on it. That's the rhythm. That's the actual rhythm."],
	"gold": ["Assay gold", "s_gold", 1, 4.0, 360, "Funny. Whole mountain of trouble, and this is still only gold."],
	"case": ["Sealed sample case", "s_case", 2, 5.0, 720, "Seal's not broken. Good. Leave it that way. I mean it."],
	"fossil": ["Black fossil", "s_fossil", 2, 4.5, 620, "It was never alive, she says. Then she locks it in the good safe."],
}
const DEEPER := {"mission1": 1.0, "mission2": 1.3, "mission3": 1.6, "mission4": 1.8}  ## the further down it lay, the more it fetches
const COUNT := [5, 4, 4]                                                ## how many turn up, from easy to foolhardy
const FIND := [["tape", "tape", "core", "core", "board"], ["core", "jar", "jar", "board", "motor"], ["jar", "drum", "fossil", "fossil", "drum"]]
const SPOTS := {
	"mission1": [["am1", "med1", "log2", "log5", "q2", "q3", "p2", "s1", "s5", "am2", "bat2"], ["p4", "am8", "am3", "s2", "am4", "s3", "med5", "log3"], ["n1", "n4", "n8", "n3", "n5", "log7", "am7", "cr_d1"]],
	"mission2": [["am1", "log1", "med1", "am2", "a1", "a5", "bat2", "j1", "log3"], ["a4", "b3", "am4", "b2", "am5", "d2", "log5", "log4"], ["c1", "c3", "c4", "d4", "d5", "am6", "am7", "c2"]],
	"mission3": [["am1", "log1", "a2", "a4", "a6", "am2", "c5", "d5", "a3"], ["am3", "am4", "c2", "d2", "am5", "am6", "med2", "med3"], ["f1", "f3", "f4", "f5", "am9", "med5", "log5", "g1", "e2"]],
	"mission4": [["p1", "p2", "p3", "p4", "p5", "p6", "p7", "log1"], ["u1", "u2", "u3", "u4", "u5", "u6", "u7"], ["v1", "v2", "v3", "v4", "v5", "v6"]]}

static var roll := 1              ## the dice for this trip. The host's are used by everyone
static var trip := []             ## which trip `taken` and `loose` belong to
static var taken := {}            ## finds already picked up, so a checkpoint does not bring them back
static var loose := {}            ## things put down again: key -> [kind, value, position], or ["bag", things, position, owner, name]
static var risen := false         ## the one self-revive of this trip is used up
static var count := 0

static func fresh() -> void: roll = randi() % 900000 + 1
## Riding straight on to the next level keeps the same dice: new finds, but the self-revive is not renewed.
static func enter(level: String) -> void:
	if trip == [roll, level]: return
	if trip.is_empty() or trip[0] != roll: risen = false
	trip = [roll, level]; taken = {}; loose = {}

static func title(k: String) -> String: return KINDS[k][0]
static func slots(k: String) -> int: return KINDS[k][2]
static func used(pack: Array) -> int:
	var n := 0
	for q in pack: n += slots(q[0])
	return n
static func worth(pack: Array) -> int:
	var n := 0
	for q in pack: n += int(q[1])
	return n
static func kg(pack: Array) -> float:
	var n := 0.0
	for q in pack: n += KINDS[q[0]][3]
	return n
static func money(n: int) -> String:
	var s := str(absi(n)); var i := s.length() - 3
	while i > 0: s = s.insert(i, ","); i -= 3
	return ("-$" if n < 0 else "$") + s

## What would have to be left behind to make room for this: [] if it simply fits, null if it is not worth it.
static func swap(pack: Array, size: int, k: String, v: int):
	var need := used(pack) + slots(k) - size
	if need <= 0: return []
	var o := range(pack.size()); o.sort_custom(func(a, b): return float(pack[a][1]) / slots(pack[a][0]) < float(pack[b][1]) / slots(pack[b][0]))
	var out := []; var lost := 0
	for i in o:
		if need <= 0: break
		if slots(pack[i][0]) == 2 and need == 1 and o.any(func(j): return j not in out and slots(pack[j][0]) == 1 and int(pack[j][1]) < int(pack[i][1])): continue
		out.append(i); need -= slots(pack[i][0]); lost += int(pack[i][1])
	return out if need <= 0 and lost < v else null

## The hoist is up. Everything in the pack goes to Okafor's counter. Returns a line for the report.
static func bank(p: Player) -> String:
	if p == null or p.pack.is_empty(): return ""
	var n := p.pack.size(); var w := 0 # danger money: the harder the descent, the better it pays
	for q in p.pack: var v := int(round(int(q[1]) * float(G.dif().pay) / 5.0)) * 5; w += v; G.progress.stash.append([q[0], v])
	p.pack = []; G.save(); return "\n\n[color=#ffb84d]SALVAGE BROUGHT UP[/color]   %d piece%s, worth [b]%s[/b]. Okafor is waiting at his counter." % [n, "" if n == 1 else "s", money(w)]
