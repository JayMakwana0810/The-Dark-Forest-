extends Control
## Main menu: title, Play and Quit. Background is drawn in code (moon + pine silhouettes).

var _title: Label
var _t := 0.0
var _flicker := 0.0


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = false
	resized.connect(queue_redraw)

	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	center.add_child(vb)

	_title = UIStyle.make_label("THE DARK FOREST", 96, UIStyle.COL_RED)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_title)
	var sub := UIStyle.make_label("Find the three keys. Unlock the cabin. Do not be found.", 22, UIStyle.COL_DIM)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(sub)
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 36)
	vb.add_child(spacer)

	var play := UIStyle.make_button("PLAY")
	play.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	play.pressed.connect(_on_play)
	vb.add_child(play)
	var quit := UIStyle.make_button("QUIT")
	quit.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	quit.pressed.connect(func(): get_tree().quit())
	vb.add_child(quit)
	play.grab_focus()

	var hint := UIStyle.make_label("WASD  move     SHIFT  sprint     F  flashlight     E  interact     ESC  pause", 16, UIStyle.COL_DIM)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	add_child(hint)
	hint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hint.offset_bottom = -24

	var amb := AudioStreamPlayer.new()
	amb.stream = AudioGen.get_sound("ambience")
	amb.volume_db = -8.0
	add_child(amb)
	amb.play()


func _on_play() -> void:
	get_tree().change_scene_to_file("res://scenes/game.tscn")


func _process(delta: float) -> void:
	_t += delta
	_flicker = maxf(0.0, _flicker - delta)
	if randf() < 0.008:
		_flicker = 0.12
	var a := 0.92 + 0.08 * sin(_t * 3.0)
	if _flicker > 0.0:
		a = 0.15
	_title.modulate.a = a


func _draw() -> void:
	var sz := size
	draw_rect(Rect2(Vector2.ZERO, sz), Color(0.015, 0.02, 0.03))
	var bands := 24
	for i in bands:
		var f := float(i) / bands
		draw_rect(Rect2(0, sz.y * 0.75 * f, sz.x, sz.y * 0.75 / bands + 1.0),
			Color(0.02 + 0.03 * f, 0.03 + 0.045 * f, 0.05 + 0.08 * f))
	var moon := Vector2(sz.x * 0.8, sz.y * 0.2)
	for r in range(7, 0, -1):
		draw_circle(moon, 56.0 + r * 26.0, Color(0.5, 0.6, 0.85, 0.03))
	draw_circle(moon, 56.0, Color(0.82, 0.85, 0.93))
	draw_circle(moon + Vector2(-14, -8), 10.0, Color(0.72, 0.75, 0.84))
	draw_circle(moon + Vector2(16, 14), 7.0, Color(0.74, 0.77, 0.86))

	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	var cols: Array = [Color(0.03, 0.045, 0.06), Color(0.015, 0.022, 0.03), Color(0.0, 0.004, 0.008)]
	for layer in 3:
		var base_y := sz.y * (0.82 + 0.06 * layer)
		var x := -30.0
		while x < sz.x + 60.0:
			var h := rng.randf_range(sz.y * 0.16, sz.y * 0.4) * (1.0 - 0.12 * layer)
			var w := h * 0.36
			_pine(Vector2(x, base_y), w, h, cols[layer])
			x += rng.randf_range(w * 0.5, w * 1.1)
		draw_rect(Rect2(0, base_y, sz.x, sz.y - base_y + 2.0), cols[layer])


func _pine(base: Vector2, w: float, h: float, col: Color) -> void:
	for i in 3:
		var bottom_y := base.y - h * 0.12 - i * h * 0.24
		var apex_y := bottom_y - h * 0.42
		var hw := w * (1.0 - i * 0.28)
		draw_colored_polygon(PackedVector2Array([
			Vector2(base.x, apex_y), Vector2(base.x + hw, bottom_y), Vector2(base.x - hw, bottom_y)]), col)
	draw_rect(Rect2(base.x - 3.0, base.y - h * 0.15, 6.0, h * 0.15 + 4.0), col)
