extends SceneTree
const IceField = preload("res://ice/field.gd")
const Surface = preload("res://ice/surface.gd")
const Builder = preload("res://ice/build.gd")

func _init() -> void:
	for thickness in [0.35, 1.5, 3.0]:
		var f := IceField.new()
		f.setup(0, thickness, {})
		for span in [Vector3i(16,16,16), Vector3i(20,20,20), Vector3i(24,24,24), Vector3i(30,30,30)]:
			var tick := Time.get_ticks_usec()
			var count := 0
			var triangles := 0
			var max_ms := 0.0
			var nonempty := 0
			var mesh_ms := 0.0
			var dims: Vector3i = (f.dimensions - Vector3i.ONE * 2) / span + Vector3i.ONE
			for z in dims.z:
				for y in dims.y:
					for x in dims.x:
						var tick2 := Time.get_ticks_usec()
						var arrays := Surface.extract(f, Vector3i(x, y, z), span)
						if arrays.size() > 0:
							var tick3 := Time.get_ticks_usec()
							var mesh := ArrayMesh.new()
							mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
							var collider := ConcavePolygonShape3D.new()
							collider.set_faces(Builder.faces_for(arrays))
							assert(collider != null)
							nonempty += 1
							triangles += arrays[Mesh.ARRAY_INDEX].size() / 3
							mesh_ms += (Time.get_ticks_usec() - tick3) / 1000.0
						count += 1
						max_ms = maxf(max_ms, (Time.get_ticks_usec() - tick2) / 1000.0)
			print(thickness, " span ", span.x, " n=", nonempty, "/", count, " tris=", triangles, ", ", (Time.get_ticks_usec() - tick) / 1000.0, "ms, max chunk ", max_ms, "ms, mesh ", mesh_ms)
	print("mesh_test success")
	quit()
