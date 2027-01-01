extends RefCounted
## Nodal ice density. 0 = air, 1 = solid, 0.5 is the rendering/collision isosurface.
## All positions in this file are in carriage-local coordinates.

const STEP := 20.0 / 128.0
const INVERSE := 1.0 / STEP
const DENSITY := 80.0
const SAMPLE_MASS := STEP * STEP * STEP * DENSITY
const RESIDUE := 0.018
const VERSION := 1
const WORD := 48
const LOG2 := 1.4426950408889634
const PARTS := 4
const SLAB := 32

var dimensions: Vector3i
var origin: Vector3
var mesh_step := STEP
var stride_y: int
var stride_z: int
var values := PackedFloat32Array()
# Two positive 48-bit words per row allow the mesher to skip uniform cells.
var signs := PackedInt64Array()
# Рыхлые крупинки по-прежнему входят в интеграл и доступны сбору.
# Дополнительная маска нужна лишь при наличии хотя бы одной крупинки.
var loose: Dictionary[int, Vector3i] = {}
var dust_changes: Array[Vector3i] = []
var _solid := PackedInt64Array()
# Только для материала поверхности. Точки, которые были сплошным льдом
# до первого удара, отмечают кромку скола без изменения плотности поля.
var intact := PackedInt64Array()
var initial_kg := 0.0
var left_kg := 0.0
var cleared := false
var modified := false
var dirty_low: Vector3i
var dirty_high: Vector3i
var dirty_center: Vector3
var dirty_extent: Vector3
var _cursor := 0
var _snapshot: Dictionary = {}
var _empty_spans := PackedInt32Array()

func _layout(thickness: float) -> void:
	intact = PackedInt64Array()
	loose.clear()
	dust_changes.clear()
	_solid = PackedInt64Array()
	var half_width := ceili((1.62 + thickness * 1.70) * INVERSE) + 2
	var height := ceili((4.15 + thickness * 1.90) * INVERSE) + 4
	dimensions = Vector3i(2 * half_width + 1, height, 131)
	origin = Vector3(-half_width * STEP, -STEP, -10.0 - STEP)
	stride_y = dimensions.x
	stride_z = dimensions.x * dimensions.y
	_cursor = 0

func setup(index: int, thickness: float, state: Dictionary, canceled: Callable = Callable(),
		immediate: bool = false) -> void:
	_layout(thickness)
	cleared = state.get("cleared", false)
	if cleared:
		initial_kg = state.get("total_kg", 0.0)
		left_kg = 0.0
		_snapshot = state
		return
	if state.get("version", -1) == VERSION and state.has("field") and state.get("dims") == dimensions:
		var encoded: PackedByteArray = state.field
		var size := stride_z * dimensions.z
		values = encoded.decompress(4 * size, FileAccess.COMPRESSION_ZSTD).to_float32_array()
		if values.size() == size:
			if immediate:
				_parallel(index,thickness,true)
			else:
				index_signs(canceled)
			if state.has("fractures") and not (canceled.is_valid() and canceled.call()):
				var marks: PackedByteArray = state.fractures
				var lost := marks.decompress(signs.size()*8,FileAccess.COMPRESSION_ZSTD).to_int64_array()
				if lost.size()==signs.size():
					intact = signs.duplicate()
					for i in lost.size():
						intact[i] |= lost[i]
			initial_kg = state.total_kg
			left_kg = state.remaining_kg
			modified = true
			if not (canceled.is_valid() and canceled.call()):
				# Старые сохранения могут содержать выпавшую крупинку без
				# соседей. При чтении не меняем ни одного байта плотности.
				_restore_loose(state)
			_snapshot = state
			return
	if immediate:
		_parallel(index,thickness,false)
	else:
		_generate(index,thickness,canceled)

## Разбиваем поле на продольные участки и всегда складываем их в одном
## порядке. При холодной загрузке ждём сразу, при подгрузке — между кадрами.
func _parallel(index: int, thickness: float, reindex: bool) -> void:
	var sections: Array = []
	var task := _split(index,thickness,reindex,sections,Callable())
	WorkerThreadPool.wait_for_group_task_completion(task)
	join_sections(sections,reindex)

func begin_fresh(index: int, thickness: float, sections: Array, canceled: Callable) -> int:
	_layout(thickness)
	return _split(index,thickness,false,sections,canceled)

