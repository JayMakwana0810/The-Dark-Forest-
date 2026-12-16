🌲 THE DARK FOREST

A small first-person 3D horror survival game built with Godot 4 and GDScript, using no external assets. All models are placeholder shapes built in code, and every sound is generated procedurally.

You wake up trapped in a dark, foggy forest at night, and something is hunting you. Find the 3 missing keys, unlock the abandoned cabin, and make it inside alive.

Forest
Cabin

Features
First-person movement (WASD), mouse look, and sprint with a stamina bar
Toggleable flashlight that flickers when the monster is near
Dense, randomly generated forest with trees, rocks and logs, plus fog, volumetric lighting, moonlight and real-time shadows
A monster with patrol, chase and search AI. It sees you (further away if your flashlight is on) and hears you (sprinting is loud)
3 collectible keys, randomly placed in each region of the map every run
Cabin exit door that unlocks only when you hold all keys
Main menu, pause menu, game-over screen and victory screen
Heartbeat, ambient wind and drone, monster growls and footsteps, and random creepy sounds, all generated in code
Controls
Key	Action
W A S D	Move
Mouse	Look
Shift	Sprint
F	Flashlight
E	Interact (cabin door)
Esc	Pause
How to run
Install Godot 4.3+ (standard version)
Clone or download this repo
In Godot's Project Manager, click Import and select project.godot
Press F5 to play

Requires a Vulkan-capable GPU. On older hardware, switch the renderer to Compatibility under Project Settings → Rendering → Renderer.

scenes/    main_menu, game, player, monster, key, hud
scripts/   game, forest, cabin, player, monster, key_pickup, hud, audio_gen, audio_manager
shaders/   vignette
tests/     headless gameplay smoke test

godot --headless --fixed-fps 60 --path . -s res://tests/smoke_test.gd
