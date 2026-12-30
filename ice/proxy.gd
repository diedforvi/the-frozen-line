extends RefCounted
## Low detail envelope matching the large-scale waves of the detailed field.
## Far cars need neither a volume buffer nor collision geometry.

const STEPS := 24
const RING := 20

static func build(index: int, thickness: float) -> ArrayMesh:
	var noise := FastNoiseLite.new()
	noise.seed = 7027 + 177 * index
	noise.frequency = 0.34
	noise.fractal_octaves = 3
	noise.fractal_gain = 0.45
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	var width_z := minf(9.998, 9.45 + thickness * 1.05)
	for iz in range(STEPS + 1):
		var z := lerpf(-width_z, width_z, float(iz) / STEPS)
		var taper := maxf(0.0, absf(z) - 8.7)
		var cowl := 0.15 * taper * taper
		var wave := noise.get_noise_2d(z * 0.44, 413.0)
		var height := 4.12 + thickness * (1.09 + 0.56 * wave) - cowl
		var radius := 0.60 + thickness * 0.48
		var width := 1.61 - cowl + thickness * (1.0 + wave * 0.20)
		for j in RING:
			var positive := j < RING / 2
			var side := 1.0 if positive else -1.0
			var i := j if positive else RING - j - 1
			var angle := clampf((i - 5) * PI / 6.0, 0.0, 0.5 * PI)
			var x := width - radius + radius * cos(angle)
			if i == 9:
				x *= 0.38
			var y := (height - radius) * clampf(i / 5.0, 0.0, 1.0) + radius * sin(angle)
			var foot := maxf(0.0, 1.0 - y * 0.64)
			var flank := noise.get_noise_2d(z, y + (200.0 if positive else 100.0))
			var roof := noise.get_noise_2d(z, x * side + 17.0)
			x += thickness * (0.22 * foot * foot + flank * 0.28) * cos(angle)
			y += thickness * 0.25 * roof * sin(angle)
			vertices.append(Vector3(side * x, y - 0.03, z))
			normals.append(Vector3(side * cos(angle), sin(angle), 0.0))
			if iz == 0:
				continue
			var a := (iz - 1) * RING + j
			var b := (iz - 1) * RING + (j + 1) % RING
			indices.append(a)
			indices.append(a + RING)
			indices.append(b + RING)
			indices.append(a)
			indices.append(b + RING)
			indices.append(b)
	for end in [0, STEPS]:
		var center := vertices.size()
		var z: float = -width_z if end == 0 else width_z
		vertices.append(Vector3(0.0, 2.0, z))
		normals.append(Vector3.FORWARD if end == 0 else Vector3.BACK)
		for j in RING:
			var a: int = end * RING + j
			var b: int = end * RING + (j + 1) % RING
			indices.append(center)
			indices.append(a if end == 0 else b)
			indices.append(b if end == 0 else a)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh

const Field = preload("res://ice/field.gd")
const Surface = preload("res://ice/surface.gd")
const Quarry = preload("res://ice/quarry.gd")

## Downsample modified shells so entire excavations remain visible in the
## distance. Untouched far cars instead use the much cheaper ring envelope.
static func reduced(state: Dictionary, thickness: float, canceled: Callable = Callable()) -> Array:
	if not state.has("field") or not state.has("dims"):
		return []
	var dims: Vector3i = state.dims
	var size := dims.x * dims.y * dims.z
	var archive: PackedByteArray = state.field
	var data := archive.decompress(size * 4, FileAccess.COMPRESSION_ZSTD).to_float32_array()
	if data.size() != size:
		return []
	return _reduce(data,dims,thickness,canceled)

static func _reduce(data: PackedFloat32Array, dims: Vector3i, thickness: float, canceled: Callable) -> Array:
	var ratio := 2 if thickness < 0.8 else (3 if thickness < 1.6 else 4)
	var coarse := Field.new()
	var half := (dims.x >> 1) / ratio + 1
	var height := (dims.y - 3) / ratio + 3
	var depth := (dims.z - 7) / ratio + 3
	coarse.dimensions = Vector3i(2 * half + 1, height, depth)
	coarse.stride_y = coarse.dimensions.x
	coarse.stride_z = coarse.dimensions.x * coarse.dimensions.y
	coarse.mesh_step = Field.STEP * ratio
	coarse.origin = Vector3(-half * coarse.mesh_step, -coarse.mesh_step, -9.6875 - coarse.mesh_step)
	coarse.values.resize(coarse.stride_z * depth)
	for z in range(1, depth - 1):
		if canceled.is_valid() and canceled.call():
			return []
		var iz := (z - 1) * ratio + 3
		for y in range(1, height - 1):
			var iy := (y - 1) * ratio + 1
			var base := (iz * dims.y + iy) * dims.x + (dims.x >> 1)
			var row := z * coarse.stride_z + y * coarse.stride_y
			for dx in range(1 - half, half):
				coarse.values[row + half + dx] = data[base + dx * ratio]
	coarse.index_signs(canceled)
	if canceled.is_valid() and canceled.call():
		return []
	return Surface.extract(coarse, Vector3i.ZERO, coarse.dimensions)

var result: Array = []
var _lock := Mutex.new()
var _canceled := false

func prepare_saved(state: Dictionary, thickness: float) -> void:
	result = reduced(state, thickness, canceled)

func prepare_quarry(seed_id: int) -> void:
	var coarse := Quarry.new()
	coarse.preview(seed_id,canceled)
	if not canceled():
		result = Surface.extract(coarse,Vector3i.ZERO,coarse.dimensions)

func prepare_live(data: PackedFloat32Array, dims: Vector3i, thickness: float) -> void:
	result = _reduce(data,dims,thickness,canceled)

func cancel() -> void:
	_lock.lock()
	_canceled = true
	_lock.unlock()

func canceled() -> bool:
	_lock.lock()
	var stop := _canceled
	_lock.unlock()
	return stop
