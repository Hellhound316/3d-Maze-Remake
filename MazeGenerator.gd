extends Node3D
class_name MazeGenerator

const MAP_ROWS: Array[String] = [
	"#################",
	"#       #       #",
	"# ### # # ##### #",
	"# #   #       # #",
	"# ##### ##### # #",
	"#             # #",
	"#################"
]
const WALL_HEIGHT := 2.8
const WALL_SIZE := Vector3(1.0, WALL_HEIGHT, 1.0)
const FLOOR_SIZE := Vector3(1.0, 0.08, 1.0)
const STRIP_WIDTH := 0.035
const STRIP_HEIGHT := 0.012

var wall_material: StandardMaterial3D
var floor_material: StandardMaterial3D
var strip_material: StandardMaterial3D
var light_material: StandardMaterial3D

func _ready() -> void:
	_make_materials()
	_build_maze()

func _make_materials() -> void:
	wall_material = StandardMaterial3D.new()
	wall_material.albedo_color = Color(0.105, 0.12, 0.15)
	wall_material.metallic = 0.28
	wall_material.roughness = 0.58
	wall_material.metallic_specular = 0.45
	wall_material.clearcoat_enabled = true
	wall_material.clearcoat = 0.16

	floor_material = StandardMaterial3D.new()
	floor_material.albedo_color = Color(0.012, 0.022, 0.04)
	floor_material.metallic = 0.2
	floor_material.roughness = 0.38

	strip_material = StandardMaterial3D.new()
	strip_material.albedo_color = Color(0.015, 0.22, 0.46)
	strip_material.emission_enabled = true
	strip_material.emission = Color(0.025, 0.32, 0.95)
	strip_material.emission_energy_multiplier = 3.8
	strip_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	light_material = StandardMaterial3D.new()
	light_material.albedo_color = Color(0.03, 0.34, 0.95)
	light_material.emission_enabled = true
	light_material.emission = Color(0.02, 0.28, 1.0)
	light_material.emission_energy_multiplier = 4.5
	light_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

func _build_maze() -> void:
	for z in range(MAP_ROWS.size()):
		for x in range(MAP_ROWS[z].length()):
			if MAP_ROWS[z][x] == "#":
				_add_box("Wall_%02d_%02d" % [x, z], WALL_SIZE, Vector3(x + 0.5, WALL_HEIGHT * 0.5, z + 0.5), wall_material, true)
			else:
				_add_box("Floor_%02d_%02d" % [x, z], FLOOR_SIZE, Vector3(x + 0.5, -0.045, z + 0.5), floor_material)
				_add_floor_strips(x, z)
	_add_glow_lights()

func _add_glow_lights() -> void:
	# A few low intensity fixtures let the neon strips softly light nearby walls.
	for cell in [Vector2i(3, 1), Vector2i(6, 3), Vector2i(10, 3), Vector2i(12, 5)]:
		if is_wall_cell(cell.x, cell.y):
			continue
		var fixture := MeshInstance3D.new()
		fixture.name = "GlowFixture_%02d_%02d" % [cell.x, cell.y]
		var bulb := SphereMesh.new()
		bulb.radius = 0.045
		bulb.height = 0.09
		fixture.mesh = bulb
		fixture.material_override = light_material
		fixture.position = Vector3(cell.x + 0.5, 0.16, cell.y + 0.5)
		add_child(fixture)

		var glow := OmniLight3D.new()
		glow.name = "BlueGlow_%02d_%02d" % [cell.x, cell.y]
		glow.light_color = Color(0.04, 0.27, 1.0)
		glow.light_energy = 0.62
		glow.omni_range = 2.8
		glow.omni_attenuation = 1.35
		glow.shadow_enabled = false
		glow.position = fixture.position
		add_child(glow)

func _add_floor_strips(x: int, z: int) -> void:
	var y := STRIP_HEIGHT * 0.5 + 0.006
	var h := Vector3(1.0, STRIP_HEIGHT, STRIP_WIDTH)
	var v := Vector3(STRIP_WIDTH, STRIP_HEIGHT, 1.0)
	_add_box("Strip_N_%02d_%02d" % [x, z], h, Vector3(x + 0.5, y, z + STRIP_WIDTH * 0.5), strip_material)
	_add_box("Strip_S_%02d_%02d" % [x, z], h, Vector3(x + 0.5, y, z + 1.0 - STRIP_WIDTH * 0.5), strip_material)
	_add_box("Strip_W_%02d_%02d" % [x, z], v, Vector3(x + STRIP_WIDTH * 0.5, y, z + 0.5), strip_material)
	_add_box("Strip_E_%02d_%02d" % [x, z], v, Vector3(x + 1.0 - STRIP_WIDTH * 0.5, y, z + 0.5), strip_material)

func _add_box(node_name: String, size: Vector3, position: Vector3, material: Material, collision := false) -> void:
	var instance := MeshInstance3D.new()
	instance.name = node_name
	var mesh := BoxMesh.new()
	mesh.size = size
	instance.mesh = mesh
	instance.material_override = material
	instance.position = position
	add_child(instance)
	if collision:
		var body := StaticBody3D.new()
		body.name = node_name + "_Collision"
		add_child(body)
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = size
		shape.shape = box
		body.add_child(shape)
		body.position = position

func is_wall_cell(x: int, z: int) -> bool:
	if z < 0 or z >= MAP_ROWS.size() or x < 0 or x >= MAP_ROWS[z].length():
		return true
	return MAP_ROWS[z][x] == "#"

func is_wall_world(position: Vector3) -> bool:
	return is_wall_cell(floori(position.x), floori(position.z))

