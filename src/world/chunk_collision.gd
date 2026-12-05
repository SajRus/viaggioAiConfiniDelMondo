class_name ChunkCollision
extends RefCounted


## Expands the cube faces of the mesh surfaces, and the boxes of the fences,
## into the triangle list of a [ConcavePolygonShape3D].
static func build_faces(surfaces: Array[ChunkSurfaceArrays]) -> PackedVector3Array:
	var total: int = 0
	for surface: ChunkSurfaceArrays in surfaces:
		total += surface.collision_index_count + surface.extra_collision.size()
	var faces: PackedVector3Array = PackedVector3Array()
	faces.resize(total)
	var write: int = 0
	for surface: ChunkSurfaceArrays in surfaces:
		var vertices: PackedVector3Array = surface.vertices
		var indices: PackedInt32Array = surface.indices
		for index: int in surface.collision_index_count:
			faces[write] = vertices[indices[index]]
			write += 1
		for corner: Vector3 in surface.extra_collision:
			faces[write] = corner
			write += 1
	return faces
