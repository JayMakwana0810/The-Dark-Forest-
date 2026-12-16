class_name Cabin
extends Node3D
## The abandoned cabin: the exit. Door opens with E once all keys are found,
## and walking inside triggers the victory.

signal escaped
signal zone_changed(inside: bool)

var is_open := false
var player_in_zone := false

var _door_pivot: Node3D
var _door_body: StaticBody3D
var _lock_mat: StandardMaterial3D
var _porch_light: OmniLight3D
var _porch_base := 2.2
var _t := 0.0


func build() -> void:
	var wood := _mat(Color(0.2, 0.12, 0.07))
	var dark_wood := _mat(Color(0.09, 0.06, 0.04))
	var roof_mat := _mat(Color(0.07, 0.045, 0.045))

	# Floor, walls (front wall has a 1.6 m door gap), lintel
	_add_box(Vector3(0, 0.025, 0), Vector3(6.4, 0.05, 6.4), dark_wood)
	_add_box(Vector3(0, 1.5, -3.0), Vector3(6.2, 3.0, 0.2), wood)
	_add_box(Vector3(-3.0, 1.5, 0), Vector3(0.2, 3.0, 6.0), wood)
	_add_box(Vector3(3.0, 1.5, 0), Vector3(0.2, 3.0, 6.0), wood)
	_add_box(Vector3(-1.95, 1.5, 3.0), Vector3(2.3, 3.0, 0.2), wood)
	_add_box(Vector3(1.95, 1.5, 3.0), Vector3(2.3, 3.0, 0.2), wood)
	_add_box(Vector3(0, 2.7, 3.0), Vector3(1.6, 0.6, 0.2), wood)
	# Roof
	_add_box(Vector3(0, 3.1, 0), Vector3(6.6, 0.2, 6.6), roof_mat)
	var prism := PrismMesh.new()
	prism.size = Vector3(7.0, 1.6, 7.0)
	var roof := MeshInstance3D.new()
	roof.mesh = prism
	roof.material_override = roof_mat
	roof.position = Vector3(0, 4.0, 0)
	add_child(roof)
	# Interior props
	_add_box(Vector3(-1.9, 0.4, -2.0), Vector3(1.2, 0.8, 0.7), dark_wood)

	# Lights
	var inner := OmniLight3D.new()
	inner.light_color = Color(1.0, 0.75, 0.45)
	inner.light_energy = 1.6
	inner.omni_range = 9.0
	inner.position = Vector3(0, 2.4, 0)
	add_child(inner)
	_porch_light = OmniLight3D.new()
	_porch_light.light_color = Color(1.0, 0.72, 0.4)
	_porch_light.light_energy = _porch_base
	_porch_light.omni_range = 14.0
	_porch_light.position = Vector3(1.4, 2.3, 3.7)
	add_child(_porch_light)
	var lamp_mat := StandardMaterial3D.new()
	lamp_mat.albedo_color = Color(1, 0.8, 0.5)
	lamp_mat.emission_enabled = true
	lamp_mat.emission = Color(1, 0.7, 0.3)
	lamp_mat.emission_energy_multiplier = 3.0
	var lamp := MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 0.12
	sph.height = 0.24
	lamp.mesh = sph
	lamp.material_override = lamp_mat
	lamp.position = Vector3(1.4, 2.3, 3.3)
	add_child(lamp)

	# Door: pivot at the hinge (left side of the gap)
	_door_pivot = Node3D.new()
	_door_pivot.position = Vector3(-0.8, 0, 3.0)
	add_child(_door_pivot)
	_door_body = StaticBody3D.new()
	_door_body.collision_layer = 1
	_door_body.collision_mask = 0
	_door_body.position = Vector3(0.8, 1.2, 0)
	_door_pivot.add_child(_door_body)
	var dm := MeshInstance3D.new()
	var dbox := BoxMesh.new()
	dbox.size = Vector3(1.6, 2.4, 0.12)
	dm.mesh = dbox
	dm.material_override = _mat(Color(0.14, 0.085, 0.05))
	_door_body.add_child(dm)
	var dc := CollisionShape3D.new()
	var dshape := BoxShape3D.new()
	dshape.size = Vector3(1.6, 2.4, 0.12)
	dc.shape = dshape
	_door_body.add_child(dc)
	# Lock indicator (red -> green)
	_lock_mat = StandardMaterial3D.new()
	_lock_mat.albedo_color = Color(0.6, 0.05, 0.05)
	_lock_mat.emission_enabled = true
	_lock_mat.emission = Color(1.0, 0.05, 0.05)
	_lock_mat.emission_energy_multiplier = 2.0
	var lock := MeshInstance3D.new()
	var lbox := BoxMesh.new()
	lbox.size = Vector3(0.2, 0.2, 0.06)
	lock.mesh = lbox
	lock.material_override = _lock_mat
	lock.position = Vector3(0.55, 0.0, 0.09)
	_door_body.add_child(lock)

	# Zone in front of door (interaction prompt)
	var zone := _make_area(Vector3(0, 1.0, 4.8), Vector3(4.5, 2.4, 3.2))
	zone.body_entered.connect(_on_zone_entered)
	zone.body_exited.connect(_on_zone_exited)
	# Zone inside cabin (victory)
	var inside := _make_area(Vector3(0, 1.0, -0.5), Vector3(4.0, 2.0, 4.0))
	inside.body_entered.connect(_on_inside_entered)


func _mat(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.9
	return m


func _add_box(pos: Vector3, size: Vector3, mat: Material) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = pos
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	body.add_child(mi)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	body.add_child(cs)
	add_child(body)


func _make_area(pos: Vector3, size: Vector3) -> Area3D:
	var a := Area3D.new()
	a.collision_layer = 0
	a.collision_mask = 2
	a.position = pos
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	a.add_child(cs)
	add_child(a)
	return a


func _process(delta: float) -> void:
	_t += delta
	if _porch_light:
		var f: float = 0.88 + 0.12 * sin(_t * 9.0) * sin(_t * 3.1)
		if randf() < 0.01:
			f *= 0.3
		_porch_light.light_energy = _porch_base * f


func _on_zone_entered(body: Node3D) -> void:
	if body.is_in_group("player"):
		player_in_zone = true
		zone_changed.emit(true)


func _on_zone_exited(body: Node3D) -> void:
	if body.is_in_group("player"):
		player_in_zone = false
		zone_changed.emit(false)


func _on_inside_entered(body: Node3D) -> void:
	if is_open and body.is_in_group("player"):
		escaped.emit()


func open_door() -> void:
	if is_open:
		return
	is_open = true
	_door_body.collision_layer = 0
	_lock_mat.albedo_color = Color(0.05, 0.5, 0.1)
	_lock_mat.emission = Color(0.1, 1.0, 0.2)
	var tw := create_tween()
	tw.tween_property(_door_pivot, "rotation:y", deg_to_rad(-100.0), 1.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## Makes the cabin light brighter and visible from further away.
func set_beacon(on: bool) -> void:
	if on:
		_porch_base = 6.0
		_porch_light.omni_range = 45.0
