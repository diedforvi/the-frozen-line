extends SceneTree
# Один ракурс, высота камеры и освещение для сравнения всех вариантов цеха.
const Machine=preload("res://works/machine.gd")
const Atmosphere=preload("res://world/atmosphere.gd")
const HOME="user://works_review/"
const KINDS=[0,1,3,4,5]
var stage:=Node3D.new()
var checks:=0
var failures:=0
var flags:PackedStringArray

func _initialize() -> void:
	if DisplayServer.get_name()!="headless":
		root.unfocusable=true
		root.mouse_passthrough=true
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true)
	flags=OS.get_cmdline_user_args()
	call_deferred("_start")

func _require(test:bool,reason:String) -> void:
	checks+=1
	if not test:
		failures+=1
		if failures<=14: printerr("Ошибка · ",reason)

func _start() -> void:
	if DisplayServer.get_name()=="headless":
		root.add_child(stage)
		_check()
	else:
		await _pictures()
	print("Модули · проверок ",checks," · ошибок ",failures)
	quit(0 if failures==0 else 2)

func _pictures() -> void:
	var archive:="before" if "before" in flags else ("preview" if flags.is_empty() else flags[0])
	var out:=HOME+archive+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	seed(8265)
	var vp:=SubViewport.new()
	vp.own_world_3d=true
	vp.size=Vector2i(1280,920)
	vp.handle_input_locally=false
	vp.gui_disable_input=true
	vp.msaa_3d=Viewport.MSAA_4X
	vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	vp.add_child(stage)
	var sky:=Atmosphere.new()
	stage.add_child(sky)
	sky.settings(2,false)
	var camera:=Camera3D.new()
	camera.fov=52.
	stage.add_child(camera)
	var ground:=MeshInstance3D.new()
	var snow:=StandardMaterial3D.new()
	snow.albedo_color=Color("#dbe9ed")
	snow.roughness=.86
	ground.mesh=PlaneMesh.new()
	ground.mesh.size=Vector2(220,220)
	ground.material_override=snow
	stage.add_child(ground)
	var list:=[]
	for token in flags:
		if token.is_valid_int(): list.append(int(token))
	if list.is_empty(): list=KINDS
	for id in list:
		var model:=Machine.new()
		stage.add_child(model)
		model.setup(id)
		for level in (range(1) if "before" in flags else range(4 if id!=0 else 3)):
			var modes:=["front","rear","night"] if "all" in flags else ["front"]
			for mode in modes:
				model.sync_mods(level,level,level,level,level==1)
				model._time=2.24
				model._drive=.24
				model._power=.82
				var fill:float=1. if mode=="night" else (.84 if "levels" not in flags else [.60,.31,.89,.73][level])
				model.tick(.16,true,fill,true,.72)
				var eye:Vector3=[Vector3(1.46,1.92,-4.76),Vector3(-1.64,1.92,-4.18),Vector3.ZERO,
					Vector3(1.03,1.32,-2.14),Vector3(-.92,1.21,-1.96),Vector3(.93,1.15,-2.05)][id]
				var aim:Vector3=Vector3.UP*[1.80,1.55,0.,.86,.94,.73][id]
				if mode=="rear": eye=Vector3(-eye.x*1.35,eye.y+.63,-eye.z*.88)
				if id==5: eye=aim+(eye-aim)*1.13
				camera.look_at_from_position(eye,aim)
				sky.follow(Vector3.ZERO,.21,22.4 if mode=="night" else 10.1,0,false)
				for i in 4: await RenderingServer.frame_post_draw
				var pic:=vp.get_texture().get_image()
				var key:="%d_%d_%s"%[id,level,mode]
				_require(pic.save_png(out+key+".png")==OK,key)
		model.queue_free()
		await process_frame
	vp.queue_free()
	await process_frame

