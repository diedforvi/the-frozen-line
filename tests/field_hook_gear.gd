extends "res://tests/field_hook.gd"
## Длинные пролёты, контакт с открытым металлом и работа пробойника.
const WALL=Vector3(1.82,3.46,2.2)
const SUSPEND=["hook_speed","hook_step","hook_brake","hook_suspend"]
const SLOT="user://field_hook_gear.sav"

func _start() -> void:
	if not _create():return
	run.save_path=SLOT
	if view:
		folder=OUTPUT+("hook_gear" if flags.is_empty() else flags[0])+"/"
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	if "far" in flags:await _range()
	elif "metal" in flags:await _magnet()
	elif "hammer" in flags:await _punch()
	else:
		await _magnet()
		await _punch()
		await _range()
		await _safety()
	await _finish()

func _tool(id:int) -> void:
	_ok(run.equip(id),"покупка инструмента")
	game.player.switch()
	await _frames(18)

func _stable(n:=121) -> void:
	for i in n:
		await physics_frame
		if i<4:continue
		if game.player.anchor.hanging or not game.player.hooked:break
	await _frames(12)

func _magnet() -> void:
	await _fresh("Лапа на открытом металле",SUSPEND+["hook_reach"])
	await _at(Vector3(4.,.02,2.2),WALL)
	await _tool(3)
	var p=game.player
	for stroke in 3:
		if p.probe.is_empty() or not p.probe.collider.has_meta("ice_id"):break
		if S.weight(run.d.bag)>=run.value("bag")-.01:_ok(run.improve("bag"),"вместимость")
		_press("primary")
		await _frames(44)
		await _face(WALL)
	print("Снято до металла %.3f кг, точка "%run.d.mined,p.probe.get("position",Vector3.ZERO))
	_mass()
	if not _ok(not p.probe.is_empty() and p.anchor._metal_index(p.probe)==0,"металл за сколом"):return
	_snap("05_wall")
	_press("winch")
	_ok(not p.hooked,"гладкий металл без лапы")
	_buy(["hook_magnet"])
	var total:float=run.d.mined
	_press("winch")
	await _stable()
	_ok(p.hooked and p.anchor.hanging and p.anchor.metal,"магнитное сцепление")
	_ok(run.d.mined==total,"металл не даёт лёд")
	_ok("Отпустить" in p.anchor.hint(),"подсказка")
	if p.hooked:
		await _face(p.hook)
		_snap("05_magnet")
		_ok(game.save_game() and game.begin(true),"запись на металле")
		p=game.player
		await _frames(16)
		_ok(p.anchor.hanging and p.anchor.metal and p.hooked,"загрузка на металле")
		_ok(run.d.mined==total,"нет повторной награды")
		run.toggle_part("hook_suspend")
		await _frames(193)
		_ok(not p.hooked,"отключённый подвес отпускает")
		await _at()
	await _aim(.0,-1.34)
	_press("winch")
	_ok(not p.hooked,"снег не притягивает")
	await _face(run.station(0).pos+Vector3.UP)
	_press("winch")
	_ok(not p.hooked,"печь не притягивает")
	_mass()

func _punch() -> void:
	var scores:=[]
	for tier in [1,2]:
		await _fresh("Пробойник %d"%tier,SUSPEND+["hook_reach","hook_magnet"])
		_ok(not run.invest("hook_hammer") and run.improve("power"),"условие пробойника")
		for i in tier:_buy(["hook_hammer"])
		await _face(WALL)
		var p=game.player
		var field=game.route.fields[0]
		var original:float=field.remaining_kg()
		_press("winch")
		_press("winch")
		await _frames(7)
		_ok(not p.hooked and run.d.mined==0.,"отмена в полёте")
		_press("winch")
		await _frames(1)
		_ok(p.hooked and not p.anchor.latched and run.d.mined==0.,"полёт до контакта")
		if not _ok(game.save_game() and game.begin(true),"запись в полёте"):return
		p=game.player
		field=game.route.fields[0]
		await _stable()
		var kg:float=S.weight(run.d.bag)
		print("Пробойник %d · %.3f кг, поле −%.3f кг, опора "%[tier,kg,original-field.remaining_kg()],p.hook," металл ",p.anchor.metal)
		scores.append(kg)
		_ok(kg>.001 and run.d.mined==kg and run.d.hits==1 and run.d.manual==kg,"один контакт")
		_ok(absf(original-field.remaining_kg()-kg)<.002,"масса с поля")
		_ok(p.hooked and p.anchor.hanging,"удержание после скола")
		_mass()
		if not p.hooked:continue
		await _face(p.hook+Vector3(0.,-.19,-.24))
		_snap("06_punch%d"%tier)
		_ok(game.save_game() and game.begin(true),"запись после контакта")
		await _frames(18)
		p=game.player
		_ok(p.hooked and p.anchor.hanging,"загрузка на пробойнике")
		_ok(run.d.mined==kg and run.d.hits==1,"повторного удара нет")
		_press("winch")
		run.toggle_part("hook_hammer")
		await _at(HOME,Vector3(1.9,3.49,.72))
		_press("winch")
		await _stable()
		_ok(run.d.mined==kg and p.hooked,"выключенный пробойник")
		_press("winch")
		run.toggle_part("hook_hammer")
		await _at(Vector3(4.,.03,1.3),Vector3(1.84,2.03,-.01))
		await _tool(5)
		_press("primary")
		await _frames(35)
		var full:float=S.weight(run.d.bag)
		_ok(absf(run.value("bag")-full)<.002,"настоящая полная сумка")
		await _face(Vector3(1.9,3.9,-1.05))
		var before:float=run.d.mined
		_press("winch")
		await _stable()
		_ok(p.hooked and p.anchor.hanging,"с полной сумкой можно зацепиться")
		_ok(absf(run.d.mined-before)<.00001,"не добываем без места")
		_mass()
	if scores.size()==2:_ok(scores[1]>scores[0],"глубокий пробойник")

