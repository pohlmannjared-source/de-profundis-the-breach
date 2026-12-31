class_name MeleeAnim
extends RefCounted
## First-person melee, keyed by hand. A pose is where the grip is in front of the eye, which way the business end
## points and which way the back of the blade faces (the edge leads with the other side). Every swing is
## anticipation, a fast strike that lands exactly at the weapon's `hit` time, follow-through, and a slow recovery.

const REST := {"knife": Vector3(.55, .22, .95), "machete": Vector3(.92, .20, .22), "bat": Vector3(1.05, .16, .30), "spear": Vector3(.14, .22, .04), "wrench": Vector3(1.05, .16, .26), "fireaxe": Vector3(.98, .18, .42), "sledge": Vector3(.92, .18, .42)}
const HEAVY_WEIGHT := {"knife": .6, "machete": 1.0, "bat": 1.15, "spear": .9, "wrench": 1.0, "fireaxe": 1.25, "sledge": 1.4}

static func q(dir: Vector3, up: Vector3) -> Quaternion: return Basis.looking_at(dir.normalized(), up.normalized()).get_rotation_quaternion()
static func key(t: float, p: Vector3, rot: Quaternion, cam := Vector3.ZERO) -> Array: return [t, p, rot, cam]

## Which kind of blow this is: a sideways cut, an overhead chop or a thrust.
static func style(id: String, heavy: bool) -> String:
	if id == "spear" or id == "knife" and heavy: return "thrust"
	if id == "sledge" or heavy and id in ["fireaxe", "wrench", "machete"]: return "over"
	return "cut"

static func m_(v: Vector3, s: float) -> Vector3: return Vector3(v.x * s, v.y, v.z)

## The pose held while a heavy blow is drawn back.
static func drawn(id: String) -> Array:
	match style(id, true):
		"thrust": return [Vector3(.22, -.19, -.16) if id == "spear" else Vector3(.21, -.13, -.24), q(Vector3(-.10, .06, -1), Vector3.UP), Vector3(.012, -.035, .015)]
		"over": return [Vector3(.17, -.04, -.34), q(Vector3(.18, .80, .55), Vector3(0, -.57, .82)), Vector3(.035, -.012, .02)]
	return [Vector3(.25, -.11, -.45), q(Vector3(.80, .45, .40), Vector3(.2, -.4, -1)), Vector3(.01, -.045, .03)] # bat: cocked beside the head

