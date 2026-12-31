extends SceneTree
## Три варианта пломбы, настоящие ответы Course, загрузка своей партии
## и проверка луча вместе со всеми несущими телами.

const Course=preload("res://station/course.gd")
const Session=preload("res://core/session.gd")
const Yard=preload("res://landmarks/iney.gd")
const Decoration=preload("res://landmarks/decor.gd")
const Restoration=preload("res://landmarks/restoration.gd")
const SLOT:="user://iney_landmarks_props.sav"
const CONTACTS:=["box0","box1","box2","key","tower"]
var course
var run
var area:Node3D
var section:Node3D
var yard
var site
var tests:=0
var errors:=0

func _initialize() -> void:
	if DisplayServer.get_name()!="headless":
		root.unfocusable=true
		root.mouse_passthrough=true
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true)
	_run.call_deferred()

func _run() -> void:
	for seal in 3:
		run=Session.new()
		run.save_path=SLOT
		course=Course.new(run)
		course.state.seal=seal
		_build()
		await physics_frame
		await physics_frame
		rays()
		_check(not site.active and not site.signal_post.opened,"Сигнал до ремонта")
		_check(not site.is_processing(),"Часы семафора подчинены игровой паузе")
		_check(site.get_child_count()==1,"Нет сплошного старого здания")
		_check(area.find_children("*","StaticBody3D",true,false).filter(
			func(body):return body.collision_layer==8).size()==5,"Пять контактов")
		for old in ["trolley","semaphore","parcels","water_tower"]:
			_check(not section.has_node("Ориентиры/"+old),"Нет старой детали "+old)
		_check(site.signal_post.lampset[0].visible and not site.signal_post.lampset[1].visible,"Красный")
		course.open("tower")
		_check(course.state.plate and course.card.body.contains(Course.FIGURES[seal]) and not course.card.body.contains(Course.TAGS[seal]),"Маркировка водомера")
		var wrong:=(seal+1)%3
		course.open("box%d"%wrong)
		course.reply("take_box")
		_tick(1.)
		_check(course.state.misses.has(wrong) and not course.state.part,"Чужая пломба")
		_lids(-1)
		course.open("box%d"%seal)
		course.reply("take_box")
		_check(not course.state.part and course.reply("unseal"),"проверили адрес")
		_check(course.state.part,"Катушка найдена")
		_tick(.251)
		var step:float=yard.post.lids[seal].rotation.z
		_check(step< -.1 and step> -1.67,"Открывание")
		_tick(.52)
		_lids(seal)
		_reload()
		_check(course.state.seal==seal and course.state.part and course.state.plate and not course.fixed(),"Сборка при загрузке")
		_lids(seal)
		course.open("bench")
		course.reply("fit")
		_tick(.3)
		_check(course.state.coil and not yard.key.contacts[1].visible,"Контакт без тока")
		run.car_data(0).powered=true
		course.open("board")
		course.reply("connect")
		_tick(.97)
		_check(course.state.grid and yard.key.contacts[0].visible and yard.key.contacts[1].visible,"Контакты под током")
		_check(yard.key.needle.rotation.x>.5 and yard.tower.windows.visible,"Вольтметр и окна")
		course.open("key")
		_check(not course.reply("signal"),"ключ заблокирован")
		course.reply("call")
		for digit in course.message():course.reply("pulse"+digit)
		course.reply("confirm_key")
		course.reply("signal")
		Restoration.refresh(section,0,run.d.restored)
		_tick(.48)
		_check(course.fixed() and site.active and not site.signal_post.opened,"Тяга в работе")
		var angle:float=site.moving.rotation.z
		_check(angle< -.03 and angle> -.89,"Поворот крыла")
		await process_frame
		await process_frame
		_check(is_equal_approx(site.moving.rotation.z,angle),"Пауза посреди движения")
		Restoration.refresh(section,0,run.d.restored)
		_check(is_equal_approx(site.moving.rotation.z,angle),"Повторное обновление")
		_tick(.94)
		_green()
		course.open("key")
		course.reply("signal")
		_check(run.d.crystals==2,"Повторный ответ не удвоил награду")
		_reload()
		_lids(seal)
		_green()
		await physics_frame
		await physics_frame
		rays()
		area.free()
	for suffix in ["",".tmp",".bak",".bad"]:
		if FileAccess.file_exists(SLOT+suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(SLOT+suffix))
	print("Станционный двор. Проверено ",tests,", ошибок ",errors)
	quit(1 if errors else 0)

