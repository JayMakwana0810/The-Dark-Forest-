class_name GameHUD
extends CanvasLayer
## Minimal horror UI: key counter, stamina bar, prompts, messages, vignette,
## and the pause / game-over / victory panels. Built in code.

var can_pause := true

var _root: Control
var _vignette_mat: ShaderMaterial
var _key_label: Label
var _objective: Label
var _stamina: ProgressBar
var _stamina_target_alpha := 0.0
var _prompt: Label
var _message: Label
var _flash: ColorRect
var _fade: ColorRect
var _pause_panel: Control
var _over_panel: Control
var _win_panel: Control
var _msg_tween: Tween


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()


func _build() -> void:
	_root = Control.new()
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# Vignette
	var vig := ColorRect.new()
	vig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vignette_mat = ShaderMaterial.new()
	_vignette_mat.shader = load("res://shaders/vignette.gdshader")
	vig.material = _vignette_mat
	_root.add_child(vig)
	vig.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# Crosshair dot
	var dot := ColorRect.new()
	dot.color = Color(1, 1, 1, 0.35)
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(dot)
	dot.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	dot.offset_left = -2
	dot.offset_right = 2
	dot.offset_top = -2
	dot.offset_bottom = 2

	# Keys + objective (top-left)
	_key_label = UIStyle.make_label("KEYS  0 / 3", 24)
	_key_label.position = Vector2(28, 22)
	_root.add_child(_key_label)
	_objective = UIStyle.make_label("Find the keys. Unlock the cabin.", 16, UIStyle.COL_DIM)
	_objective.position = Vector2(28, 54)
	_root.add_child(_objective)

	# Stamina (bottom-left)
	_stamina = ProgressBar.new()
	_stamina.show_percentage = false
	_stamina.max_value = 100.0
	_stamina.value = 100.0
	_stamina.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0, 0, 0, 0.5)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.8, 0.8, 0.75, 0.8)
	_stamina.add_theme_stylebox_override("background", bg)
	_stamina.add_theme_stylebox_override("fill", fill)
	_root.add_child(_stamina)
	_stamina.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_stamina.offset_left = 28
	_stamina.offset_right = 248
	_stamina.offset_top = -38
	_stamina.offset_bottom = -30
	_stamina.modulate.a = 0.0

	# Interaction prompt (bottom-centre) and message (top-centre)
	_prompt = UIStyle.make_label("", 24)
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_root.add_child(_prompt)
	_prompt.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_prompt.offset_bottom = -150

	_message = UIStyle.make_label("", 26)
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_message.modulate.a = 0.0
	_root.add_child(_message)
	_message.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_message.offset_top = 80

	# Flash + fade overlays
	_flash = ColorRect.new()
	_flash.color = Color(0.7, 0, 0, 0)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_flash)
	_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 0)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_fade)
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# Panels
	_pause_panel = _make_panel("PAUSED", "", UIStyle.COL_TEXT, [
		["RESUME", _resume], ["MAIN MENU", _to_menu], ["QUIT", _quit]])
	_over_panel = _make_panel("YOU WERE CAUGHT", "The forest claims another soul.", UIStyle.COL_RED, [
		["TRY AGAIN", _retry], ["MAIN MENU", _to_menu]])
	_win_panel = _make_panel("YOU ESCAPED", "The door slams shut behind you. The forest falls silent.", Color(0.8, 0.86, 0.95), [
		["PLAY AGAIN", _retry], ["MAIN MENU", _to_menu]])


func _make_panel(title: String, subtitle: String, color: Color, buttons: Array) -> Control:
	var p := ColorRect.new()
	p.color = Color(0, 0, 0, 0.8)
	p.visible = false
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(p)
	p.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var c := CenterContainer.new()
	p.add_child(c)
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 16)
	c.add_child(v)
	var t := UIStyle.make_label(title, 64, color)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	if subtitle != "":
		var s := UIStyle.make_label(subtitle, 20, UIStyle.COL_DIM)
		s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(s)
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 24)
	v.add_child(spacer)
	var first: Button = null
	for b in buttons:
		var btn := UIStyle.make_button(String(b[0]))
		btn.pressed.connect(b[1])
		btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(btn)
		if first == null:
			first = btn
	p.set_meta("first_button", first)
	return p


func _show_panel(p: Control) -> void:
	p.visible = true
	var b: Button = p.get_meta("first_button")
	if b:
		b.grab_focus()


# ---------------------------------------------------------------- public API

func update_keys(count: int, total: int) -> void:
	_key_label.text = "KEYS  %d / %d" % [count, total]
	if count >= total:
		_objective.text = "Return to the cabin. Follow the light."


func set_stamina(value: float, exhausted: bool) -> void:
	_stamina.value = value
	_stamina_target_alpha = 0.0 if value >= 99.5 else 0.85
	var fill: StyleBoxFlat = _stamina.get_theme_stylebox("fill")
	fill.bg_color = Color(0.75, 0.1, 0.1, 0.9) if exhausted else Color(0.8, 0.8, 0.75, 0.8)


func set_prompt(text: String) -> void:
	_prompt.text = text


func set_danger(v: float) -> void:
	_vignette_mat.set_shader_parameter("danger", clampf(v, 0.0, 1.0))


func show_message(text: String, duration: float = 4.0) -> void:
	if _msg_tween:
		_msg_tween.kill()
	_message.text = text
	_message.modulate.a = 0.0
	_msg_tween = create_tween()
	_msg_tween.tween_property(_message, "modulate:a", 1.0, 0.4)
	_msg_tween.tween_interval(duration)
	_msg_tween.tween_property(_message, "modulate:a", 0.0, 1.0)


func flash_red(strength: float = 0.8, duration: float = 0.6) -> void:
	_flash.color.a = strength
	var tw := create_tween()
	tw.tween_property(_flash, "color:a", 0.0, duration)


func fade_to_black(duration: float) -> void:
	var tw := create_tween()
	tw.tween_property(_fade, "color:a", 1.0, duration)


func show_game_over() -> void:
	can_pause = false
	_show_panel(_over_panel)


func show_victory() -> void:
	can_pause = false
	_fade.color.a = 0.0
	_show_panel(_win_panel)


# ---------------------------------------------------------------- internals

func _process(delta: float) -> void:
	_stamina.modulate.a = move_toward(_stamina.modulate.a, _stamina_target_alpha, delta * 3.0)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and can_pause:
		if get_tree().paused:
			_resume()
		else:
			get_tree().paused = true
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			_show_panel(_pause_panel)
		get_viewport().set_input_as_handled()


func _resume() -> void:
	get_tree().paused = false
	_pause_panel.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _retry() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()


func _to_menu() -> void:
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")


func _quit() -> void:
	get_tree().quit()
