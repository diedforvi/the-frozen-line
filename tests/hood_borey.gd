extends "res://tests/tech_safety.gd"
## Проверка на двух машинах. Исходная копия № 108, «Борей» вызывается
## через меню техники. Для рукояти крыши выбирается действительный лёд.
## Варианты: borey либо roof partial и borey roof partial.
func _run()->void:
	if "borey" in flags:
		# Оставляем «Вихрь» в стороне от сопел, чтобы не перекрыть задний ход.
		await _move(-C.STEP*first+39.,1.,true)
		await _seat()
	if faults:return
	var h=fleet.comb.hood
	if "roof" in flags:
		await _move(-first*C.STEP,.95,true)
		target=Vector3(1.95,2.1,-first*C.STEP)
		await _watch(67)
		var probe:Dictionary=game.player.probe
		_ok(not probe.is_empty() and probe.collider.get_meta("ice_id",-1)==first,"прицел на лёд у борта")
		_ok(not h.info.is_empty() and not h.info.ready,"прицел и прибор")
		var before:float=run.d.mined
		_key("jump",true)
		_key("secondary",true)
		await _step(6)
		_ok(not h.active and h.shots==0 and not fleet.comb.held,"не перехватить управление")
		_ok(fleet.target.y>4. and run.d.mined>before,"снять лёд с крыши")
		_release()
		return
	if not _ok(run.d.riding==4,"в кабине «Борея»"):return
	# На новом месте сначала оставляем пространство для набора давления.
	await _move(-C.STEP*first+26.,1.1,true)
	if faults:return
	for q in 51:
		_aim(game.player.camera.global_position+Vector3(-.14,.28,-5.),.128)
		await _step()
	if not _ok(h.info.get("ready",false),"прибор у первой форсунки"):return
	_key("jump",true)
	_key("secondary",true)
	_key("sprint",true)
	var kg:float=run.d.mined
	await _step(38)
	_ok(h.active and h.charge>.95 and h.shots==0 and run.d.mined==kg,"давление на стоянке")
	var end:float=-C.STEP*last-6.4
	var parked:=false
	var top:=.0
	for tick in 2400:
		if faults:return
		if v.pos.z-end-fleet.speed*fleet.speed/(2.*run.amount("pilot_brake"))<.3:parked=true
		_key("north",not parked)
		if tick%12==0:_key("sprint",h.info.get("ask",false))
		if h.active:top=maxf(top,absf(fleet.speed))
		await _step()
		if parked and absf(fleet.speed)<.001:break
	_release()
	_ok(parked and absf(v.pos.z-end)<2.,"конец кожуха")
	_ok(h.shots==(last-first+1)*4 and h.wide_kg>0. and h.deep_kg>0.,"обе ступени и четыре среза")
	_ok(top>9.2 and top<=18.51,"доступная скорость")
	_ok(absf(h.total-run.d.mined+kg)<.001 and fleet.run.d.rail_frame.is_empty(),"получено только из паровой секции")
	print("«Борей» · %d струй, %.3f кг, максимум %.2f км/ч"%[h.shots,h.total,top*3.6])
