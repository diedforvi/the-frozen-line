extends SceneTree
## Проверка размещения, свободного коридора и повторного вызова декоратора.
const Landscape = preload("res://world/landscape.gd")
const Decor = preload("res://landmarks/decor.gd")
const Kit = preload("res://landmarks/kit.gd")

func _init() -> void:
	exercise.call_deferred()

func exercise() -> void:
	var land := Landscape.new()
	root.add_child(land)
	var kit := Decor.new()
	var counts := {}
	var obstacles := 0
	var min_edge := INF
	var total_usec := 0
	var maximum := 0
	var total_meshes := 0
	var errors := 0
	for key in range(-1,167):
		land._spawn(key)
		var parent: Node3D = land.chunks[key]
		# В реальной сцене декоратор уже вызван в _spawn. Для замера
		# повторяем создание в тех же условиях с пустой группой.
		var auto_decor := parent.get_node_or_null("Ориентиры")
		if auto_decor:
			auto_decor.free()
		var t := Time.get_ticks_usec()
		kit.dress(parent,key)
		total_usec += Time.get_ticks_usec()-t
		var n := parent.get_child_count()
		kit.dress(parent,key)
		if n != parent.get_child_count():
			errors += 1
			push_error("Повторное добавление секции " + str(key))
		var group := parent.get_node("Ориентиры")
		var draws := 0
		for child in group.get_children():
			if child is StaticBody3D:
				for owner in child.get_shape_owners():
					var tr: Transform3D = child.shape_owner_get_transform(owner)
					var shape: BoxShape3D = child.shape_owner_get_shape(owner,0)
					var edge := absf(tr.origin.x) - (absf(tr.basis.x.x)*shape.size.x+absf(tr.basis.z.x)*shape.size.z)*.5
					if tr.origin.y-.5*shape.size.y<4.2:
						min_edge = minf(min_edge,edge)
						if edge < 11.95:
							errors += 1
							push_error("Пересечение коридора на участке " + str(key))
					obstacles += 1
			else:
				var mesh: ArrayMesh = child.mesh if child is MeshInstance3D else child.multimesh.mesh
				var amount: int = 1 if child is MeshInstance3D else child.multimesh.instance_count
				for id in Kit._cache:
					if Kit._cache[id] == mesh:
						counts[id] = counts.get(id,0)+amount
				draws += mesh.get_surface_count()
				total_meshes += 1
				for part in child.get_children():
					if part is MeshInstance3D:
						draws += part.mesh.get_surface_count()
						total_meshes += 1
		maximum = maxi(maximum,draws)
		land.chunks.erase(key)
		parent.free()
		if key%12 == 0:
			await process_frame
	for id in Kit.TYPES:
		if not counts.has(id):
			errors += 1
			push_error("Нет ни одного объекта " + id)
	print("Количество моделей ",counts)
	print("Коллизий ",obstacles,". Минимальный отступ от центра пути %.3f м" % min_edge)
	print("Сеток ",total_meshes,". Пик поверхностей на участок ",maximum)
	print("Время вызова dress в среднем %.3f мс" % (total_usec*.001/168.))
	print("Ошибок ",errors)
	land.queue_free()
	await process_frame
	quit(1 if errors else 0)
