extends StaticBody3D
## What a swing or a shot meets when the way is nailed shut.
var b: Boards
func hew(w: String, hv: bool) -> void: var d: float = {"fireaxe": 1.6, "machete": .5, "wrench": .7, "sledge": 2.4, "bat": .6, "spear": .4, "knife": .2}.get(w, .4) * (1.7 if hv else 1.0); Net.ask("_ask_board", [b.key, d])
