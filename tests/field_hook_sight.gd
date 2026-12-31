extends "res://tests/field_hook_gear.gd"
## Проверка экранной стыковки, привязки к полигону и корпуса локомотивов.
const SIGHT_SLOT="user://field_hook_sight.sav"

func _start() -> void:
	if not _create():return
	run.save_path=SIGHT_SLOT
	if "optics" in flags:await _optics()
	elif "quarry" in flags:await _quarry()
	elif "engine" in flags:await _engine()
	elif "surface" in flags:await _surface()
	else:
		await _optics()
		await _quarry()
		await _engine()
		await _surface()
	await _finish()

func _optics() -> void:
	group="Монтаж и угол обзора"
	if not await _hang(["hook_reach","hook_reach","hook_sling"]):return
	var p=game.player
	await _face(p.hook+Vector3(.0,-.52,-.65))
	await _frames(176)
	for part in [p.cable._frame,p.cable._drum,p.cable._ratchet,p.cable._claw,p.cable._shoe,p.cable._chisel,p.cable._guide]:
		_ok(part.mesh is ArrayMesh and part.mesh.surface_get_array_len(0)>320,"сетка детали")
	_ok(p.cable._ratchet.visible,"собачка тормоза")
	var optic:float=p.camera.fov
	for degree in [60.,76.,100.]:
		p.camera.fov=degree
		await _frames(3)
		var cord=p.cable
		var hands=p.hands
		var local:Vector3=cord._frame.transform*cord.SOCKET
		var body:Vector2=hands._camera.unproject_position(local)/Vector2(hands._vp.size)
		var world:Vector2=p.camera.unproject_position(cord.origin)/p.get_viewport().get_visible_rect().size
		var pixels:=body.distance_to(world)*1280.
		_ok(pixels<.25,"стык на "+str(degree))
		_ok(cord._claw.global_position.distance_to(p.hook)<.001 and p.hooked,"контакт со льдом")
		print("Угол %.0f° · ошибка выхода %.4f пикс. на 1280"%[degree,pixels])
		_snap("11_fov%d"%int(degree))
	p.camera.fov=optic
	game.open_menu("pause")
	await _frames(4)
	_ok(not p.cable.visible and not p.cable._frame.visible and not p.cable._claw.is_visible_in_tree(),"пауза скрывает узлы")
	game.close_menu()
	await _frames(5)
	_ok(p.cable.visible and p.cable._frame.visible and p.cable._claw.is_visible_in_tree(),"снова видны узлы")
	for i in [3,5,7,9]:
		await _tool(i)
		await _frames(19)
		_snap("12_tool%d"%i)
		_ok(p.hooked and p.anchor.hanging,"смена инструмента")
	_press("winch")
	await _frames(6)
	_ok(not p.cable._frame.visible and not p.cable._claw.is_visible_in_tree(),"отпускание скрывает узлы")

func _quarry() -> void:
	await _fresh("Монолит у депо",SUSPEND+["hook_reach","hook_magnet"])
	_ok(run.improve("power"),"усиление")
	_buy(["hook_hammer"])
	# Открываем полигон как в партии после финала. Объём создаётся
	# штатной процедурой поставки, повредить его можно только контактом.
	run.d.won=true
	_ok(run.order_ice(0,5),"поставка")
	await _at(Vector3(7.81,.06,20.),Vector3(1.,3.84,20.))
	var p=game.player
	if not _ok(not p.probe.is_empty() and p.probe.collider.get_meta("ice_id",-77)==-1,"луч на монолите"):return
	var initial:float=game.route.monolith.remaining_kg()
	_press("winch")
	await _stable()
	var kg:float=S.weight(run.d.bag)
	print("Полигон · ",p.hook," · получено %.3f кг · убыль %.3f кг · подвес "%[kg,initial-game.route.monolith.remaining_kg()],p.anchor.hanging)
	_ok(run.d.quarry.kg==kg and kg>.001 and run.d.bag[5]==kg,"полярный лёд полигона")
	_ok(absf(initial-game.route.monolith.remaining_kg()-kg)<.002,"масса полигона")
	_ok(run.d.train==0.,"прогресс вагонов не меняется")
	_mass()
	if not _ok(p.hooked and p.anchor.hanging,"удержание на монолите"):return
	await _face(p.hook+Vector3(.0,-.52,-.74))
	await _frames(116)
	_snap("13_quarry")
	_ok(game.save_game() and game.begin(true),"запись полигона")
	await _frames(18)
	_ok(game.player.hooked and game.player.anchor.index==-1 and run.d.quarry.kg==kg,"подвес на прежней глыбе")
	run.d.anchor.batch+=5
	_ok(game.save_game() and game.begin(true),"чужая партия")
	await _frames(18)
	_ok(not game.player.hooked and run.d.quarry.kg==kg,"зацеп не перескакивает на новую поставку")
	_mass()

