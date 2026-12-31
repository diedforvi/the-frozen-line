extends "res://ice/tests/entry_view.gd"
## Контроль в реально запущенном мире и отдельных испытательных партиях.
## Сначала выполнить entry_replay.gd -- cache на 30 кадрах в секунду.
const Guide = preload("res://ice/guide.gd")
const Catalog = preload("res://core/catalog.gd")

func _case(label: String) -> bool:
	game.run.save_path = DATA+"case-"+label+".sav"
	var ok: bool = game.begin(true)
	_check(ok,"Чтение контрольной партии "+label)
	if ok:
		await _wait(12)
		game.player.update_cursor()
	return ok

func _off(cause: String) -> void:
	var mark: Guide = game.player.doorway.guide
	_check(mark.zone==Guide.Zone.NONE and mark.anchor==Vector3.ZERO and mark.secondary==Vector3.ZERO \
		and mark._marked.is_empty(),"Не снята метка • "+cause)
	for body in game.route.fields[0]._chunks.values():
		if body.get_child(0).material_overlay!=null:
			_check(false,"Осталась окраска • "+cause)
			break

func _on(zone: int, cause: String, limit: float = .004) -> void:
	var p = game.player
	var mark: Guide = p.doorway.guide
	var ice = game.route.fields[0]
	_check(mark.zone==zone and mark.anchor!=Vector3.ZERO and not mark._marked.is_empty(),"Нет метки • "+cause)
	if zone==Guide.Zone.RAMP:
		_check(game.route.ramp_blocked(0) and mark.anchor.distance_to(p.foot_of_ramp)<limit,"Промах по приводу • "+cause)
	if zone==Guide.Zone.PASSAGE:
		_check(not game.route.ramp_blocked(0) and mark.anchor.distance_to(p.doorway.point)<.004,"Промах по выступу • "+cause)
	if zone==Guide.Zone.ROOF:
		_check(mark.anchor.y>3.95 and p.foot_of_ramp==Vector3.ZERO and p.doorway.point==Vector3.ZERO,"Чужая метка на крыше")
	var all_ice := true
	var count := 0
	for body in ice._chunks.values():
		var surf: MeshInstance3D = body.get_child(0)
		if surf.material_overlay!=null:
			count += 1
			all_ice = all_ice and body.visible and body.collision_layer==2 and body.get_meta("ice_id")==0 \
				and surf in mark._marked and surf.material_overlay==mark._material and body.get_child(1).shape!=null
	_check(all_ice and count==mark._marked.size(),"Метка вне активной сетки • "+cause)

func _profile() -> void:
	var p = game.player
	var mark: Guide = p.doorway.guide
	var ice = game.route.fields[0]
	var state: Dictionary = ice.get_state().duplicate(true)
	var d: Dictionary = game.run.d
	var account := [d.bag.duplicate(),d.hits,d.mined,d.money]
	var sample := PackedInt32Array()
	for j in 1000:
		var tick := Time.get_ticks_usec()
		mark.refresh(p)
		sample.append(Time.get_ticks_usec()-tick)
	sample.sort()
	print("Проверка видимости • мкс • p50 ",sample[500]," • p95 ",sample[950]," • блоков ",mark._marked.size())
	_check(state==ice.get_state() and account==[d.bag,d.hits,d.mined,d.money],"Наблюдение изменило геометрию, массу или награды")
	var eye: Vector3 = p.camera.global_position
	var seen := 0
	var tested := 0
	for x in [2.67,3.28,4.18,5.08]:
		for j in 12:
			p.camera.global_position = Vector3(x,eye.y,5.46+j*.126)
			mark.refresh(p)
			tested += 1
			if mark.zone==Guide.Zone.RAMP:
				seen += 1
			else:
				var q := PhysicsRayQueryParameters3D.create(p.camera.global_position,p.foot_of_ramp,3,[p.get_rid()])
				var h := root.world_3d.direct_space_state.intersect_ray(q)
				print("  Зацеп скрыт с ",p.camera.global_position,", первое касание ",h.get("position","нет"))
	p.camera.global_position = eye
	p.update_cursor()
	print("Тонкий выступ • видно из ",seen," из ",tested," ракурсов по обе стороны от оси входа")
	_check(seen==tested,"Тонкий выступ пропадает при смене ракурса")

