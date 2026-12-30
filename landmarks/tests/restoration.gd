extends SceneTree
## Автономный просмотр обустройства с обоих концов каждого переезда.
## В headless проверяет все участки. При запуске с окном также снимает
## парные ракурсы на настоящем рельефе и освещение после захода солнца.
const Projects = preload("res://landmarks/restoration.gd")
const Site = preload("res://landmarks/site.gd")
const Landscape = preload("res://world/landscape.gd")
const Weather = preload("res://world/atmosphere.gd")
const Catalog = preload("res://core/catalog.gd")
const Car = preload("res://train/car.gd")
const VISUAL := "res://landmarks/tests/qa.tmp/works/"
var errors := 0
var checks := 0
var visible_pass := false
var stage := SubViewport.new()
var land := Landscape.new()
var sky := Weather.new()
var eye := Camera3D.new()
var train := Node3D.new()
var warm_usec := 0

func _initialize() -> void:
	visible_pass = DisplayServer.get_name()!="headless"
	if visible_pass:
		root.unfocusable=true
		root.mouse_passthrough=true
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true)
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_MOUSE_PASSTHROUGH,true)
	exercise.call_deferred()

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		errors += 1
		if errors<=8:
			push_error(message)

func exercise() -> void:
	if visible_pass:
		var folder := ProjectSettings.globalize_path(VISUAL)
		DirAccess.make_dir_recursive_absolute(folder)
		var ignore := FileAccess.open(folder.get_base_dir().path_join(".gdignore"),FileAccess.WRITE)
		if ignore:
			ignore.close()
	stage.size = Vector2i(1056,660)
	stage.gui_disable_input = true
	stage.own_world_3d = true
	stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	stage.msaa_3d = Viewport.MSAA_2X
	root.add_child(stage)
	stage.add_child(land)
	stage.add_child(sky)
	stage.add_child(train)
	stage.add_child(eye)
	sky.settings(1,false)
	eye.current = true
	eye.far = 600.
	eye.fov = 69.
	var assigned := 0
	for key in range(-1,168):
		var zone := Projects.project_at(key)
		if zone<0:
			var empty := Node3D.new()
			Projects.refresh(empty,key,{0:true,7:true})
			check(empty.get_child_count()==0,"Посторонняя секция с объектом")
			empty.free()
		else:
			check(Catalog.zone(Projects.SPOTS[zone])==zone,"Ошибка привязки проекта")
			assigned += 1
	check(assigned==8,"Число проектов")
	var test_zones := OS.get_cmdline_user_args()
	for zone in Projects.SPOTS.size():
		if test_zones.is_empty() or test_zones.has(str(zone)):
			await _project(zone)
	var total := 0
	for mesh: ArrayMesh in Site._models.values():
		for i in mesh.get_surface_count():
			total += mesh.surface_get_array_index_len(i)/3
	print("Частей ",Site._models.size(),", треугольников ",total,", повторная сборка всех проектов ",warm_usec*.001," мс")
	stage.queue_free()
	await process_frame
	await process_frame
	print("Проверок ",checks,", ошибок ",errors)
	quit(1 if errors else 0)