func _range() -> void:
	await _fresh("Длина каната и привод")
	var start:=Vector3(8.65,.05,1.45)
	var far:=Vector3(2.03,3.28,-33.5)
	var p=game.player
	await _at(start,far)
	await _frames(52)
	for n in [14,20,28]:
		_ok(is_equal_approx(p.anchor.reach(),n),"характеристика "+str(n))
		_press("winch")
		await _frames(4)
		_ok(not p.hooked,"слишком короткий трос")
		_buy(["hook_reach"])
	_ok(is_equal_approx(p.anchor.reach(),40.),"сорок метров")
	await _frames(11)
	var cable:Dictionary=p.look_ray(48.)
	var distance:float=p.camera.global_position.distance_to(cable.get("position",p.camera.global_position))
	print("Дальний участок · ",cable.get("position",Vector3.ZERO)," · расстояние %.3f м"%distance)
	_ok(distance>28. and distance<40.,"дальний образец")
	_ok("м" in p.anchor.hint(),"дальний указатель")
	_snap("07_far")
	var times:=[]
	for level in 3:
		if level>0:_buy(["hook_speed"])
		await _at(start,far)
		await _frames(12)
		_press("winch")
		if not _ok(p.hooked,"дальний пуск"):continue
		var takeoff:float=run.d.elapsed
		var highest:=.0
		var elapsed:=.0
		var speed:=.0
		for i in 409:
			await physics_frame
			if i in [8,38,64] and level==2:_snap("07_fast%02d"%i)
			speed=maxf(speed,p.get_real_velocity().length())
			highest=maxf(highest,p.position.y)
			if p.position.z< -17. and elapsed==.0:elapsed=run.d.elapsed-takeoff
			if not p.hooked:break
		print("Привод %d · до −17 м %.3f с · скорость %.3f · высота %.3f · итог "%[level,elapsed,speed,highest],p.position)
		_ok(elapsed>.0 and p.position.z< -27.,"переход вдоль борта")
		_ok(speed<=run.amount("hook_speed")+.8,"предельная скорость")
		times.append(elapsed)
	if times.size()==3:_ok(times[0]>times[1] and times[1]>times[2],"более быстрый привод")
	run.d.discoveries[343]=true
	_ok(p.anchor.reach()==48.,"бонус дополнительного каната")
	_mass()

func _safety() -> void:
	await _fresh("Снятие страховки и восстановление",SUSPEND)
	var p=game.player
	_press("winch")
	await _stable()
	if not _ok(p.hooked,"зацеп перед телепортацией"):return
	p.warp(HOME,.0,.0)
	_ok(not p.hooked and not p.cable.visible and not run.d.has("anchor"),"телепортация освобождает")
	await _at()
	_press("winch")
	await _stable()
	if not _ok(p.hooked,"повторный зацеп"):return
	run.d.anchor.pos=Vector3(2.9,7.77,2.2)
	_ok(game.save_game() and game.begin(true),"несуществующая опора")
	await _frames(15)
	_ok(not game.player.hooked and run.d.mined==0.,"не висим в воздухе")
	await _frames(142)
	_ok(game.player.is_on_floor(),"после потери опоры стоим на земле")
	_mass()
