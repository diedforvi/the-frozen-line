extends SceneTree
## Измеряет стоимость точной формы и повторной установки её ресурсов.
const Ice = preload("res://ice/ice.gd")
const Builder = preload("res://ice/build.gd")

func _init() -> void:
	exercise.call_deferred()

func exercise() -> void:
	var model := Ice.new()
	root.add_child(model)
	model.setup(282,2,3.,{},false)
	var job := Builder.new(282,3.,{},model._span)
	job.prepare_sync()
	var resources := {}
	for mode in ["Trimesh","Faces","Reuse"]:
		var group := Node3D.new()
		root.add_child(group)
		var surface_ms := 0.
		var physics_ms := 0.
		var attach_ms := 0.
		var begin := Time.get_ticks_usec()
		for item in job.meshes:
			var start := Time.get_ticks_usec()
			var mesh: ArrayMesh
			var shape: ConcavePolygonShape3D
			if mode == "Reuse":
				mesh = resources[item[0]][0]
				shape = resources[item[0]][1]
			else:
				mesh = ArrayMesh.new()
				mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,item[1])
				surface_ms += (Time.get_ticks_usec()-start)*.001
				start = Time.get_ticks_usec()
				if mode == "Trimesh":
					shape = mesh.create_trimesh_shape()
				else:
					shape = ConcavePolygonShape3D.new()
					shape.set_faces(item[2])
					resources[item[0]] = [mesh,shape]
				physics_ms += (Time.get_ticks_usec()-start)*.001
				start = Time.get_ticks_usec()
			var body := StaticBody3D.new()
			body.set_meta("ice_id",282)
			body.collision_layer = 0
			body.collision_mask = 0
			body.visible = false
			var surface := MeshInstance3D.new()
			surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			surface.material_override = model._material()
			surface.mesh = mesh
			body.add_child(surface)
			var collision := CollisionShape3D.new()
			collision.shape = shape
			body.add_child(collision)
			group.add_child(body)
			attach_ms += (Time.get_ticks_usec()-start)*.001
		print("%s · сетка %.3f, форма %.3f, регистрация %.3f, всего %.3f мс" %
			[mode,surface_ms,physics_ms,attach_ms,(Time.get_ticks_usec()-begin)*.001])
		group.queue_free()
		await process_frame
	model.queue_free()
	await process_frame
	quit()
