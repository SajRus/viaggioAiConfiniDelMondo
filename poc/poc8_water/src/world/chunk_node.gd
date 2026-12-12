class_name ChunkNode
extends StaticBody3D

## Cube faces; the quads of the shaped blocks are counted apart.
var face_count: int = 0
var shaped_quads: int = 0
var water_faces: int = 0

var _mesh_instance: MeshInstance3D = MeshInstance3D.new()
var _collision: CollisionShape3D = CollisionShape3D.new()
var _shape: ConcavePolygonShape3D
## One per surface of the mesher: blocks, blocks, then water.
var _materials: Array[Material] = []


## Water has [param water_material]; without one it looks like the blocks.
func _init(material: Material, water_material: Material = null) -> void:
	_materials = [material, material, material if water_material == null else water_material]
	add_child(_mesh_instance)
	add_child(_collision)


func rebuild(mesher: ChunkMesher, chunk: ChunkData) -> void:
	apply_surfaces(mesher.build_surfaces(chunk))


## Main thread only: creates the mesh and the collision shape.
func apply_surfaces(surfaces: Array[ChunkSurfaceArrays]) -> void:
	_mesh_instance.mesh = ChunkMesher.mesh_from_surfaces(surfaces, _materials)
	var faces: PackedVector3Array = ChunkCollision.build_faces(surfaces)
	_shape = ConcavePolygonShape3D.new()
	_shape.set_faces(faces)
	_collision.shape = _shape
	_collision.disabled = faces.is_empty()
	face_count = 0
	shaped_quads = 0
	for surface: ChunkSurfaceArrays in surfaces:
		face_count += surface.face_count
		shaped_quads += surface.shaped_quads
	water_faces = surfaces[ChunkMesher.SURFACE_WATER].face_count


func collision_faces() -> PackedVector3Array:
	return _shape.get_faces()