func _check(test:bool,what:String) -> void:
	tests+=1
	if not test:
		errors+=1
		push_error(what)

func _build() -> void:
	area=Node3D.new()
	root.add_child(area)
	section=Node3D.new()
	section.position.z=-20.
	section.set_meta("iney",true)
	area.add_child(section)
	var scenery=Decoration.new()
	scenery.dress(section,0)
	yard=Yard.new()
	area.add_child(yard)
	var start:=Time.get_ticks_usec()
	yard.install(course)
	Restoration.refresh(section,0,run.d.restored)
	site=section.get_node("Восстановление")
	print("Двор с семафором ",(Time.get_ticks_usec()-start)*.001," мс")

func _reload() -> void:
	_check(run.write_save(),"Тестовая запись")
	area.free()
	run=Session.new()
	run.save_path=SLOT
	_check(run.load_save(),"Тестовая загрузка")
	course=Course.new(run)
	_build()

func _tick(dt:float) -> void:
	yard.tick(dt,.72)
	site._process(dt)

func _lids(chosen:int) -> void:
	for k in 3:
		var expected:float=yard.post.ANGLE if k==chosen else 0.
		_check(is_equal_approx(yard.post.lids[k].rotation.z,expected),"Положение крышки %d"%k)

func _green() -> void:
	_check(course.fixed() and site.signal_post.opened,"Семафор открыт")
	_check(site.signal_post.lampset[1].visible and not site.signal_post.lampset[0].visible,"Зелёный")
	_check(yard.key.contacts[2].visible and site.moving.rotation.z< -.91,"Согласованный поворот рукояти")

func rays() -> void:
	var space:=root.world_3d.direct_space_state
	for k in CONTACTS:
		var p:Vector3=Course.NODES[k]
		for distance in [.851,1.841,2.526]:
			for offset in [-.481,0.,.481]:
				var eye:=Vector3(p.x-distance,1.617,p.z+offset)
				var result:=space.intersect_ray(PhysicsRayQueryParameters3D.create(eye,p,11))
				var found:String="" if result.is_empty() else result.collider.get_meta("point","фон")
				_check(found==k,"Луч от %s на %s попал в %s"%[eye,k,found])
				if found==k:
					_check(result.collider.get_meta("action","")=="station" and result.collider.collision_layer==8
						and result.collider.collision_mask==0 and result.collider.global_position.is_equal_approx(p),"Слой "+k)
	var query:=PhysicsShapeQueryParameters3D.new()
	var shape:=CapsuleShape3D.new()
	shape.height=1.69
	shape.radius=.305
	query.shape=shape
	query.collision_mask=1
	for road in [[Vector2(11.4,1.),Vector2(11.4,-9.2),42],
		[Vector2(10.96,-11.),Vector2(13.415,-11.),14],
		[Vector2(25.31,-25.899),Vector2(27.117,-28.138),13],
		[Vector2(27.117,-28.138),Vector2(28.727,-30.12),13],
		[Vector2(28.727,-30.12),Vector2(29.124,-30.12),3],
		[Vector2(26.9,2.1),Vector2(31.654,2.1),17],
		[Vector2(11.45,-22.24),Vector2(15.426,-22.24),17]]:
		for i in road[2]+1:
			var pt:Vector2=road[0].lerp(road[1],float(i)/road[2])
			query.transform.origin=Vector3(pt.x,.958,pt.y)
			var hits:=space.intersect_shape(query,1)
			_check(hits.is_empty(),"Препятствие у "+str(pt)+(": "+str(hits[0].collider.get_path()) if hits else ""))
