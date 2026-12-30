extends "res://train/tools/forge.gd"

const F = preload("res://fleet/layout.gd")
const LIGHT_METAL := 0xc6d4da
const GRAPHITE := 0x2a3743
const TIRE := 0x18202d
const SNOW := 0xe9f9ff
const HONEY := 0xf6a241

func skid(x: float, z0: float, z1: float, width: float, ski := false):
	# Полоз с загнутым носком, накладкой и сменной стальной кромкой.
	var length := z1 - z0
	var segments := [
		Vector2(z0, 0.273), Vector2(z0 + 0.087, 0.149), Vector2(z0 + 0.189, 0.081),
		Vector2(z0 + 0.321, 0.047), Vector2(z1 - length * 0.072, 0.047), Vector2(z1, 0.103)
	]
	for i in segments.size() - 1:
		var a := Vector3(x, segments[i].y, segments[i].x)
		var b := Vector3(x, segments[i + 1].y, segments[i + 1].x)
		beam(a, b, width, 0.065, TIRE if ski else MAPLE, 0.011)
		beam(a - Vector3.UP * 0.032, b - Vector3.UP * 0.032, width * 0.755, 0.019, SILVER)
		beam(a + Vector3.UP * 0.035, b + Vector3.UP * 0.035, width * 0.478, 0.021, ENAMEL if ski else CHESTNUT)
	if ski:
		pipe([Vector3(x, 0.117, z0 + 0.533), Vector3(x, 0.24, z0 + 0.305), Vector3(x, 0.328, z0 + 0.111), Vector3(x, 0.315, z0 + 0.014), Vector3(x, 0.246, z0)], 0.023, ENAMEL, 10)
		for j in 3:
			box(Vector3(x, 0.097, z0 + 0.55 + j * 0.185), Vector3(width + 0.009, 0.041, 0.079), GRAPHITE, 0.009)

func bed(id: int):
	var c: Vector3 = F.ORIGIN_BIN[id]
	var size: Vector3 = F.BIN[id]
	var h := size * 0.5
	var ct := c + Vector3.UP * h.y
	var edge := 0.039 if id < F.LYNX else 0.062
	box(c - Vector3.UP * 0.034, Vector3(size.x + edge * 2.5, 0.068, size.z + edge * 2.5), GUN, 0.016)
	for a: float in [-1, 1]:
		var x := c.x + a * (h.x + edge * 0.5)
		var z := c.z + a * (h.z + edge * 0.5)
		if id == F.SLED:
			for i in 4:
				var y := c.y + size.y * (0.122 + i * 0.25)
				box(Vector3(x, y, c.z), Vector3(edge, size.y * 0.237, size.z), OAK if i % 2 == 0 else MAPLE, 0.006)
				box(Vector3(c.x, y, z), Vector3(size.x, size.y * 0.237, edge), MAPLE, 0.006)
		else:
			box(Vector3(x, ct.y, c.z), Vector3(edge, size.y, size.z), ENAMEL, edge * 0.24)
			box(Vector3(c.x, ct.y, z), Vector3(size.x, size.y, edge), ENAMEL, edge * 0.24)
		for y: float in [c.y + 0.017, c.y + size.y - 0.021]:
			box(Vector3(x, y, c.z), Vector3(edge * 1.61, 0.054, size.z + edge), LOWER, 0.011)
			box(Vector3(c.x, y, z), Vector3(size.x + edge, 0.054, edge * 1.61), LOWER, 0.011)
		for d: float in [-1, 1]:
			var p := Vector3(x, ct.y, c.z + d * (h.z + 0.012))
			box(p, Vector3(edge * 1.68, size.y + 0.013, edge * 1.79), GUN, 0.01)
			for y: float in [c.y + 0.086, c.y + size.y - 0.077]:
				cyl(Vector3(p.x + a * edge * 0.837, y, p.z), Vector3.RIGHT, 0.017, 0.014, SILVER, 6)
		var face_x := x + edge * 0.65 * a
		if id != F.SKI:
			for j in 3:
				var q := Vector3(face_x, ct.y, c.z - h.z * 0.673 + j * h.z * 0.673)
				box(q, Vector3(edge * 0.67, size.y - 0.061, 0.059), TEAL if id == F.SLED else LOWER, 0.008)
			var plate := Vector3(face_x + edge * 0.377 * a, ct.y + h.y * 0.117, c.z)
			if id < F.LYNX:
				box(plate, Vector3(0.024, 0.244, size.z * 0.578), INK, 0.006)
				var title: String = "ПУТЕЕЦ" if id == F.SLED else F.NAMES[id]
				letters(plate + Vector3.RIGHT * 0.015 * a, title, 0.139, STRIPE, PI * 0.5 * a, size.z * 0.496)
			else:
				crest(plate, a, minf(1, size.z * 0.58))
		box(Vector3(c.x + a * h.x * 0.718, ct.y, c.z + h.z + edge + 0.011), Vector3(0.083, size.y - 0.058, 0.032), STEEL, 0.006)
		box(Vector3(c.x + a * h.x * 0.718, ct.y + h.y * 0.409, c.z + h.z + edge + 0.033), Vector3(0.09, 0.039, 0.026), GOLD, 0.007)
	if id != F.SKI:
		var z := c.z + h.z + edge + 0.009
		box(Vector3(c.x, ct.y, z), Vector3(size.x * 0.531, 0.179, 0.019), BLACK)
		letters(Vector3(c.x, ct.y, z + 0.013), "СМ • 07", 0.091, PAPER, 0, size.x * 0.47)