func _modes() -> void:
	var p = game.player
	var mark: Guide = p.doorway.guide
	var d: Dictionary = game.run.d
	var opts: Dictionary = game.prefs.opts
	for pair in [[opts,"hints",false],[d,"objective",false],[d,"riding",3],[d,"tools",[]]]:
		var prev = pair[0][pair[1]]
		pair[0][pair[1]] = pair[2]
		mark.refresh(p)
		_off(pair[1])
		pair[0][pair[1]] = prev
		mark.refresh(p)
		_on(Guide.Zone.RAMP,"Возврат после "+pair[1])
	game.placement = 0
	p.update_cursor()
	_off("Установка машины")
	game.placement = -1
	p.update_cursor()
	p.package_focus = true
	mark.refresh(p)
	_off("Посылка")
	p.package_focus = false
	p.side_focus = true
	mark.refresh(p)
	_off("Боковой узел")
	p.side_focus = false
	p.update_cursor()
	_on(Guide.Zone.RAMP,"Возврат после действия")
	p.warp(p.position,p.yaw,p.pitch)
	_off("Перенос игрока")
	p.update_cursor()
	_on(Guide.Zone.RAMP,"Возврат после переноса")

func _occlusion() -> void:
	var p = game.player
	var mark: Guide = p.doorway.guide
	var eye: Vector3 = p.camera.global_position
	var pin := mark.anchor
	var plate := StaticBody3D.new()
	plate.collision_layer = 1
	plate.collision_mask = 0
	plate.position = eye.lerp(pin,.38)
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(.093,.52,.65)
	collider.shape = shape
	plate.add_child(collider)
	var visible_plate := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = shape.size
	visible_plate.mesh = box
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color("#567592")
	paint.metallic = .4
	visible_plate.material_override = paint
	plate.add_child(visible_plate)
	game.add_child(plate)
	await _wait(4)
	p.update_cursor()
	_check(p.foot_of_ramp!=Vector3.ZERO and game.route.ramp_blocked(0),"Пластина изменила состояние трапа")
	_off("Непрозрачная преграда")
	if graphical:
		await _report("13-wall")
	plate.position.z += .375
	await _wait(4)
	p.update_cursor()
	_on(Guide.Zone.RAMP,"Загорожена только часть зацепа")
	if graphical:
		await _report("14-half")
	plate.queue_free()
	await _wait(3)
	p.update_cursor()
	_on(Guide.Zone.RAMP,"Возврат видимости")

func _stream() -> void:
	var p = game.player
	var ice = game.route.fields[0]
	ice.demote()
	p.doorway.guide.refresh(p)
	_off("Выгрузка")
	ice.promote()
	await _wait(3)
	p.update_cursor()
	_on(Guide.Zone.RAMP,"Возврат на тот же вагон")
	var old: float = ice.remaining_kg()
	var taken: float = ice.dig(Vector3(-.6,2.,-2.),Vector3(3.2,3.8,5.),9000.)
	_check(ice.is_rebuilding() and taken>0. and absf(ice.remaining_kg()+taken-old)<.00001,"Нет фонового обновления с сохранением массы")
	p.doorway.guide.refresh(p)
	_off("Смена геометрии")
	ice.flush_mesh()
	await _wait(3)
	p.update_cursor()
	_on(Guide.Zone.RAMP,"Обновление после выемки с другой стороны вагона")

func _corners() -> void:
	# Наконечник луча находится у ребра колеса или за выступающим
	# слоем. Проверяем, что видимый кусок действительно можно снять.
	for label in ["снег3","11","21","25"]:
		if not await _case(label):
			continue
		var p = game.player
		var mark: Guide = p.doorway.guide
		var foot: Vector3 = p.foot_of_ramp
		var ice = game.route.fields[0]
		_on(Guide.Zone.RAMP,"Частично скрытый зацеп "+label,.16)
		_check(mark._inside_prism(mark.anchor) and mark._visible(p,0,mark.anchor,false).distance_to(mark.anchor)<.004,"Невидимая или свободная грань "+label)
		var eye: Vector3 = p.camera.global_position
		var aim := eye.direction_to(mark.anchor)
		var offset := mark.anchor.distance_to(foot)
		var yaw := atan2(-aim.x,-aim.z)
		await _look(rad_to_deg(p.yaw-yaw),rad_to_deg(asin(aim.y)-p.pitch))
		p.update_cursor()
		var contact: Dictionary = p.contact(p.probe)
		_check(p.target_ramp and mark._ready and contact.get("stair",false) and foot.distance_to(contact.position)<.001,"Промах при наведении на грань "+label)
		var kg: float = game.run.d.mined
		var old: float = ice.remaining_kg()
		await _strike(43)
		var delta: float = game.run.d.mined-kg
		print("Боковая грань ",label," • смещение от упора %.3f м • снято %.6f кг" % [offset,delta])
		_check(delta>0. and absf(ice.remaining_kg()+delta-old)<.00001,"Неверная добыча на видимой грани "+label)

