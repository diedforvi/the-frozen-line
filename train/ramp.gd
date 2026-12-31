extends RefCounted
## Механизм выдвигается горизонтально по X. Здесь заданы общие размеры для
## генератора ступеней, уклона, проверки льда и самой анимации.
const HOME := -0.175
const END := 1.504
const STROKE := END - HOME
const Z := 5.8
const RUN := 1.706
const RISE := 0.92
const DEPTH := 0.132
const WIDTH := 1.41
const THRESHOLD := END + 0.005
const COUNT := 6
const TREAD := Vector3(0.306, 0.064, 1.372)
const EDGE := Vector3(0.05, 0.021, 1.37)
const RAIL_OFFSET := 0.666
const RAIL_WIDTH := 0.092
const RAIL_DEPTH := 0.17
const RAIL_START := Vector2(0, 0.78)
const RAIL_STOP := Vector2(1.64, -0.09)
const BOLT_T := 0.025
const BOLT_R := 0.025

static var _sweep: Array = []
static var _bounds: AABB

static func tread(j: int) -> Vector3:
	return Vector3(0.145 + j * 0.28, 0.818 - j * 0.15, 0)

static func bolt(j: int, side: float) -> Vector3:
	return Vector3(0.233 + 0.28 * j, 0.67 - 0.15 * j, side * RAIL_OFFSET * 1.064)

static func intersects(ice, origin: Vector3) -> bool:
	return first_hit(ice, origin) >= 0

## Границы для отображения в локальных координатах ледяной оболочки.
## Используем именно ту призму, на которой остановился механизм.
static func obstruction_volume(ice, origin: Vector3) -> Array:
	var hit := first_hit(ice,origin)
	return _sweep[hit] if hit>=0 else []

static func first_hit(ice, origin: Vector3) -> int:
	if not is_instance_valid(ice) or ice.is_clear():
		return -1
	if _sweep.is_empty():
		_build_sweep()
	# Чаще всего проход расчищен с запасом. Отсеиваем такие случаи одной
	# проверкой. Лёд над наклонной частью сам по себе раскрытию не мешает.
	var bounds := _bounds
	bounds.position += origin
	if not ice.intersects_box(bounds):
		return -1
	for index in _sweep.size():
		var part: Array = _sweep[index]
		var area: AABB = part[0]
		var clip: Plane = part[1]
		area.position += origin
		clip.d += origin.dot(clip.normal)
		if ice.intersects_box(area, clip):
			return index
	return -1

static func obstacle(ice, origin: Vector3, index := -1) -> Vector3:
	# Область попадания от first_hit можно передать повторно. Вся процедура
	# использует те же наклонные грани, что и разрешение выезда ступеней.
	if not is_instance_valid(ice) or ice.is_clear():
		return Vector3.ZERO
	if index < 0:
		index = first_hit(ice, origin)
	if index < 0:
		return Vector3.ZERO
	var part: Array = _sweep[index]
	var area: AABB = part[0]
	var clip: Plane = part[1]
	area.position += origin
	clip.d += origin.dot(clip.normal)
	# Модуль льда умеет вернуть самую выступающую точку отсечённого
	# треугольника. Восстанавливаем нужный запрос из кэша перед вызовом.
	if ice.has_method("contact_point") and ice.intersects_box(area, clip):
		var contact: Vector3 = ice.contact_point()
		if contact.is_finite():
			return contact
	# Резервный поиск для поля без доступной точки поверхности.
	# Сначала проверяем половину ближе к игроку на снегу, сверху
	# или ближе к оси входа. Пробуем только объёмы с подтверждённым льдом.
	while area.get_longest_axis_size() > 0.036:
		var axis := area.get_longest_axis_index()
		var size := area.size
		size[axis] *= 0.5
		var a := AABB(area.position, size)
		var b := a
		b.position[axis] += size[axis]
		if axis == Vector3.AXIS_Z and area.get_center().z > origin.z + Z:
			area = a if ice.intersects_box(a, clip) else b
		else:
			area = b if ice.intersects_box(b, clip) else a
	# Центр последней ячейки может оказаться над наклонной гранью.
	# Проекция вдоль диагонали остаётся и в ячейке, и внутри призмы.
	var p := area.get_center()
	if not clip.normal.is_zero_approx() and clip.is_point_over(p):
		var v := clip.normal.sign() * area.size * 0.5
		p -= v * clampf(clip.distance_to(p) / v.dot(clip.normal), 0.0, 1.0)
	return p

static func _build_sweep():
	# Наклонный коллайдер. Проверяем весь путь, хотя физически он
	# включается, только когда ступени дошли до конца направляющих.
	_slope(Vector2(THRESHOLD, RISE), Vector2(THRESHOLD + RUN, 0), Z, WIDTH, DEPTH)
	# За габарит уклона выступают обе боковины, крепёж и носки ступеней.
	for side: float in [-1, 1]:
		var axis := RAIL_STOP - RAIL_START
		var raise := Vector2(-axis.y, axis.x).normalized() * (RAIL_DEPTH * 0.5)
		var offset := Vector2(END, 0) + raise
		_slope(RAIL_START + offset, RAIL_STOP + offset, Z + side * RAIL_OFFSET, RAIL_WIDTH, RAIL_DEPTH)
		for j in 5:
			_travel(bolt(j, side), Vector3(BOLT_R * 2, BOLT_R * 2, BOLT_T))
	for j in COUNT:
		var center := tread(j)
		_travel(center - Vector3.UP * TREAD.y * 0.5, TREAD)
		_travel(center + Vector3.RIGHT * 0.119, EDGE)
		# Рифление не выше канта. Из-за большего хода при выдвижении
		# его внутренняя часть покрывается проверкой плоскости уклона.
	_bounds = _sweep[0][0]
	for part: Array in _sweep:
		_bounds = _bounds.merge(part[0])

static func _travel(center: Vector3, size: Vector3):
	# Объединение всех промежуточных положений горизонтального элемента.
	var low := center - size * 0.5 + Vector3(HOME, 0, Z)
	_sweep.append([AABB(low, size + Vector3.RIGHT * STROKE), Plane()])

static func _slope(top: Vector2, toe: Vector2, z: float, width: float, depth: float):
	# Сечение движущейся наклонной плиты — шестиугольник. Рассекаем его
	# пополам между верхним и нижним торцами, затем по высоте. У каждой
	# из четырёх призм остаётся только одна наклонная грань.
	var along := (toe - top).normalized()
	var up := Vector2(-along.y, along.x)
	var a := top - Vector2.RIGHT * STROKE
	var b := toe - up * depth - Vector2.RIGHT * STROKE
	var mid := 0.5 * (top.x + b.x)
	_prism(mid, toe.x, toe.y, top.y, z, width, up, top)
	_prism(mid, toe.x, b.y, toe.y, z, width, along, toe)
	_prism(a.x - up.x * depth, mid, b.y, a.y - up.y * depth, z, width, -up, b)
	_prism(a.x - up.x * depth, mid, a.y - up.y * depth, a.y, z, width, -along, a)

static func _prism(x0: float, x1: float, y0: float, y1: float, z: float, width: float, normal: Vector2, point: Vector2):
	var area := AABB(Vector3(x0, y0, z - width * 0.5), Vector3(x1 - x0, y1 - y0, width))
	var limit := Plane(Vector3(normal.x, normal.y, 0), point.dot(normal))
	_sweep.append([area, limit])
