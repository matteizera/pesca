class_name Maze
extends Node3D
## Labirinto de túneis do fundo do bunker (Dia 6), montado por código a partir de `layout`.
## `#` parede, `.` corredor, `S` início (onde o jogador chega), `L` lanterna, `E` fim (o caseiro).
## Cada célula tem `cell_size` metros; a linha 0 fica no -Z e a coluna 0 no -X.

const LAYOUT: PackedStringArray = [
	"###########",
	"#S..#.....#",
	"#L#.#.###.#",
	"#.#...#...#",
	"#.#####.###",
	"#...#...#.#",
	"###.#.###.#",
	"#...#.....#",
	"#.#######.#",
	"#.......#E#",
	"###########",
]

@export var cell_size: float = 3.0
@export var wall_height: float = 2.8

var start_position: Vector3
var lantern_position: Vector3
var end_position: Vector3


func _ready() -> void:
	var wall_mat := StoryProps.material(Color(0.3, 0.3, 0.28))
	var floor_mat := StoryProps.material(Color(0.18, 0.17, 0.15))
	var body := StaticBody3D.new()
	body.name = "Walls"
	add_child(body)
	var rows: int = LAYOUT.size()
	var cols: int = LAYOUT[0].length()
	var full := Vector3(cols * cell_size, 0.2, rows * cell_size)
	var center := Vector3((cols - 1) * cell_size * 0.5, 0.0, (rows - 1) * cell_size * 0.5)
	_add_box(body, full, center + Vector3(0, -0.1, 0), floor_mat)
	_add_box(body, full, center + Vector3(0, wall_height + 0.1, 0), floor_mat)
	for row: int in rows:
		for col: int in cols:
			var cell: String = LAYOUT[row][col]
			var at := cell_position(row, col)
			match cell:
				"#":
					_add_box(body, Vector3(cell_size, wall_height, cell_size), at + Vector3(0, wall_height * 0.5, 0), wall_mat)
				"S":
					start_position = at
				"L":
					lantern_position = at
				"E":
					end_position = at


func cell_position(row: int, col: int) -> Vector3:
	return Vector3(col * cell_size, 0.0, row * cell_size)


func _add_box(body: StaticBody3D, size: Vector3, at: Vector3, mat: Material) -> void:
	var shape := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = size
	shape.shape = box_shape
	shape.position = at
	body.add_child(shape)
	var mesh := MeshInstance3D.new()
	mesh.mesh = StoryProps.box(size)
	mesh.material_override = mat
	mesh.position = at
	add_child(mesh)
