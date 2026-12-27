class_name Shelves
## Where something can stand on each of the three shelf layouts: the clear gaps between what is stored there.
## [along the shelf, height of the board, out from the back], in metres. No two on one shelf share a place along it.
const SLOTS := {
	"shelf": [[-.20, .6125, .10], [.20, .6125, .10], [-.55, 1.1125, .12], [.72, 1.5125, .10], [.38, .1625, .10]],
	"shelfb": [[-.20, .6125, .10], [.20, .6125, .10], [.62, .9925, .12], [-.68, 1.4125, .10], [-.44, .1625, .10]],
	"shelfc": [[-.20, .6125, .10], [.20, .6125, .10], [-.76, 1.1825, .12], [.02, 1.1825, .12], [.66, .1625, .10], [.44, 1.5725, .10]]}
const CHANCE := .11                      ## for each gap: about one thing on every other shelf

## The same dice on every machine, thrown after all the others so that nothing else moves
static func fill(lv: LevelBase, r: RandomNumberGenerator) -> void:
	var n := 0
	for g in lv.L.found.get("shelves", []):
		var j := 0
		for s in SLOTS[g.get_meta("layout")]:
			var got: Array = lv._roll(r, CHANCE); var key := "sh_%d_%d" % [n, j]; j += 1
			if got.is_empty() or Salvage.taken.has(key): continue
			var p: Vector3 = g.to_global(Vector3(s[0], s[1] + .003, s[2]))
			if lv._laid.any(func(q): return q.distance_to(p) < .30): continue # something the mission put there itself
			lv._put_out(key, got, p)
		n += 1
