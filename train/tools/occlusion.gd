extends RefCounted

## Рассеянная тень от соседних деталей. Запуск только при запекании шаблонов.
## Результат в UV2.x, без текстур, теневых карт и затрат на трассировку в игре.
static func bake(mesh: ArrayMesh, samples := 12, radius := 0.29, neighbours:=[], bias:=.0075) -> ArrayMesh:
	var result := ArrayMesh.new()
	var arrays := mesh.surface_get_arrays(0)
	var positions: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var packed := PackedVector2Array()
	if arrays[Mesh.ARRAY_TEX_UV2]:
		packed = arrays[Mesh.ARRAY_TEX_UV2]
	else:
		packed.resize(positions.size())
	var hemi := PackedVector3Array()
	for i in samples:
		var r := sqrt((i + 0.5) / samples)
		var phi := i * 2.39996323
		hemi.append(Vector3(r * cos(phi), r * sin(phi), sqrt(1.0 - r * r)))
	# В задаче участвует лишь непрозрачный пакет.
	var raw := ArrayMesh.new()
	raw.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	for other:ArrayMesh in neighbours:
		raw.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,other.surface_get_arrays(0))
	var space := raw.generate_triangle_mesh()
	for i in positions.size():
		var n := normals[i]
		var p := positions[i] + n * bias
		var b1 := n.cross(Vector3.UP if absf(n.y) < 0.91 else Vector3.RIGHT).normalized()
		var b2 := n.cross(b1)
		var frame := Basis(b1, b2, n)
		var shade := 0.0
		for dir in hemi:
			var hit := space.intersect_segment(p, p + frame * (dir * radius))
			if not hit.is_empty():
				var dist := p.distance_to(hit.position)
				shade += sqrt(maxf(0, 1.0 - dist / radius))
		packed[i] = Vector2(snappedf(shade / samples, 1.0 / 64), packed[i].y)
	arrays[Mesh.ARRAY_TEX_UV2] = packed
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	for i in range(1, mesh.get_surface_count()):
		result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, mesh.surface_get_arrays(i))
	for key in mesh.get_meta_list():
		result.set_meta(key, mesh.get_meta(key))
	return result
