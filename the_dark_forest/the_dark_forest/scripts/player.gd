class_name Player
extends CharacterBody3D
## First-person controller: WASD, mouse look, sprint with stamina, toggleable flashlight.

const WALK_SPEED := 3.8
const SPRINT_SPEED := 6.4
const ACCEL := 18.0
const GRAVITY := 20.0
const MOUSE_SENS := 0.0022
const STAMINA_MAX := 100.0
const STAMINA_DRAIN := 17.0
const STAMINA_REGEN := 12.0
const STAMINA_MIN_TO_SPRINT := 20.0
const FOV_WALK := 75.0
const FOV_SPRINT := 84.0

var stamina: float = STAMINA_MAX
var exhausted := false
var is_sprinting := false
var is_moving := false
var flashlight_on := true
var dead := false
var locked := false      ## true during end screens: no input
var threat := 0.0        ## 0..1, set by the game; makes the flashlight flicker

var _pitch := 0.0
var _bob_t := 0.0
var _step_timer := 0.0
var _look_target: Node3D = null
var _flash_energy := 6.0

@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera3D
@onready var flashlight: SpotLight3D = $Head/Camera3D/Flashlight
@onready var step_audio: AudioStreamPlayer = $StepAudio
@onready var click_audio: AudioStreamPlayer = $ClickAudio


func _ready() -> void:
	add_to_group("player")
	step_audio.stream = AudioGen.get_sound("footstep")
	click_audio.stream = AudioGen.get_sound("click")
	_flash_energy = flashlight.light_energy


func _unhandled_input(event: InputEvent) -> void:
	if dead or locked:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var motion := event as InputEventMouseMotion
		rotate_y(-motion.relative.x * MOUSE_SENS)
		_pitch = clampf(_pitch - motion.relative.y * MOUSE_SENS, -1.45, 1.45)
		head.rotation.x = _pitch
	elif event.is_action_pressed("toggle_flashlight"):
		toggle_flashlight()


func toggle_flashlight() -> void:
	flashlight_on = not flashlight_on
	flashlight.visible = flashlight_on
	click_audio.play()


func die(killer: Node3D) -> void:
	dead = true
	_look_target = killer


func _process(_delta: float) -> void:
	if flashlight_on:
		var e := _flash_energy
		if threat > 0.35 and randf() < threat * 0.12:
			e *= randf_range(0.0, 0.5)
		flashlight.light_energy = e


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	else:
		velocity.y = 0.0

	if dead or locked:
		velocity.x = move_toward(velocity.x, 0.0, ACCEL * delta)
		velocity.z = move_toward(velocity.z, 0.0, ACCEL * delta)
		is_moving = false
		is_sprinting = false
		_update_look_target(delta)
		move_and_slide()
		return

	var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var dir := (global_transform.basis * Vector3(input_dir.x, 0.0, input_dir.y)).normalized()
	is_moving = input_dir.length() > 0.1

	if exhausted and stamina >= STAMINA_MIN_TO_SPRINT:
		exhausted = false
	is_sprinting = Input.is_action_pressed("sprint") and is_moving and not exhausted and stamina > 0.0
	if is_sprinting:
		stamina = maxf(0.0, stamina - STAMINA_DRAIN * delta)
		if stamina <= 0.0:
			exhausted = true
			is_sprinting = false
	else:
		var regen := STAMINA_REGEN * (1.0 if is_moving else 1.6)
		stamina = minf(STAMINA_MAX, stamina + regen * delta)

	var speed := SPRINT_SPEED if is_sprinting else WALK_SPEED
	velocity.x = move_toward(velocity.x, dir.x * speed, ACCEL * delta)
	velocity.z = move_toward(velocity.z, dir.z * speed, ACCEL * delta)
	move_and_slide()

	_update_bob_and_steps(delta)


func _update_bob_and_steps(delta: float) -> void:
	var hspeed := Vector2(velocity.x, velocity.z).length()
	if is_on_floor() and hspeed > 0.5:
		_bob_t += delta * hspeed * 2.4
		var amp := 1.4 if is_sprinting else 1.0
		camera.position.y = sin(_bob_t) * 0.035 * amp
		camera.position.x = cos(_bob_t * 0.5) * 0.02 * amp
		_step_timer -= delta
		if _step_timer <= 0.0:
			step_audio.pitch_scale = randf_range(0.85, 1.1)
			step_audio.volume_db = -5.0 if is_sprinting else -12.0
			step_audio.play()
			_step_timer = 0.34 if is_sprinting else 0.55
	else:
		camera.position = camera.position.lerp(Vector3.ZERO, minf(1.0, 8.0 * delta))
		_step_timer = 0.0
	camera.fov = lerpf(camera.fov, FOV_SPRINT if is_sprinting else FOV_WALK, minf(1.0, 6.0 * delta))


func _update_look_target(delta: float) -> void:
	if _look_target == null or not is_instance_valid(_look_target):
		return
	var to := _look_target.global_position + Vector3(0, 1.9, 0) - head.global_position
	rotation.y = lerp_angle(rotation.y, atan2(-to.x, -to.z), minf(1.0, 8.0 * delta))
	var pitch := atan2(to.y, Vector2(to.x, to.z).length())
	_pitch = lerpf(_pitch, pitch, minf(1.0, 8.0 * delta))
	head.rotation.x = _pitch
