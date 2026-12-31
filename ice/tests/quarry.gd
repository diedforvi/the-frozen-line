extends SceneTree
## Автономный полигон не обращается к файлам игры. Пробуем каждую форму,
## тоннель, восстановление, новую поставку и замену занятого узла.
const Ice = preload("res://ice/ice.gd")
const Quarry = preload("res://ice/quarry.gd")
const ORIGIN := Vector3(0.,0.,20.)
var errors := 0
var checks := 0

func _init() -> void:
	exercise.call_deferred()

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		errors += 1
		if errors<10:
			push_error(message)

func exercise() -> void:
	var ice := Ice.new()
	ice.position = ORIGIN
	root.add_child(ice)
	for seed_id in 5:
		await _load(ice,seed_id)
		await _excavate(ice,seed_id)
	await _interrupt(ice)
	var begin := Time.get_ticks_usec()
	var mass_min := INF
	var mass_max := 0.
	var sizes := PackedVector3Array()
	var count := 100 if OS.get_cmdline_user_args().has("all") else 15
	for j in count:
		var id := 4093071+j*23
		var field := Quarry.new()
		field.setup(id,Quarry.DEPTH,{},Callable(),true)
		mass_min = minf(mass_min,field.initial_kg)
		mass_max = maxf(mass_max,field.initial_kg)
		var bounds := _limits(field)
		_check_dimensions(bounds)
		sizes.append(bounds.size)
		check(field.contains(Vector3(0,1.8,0)),"Нет сердцевины, поставка %d" % id)
		if j<5:
			var serial := Quarry.new()
			serial.setup(id,Quarry.DEPTH,{})
			check(serial.initial_kg==field.initial_kg and serial.signs==field.signs and serial.values==field.values,
				"Параллельная сборка изменила форму")
	var low := sizes[0]
	var high := sizes[0]
	for size in sizes:
		low = low.min(size)
		high = high.max(size)
	print("Случайных поставок ",count," · масса ",mass_min,"…",mass_max," кг · габариты ",low,"…",high,
		" · ",(Time.get_ticks_usec()-begin)*.001," мс")
	ice.queue_free()
	await process_frame
	print("Проверок ",checks,", ошибок ",errors)
	quit(1 if errors else 0)

func _load(ice: Ice,seed_id: int) -> void:
	var old := ice.get_state() if ice._configured else {}
	ice.setup_quarry(-1,seed_id,seed_id,old,false)
	check(not ice.is_clear() and ice.progress()==0.,"Прошлая поставка изменила следующую")
	# Срок работы фонового потока измеряется независимо от --fixed-fps.
	var deadline := Time.get_ticks_msec()+5000
	while ice._preview_task!=-1 and Time.get_ticks_msec()<deadline:
		await process_frame
	check(ice._preview_task==-1 and ice._proxy.mesh!=null,"Не построен дальний силуэт")
	check(ice._proxy.mesh!=null and ice._proxy.mesh.get_aabb().size.z<17.3,"Дальний силуэт повторяет вагон")
	var begin := Time.get_ticks_usec()
	if seed_id%2==0:
		ice.prewarm()
		while not ice.is_warm():
			await process_frame
	ice.promote()
	var ready := (Time.get_ticks_usec()-begin)*.001
	var extents := AABB()
	var valid := true
	var triangles := 0
	for body in ice._chunks.values():
		var mesh: ArrayMesh = body.get_child(0).mesh
		if triangles==0:
			extents = mesh.get_aabb()
		else:
			extents = extents.merge(mesh.get_aabb())
		triangles += mesh.surface_get_array_index_len(0)/3
		valid = valid and body.get_meta("ice_id")==-1 and body.collision_layer==2 and body.visible
	check(valid and triangles>1000,"Неверная геометрия полигона")
	_check_dimensions(extents)
	print("%d %s · %.1f кг · %s · треугольников %d · %s %.1f мс" %
		[seed_id,Quarry.FORMS[seed_id],ice.total_kg(),extents,triangles,
		"предзагрузка" if seed_id%2==0 else "холодная сборка",ready])
	check(ice.has_ice(ORIGIN+Vector3.UP*1.8),"Монолит пуст в центре")
	check(ice.get_state().quarry_seed==seed_id and not ice.get_state().has("field"),"Начальное состояние")
	check(ice.next_target().z>11.44 and ice.next_target().z<28.56,"Неверная цель при z=20")
	if seed_id==1:
		check(not ice.has_ice(ORIGIN+Vector3(0.,1.4,-5.7)),"Грот закрыт")
	if seed_id==3:
		check(not ice.has_ice(ORIGIN+Vector3(2.3,1.22,0.)),"Нет выступа над бухтой")
	if seed_id==4:
		var opening := false
		for x: float in [-.7,0.,.7]:
			for z: float in [-1.25,0.,1.25]:
				opening = opening or not ice.has_ice(ORIGIN+Vector3(x,5.5,z))
		check(opening,"Нет колодца")
	await physics_frame
	await physics_frame
	_features(ice,seed_id)

