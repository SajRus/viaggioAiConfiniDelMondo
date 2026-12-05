class_name MeshingJob
extends RefCounted

## Layer ranges per chunk: one per performance core of the development Mac.
const SLICES: int = 4
## Shaped blocks gather in a few layers: they are split by count instead.
const SHAPED_PART_BITS: int = 2
const SHAPED_PARTS: int = 1 << SHAPED_PART_BITS

var chunk: ChunkData
var slices: Array[ScanSlice] = []
var faces: PackedInt32Array = PackedInt32Array()
var shaped_parts: Array[ChunkSurfaceArrays] = []
var surfaces: Array[ChunkSurfaceArrays] = []


## Splits the [param layers] that hold blocks into ranges of similar size.
func _init(job_chunk: ChunkData, layers: int) -> void:
	chunk = job_chunk
	for slice: int in SLICES:
		var first_y: int = roundi(float(layers) * slice / SLICES)
		var end_y: int = roundi(float(layers) * (slice + 1) / SLICES)
		slices.append(ScanSlice.new(chunk, first_y, end_y))
	shaped_parts.resize(SHAPED_PARTS)


## Joins the slices in layer order, after they have been scanned.
func join() -> void:
	for slice: ScanSlice in slices:
		faces.append_array(slice.faces)


## Builds one part of the shaped blocks. Each worker writes only its own part.
func build_shaped_part(part: int, mesher: ChunkMesher) -> void:
	shaped_parts[part] = mesher.build_shaped(chunk, faces, part, SHAPED_PARTS)


func finish(mesher: ChunkMesher) -> void:
	surfaces = mesher.surfaces_from_faces(chunk, faces, shaped_parts)