func _shoulders() -> void:
	# Обе кромки за пределами обычной траектории капсулы по центру.
	for z: float in [5.26,6.37]:
		if not await _case("34"):
			continue
		var p = game.player
		var door = p.doorway
		var mark: Guide = door.guide
		p.warp(Vector3(3.42,.02,z),PI*.5,0.)
		await _wait(4)
		Input.action_press("north")
		await _wait(40)
		Input.action_release("north")
		await _wait(1)
		p.update_cursor()
		_on(Guide.Zone.PASSAGE,"Касание у боковины")
		_check(not door._contact.is_empty() and absf(door._column-door.point.z)>door.RADIUS,"Нет бокового касания")
		_check(absf(mark._touch.z-z)<.03,"Неверное место касания у края")
		var aim: Vector3 = p.camera.global_position.direction_to(mark.anchor)
		var yaw := atan2(-aim.x,-aim.z)
		await _look(rad_to_deg(p.yaw-yaw),rad_to_deg(asin(aim.y)-p.pitch))
		p.update_cursor()
		print("Касание у боковины • ",door.description," • ",mark.anchor," • ось ",mark._touch.z)
		_check(door.locked and mark._ready,"Боковой выступ недоступен для лопатки")
		if graphical:
			await _report("17-right" if z<5.8 else "18-left")
		var kg: float = game.run.d.mined
		await _strike(43)
		_check(game.run.d.mined>kg,"Промах по боковине")

func _strike_and_return() -> void:
	var p = game.player
	var d: Dictionary = game.run.d
	var ice = game.route.fields[0]
	_on(Guide.Zone.RAMP,"Точное наведение")
	_check(p.target_ramp and p.doorway.guide._ready,"Не меняется цвет готовности")
	var mined: float = d.mined
	var cash: float = d.money
	var total: float = ice.remaining_kg()
	var bag: Array = d.bag.duplicate()
	await _strike(43)
	p.update_cursor()
	var kg: float = d.mined-mined
	print("Контрольный удар • %.9f кг • прибавка %.2f ₽" % [kg,d.money-cash])
	_check(absf(kg-.6612013257)<.00002 and absf(total-ice.remaining_kg()-kg)<.00002,"Объём сорок шестого удара")
	print("Разница весов после удара • %.12f кг" % [d.bag[0]-bag[0]-kg])
	_check(absf(d.bag[0]-bag[0]-kg)<.000001 and bag.slice(1)==d.bag.slice(1) and d.hits==46 and absf(d.money-cash-25.)<.001,"Состав рюкзака или награда")
	bag = d.bag.duplicate()
	_check(not game.route.ramp_blocked(0) and p.foot_of_ramp==Vector3.ZERO and p.doorway.guide.zone!=Guide.Zone.RAMP,"Старая отметка при выезде трапа")
	game.run.save_path = slots+"case.sav"
	_check(game.save_game() and game.begin(true),"Возврат после контрольного удара")
	await _wait(18)
	game.player.update_cursor()
	_check(absf(game.run.d.mined-mined-kg)<.00002 and absf(game.run.d.money-cash-25.)<.001 and game.run.d.bag==bag,"Лишняя награда или изменённая масса при возврате")
	_on(Guide.Zone.PASSAGE,"Проход после возврата")

func _roofs() -> void:
	for small in [false,true]:
		await _install_roof(small)
		var p = game.player
		var d: Dictionary = game.run.d
		var progress: float = game.route.fields[0].progress()
		_check(progress>.6 and (progress>=.94)==small,"Доля контрольной крыши")
		p.update_cursor()
		_on(Guide.Zone.ROOF,"Сканер")
		d.mods.erase("survey")
		p.update_cursor()
		if small:
			_on(Guide.Zone.ROOF,"Последний лёд")
		else:
			_off("Большой пласт без сканера")
		d.mods.survey = true
		p.update_cursor()
		_on(Guide.Zone.ROOF,"Сканер после установки")
		d.riding = 3
		p.update_cursor()
		_off("В кабине")
		d.riding = -1
		p.update_cursor()
		p.warp(Vector3(9.,0.,6.),0.,0.)
		p.update_cursor()
		_off("Вне досягаемости крыши")

