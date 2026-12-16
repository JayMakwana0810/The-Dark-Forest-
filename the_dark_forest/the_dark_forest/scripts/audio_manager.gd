class_name AudioManager
extends Node
## Ambient bed, heartbeat, random scary one-shots, and helpers for UI / 3D one-shots.

var player: Node3D

var _heart: AudioStreamPlayer
var _event_timer := 8.0


func _ready() -> void:
	var amb := AudioStreamPlayer.new()
	amb.stream = AudioGen.get_sound("ambience")
	amb.volume_db = -9.0
	add_child(amb)
	amb.play()
	_heart = AudioStreamPlayer.new()
	_heart.stream = AudioGen.get_sound("heartbeat")
	_heart.volume_db = -60.0
	add_child(_heart)
	_heart.play()


func _process(delta: float) -> void:
	_event_timer -= delta
	if _event_timer <= 0.0:
		_event_timer = randf_range(7.0, 16.0)
		_random_event()


func _random_event() -> void:
	if player == null or not is_instance_valid(player):
		return
	var names: Array = ["snap", "snap", "howl", "owl", "snap"]
	var pick: String = names.pick_random()
	var angle := randf() * TAU
	var offset := Vector3(cos(angle), 0, sin(angle)) * randf_range(14.0, 35.0)
	play_at(AudioGen.get_sound(pick), player.global_position + offset, -2.0)


func set_heartbeat(intensity: float) -> void:
	var i := clampf(intensity, 0.0, 1.0)
	_heart.volume_db = lerpf(-60.0, -3.0, i)
	_heart.pitch_scale = lerpf(0.9, 1.6, i)


func play_ui(stream: AudioStream, db: float = 0.0) -> void:
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.volume_db = db
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()


func play_at(stream: AudioStream, pos: Vector3, db: float = 0.0) -> void:
	var p := AudioStreamPlayer3D.new()
	p.stream = stream
	p.volume_db = db
	p.unit_size = 10.0
	p.max_distance = 80.0
	add_child(p)
	p.global_position = pos
	p.finished.connect(p.queue_free)
	p.play()