func _project(zone: int) -> void:
	var number: int = Projects.SPOTS[zone]
	var key := number/3
	eye.position = Projects.viewpoint(zone)
	eye.look_at(Projects.target(zone))
	land.tick(eye.position,false,true)
	if visible_pass:
		for i in range(maxi(number-3,0),mini(number+4,Catalog.COUNT)):
			var car := Car.new()
			car.position.z = -20.*i
			train.add_child(car)
			car.setup(i,Catalog.car(i),{},true)
	var section: Node3D = land.chunks[key]
	var done := {8:true}
	Projects.refresh(section,key,done)
	var site := section.get_node("Восстановление") as Site
	check(site!=null and site.zone==zone,"Нет проекта")
	check(not site.active and not site.is_processing(),"Самостоятельная активация")
	if site.previous:
		check(site.previous.global_position.distance_to(site.global_position)<.01,"Ремонт не на месте старого объекта")
		check(site.previous.visible,"Старый объект скрыт до начала ремонта")
	var shapes := _geometry(section)
	await physics_frame
	var free := _passable(eye.position)
	check(free,"У точки обзора препятствие")
	await _picture(zone,"before",10.05)
	done[zone] = true
	var start := Time.get_ticks_usec()
	Projects.refresh(section,key,done)
	var active_usec := Time.get_ticks_usec()-start
	check(site.active and site.is_processing(),"Проект не запущен")
	check(_geometry(section)==shapes,"При покупке изменились коллизии")
	if site.previous:
		check(site.previous.visible==(zone==7),"Видимость старого объекта после ремонта")
	var model_id := site.display.get_instance_id()
	var first := site.moving.transform
	site._pose(1.789)
	check(not first.is_equal_approx(site.moving.transform),"Механизм неподвижен")
	Projects.refresh(section,key,done)
	check(site.display.get_instance_id()==model_id,"Двойной ремонт")
	site.set_process(false)
	for i in 121:
		site._pose(i*.327)
		var motion := site.moving.transform
		check(motion.is_finite() and absf(motion.basis.determinant()-1.)<.0001,"Искажена подвижная часть")
		if zone==2:
			for s: int in [-1,1]:
				var axle := site.linked.transform*(Vector3.RIGHT*.432*s)
				check(absf(axle.y-.154-Site.cable_height(axle.x))<.003,"Ось вагонетки оторвалась от троса")
		if zone==3:
			check(motion.origin.y-2.24>8.84,"Смотровая люлька мешает проезду")
		if zone==4:
			check(is_equal_approx((motion.origin.y-3.11)/1.161,site.linked.rotation.x) or
				absf(sin((motion.origin.y-3.11)/1.161)-sin(site.linked.rotation.x))<.0001,"Привод шахты рассогласован")
	site._pose(2.94 if zone!=7 else .11)
	await _picture(zone,"after",10.05)
	site._pose(9.18 if zone!=7 else .62)
	await _picture(zone,"night",22.13)
	site.set_process(true)
	Projects.refresh(section,key,{})
	check(not site.active and not site.is_processing() and site.moving==null,"Сброс старого состояния")
	check(_geometry(section)==shapes,"Коллизия после сброса")
	start = Time.get_ticks_usec()
	Projects.refresh(section,key,done)
	warm_usec += Time.get_ticks_usec()-start
	await physics_frame
	check(_passable(eye.position),"Заблокирована смотровая точка")
	print("Проект ",zone," у ",site.global_position,", первая сборка ",active_usec*.001," мс")
	var old: WeakRef = weakref(site)
	land.chunks.erase(key)
	section.queue_free()
	for node in train.get_children():
		node.queue_free()
	await process_frame
	await process_frame
	check(old.get_ref()==null,"Объект остался после выгрузки")
	land._spawn(key)
	section = land.chunks[key]
	Projects.refresh(section,key,done)
	site = section.get_node("Восстановление") as Site
	check(site.active and site.is_processing() and site.moving!=null,"Повторная загрузка потеряла проект")
	check(_geometry(section)==shapes,"Геометрия после повторной загрузки")

func _geometry(section: Node3D) -> Array:
	var result := []
	for body: StaticBody3D in section.find_children("*","StaticBody3D",true,false):
		for owner in body.get_shape_owners():
			var t := body.global_transform * body.shape_owner_get_transform(owner)
			var shape := body.shape_owner_get_shape(owner,0)
			result.append([t,shape.size if shape is BoxShape3D else shape.radius])
			if body.get_parent() is Site and shape is BoxShape3D:
				check(absf(t.origin.x)-shape.size.x*.5>=12.,"Пересечение коридора")
	return result

func _passable(p: Vector3) -> bool:
	var space := eye.get_world_3d().direct_space_state
	var span := PhysicsShapeQueryParameters3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = .31
	shape.height = 1.76
	span.shape = shape
	span.collision_mask = 3
	span.transform.origin = Vector3(p.x,1.,p.z)
	return space.intersect_shape(span,1).is_empty()

func _picture(zone: int,mode: String,hour: float) -> void:
	if not visible_pass:
		return
	sky.follow(eye.position,.31,hour,0,zone==6)
	land.tick(eye.position,hour>19.)
	for frame in 5:
		await RenderingServer.frame_post_draw
	var filename := ProjectSettings.globalize_path(VISUAL+str(zone)+"-"+mode+".png")
	check(stage.get_texture().get_image().save_png(filename)==OK,"Не удалось сохранить "+filename)
