class_name Monster
extends CharacterBody3D
## The creature. Patrols between waypoints (and around the keys), notices the player by
## sight (flashlight makes you easier to spot) or by sound (sprinting is loud), chases,
## then searches the last known position before returning to patrol.

signal caught_player
signal started_chase

enum State { PATROL, CHASE, SEARCH }

const GRAVITY := 20.0
const SIGHT_RANGE_DARK := 13.0
const SIGHT_RANGE_LIGHT := 26.0
const SIGHT_HALF_ANGLE := 65.0
const LOOKAHEAD := 2.2
const FORGET_TIME := 5.0

@export var patrol_speed := 2.3
@export var search_speed := 3.2
@export var chase_speed := 4.6
@export var catch_distance := 1.7
@export var always_aware := false   ## debug/testing

var state: State = State.PATROL
var player: Player
var waypoints: Array[Vector3] = []
var hint_points: Array[Vector3] = []   ## places worth guarding (the keys)
var speed_bonus := 0.0
var frozen := false

var _target := Vector3.ZERO
var _has_target := false
var _last_known := Vector3.ZERO
var _time_since_seen := 0.0
var _wait_timer := 0.0
var _patrol_timer := 0.0
var _search_timer := 0.0
var _growl_timer := 6.0
var _step_timer := 0.0
var _scream_cooldown := 0.0
var _stuck_timer := 0.0
var _last_check_pos := Vector3.ZERO
var _wants_move := false
var _unstick_timer := 0.0
var _unstick_dir := Vector3.ZERO
var _prefer_side := 1.0
var _caught := false
var _anim_t := 0.0
var _probe := SphereShape3D.new()

var _model: Node3D
var _head: Node3D
var _arm_l: Node3D
var _arm_r: Node3D
var _leg_l: Node3D
var _leg_r: Node3D

@onready var growl_audio: AudioStreamPlayer3D = $GrowlAudio
@onready var step_audio: AudioStreamPlayer3D = $StepAudio
@onready var scream_audio: AudioStreamPlayer3D = $ScreamAudio


func _ready() -> void:
	add_to_group("monster")
	_probe.radius = 0.4
	growl_audio.stream = AudioGen.get_sound("growl")
	step_audio.stream = AudioGen.get_sound("monster_step")
	scream_audio.stream = AudioGen.get_sound("screech")
	_build_model()
	_last_check_pos = global_position


# ---------------------------------------------------------------- model