func crest(plate: Vector3, side: float, scale: float):
	# Крылатая звезда путейцев.
	var axis := Vector3.RIGHT * side
	for sign_z: float in [-1, 1]:
		for i in 3:
			var half := (0.212 - 0.047 * i) * scale
			box(plate + Vector3(0, (0.064 - 0.064 * i) * scale, sign_z * (0.114 * scale + half)),
				Vector3(0.023, 0.039 * scale, half * 2.0), STRIPE, 0.004)
	cyl(plate, axis, 0.204 * scale, 0.035, STRIPE, 20)
	cyl(plate + axis * 0.017, axis, 0.189 * scale, 0.017, INK, 20)
	var center := plate + axis * 0.027
	for i in 8:
		var angle := i * TAU / 8.0
		var p := center + Vector3.UP.rotated(axis, angle) * (0.176 if i % 2 == 0 else 0.123) * scale
		for a: float in [-1, 1]:
			var q := center + Vector3.UP.rotated(axis, angle + a * PI / 8) * (0.066 * scale)
			tri(center, p, q, axis, STRIPE)

func reflectors(p: Vector3, n: int, width: float):
	box(p, Vector3(width, 0.149, 0.022), INK, 0.008)
	var step := (width - 0.083) / n
	for j in n:
		box(p + Vector3((j + 0.5 - n * 0.5) * step, 0, -0.014), Vector3(step * 0.469, 0.132, 0.009), YELLOW, 0.0, Basis(Vector3.BACK, -0.432))

func runner(id: int):
	var spec: Array = F.TRACKS[id]
	var center_x: float = spec[0]
	var z: float = spec[1]
	var length: float = spec[2]
	var r: float = spec[3]
	var w: float = spec[4]
	var y := r + 0.026
	var offset := 0.021 if id < F.LYNX else 0.043
	var positions: Array = [0.0] if center_x <= 0.0 else [-center_x, center_x]
	for x: float in positions:
		# Стальная обечайка под движущейся гусеницей.
		for a: float in [-1, 1]:
			box(Vector3(x, y + a * (r - offset), z), Vector3(w - 0.022, offset * 1.531, length), RUBBER)
			for i in 10:
				var theta := (-0.5 + i * 0.1) * PI
				var next := theta + 0.1 * PI
				var center := Vector3(x, y, z + a * length * 0.5)
				var u := Vector3(0, sin(theta), cos(theta) * a)
				var v := Vector3(0, sin(next), cos(next) * a)
				beam(center + u * (r - offset), center + v * (r - offset), w - 0.022, offset * 1.67, RUBBER)
		var side := w * 0.424
		box(Vector3(x, y, z), Vector3(side, r * 1.254, length + 0.024), GUN, 0.039)
		if id >= F.LYNX:
			var ext := signf(x)
			for j in [-1, 1]:
				var v := Vector3(x + ext * w * 0.5, y, z + j * length * 0.378)
				beam(v - Vector3(0, r * 0.284, 0.192), v + Vector3(0, r * 0.617, 0.168), 0.038, 0.047, STEEL)
			box(Vector3(x, y + r + 0.116, z), Vector3(w + 0.054, 0.144, length + r * 1.823), GUN, 0.025)
			box(Vector3(x + ext * (w * 0.5 + 0.02), y + r + 0.137, z), Vector3(0.038, 0.066, length + r * 1.715), ENAMEL, 0.009)

