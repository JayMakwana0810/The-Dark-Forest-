class_name Forest
extends Node3D
## Builds the ground, boundary, trees, rocks and logs. Trees use MultiMesh for speed,
## and a single StaticBody3D holds all their collision shapes.

const CELL := 4.0

var half: float = 60.0
var _rng: RandomNumberGenerator
var _clear_zones: Array = []  # entries: [Vector2 center, float radius]
var _grid: Dictionary = {}    # Vector2i -> Array of Vector3(x, z, radius)


func build(rng: RandomNumberGenerator, map_half: float, clear_zones: Array, tree_count: int = 380, rock_count: int = 70) -> void:
	_rng = rng
	half = map_half
	_clear_zones = clear_zones
	_build_ground()
	_build_boundary()
	_build_trees(tree_count)
	_build_rocks(rock_count)
	_build_logs(10)


# ---------- spatial helpers ----------

func _cell(x: float, z: float) -> Vector2i:
	return Vector2i(floori(x / CELL), floori(z / CELL))


func _register(x: float, z: float, r: float) -> void:
	var c := _cell(x, z)
	if not _grid.has(c):
		_grid[c] = []
	_grid[c].append(Vector3(x, z, r))


## True when nothing (tree, rock, log, clear zone) is closer than `clearance` to `pos` (x,z).
func is_free(pos: Vector2, clearance: float, use_zones: bool = true) -> bool:
	if use_zones:
		for zone in _clear_zones:
			var center: Vector2 = zone[0]
			if pos.distance_to(center) < float(zone[1]):
				return false
	var c := _cell(pos.x, pos.y)
	for dx in range(-2, 3):
		for dz in range(-2, 3):
			var k := Vector2i(c.x + dx, c.y + dz)
			if _grid.has(k):
				for o in _grid[k]:
					var ov: Vector3 = o
					if pos.distance_to(Vector2(ov.x, ov.y)) < clearance + ov.z:
						return false
	return true


func random_free_point(clearance: float = 1.5, margin: float = 8.0, use_zones: bool = false) -> Vector2:
	for i in 80:
		var p := Vector2(_rng.randf_range(-half + margin, half - margin), _rng.randf_range(-half + margin, half - margin))
		if is_free(p, clearance, use_zones):
			return p
	return Vector2.ZERO


# ---------- materials ----------

