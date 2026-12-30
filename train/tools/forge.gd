extends RefCounted

## Маленький конструктор для запекания деталей вагонов в два пакета отрисовки.
## Цвета задаются в sRGB, зарезервированные номера задают краску и материал.
const ENAMEL := -1
const LOWER := -2
const STRIPE := -3
const PANE := -4
const LIGHT := -5
const SIGNAL := -6
const JEWEL := -7
const DIODE_POWER := -8
const DIODE_SWITCH := -9
const WINDOW_LIGHT := -10
const HOT := -11
const INK := 0x182b3b
const BLACK := 0x121e29
const RUBBER := 0x202c36
const STEEL := 0x465b68
const GUN := 0x30414d
const SILVER := 0xa2b4bc
const CHROME := 0xd4e3e3
const OXIDE := 0x94593e
const BRONZE := 0x9f7243
const GOLD := 0xe9ae56
const BRASS := 0xf3cb81
const YELLOW := 0xffbe41
const RED := 0xcf3d30
const AMBER := 0xe9792f
const TEAL := 0x20746f
const PINE := 0x174e52
const NAVY := 0x184256
const WHITE := 0xfff3d9
const PAPER := 0xf4dfb8
const LINEN := 0xeccfa2
const PEARL := 0xe9e5d7
const MAHOGANY := 0x713629
const CHESTNUT := 0x8e5039
const OAK := 0xb5774a
const MAPLE := 0xc98d5d
const BIRCH := 0xd5a573
const WALNUT := 0x583630
const HIDE := 0x7d4632
const BERRY := 0x982e3e
const JADE := 0x29716b
const CANVAS := 0xcd9d6c
const FELT := 0x2d5d55
const CLOTH := 0xefe0bc
const MOQUETTE := 0x31776e
const VELVET := 0x8c3441
const SADDLE := 0x613a31
const AXES := [Vector3.RIGHT, Vector3.UP, Vector3.BACK]

class Sheet:
	var verts := PackedVector3Array()
	var normal := PackedVector3Array()
	var paints := PackedColorArray()
	var spec := PackedVector2Array()
	var indices := PackedInt32Array()
	var wheel_sets: Array[Vector3] = []
	var grid_step := 0.0
	var tint := Color.WHITE
	var finish := Vector2.ZERO

	func push(p: Vector3, n: Vector3):
		verts.append(p)
		normal.append(n)
		paints.append(tint)
		spec.append(finish)

	func axle(first: int, z: float):
		# До сборки записываем только диапазоны вращающихся деталей.
		wheel_sets.append(Vector3(first, verts.size(), z))

	func triangle(a: Vector3, b: Vector3, c: Vector3, n: Vector3):
		var s := verts.size()
		push(a, n)
		push(b, n)
		push(c, n)
		indices.append(s)
		if (b - a).cross(c - a).dot(n) > 0.0:
			indices.append(s + 2)
			indices.append(s + 1)
		else:
			indices.append(s + 1)
			indices.append(s + 2)

	func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3):
		# Дополнительные вершины на больших листах принимают мягкую запечённую тень.
		if grid_step > 0.0:
			var u := a.distance_to(b)
			var v := a.distance_to(d)
			if minf(u, v) > 0.103 and maxf(u, v) > grid_step * 1.24:
				var nx := mini(42, ceili(u / grid_step))
				var ny := mini(42, ceili(v / grid_step))
				for i in nx:
					var f0 := float(i) / nx
					var f1 := float(i + 1) / nx
					var p0 := a.lerp(b, f0)
					var p1 := a.lerp(b, f1)
					var q0 := d.lerp(c, f0)
					var q1 := d.lerp(c, f1)
					for j in ny:
						var y0 := float(j) / ny
						var y1 := float(j + 1) / ny
						stamp(p0.lerp(q0, y0), p1.lerp(q1, y0), p1.lerp(q1, y1), p0.lerp(q0, y1), n)
				return
		stamp(a, b, c, d, n)

	func stamp(a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3):
		var s := verts.size()
		push(a, n)
		push(b, n)
		push(c, n)
		push(d, n)
		if (b - a).cross(c - a).dot(n) > 0.0:
			indices.append_array(PackedInt32Array([s, s + 2, s + 1, s, s + 3, s + 2]))
		else:
			indices.append_array(PackedInt32Array([s, s + 1, s + 2, s, s + 2, s + 3]))

	func mount(mesh: ArrayMesh):
		if indices.is_empty():
			return
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = verts
		arrays[Mesh.ARRAY_NORMAL] = normal
		arrays[Mesh.ARRAY_COLOR] = paints
		arrays[Mesh.ARRAY_TEX_UV] = spec
		if not wheel_sets.is_empty():
			var data := PackedVector2Array()
			data.resize(verts.size())
			for portion in wheel_sets:
				for i in range(int(portion.x), int(portion.y)):
					data[i] = Vector2(0, portion.z)
			arrays[Mesh.ARRAY_TEX_UV2] = data
		arrays[Mesh.ARRAY_INDEX] = indices
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)

