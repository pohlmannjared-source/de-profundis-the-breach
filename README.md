# De Profundis: The Breach (demo 0.9.3)

![The nest](docs/nest.jpg)

A horror descent shooter. Everything down there is blind, and hunts by sound. Play alone, or with up to four people.

**Windows:** download `De_Profundis_Demo_Windows.zip` from the [latest release](../../releases/latest), unzip it, run `DeProfundis.exe`. Windows may say the publisher is unknown, because the game is not signed: More info, then Run anyway.

## Playing with friends (LAN or Hamachi)
Everyone needs the same version.
1. **Hamachi:** everybody joins the same Hamachi network. On a normal home network, skip this.
2. **The host** picks PLAY, MULTIPLAYER, HOST, and is put in the operations centre. The addresses to give out are on screen; Esc has buttons to copy them. Over Hamachi use the one starting with `25.`, on a home network the one marked LAN. If Windows asks, allow the game on **public and private** networks (Windows treats Hamachi as public).
3. **Everyone else** picks PLAY, MULTIPLAYER, types that address and clicks JOIN. You walk into the same room. Kit is in the armoury, your look is at the locker in your own cabin.
4. The host chooses the mission at the chart table. When everyone is in the cage, anybody can pull the lever.

It does not connect? On the host's PC, allow UDP port **24640** in Windows Firewall. Check that Hamachi shows a green dot, not a blue one or a warning triangle.

In co-op: nobody can join once the mission has started, menus do not stop the world, and there is no friendly fire. When someone goes down, hold F next to them for four seconds within 45 seconds. If they bleed out, they come back at the next checkpoint. If everybody is down, the host can restart from the checkpoint. Ammunition boxes serve every operator once; trauma kits and batteries go to whoever takes them.

![A squad](docs/squad.jpg)

## Missions
Choose one at the chart table in the operations centre, then take the hoist. At the end of 1 and 2 you can go home, or go deeper with what you are carrying.

1. **Dead Air** (Level 640). Find Survey Kilo's recorder.
2. **Black Water** (Level 780). Three sluice gates; each one opens a road and drowns another. Sound carries twice as far in water. Cold builds up, and heaters and dry ground take it away. You have about twelve seconds of breath, much longer with the rebreather. Someone down there is still alive: hold on to him.
3. **Load-Bearing** (Level 930). Carry three jacks to three failing supports. Gunfire loads the roof. About once a minute the ground shakes for thirteen seconds, and while it does nothing can hear you. The last decision is saved with your game.
4. **The Quiet Floor** (Level 1,040). A research floor where everybody is still at their desk and 54 creatures are asleep around them. Copy three files. Copying is silent; your footsteps and the motor of the last door are not, and steady noise hides both, so machines are worth starting. The fans cover Records and the archive, the centrifuge covers Biology, the kitchen extraction covers the canteen and the director's office, the public address covers the south corridor. Each runs for about a minute. Sleepers stir before they wake, so stop when one sniffs. Carpet is quiet, tile is not.

![Black Water](docs/black-water.jpg)
![Load-Bearing](docs/load-bearing.jpg)
![The Quiet Floor](docs/quiet-floor.jpg)

Sliding doors open for whoever walks up to them, creatures included. The motor is quiet, but not silent.

## Difficulty
Easy, Normal, Hard or Nightmare, chosen on the briefing screen at the chart table. In a squad the host chooses for everyone. Harder means tougher creatures that hit harder, hear better, run a little faster and come in larger numbers; on Hard and Nightmare ammunition boxes hold half. Salvage pays 25%, 60% or 120% more than on Easy.

## Salvage, money, upgrades
At least thirteen finds are scattered through every mission, in different places each trip: voice tapes, rock cores, control boards, tissue samples, pump motors, seismic drums and black fossils. The best lie where they sleep. You carry five slots' worth (heavy finds take two), and every kilo makes you slower and louder.

- Lockers open, and top bunks, shelves and desks are worth a look. Most hold nothing.
- **Every mission has an assay vault**: the best salvage on the level, more than one pack will hold. A drill is clamped to the door. It takes 80 seconds, jams twice, and brings company the whole time. You can stop it and go quiet; it picks up where it was. Mission 1: Pump Station 2. Mission 2: the boiler house. Mission 3: the crew mess. Mission 4: behind the fans in Plant.
- It is yours when the hoist reaches the surface. Going deeper instead takes it down with you.
- If you die, the pack stays where you fell. Get back to it and it is yours again. Die before that and it is gone.
- Sell it at **Okafor's counter** in the armoury. Spend it at the **bench** (weapons, attachments, plates) or the **fitting station** in the med bay (health, slow recovery, carry space, one self-revive per trip, extra ammunition).
- In co-op everyone has their own pack, money and upgrades. Press K to put something down for a friend, or pick up a fallen friend's pack.

You start with the carbine, the sidearm, a red dot, a weapon light and a plate carrier. A save from an older version keeps the kit it was carrying and is paid for the missions already finished.

