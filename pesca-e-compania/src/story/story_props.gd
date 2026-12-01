class_name StoryProps
extends RefCounted
## Monta os objetos da história, incluindo as primitivas provisórias com o shader PSX.

const PSX_LIT := preload("res://src/world/psx/psx_lit.gdshader")
const OCTOPUS_SCENE := preload("res://src/story/octopus/polvo.tscn")
const KEEPER_SCENE := preload("res://src/story/caretaker/antigo_caseiro.tscn")
const SPIRIT_SCENE := preload("res://src/story/caretaker/espirito_maligno.tscn")


static func material(color: Color) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = PSX_LIT
	mat.set_shader_parameter("albedo_color", color)
	return mat


static func part(parent: Node3D, mesh: Mesh, color: Color, pos: Vector3, rot_deg := Vector3.ZERO, scale := Vector3.ONE) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material(color)
	instance.position = pos
	instance.rotation_degrees = rot_deg
	instance.scale = scale
	parent.add_child(instance)
	return instance


static func box(size: Vector3) -> BoxMesh:
	var mesh := BoxMesh.new()
	mesh.size = size
	return mesh


static func capsule(radius: float, height: float) -> CapsuleMesh:
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = height
	mesh.radial_segments = 8
	mesh.rings = 2
	return mesh


static func cylinder(top: float, bottom: float, height: float) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	mesh.radial_segments = 8
	return mesh


## O pivô externo permite dimensionar o visual sem alterar a colisão do confronto.
static func octopus(size := 1.0) -> Node3D:
	var root := Node3D.new()
	root.name = "Octopus"
	var model := OCTOPUS_SCENE.instantiate() as Node3D
	model.scale = Vector3.ONE * size
	root.add_child(model)
	return root


## Espírito vingativo: vulto escuro de olhos vermelhos. O rosto do modelo olha para +Z.
static func figure() -> Node3D:
	var root := Node3D.new()
	root.name = "Figure"
	var model := SPIRIT_SCENE.instantiate() as Node3D
	model.rotation.y = PI
	root.add_child(model)
	return root


static func lantern() -> Node3D:
	var root := Node3D.new()
	root.name = "LanternProp"
	part(root, cylinder(0.06, 0.06, 0.25), Color(0.25, 0.25, 0.22), Vector3(0, 0.125, 0), Vector3(0, 0, 90))
	part(root, cylinder(0.08, 0.06, 0.06), Color(0.8, 0.75, 0.5), Vector3(0.15, 0.125, 0), Vector3(0, 0, 90))
	return root


static func gun_and_letter() -> Node3D:
	var root := Node3D.new()
	root.name = "GunAndLetter"
	part(root, box(Vector3(0.28, 0.06, 0.05)), Color(0.5, 0.52, 0.55), Vector3(0, 0.04, 0))
	part(root, box(Vector3(0.05, 0.12, 0.04)), Color(0.3, 0.2, 0.12), Vector3(-0.11, -0.02, 0), Vector3(0, 0, 15))
	part(root, box(Vector3(0.21, 0.005, 0.28)), Color(0.85, 0.8, 0.65), Vector3(0.25, 0.0, 0.05), Vector3(0, 20, 0))
	return root


static func key() -> Node3D:
	var root := Node3D.new()
	root.name = "KeyProp"
	part(root, box(Vector3(0.14, 0.02, 0.03)), Color(0.75, 0.6, 0.25), Vector3(0, 0.02, 0))
	part(root, cylinder(0.04, 0.04, 0.02), Color(0.75, 0.6, 0.25), Vector3(-0.09, 0.02, 0))
	return root


static func hatch() -> Node3D:
	var root := Node3D.new()
	root.name = "Hatch"
	part(root, box(Vector3(1.2, 0.08, 1.2)), Color(0.28, 0.3, 0.26), Vector3(0, 0.04, 0))
	part(root, cylinder(0.12, 0.12, 0.05), Color(0.4, 0.3, 0.2), Vector3(0, 0.1, 0))
	return root


## Antigo caseiro possuído (sem o polvo, que é montado à parte na cabeça).
static func keeper() -> Node3D:
	var keeper_model := KEEPER_SCENE.instantiate() as Node3D
	keeper_model.name = "Keeper"
	return keeper_model


## Barco de suprimentos com a proa para -Z.
static func boat() -> Node3D:
	var root := Node3D.new()
	root.name = "Boat"
	part(root, box(Vector3(2.6, 1.0, 7.0)), Color(0.55, 0.15, 0.12), Vector3(0, 0.2, 0))
	part(root, cylinder(0.0, 1.3, 2.0), Color(0.55, 0.15, 0.12), Vector3(0, 0.2, -4.4), Vector3(-90, 0, 0), Vector3(1.0, 1.0, 0.38))
	part(root, box(Vector3(2.4, 0.1, 6.8)), Color(0.45, 0.35, 0.25), Vector3(0, 0.72, 0))
	part(root, box(Vector3(1.8, 1.6, 2.0)), Color(0.85, 0.85, 0.8), Vector3(0, 1.55, 1.4))
	part(root, cylinder(0.08, 0.08, 1.2), Color(0.2, 0.2, 0.2), Vector3(0.5, 2.9, 1.6))
	return root


## Área que o jogador usa com E, com uma esfera de colisão.
static func interactable(prompt: String, radius := 0.6, message := "") -> Interactable:
	var area := Interactable.new()
	area.prompt = prompt
	area.message = message
	var shape := CollisionShape3D.new()
	var sphere_shape := SphereShape3D.new()
	sphere_shape.radius = radius
	shape.shape = sphere_shape
	area.add_child(shape)
	return area