func _split(index: int, thickness: float, reindex: bool, sections: Array, canceled: Callable) -> int:
	for j in PARTS:
		var part = get_script().new()
		part.dimensions = dimensions
		part.origin = origin
		part.stride_y = stride_y
		part.stride_z = stride_z
		if reindex:
			part.values = values
		sections.append(part)
	return WorkerThreadPool.add_group_task(_section.bind(sections,index,thickness,reindex,canceled),
		PARTS,PARTS,true,"Ice field %d" % index)

func join_sections(sections: Array, reindex: bool) -> void:
	for part in sections:
		signs.append_array(part.signs)
		if not reindex:
			values.append_array(part.values)
			initial_kg += part.initial_kg
	if not reindex:
		left_kg = initial_kg

func _section(j: int, sections: Array, index: int, thickness: float, reindex: bool, canceled: Callable) -> void:
	var begin := j * SLAB
	var end := (j+1) * SLAB if j+1 < PARTS else dimensions.z
	if reindex:
		sections[j].index_signs(canceled,begin*dimensions.y,end*dimensions.y)
	else:
		sections[j]._generate(index,thickness,canceled,begin,end)

func snapshot() -> Dictionary:
	if not _snapshot.is_empty():
		return _snapshot
	_snapshot = {
		"version": VERSION,
		"dims": dimensions,
		"cleared": cleared,
		"total_kg": initial_kg,
		"remaining_kg": left_kg,
		"progress": progress()
	}
	if modified and not cleared:
		_snapshot.field = values.to_byte_array().compress(FileAccess.COMPRESSION_ZSTD)
		if not intact.is_empty():
			# Разность масок на несколько порядков меньше самой сетки.
			# Она необязательна, старые партии открываются без преобразования.
			var lost := intact.duplicate()
			for i in lost.size():
				lost[i] ^= signs[i]
			_snapshot.fractures = lost.to_byte_array().compress(FileAccess.COMPRESSION_ZSTD)
		# Обычные крупинки выводятся из поля. Отдельно запоминается
		# только частично собранный остаток ниже порога поверхности.
		var crumbs := PackedInt32Array()
		for i: int in loose:
			if values[i] < .5:
				crumbs.append(i)
		if not crumbs.is_empty():
			crumbs.sort()
			_snapshot.crumbs = crumbs
	return _snapshot

func progress() -> float:
	if cleared:
		return 1.0
	return 1.0 - left_kg / initial_kg if initial_kg > 0 else 0.0

