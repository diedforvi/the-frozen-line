extends SceneTree
## Проверка крепления, заполнения и привода. В графическом режиме готовит
## ракурсы в каталоге тестовых данных. Аргумент icon записывает миниатюру.
const Swift=preload("res://works/swift.gd")
const DIR="user://swift_review/"
var failures:=0
var graphical:=false

func _initialize() -> void:
	graphical=DisplayServer.get_name()!="headless"
	if graphical:
		root.unfocusable=true
		root.mouse_passthrough=true
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true)
	call_deferred("_start")

func _require(pass_check:bool,label:String) -> void:
	if not pass_check:
		printerr("Ошибка ",label)
		failures+=1

func _start() -> void:
	var model:=Swift.new()
	model.setup()
	model.setup()
	var dims:=model.size_box()
	var box:=model._hull.mesh.get_aabb().merge(model._glass.mesh.get_aabb())
	var expected:=AABB(Vector3(-dims.x*.5,0.,-dims.z*.5),dims).grow(.001)
	_require(model.get_child_count()==2,"повторная сборка")
	_require(expected.encloses(box),"выход за габариты")
	_require(absf(box.position.y)<.003,"опора у нижней грани")
	print("Стриж ",box," вершин ",model._hull.mesh.surface_get_array_len(0))
	var other:=Swift.new()
	other.setup()
	for i in 120: model.tick(1./60.,true,1.31)
	_require(model._coating.get_shader_parameter("supply")==1.,"полный ящик")
	_require(model._coating.get_shader_parameter("running")>.99,"разгон")
	_require(other._coating.get_shader_parameter("supply")==0.,"независимость заполнения")
	_require(other._hull.mesh==model._hull.mesh,"общая сетка")
	for i in 120: model.tick(1./60.,false,-1.)
	_require(model._coating.get_shader_parameter("supply")==0.,"пустой ящик")
	_require(model._coating.get_shader_parameter("running")<.01,"торможение")
	other.free()
	if graphical: await _render(model)
	else: model.free()
	print("Стриж · ошибок ",failures)
	quit(failures)

func _render(unit) -> void:
	var dir:=ProjectSettings.globalize_path(DIR)
	DirAccess.make_dir_recursive_absolute(dir)
	print("Снимки ",dir)
	var vp:=SubViewport.new()
	vp.size=Vector2i(1496,1000)
	vp.own_world_3d=true
	vp.transparent_bg=true
	vp.msaa_3d=Viewport.MSAA_4X
	vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var camera:=Camera3D.new()
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=.77
	camera.position=Vector3.BACK*6.
	camera.far=16.
	vp.add_child(camera)
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color(0.,0.,0.,0.)
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("#efefff")
	env.ambient_light_energy=.54
	camera.environment=env
	var sun:=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-38.,-28.,0.)
	sun.light_color=Color("#fff2dd")
	sun.light_energy=.94
	vp.add_child(sun)
	var back:=DirectionalLight3D.new()
	back.rotation_degrees=Vector3(-32.,131.,0.)
	back.light_color=Color("#adedff")
	back.light_energy=.54
	vp.add_child(back)
	var stand:=Node3D.new()
	vp.add_child(stand)
	stand.add_child(unit)
	unit.position.y=-.245
	for spec in [["tile",.31,2.77,false,.68],["front",.08,PI,false,.13],
			["loaded",.61,3.8,true,1.],["back",.29,.49,true,.89],["empty",.19,2.08,false,0.]]:
		stand.basis=Basis(Vector3.RIGHT,spec[1])*Basis(Vector3.UP,spec[2])
		unit.setup()
		unit.tick(.39 if spec[3] else 0.,spec[3],spec[4])
		for j in 3: await RenderingServer.frame_post_draw
		var pic:=vp.get_texture().get_image()
		var rect:=pic.get_used_rect()
		_require(rect.size.x>20 and rect.size.y>20,"пустой рендер")
		if rect.size.x<=20: continue
		_require(rect.position.x>0 and rect.end.x<vp.size.x and rect.position.y>0 and rect.end.y<vp.size.y,"кадрирование")
		var out:=pic.get_region(rect)
		out.fix_alpha_edges()
		out.resize(872,roundi(rect.size.y*872./rect.size.x),Image.INTERPOLATE_CUBIC)
		out.save_png(DIR+spec[0]+".png")
		if spec[0]=="tile" and "icon" in OS.get_cmdline_user_args():
			_icon(pic.get_region(rect))
	vp.queue_free()
	await process_frame

func _icon(pic:Image) -> void:
	var dir:="res://ui/tech/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	pic.fix_alpha_edges()
	var ratio:=320./maxf(pic.get_width(),pic.get_height())
	pic.resize(roundi(pic.get_width()*ratio),roundi(pic.get_height()*ratio),Image.INTERPOLATE_LANCZOS)
	_require(pic.save_png(dir+"swift.png")==OK,"запись миниатюры")
