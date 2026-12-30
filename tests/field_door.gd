extends "res://tests/field_trip.gd"
## Отдельная ветка после покупки скребка. Сначала пройти field_trip.gd -- 1.
## Координаты ручек и чемодана взяты с плана вагона. Взаимодействия
## засчитываются только при соответствующих реальных объектах под прицелом.
const L=preload("res://train/layout.gd")
const OUT="user://field_door.sav"
const STAND=Vector3(3.43,0.,5.8)

func go() -> void:
	graphical=DisplayServer.get_name()!="headless"
	folder="user://field_door_%s/" % Time.get_datetime_string_from_system(true).replace(":","-")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	print("Данные ",ProjectSettings.globalize_path(folder))
	scene=load("res://main.tscn").instantiate()
	scene.test_mode=true
	root.add_child(scene)
	scene.set_process_input(false)
	var early:bool="early" in OS.get_cmdline_user_args()
	scene.run.save_path="user://field_early.sav" if early else SAVE
	if not scene.begin(true) or scene.run.d.tool!=1:
		printerr("Нужна партия после первой покупки. Сначала запустите tests/field_trip.gd -- 1.")
		quit(2)
		return
	session=scene.run
	session.save_path="user://field_door_early.sav" if early else OUT
	player=scene.player
	smelter=session.d.stations[0]
	started=Time.get_ticks_msec()
	await _advance(20)
	await _tour()
	_release()
	if failed.is_empty():
		var final:=_now()
		if not scene.save_game() or not scene.begin(true):
			_fail("Ветка экспедиции не загрузилась")
		else:
			session=scene.run
			player=scene.player
			smelter=session.d.stations[0]
			_check_restored(final)
			for key in ["open","loot","secret","bonus"]:
				if not session.d.cars[0].get(key,false): _fail("После загрузки потеряно "+key)
			if session.d.finds!=2:
				_fail("После загрузки изменилась награда")
			await _advance(22)
			await _snap("99_reload")
	if not failed.is_empty():
		await _snap("error")
		printerr(failed)
	_flush()
	print("Итог ",_now(),"  ",failed)
	quit(0 if failed.is_empty() else 2)

func _tag() -> String:
	return player.cross.collider.get_meta("action","") if not player.cross.is_empty() else ""

func _photo(label:String) -> void:
	if not failed.is_empty(): return
	var data:=_now()
	data["event"]=label
	data["finds"]=session.d.finds
	data["prompt"]=scene.prompt()
	data["ramp_blocked"]=scene.route.ramp_blocked(0)
	steps.append(data)
	print(label," ",player.position," ",scene.prompt(),"  ",session.d.money," ₽  ",session.d.finds," находок")
	await _snap(label)
	_flush()

func _scrape(target:Vector3,vertical:bool=false) -> void:
	for more in range(4):
		if not failed.is_empty(): return
		await _aim(target)
		while player.miner.rest>0. and failed.is_empty(): await _advance()
		await _advance(9)
		if player.cross.is_empty() or not player.cross.collider.has_meta("ice_id"): return
		if S.weight(session.d.bag)>=session.value("bag")-EPS:
			await _deliver(10000)
			await _walk(STAND)
			await _aim(target)
		var prev:float=session.d.mined
		_press("secondary" if vertical else "primary")
		clicks+=1
		while player.miner.windup>=0. and failed.is_empty(): await _advance()
		await _advance(13)
		print("Скребок ",target,"  ",session.d.mined-prev," кг")
		if session.d.mined<=prev+EPS: return

func _use(label:String,target:Vector3,tag:String,key:String) -> void:
	if not failed.is_empty(): return
	await _aim(target)
	await _advance(16)
	await _photo(label)
	if _tag()!=tag:
		_fail("Ожидался объект %s, под прицелом %s" % [tag,player.cross])
		return
	_press("interact")
	await _advance(56)
	if not session.d.cars.get(0,{}).get(key,false):
		_fail("Нет изменения состояния "+key)

