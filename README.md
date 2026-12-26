# De Profundis: The Breach (demo 0.5)

A horror descent shooter. Everything down there is blind, and hunts by sound. Play alone, or with up to four people.

![The nest](docs/nest.jpg)

**Windows:** download `De_Profundis_Demo_Windows.zip` from the [latest release](../../releases/latest), unzip it, run `DeProfundis.exe`. Windows may say the publisher is unknown, because the game is not signed: More info, then Run anyway.

## Playing with friends (LAN or Hamachi)
Everyone needs the same version.
1. **Hamachi:** everybody joins the same Hamachi network. On a normal home network, skip this.
2. **The host** picks CO-OP, then HOST. If Windows asks, allow the game on **public and private** networks (Windows treats Hamachi as public). Click the address starting with `25.` to copy it and send it to your friends. On a home network, use the one marked LAN.
3. **Everyone else** picks CO-OP, types that address, and clicks JOIN. Set up OPERATOR and LOADOUT, then READY.
4. The host clicks START.

It does not connect? On the host's PC, allow UDP port **24640** in Windows Firewall. Check that Hamachi shows a green dot, not a blue one or a warning triangle.

In co-op: nobody can join once the mission has started, menus do not stop the world, and there is no friendly fire. When someone goes down, hold F next to them for four seconds within 45 seconds. If they bleed out, they come back at the next checkpoint. If everybody is down, the host can restart from the checkpoint. Ammunition boxes serve every operator once; trauma kits and batteries go to whoever takes them.

![A squad](docs/squad.jpg)

## Controls
| Key | Action | Key | Action |
|---|---|---|---|
| Space | Jump, climb over or onto things | | |
| WASD | Move (up/down on a rope) | T | Torch |
| Shift | Sprint | N | Night vision |
| Ctrl / C | Crouch hold / toggle | B | Rebreather |
| Q / E | Lean | H | Trauma kit |
| F | Interact (hold for some) | J | Swap battery |
| LMB / RMB | Fire / aim or raise shield | G / X / Z | Noisemaker / flare / chem-light |
| R | Reload | V | Melee or shield bash |
| 1 / 2 | Primary / sidearm | Esc | Pause |

## Operators
Change yours at the locker in the armoury, or with OPERATOR on the title menu. The look is saved with your game.
- `scripts/appearance.gd`: every option (parts, colours, presets), plus the operator code
- `scripts/operator_model.gd`: builds and poses an operator from an appearance; also used for everyone in the hub and mission
- `scripts/operator_ui.gd`: the customisation screen


## Where things are
- `scripts/g.gd`: weapon stats, attachments, gear, weights, settings and saving
- `scripts/player.gd`: movement, noise, weapons, stress, air
- `scripts/creature.gd` (hearing and behaviour), `scripts/creature_rig.gd` (animation)
- `scripts/hub.gd`, `scripts/tutorial.gd`, `scripts/mission.gd`: the three levels, step by step
- `scripts/net.gd`: co-op connection, lobby and messages; `scripts/squadmate.gd`: another player as you see them
- `assets/levels/*.json`: positions of props, lights and markers. Edit these to move things.
- `shaders/worn.gdshader`: the paint, rust and bare-metal look, tuned per material in `materials/`
- `tools/`: import helper and navigation baking. Only `post_import.gd` is needed by the project.

If you change the mission's cave or solid props, run `tools/navbake.tscn` to rebuild the creatures' navigation.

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

To tune it, search for `Net.size` in `scripts/mission.gd` and `scripts/creature.gd`.
