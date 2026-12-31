extends RefCounted
## Dual grid extraction. Every active cell places one vertex at the mean
## intersection of the level set and the twelve cell edges. Crossing sample
## edges connect four such vertices. A one-cell halo stitches adjacent chunks.

const IceField = preload("res://ice/field.gd")
const WORD = IceField.WORD
const LOG2 = IceField.LOG2
# У последнего занятого узла заполнение может быть сколь угодно близко
# к 0,5. Без отступа восемь вершин сходятся в одну точку, и Jolt теряет
# все грани блока. Вершина остаётся в своей ячейке с запасом 0,81 мм.
# Сетку и физику ограничиваем одинаково. Расчёт массы от этого не зависит.
const CELL_MIN := Vector3.ONE / 192.
const CELL_MAX := Vector3.ONE - CELL_MIN
const PAIR_COUNT := [0,1,1,2]

static func extract(field: IceField, block: Vector3i, span: Vector3i) -> Array:
	var lowest := block * span
	var highest := (lowest + span).min(field.dimensions - Vector3i.ONE)
	return extract_region(field, lowest, highest)

## Extracting a subregion uses the same ownership and halo as a drawn chunk.
static func extract_region(field: IceField, lowest: Vector3i, highest: Vector3i, renderable: bool = true) -> Array:
	var origin := field.origin
	var step := field.mesh_step
	var dy := field.stride_y
	var dz := field.stride_z
	var samples := field.values
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var breakage := PackedVector2Array()
	var triangles := PackedInt32Array()
	var links := PackedInt32Array()
	var min_halo := (lowest - Vector3i.ONE).max(Vector3i.ZERO)
	var size := highest - min_halo
	if size.x <= 0 or size.y <= 0 or size.z <= 0:
		return []
	var bdy := size.x
	var bdz := size.x * size.y
	links.resize(bdz * size.z)
	var signs := field.solid_words()
	var intact := field.intact
	var has_breakage := renderable and not intact.is_empty()
	var mask_z := field.dimensions.y * 2
	var region := (1 << size.x) - 1
	var begin := min_halo.x
	var offset := maxi(WORD - begin, 0)
	var shift := maxi(begin - WORD, 0)
	var index := 0
	for z in range(min_halo.z, highest.z):
		for y in range(min_halo.y, highest.y):
			var row := z * dz + y * dy
			var mark := z * mask_z + y * 2
			var occupied := signs[mark] | signs[mark + 2] | signs[mark + mask_z] | signs[mark + mask_z + 2]
			var filled := signs[mark] & signs[mark + 2] & signs[mark + mask_z] & signs[mark + mask_z + 2]
			if begin + size.x >= WORD:
				var hi_occupied := signs[mark+1] | signs[mark+3] | signs[mark+mask_z+1] | signs[mark+mask_z+3]
				var hi_filled := signs[mark+1] & signs[mark+3] & signs[mark+mask_z+1] & signs[mark+mask_z+3]
				occupied = (occupied >> mini(begin, WORD)) | ((hi_occupied >> shift) << offset)
				filled = (filled >> mini(begin, WORD)) | ((hi_filled >> shift) << offset)
			else:
				occupied >>= begin
				filled >>= begin
			var active := (occupied | (occupied >> 1)) & ~(filled & (filled >> 1)) & region
			var base := index
			index += size.x
			# Восемь углов активной ячейки дают два независимых признака.
			# R — доля нового скола. G — поверхность целиком под старой коркой.
			# Обе стороны шва вычисляют их по одним и тем же точкам поля.
			var cut := 0
			var core := 0
			if has_breakage and active!=0:
				cut = _removed(intact,signs,mark,mask_z) >> mini(begin,WORD)
				if begin+size.x>=WORD:
					cut |= (_removed(intact,signs,mark+1,mask_z)>>shift)<<offset
				cut |= cut>>1
				if cut&active:
					core = _filled(intact,mark,mask_z) >> mini(begin,WORD)
					if begin+size.x>=WORD:
						core |= (_filled(intact,mark+1,mask_z)>>shift)<<offset
					core &= core>>1
			while active != 0:
				var bit := active & -active
				active ^= bit
				var dx := roundi(log(bit) * LOG2)
				var at := base + dx
				var x := begin + dx
				var i := row + x
				var a := samples[i]
				var b := samples[i + 1]
				var c := samples[i + dy]
				var d := samples[i + dy + 1]
				var e := samples[i + dz]
				var f := samples[i + dz + 1]
				var g := samples[i + dz + dy]
				var h := samples[i + dz + dy + 1]
				var sa := a >= 0.5
				var sb := b >= 0.5
				var sc := c >= 0.5
				var sd := d >= 0.5
				var se := e >= 0.5
				var sf := f >= 0.5
				var sg := g >= 0.5
				var sh := h >= 0.5
				var sum := Vector3.ZERO
				var count := 0
				# X edges
				if sa != sb:
					sum.x += (0.5 - a) / (b - a)
					count += 1
				if sc != sd:
					sum += Vector3((0.5 - c) / (d - c), 1.0, 0.0)
					count += 1
				if se != sf:
					sum += Vector3((0.5 - e) / (f - e), 0.0, 1.0)
					count += 1
				if sg != sh:
					sum += Vector3((0.5 - g) / (h - g), 1.0, 1.0)
					count += 1
				# Y edges
				if sa != sc:
					sum.y += (0.5 - a) / (c - a)
					count += 1
				if sb != sd:
					sum += Vector3(1.0, (0.5 - b) / (d - b), 0.0)
					count += 1
				if se != sg:
					sum += Vector3(0.0, (0.5 - e) / (g - e), 1.0)
					count += 1
				if sf != sh:
					sum += Vector3(1.0, (0.5 - f) / (h - f), 1.0)
					count += 1
				# Z edges
				if sa != se:
					sum.z += (0.5 - a) / (e - a)
					count += 1
				if sb != sf:
					sum += Vector3(1.0, 0.0, (0.5 - b) / (f - b))
					count += 1
				if sc != sg:
					sum += Vector3(0.0, 1.0, (0.5 - c) / (g - c))
					count += 1
				if sd != sh:
					sum += Vector3(1.0, 1.0, (0.5 - d) / (h - d))
					count += 1
				var id := vertices.size()
				links[at] = id
				var vertex := Vector3(x, y, z) + (sum / count).clamp(CELL_MIN,CELL_MAX)
				vertices.append(origin + vertex * step)
				if cut&bit:
					# На блоках вне выемок дополнительный буфер не создаётся.
					if breakage.is_empty():
						breakage.resize(id)
					if core&bit:
						breakage.append(Vector2.ONE)
					else:
						var solid := int(sa)+int(sb)+int(sc)+int(sd)+int(se)+int(sf)+int(sg)+int(sh)
						var was := _corners(intact,mark,mask_z,x)
						breakage.append(Vector2(float(was-solid)/float(8-solid),.0))
				elif has_breakage and not breakage.is_empty():
					breakage.append(Vector2.ZERO)
				if renderable:
					var grad := Vector3(a + c + e + g - b - d - f - h,
						a + b + e + f - c - d - g - h, a + b + c + d - e - f - g - h)
					normals.append(grad.normalized() if grad.length_squared() > 0.000001 else Vector3.UP)
				if x < lowest.x or y < lowest.y or z < lowest.z:
					continue
				if sa != sb:
					_quad(triangles, id, links[at - bdy], links[at - bdy - bdz], links[at - bdz], sa)
				if sa != sc:
					_quad(triangles, id, links[at - bdz], links[at - bdz - 1], links[at - 1], sa)
				if sa != se:
					_quad(triangles, id, links[at - 1], links[at - 1 - bdy], links[at - bdy], sa)
	if triangles.is_empty():
		return []
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	if renderable:
		arrays[Mesh.ARRAY_NORMAL] = normals
	if not breakage.is_empty():
		arrays[Mesh.ARRAY_TEX_UV] = breakage
	arrays[Mesh.ARRAY_INDEX] = triangles
	return arrays

