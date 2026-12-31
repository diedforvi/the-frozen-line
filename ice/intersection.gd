extends RefCounted
## Проверка запретного объёма трапа непосредственно по поверхности льда.
## Локальная вырезка показывает результат последнего удара даже в кадре,
## когда рабочий поток ещё готовит полный набор блоков для отрисовки.

const Field = preload("res://ice/field.gd")
const Surface = preload("res://ice/surface.gd")
const EPS := 0.00002
const TILES := 32

static func test(field: Field, area: AABB, ceiling: Plane,
		contact: PackedVector3Array = PackedVector3Array()) -> bool:
	if field.cleared:
		return false
	var box := area.grow(EPS)
	var normal := ceiling.normal
	var limited := not normal.is_zero_approx()
	var point := box.get_center()
	if limited:
		ceiling = ceiling.normalized()
		ceiling.d += EPS
		normal = ceiling.normal
		var distance := ceiling.distance_to(point)
		var radius := normal.abs().dot(box.size)*.5
		if distance > radius:
			return false
		if distance > 0.:
			point -= normal.sign()*box.size*.5*((distance+radius)*.5/radius)
		limited = distance > -radius
	var low := (box.position - field.origin)*Field.INVERSE
	var high := (box.end - field.origin)*Field.INVERSE
	# Ребро на (x, y, z) связывает четыре ячейки в пределах ±1 по каждой оси.
	var first := (Vector3i(low.ceil()) - Vector3i.ONE).max(Vector3i.ZERO)
	var last := (Vector3i(high.floor()) + Vector3i.ONE*2).min(field.dimensions - Vector3i.ONE)
	if first.x >= last.x or first.y >= last.y or first.z >= last.z:
		return false
	# Узел, у которого все восемь прилежащих ячеек внутри запретной
	# области, гарантирует пересечение без построения локальной сетки.
	var inner := Vector3i(low.ceil()) + Vector3i.ONE
	var stop := Vector3i(high.floor())
	if contact.is_empty() and inner.x < stop.x and inner.y < stop.y and inner.z < stop.z:
		inner = inner.max(Vector3i.ONE)
		stop = stop.min(field.dimensions-Vector3i.ONE)
		var margin := Field.STEP * normal.abs().dot(Vector3.ONE)
		for z in range(inner.z,stop.z):
			for y in range(inner.y,stop.y):
				var row := z*field.stride_z + y*field.stride_y
				for x in range(inner.x,stop.x):
					if field.values[row+x] < .5 or field.loose.has(row+x):
						continue
					if not limited or ceiling.distance_to(field.origin + Field.STEP*Vector3(x,y,z)) <= -margin:
						return true
	for x in range(first.x,last.x,TILES):
		var a := Vector3i(x,first.y,first.z)
		var b := Vector3i(mini(x+TILES,last.x),last.y,last.z)
		var data := Surface.extract_region(field,a,b,false)
		if not data.is_empty() and _overlaps(data,box,ceiling,limited,contact):
			if contact.is_empty():
				return true
	if not contact.is_empty() and contact[0].is_finite():
		return true
	# Если поверхность не пересеклась, весь выпуклый объём находится с
	# одной стороны. Для тонких деталей возможен случай полного погружения.
	var inside := _inside(field,point)
	if inside and not contact.is_empty():
		contact[0] = point
	return inside

