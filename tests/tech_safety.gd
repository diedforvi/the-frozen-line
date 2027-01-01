extends "res://tests/tech_frame.gd"
## Дополнительные варианты без присвоения предметов и льда.
## Машину подаём штатным вызовом. Для второго привода выходим к пульту.
func _walk(point:Vector3)->void:
	var p=game.player
	for tick in 264:
		if faults:return
		var via:Vector3=point-p.position
		via.y=.0
		if via.length()<.39:break
		_aim(p.camera.global_position+via.normalized()*3.,.135)
		var heading:Vector3=-p.camera.global_basis.z
		_key("north",heading.dot(via.normalized())>.945)
		_key("sprint",via.length()>1.5)
		await _step()
	_release()
	await _step(9)
	_ok(Vector2(point.x,point.z).distance_to(Vector2(p.position.x,p.position.z))<.72,"проход пешком "+str(p.position)+" к "+str(point))

func _tool(id:int)->void:
	var key:=InputEventKey.new()
	key.physical_keycode=KEY_0 if id==9 else KEY_1+id
	key.pressed=true
	game._input(key)
	key.pressed=false
	game._input(key)
	_ok(run.d.tool==id,"подключение инструмента "+str(id))

func _on_foot()->void:
	_press("interact")
	await _step(8)
	_ok(run.d.riding<0,"выход из машины")

func _seat()->void:
	if run.d.riding>=0:await _on_foot()
	if "echo" in flags:_tool(8)
	if "plain" in flags:_tool(0)
	if "borey" in flags:
		_press("tech")
		game.ui._action("call",4)
		await _step(12)
		v=run.vehicle(4)
		_ok(not v.is_empty(),"«Борей» существует")
		await _walk(Vector3(9.49,.0,v.pos.z))
	for q in 28:
		_aim(v.pos+Vector3.UP*1.16,.124)
		await _step()
	if faults:return
	_press("interact")
	await _step(9)
	_ok(run.d.riding==v.kind,"сели в "+C.VEHICLES[v.kind][0])
	_relink()

func _second()->void:
	await _on_foot()
	_tool(9 if outcome.drive==8 else 8)
	await _walk(Vector3(9.53,.0,target.z))
	await _walk(Vector3(3.84,.0,target.z))
	for q in 8:
		_aim(target,.132)
		await _step()
	if faults:return
	var part:Dictionary=game.player.cross
	_ok(Rail.lever_at(part,first)==dir,"дотянулись до пульта")
	_press("interact")
	await _step(3)
	_ok(run.d.rail_frame.get("mode",0)==Rail.PAIRED,"оба привода на раме")
	print("Пара · ",run.d.rail_frame)
	outcome.paired=true

func _ordinary()->void:
	await _move(-first*C.STEP,.95,true)
	target=Vector3(1.95,2.1,-first*C.STEP)
	await _watch(59)
	var player=game.player
	_ok(not player.probe.is_empty() and player.probe.collider.get_meta("ice_id",-1)==first,"прицел на лёд у борта")
	if "rolling" in flags:
		var warning:Dictionary=fleet.comb.sign_ahead()
		_ok(not warning.is_empty() and not warning.ready,"ручное наведение перед гребёнкой")
		_key("jump",true)
	_key("secondary",true)
	await _step(6)
	_ok(not fleet.comb.held and run.d.comb_kg==at_start.comb_kg,"гребёнка не перехватила крышу")
	_ok(run.d.rail_frame.is_empty() and run.d.rail_kg==at_start.rail_kg,"нет непрошеного пуска")
	_ok(fleet.target.y>4. and run.d.mined>at_start.mined,"верхняя кромка снята")
	_release()

func _run()->void:
	if "roof" in flags:
		await _ordinary()
		return
	if "echo" in flags or "plain" in flags or "borey" in flags:await _seat()
	if faults:return
	await _prepare()
	if faults:return
	if "manual" in flags:
		# Обычное нажатие снаружи осталось доступно.
		await _on_foot()
		await _walk(Vector3(9.53,.0,target.z))
		await _walk(Vector3(3.84,.0,target.z))
		for q in 9:
			_aim(target,.132)
			await _step()
		_press("interact")
		await _step(3)
		_ok(run.d.rail_frame.get("mode",-1)==run.d.tool,"пуск рукой")
		outcome.drive=run.d.tool
	else:
		await _engage()
		if "pair" in flags and not faults:await _second()
	if faults:return
	_record("на_позиции")
	await _reload("дополнительный привод")
	for tick in 3200:
		if faults or run.d.rail_frame.is_empty():break
		await _step()
		if "crowded" in flags and not outcome.has("full") and S.weight(v.stock)>439000.:
			outcome.full=tick
			await _reload("полный кузов")
		if tick%120==0:
			var a:Dictionary=run.d.rail_frame
			print("Кузов ",S.weight(v.stock)," кг, ход ",a.get("step",-1)," / ",a.get("slice",-1))
	_ok(run.d.rail_frame.is_empty() and run.d.rail_kg>at_start.rail_kg,"рамой пройден участок")
	_ok(run.d.comb_kg==at_start.comb_kg,"гребёнка не работала")
	if "crowded" in flags:
		var cap:float=C.VEHICLES[v.kind][2]*run.value("cargo")
		_ok(peak>cap*.985 and peak<=cap+.001,"почти полный кузов при работе "+str(peak))
	print("Максимум в кузове ",peak," кг")