## Broad drifts shape each side independently. The interior always stays hollow.
func _generate(index: int, thickness: float, canceled: Callable, begin: int = 0, end: int = -1) -> void:
	if end < 0:
		end = dimensions.z
	var noise := FastNoiseLite.new()
	noise.seed = 7027 + 177 * index
	noise.frequency = 0.34
	noise.fractal_octaves = 3
	noise.fractal_gain = 0.45
	var roof := PackedFloat32Array()
	roof.resize(stride_y)
	values.resize(stride_z * (end-begin))
	signs.resize(2 * dimensions.y * (end-begin))
	var volume := 0.0
	var radius := 0.69 + thickness * 0.53
	var blend := 0.25 / radius
	var side_count := dimensions.x >> 1
	var half := STEP * 0.5
	var root := sqrt(radius)
	var first_x := origin.x
	for iz in range(maxi(begin,1),mini(end,dimensions.z - 1)):
		if canceled.is_valid() and canceled.call():
			return
		if iz%SLAB == 0 and iz < PARTS*SLAB:
			# Одинаковый порядок суммирования при расчёте в одном и четырёх потоках.
			initial_kg += volume * SAMPLE_MASS
			volume = 0.0
		var z := iz * STEP + origin.z
		var az := absf(z)
		var taper := maxf(0.0, az - 8.7)
		var cowl := 0.15 * taper * taper
		var body_z := az - 9.365
		var outer_z := minf(9.998, 9.45 + thickness * 1.05) - az
		if outer_z < -0.5 * STEP:
			continue
		var wave := noise.get_noise_2d(z * 0.44, 413.0)
		var height := 4.12 + thickness * (1.09 + 0.56 * wave) - cowl
		var lowest := INF
		var highest := -INF
		for ix in stride_y:
			var x := ix * STEP + first_x
			var h := height + thickness * 0.25 * noise.get_noise_2d(z, x + 17.0)
			roof[ix] = h
			lowest = minf(lowest, h)
			highest = maxf(highest, h)
		var last_y := mini(dimensions.y - 1, ceili(highest * INVERSE + 1.5))
		for iy in range(1, last_y):
			var y := iy * STEP + origin.y
			var foot := maxf(0.0, 1.0 - y * 0.64)
			var swell := 1.0 + 0.22 * foot * foot + wave * 0.20
			var negative := 1.61 - cowl + thickness * (swell + noise.get_noise_2d(z, y + 100.0) * 0.28)
			var positive := 1.61 - cowl + thickness * (swell + noise.get_noise_2d(z, y + 200.0) * 0.28)
			var bottom := minf(y + 0.065, outer_z)
			var body_yz := maxf(body_z, y - 4.03)
			var body_x := 1.523 - maxf(0.0, 0.79 - y) * 0.38
			# Narrow-band generation skips most empty air, especially in thin cars.
			var first := maxi(1, side_count - floori(negative * INVERSE + 0.5))
			var last := mini(stride_y - 1, side_count + floori(positive * INVERSE + 0.5) + 1)
			var row := (iz-begin) * stride_z + iy * stride_y
			var low := 0
			var high := 0
			# The smooth corner has a closed-form inner bound. Inside it, whole
			# runs are solid, with no expensive field samples between the rims.
			var gap := 0
			var stop := last
			if lowest - y >= half and bottom >= half and absf(body_yz) >= half:
				var inner_radius := ceili(body_x * INVERSE + 0.5) if body_yz <= -half else 0
				var falloff := maxf(root - sqrt(lowest - y - half), 0.0)
				var margin := half + falloff * falloff
				stop = side_count - floori((negative - margin) * INVERSE)
				var outer_end := side_count + floori((positive - margin) * INVERSE)
				if stop <= side_count - inner_radius and outer_end >= side_count + inner_radius:
					if inner_radius == 0:
						for ix in range(stop, outer_end + 1):
							values[row+ix] = 1.0
						volume += outer_end - stop + 1
						low = (1 << mini(WORD, outer_end + 1)) - (1 << mini(WORD, stop))
						high = (1 << maxi(0, outer_end + 1 - WORD)) - (1 << maxi(0, stop - WORD))
					else:
						var end_l := side_count - inner_radius
						var start_r := side_count + inner_radius
						for ix in range(stop, end_l + 1):
							values[row+ix] = 1.0
						for ix in range(start_r, outer_end + 1):
							values[row+ix] = 1.0
						var rim := clampf(0.5 + ((inner_radius - 1) * STEP - body_x) * INVERSE, 0.0, 1.0)
						values[row + end_l + 1] = rim
						values[row + start_r - 1] = rim
						volume += end_l - stop + outer_end - start_r + 2.0 + 2.0 * rim
						if rim >= 0.5:
							end_l += 1
							start_r -= 1
						low = (1 << (end_l + 1)) - (1 << stop)
						low |= (1 << mini(WORD, outer_end + 1)) - (1 << mini(WORD, start_r))
						high = (1 << maxi(0, outer_end + 1 - WORD)) - (1 << maxi(0, start_r - WORD))
					gap = outer_end + 1 - stop
			# Only the outer strips need exact evaluation after the solid runs.
			for k in range(first, last - gap):
				var ix := k if k < stop else k + gap
				var x := ix * STEP + first_x
				var inner := maxf(body_yz, absf(x) - body_x)
				if inner < -half:
					continue
				var dx := negative + x if x < 0 else positive - x
				var dy := roof[ix] - y
				var corner := maxf(0.0, radius - absf(dx - dy))
				var outer := minf(dx, dy) - corner * corner * blend
				var phi := minf(outer, minf(inner, bottom))
				var amount := clampf(0.5 + phi * INVERSE, 0.0, 1.0)
				values[row + ix] = amount
				volume += amount
				if amount >= 0.5:
					if ix < WORD:
						low |= 1 << ix
					else:
						high |= 1 << (ix - WORD)
			var mark := ((iz-begin) * dimensions.y + iy) * 2
			signs[mark] = low
			signs[mark + 1] = high
	initial_kg += volume * SAMPLE_MASS
	left_kg = initial_kg

func index_signs(canceled: Callable = Callable(), begin: int = 0, end: int = -1) -> void:
	if end < 0:
		end = dimensions.y * dimensions.z
	signs.resize(2 * (end-begin))
	for r in range(begin,end):
		if (r & 63) == 0 and canceled.is_valid() and canceled.call():
			return
		var start := r * stride_y
		var low := 0
		var high := 0
		for x in mini(stride_y, WORD):
			if values[start + x] >= 0.5:
				low |= 1 << x
		for x in range(WORD, stride_y):
			if values[start + x] >= 0.5:
				high |= 1 << (x - WORD)
		signs[(r-begin) * 2] = low
		signs[(r-begin) * 2 + 1] = high