func _steps() -> void:
	# Низ и боковые направляющие. Видимая отметка под дверью показывает
	# игроку, где находится препятствие, даже если его край скрыт снегом.
	for j in 35:
		if not failed.is_empty() or not scene.route.ramp_blocked(0): return
		if S.weight(session.d.bag)>=session.value("bag")-EPS:
			await _deliver(10000)
			await _walk(STAND)
		while player.miner.rest>0. and failed.is_empty(): await _advance()
		await _advance(10)
		if not scene.route.ramp_blocked(0): return
		var marker:Vector3=player.foot_of_ramp
		if marker==Vector3.ZERO:
			_fail("При заблокированном трапе нет отметки у двери")
			return
		await _aim(marker)
		await _advance(8)
		if not player.target_ramp:
			if not player.cross.is_empty() and player.cross.collider.has_meta("ice_id"):
				await _scrape(marker)
				continue
			await _walk(Vector3(2.6,0.,marker.z))
			await _aim(marker)
			await _advance(8)
		if not player.target_ramp:
			if not player.cross.is_empty():
				var wall:Node=player.cross.collider
				print("Заслоняет ",wall.get_path()," ключи ",wall.get_meta_list()," действие ",wall.get_meta("action","")," вагон ",wall.get_meta("car_id",-1))
			_fail("Недоступная отметка %s, под прицелом %s" % [marker,player.cross])
			return
		if j==0 or marker.y<.075: await _photo("03_mark_%02d" % j)
		var prev:float=session.d.mined
		_press("primary")
		clicks+=1
		while player.miner.windup>=0. and failed.is_empty(): await _advance()
		await _advance(12)
		print("Отметка ",marker,"  ",session.d.mined-prev," кг")
		if session.d.mined<=prev+EPS:
			_fail("Попадание в отмеченную кромку не сняло лёд %s" % marker)
			return

func _tour() -> void:
	await _walk(STAND)
	await _aim(L.HANDLE)
	await _advance(20)
	await _photo("01_door")
	await _scrape(L.HANDLE)
	await _use("02_handle",L.HANDLE,"door","open")
	if not failed.is_empty(): return
	await _photo("03_open")
	if not scene.route.ramp_blocked(0):
		_fail("Трап выдвинулся до расчистки нижнего льда")
		return
	await _steps()
	if not failed.is_empty(): return
	await _walk(STAND)
	await _advance(51)
	await _photo("03_steps")
	if scene.route.ramp_blocked(0):
		_fail("Лёд всё ещё мешает выдвижению трапа")
		return
	for height in [.8,1.31,1.85,2.38,2.87]:
		await _scrape(Vector3(1.82,height,5.8))
	# Вертикальный проход с двух сторон проёма снимает выступы на высоте плеч.
	for z in [5.32,6.28]:
		for height in [2.07,1.56]:
			await _scrape(Vector3(1.82,height,z),true)
	# Проверяем также внутреннюю кромку на уровне головы над верхней ступенью.
	for z in [5.19,5.5,5.8,6.1,6.41]:
		for height in [2.28,2.55,2.73]:
			await _scrape(Vector3(1.56,height,z))
	# Остатки на наружной поверхности зависят от предыдущих ударов лопаткой.
	for z in [5.22,5.48,5.8,6.12,6.38]:
		for height in [1.05,1.62,2.12,2.58]:
			await _scrape(Vector3(2.01,height,z),true)
	# Проверяем кромки, которые остались в тени проёма при взгляде с земли.
	await _walk(Vector3(2.75,0.,5.73))
	for level in [.82,.89,.96,1.03,1.10,1.17,1.24,1.4,1.6,1.8,2.,2.2,2.4,2.6]:
		for j in 19:
			if not failed.is_empty(): return
			var edge:=Vector3(2.04 if level<1.3 else 1.95,level,5.35+j*.05)
			await _aim(edge)
			if not player.cross.is_empty() and player.cross.collider.has_meta("ice_id"):
				await _scrape(edge,true)
	await _aim(Vector3(1.5,2.,5.8))
	await _advance(24)
	await _photo("04_gap")
	await _walk(Vector3(0.,0.,5.8))
	if not failed.is_empty(): return
	await _use("05_letter",L.PICKS[0],"loot","loot")
	if not failed.is_empty(): return
	await _aim(Vector3(.0,2.,-3.))
	await _advance(12)
	await _photo("06_aisle")
	await _walk(Vector3(0.,0.,-4.52))
	await _use("07_latch",L.latch(0),"secret","secret")
	if not failed.is_empty(): return
	await _walk(Vector3(0.,0.,-6.64))
	await _use("08_cache",L.bonus(0),"bonus","bonus")
	if not failed.is_empty(): return
	await _photo("09_collected")
	await _walk(Vector3(0.,0.,5.79))
	await _walk(Vector3(3.75,0.,5.8))
	await _aim(Vector3(1.6,2.,5.8))
	await _advance(24)
	await _photo("10_back")