func _features(ice: Ice,seed_id: int) -> void:
	var space := ice.get_world_3d().direct_space_state
	if seed_id==1 or seed_id==3:
		var path := PhysicsShapeQueryParameters3D.new()
		path.collision_mask = 2
		var player := CapsuleShape3D.new()
		player.radius = .31
		player.height = 1.76
		path.shape = player
		var start := Vector3(0.,1.12,-9.) if seed_id==1 else Vector3(6.,1.12,0.)
		path.transform = Transform3D(Basis.IDENTITY,ORIGIN+start)
		path.motion = Vector3.BACK*3.84 if seed_id==1 else Vector3.LEFT*3.86
		check(space.cast_motion(path)[0]>.999,"Игрок не входит под свод")
		path.motion *= 2.8
		check(space.cast_motion(path)[0]<.95,"Ниша должна упираться в лёд")
	elif seed_id==2:
		var crest := minf(_roof(space,0.,-3.41),_roof(space,0.,3.41))
		var pass_y := _roof(space,0.,0.)
		check(crest-pass_y>1.91 and pass_y>2.42,"Не читается седло между двумя пиками")
	elif seed_id==4:
		var deepest := INF
		for x: float in [-.8,-.4,0.,.4,.8]:
			for z: float in [-1.25,-.6,0.,.6,1.25]:
				deepest = minf(deepest,_roof(space,x,z))
		check(deepest>3.1 and deepest<3.86,"У колодца должно быть ледяное дно")

func _roof(space: PhysicsDirectSpaceState3D,x: float,z: float) -> float:
	var p := ORIGIN+Vector3(x,0.,z)
	var query := PhysicsRayQueryParameters3D.create(p+Vector3.UP*11.,p,2)
	var hit := space.intersect_ray(query)
	return hit.position.y if not hit.is_empty() else -1.

func _interrupt(ice: Ice) -> void:
	# Нельзя переносить отложенную сетку и кэш последней расчистки на
	# другой монолит. Проверяем замену посреди строительства и выемки.
	ice.setup_quarry(-1,5,121,{},true)
	var p := ORIGIN+Vector3.UP*1.12
	check(ice.dig(p,Vector3(7.2,2.24,1.26),30000.)>0. and ice.is_rebuilding(),"Нет фоновой выемки")
	var saved := ice.get_state()
	ice.setup_quarry(-1,2,122,saved,false)
	ice.prewarm()
	ice.setup_quarry(-1,3,123,saved,true)
	await physics_frame
	await physics_frame
	check(ice.has_ice(p) and ice.get_state().quarry_seed==123 and not ice.get_state().has("field"),
		"Устаревший тоннель перенесён на новый монолит")
	check(not ice.is_rebuilding() and ice._pending.is_empty() and ice._staged.is_empty() and ice._task==-1
		and ice._preview_task==-1 and ice._reserve==null,"Остались устаревшие задачи")
	check(ice.get_child_count()==ice._chunks.size(),"Остались тела предыдущего монолита")
	ice.setup_quarry(-1,5,121,saved,false)
	ice.start_distant_worker()
	check(ice._chunks.is_empty() and not ice.has_ice(p) and ice.get_state()==saved,
		"Фоновое восстановление после замены")
	check(ice.dig(ice.next_target(),Vector3.ONE,82.)>0.,"Не продвигается фоновая выемка")
	var latest := ice.get_state()
	ice.prewarm()
	ice.promote()
	check(ice.get_state()==latest and not ice.has_ice(p),"Потерян удалённый удар")
	await process_frame