func solid_words() -> PackedInt64Array:
	return signs if _solid.is_empty() else _solid

## Удаляем из списка кандидатов любую точку, которая касается льда
## гранью, ребром или углом. Каждый бит проверяет сразу три строки
## на каждом из трёх соседних срезов. Для колонок 47/48 отдельно
## просматриваем соприкасающийся край второго 48-битного слова.
static func _isolated(words: PackedInt64Array, at: int, dz: int, candidates: int) -> int:
	var row := words[at]
	var around := words[at-2] | words[at+2]
	candidates &= ~(around | (row>>1) | (row<<1))
	if candidates == 0:
		return 0
	var a := at-dz
	var b := at+dz
	around |= words[a-2] | words[a] | words[a+2] | words[b-2] | words[b] | words[b+2]
	candidates &= ~(around | (around>>1) | (around<<1))
	var edge := 1 if at&1 else 1<<(WORD-1)
	if candidates&edge:
		var j := at-1 if at&1 else at+1
		a = j-dz
		b = j+dz
		var other := words[j-2] | words[j] | words[j+2] | words[a-2] | words[a] | words[a+2] | words[b-2] | words[b] | words[b+2]
		if other & (1<<(WORD-1) if at&1 else 1):
			candidates &= ~edge
	return candidates

func _restore_loose(state: Dictionary) -> void:
	if state.get("crumbs") is PackedInt32Array:
		for i: int in state.crumbs:
			if i>0 and i<values.size() and values[i]>0. and values[i]<.5:
				var cell := Vector3i(i%stride_y,(i%stride_z)/stride_y,i/stride_z)
				if cell.clamp(Vector3i.ONE,dimensions-Vector3i.ONE*2)!=cell:
					continue
				var word := cell.z*dimensions.y*2+cell.y*2+cell.x/WORD
				if _isolated(signs,word,dimensions.y*2,1<<(cell.x%WORD)):
					loose[i] = cell
	_collect_dust(PackedInt64Array(),Vector3i.ONE,dimensions-Vector3i.ONE*2,.0)

## После ненулевого удара рассматриваем только контур выемки с запасом
## в один узел. Крупинка отделяется, только если именно этот удар оторвал
## последнего из 26 соседей. Переход на соседние островки исключён.
## Возвращаем массу в единицах заполнения, как в основном расчёте удара.
func _collect_dust(prior: PackedInt64Array, low: Vector3i, high: Vector3i, free: float) -> float:
	var loading := prior.is_empty()
	if not loading and not loose.is_empty():
		for i: int in loose.keys():
			if values[i] <= .0:
				loose.erase(i)
	var first := low.max(Vector3i.ONE)
	var last := high.min(dimensions-Vector3i.ONE*2)
	var left := (1<<mini(WORD,last.x+1)) - (1<<mini(WORD,first.x))
	var right := (1<<maxi(0,last.x+1-WORD)) - (1<<maxi(0,first.x-WORD))
	var dz := dimensions.y*2
	var begin := first.y*2+int(left==0)
	var end := (last.y+1)*2
	var step := 1 if left and right else 2
	var extra := 0.
	for z in range(first.z,last.z+1):
		var plane := z*dz
		for word in range(plane+begin,plane+end,step):
			# В сплошных рядах отсекаем все плотные отрезки до перехода
			# на соседние срезы. На больших ковшах это основная часть работы.
			var row := signs[word]
			var candidates := row & (right if word&1 else left) & ~((row>>1)|(row<<1))
			if not candidates:
				continue
			candidates = _isolated(signs,word,dz,candidates)
			if not candidates:
				continue
			if not loading:
				candidates &= ~_isolated(prior,word,dz,candidates)
			while candidates:
				var bit := candidates & -candidates
				candidates ^= bit
				var x := roundi(log(bit)*LOG2)+(word&1)*WORD
				var y := (word-plane)>>1
				var id := x+y*stride_y+z*stride_z
				var cell := Vector3i(x,y,z)
				if not loading:
					dust_changes.append(cell)
				var take := minf(values[id],free-extra)
				if take > .00000008:
					values[id] -= take
					extra += take
				if values[id] < .5:
					signs[word] &= ~bit
				if values[id] > .0:
					loose[id] = cell
	if loose.is_empty():
		_solid = PackedInt64Array()
	else:
		_solid = signs.duplicate()
		for cell: Vector3i in loose.values():
			var word := cell.z*dz+cell.y*2+cell.x/WORD
			_solid[word] &= ~(1<<(cell.x%WORD))
	return extra