var opaque := Sheet.new()
var glass := Sheet.new()
var blockers := PackedVector3Array()
var indoor := false
var _finishes := {}

func collision(c: Vector3, size: Vector3):
	blockers.append(c)
	blockers.append(size)

func mesh() -> ArrayMesh:
	var result := ArrayMesh.new()
	opaque.mount(result)
	glass.mount(result)
	if not blockers.is_empty():
		result.set_meta("bounds", blockers)
	return result

func _paint(code: int) -> Sheet:
	var s := glass if code == PANE else opaque
	if not _finishes.has(code):
		var c := Color.hex((code << 8) | 255)
		var spec := Vector2(0.06, 0.62)
		var tag := 0
		match code:
			ENAMEL, LOWER, STRIPE:
				c = Color.WHITE
				tag = -code
				spec = Vector2(0.24, 0.35)
			PANE: c = Color(0.32, 0.59, 0.71)
			DIODE_POWER, DIODE_SWITCH:
				c = Color("e54825") if code==DIODE_POWER else Color("f6ae33")
				tag = 7
			WINDOW_LIGHT:
				c = Color("254655")
				tag = 8
			LIGHT, SIGNAL, JEWEL, HOT:
				c = {LIGHT: Color("ffce7f"), SIGNAL: Color("ff3e23"), JEWEL: Color("75ffe6"), HOT:Color("ff7e2a")}[code]
				tag = 4
				spec = Vector2(0.0, 0.22)
			BRASS, BRONZE, GOLD, CHROME, SILVER:
				spec = Vector2(0.62, 0.28)
			GUN, STEEL, INK, BLACK:
				spec = Vector2(0.46, 0.51)
			MAHOGANY, CHESTNUT, OAK, MAPLE, BIRCH, WALNUT:
				spec = Vector2(0.0, 0.51)
				tag = 5
			HIDE, SADDLE:
				spec = Vector2(0.02, 0.53)
				tag = 6
			MOQUETTE, VELVET:
				spec = Vector2(0.0, 0.89)
				tag = 6
			BERRY, JADE, CANVAS, FELT, CLOTH:
				spec = Vector2(0.0, 0.71)
				tag = 6
		c.a = float(tag) / 8.0
		_finishes[code] = [c, spec]
	s.tint = _finishes[code][0]
	s.finish = _finishes[code][1]
	if indoor:
		s.finish.y = -s.finish.y
	return s

func face(c: Vector3, u: Vector3, v: Vector3, n: Vector3, code: int):
	_paint(code).quad(c - u - v, c + u - v, c + u + v, c - u + v, n)

func pane(c: Vector3, u: Vector3, v: Vector3, n: Vector3):
	# Нормированные координаты от края до края для узора инея.
	var first := glass.verts.size()
	face(c,u,v,n,PANE)
	var channel := Color(0,0,0,0)
	channel[(first/4 + (1 if n.x<0 else 0))%4] = 1.
	for i in 4:
		glass.spec[first+i] = Vector2(1 if i in [1,2] else 0,1 if i > 1 else 0)
		glass.paints[first+i] = channel

func tri(a: Vector3, b: Vector3, c: Vector3, n: Vector3, code: int):
	_paint(code).triangle(a, b, c, n)

func box(c: Vector3, size: Vector3, code: int, bevel := 0.0, b := Basis.IDENTITY):
	# A bevel is geometry. The narrow edges receive their own highlights.
	var s := _paint(code)
	# Вытянутое волокно следует длинной стороне доски.
	if code in [MAHOGANY,CHESTNUT,OAK,MAPLE,BIRCH,WALNUT]:
		s.finish.x = -.03 if size.y>maxf(size.x,size.z) else -.01 if size.x>size.z else 0.
	var h := size * 0.5
	var cut := minf(bevel, minf(h.x, minf(h.y, h.z)) * 0.95)
	var k := h - Vector3.ONE * cut
	var axis := [b.x, b.y, b.z]
	for i in 3:
		var j := (i + 1) % 3
		var l := (i + 2) % 3
		var u: Vector3 = axis[j] * k[j]
		var v: Vector3 = axis[l] * k[l]
		for si: float in [-1.0, 1.0]:
			var n: Vector3 = axis[i] * si
			var p := c + n * h[i]
			s.quad(p - u - v, p + u - v, p + u + v, p - u + v, n)
			if cut > 0.0:
				for sj: float in [-1.0, 1.0]:
					var m: Vector3 = axis[j] * sj
					var a := p + m * k[j]
					var d := a + (m - n) * cut
					s.quad(a - v, d - v, d + v, a + v, (n + m).normalized())
	if cut > 0.0:
		for i in 8:
			var signs := Vector3((i & 1) * 2 - 1, (i & 2) - 1, (i >> 2) * 2 - 1)
			var p := c + b * (k * signs)
			s.triangle(p + b.x * (signs.x * cut), p + b.y * (signs.y * cut),
				p + b.z * (signs.z * cut), b * signs.normalized())