static func _overlaps(data: Array, box: AABB, top: Plane, limited: bool, contact: PackedVector3Array) -> bool:
	var vertices: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
	var tris: PackedInt32Array = data[Mesh.ARRAY_INDEX]
	var low := box.position
	var high := box.end
	var planes: Array[Plane] = []
	var locate := not contact.is_empty()
	# Среди выступающих точек отдаём предпочтение середине по ширине
	# и высоте. Так рабочая часть скребка реже попадает в пустоту у края.
	var facing := Vector3(1.,.32,0.)
	var center := box.get_center()
	var best := _score(contact[0],center,facing) if locate and contact[0].is_finite() else -INF
	for i in range(0,tris.size(),3):
		var a := vertices[tris[i]]
		var b := vertices[tris[i+1]]
		var c := vertices[tris[i+2]]
		var lo := a.min(b).min(c)
		var hi := a.max(b).max(c)
		if lo.x>high.x or lo.y>high.y or lo.z>high.z or hi.x<low.x or hi.y<low.y or hi.z<low.z:
			continue
		if limited and top.is_point_over(a) and top.is_point_over(b) and top.is_point_over(c):
			continue
		if locate:
			if hi.dot(facing) <= best:
				continue
		else:
			if box.has_point(a) and (not limited or not top.is_point_over(a)):
				return true
			if box.has_point(b) and (not limited or not top.is_point_over(b)):
				return true
			if box.has_point(c) and (not limited or not top.is_point_over(c)):
				return true
		# Маленький зацеп за ребро или угол может не содержать ни одной
		# вершины. Последовательно отсекаем треугольник плоскостями призмы.
		if planes.is_empty():
			planes = [Plane(Vector3.RIGHT,high.x),Plane(Vector3.LEFT,-low.x),
				Plane(Vector3.UP,high.y),Plane(Vector3.DOWN,-low.y),
				Plane(Vector3.BACK,high.z),Plane(Vector3.FORWARD,-low.z)]
			if limited:
				planes.append(top)
		var polygon := PackedVector3Array([a,b,c])
		for plane in planes:
			polygon = Geometry3D.clip_polygon(polygon,plane)
			if polygon.is_empty():
				break
		if not polygon.is_empty():
			if not locate:
				return true
			for p in polygon:
				var score := _score(p,center,facing)
				if score > best:
					best = score
					contact[0] = p
	return best > -INF

static func _score(p: Vector3, center: Vector3, facing: Vector3) -> float:
	var offset := p-center
	return p.dot(facing)-.72*offset.z*offset.z-.81*offset.y*offset.y

static func _inside(field: Field, point: Vector3) -> bool:
	var cell := Vector3i(((point-field.origin)*Field.INVERSE).floor())
	if cell.x < 0 or cell.y < 0 or cell.z < 0:
		return false
	var stop := field.dimensions - Vector3i.ONE
	if cell.x >= stop.x or cell.y >= stop.y or cell.z >= stop.z:
		return false
	# Пустая окрестность центра исключает вариант полного погружения.
	var first := (cell - Vector3i.ONE).max(Vector3i.ZERO)
	var last := (cell + Vector3i.ONE*2).min(stop)
	var solid := false
	for z in range(first.z,last.z+1):
		for y in range(first.y,last.y+1):
			var row := z*field.stride_z + y*field.stride_y
			for x in range(first.x,last.x+1):
				if field.values[row+x] >= .5 and not field.loose.has(row+x):
					solid = true
					break
			if solid:
				break
		if solid:
			break
	if not solid:
		return false
	# Луч изнутри сначала пересекает выходящую грань. Небольшой наклон
	# позволяет пройти мимо рёбер при точном совпадении с линиями решётки.
	var ray := Vector3(1.,.000271,.000537)
	var nearest := INF
	var inside := false
	var start_x := (point.x-field.origin.x)*Field.INVERSE
	last = (last+Vector3i(0,1,1)).min(stop)
	for x in range(first.x,stop.x,TILES):
		# Грани общего шва могут оказаться ближе найденных в прошлом блоке.
		if x-1-start_x>=nearest:
			break
		var data := Surface.extract_region(field,Vector3i(x,first.y,first.z),
			Vector3i(mini(x+TILES,stop.x),last.y,last.z),false)
		if data.is_empty():
			continue
		var vertices: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
		var tris: PackedInt32Array = data[Mesh.ARRAY_INDEX]
		for i in range(0,tris.size(),3):
			# В единицах ячейки даже миллиметровые грани выше допуска
			# Geometry3D для треугольника, параллельного лучу.
			var a := (vertices[tris[i]]-point)*Field.INVERSE
			var b := (vertices[tris[i+1]]-point)*Field.INVERSE
			var c := (vertices[tris[i+2]]-point)*Field.INVERSE
			var hit = Geometry3D.ray_intersects_triangle(Vector3.ZERO,ray,a,b,c)
			if hit != null and hit.x < nearest:
				nearest = hit.x
				inside = (b-a).cross(c-a).dot(ray) < 0.
	return inside