func contains(position: Vector3) -> bool:
	if cleared:
		return false
	var p := (position - origin) * INVERSE
	var cell := Vector3i(p.floor())
	if cell.x < 0 or cell.y < 0 or cell.z < 0:
		return false
	if cell.x + 1 >= stride_y or cell.y + 1 >= dimensions.y or cell.z + 1 >= dimensions.z:
		return false
	var i := cell.x + cell.y * stride_y + cell.z * stride_z
	var r := p - Vector3(cell)
	var low := lerpf(lerpf(values[i], values[i + 1], r.x),
		lerpf(values[i + stride_y], values[i + stride_y + 1], r.x), r.y)
	i += stride_z
	var high := lerpf(lerpf(values[i], values[i + 1], r.x),
		lerpf(values[i + stride_y], values[i + stride_y + 1], r.x), r.y)
	if lerpf(low, high, r.z) < .5:
		return false
	if _solid.is_empty():
		return true
	# У рыхлой крупинки ни одна из восьми соседних ячеек не содержит
	# твёрдой точки. Интерполяция самой массы здесь вводила бы в заблуждение.
	var first := cell.y*2+cell.z*dimensions.y*2
	for x in range(cell.x,cell.x+2):
		var word := first+x/WORD
		var next := word+dimensions.y*2
		if (_solid[word]|_solid[word+2]|_solid[next]|_solid[next+2]) & (1<<(x%WORD)):
			return true
	return false

# Предел в строках сетки. Пока участок ограждён, инструмент буквально
# заканчивается у границы. Лёд за ней виден, входит в массу и коллизию.
# В старой выемке нос мог быть открыт. В этом случае оставляем только
# край первого уцелевшего среза. Повторно лёд на вагоне не создаётся.
func guard_plane(stop: float) -> int:
	if cleared or not is_finite(stop): return 0
	var edge:=clampi(ceili((stop-origin.z)*INVERSE),1,dimensions.z-2)
	var stride:=2*dimensions.y
	var cursor:=0
	while cursor<signs.size() and signs[cursor]==0: cursor+=1
	if cursor==signs.size():
		if loose.is_empty():return 0
		return maxi(edge,loose[loose.keys().min()].z+1)
	return maxi(edge,cursor/stride+1)

func open_cell(first:int)->int:
	var cursor:=first*2*dimensions.y
	while cursor<signs.size() and signs[cursor]==0:cursor+=1
	return cursor

func next_target(first:int=0) -> Vector3:
	if cleared:
		return Vector3.ZERO
	if first>0:
		var at:=open_cell(first)
		if at==signs.size():
			for item in loose.values():
				if item.z>=first:return origin+Vector3(item)*STEP
			return Vector3.ZERO
		var cell:=Vector3i((at&1)*WORD+roundi(log(signs[at] & -signs[at])*LOG2),(at>>1)%dimensions.y,(at>>1)/dimensions.y)
		return origin+Vector3(cell)*STEP
	while _cursor < signs.size() and signs[_cursor] == 0:
		_cursor += 1
	if _cursor == signs.size():
		if not loose.is_empty():
			return origin + Vector3(loose[loose.keys().min()])*STEP
		return Vector3.ZERO
	var word := signs[_cursor]
	var x := (_cursor & 1) * WORD + roundi(log(word & -word) * LOG2)
	var y := (_cursor >> 1) % dimensions.y
	var z := (_cursor >> 1) / dimensions.y
	return origin + Vector3(x, y, z) * STEP

## Subtract a rounded brush from the field. The same candidate repeated at the
## same position yields exactly zero. The compact support extends by half a cell.
func cut(position: Vector3, radii: Vector3, capacity: float,
		direction: Vector3 = Vector3.RIGHT,first:int=0) -> float:
	return _subtract(position, radii, capacity, direction, true, false, first)