**Firing range:** the door beside Okafor. Every weapon is free to try there, bought or not. The paper targets take as many hits as the real thing. The crate in the corner fills every magazine.

**Cabins:** four, off the crew room. In a squad each operator wakes up in their own, with their name and colour over the door.

## Map inspector
MAP INSPECTOR on the main menu, or F8 while playing alone. The level is held still and you fly through it. Left-click where something is wrong, choose a type and write a line; a picture and the exact place are kept with it. Right-click or X deletes the note you aim at and Z brings it back. Tab lists the notes (with an X on each, and buttons to clear the done ones, this map or everything), the maps and the places to jump to, and saves everything to `De_Profundis_map_notes.zip` on the desktop.

## Controls
| Key | Action | Key | Action |
|---|---|---|---|
| Space | Jump, climb, hold to swim up | | |
| WASD | Move (up/down on a rope) | T | Torch |
| Shift | Sprint | N | Night vision |
| Ctrl / C | Crouch hold / toggle | B | Rebreather |
| Q / E | Lean | H | Trauma kit |
| F | Interact (hold for some) | J | Swap battery |
| LMB / RMB | Fire / aim or raise shield | G / X / Z | Noisemaker / flare / chem-light |
| R | Reload | V | Melee or shield bash |
| 1 / 2 / 3 | Primary / sidearm / pick | 4 / 5 | Frag / lay a shock mine |
| K | Leave the cheapest salvage | F8 | Map inspector (solo) |
| Esc | Pause | | |

## Operators
Change yours at the locker in your cabin, or with OPERATOR on the title menu. The look is saved with your game.
- `scripts/appearance.gd`: every option (parts, colours, presets), plus the operator code
- `scripts/operator_model.gd`: builds and poses an operator from an appearance; also used for everyone in the hub and mission
- `scripts/operator_ui.gd`: the customisation screen


## Where things are
- `scripts/g.gd`: weapon stats, attachments, gear, weights, settings and saving
- `scripts/player.gd`: movement, noise, weapons, stress, air
- `scripts/creature.gd` (hearing and behaviour), `scripts/creature_rig.gd` (animation)
- `scripts/hub.gd`, `scripts/tutorial.gd`, `scripts/mission.gd`, `scripts/mission2.gd`, `scripts/mission3.gd`, `scripts/mission4.gd`: the levels, step by step
- `scripts/deep.gd`: what missions 2 to 4 share; `scripts/survivor.gd`: Teo; `MISSIONS` in `scripts/g.gd`: titles and briefings
- `scripts/salvage.gd`: the finds, what they are worth and where they turn up; `PRICE` and `UPGRADES` in `scripts/g.gd`: what things cost
- `scripts/inspector.gd`: the map inspector
- `scripts/net.gd`: co-op connection, lobby and messages; `scripts/squadmate.gd`: another player as you see them
- `assets/levels/*.json`: positions of props, lights and markers. Edit these to move things.
- `shaders/worn.gdshader`: the paint, rust and bare-metal look, tuned per material in `materials/`
- `tools/`: import helper and navigation baking. Only `post_import.gd` is needed by the project.

If you change the mission's cave or solid props, run `tools/navbake.tscn -- level=mission2` (or 1, 3, 4) to rebuild the creatures' navigation.

Save file: `%APPDATA%/Godot/app_userdata/De Profundis - The Breach (Demo)/de_profundis.json`

Sounds: built from public domain (CC0) recordings: the Free Firearm Sound Library, rubberduck and Kenney.

Fonts: Barlow Condensed and Share Tech Mono (SIL Open Font License, see `assets/fonts`).

## What lives down there
- **Adults** hunt alone. A rifle needs about six hits to the body, or three to the head.
- **Runts** are small, quick and frail, and come in packs of three. They are more alarm than threat: a fight with them wakes everything else.
- **They hunt together.** When one hears something worth killing it calls the others: three quick clicks. If two clicks answer from somewhere else, that one is going round to wait for you. A soft double tick from the dark is something already waiting. Walk quietly round it, throw a noisemaker, or go another way. When one springs, they all do.
- **The matriarch** is huge, slow to stagger and hears further than the rest. You do not need to kill her. Let her sleep, or throw a noisemaker the other way.

## How co-op is balanced
Set by squad size when the mission starts. Solo play is unchanged.

| | 1 | 2 | 3 | 4 |
|---|---|---|---|---|
| Creature toughness | x1.0 | x1.35 | x1.7 | x2.05 |
| Time a creature resists being staggered again | 0 s | 0.8 s | 1.6 s | 2.4 s |
| Creatures answering the generator | 1 | 1 | 2 | 2 |
| Wait for the hoist | 45 s | 52 s | 59 s | 66 s |
| Attacks while waiting (every third is a pack of runts, and the matriarch comes last) | 8 | 11 | 14 | 17 |
| At once near the hoist | 4 | 5 | 6 | 7 |

Missions 2 and 3 use the same rules: longer waits, bigger packs, one jack each, and Teo needs everyone.

To tune it, search for `Net.size` in `scripts/mission.gd`, `scripts/deep.gd` and `scripts/creature.gd`.
