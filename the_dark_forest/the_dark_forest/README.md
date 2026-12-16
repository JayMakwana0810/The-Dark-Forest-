# THE DARK FOREST

A small first-person 3D horror survival game for **Godot 4.3+** (GDScript, no external assets).

You are trapped in a dark forest at night. Something is hunting you. Find the **3 keys**, unlock the
**abandoned cabin**, and get inside to escape.

## How to launch
1. Install **Godot 4.3 or newer** (standard build, not .NET): https://godotengine.org/download
2. Open the Godot Project Manager -> **Import** -> select `project.godot` in this folder.
3. Press **F5** (Play). The main menu is the start scene.

Needs a Vulkan-capable GPU (Forward+ renderer). On very old hardware: Project Settings -> Rendering ->
Renderer -> switch to *Compatibility* (everything works, only the volumetric fog is skipped).

## Controls
| Key | Action |
|---|---|
| W A S D | Move |
| Mouse | Look |
| Shift | Sprint (uses stamina; the bar appears bottom-left) |
| F | Toggle flashlight |
| E | Interact (cabin door) |
| Esc | Pause |

## How to play
- Keys are gold, glow and float. Walk into one to collect it. One spawns in each of three regions of the
  forest, at a random spot, every run.
- Once you have all 3, press **E** at the cabin door (the warm light in the north). Walk inside to win.
- **The creature** patrols, and also lingers near the keys. It notices you by:
  - **sight** - far further away if your flashlight is on, but only in front of it and with a clear line of sight;
  - **sound** - sprinting is loud, walking is quiet nearby.
- Walking speed 3.8, sprint 6.4, creature chase 4.6 (+0.3 for each key you hold). You can outrun it only while
  stamina lasts - break line of sight (trees, fog) and it will lose you after ~5 s and search where it last saw you.
- Picking up a key is noisy: the creature goes to investigate.
- Heartbeat, vignette and a flickering flashlight warn you when it is close.

## Project layout
```
project.godot            input map, main scene, physics layers
scenes/   main_menu, game, player, monster, key, hud (.tscn)
scripts/
  game.gd           builds environment, spawns everything, win/lose rules
  forest.gd         ground, boundary, MultiMesh trees, rocks, logs (+ spatial grid)
  cabin.gd          cabin, door, interaction + victory zones, porch light
  player.gd         first-person controller, stamina, flashlight
  monster.gd        patrol / chase / search AI, steering, placeholder model
  key_pickup.gd     collectible key
  hud.gd            HUD, pause / game over / victory panels
  audio_gen.gd      all sound effects generated procedurally
  audio_manager.gd  ambience, heartbeat, random scary one-shots
  main_menu.gd, ui_style.gd
shaders/vignette.gdshader
tests/smoke_test.gd      headless gameplay test (see below)
```
Physics layers: 1 = world, 2 = player, 3 = monster.

## Tuning
Constants at the top of `player.gd` (speeds, stamina), `monster.gd` (sight ranges, speeds, forget time) and
`game.gd` (map size, key regions, start positions).

## Tests
```
godot --headless --fixed-fps 60 --path . -s res://tests/smoke_test.gd
```
Plays the game headlessly: input actions, movement, sprint, flashlight, key pickup, locked/unlocked door,
victory, monster catch -> game over, sight detection, patrol, and chasing the player through the forest.
(The headless renderer prints harmless `mesh_get_surface_count` errors; ignore them.)