func beam(a: Vector3, d: Vector3, width: float, height: float, code: int, bevel := 0.0):
	var v := d - a
	var up := Vector3.UP if absf(v.normalized().y) < 0.996 else Vector3.FORWARD
	box((a + d) * 0.5, Vector3(width, height, v.length()), code, bevel, Basis.looking_at(v, up))

func cyl(c: Vector3, axis: Vector3, r: float, length: float, code: int, count := 12, top := -1.0, caps := true):
	var s := _paint(code)
	var t := axis.normalized()
	var u := t.cross(Vector3.UP if absf(t.y) < 0.95 else Vector3.RIGHT).normalized()
	var v := t.cross(u)
	var start := c - t * length * 0.5
	var end := c + t * length * 0.5
	var rt := r if top < 0.0 else top
	var a := u
	for i in count:
		var theta := TAU * float(i + 1) / float(count)
		var d := u * cos(theta) + v * sin(theta)
		var n := ((a + d) * 0.5 + t * ((r - rt) / length)).normalized()
		s.quad(start + a * r, start + d * r, end + d * rt, end + a * rt, n)
		if caps:
			s.triangle(start, start + a * r, start + d * r, -t)
			s.triangle(end, end + a * rt, end + d * rt, t)
		a = d

func rod(a: Vector3, d: Vector3, radius: float, code: int, segments := 8):
	cyl((a + d) * 0.5, d - a, radius, a.distance_to(d), code, segments)

func pipe(points: Array, radius: float, code: int, segments := 8):
	for i in points.size() - 1:
		var v: Vector3 = (points[i + 1] - points[i]).normalized() * radius * 0.36
		rod(points[i] - v, points[i + 1] + v, radius, code, segments)

func ring(c: Vector3, axis: Vector3, radius: float, rim: float, length: float, code: int, count := 20):
	var s := _paint(code)
	var t := axis.normalized()
	var u := t.cross(Vector3.UP if absf(t.y) < 0.95 else Vector3.RIGHT).normalized()
	var v := t.cross(u)
	var start := c - t * length * 0.5
	var end := c + t * length * 0.5
	var a := u
	var r := radius - rim
	for i in count:
		var theta := TAU * float(i + 1) / float(count)
		var d := u * cos(theta) + v * sin(theta)
		var n := (a + d).normalized()
		s.quad(start + a * radius, start + d * radius, end + d * radius, end + a * radius, n)
		s.quad(start + a * r, start + d * r, end + d * r, end + a * r, -n)
		s.quad(start + a * r, start + d * r, start + d * radius, start + a * radius, -t)
		s.quad(end + a * r, end + d * r, end + d * radius, end + a * radius, t)
		a = d

func letters(c: Vector3, text: String, height: float, code: int, angle := 0.0, max_w := 0.0, frame:=Basis.IDENTITY):
	# Font outlines live in the opaque batch. No per-car font atlases or alpha sorting.
	var label := TextMesh.new()
	label.text = text
	label.font_size = 64
	label.pixel_size = 0.01
	label.depth = 0.0
	label.curve_step = 1.8
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var arrays := label.get_mesh_arrays()
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var tris: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	if points.is_empty():
		return
	var aabb := label.get_aabb()
	var scale_y := height / maxf(aabb.size.y, 0.0001)
	var scale_x := minf(scale_y, max_w / aabb.size.x) if max_w > 0.0 else scale_y
	var transform := frame*Basis(Vector3.UP, angle)
	var s := _paint(code)
	var n := transform.z
	var k := s.verts.size()
	for p in points:
		s.push(c + transform * ((p - aabb.get_center()) * Vector3(scale_x, scale_y, 1.0)), n)
	for i in tris:
		s.indices.append(i + k)
