extends Node3D
## Game controller: builds the world, spawns player / monster / keys, and runs the rules.

const PLAYER_SCENE := preload("res://scenes/player.tscn")
const MONSTER_SCENE := preload("res://scenes/monster.tscn")
const KEY_SCENE := preload("res://scenes/key.tscn")
const HUD_SCENE := preload("res://scenes/hud.tscn")

const MAP_HALF := 60.0
const TOTAL_KEYS := 3
const PLAYER_START := Vector3(0, 0.05, 46)
const CABIN_POS := Vector3(0, 0, -46)

## One key is placed in each region, at a random candidate spot.
const KEY_REGIONS := [
	[Vector2(-40, 24), Vector2(-46, 6), Vector2(-34, 38)],
	[Vector2(40, 22), Vector2(44, 4), Vector2(32, 36)],
	[Vector2(-18, -18), Vector2(20, -26), Vector2(-30, -34), Vector2(34, -30)],
]

var keys_collected := 0
var ended := false

var rng := RandomNumberGenerator.new()
var forest: Forest
var cabin: Cabin
var player: Player
var monster: Monster
var hud: GameHUD
var audio: AudioManager


func _ready() -> void:
	rng.randomize()
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_setup_environment()

	var key_positions: Array[Vector3] = _pick_key_positions()
	var zones: Array = [
		[Vector2(PLAYER_START.x, PLAYER_START.z), 7.0],
		[Vector2(CABIN_POS.x, CABIN_POS.z), 10.0],
	]
	for kp in key_positions:
		zones.append([Vector2(kp.x, kp.z), 3.5])

	forest = Forest.new()
	forest.name = "Forest"
	add_child(forest)
	forest.build(rng, MAP_HALF, zones)

	cabin = Cabin.new()
	cabin.name = "Cabin"
	cabin.position = CABIN_POS
	add_child(cabin)
	cabin.build()
	cabin.escaped.connect(_on_escaped)

	for kp in key_positions:
		var k: KeyPickup = KEY_SCENE.instantiate()
		k.position = kp
		add_child(k)
		k.collected.connect(_on_key_collected)

	player = PLAYER_SCENE.instantiate()
	player.position = PLAYER_START
	add_child(player)

	_spawn_monster(key_positions)

	audio = AudioManager.new()
	audio.name = "AudioManager"
	audio.player = player
	add_child(audio)

	hud = HUD_SCENE.instantiate()
	add_child(hud)
	hud.update_keys(0, TOTAL_KEYS)

	get_tree().create_timer(1.5).timeout.connect(func():
		if is_instance_valid(hud) and not ended:
			hud.show_message("Find the 3 keys. Unlock the cabin. Escape.", 5.0))
	get_tree().create_timer(8.5).timeout.connect(func():
		if is_instance_valid(hud) and not ended:
			hud.show_message("WASD move  -  SHIFT sprint  -  F flashlight  -  E interact", 5.0))


# ---------------------------------------------------------------- setup

func _setup_environment() -> void:
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.01, 0.015, 0.04)
	sky_mat.sky_horizon_color = Color(0.03, 0.045, 0.08)
	sky_mat.ground_horizon_color = Color(0.03, 0.045, 0.08)
	sky_mat.ground_bottom_color = Color(0.0, 0.0, 0.01)
	sky_mat.sun_angle_max = 6.0
	sky_mat.sun_curve = 0.05
	var sky := Sky.new()
	sky.sky_material = sky_mat

	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.09, 0.12, 0.2)
	env.ambient_light_energy = 1.1
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = Color(0.035, 0.05, 0.07)
	env.fog_density = 0.035
	env.fog_sky_affect = 0.7
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.02
	env.volumetric_fog_albedo = Color(0.55, 0.62, 0.75)
	env.volumetric_fog_length = 60.0
	env.glow_enabled = true
	env.glow_intensity = 0.5
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.1
	env.adjustment_saturation = 0.8
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var moon := DirectionalLight3D.new()
	moon.name = "Moonlight"
	moon.rotation_degrees = Vector3(-55, -30, 0)
	moon.light_color = Color(0.55, 0.65, 1.0)
	moon.light_energy = 0.8
	moon.shadow_enabled = true
	moon.directional_shadow_max_distance = 70.0
	add_child(moon)