func _check_dimensions(bounds: AABB) -> void:
	check(bounds.position.x>=-4.55 and bounds.end.x<=4.55,"Выход за край площадки по X")
	check(bounds.position.z>=-8.55 and bounds.end.z<=8.55,"Выход за край площадки по Z")
	check(bounds.position.y>=-.11 and bounds.position.y<=.1 and bounds.end.y<=9.,"Выход за пределы по Y")
	check(bounds.size.x>=5.96 and bounds.size.y>=4.87 and bounds.size.z>=12.76,"Слишком малая поставка %s" % bounds)

func _limits(field: Quarry) -> AABB:
	var lo := field.dimensions
	var hi := Vector3i.ZERO
	for r in field.dimensions.y*field.dimensions.z:
		var a := field.signs[r*2]
		var b := field.signs[r*2+1]
		if a==0 and b==0:
			continue
		var iy := r%field.dimensions.y
		var iz := r/field.dimensions.y
		var first := roundi(log(a & -a)*field.LOG2) if a else field.WORD+roundi(log(b & -b)*field.LOG2)
		var last := field.WORD+floori(log(b)*field.LOG2) if b else floori(log(a)*field.LOG2)
		lo = lo.min(Vector3i(first,iy,iz))
		hi = hi.max(Vector3i(last,iy,iz))
	return AABB(field.origin+Vector3(lo)*field.STEP,Vector3(hi-lo)*field.STEP)

func _excavate(ice: Ice, seed_id: int) -> void:
	var center := ORIGIN+Vector3.UP*1.12
	var path := PhysicsShapeQueryParameters3D.new()
	path.collision_mask = 2
	var player := CapsuleShape3D.new()
	player.radius = .31
	player.height = 1.76
	path.shape = player
	path.transform = Transform3D(Basis.IDENTITY,center-Vector3.RIGHT*5.7)
	path.motion = Vector3.RIGHT*11.4
	var space := ice.get_world_3d().direct_space_state
	var first := space.cast_motion(path)
	check(first[0]<.95,"Монолит не блокирует игрока")
	var stock := ice.remaining_kg()
	var given := ice.dig(center,Vector3(7.2,2.24,1.26),30000.)
	check(given>1500. and absf(ice.remaining_kg()+given-stock)<.001,"Учёт массы тоннеля")
	var state := ice.get_state()
	check(state.has("field") and state.quarry_seed==seed_id,"Нет изменённого поля")
	ice.flush_mesh()
	await physics_frame
	await physics_frame
	var passed := space.cast_motion(path)
	check(passed[0]>.999,"Игрок не может пройти в тоннель")
	check(not ice.has_ice(center) and ice.has_ice(center+Vector3.BACK*3.1),"Нет локальной выемки")
	ice.setup_quarry(-1,seed_id,seed_id,state,true)
	check(ice.get_state()==state and not ice.has_ice(center),"Тоннель исчез при восстановлении")
	ice.demote()
	ice.prewarm()
	ice.promote()
	check(ice.get_state()==state,"Повторная загрузка потеряла монолит")
	var count := 0
	while not ice.is_clear() and count<80:
		var kg := ice.dig(ice.next_target(),Vector3(6,5,4),4800.)
		check(kg>0. and kg<=4800.,"Нет следующей цели или нарушен лимит")
		given += kg
		count += 1
	check(ice.is_clear() and ice._chunks.is_empty() and not ice.is_rebuilding(),"Полигон не освободился")
	check(given<=stock+.001 and given>stock*.981,"Баланс поставки")
	var complete := ice.get_state()
	check(not complete.has("field") and complete.quarry_seed==seed_id,"Снимок завершённой поставки")
	ice.setup_quarry(-1,seed_id,seed_id,complete,true)
	check(ice.is_clear() and ice.remaining_kg()==0.,"Готовая поставка вернулась в игру")
	await process_frame
