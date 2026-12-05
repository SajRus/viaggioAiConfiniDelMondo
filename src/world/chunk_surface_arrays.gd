class_name ChunkSurfaceArrays
extends RefCounted

var vertices: PackedVector3Array = PackedVector3Array()
var normals: PackedVector3Array = PackedVector3Array()
var uvs: PackedVector2Array = PackedVector2Array()
var indices: PackedInt32Array = PackedInt32Array()
var face_count: int = 0
## Quads of shaped blocks, after the [member face_count] cube faces.
var shaped_quads: int = 0
## Only the first indices, those of the cube faces, are part of the collision.
var collision_index_count: int = 0
## Collision triangles that are not drawn: the tall boxes of the fences.
var extra_collision: PackedVector3Array = PackedVector3Array()


func to_mesh_arrays() -> Array:
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	return arrays