func _mat(color: Color, rough: float = 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	return m


# ---------- ground & boundary ----------

func _build_ground() -> void:
	var size := half * 2.0 + 60.0
	var body := StaticBody3D.new()
	body.name = "Ground"
	body.collision_layer = 1
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(size, 1.0, size)
	cs.shape = box
	cs.position = Vector3(0, -0.5, 0)
	body.add_child(cs)

	var mesh := PlaneMesh.new()
	mesh.size = Vector2(size, size)
	var noise := FastNoiseLite.new()
	noise.frequency = 0.03
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	var tex := NoiseTexture2D.new()
	tex.noise = noise
	tex.seamless = true
	tex.width = 512
	tex.height = 512
	var gm := _mat(Color(0.2, 0.24, 0.12), 1.0)
	gm.albedo_texture = tex
	gm.uv1_scale = Vector3(size / 6.0, size / 6.0, 1.0)
	gm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = gm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(mi)
	add_child(body)


func _build_boundary() -> void:
	var body := StaticBody3D.new()
	body.name = "Boundary"
	body.collision_layer = 1
	body.collision_mask = 0
	var span := half * 2.0 + 6.0
	var defs: Array = [
		[Vector3(half + 1.0, 5.0, 0.0), Vector3(2.0, 10.0, span)],
		[Vector3(-half - 1.0, 5.0, 0.0), Vector3(2.0, 10.0, span)],
		[Vector3(0.0, 5.0, half + 1.0), Vector3(span, 10.0, 2.0)],
		[Vector3(0.0, 5.0, -half - 1.0), Vector3(span, 10.0, 2.0)],
	]
	for d in defs:
		var cs := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = d[1]
		cs.shape = b
		cs.position = d[0]
		body.add_child(cs)
	add_child(body)


# ---------- trees ----------

func _build_trees(count: int) -> void:
	var trunk_x: Array = []
	var cone1_x: Array = []
	var cone2_x: Array = []
	var cone3_x: Array = []
	var branch_x: Array = []
	var colliders := StaticBody3D.new()
	colliders.name = "TreeColliders"
	colliders.collision_layer = 1
	colliders.collision_mask = 0
	add_child(colliders)

	var placed := 0
	var attempts := 0
	var border_count := 150
	while placed < count + border_count and attempts < (count + border_count) * 40:
		attempts += 1
		var p: Vector2
		var s: float = _rng.randf_range(0.85, 1.5)
		var is_border := placed >= count
		if is_border:
			var along: float = _rng.randf_range(-half + 1.0, half - 1.0)
			var depth: float = _rng.randf_range(1.0, 7.0)
			match _rng.randi() % 4:
				0: p = Vector2(along, -half + depth)
				1: p = Vector2(along, half - depth)
				2: p = Vector2(-half + depth, along)
				_: p = Vector2(half - depth, along)
		else:
			p = Vector2(_rng.randf_range(-half + 2.0, half - 2.0), _rng.randf_range(-half + 2.0, half - 2.0))
		var clearance: float = (1.0 if is_border else 1.5) + 0.42 * s
		if not is_free(p, clearance, not is_border):
			continue
		_register(p.x, p.y, 0.42 * s)
		placed += 1

		var yaw: float = _rng.randf_range(0.0, TAU)
		var basis := Basis(Vector3.UP, yaw).scaled(Vector3(s, s, s))
		trunk_x.append(Transform3D(basis, Vector3(p.x, 3.5 * s, p.y)))
		var live: bool = _rng.randf() > 0.22
		if live:
			cone1_x.append(Transform3D(basis, Vector3(p.x, 4.1 * s, p.y)))
			cone2_x.append(Transform3D(basis, Vector3(p.x, 5.7 * s, p.y)))
			cone3_x.append(Transform3D(basis, Vector3(p.x, 7.2 * s, p.y)))
		else:
			for h in [4.6, 5.6, 6.3]:
				var by: float = _rng.randf_range(0.0, TAU)
				var bb := Basis(Vector3.UP, by) * Basis(Vector3.RIGHT, deg_to_rad(55.0))
				bb = bb.scaled(Vector3(s, s, s))
				var origin := Vector3(p.x, float(h) * s, p.y) + bb * Vector3(0, 1.1, 0)
				branch_x.append(Transform3D(bb, origin))

		var cs := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = 0.42 * s
		cyl.height = 7.0
		cs.shape = cyl
		cs.position = Vector3(p.x, 3.5, p.y)
		colliders.add_child(cs)

	var bark := _mat(Color(0.2, 0.13, 0.085), 1.0)
	var leaves := _mat(Color(0.04, 0.13, 0.07), 0.95)
	_add_multimesh(_cylinder(0.22, 0.4, 7.0, 8), trunk_x, bark)
	_add_multimesh(_cylinder(0.0, 2.4, 3.2, 8), cone1_x, leaves)
	_add_multimesh(_cylinder(0.0, 1.9, 2.8, 8), cone2_x, leaves)
	_add_multimesh(_cylinder(0.0, 1.3, 2.4, 8), cone3_x, leaves)
	_add_multimesh(_cylinder(0.03, 0.07, 2.2, 5), branch_x, bark)


func _cylinder(top: float, bottom: float, height: float, segs: int) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = top
	m.bottom_radius = bottom
	m.height = height
	m.radial_segments = segs
	m.rings = 1
	return m


func _add_multimesh(mesh: Mesh, xforms: Array, material: Material) -> void:
	if xforms.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xforms.size()
	for i in xforms.size():
		mm.set_instance_transform(i, xforms[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = material
	add_child(mmi)


# ---------- rocks & logs ----------

func _build_rocks(count: int) -> void:
	var xforms: Array = []
	var body := StaticBody3D.new()
	body.name = "RockColliders"
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)
	var placed := 0
	var attempts := 0
	while placed < count and attempts < count * 30:
		attempts += 1
		var p := Vector2(_rng.randf_range(-half + 3.0, half - 3.0), _rng.randf_range(-half + 3.0, half - 3.0))
		var s: float = _rng.randf_range(0.6, 1.7)
		if not is_free(p, 1.0 * s + 0.6):
			continue
		_register(p.x, p.y, 1.0 * s)
		placed += 1
		var basis := Basis(Vector3.UP, _rng.randf_range(0.0, TAU)).scaled(
			Vector3(s * _rng.randf_range(0.9, 1.3), s * _rng.randf_range(0.55, 0.85), s * _rng.randf_range(0.9, 1.3)))
		xforms.append(Transform3D(basis, Vector3(p.x, 0.1 * s, p.y)))
		var cs := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = 0.95 * s
		cyl.height = 0.9 * s
		cs.shape = cyl
		cs.position = Vector3(p.x, 0.45 * s, p.y)
		body.add_child(cs)
	var sm := SphereMesh.new()
	sm.radius = 1.0
	sm.height = 2.0
	sm.radial_segments = 8
	sm.rings = 5
	_add_multimesh(sm, xforms, _mat(Color(0.3, 0.3, 0.33), 0.9))


func _build_logs(count: int) -> void:
	var body := StaticBody3D.new()
	body.name = "LogColliders"
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)
	var log_mat := _mat(Color(0.1, 0.065, 0.04), 1.0)
	var placed := 0
	var attempts := 0
	while placed < count and attempts < count * 40:
		attempts += 1
		var p := Vector2(_rng.randf_range(-half + 6.0, half - 6.0), _rng.randf_range(-half + 6.0, half - 6.0))
		if not is_free(p, 3.0):
			continue
		_register(p.x, p.y, 1.8)
		placed += 1
		var yaw: float = _rng.randf_range(0.0, TAU)
		var basis := Basis(Vector3.UP, yaw) * Basis(Vector3(0, 0, 1), PI / 2.0)
		var xf := Transform3D(basis, Vector3(p.x, 0.35, p.y))
		var mi := MeshInstance3D.new()
		mi.mesh = _cylinder(0.35, 0.35, 3.6, 8)
		mi.material_override = log_mat
		mi.transform = xf
		add_child(mi)
		var cs := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = 0.35
		cyl.height = 3.6
		cs.shape = cyl
		cs.transform = xf
		body.add_child(cs)