func _check() -> void:
	var examples:={}
	var pair:=Machine.new()
	stage.add_child(pair)
	var scenarios:=0
	for id in KINDS:
		var model:=Machine.new()
		stage.add_child(model)
		model.setup(id)
		var shape:=model.size_box()
		model.sync_mods(0,0,0,0)
		_require(model.size_box()==shape,"Исходный габарит %d"%id)
		pair.setup(id)
		pair.sync_mods(99,99,99,99,false)
		var max_levels:=Vector2i(Machine.Extra.limit(id,0),Machine.Extra.limit(id,1))
		_require(pair._mod_levels==max_levels,"Ограничение сверху %d"%id)
		_require(pair._body!=model._body,"Независимые материалы %d"%id)
		for a in range(max_levels.x+1):
			for b in range(max_levels.y+1):
				var title:="%d, уровень %d/%d"%[id,a,b]
				scenarios+=1
				model.sync_mods(a,a,a,b,true)
				var bounds:=model.size_box()
				var area:=AABB(Vector3(-bounds.x*.5,-.001,-bounds.z*.5),bounds+Vector3.UP*.002)
				_require(model._mod_levels==Vector2i(a,b),"Комплект "+title)
				_require(bounds.y>=shape.y and bounds.x==shape.x and bounds.z==shape.z,"Габариты "+title)
				_require(model._body.get_shader_parameter("incoming"),"Груз в пути "+title)
				_require(not pair._body.get_shader_parameter("incoming"),"Чужой груз "+title)
				_require(model._body.get_shader_parameter("module_level")==a,"Управление модулем "+title)
				_require(model._body.get_shader_parameter("pack_level")==b,"Управление клетью "+title)
				for slot in 2:
					var level:=a if slot==0 else b
					var item:=model._extra_models[slot]
					if level==0:
						_require(not item or (not item.visible and not item.mesh),"Лишняя модель "+title)
						continue
					var key:=Machine.Extra.key(id,slot,level)
					_require(item and item.visible and item.mesh!=null,"Модель "+key)
					if not item or not item.mesh: continue
					var box:=item.mesh.get_aabb()
					_require(area.encloses(box),"Нарушена граница %s у %s (габарит %s)"%[key,box,area])
					_require(item.material_override==model._body,"Датчики "+key)
					_require(item.mesh.get_surface_count()==1,"Слишком много поверхностей "+key)
					_require(ResourceLoader.exists("res://works/baked/"+key+".res"),"Файл "+key)
					if not examples.has(key):
						examples[key]=item.mesh
						var stamps:={}
						for uv in item.mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]:
							stamps[roundi(uv.x)]=true
						var tags:=[55,56,57] if id==0 else ([59+a,63+a] if id==1 else ([63] if slot==1 else ([53,54] if a>1 else [54])))
						for tag in tags: _require(stamps.has(tag),"Утеряна деталь %s в %s"%[tag,key])
					_require(item.mesh==examples[key],"Сетка не переиспользуется "+key)
					if level==max_levels[slot]:
						_require(item.mesh==pair._extra_models[slot].mesh,"Общие ресурсы "+key)
				model.tick(.7,true,.69,true,.33)
				_require(is_equal_approx(model._body.get_shader_parameter("supply"),.69),"Показатель загрузки "+title)
				_require(is_equal_approx(model._body.get_shader_parameter("enabled"),1.),"Включение "+title)
				if id==0:
					_require(is_equal_approx(model._body.get_shader_parameter("water_fraction"),.33),"Уровень воды "+title)
					_require(model._valves.size()==a,"Число клапанов "+title)
					for j in a:
						var mist:=model._valves[j]
						_require(mist.visible and mist.position.is_equal_approx(Machine.Extra.vessel(a,j)+Vector3.UP*.963),"Положение пара "+title)
				model.sync_mods(a,a,a,b,false)
				model.tick(.8,true,1.1,false,1.)
				_require(not model._body.get_shader_parameter("incoming"),"Сброс входящего груза "+title)
				_require(is_equal_approx(model._body.get_shader_parameter("supply"),1.),"Переполнение "+title)
				for valve in model._valves: _require(not valve.visible,"Пар при остановке "+title)
				model.tick(.8,false,-.1,false)
				_require(is_zero_approx(model._body.get_shader_parameter("enabled")),"Выключение "+title)
				_require(is_zero_approx(model._body.get_shader_parameter("supply")),"Пустой бункер "+title)
		var children:=model._hull.get_child_count()
		var start:=Time.get_ticks_usec()
		for k in 10000:
			model.sync_mods(2,3,2,3,k%600<300)
		var passed:=Time.get_ticks_usec()-start
		print("Модель ",id," · 10 000 обновлений ",passed," мкс · навесных узлов ",children)
		_require(model._hull.get_child_count()==children,"Дублирование узлов %d"%id)
		model.sync_mods(-3,-8,-1,-1)
		_require(model.size_box()==shape and model._mod_levels==Vector2i.ZERO,"Снятие всех модулей %d"%id)
		for item in model._extra_models:
			_require(not item or (not item.visible and item.mesh==null),"Осталось оборудование %d"%id)
		model.queue_free()
	pair.setup(0)
	pair.sync_mods(0,0,0,0)
	pair.tick(.5,true,.25,true,.5)
	for valve in pair._valves: _require(not valve.visible,"Повторное создание без каскада")
	pair.queue_free()
	_require(examples.size()==20 and scenarios==43,"Все сочетания")
	print("Различных сеток ",examples.size()," · сочетаний ",scenarios)
