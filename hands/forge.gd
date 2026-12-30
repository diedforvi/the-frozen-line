extends RefCounted
## Небольшой конструктор скруглённых деталей. Цвет и свойства поверхности
## записываются в вершины, поэтому статическая часть модели рисуется за один вызов.

var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _c := PackedColorArray()
var _u := PackedVector2Array()
var _d := PackedVector2Array()
var _i := PackedInt32Array()
var _color := Color.WHITE
var _physical := Vector2(0.5, 0)
var _pattern := Vector2.ZERO
var _group:=0

# Разметка слоёв в UV2.x, один общий материал на весь комплект.
const SURFACE_LEATHER_GRAIN=5
const SURFACE_TWILL=6
const SURFACE_ENAMEL=7
const SURFACE_REFLECTOR=8
const SURFACE_KNIT=9
const SURFACE_VINYL=10

func paint(hue: Color, rough := 0.53, metal := 0.0, texture := 0, glow := 0.0) -> void:
	_color = hue
	_physical = Vector2(rough, metal)
	_pattern = Vector2(texture+_group, glow)

func mesh() -> ArrayMesh:
	if _v.is_empty():
		return null
	var channels := []
	channels.resize(Mesh.ARRAY_MAX)
	channels[Mesh.ARRAY_VERTEX] = _v
	channels[Mesh.ARRAY_NORMAL] = _n
	channels[Mesh.ARRAY_COLOR] = _c
	channels[Mesh.ARRAY_TEX_UV] = _u
	channels[Mesh.ARRAY_TEX_UV2] = _d
	channels[Mesh.ARRAY_INDEX] = _i
	var result := ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, channels)
	return result

func _vertex(pos: Vector3, normal: Vector3, shade := 1.0) -> void:
	_v.append(pos)
	_n.append(normal)
	_c.append(Color(_color.r, _color.g, _color.b, shade * _color.a))
	_u.append(_physical)
	_d.append(_pattern)

func _face(a: int, b: int, c: int) -> void:
	# Фронтальная сторона треугольника в Godot обходит границу по часовой стрелке.
	var cross := (_v[b] - _v[a]).cross(_v[c] - _v[a])
	if cross.length_squared() < 1e-22:
		return
	_i.append(a)
	if cross.dot(_n[a]+_n[b]+_n[c]) > 0.0:
		_i.append(c)
		_i.append(b)
	else:
		_i.append(b)
		_i.append(c)

func _cap(ring: PackedVector3Array, normal: Vector3, shade := 1.0) -> void:
	var first := _v.size()
	for pos in ring:
		_vertex(pos, normal, shade)
	for index in range(1, ring.size()-1):
		_face(first, first+index, first+index+1)

## Между кольцами может меняться не только размер, но и направление оси.
## Нормали вычислены по обеим касательным поверхности, включая фаски.
func skin(rows: Array, outward := 1.0, closed := true, shades: Array = []) -> void:
	var height := rows.size()
	var width: int = rows[0].size()
	var start := _v.size()
	for ri in height:
		var row: PackedVector3Array = rows[ri]
		var prev: PackedVector3Array = rows[maxi(ri-1, 0)]
		var next: PackedVector3Array = rows[mini(ri+1, height-1)]
		var intensity: float = shades[ri] if not shades.is_empty() else 1.0
		for j in width:
			var p := row[j]
			var edge := (p-prev[j]).normalized() + (next[j]-p).normalized()
			var jm := posmod(j-1,width) if closed else maxi(0,j-1)
			var jp := (j+1) % width if closed else mini(width-1,j+1)
			var loop := (p-row[jm]).normalized() + (row[jp]-p).normalized()
			var normal := edge.cross(loop).normalized() * outward
			if normal.is_zero_approx():
				normal = Vector3.BACK
			_vertex(p, normal, intensity)
	for ri in height-1:
		for j in width if closed else width-1:
			var a := start + width*ri + j
			var b := start + width*ri + (j+1)%width
			_face(a, a+width, b)
			_face(b, a+width, b+width)

func _exp(x: float, power: float) -> float:
	return signf(x)*pow(absf(x), power)

## Каждый профиль содержит y, полуоси x и z, необязательные смещения x и z и затенение.
func loft(center: Vector3, sections: Array, edges := 20, exponent := 1.0, frame := Basis.IDENTITY, capped := true) -> void:
	var rows := []
	var shades := []
	for s in sections:
		var row := PackedVector3Array()
		var dx: float = s[3] if s.size() > 3 else 0
		var dz: float = s[4] if s.size() > 4 else 0
		for j in edges:
			var a := TAU*j/edges
			row.append(center+frame*Vector3(s[1]*_exp(cos(a),exponent)+dx,s[0],s[2]*_exp(sin(a),exponent)+dz))
		rows.append(row)
		shades.append(s[5] if s.size() > 5 else 1.0)
	skin(rows)
	if capped:
		_cap(rows.front(),-frame.y,shades.front())
		_cap(rows.back(),frame.y,shades.back())

func bulb(center: Vector3, radii: Vector3, frame := Basis.IDENTITY, sides := 16, cuts := 10, curve := 1.0) -> void:
	var rows := []
	for j in cuts+1:
		var t := PI*(float(j)/cuts-0.5)
		var k := maxf(0.005, _exp(cos(t),curve))
		rows.append([radii.y*_exp(sin(t),curve), radii.x*k, radii.z*k])
	loft(center,rows,sides,curve,frame)

