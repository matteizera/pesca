@tool
extends MeshInstance3D
## Terreno contínuo. As trilhas definem tanto a cor do solo quanto o perfil caminhável.

const MIN_X := -218
const MAX_X := 161
const MIN_Z := -128
const MAX_Z := 86
const GRID_STEP := 2
const BUCKET_SIZE := 16.0
const SHOULDER := 10.0
const ROAD_HALF_WIDTH := 2.4

const COAST := [
	Vector2(-207, 7), Vector2(-201, -17), Vector2(-185, -38), Vector2(-160, -53),
	Vector2(-121, -63), Vector2(-85, -65), Vector2(-60, -62), Vector2(-38, -75),
	Vector2(-23, -105), Vector2(-9, -108), Vector2(10, -112), Vector2(34, -106),
	Vector2(56, -97), Vector2(79, -81), Vector2(98, -62), Vector2(108, -37),
	Vector2(106, -20), Vector2(113, -6), Vector2(122, 2), Vector2(131, 2),
	Vector2(141, 7), Vector2(152, 19), Vector2(158, 34), Vector2(149, 55),
	Vector2(129, 70), Vector2(102, 77), Vector2(58, 72), Vector2(27, 64),
	Vector2(-13, 72), Vector2(-54, 67), Vector2(-83, 74), Vector2(-129, 69),
	Vector2(-160, 57), Vector2(-190, 43), Vector2(-203, 26),
]
const VILLAGE := Vector3(104, 7.8, 25)
const VILLAGE_PAD_CENTER := Vector2(VILLAGE.x, VILLAGE.z + 7.0)
const VILLAGE_PAD_HALF_SIZE := Vector2(19.0, 16.0)
const LIGHTHOUSE := Vector3(-164, 42, 14)
const BUNKER := Vector3(-16, 0.85, -101)
const PIER := Vector3(123, 0.95, 4)

# Uma rota começa no largo da vila e termina no acesso do marco.
const LIGHTHOUSE_TRAIL := [
	VILLAGE, Vector3(73, 10, 29), Vector3(35, 13, 39), Vector3(-8, 18, 55),
	Vector3(-49, 24, 44), Vector3(-83, 29, 37), Vector3(-112, 34, 49),
	Vector3(-142, 38, 46), Vector3(-164, 42, 33), LIGHTHOUSE + Vector3(0, 0, 4),
]
const BUNKER_TRAIL := [
	VILLAGE, Vector3(101, 7.8, 17), Vector3(95, 7.2, 5), Vector3(70, 6.8, -5),
	Vector3(41, 6, -5), Vector3(20, 5.5, -30), Vector3(1, 4.1, -39),
	Vector3(-28, 3.4, -39), Vector3(-46, 2.7, -56), Vector3(-46, 2, -74),
	Vector3(-27, 1.3, -83), Vector3(-16, 0.85, -93), BUNKER,
]
const PIER_TRAIL := [
	VILLAGE, Vector3(112, 6.9, 21), Vector3(117, 4.3, 15), Vector3(119, 2.2, 10), PIER,
]

const GRASS := Color(0.20, 0.26, 0.115)
const MOSS := Color(0.12, 0.17, 0.094)
const ROCK := Color(0.27, 0.255, 0.23)
const SAND := Color(0.37, 0.32, 0.22)
const DIRT := Color(0.38, 0.265, 0.145)

var _noise := FastNoiseLite.new()
var _coast := PackedVector2Array(COAST)
var _segments := PackedVector3Array()
var _buckets: Dictionary[Vector2i, PackedInt32Array] = {}


func _ready() -> void:
	_noise.seed = 768
	_noise.frequency = 0.036
	_index_routes()
	mesh = _make_terrain()
	$Collision/Shape.shape = mesh.create_trimesh_shape()
	_add_vegetation()


func make_trail(points: Array) -> Curve3D:
	var curve := Curve3D.new()
	curve.bake_interval = 0.75
	for index in points.size():
		var previous: Vector3 = points[maxi(0, index - 1)]
		var following: Vector3 = points[mini(index + 1, points.size() - 1)]
		var tangent := (following - previous) / 6.0
		curve.add_point(points[index], -tangent, tangent)
	return curve