func wheel() -> ArrayMesh:
	# Единичное колесо. При установке масштабируется по ширине и радиусу.
	cyl(Vector3.ZERO, Vector3.RIGHT, 1.0, 0.787, TIRE, 18)
	for a: float in [-1, 1]:
		cyl(Vector3(0.398 * a, 0, 0), Vector3.RIGHT, 0.819, 0.067, STEEL, 18)
		cyl(Vector3(0.437 * a, 0, 0), Vector3.RIGHT, 0.649, 0.078, GUN, 18)
		cyl(Vector3(0.474 * a, 0, 0), Vector3.RIGHT, 0.348, 0.061, LOWER, 12)
		cyl(Vector3(0.512 * a, 0, 0), Vector3.RIGHT, 0.212, 0.047, SILVER, 6)
		for j in 5:
			var p := Vector3(0.477 * a, 0.533 * cos(j * TAU / 5), 0.533 * sin(j * TAU / 5))
			cyl(p, Vector3.RIGHT, 0.071, 0.056, GOLD if j == 0 else SILVER, 6)
	return mesh()

func tread() -> ArrayMesh:
	box(Vector3.ZERO, Vector3(1.0, 0.789, 0.92), TIRE, 0.059)
	for a: float in [-1, 1]:
		box(Vector3(a * 0.229, -0.373, 0), Vector3(0.497, 0.263, 0.242), STEEL, 0.0, Basis(Vector3.UP, -a * 0.44))
	return mesh()

func helical() -> ArrayMesh:
	# Два захода винтовой ленты на одном полом понтоне. Второй понтон зеркальный.
	cyl(Vector3.ZERO, Vector3.BACK, 0.313, 4.275, STEEL, 24)
	for a: float in [-1, 1]:
		var axis := Vector3.BACK * a
		cyl(axis * 2.143, axis, 0.324, 0.111, GUN, 18)
		cyl(axis * 2.248, axis, 0.323, 0.12, LOWER, 18, 0.259)
		cyl(axis * 2.391, axis, 0.258, 0.163, ENAMEL, 16, 0.113)
		cyl(axis * 2.486, axis, 0.105, 0.049, SILVER, 10)
		for j in 13:
			var theta := j * TAU / 13
			cyl(axis * 2.312 + Vector3(cos(theta), sin(theta), 0) * 0.242, axis, 0.017, 0.036, CHROME, 6)
	for turn in 2:
		for i in 96:
			var z0 := -2.039 + i * 4.078 / 96.0
			var z1 := -2.039 + (i + 1) * 4.078 / 96.0
			var u := Vector3.RIGHT.rotated(Vector3.BACK, PI * turn + z0 * TAU / 1.439)
			var v := Vector3.RIGHT.rotated(Vector3.BACK, PI * turn + z1 * TAU / 1.439)
			var q := (u + v).normalized()
			var c := Vector3.BACK * z0
			var d := Vector3.BACK * z1
			for a: float in [-1, 1]:
				var offset := Vector3.BACK * a * 0.028
				var s := _paint(SILVER if turn == 0 else LIGHT_METAL)
				var n := (q.cross(Vector3.BACK) * 1.498 + Vector3.BACK).normalized() * a
				s.quad(c + u * 0.307 + offset, d + v * 0.307 + offset,
					d + v * 0.397 + offset, c + u * 0.397 + offset, n)
			var side := Vector3.BACK * 0.028
			var p := c + u * 0.397
			var r := d + v * 0.397
			_paint(ENAMEL).quad(p + side, p - side, r - side, r + side, q)
	return mesh()