func _surface() -> void:
	await _fresh("Стекло, решётка и крыша",["hook_reach","hook_magnet","hook_brake"])
	for i in 6:_ok(run.improve("bag"),"вместимость")
	_buy(["field_bag","field_bag","field_bag"])
	await _tool(3)
	var p=game.player
	var glass:=Vector3(1.523,2.54,2.10)
	await _at(Vector3(4.,.02,2.1),glass)
	_press("primary")
	await _frames(48)
	await _face(glass)
	print("Стекло · ",p.probe.get("position",Vector3.ZERO))
	_ok(not p.probe.is_empty() and not p.probe.collider.has_meta("ice_id"),"расчищенное окно")
	_press("winch")
	_ok(not p.hooked,"стекло не магнитится")
	await _face(Vector3(1.523,2.54,1.97))
	_press("winch")
	_ok(p.hooked and p.anchor.metal,"стальной прут")
	_press("winch")
	_ok(not p.anchor.braking,"отмена до контакта")
	_mass()
	var roof:=Vector3(.0,4.0,-2.36)
	await _at(Vector3(.0,5.51,-.85),roof)
	await _frames(52)
	await _face(roof)
	var start:Vector3=p.position
	for hit in 3:
		if p.probe.is_empty() or not p.probe.collider.has_meta("ice_id"):break
		_press("primary")
		await _frames(43)
		await _face(roof)
	var metal:Dictionary=p.probe
	print("Крыша · ",metal.get("position",Vector3.ZERO)," · запас ",S.weight(run.d.bag))
	if not _ok(p.anchor._metal_index(metal)==0,"открытая крыша"):return
	_press("winch")
	_ok(p.hooked and p.anchor.metal,"опора на крыше")
	await _frames(98)
	print("Переход по крыше · ",start.distance_to(p.position)," м")
	_ok(p.position.distance_to(start)>.6 and not p.hooked and p.is_on_floor(),"подтягивание по крыше")
	_mass()

func _engine() -> void:
	await _fresh("Локомотивы",SUSPEND+["hook_reach","hook_magnet"])
	for i in 6:_ok(run.improve("bag"),"вместимость")
	_buy(["field_bag","field_bag","field_bag"])
	_ok(run.improve("tank"),"бункер")
	await _tool(3)
	var p=game.player
	for idx in [249,499]:
		var z:float=-20.*idx+2.2
		var wall:=Vector3(1.82,3.46,z)
		await _at(Vector3(4.,.02,z),wall)
		if not _ok(game.logistics.build(1,Vector3(7.91,.0,z)),"контейнер у локомотива"):continue
		var original:float=game.route.fields[idx].remaining_kg()
		var mined:float=run.d.mined
		for i in 8:
			if p.probe.is_empty() or not p.probe.collider.has_meta("ice_id"):break
			_press("primary")
			await _frames(54)
			await _face(wall)
			_press("transfer")
			_mass()
		var kg:float=run.d.mined-mined
		print("Локомотив № %d · скол %.3f кг · точка "%[idx+1,kg],p.probe.get("position",Vector3.ZERO))
		_ok(absf(original-game.route.fields[idx].remaining_kg()-kg)<.003,"действительная выемка")
		if not _ok(p.anchor._metal_index(p.probe)==idx,"сталь локомотива"):continue
		_press("winch")
		if "trace" in flags:
			for j in 128:
				await physics_frame
				if j%8==0:_trace(j)
		else:await _stable()
		_ok(p.hooked and p.anchor.metal and p.anchor.hanging,"зацеп за локомотив")
		await _face(p.hook)
		_ok(p.anchor._metal_index(p.look_ray(6.))==idx,"сквозной просвет к лапе")
		await _face(p.hook+Vector3(.0,-.24,-.35))
		await _frames(108)
		_snap("14_engine%d"%idx)
		_mass()
		_press("winch")