func _index_routes() -> void:
	for points: Array in [LIGHTHOUSE_TRAIL, BUNKER_TRAIL, PIER_TRAIL]:
		var baked := make_trail(points).get_baked_points()
		for index in range(0, baked.size() - 1, 3):
			var a := baked[index]
			var b := baked[mini(index + 3, baked.size() - 1)]
			var segment := _segments.size()
			_segments.append(a)
			_segments.append(b)
			var start := _bucket(Vector2(minf(a.x, b.x), minf(a.z, b.z)) - Vector2.ONE * SHOULDER)
			var end := _bucket(Vector2(maxf(a.x, b.x), maxf(a.z, b.z)) + Vector2.ONE * SHOULDER)
			for z in range(start.y, end.y + 1):
				for x in range(start.x, end.x + 1):
					var cell := Vector2i(x, z)
					var entries: PackedInt32Array = _buckets.get(cell, PackedInt32Array())
					entries.append(segment)
					_buckets[cell] = entries


func _bucket(point: Vector2) -> Vector2i:
	return Vector2i(floori(point.x / BUCKET_SIZE), floori(point.y / BUCKET_SIZE))


# Retorna a altitude na linha central e a distância horizontal até ela.
func _road_at(point: Vector2) -> Vector2:
	var distance_squared := SHOULDER * SHOULDER
	var elevation := 0.0
	for segment: int in _buckets.get(_bucket(point), PackedInt32Array()):
		var a := _segments[segment]
		var b := _segments[segment + 1]
		var start := Vector2(a.x, a.z)
		var edge := Vector2(b.x, b.z) - start
		var weight := clampf((point - start).dot(edge) / edge.length_squared(), 0.0, 1.0)
		var distance := point.distance_squared_to(start + edge * weight)
		if distance < distance_squared:
			distance_squared = distance
			elevation = lerpf(a.y, b.y, weight)
	return Vector2(elevation, sqrt(distance_squared))


# Distância horizontal até a costa (negativa no mar).
func shore_distance(point: Vector2) -> float:
	return _coast_distance(point)


func _coast_distance(point: Vector2) -> float:
	var distance := INF
	for index in _coast.size():
		var nearest := Geometry2D.get_closest_point_to_segment(point, _coast[index], _coast[(index + 1) % _coast.size()])
		distance = minf(distance, point.distance_squared_to(nearest))
	return sqrt(distance) * (1.0 if Geometry2D.is_point_in_polygon(point, _coast) else -1.0)


func _hill(point: Vector2, center: Vector2, radius: Vector2, height: float) -> float:
	return height * exp(-((point - center) / radius).length_squared())


