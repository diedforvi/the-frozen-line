extends SceneTree
## Та же фигурка, что в альбоме. Центр опоры переносится в ноль,
## чтобы поворот сохранил положение на подоконнике.
func _initialize()->void:
	var model:=preload("res://train/tools/relics/first.gd").new()
	model.fox()
	var mesh:=model.mesh()
	var st:=SurfaceTool.new()
	var a:=mesh.get_aabb()
	var scale_factor:=.365/a.size.y
	var center:=Vector3(.015,a.position.y,.028)
	st.append_from(mesh,0,Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*scale_factor),-center*scale_factor))
	st.index()
	var mat:=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.vertex_color_is_srgb=true
	mat.roughness=.287
	mat.metallic=.063
	st.set_material(mat)
	var result:=st.commit()
	var error:=ResourceSaver.save(result,"res://station/models/fox.res",ResourceSaver.FLAG_COMPRESS)
	print(result.get_aabb(),"   ",result.get_surface_count()," поверхность, ",result.surface_get_array_len(0)," вершин")
	quit(error)