static func _removed(initial: PackedInt64Array,now: PackedInt64Array,i: int,dz: int) -> int:
	return (initial[i]^now[i]) | (initial[i+2]^now[i+2]) | (initial[i+dz]^now[i+dz]) | (initial[i+dz+2]^now[i+dz+2])

static func _filled(initial: PackedInt64Array,i: int,dz: int) -> int:
	return initial[i] & initial[i+2] & initial[i+dz] & initial[i+dz+2]

## Когда край выемки пересекает старую поверхность, белые осколки
## покрывают лишь часть ячейки. Доля нужна только в узкой зоне стыка.
static func _corners(rows: PackedInt64Array,i: int,dz: int,x: int) -> int:
	var offset := x%WORD
	i += x/WORD
	var top := rows[i]>>offset
	var bottom := rows[i+2]>>offset
	var far_top := rows[i+dz]>>offset
	var far_bottom := rows[i+dz+2]>>offset
	if offset==WORD-1:
		top |= rows[i+1]<<1
		bottom |= rows[i+3]<<1
		far_top |= rows[i+dz+1]<<1
		far_bottom |= rows[i+dz+3]<<1
	return PAIR_COUNT[top&3]+PAIR_COUNT[bottom&3]+PAIR_COUNT[far_top&3]+PAIR_COUNT[far_bottom&3]

static func _quad(indices: PackedInt32Array, a: int, b: int, c: int, d: int, outward: bool) -> void:
	if outward:
		var temp := b
		b = d
		d = temp
	indices.append(a)
	indices.append(b)
	indices.append(c)
	indices.append(a)
	indices.append(c)
	indices.append(d)