func _mesh(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi


func _cyl(top: float, bottom: float, h: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bottom
	c.height = h
	c.radial_segments = 8
	c.rings = 1
	return c


func _build_model() -> void:
	_model = Node3D.new()
	_model.name = "Model"
	_model.scale = Vector3.ONE * 1.25
	add_child(_model)
	var skin := StandardMaterial3D.new()
	skin.albedo_color = Color(0.07, 0.06, 0.06)
	skin.roughness = 0.95
	var bone := StandardMaterial3D.new()
	bone.albedo_color = Color(0.6, 0.56, 0.48)
	bone.roughness = 0.8
	var eye := StandardMaterial3D.new()
	eye.albedo_color = Color(1, 0.1, 0.05)
	eye.emission_enabled = true
	eye.emission = Color(1, 0.05, 0.02)
	eye.emission_energy_multiplier = 5.0

	var torso := CapsuleMesh.new()
	torso.radius = 0.32
	torso.height = 1.5
	_mesh(_model, torso, skin, Vector3(0, 1.5, 0))

	# Legs (pivot at hip so they can swing)
	_leg_l = Node3D.new()
	_leg_l.position = Vector3(-0.17, 1.0, 0)
	_model.add_child(_leg_l)
	_mesh(_leg_l, _cyl(0.1, 0.07, 1.0), skin, Vector3(0, -0.5, 0))
	_leg_r = Node3D.new()
	_leg_r.position = Vector3(0.17, 1.0, 0)
	_model.add_child(_leg_r)
	_mesh(_leg_r, _cyl(0.1, 0.07, 1.0), skin, Vector3(0, -0.5, 0))

	# Long arms with claws (pivot at shoulder)
	for side in [-1, 1]:
		var arm := Node3D.new()
		arm.position = Vector3(0.42 * side, 2.05, 0)
		arm.rotation.z = 0.12 * side
		_model.add_child(arm)
		_mesh(arm, _cyl(0.06, 0.04, 1.7), skin, Vector3(0, -0.85, 0))
		for cx in [-0.04, 0.0, 0.04]:
			_mesh(arm, _cyl(0.035, 0.0, 0.32), bone, Vector3(cx, -1.82, 0))
		if side < 0:
			_arm_l = arm
		else:
			_arm_r = arm

	# Head, eyes, antlers
	_head = Node3D.new()
	_head.position = Vector3(0, 2.5, -0.05)
	_model.add_child(_head)
	var hs := SphereMesh.new()
	hs.radius = 0.26
	hs.height = 0.52
	var skull := _mesh(_head, hs, bone, Vector3.ZERO)
	skull.scale = Vector3(0.85, 1.3, 0.9)
	for ex in [-0.09, 0.09]:
		var es := SphereMesh.new()
		es.radius = 0.045
		es.height = 0.09
		_mesh(_head, es, eye, Vector3(ex, 0.08, -0.2))
	for side in [-1, 1]:
		_mesh(_head, _cyl(0.015, 0.035, 0.7), bone, Vector3(0.14 * side, 0.55, 0), Vector3(0, 0, -25 * side))
		_mesh(_head, _cyl(0.01, 0.025, 0.4), bone, Vector3(0.3 * side, 0.7, 0), Vector3(0, 0, 25 * side))
	var glow := OmniLight3D.new()
	glow.light_color = Color(1.0, 0.1, 0.05)
	glow.light_energy = 1.2
	glow.omni_range = 5.0
	glow.position = Vector3(0, 0.1, -0.3)
	_head.add_child(glow)


# ---------------------------------------------------------------- main loop

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	else:
		velocity.y = 0.0
	if frozen or player == null:
		velocity.x = 0.0
		velocity.z = 0.0
		move_and_slide()
		return

	_wants_move = false
	_scream_cooldown = maxf(0.0, _scream_cooldown - delta)
	_update_senses(delta)
	match state:
		State.PATROL: _patrol(delta)
		State.CHASE: _chase(delta)
		State.SEARCH: _search(delta)
	move_and_slide()
	_update_stuck(delta)
	_animate(delta)
	_update_sounds(delta)

	if not _caught and not player.dead and _flat_dist(player.global_position) < catch_distance:
		_caught = true
		caught_player.emit()


func _flat_dist(p: Vector3) -> float:
	return Vector2(p.x - global_position.x, p.z - global_position.z).length()


# ---------------------------------------------------------------- senses

func _update_senses(delta: float) -> void:
	var dist := _flat_dist(player.global_position)
	var detected := always_aware and not player.dead
	if not detected:
		detected = _can_hear(dist) or _can_see(dist)
	if not detected and state == State.CHASE and dist < 9.0:
		detected = true   # can smell you at close range
	if detected:
		_last_known = player.global_position
		_time_since_seen = 0.0
		if state != State.CHASE:
			_start_chase()
	else:
		_time_since_seen += delta


func _can_hear(dist: float) -> bool:
	if player.dead:
		return false
	if player.is_sprinting and dist < 20.0:
		return true
	if player.is_moving and dist < 7.0:
		return true
	return dist < 3.5


func _can_see(dist: float) -> bool:
	var rng := SIGHT_RANGE_LIGHT if player.flashlight_on else SIGHT_RANGE_DARK
	if state == State.CHASE:
		rng *= 1.4
	if dist > rng:
		return false
	if state != State.CHASE:
		var fwd := -global_transform.basis.z
		fwd.y = 0.0
		var to := player.global_position - global_position
		to.y = 0.0
		if fwd.normalized().dot(to.normalized()) < cos(deg_to_rad(SIGHT_HALF_ANGLE)):
			return false
	var q := PhysicsRayQueryParameters3D.create(
		global_position + Vector3(0, 2.0, 0), player.global_position + Vector3(0, 1.4, 0), 1, [get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _start_chase() -> void:
	state = State.CHASE
	started_chase.emit()
	if _scream_cooldown <= 0.0:
		scream_audio.play()
		_scream_cooldown = 6.0


## Called by the game (e.g. when a key is picked up): go and check the area.
func investigate(pos: Vector3) -> void:
	if state == State.CHASE:
		return
	_last_known = pos
	state = State.SEARCH
	_search_timer = 12.0


# ---------------------------------------------------------------- behaviours

func _patrol(delta: float) -> void:
	if _wait_timer > 0.0:
		_wait_timer -= delta
		_brake(delta)
		return
	if not _has_target:
		_pick_waypoint()
	_patrol_timer += delta
	if _flat_dist(_target) < 2.5 or _patrol_timer > 25.0:
		_wait_timer = randf_range(1.0, 3.5)
		_pick_waypoint()
		return
	_move_toward(_target, patrol_speed + speed_bonus * 0.3, delta)


func _chase(delta: float) -> void:
	if _time_since_seen > FORGET_TIME:
		state = State.SEARCH
		_search_timer = 9.0
		return
	var tgt := player.global_position if _time_since_seen < 0.5 else _last_known
	_move_toward(tgt, chase_speed + speed_bonus, delta)


func _search(delta: float) -> void:
	_search_timer -= delta
	if _flat_dist(_last_known) < 2.0:
		_brake(delta)
		rotation.y += delta * 1.6   # look around
	else:
		_move_toward(_last_known, search_speed + speed_bonus * 0.5, delta)
	if _search_timer <= 0.0:
		state = State.PATROL
		_pick_waypoint()


func _pick_waypoint() -> void:
	_patrol_timer = 0.0
	_has_target = true
	for i in 8:
		var cand: Vector3
		if not hint_points.is_empty() and randf() < 0.35:
			var h: Vector3 = hint_points.pick_random()
			cand = h + Vector3(randf_range(-6, 6), 0, randf_range(-6, 6))
		elif not waypoints.is_empty():
			cand = waypoints.pick_random()
		else:
			cand = global_position + Vector3(randf_range(-20, 20), 0, randf_range(-20, 20))
		_target = cand
		if _flat_dist(cand) > 10.0:
			return


# ---------------------------------------------------------------- movement

func _brake(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 20.0 * delta)
	velocity.z = move_toward(velocity.z, 0.0, 20.0 * delta)


func _move_toward(target: Vector3, speed: float, delta: float) -> void:
	var to := target - global_position
	to.y = 0.0
	if to.length() < 0.2:
		_brake(delta)
		return
	_wants_move = true
	var dir := to.normalized()
	if _unstick_timer > 0.0:
		_unstick_timer -= delta
		dir = _unstick_dir
	else:
		dir = _avoid(dir)
	velocity.x = move_toward(velocity.x, dir.x * speed, 25.0 * delta)
	velocity.z = move_toward(velocity.z, dir.z * speed, 25.0 * delta)
	rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), minf(1.0, 8.0 * delta))


## Whisker-style steering: sweep a sphere ahead; if blocked, try progressively wider angles.
func _avoid(dir: Vector3) -> Vector3:
	if not _blocked(dir):
		return dir
	for step in [0.45, 0.9, 1.4, 1.9, 2.5]:
		var a := dir.rotated(Vector3.UP, step * _prefer_side)
		if not _blocked(a):
			return a
		var b := dir.rotated(Vector3.UP, -step * _prefer_side)
		if not _blocked(b):
			_prefer_side = -_prefer_side
			return b
	return dir.rotated(Vector3.UP, PI * 0.5 * _prefer_side)


func _blocked(dir: Vector3) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = _probe
	q.transform = Transform3D(Basis.IDENTITY, global_position + Vector3(0, 1.0, 0))
	q.motion = dir * LOOKAHEAD
	q.collision_mask = 1
	q.exclude = [get_rid()]
	var res := get_world_3d().direct_space_state.cast_motion(q)
	return res.size() >= 2 and res[0] < 1.0


func _update_stuck(delta: float) -> void:
	_stuck_timer += delta
	if _stuck_timer < 0.8:
		return
	_stuck_timer = 0.0
	var moved := global_position - _last_check_pos
	moved.y = 0.0
	_last_check_pos = global_position
	if _wants_move and moved.length() < 0.35 and _unstick_timer <= 0.0:
		_unstick_dir = Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)
		_unstick_timer = 0.8
		if state == State.PATROL:
			_pick_waypoint()


# ---------------------------------------------------------------- feedback

func _animate(delta: float) -> void:
	var hspeed := Vector2(velocity.x, velocity.z).length()
	_anim_t += delta * hspeed * 1.8
	var amount := clampf(hspeed / 2.0, 0.0, 1.0)
	var swing := sin(_anim_t)
	_leg_l.rotation.x = swing * 0.6 * amount
	_leg_r.rotation.x = -swing * 0.6 * amount
	_arm_l.rotation.x = -swing * 0.45 * amount
	_arm_r.rotation.x = swing * 0.45 * amount
	var lean := -0.22 if state == State.CHASE else -0.06
	_model.rotation.x = lerpf(_model.rotation.x, lean, minf(1.0, 4.0 * delta))
	var t := Time.get_ticks_msec() / 1000.0
	_head.rotation.z = sin(t * 0.8) * 0.1
	if state == State.CHASE:
		_head.rotation.z += sin(t * 25.0) * 0.04   # twitch


func _update_sounds(delta: float) -> void:
	var hspeed := Vector2(velocity.x, velocity.z).length()
	_step_timer -= delta
	if hspeed > 0.6 and _step_timer <= 0.0:
		step_audio.pitch_scale = randf_range(0.85, 1.1)
		step_audio.play()
		_step_timer = clampf(2.2 / hspeed, 0.3, 1.0)
	_growl_timer -= delta
	if _growl_timer <= 0.0:
		growl_audio.pitch_scale = randf_range(0.85, 1.15)
		growl_audio.play()
		_growl_timer = randf_range(3.0, 5.0) if state == State.CHASE else randf_range(8.0, 15.0)
