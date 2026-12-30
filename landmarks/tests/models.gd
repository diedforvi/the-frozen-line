extends SceneTree
const Kit = preload("res://landmarks/kit.gd")
func _init() -> void:
	var total := 0
	var count := 0
	var start := Time.get_ticks_usec()
	for id in Kit.TYPES:
		var initial := Time.get_ticks_usec()
		var mesh := Kit.obtain(id)
		var usec := Time.get_ticks_usec() - initial
		var tris := 0
		for i in mesh.get_surface_count():
			tris += mesh.surface_get_array_index_len(i)/3
		print(id, " ", tris, " треугольников, ",usec*.001," мс, ", mesh.get_aabb())
		var bounds := mesh.get_aabb()
		if tris == 0 or not bounds.has_volume() or not bounds.is_finite() or Kit.obtain(id) != mesh:
			push_error("Некорректная геометрия " + id)
			quit(1)
			return
		total += tris
		count += 1
	print(count," моделей, ",total, " треугольников, ",(Time.get_ticks_usec()-start)*.001," мс")
	quit()