## The whole swing as keys over 0..1. side: +1 starts on the right, -1 comes back the other way.
static func swing(id: String, heavy: bool, side: float, h: float, rest_p: Vector3, rest_q: Quaternion) -> Array:
	var rest := key(0.0, rest_p, rest_q); var K := [rest]; var w: float = HEAVY_WEIGHT[id] if heavy else 1.0
	var st_ := style(id, heavy); var d := drawn(id)
	if heavy: K = [key(0.0, d[0], d[1], d[2])]
	match st_:
		"thrust":
			var y := .012 * side; var reach := -.64 if id == "spear" else -.60
			K += [key(h * .55, Vector3(.21, -.19 + y, -.12 if id == "spear" else -.22), q(Vector3(-.12, .05, -1), Vector3.UP), Vector3(.012, -.025, .01)),
				key(h, Vector3(.06, -.14 + y, reach), q(Vector3(-.03, 0.0, -1), Vector3.UP), Vector3(-.018, .012, -.008)),
				key(h + .14, Vector3(.05, -.145 + y, reach - .05), q(Vector3(-.02, -.02, -1), Vector3.UP), Vector3(-.022 * w, .015, -.01)),
				key(minf(h + .34, .82), Vector3(.14, -.20, -.36), q(Vector3(-.12, .10, -1), Vector3.UP))]
		"over":
			var x := .05 * side; var up := q(Vector3(.14 + x, .80, .55), Vector3(0, -.57, .82))
			if not heavy: K.append(key(h * .62, Vector3(.17 + x, -.05, -.34), up, Vector3(.028, -.02 * side, .02 * side)))
			else: K.append(key(h * .50, Vector3(.17 + x, -.01, -.31), q(Vector3(.20, .62, .76), Vector3(0, -.77, .64)), Vector3(.045, -.012, .025)))
			K += [key(h * .84, Vector3(.14 + x, -.02, -.44), q(Vector3(x, .92, -.38), Vector3(0, .38, .92)), Vector3(.01, 0, 0)),
				key(h, Vector3(.07, -.17, -.52), q(Vector3(-.07 - x, -.02, -1), Vector3.UP), Vector3(-.035 * w, .012 * side, -.018 * side)),
				key(h + .13, Vector3(.03 - x, -.36, -.42), q(Vector3(-.14, -.80, -.58), Vector3(0, .59, -.80)), Vector3(-.065 * w, .022 * side, -.028 * side)),
				key(minf(h + (.30 if not heavy else .36), .80), Vector3(.05, -.37, -.40), q(Vector3(-.16, -.72, -.68), Vector3(0, .68, -.72)), Vector3(-.030 * w, .01 * side, -.01 * side))]
		"cut":
			var s := side; var flat: bool = id == "bat"; var rise := 0.0 if flat else .10
			var up := m_(Vector3(.2, -.4, -1) if flat else Vector3(1, .5, 0), s)
			var wp := Vector3(.25, -.11, -.45) if s > 0 else Vector3(-.09, -.11, -.46)
			if not heavy: K.append(key(h * .62, wp, q(m_(Vector3(.70, .55 + rise, .30), s), up), m_(Vector3(.008, -.040, .030), s)))
			else: K.append(key(h * .50, wp + Vector3(.02 * s, .02, .05), q(m_(Vector3(.62, .40, .68), s), up), m_(Vector3(.012, -.060, .040), s)))
			K += [key(h, Vector3(.05 * s + .03, -.15, -.50), q(m_(Vector3(-.10, .12 - rise, -1), s), up), m_(Vector3(-.012, .016, -.022) * w, s)),
				key(h + .13, Vector3(-.19, -.22, -.40) if s > 0 else Vector3(.31, -.22, -.40), q(m_(Vector3(-.94, -.12 - rise, -.28), s), m_(Vector3(.3, 1, 0), s)), m_(Vector3(-.022, .050, -.042) * w, s)),
				key(minf(h + .28, .80), Vector3(-.17, -.31, -.34) if s > 0 else Vector3(.28, -.31, -.34), q(m_(Vector3(-.82, -.20, .25), s), m_(Vector3(.3, 1, 0), s)), m_(Vector3(-.010, .022, -.018), s))]
	K.append(key(1.0, rest_p, rest_q))
	return K

## A shove with whatever is in the hands: brought across the body and driven forward.
static func shove(rest_p: Vector3, rest_q: Quaternion) -> Array:
	var across := q(Vector3(-.95, .22, -.20), Vector3(0, 1, 0))
	return [key(0.0, rest_p, rest_q), key(.20, Vector3(.17, -.17, -.28), across, Vector3(.02, 0, 0)), key(.38, Vector3(.09, -.13, -.60), across, Vector3(-.035, 0, 0)), key(.55, Vector3(.09, -.14, -.56), across, Vector3(-.015, 0, 0)), key(1.0, rest_p, rest_q)]

## Where the keys put things at time k. Positions follow a smooth curve through the keys, so nothing stops dead
## in the middle of a swing; the strike itself accelerates into the point of contact.
static func sample(K: Array, k: float, h := -1.0) -> Array:
	var i := 0
	while i < K.size() - 2 and k > K[i + 1][0]: i += 1
	var a: Array = K[i]; var b: Array = K[i + 1]; var u := clampf((k - a[0]) / maxf(.001, b[0] - a[0]), 0.0, 1.0)
	if h > 0.0 and is_equal_approx(b[0], h): u = u * u * (1.6 - .6 * u)        # accelerating into the hit
	elif h > 0.0 and is_equal_approx(a[0], h): u = 1.0 - (1.0 - u) * (1.0 - u) # and carried on past it
	elif i == 0 or i == K.size() - 2: u = u * u * (3.0 - 2.0 * u)
	var p0: Vector3 = K[maxi(i - 1, 0)][1]; var p3: Vector3 = K[mini(i + 2, K.size() - 1)][1]
	var p: Vector3 = (a[1] as Vector3).cubic_interpolate(b[1], p0, p3, u).lerp((a[1] as Vector3).lerp(b[1], u), .35)
	return [p, (a[2] as Quaternion).slerp(b[2], u), (a[3] as Vector3).lerp(b[3], u)]