func _height(point: Vector2, shore: float, road: Vector2) -> float:
	var mainland := 2.5 + 3.7 * _noise.get_noise_2dv(point)
	mainland += _hill(point, Vector2(-161, 12), Vector2(66, 37), 39.0)
	mainland += _hill(point, Vector2(-68, 14), Vector2(54, 37), 19.0)
	mainland += _hill(point, Vector2(-25, -20), Vector2(33, 27), 11.0)
	mainland += _hill(point, Vector2(52, -58), Vector2(44, 29), 21.0)
	mainland += _hill(point, Vector2(121, 37), Vector2(32, 28), 6.0)
	var elevation := lerpf(-4.0, 0.8, smoothstep(-10.0, 2.0, shore))
	elevation += mainland * smoothstep(0.0, 21.0, shore)

	var village_outside := (point - VILLAGE_PAD_CENTER).abs() - VILLAGE_PAD_HALF_SIZE
	var village_edge := village_outside.max(Vector2.ZERO).length()
	var outside_village := smoothstep(0.0, 7.0, village_edge)
	elevation = lerpf(VILLAGE.y, elevation, outside_village)
	var lighthouse_distance := point.distance_to(Vector2(LIGHTHOUSE.x, LIGHTHOUSE.z))
	elevation = lerpf(LIGHTHOUSE.y, elevation, smoothstep(7.0, 23.0, lighthouse_distance))
	# Nas imediações das casas, a inclinação das trilhas não alcança as fundações.
	var shoulder := lerpf(4.4, SHOULDER, outside_village)
	elevation = lerpf(road.x, elevation, smoothstep(ROAD_HALF_WIDTH, shoulder, road.y))

	# Patamares do cais e do portal. Sob a saída marítima, o terreno fica abaixo da passarela.
	var pier_distance := point.distance_to(Vector2(PIER.x, PIER.z))
	elevation = lerpf(PIER.y, elevation, smoothstep(2.2, 5.6, pier_distance))
	var bunker_offset := point - Vector2(BUNKER.x, BUNKER.z)
	var bunker_outside := (bunker_offset - Vector2(0, -2)).abs() - Vector2(5, 11)
	var bunker_blend := smoothstep(0.0, 6.0, bunker_outside.max(Vector2.ZERO).length())
	var bunker_floor := lerpf(-2.6, BUNKER.y, smoothstep(-10.0, -4.0, bunker_offset.y))
	return lerpf(bunker_floor, elevation, bunker_blend)


func _make_terrain() -> ArrayMesh:
	var columns := int(ceilf(float(MAX_X - MIN_X) / GRID_STEP)) + 1
	var rows := int(ceilf(float(MAX_Z - MIN_Z) / GRID_STEP)) + 1
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for iz in rows:
		for ix in columns:
			var point := Vector2(MIN_X + ix * GRID_STEP, MIN_Z + iz * GRID_STEP)
			var shore := _coast_distance(point)
			var road := _road_at(point)
			var height := _height(point, shore, road)
			var variation := _noise.get_noise_2dv(point * 1.8) * 0.5 + 0.5
			var ground := MOSS.lerp(GRASS, variation)
			ground = SAND.lerp(ground, smoothstep(2.0, 9.0, shore))
			ground = ground.lerp(ROCK, smoothstep(23.0, 40.0, height) * (0.3 + variation * 0.7))
			ground = ground.lerp(DIRT, 1.0 - smoothstep(1.3, 3.6, road.y))
			var square := point.distance_to(Vector2(VILLAGE.x + 1.5, VILLAGE.z + 1.0))
			ground = ground.lerp(DIRT.darkened(0.1), 1.0 - smoothstep(4.0, 8.0, square))
			surface.set_color(ground)
			surface.set_uv(point * 0.5)
			surface.add_vertex(Vector3(point.x, height, point.y))
	for iz in range(rows - 1):
		for ix in range(columns - 1):
			var a := iz * columns + ix
			surface.add_index(a)
			surface.add_index(a + 1)
			surface.add_index(a + columns)
			surface.add_index(a + 1)
			surface.add_index(a + columns + 1)
			surface.add_index(a + columns)
	surface.generate_normals()
	return surface.commit()