func _subtract(position: Vector3, radii: Vector3, capacity: float,
		direction: Vector3, accelerated: bool, widened: bool = false, first:int=0) -> float:
	if cleared or capacity <= 0.0 or radii[radii.min_axis_index()] <= 0.0:
		return 0.0
	var center := (position - origin) * INVERSE
	var axes := radii * INVERSE
	var min_radius := axes[axes.min_axis_index()]
	# Rotate the ellipsoid as a quadratic form. Completing the square in X
	# gives a contiguous interval on each (Y,Z) row even for oblique drills.
	var extent_axes := axes
	var inv := Vector3.ONE / (axes * axes)
	var qxx := inv.x
	var qyy := inv.y
	var qzz := inv.z
	var qxy := 0.0
	var qyz := 0.0
	var qxz := 0.0
	if not direction.is_zero_approx() and (direction.y != 0.0 or direction.z != 0.0):
		var forward := direction.normalized()
		var vertical := Vector3.UP.slide(forward)
		if vertical.length_squared() < 0.00001:
			vertical = Vector3.RIGHT.slide(forward)
		vertical = vertical.normalized()
		var lateral := forward.cross(vertical)
		var basis := Basis(forward, vertical, lateral)
		var form := basis * Basis.from_scale(inv) * basis.transposed()
		var metric := basis.transposed()
		extent_axes = Vector3((metric.x * axes).length(), (metric.y * axes).length(), (metric.z * axes).length())
		qxx = form.x.x
		qxy = form.x.y / qxx
		qxz = form.x.z / qxx
		qyy = form.y.y - form.x.y * qxy
		qzz = form.z.z - form.x.z * qxz
		qyz = 2.0 * (form.y.z - form.x.z * qxy)
	var half_x := 1.0 / sqrt(qxx)
	var extent := extent_axes * (1.0 + 0.5 / min_radius)
	var start := Vector3i((center - extent).ceil()).max(Vector3i.ONE)
	if first>0: start.z=maxi(start.z,first)
	var end := Vector3i((center + extent).floor()).min(dimensions - Vector3i.ONE * 2)
	var size := end - start + Vector3i.ONE
	if size.x <= 0 or size.y <= 0 or size.z <= 0:
		return 0.0
	var prior := signs.duplicate()
	if intact.is_empty():
		intact = prior
	var budget := capacity / SAMPLE_MASS
	var sample_count := size.x * size.y * size.z
	var can_overflow := capacity < left_kg and sample_count > budget
	# При проходе комбайна соседние ковши часто перекрываются почти
	# целиком. В каждой строке запоминаем один уже опустошённый интервал.
	# Биты 0..7 и 8..15 содержат его начало и исключённую правую границу.
	var skip_empty := sample_count > 18000 and (not can_overflow or not _empty_spans.is_empty())
	if skip_empty and _empty_spans.is_empty():
		_empty_spans.resize(dimensions.z*dimensions.y)
	var inner_radius := 0.0 if can_overflow else min_radius
	var outer_radius := min_radius
	var estimated := accelerated and can_overflow and sample_count > 18000
	var backup_values := PackedFloat32Array()
	if estimated:
		# Sparse quadrature only narrows the search. If the true answer lies
		# outside the bracket, discard the speculative writes and solve exactly.
		var estimate := _bracket(center, start, end, budget, min_radius, qxx, qyy, qzz, qxy, qxz, qyz)
		# У крупного ковша больше опорных точек. При малом лимите выборка
		# редка, поэтому оставляем бóльшую погрешность в обе стороны.
		var margin := 5. if widened else clampf(108.0 / sqrt(budget), .64, 3.65)
		inner_radius = maxf(0.0, estimate - margin)
		outer_radius = minf(min_radius, estimate + margin)
		if inner_radius > 0.5:
			backup_values = values.duplicate()
		extent = extent_axes * ((outer_radius + 0.5) / min_radius)
		start = Vector3i((center - extent).ceil()).max(start)
		end = Vector3i((center + extent).floor()).min(end)
	var ids := PackedInt32Array()
	var losses := PackedFloat64Array()
	var starts := PackedFloat64Array()
	var interior := 0.0
	var shell := 0.0
	var max_d2 := ((outer_radius + 0.5) / min_radius) ** 2
	var full_d2 := (maxf(0.0, inner_radius - 0.5) / min_radius) ** 2
	for z in range(start.z, end.z + 1):
		var dz := z - center.z
		var z2 := dz * dz * qzz
		for y in range(start.y, end.y + 1):
			var dy := y - center.y
			var yz2 := dy * dy * qyy + z2 + qyz * dy * dz
			if yz2 >= max_d2:
				continue
			var row := y * stride_y + z * stride_z
			var mark := (y + z * dimensions.y) * 2
			var low := signs[mark]
			var high := signs[mark + 1]
			var middle := center.x - qxy * dy - qxz * dz
			var slice := sqrt(max_d2 - yz2) * half_x
			var xmin := maxi(start.x, ceili(middle - slice))
			var xmax := mini(end.x, floori(middle + slice))
			var empty_begin := 0
			var empty_end := 0
			if skip_empty:
				var run := _empty_spans[mark>>1]
				empty_begin = run & 255
				empty_end = run >> 8
				if xmin >= empty_begin and xmin < empty_end:
					xmin = empty_end
				if xmax >= empty_begin and xmax < empty_end:
					xmax = empty_begin - 1
				if xmin > xmax:
					continue
			var stop := xmax + 1
			var gap := 0
			if yz2 < full_d2:
				var solid := sqrt(full_d2 - yz2) * half_x
				stop = maxi(xmin, ceili(middle - solid))
				var resume := mini(xmax, floori(middle + solid)) + 1
				if resume > stop:
					gap = resume - stop
					var split := stop < empty_end and resume > empty_begin
					for id in range(row + stop, row + (empty_begin if split else resume)):
						interior += values[id]
						values[id] = 0.0
					if split:
						for id in range(row + empty_end, row + resume):
							interior += values[id]
							values[id] = 0.0
					# Пробное списание может быть отменено, его не запоминаем.
					if skip_empty and not can_overflow:
						if stop <= empty_end and resume >= empty_begin:
							_empty_spans[mark>>1] = mini(stop,empty_begin) | (maxi(resume,empty_end)<<8)
						elif gap > empty_end - empty_begin:
							_empty_spans[mark>>1] = stop | (resume<<8)
					low &= ~((1 << mini(WORD, resume)) - (1 << mini(WORD, stop)))
					high &= ~((1 << maxi(0, resume - WORD)) - (1 << maxi(0, stop - WORD)))
			for k in range(xmin, xmax + 1 - gap):
				var x := k if k < stop else k + gap
				var i := row + x
				var before := values[i]
				if before <= 0.0:
					continue
				var dx := x - middle
				var dist := sqrt(maxf(0.0, dx * dx * qxx + yz2)) * min_radius
				var after := maxf(0.0, 0.5 + dist - outer_radius)
				if before - after < 0.00000008 and (after > .0 or not loose.has(i)):
					continue
				shell += before - after
				if can_overflow:
					ids.append(i)
					losses.append(before - after)
					starts.append(maxf(0.0, 0.5 + dist - before))
					continue
				values[i] = after
				if values[i] < 0.5:
					if x < WORD:
						low &= ~(1 << x)
					else:
						high &= ~(1 << (x - WORD))
			signs[mark] = low
			signs[mark + 1] = high
	var removed := interior + shell
	if estimated and (interior > budget or (removed < budget and outer_radius < min_radius)):
		if not backup_values.is_empty():
			values = backup_values
			signs = prior.duplicate()
		return _subtract(position, radii, capacity, direction, not widened, true, first)
	if removed <= 0.0:
		return 0.0
	var scale := outer_radius / min_radius
	if can_overflow:
		var cutoff := INF
		if removed > budget:
			cutoff = _clip_radius(starts, losses, min_radius, budget - interior)
			if estimated and cutoff < inner_radius and not backup_values.is_empty():
				values = backup_values
				signs = prior.duplicate()
				return _subtract(position, radii, capacity, direction, not widened, true, first)
			removed = budget
			scale = cutoff / min_radius
		for j in ids.size():
			var loss := clampf(cutoff - starts[j], 0.0, losses[j])
			if loss <= 0.0:
				continue
			var id := ids[j]
			values[id] -= loss
			if values[id] < 0.5:
				var x := id % stride_y
				var mark := (id / stride_y) * 2
				if x < WORD:
					signs[mark] &= ~(1 << x)
				else:
					signs[mark + 1] &= ~(1 << (x - WORD))
	if scale < 1:
		extent = extent_axes * (scale + 0.5 / min_radius)
		start = Vector3i((center - extent).floor()).max(start)
		end = Vector3i((center + extent).ceil()).min(end)
	dirty_center = center
	dirty_extent = extent
	dirty_low = start - Vector3i.ONE
	dirty_high = end + Vector3i.ONE
	dust_changes.clear()
	# Открытая кромка в старой партии может заканчиваться единственной
	# точкой. Если у неё сняли последнего соседа, сразу показываем её
	# как кристалл. Нулевой лимит сохраняет массу за ограждением.
	var editable := dirty_low
	if first > 0 and dirty_low.z < first:
		_collect_dust(prior,dirty_low,Vector3i(dirty_high.x,dirty_high.y,first-1),.0)
		editable.z = first
	removed += _collect_dust(prior,editable,dirty_high,maxf(.0,budget-removed))
	var kg := minf(capacity, minf(left_kg, removed * SAMPLE_MASS))
	left_kg = maxf(0.0, left_kg - kg)
	modified = true
	_snapshot = {}
	if first==0 and (left_kg <= initial_kg * RESIDUE or _no_surface()):
		cleared = true
		left_kg = 0.0
		values.clear()
		signs.clear()
		loose.clear()
		_solid = PackedInt64Array()
		intact = PackedInt64Array()
		_empty_spans.clear()
	return kg

