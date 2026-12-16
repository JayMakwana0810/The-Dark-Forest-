[README.md](https://github.com/user-attachments/files/36435829/README.md)
# 🌲 THE DARK FOREST

A small first-person 3D horror survival game built with **Godot 4** and **GDScript**. It uses no external assets: all models are placeholder shapes built in code, and every sound is generated procedurally.

You wake up trapped in a dark, foggy forest at night, and something is hunting you. Find the **3 missing keys**, unlock the **abandoned cabin**, and make it inside alive.

![Forest](screenshot_forest.png)
![Cabin](screenshot_cabin.png)

## Features

- First-person movement (WASD), mouse look, and sprint with a stamina bar
- Toggleable flashlight that flickers when the monster is near
- Dense, randomly generated forest with trees, rocks and logs, plus fog, volumetric lighting, moonlight and real-time shadows
- A monster with patrol, chase and search AI. It sees you (from further away if your flashlight is on) and hears you (sprinting is loud)
- 3 collectible keys, placed randomly in each region of the map every run
- Cabin exit door that unlocks only when you hold all keys
- Main menu, pause menu, game-over screen and victory screen
- Heartbeat, ambient wind and drone, monster growls and footsteps, and random creepy sounds, all generated in code

## Controls

| Key | Action |
|---|---|
| W A S D | Move |
| Mouse | Look |
| Shift | Sprint (uses stamina) |
| F | Toggle flashlight |
| E | Interact (cabin door) |
| Esc | Pause |

## How to play

1. Explore the forest and collect the **3 glowing gold keys**.
2. Head to the **cabin with the warm light**. It gets much brighter once you hold all keys.
3. Press **E** at the door, then walk inside to escape.
4. Avoid the creature. Sprinting is loud and a lit flashlight makes you easy to spot. Break line of sight (trees and fog help) and it will lose you after a few seconds. Picking up a key makes noise, and the creature will come to investigate.

## How to run

1. Install [Godot 4.3 or newer](https://godotengine.org/download) (the standard version, not .NET).
2. Clone or download this repository.
3. In Godot's Project Manager, click **Import** and select `project.godot`.
4. Press **F5** to play. The main menu is the start scene.

**Requirements:** a Vulkan-capable GPU (Forward+ renderer). On older hardware, go to *Project → Project Settings → Rendering → Renderer* and switch to **Compatibility**. Everything still works, but the volumetric fog is skipped.

## Project structure

```
project.godot            input map, main scene, physics layers
scenes/
  main_menu.tscn  game.tscn  player.tscn  monster.tscn  key.tscn  hud.tscn
scripts/
  game.gd           builds environment, spawns everything, win/lose rules
  forest.gd         ground, boundary, MultiMesh trees, rocks, logs
  cabin.gd          cabin, door, interaction and victory zones
  player.gd         first-person controller, stamina, flashlight
  monster.gd        patrol / chase / search AI, steering, placeholder model
  key_pickup.gd     collectible key
  hud.gd            HUD, pause / game-over / victory panels
  audio_gen.gd      procedural sound effects
  audio_manager.gd  ambience, heartbeat, random scary sounds
  main_menu.gd  ui_style.gd
shaders/
  vignette.gdshader
tests/
  smoke_test.gd     headless gameplay test
```

Physics layers: 1 = world, 2 = player, 3 = monster.

## Tuning

Gameplay values are constants at the top of the scripts:

- `player.gd`: walk and sprint speed, stamina drain and regen
- `monster.gd`: sight ranges, patrol, search and chase speeds, forget time
- `game.gd`: map size, key regions, player start, cabin position

## Tests

A headless smoke test plays through the game: input actions, movement, sprint, flashlight, key pickup, locked and unlocked door, victory, game over, monster sight detection, patrol, and chasing the player through the forest.

```
godot --headless --fixed-fps 60 --path . -s res://tests/smoke_test.gd
```

The headless renderer prints harmless `mesh_get_surface_count` errors. You can ignore them.

## License

Add your preferred license (for example MIT) before publishing.
