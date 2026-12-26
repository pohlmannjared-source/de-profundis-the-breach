class_name Hub
extends LevelBase
## Station Meridian operations centre.
var hoist: Hoist
var talk := 0
var going := false

func start(_cp: int) -> void:
	setup("hub", m0()); player.face(m("cmd")); player.disarm(true); player.collision_mask = 1 | 32; for t in ["dA", "dT", "dC", "dS"]: SlideDoor.wrap(tag(t))
	Snd.bed("amb", "amb_hub", -9); Snd.bed("music", "", 0, "Music")
	Interact.make(self, m("cmd") + Vector3.UP * 1.25, Vector3(.8, 1.4, .8), "Talk to Commander Vance", _vance); Interact.make(self, m("qm") + Vector3.UP * 1.25, Vector3(.8, 1.4, .8), "Talk to Quartermaster Okafor", _okafor)
	Interact.make(self, m("term"), Vector3(1.9, .5, 1.0), "Mission briefing", _brief); Interact.make(self, m("bench"), Vector3(2.4, .8, .7), "Customise loadout", _bench)
	Interact.make(self, m("locker") + Vector3(0, 1.1, 0), Vector3(1.3, 1.9, .8), "Your locker: change operator", func(): G.main.show_operator(func(): player._dress(); say("Okafor", "Now I can tell you apart from the others.")))
	Interact.make(self, m("med"), Vector3(.7, 1.2, .6), "Med station", func(): Snd.play("heal", -4); hud.toast("VITALS NOMINAL"))
	Interact.make(self, m("lift") + Vector3(0, 1.2, 0), Vector3(1.0, 1.6, 2.0), "Take the lift to the training wing", func(): _leave("tutorial"))
	hoist = Hoist.wrap(tag("cage")); hoist.lever.prompt = "Deploy to Level 640"; hoist.lever.hold = .8; hoist.lever.gate = func(): return "" if G.progress.accepted else "No active mission. Check the briefing table."
	hoist.lever.action = _deploy
	doc(m("logA"), "Duty roster, day 214", "Hoist watch: Mercer.\nSeismic: Lund.\nMedical: [i]vacant since the 3rd[/i]\n\nReminder from Cmdr Vance: the red telephone is not a joke, it does not need a sign on it, and whoever keeps taking the sign down is correct.\n\nThe Maw widened 4 cm overnight. That is normal for a Tuesday.")
	doc(m("logB"), "Letter, unsent", "Ana,\n\nThey asked me to go down with Kilo as their fourth and I said yes before he finished the sentence. You know how I am.\n\nIt is not like a cave. In a cave you can tell the rock doesn't care about you.\n\nWhen the hoist stops there is about a second where everything is quiet, and then something down there goes quiet too. Like it was talking and we walked in.\n\nI will call Sunday.\n\nT.")
	if not G.progress.intro: _intro()
	else: _objective(); if G.progress.mission1: say("Vance", "Good to see you standing. The table's yours when you want it.") 
	
func m0() -> Vector3: return Vector3(-5, .18, 4.4)

func _objective() -> void:
	if not G.progress.tutorial: hud.objective("Report in", "Speak to Commander Vance.\nThen take the lift in the training wing."); hud.markers = [[m("cmd") + Vector3.UP * 2.1, "VANCE"]]
	elif not G.progress.accepted: hud.objective("Mission briefing", "Read the briefing at the chart table."); hud.markers = [[m("term") + Vector3.UP * .5, "BRIEFING"]]
	else: hud.objective("Deploy", "Check your loadout in the armoury. Your locker is there too.\nPull the lever in the hoist when ready."); hud.markers = [[m("bench") + Vector3.UP * .8, "ARMOURY"], [m("hoist") + Vector3.UP * 2.2, "HOIST"]]

func _intro() -> void:
	G.progress.intro = true; G.save(); await wait(1.5); hud.card("[right][b]STATION MERIDIAN[/b]\n78.4 N  /  surface -31 C\nDay 214 of the breach[/right]"); say("Vance", "You're the replacement. Good. Come down here where I can see you."); _objective(); await wait(7); hud.card("")

func _vance() -> void:
	hud.clear_say()
	if not G.progress.tutorial:
		say("Vance", "Eleven weeks ago the ice opened and took a drilling platform with it. We've been going down after it ever since."); say("Vance", "The things that live in there are blind. They don't need eyes. They heard you put your boots on this morning."); say("Vance", "Training wing is through the east door. Take the lift, do it properly, then we'll talk about Level 640."); mark(m("lift") + Vector3.UP * 1.6, "TRAINING"); hud.objective("Training", "Take the lift behind the east door.")
	elif not G.progress.accepted: say("Vance", "You passed. Lund says you flinched at the glass, but everyone flinches at the glass."); say("Vance", "Chart table. Read all of it. Twice."); _objective()
	elif not G.progress.mission1: say("Vance", ["Kilo were careful people. Think about that on the way down.", "If the radio starts screaming, that's the rock. If it stops, that's something else.", "Eighteen kilos of recorder. You carry it with both hands, so clear the way back first."][talk % 3]); talk += 1
	else: say("Vance", "We've played the recorder back four times. The tremors aren't random. They're a rhythm."); say("Vance", "Rest. Karst Maze team goes in when we've found more rope.")

func _okafor() -> void: hud.clear_say(); say("Okafor", ["Bench is behind you. Suppressor if you want to be quiet, shotgun if you've stopped caring.", "Take the rebreather. I don't care how good your lungs are.", "Weight is noise. Noise is teeth. Pack like you mean it."][talk % 3]); talk += 1

func _brief() -> void:
	if not G.progress.tutorial: say("Vance", "Hands off the table until you've done your training."); return
	G.main.show_brief(func(): G.progress.accepted = true; G.save(); _objective(); say("Vance", "Okafor will sort your kit out. Hoist is through the north door."))

func _bench() -> void: G.main.show_loadout(_objective)

func _leave(w: String) -> void:
	if going: return
	going = true; player.frozen = true; Snd.play("lever", -3); hud.fade_out(1.0); await wait(1.2); G.main.go(w)

func _deploy() -> void:
	if going: return
	going = true; unmark(); hoist.lever.enabled = false; hoist.gate(false); player.riding = true; player.collision_mask = 0; say("Vance", "Hoist two, you are cleared to descend. Bring them home, or bring me the box."); await wait(2.2); hoist.travel(-14, 2.4); await wait(3.2); hud.fade_out(1.6); await wait(2.0); G.main.go("mission1")

func _physics_process(_d: float) -> void: if player and player.global_position.y < -9.0 and not going: player.global_position = m0()