## Approximate the capacity radius with a phase-shifted one-in-four sample
## on each axis. This runs only for very large, potentially clipped strokes.
func _bracket(center: Vector3, start: Vector3i, end: Vector3i,
		budget: float, radius: float, qxx: float, qyy: float, qzz: float,
		qxy: float, qxz: float, qyz: float) -> float:
	var hist := PackedFloat64Array()
	hist.resize(ceili(radius) + 1)
	var depth := (1.0 + 0.5 / radius) ** 2
	var half_x := 1.0 / sqrt(qxx)
	for z in range(start.z + 1, end.z + 1, 4):
		var dz := z - center.z
		var z2 := dz * dz * qzz
		for y in range(start.y + ((z >> 2) & 3), end.y + 1, 4):
			var dy := y - center.y
			var yz2 := dy * dy * qyy + z2 + qyz * dy * dz
			if yz2 >= depth:
				continue
			var row := y * stride_y + z * stride_z
			var middle := center.x - qxy * dy - qxz * dz
			var slice := sqrt(depth - yz2) * half_x
			var xmin := maxi(start.x, ceili(middle - slice))
			var xmax := mini(end.x, floori(middle + slice))
			var offset := ((y >> 2) + (z >> 3) - xmin) & 3
			for x in range(xmin + offset, xmax + 1, 4):
				var sample := values[row + x]
				if sample <= 0.0:
					continue
				var dx := x - middle
				var dist := sqrt(maxf(0.0,dx * dx * qxx + yz2)) * radius
				hist[floori(dist)] += sample
	var target := budget / 64.0
	for i in hist.size():
		if hist[i] >= target:
			return minf(radius, i + target / hist[i])
		target -= hist[i]
	return radius