func _pick_key_positions() -> Array[Vector3]:
	var result: Array[Vector3] = []
	for region in KEY_REGIONS:
		var c: Vector2 = region.pick_random()
		c += Vector2(rng.randf_range(-3.0, 3.0), rng.randf_range(-3.0, 3.0))
		result.append(Vector3(c.x, 0.0, c.y))
	return result


func _spawn_monster(key_positions: Array[Vector3]) -> void:
	monster = MONSTER_SCENE.instantiate()
	var start := Vector3(0, 0.1, -10)
	for i in 40:
		var p: Vector2 = forest.random_free_point(1.5, 8.0, false)
		if p.distance_to(Vector2(PLAYER_START.x, PLAYER_START.z)) > 45.0:
			start = Vector3(p.x, 0.1, p.y)
			break
	monster.position = start
	var wps: Array[Vector3] = []
	for i in 16:
		var p: Vector2 = forest.random_free_point(1.5, 8.0, false)
		wps.append(Vector3(p.x, 0.0, p.y))
	monster.waypoints = wps
	monster.hint_points = key_positions.duplicate()
	monster.player = player
	add_child(monster)
	monster.caught_player.connect(_on_player_caught)
	monster.started_chase.connect(func(): hud.flash_red(0.25, 0.5))


# ---------------------------------------------------------------- per-frame

func _process(_delta: float) -> void:
	if player == null or monster == null:
		return
	hud.set_stamina(player.stamina, player.exhausted)

	var d := monster.global_position.distance_to(player.global_position)
	var threat := clampf(1.0 - (d - 4.0) / 24.0, 0.0, 1.0)
	if monster.state == Monster.State.CHASE:
		threat = maxf(threat, 0.55)
	if ended:
		threat = 0.0 if not player.dead else 1.0
	audio.set_heartbeat(threat)
	hud.set_danger(threat)
	player.threat = threat

	if cabin.player_in_zone and not cabin.is_open and not ended:
		hud.set_prompt("[E]  Unlock the door" if keys_collected >= TOTAL_KEYS else "[E]  Try the door")
	else:
		hud.set_prompt("")


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact"):
		try_interact()


## Door interaction. Public so tests can call it.
func try_interact() -> void:
	if ended or not cabin.player_in_zone or cabin.is_open:
		return
	if keys_collected >= TOTAL_KEYS:
		cabin.open_door()
		audio.play_ui(AudioGen.get_sound("creak"), -2.0)
		hud.show_message("The door creaks open. Get inside!", 4.0)
	else:
		audio.play_ui(AudioGen.get_sound("locked"), -2.0)
		hud.show_message("Locked. You need all %d keys.  (%d / %d)" % [TOTAL_KEYS, keys_collected, TOTAL_KEYS], 3.0)


# ---------------------------------------------------------------- events

func _on_key_collected(_key: KeyPickup) -> void:
	keys_collected += 1
	audio.play_ui(AudioGen.get_sound("pickup"), 0.0)
	hud.update_keys(keys_collected, TOTAL_KEYS)
	monster.speed_bonus = keys_collected * 0.3
	monster.investigate(player.global_position)   # the noise draws it closer
	if keys_collected >= TOTAL_KEYS:
		hud.show_message("All keys found. Return to the cabin - follow the light.", 6.0)
		cabin.set_beacon(true)
	else:
		hud.show_message("Key %d of %d found" % [keys_collected, TOTAL_KEYS], 3.0)


func _on_player_caught() -> void:
	if ended:
		return
	ended = true
	player.die(monster)
	monster.frozen = true
	hud.can_pause = false
	hud.set_prompt("")
	audio.play_ui(AudioGen.get_sound("screech"), 2.0)
	hud.flash_red(0.9, 1.2)
	get_tree().create_timer(1.4).timeout.connect(_show_game_over)


func _show_game_over() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	hud.show_game_over()
	get_tree().paused = true


func _on_escaped() -> void:
	if ended:
		return
	ended = true
	player.locked = true
	monster.frozen = true
	hud.can_pause = false
	hud.set_prompt("")
	audio.play_ui(AudioGen.get_sound("victory"), 0.0)
	hud.fade_to_black(1.5)
	get_tree().create_timer(2.0).timeout.connect(_show_victory)


func _show_victory() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	hud.show_victory()
	get_tree().paused = true
