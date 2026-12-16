extends SceneTree
## Renders a few frames to PNG (needs a real renderer, e.g. xvfb + lavapipe).

const OUT := "/home/claude/shots/"


func shot(name: String) -> void:
	await process_frame
	await process_frame
	var img := root.get_viewport().get_texture().get_image()
	img.save_png(OUT + name + ".png")
	print("saved ", name, " ", img.get_size())


func wait(n: int) -> void:
	for i in n:
		await process_frame


func _init() -> void:
	run.call_deferred()


func run() -> void:
	var menu: Node = load("res://scenes/main_menu.tscn").instantiate()
	root.add_child(menu)
	await wait(10)
	await shot("1_menu")
	menu.queue_free()
	await wait(2)

	var g: Node = load("res://scenes/game.tscn").instantiate()
	root.add_child(g)
	await wait(30)
	g.monster.global_position = Vector3(200, 0, 200)   # keep it out of the way
	g.monster.frozen = true
	await shot("2_start")

	g.player.global_position = Vector3(0, 0.05, -46 + 12)
	g.player.rotation.y = 0.0
	await wait(20)
	g.cabin.set_beacon(true)
	await shot("3_cabin")

	var k: Node3D = get_nodes_in_group("keys")[0]
	g.player.global_position = k.global_position + Vector3(0, 0.05, 6)
	g.player.look_at(Vector3(k.global_position.x, g.player.global_position.y, k.global_position.z))
	g.player.global_position = k.global_position + Vector3(0, 0.05, 6) + (g.player.global_transform.basis.z * 0.0)
	await wait(20)
	await shot("4_key")

	var p: Vector3 = g.player.global_position
	g.monster.global_position = p + Vector3(-1, 0, -9)
	g.player.look_at(g.monster.global_position + Vector3(0, 1.6, 0))
	await wait(20)
	await shot("5_monster")
	quit()