## Each sample contributes a ramp from zero to loss at its brush entry radius.
## Bucket by unit cell. Only samples in the one boundary bucket need root finding.
func _clip_radius(starts: PackedFloat64Array, losses: PackedFloat64Array,
		radius: float, budget: float) -> float:
	var buckets := PackedFloat64Array()
	buckets.resize(ceili(radius) + 3)
	for j in starts.size():
		var a := starts[j]
		var bin := floori(a)
		var first := minf(losses[j], bin + 1.0 - a)
		buckets[bin] += first
		buckets[bin + 1] += losses[j] - first
	var bin := 0
	while bin < buckets.size() - 1 and budget > buckets[bin]:
		budget -= buckets[bin]
		bin += 1
	var begin := PackedFloat64Array()
	var end := PackedFloat64Array()
	for j in starts.size():
		var a := starts[j]
		var b := a + losses[j]
		if a < bin + 1 and b > bin:
			begin.append(maxf(a, bin))
			end.append(minf(b, bin + 1))
	begin.sort()
	end.sort()
	var left := 0
	var right := 0
	var r := float(bin)
	while right < end.size():
		var event := end[right]
		if left < begin.size():
			event = minf(event, begin[left])
		var slope := left - right
		var area := (event - r) * slope
		if slope > 0 and area >= budget:
			return r + budget / slope
		budget -= area
		r = event
		while left < begin.size() and begin[left] == event:
			left += 1
		while right < end.size() and end[right] == event:
			right += 1
	return r

func _no_surface() -> bool:
	while _cursor < signs.size() and signs[_cursor] == 0:
		_cursor += 1
	return _cursor == signs.size() and loose.is_empty()

## Workers read an immutable snapshot, leaving the live density editable.
func mesh_copy() -> RefCounted:
	var view = get_script().new()
	view.origin = origin
	view.dimensions = dimensions
	view.stride_y = stride_y
	view.stride_z = stride_z
	view.values = values.duplicate()
	view.signs = signs.duplicate()
	view._solid = _solid
	view.loose = loose.duplicate()
	view.intact = intact
	return view
