# De Profundis: The Breach (demo 0.6)

![The nest](docs/nest.jpg)

A horror descent shooter. Everything down there is blind, and hunts by sound. Play alone, or with up to four people.

**Windows:** download `De_Profundis_Demo_Windows.zip` from the [latest release](../../releases/latest), unzip it, run `DeProfundis.exe`. Windows may say the publisher is unknown, because the game is not signed: More info, then Run anyway.

## Playing with friends (LAN or Hamachi)
Everyone needs the same version.
1. **Hamachi:** everybody joins the same Hamachi network. On a normal home network, skip this.
2. **The host** picks CO-OP, then HOST. If Windows asks, allow the game on **public and private** networks (Windows treats Hamachi as public). Click the address starting with `25.` to copy it and send it to your friends. On a home network, use the one marked LAN.
3. **Everyone else** picks CO-OP, types that address, and clicks JOIN. Set up OPERATOR and LOADOUT, then READY.
4. The host picks the mission (the button next to START) and clicks START.

It does not connect? On the host's PC, allow UDP port **24640** in Windows Firewall. Check that Hamachi shows a green dot, not a blue one or a warning triangle.

In co-op: nobody can join once the mission has started, menus do not stop the world, and there is no friendly fire. When someone goes down, hold F next to them for four seconds within 45 seconds. If they bleed out, they come back at the next checkpoint. If everybody is down, the host can restart from the checkpoint. Ammunition boxes serve every operator once; trauma kits and batteries go to whoever takes them.

## Missions
Story order runs through the operations centre: read the briefing, then take the hoist. MISSIONS on the title menu opens any of them straight away. At the end of 1 and 2 you can go home, or go deeper with what you are carrying.

1. **Dead Air** (Level 640). Find Survey Kilo's recorder.
2. **Black Water** (Level 780). Three sluice gates; each one opens a road and drowns another. Sound carries twice as far in water. Cold builds up, and heaters and dry ground take it away. You have about twelve seconds of breath, much longer with the rebreather. Someone down there is still alive: hold on to him.
3. **Load-Bearing** (Level 930). Carry three jacks to three failing supports. Gunfire loads the roof. About once a minute the ground shakes for thirteen seconds, and while it does nothing can hear you. The last decision is saved with your game.

![Black Water](docs/black-water.jpg)
![Load-Bearing](docs/load-bearing.jpg)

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
| 1 / 2 | Primary / sidearm | Esc | Pause |

## Operators
![A squad](docs/squad.jpg)

Change yours at the locker in the armoury, or with OPERATOR on the title menu. The look is saved with your game.
- `scripts/appearance.gd`: every option (parts, colours, presets), plus the operator code
- `scripts/operator_model.gd`: builds and poses an operator from an appearance; also used for everyone in the hub and mission
- `scripts/operator_ui.gd`: the customisation screen


## Where things are
- `scripts/g.gd`: weapon stats, attachments, gear, weights, settings and saving
- `scripts/player.gd`: movement, noise, weapons, stress, air
- `scripts/creature.gd` (hearing and behaviour), `scripts/creature_rig.gd` (animation)
- `scripts/hub.gd`, `scripts/tutorial.gd`, `scripts/mission.gd`, `scripts/mission2.gd`, `scripts/mission3.gd`: the levels, step by step
- `scripts/deep.gd`: what missions 2 and 3 share; `scripts/survivor.gd`: Teo; `MISSIONS` in `scripts/g.gd`: titles and briefings
- `scripts/net.gd`: co-op connection, lobby and messages; `scripts/squadmate.gd`: another player as you see them
- `assets/levels/*.json`: positions of props, lights and markers. Edit these to move things.
- `shaders/worn.gdshader`: the paint, rust and bare-metal look, tuned per material in `materials/`
- `tools/`: import helper and navigation baking. Only `post_import.gd` is needed by the project.

If you change the mission's cave or solid props, run `tools/navbake.tscn -- level=mission2` (or 1, 3) to rebuild the creatures' navigation.

Save file: `%APPDATA%/Godot/app_userdata/De Profundis - The Breach (Demo)/de_profundis.json`

Fonts: Barlow Condensed and Share Tech Mono (SIL Open Font License, see `assets/fonts`).

## What lives down there
- **Adults** hunt alone. A rifle stops one in a few hits, the head counts double.
- **Runts** are small, quick and frail, and come in packs of three. They are more alarm than threat: a fight with them wakes everything else.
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
