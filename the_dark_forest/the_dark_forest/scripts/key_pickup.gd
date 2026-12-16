class_name KeyPickup
extends Area3D
## A glowing, floating key. Walk into it to collect it.

signal collected(key: KeyPickup)

var _model: Node3D
var _t := 0.0


func _ready() -> void:
	add_to_group("keys")
	collision_layer = 0
	collision_mask = 2
	body_entered.connect(_on_body_entered)
	_build_model()
	_t = randf() * TAU


func _build_model() -> void:
	_model = Node3D.new()
	_model.position = Vector3(0, 1.1, 0)
	add_child(_model)
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color(1.0, 0.8, 0.2)
	gold.metallic = 0.8
	gold.roughness = 0.3
	gold.emission_enabled = true
	gold.emission = Color(1.0, 0.7, 0.1)
	gold.emission_energy_multiplier = 1.6

	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.07
	tm.outer_radius = 0.17
	ring.mesh = tm
	ring.material_override = gold
	ring.rotation.x = PI / 2.0
	ring.position = Vector3(0, 0.3, 0)
	_model.add_child(ring)
	_add_box(Vector3(0, -0.05, 0), Vector3(0.05, 0.6, 0.05), gold)
	_add_box(Vector3(0.07, -0.25, 0), Vector3(0.14, 0.06, 0.04), gold)
	_add_box(Vector3(0.06, -0.1, 0), Vector3(0.12, 0.06, 0.04), gold)

	var glow := OmniLight3D.new()
	glow.light_color = Color(1.0, 0.8, 0.4)
	glow.light_energy = 1.4
	glow.omni_range = 7.0
	_model.add_child(glow)


func _add_box(pos: Vector3, size: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	_model.add_child(mi)


func _process(delta: float) -> void:
	_t += delta
	_model.position.y = 1.1 + sin(_t * 2.0) * 0.12
	_model.rotation.y += delta * 1.5


func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("player"):
		collected.emit(self)
		queue_free()