func _add_vegetation() -> void:
	var trunks: Array[Transform3D] = []
	var canopies: Array[Transform3D] = []
	var rocks: Array[Transform3D] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 826
	for attempt in 760:
		var point := Vector2(rng.randf_range(-201, 153), rng.randf_range(-107, 72))
		var shore := _coast_distance(point)
		var road := _road_at(point)
		if shore < -0.8 or road.y < 5.6:
			continue
		if point.distance_to(Vector2(VILLAGE.x + 1, VILLAGE.z + 6)) < 23.0:
			continue
		if point.distance_to(Vector2(LIGHTHOUSE.x, LIGHTHOUSE.z)) < 9.0 or point.distance_to(Vector2(BUNKER.x, BUNKER.z)) < 15.0:
			continue
		var elevation := _height(point, shore, road)
		var base := Vector3(point.x, elevation - 0.16, point.y)
		var yaw := rng.randf_range(0, TAU)
		if shore < 7.0 or rng.randf() < 0.32:
			var rock_size := rng.randf_range(0.46, 2.0)
			var rock_basis := Basis.from_euler(Vector3(0.27, yaw, 0.28)).scaled(Vector3(rock_size, rock_size * 0.68, rock_size * 0.8))
			rocks.append(Transform3D(rock_basis, base))
		elif _noise.get_noise_2dv(point * 0.58) > -0.05:
			var tree_size := rng.randf_range(0.72, 1.45)
			var tree_basis := Basis.from_euler(Vector3(0.07, yaw, -0.09)).scaled(Vector3.ONE * tree_size)
			trunks.append(Transform3D(tree_basis, base + tree_basis * Vector3(0, 1.05, 0)))
			canopies.append(Transform3D(tree_basis, base + tree_basis * Vector3(0, 2.42, 0)))
			canopies.append(Transform3D(tree_basis.scaled(Vector3(0.71, 0.78, 0.71)), base + tree_basis * Vector3(0, 3.45, 0)))

	for point_and_size: Vector3 in [
		Vector3(-172, 4.2, 17), Vector3(-170, 3.5, 21), Vector3(-168, 2.8, 24),
		Vector3(-158, 3.2, 16), Vector3(-156, 2.5, 20), Vector3(-154, 2.2, 23),
	]:
		var point := Vector2(point_and_size.x, point_and_size.z)
		var height := _height(point, _coast_distance(point), _road_at(point))
		var size := point_and_size.y
		var basis := Basis.from_euler(Vector3(0.34, rng.randf_range(0.0, TAU), 0.51))
		basis = basis.scaled(Vector3(size, size * 0.74, size * 0.73))
		rocks.append(Transform3D(basis, Vector3(point.x, height - 0.3, point.y)))

	var trunk := CylinderMesh.new()
	trunk.radial_segments = 5
	trunk.top_radius = 0.09
	trunk.bottom_radius = 0.19
	trunk.height = 2.1
	trunk.material = preload("res://src/world/psx/materials/wood_dark.tres")
	var crown := CylinderMesh.new()
	crown.radial_segments = 6
	crown.top_radius = 0.03
	crown.bottom_radius = 1.05
	crown.height = 2.1
	crown.material = preload("res://src/world/psx/materials/grass.tres")
	var rock := SphereMesh.new()
	rock.radial_segments = 6
	rock.rings = 3
	rock.height = 1.3
	rock.radius = 0.9
	rock.material = preload("res://src/world/psx/materials/rock.tres")
	_place_cluster("Trunks", trunk, trunks)
	_place_cluster("Canopies", crown, canopies)
	_place_cluster("CoastalRocks", rock, rocks)
	_add_obstacles(trunks, rocks)


func _place_cluster(label: String, model: Mesh, transforms: Array[Transform3D]) -> void:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = model
	batch.instance_count = transforms.size()
	for index in transforms.size():
		batch.set_instance_transform(index, transforms[index])
	var cluster := MultiMeshInstance3D.new()
	cluster.name = label
	cluster.multimesh = batch
	add_child(cluster, false, Node.INTERNAL_MODE_BACK)


func _add_obstacles(trunks: Array[Transform3D], rocks: Array[Transform3D]) -> void:
	var obstacles := StaticBody3D.new()
	obstacles.name = "SceneryCollision"
	add_child(obstacles, false, Node.INTERNAL_MODE_BACK)
	for placement in trunks:
		var scale_factor := placement.basis.get_scale().x
		var shape := CylinderShape3D.new()
		shape.radius = 0.16 * scale_factor
		shape.height = 2.1 * scale_factor
		var collider := CollisionShape3D.new()
		collider.shape = shape
		collider.transform = placement.orthonormalized()
		obstacles.add_child(collider)
	for placement in rocks:
		var shape := BoxShape3D.new()
		shape.size = Vector3(1.16, 0.91, 1.16) * placement.basis.get_scale()
		var collider := CollisionShape3D.new()
		collider.shape = shape
		collider.transform = placement.orthonormalized()
		obstacles.add_child(collider)