func _line() -> void:
	# Носок трапа у толстого наноса. Проверяем также локальные
	# координаты метки за десять километров от начала маршрута.
	var run = game.run
	var sorts := {}
	var covered := 0
	for i in [1,8,38,77,215,282,490,499]:
		run.reset()
		var field := Field.new()
		field.setup(i,Catalog.thickness(i),{})
		field.cut(Vector3(2.5,2.,5.8),Vector3(3.75,1.8,1.4),15000.)
		field.cut(Vector3(2.44,.43,5.8),Vector3(3.2,1.02,.57),15000.)
		var state := field.snapshot()
		run.d.player = Vector3(5.43,0.,5.8-20.*i)
		run.d.yaw = PI*.5
		run.d.pitch = deg_to_rad(-20.)
		run.d.ice[i] = state
		run.progress(i,state.progress)
		run.car_data(i).open = true
		run.save_path = slots+"case.sav"
		_check(run.write_save() and game.begin(true),"Возврат к вагону № "+str(i+1))
		await _wait(16)
		var p = game.player
		p.update_cursor()
		var mark: Guide = p.doorway.guide
		var ice = game.route.fields[i]
		var grade: int = run.ice_kind(i)
		sorts[grade] = true
		_check(mark.zone==Guide.Zone.RAMP and not mark._marked.is_empty() and mark._pin.z>5. and mark._pin.z<6.6,"Местная кромка № "+str(i+1))
		if mark.zone!=Guide.Zone.RAMP:
			continue
		_check(mark._inside_prism(mark._pin) or mark._at_toe,"Нет контакта в объёме у вагона № "+str(i+1))
		for mesh in mark._marked:
			_check(mesh.get_parent().get_meta("ice_id")==i,"Выделен соседний вагон")
		if mark._inside_prism(mark._pin):
			continue
		covered += 1
		var eye: Vector3 = p.camera.global_position
		var seen := 0
		var times := PackedInt32Array()
		for x in [4.85,5.1,5.43,5.6,5.95]:
			for j in 17:
				p.camera.global_position = eye+Vector3(x-5.43,0.,(j-8)*.055)
				var tick := Time.get_ticks_usec()
				mark.refresh(p)
				times.append(Time.get_ticks_usec()-tick)
				if mark.zone==Guide.Zone.RAMP and mark._at_toe and mark.anchor.distance_to(p.foot_of_ramp)<.16:
					seen += 1
		p.camera.global_position = eye
		p.update_cursor()
		times.sort()
		print("Граница у ступени • видно из ",seen,"/85 ракурсов • p95 ",times[80]," мкс")
		_check(seen==85,"Помеха у носка пропадает при смене ракурса")
		var aim: Vector3 = p.camera.global_position.direction_to(mark.anchor)
		var yaw := atan2(-aim.x,-aim.z)
		await _look(rad_to_deg(p.yaw-yaw),rad_to_deg(asin(aim.y)-p.pitch))
		p.update_cursor()
		_check(p.target_ramp and mark._ready,"Недоступна наружная грань № "+str(i+1))
		if graphical and i==499:
			await _report("19-tail")
		var old: float = ice.remaining_kg()
		await _strike(43)
		var kg: float = old-ice.remaining_kg()
		print("Носок подо льдом • вагон № ",i+1," • сорт ",grade," • снято ",kg," кг")
		_check(kg>0. and absf(kg-run.d.bag[grade])<.00001,"Неверная добыча у носка трапа")
	_check(sorts.size()==6 and covered==3,"Охват сортов и погружённых контактов")

func _run() -> void:
	_init_game()
	folder = DATA+"evidence/checks/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	await _wait(8)
	if not await _case("32"):
		await _finish()
		return
	_on(Guide.Zone.RAMP,"Контакт на шпале")
	var p = game.player
	_check(p.foot_of_ramp.distance_to(Vector3(1.26049,.01978,6.39576))<.001,"Координаты контрольной точки")
	_check(not p.target_ramp and not p.doorway.guide._ready,"Ложная готовность до наведения")
	if graphical:
		var names := []
		for prop in Guide.SHADER.get_shader_uniform_list():
			names.append(prop.name)
		for key in ["path","capsule","touch","cut_plane","extent_min","extent_max","zone","aimed","contact","companion"]:
			_check(key in names,"Нет параметра шейдера "+key)
	_profile()
	_modes()
	await _occlusion()
	await _stream()
	if await _case("aim"):
		await _strike_and_return()
	await _corners()
	await _shoulders()
	for label in ["первые","34","35","36","40","42","44","50","51"]:
		if not await _case(label):
			continue
		if label=="51":
			_off("Свободный вход")
		elif label=="первые":
			_on(Guide.Zone.RAMP,"Целый пласт")
		else:
			_on(Guide.Zone.PASSAGE,"Снимок "+label)
	await _roofs()
	await _line()
	await _finish()
