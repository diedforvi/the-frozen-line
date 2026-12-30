extends SceneTree
## Снимает пять настоящих монолитов на прозрачном фоне. Область вывода
## независима от размеров окна, настроек игры и состояния партии.
const Quarry = preload("res://ice/quarry.gd")
const Surface = preload("res://ice/surface.gd")
const STUDIO = preload("res://ice/tests/monolith.gdshader")
const OUTPUT := "res://ui/monoliths/"
const TEST := "res://ice/tests/qa.tmp/monoliths/"
const SIZE := 512
const SPAN := Vector3i(32,32,32)
const VIEWS := [
	Vector3(-.84,.5,-.88),Vector3(-.42,.34,-1.03),Vector3(1.,.32,-.38),
	Vector3(1.,.28,.47),Vector3(-.84,1.42,.68)
]
const TONES := [.72,.18,.39,.91,.05]
var stage := SubViewport.new()
var camera := Camera3D.new()
var samples := PackedVector3Array()

func _init() -> void:
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true)
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_MOUSE_PASSTHROUGH,true)
	bake.call_deferred()

func bake() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("Для рендера требуется графический драйвер")
		quit(2)
		return
	var location := TEST if OS.get_cmdline_user_args().has("preview") else OUTPUT
	if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(location))!=OK:
		printerr("Не удалось создать ",location)
		quit(2)
		return
	stage.size = Vector2i.ONE*SIZE*4
	stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	stage.transparent_bg = true
	stage.gui_disable_input = true
	stage.msaa_3d = Viewport.MSAA_DISABLED
	stage.own_world_3d = true
	root.add_child(stage)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.environment = Environment.new()
	camera.environment.background_mode = Environment.BG_COLOR
	camera.environment.background_color = Color.TRANSPARENT
	stage.add_child(camera)
	camera.current = true
	for y in range(-1,2):
		for x in range(-1,2):
			for z in range(-1,2):
				var v := Vector3(x,y,z)
				if not v.is_zero_approx():
					samples.append(v.normalized())
	for id in Quarry.FORMS.size():
		var model := _place(id)
		for frame in 3:
			await RenderingServer.frame_post_draw
		var picture := stage.get_texture().get_image()
		var rect := picture.get_used_rect()
		if rect.size.x<10 or rect.size.y<10 or rect.position.x<=1 or rect.position.y<=1 \
				or rect.end.x>=picture.get_width()-1 or rect.end.y>=picture.get_height()-1:
			printerr("Пустой или обрезанный кадр ",id," ",rect)
			quit(2)
			return
		# Сглаживание по 16 отсчётам без примеси цвета прозрачного фона.
		picture.fix_alpha_edges()
		picture.shrink_x2()
		picture.shrink_x2()
		var path := location+str(id)+".png"
		if picture.save_png(path)!=OK:
			printerr("Не удалось сохранить ",path)
			quit(2)
			return
		print(Quarry.FORMS[id]," ",picture.get_size()," ",picture.get_used_rect())
		model.free()
	stage.queue_free()
	await process_frame
	quit()

func _place(id: int) -> MeshInstance3D:
	var field := Quarry.new()
	field.setup(id,Quarry.DEPTH,{},Callable(),true)
	var mesh := ArrayMesh.new()
	var grid := (field.dimensions-Vector3i.ONE*2)/SPAN+Vector3i.ONE
	var eye: Vector3 = VIEWS[id].normalized()
	var right := Vector3.UP.cross(eye).normalized()
	var up := eye.cross(right)
	var lo := Vector2(INF,INF)
	var hi := -lo
	for z in grid.z:
		for y in grid.y:
			for x in grid.x:
				var arrays := Surface.extract(field,Vector3i(x,y,z),SPAN)
				if arrays.is_empty():
					continue
				var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
				var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
				var light := PackedColorArray()
				for i in points.size():
					var p := points[i]
					var q := Vector2(p.dot(right),p.dot(up))
					lo = lo.min(q)
					hi = hi.max(q)
					light.append(Color(_sky(field,p,normals[i]),0.,0.))
				arrays[Mesh.ARRAY_COLOR] = light
				mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var center := (lo+hi)*.5
	var target := center.x*right+center.y*up
	camera.look_at_from_position(target+eye*32.,target)
	camera.size = maxf(hi.x-lo.x,hi.y-lo.y)*1.054
	var material := ShaderMaterial.new()
	material.shader = STUDIO
	material.set_shader_parameter("height",mesh.get_aabb().end.y)
	material.set_shader_parameter("hue",TONES[id])
	material.set_shader_parameter("eye",eye)
	material.set_shader_parameter("key",(eye*.64+up*.77-right*.91).normalized())
	material.set_shader_parameter("fill",(right+up*.41-eye*.2).normalized())
	var model := MeshInstance3D.new()
	model.mesh = mesh
	model.material_override = material
	stage.add_child(model)
	return model

## У грота и колодца часть неба скрыта ледяными стенами. При выпечке
## проверяем 26 направлений с несколькими отсчётами по реальной плотности.
func _sky(field: Quarry, p: Vector3, n: Vector3) -> float:
	var start := (p-field.origin)/field.STEP+n*.65
	var weights := 0.
	var occluded := 0.
	for d in samples:
		var angle := n.dot(d)
		if angle<.075:
			continue
		var w := angle*(1.+d.y*.76)
		weights += w
		for j in 5:
			var q := Vector3i((start+d*(3<<j)).round())
			if q.x<0 or q.y<0 or q.z<0 or q.x>=field.stride_y or q.y>=field.dimensions.y or q.z>=field.dimensions.z:
				break
			if field.values[q.x+q.y*field.stride_y+q.z*field.stride_z]>=.5:
				occluded += w*(1.-.08*j)
				break
	return clampf(1.-1.94*occluded/weights,0.,1.)