func basis(axis: Vector3, hint := Vector3.RIGHT) -> Basis:
	var up := axis.normalized()
	if absf(up.dot(hint))>0.996:
		hint = Vector3.UP if absf(up.y)<0.996 else Vector3.FORWARD
	var z := hint.cross(up).normalized()
	return Basis(up.cross(z),up,z)

func rod(p: Vector3, q: Vector3, radius: float, end := -1.0, bevel := 0.001, sides := 20, aspect := 1.0, hint := Vector3.RIGHT) -> void:
	var axis := q-p
	var length := axis.length()
	if length < 0.00001:
		return
	if end < 0:
		end = radius
	var e := minf(minf(minf(radius,end)*0.85,bevel),length*0.49)
	var rings := [[0,radius,radius*aspect],[length,end,end*aspect]]
	if e>0.00003:
		rings = [
			[0,radius-e,(radius-e)*aspect],
			[e*0.3,radius-e*0.3,(radius-e*0.3)*aspect],
			[e,radius,radius*aspect],
			[length-e,end,end*aspect],
			[length-e*0.3,end-e*0.3,(end-e*0.3)*aspect],
			[length,end-e,(end-e)*aspect],
		]
	loft(p,rings,sides,1.0,basis(axis,hint))

## Плавная осевая линия с параллельным переносом базиса от первого сечения.
func path(points: Array, widths: Variant, sides := 10, hint := Vector3.RIGHT, aspect := 1.0, smooth := 1, shape := 1.0, capped := true) -> void:
	var curve := PackedVector3Array()
	var r := PackedFloat32Array()
	var from_array := widths is Array or widths is PackedFloat32Array
	for j in range(points.size()-1):
		for step in smooth:
			var f := float(step)/smooth
			var p: Vector3 = points[j]
			curve.append(p.cubic_interpolate(points[j+1],points[maxi(j-1,0)],points[mini(j+2,points.size()-1)],f))
			r.append(lerpf(widths[j],widths[j+1],f) if from_array else widths)
	curve.append(points.back())
	r.append(widths[points.size()-1] if from_array else widths)
	var rows := []
	for j in curve.size():
		var p := curve[j]
		var a := (curve[mini(j+1,curve.size()-1)]-p).normalized()+(p-curve[maxi(j-1,0)]).normalized()
		var b := basis(a,hint)
		hint = b.x
		var row := PackedVector3Array()
		for k in sides:
			var t := TAU*k/sides
			row.append(p + (b.x*_exp(cos(t),shape)+b.z*aspect*_exp(sin(t),shape))*r[j])
		rows.append(row)
	skin(rows)
	if capped:
		_cap(rows[0],(curve[0]-curve[1]).normalized())
		_cap(rows.back(),(curve[-1]-curve[-2]).normalized())

func torus(center: Vector3, axis: Vector3, radius: float, wire: float, sides := 30, cuts := 8, ratio := 1.0) -> void:
	var steps := []
	var b := basis(axis)
	for k in sides+1:
		var angle := TAU*k/sides
		steps.append(center + radius*(b.x*cos(angle)+b.z*sin(angle)*ratio))
	path(steps,wire,cuts,b.y,1.0,1,1.0,false)

func plate(center: Vector3, outline: PackedVector2Array, thick: float, bevel := 0.001, frame := Basis.IDENTITY) -> void:
	if Geometry2D.is_polygon_clockwise(outline):
		outline.reverse()
	var count := outline.size()
	var e := minf(bevel,thick*0.48)
	var rims := [[-thick*0.5,0],[thick*0.5,0]]
	if e>0.00001:
		rims = [
			[-thick*0.5,e],[-thick*0.5+e*0.3,e*0.3],[-thick*0.5+e,0],
			[thick*0.5-e,0],[thick*0.5-e*0.3,e*0.3],[thick*0.5,e],
		]
	var offsets := PackedVector2Array()
	for i in count:
		var a := (outline[i]-outline[posmod(i-1,count)]).normalized()
		var b := (outline[(i+1)%count]-outline[i]).normalized()
		var n := -(a+b).orthogonal().normalized()
		offsets.append(n/maxf(0.53,absf(n.dot(b.orthogonal()))))
	var rings := []
	for rim in rims:
		var row := PackedVector3Array()
		for j in count:
			var pt: Vector2 = outline[j]+offsets[j]*rim[1]
			row.append(center+frame*Vector3(pt.x,pt.y,rim[0]))
		rings.append(row)
	skin(rings,-1.0)
	for face in [0,rings.size()-1]:
		var start := _v.size()
		var points := PackedVector2Array()
		for j in count:
			_vertex(rings[face][j],frame.z*(-1.0 if face==0 else 1.0))
			points.append(outline[j]+offsets[j]*e)
		var tris := Geometry2D.triangulate_polygon(points)
		for j in range(0,tris.size(),3):
			_face(start+tris[j],start+tris[j+1],start+tris[j+2])

func box(center: Vector3, size: Vector3, radius := 0.002, frame := Basis.IDENTITY, cuts := 3) -> void:
	var e := minf(radius,minf(size.x,size.y)*0.49)
	var points := PackedVector2Array()
	var corner := Vector2(size.x,size.y)*0.5 - Vector2.ONE*e
	for i in 4:
		var c := corner*Vector2(1 if i==0 or i==3 else -1,1 if i<2 else -1)
		for j in cuts+1 if e>0 else 1:
			points.append(c+Vector2.from_angle(PI*0.5*(i+float(j)/cuts))*e)
	plate(center,points,size.z,e*0.9,frame)
