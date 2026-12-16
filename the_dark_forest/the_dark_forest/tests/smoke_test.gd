extends SceneTree
## Headless gameplay test. Run with:
##   godot --headless --fixed-fps 60 --path . -s res://tests/smoke_test.gd

var failures := 0


func check(cond: bool, msg: String) -> void:
	if cond:
		print("  PASS  ", msg)
	else:
		failures += 1
		print("  FAIL  ", msg)


func frames(n: int) -> void:
	for i in n:
		await physics_frame


func new_game() -> Node:
	paused = false
	var g: Node = load("res://scenes/game.tscn").instantiate()
	root.add_child(g)
	await frames(5)
	return g


func free_game(g: Node) -> void:
	paused = false
	g.queue_free()
	await frames(2)


func _init() -> void:
	run.call_deferred()


func run() -> void:
	print("== Input actions")
	for a in ["move_forward", "move_back", "move_left", "move_right", "sprint", "toggle_flashlight", "interact", "pause"]:
		check(InputMap.has_action(a), "action exists: " + a)

	print("== Main menu")
	var menu: Node = load("res://scenes/main_menu.tscn").instantiate()
	root.add_child(menu)
	await frames(3)
	check(menu.get_child_count() > 0, "menu builds UI")
	menu.queue_free()
	await frames(2)

	print("== World setup")
	var g: Node = await new_game()
	var player: Player = g.player
	var monster: Monster = g.monster
	check(player != null and player.is_in_group("player"), "player spawned")
	check(monster != null, "monster spawned")
	check(get_nodes_in_group("keys").size() == 3, "3 keys spawned")
	await frames(15)
	check(player.is_on_floor(), "player stands on ground")
	check(g.forest.get_node("TreeColliders").get_child_count() > 200, "dense forest (%d trees)" % g.forest.get_node("TreeColliders").get_child_count())
	check(g.cabin != null, "cabin built")

	print("== Movement")
	var start_z: float = player.global_position.z
	Input.action_press("move_forward")
	await frames(60)
	Input.action_release("move_forward")
	check(player.global_position.z < start_z - 2.0, "W moves forward (%.1f m)" % (start_z - player.global_position.z))
	var s0: float = player.stamina
	Input.action_press("move_forward")
	Input.action_press("sprint")
	await frames(60)
	check(player.is_sprinting and player.stamina < s0, "Shift sprints & drains stamina (%.0f)" % player.stamina)
	Input.action_release("move_forward")
	Input.action_release("sprint")
	var fl: bool = player.flashlight_on
	player.toggle_flashlight()
	check(player.flashlight_on != fl and player.flashlight.visible == player.flashlight_on, "F toggles flashlight")
	player.toggle_flashlight()

	print("== Keys, door, victory")
	player.global_position = Vector3(0, 0.2, -46 + 4.8)
	await frames(5)
	check(g.cabin.player_in_zone, "door zone detected")
	g.try_interact()
	check(not g.cabin.is_open, "door stays locked without keys")
	var key_positions: Array = []
	for k in get_nodes_in_group("keys"):
		key_positions.append(k.global_position)
	for kp in key_positions:
		player.global_position = kp + Vector3(0, 0.2, 0)
		await frames(4)
	check(g.keys_collected == 3, "collected 3 keys (%d)" % g.keys_collected)
	check(get_nodes_in_group("keys").size() == 0, "key nodes removed")
	player.global_position = Vector3(0, 0.2, -46 + 4.8)
	monster.global_position = Vector3(55, 0.1, 55)
	await frames(5)
	g.try_interact()
	check(g.cabin.is_open, "door opens with 3 keys")
	await frames(120)
	player.global_position = Vector3(0, 0.2, -46 + 2.0)
	Input.action_press("move_forward")
	await frames(120)
	Input.action_release("move_forward")
	check(g.ended and not player.dead, "walking inside cabin triggers victory")
	await frames(150)
	check(paused, "victory screen shown (tree paused)")
	await free_game(g)

	print("== Monster catches player")
	g = await new_game()
	g.monster.global_position = g.player.global_position + Vector3(1.0, 0, 0)
	await frames(10)
	check(g.ended and g.player.dead, "caught -> game over triggered")
	await frames(120)
	check(paused, "game over screen shown (tree paused)")
	await free_game(g)

	print("== Monster sees player (flashlight on, line of sight)")
	g = await new_game()
	g.monster.global_position = g.player.global_position + Vector3(0, 0, -9)
	g.monster.rotation.y = PI
	await frames(10)
	check(g.monster.state == Monster.State.CHASE, "monster starts chase on sight")
	await free_game(g)

	print("== Monster ignores player when far & unaware")
	g = await new_game()
	g.monster.global_position = Vector3(0, 0.1, -10)
	await frames(30)
	check(g.monster.state == Monster.State.PATROL, "monster patrols when player is far")
	await free_game(g)

	print("== Monster patrol makes progress through forest")
	g = await new_game()
	var m: Monster = g.monster
	var travelled := 0.0
	var last: Vector3 = m.global_position
	for i in 1800:
		await physics_frame
		travelled += Vector2(m.global_position.x - last.x, m.global_position.z - last.z).length()
		last = m.global_position
	check(travelled > 40.0, "patrolled %.0f m in 30 s (not stuck)" % travelled)
	await free_game(g)

	print("== Monster chases through trees")
	for attempt in 3:
		g = await new_game()
		m = g.monster
		m.always_aware = true
		var p: Vector3 = g.player.global_position
		m.global_position = Vector3(-35 + attempt * 30, 0.1, -5)
		var d0: float = m.global_position.distance_to(p)
		var frames_taken := 0
		while not g.ended and frames_taken < 3600:
			await physics_frame
			frames_taken += 1
		check(g.ended, "attempt %d: monster reached player from %.0f m in %.1f s" % [attempt, d0, frames_taken / 60.0])
		await free_game(g)

	print("\n", "ALL TESTS PASSED" if failures == 0 else "FAILURES: %d" % failures)
	quit(failures)
