extends "res://tests/tech_safety.gd"
## Изолированные испытания удержания напряжения на технике. Параметр
## locked сохраняет текущий допуск в любой скопированной старой партии.
## Проверка перезапуска рамы использует два явно заданных этапа связи.
const H=preload("res://core/steam_hood.gd")

func _stage(n:int)->void:
	var line:Dictionary=run.d.chapter.line
	line.done=n
	line.pending=-1
	line.held.clear()
	game.route.release_head()

func _limits()->void:
	var chapter:Dictionary=run.d.chapter
	var old:Dictionary=chapter.duplicate(true)
	var stage_data:Dictionary=run.d.duplicate(true)
	stage_data.progress={}
	var copy:=S.new()
	copy.d=stage_data
	var permitted:=Rail.new(copy)
	for step in 8:
		stage_data.chapter.line.done=step
		var edge:int=S.Chapter.limit(stage_data)
		for base in Rail.POSTS:
			for way in [-1,1]:
				for mode in [0,8,9,Rail.PAIRED]:
					var sequence:=0
					for q in Rail.reach(base,mode)+1:
						if base+q*way>=edge:break
						sequence+=1
					var n:int=permitted.permitted(base,way,mode)
					_ok(sequence==n,"предел пуска по номеру, стороне и усилению")
	_ok(run.d.chapter==old,"прогноз не меняет главу")

func _locked_motion()->void:
	var stalled:float=run.d.mined
	if "backward" in flags:
		await _move(-C.STEP*first-45.,.96,true)
		_key("south",true)
	else:_key("north",true)
	var hood:bool=H.zone(first)>=0
	var was_locked:=false
	var start:float=v.pos.z
	for tick in 280:
		if faults:return
		var meter:Dictionary=fleet.comb.hood.info if hood else fleet.reading().comb
		if not meter.is_empty() and meter.get("locked",false):
			was_locked=true
			_key("jump",true)
			_key("secondary",true)
		if tick%40==0:
			_ok(not fleet.comb.held and not fleet.comb.hood.active,"закрытый механизм не перехватывает руль")
		await _step()
		if absf(v.pos.z-start)>35.:break
	_release()
	_ok(was_locked and absf(v.pos.z-start)>25.,"знак на приборе, есть движение")
	_ok(run.d.mined==stalled and fleet.comb.hood.shots==0,"под напряжением нет среза")
	print("Запрет · ",first+1," · Сдвиг ",v.pos.z-start," м · кг ",run.d.mined-stalled)

func _locked_lever()->void:
	var start:float=run.d.mined
	await _move(-C.STEP*first+8.2,.92,true)
	for way in [-1,1]:
		target=Rail.plate(first,way)
		await _watch(41)
		var data:Dictionary=fleet.comb.selector.info
		if not _ok(data.get("state","")=="live" and data.direction==way,"кабель у обоих рычагов"):return
		_key("jump",true)
		_key("secondary",true)
		await _watch(101)
		_release()
		await _watch(3)
		_ok(run.d.rail_frame.is_empty() and run.d.mined==start,"без запуска и оплаты")
	_ok(game.route.rails.permitted(first,1,8)==0,"длинное плечо недоступно")

func _waiting()->void:
	# У № 361 вправо до конца предпоследней дуги экипаж может
	# обработать девять вагонов. «Эхо» захватывает ещё четыре.
	_stage(4)
	if not _ok(S.Chapter.limit(run.d)==369,"стенд на рубеже № 369"):return
	await _seat()
	await _prepare()
	await _engage()
	if faults:return
	if "pair" in flags:await _second()
	if faults:return
	for q in 1650:
		if faults or run.d.rail_frame.get("phase","")=="live":break
		await _step()
	var a:Dictionary=run.d.rail_frame
	if not _ok(a.get("phase","")=="live","каретка ждёт при действующем кабеле"):return
	_ok(a.base+a.dir*a.step==369 and run.d.cleared==369 and paid.size()==9,"предел № 369")
	_ok(run.clear_fraction(369)==.0,"лёд за границей не срезан")
	var saved:Dictionary=a.duplicate(true)
	var kg:float=run.d.mined
	await _reload("рама ждёт")
	await _step(86)
	_ok(run.d.rail_frame==saved and run.d.mined==kg,"после загрузки остаётся ждать, без добычи")
	var waiting:float=run.d.mined-kg
	_stage(5)
	for q in 1100:
		if faults or run.d.rail_frame.is_empty():break
		await _step()
	_ok(run.d.rail_frame.is_empty() and run.d.cleared==373 and paid.size()==13,"возобновление со следующего вагона")
	print("Граница · 9 вагонов, затем 4 · во время ожидания %.6f кг, после связи %.6f кг"%[waiting,run.d.mined-kg])

func _run()->void:
	_ok("locked" in flags,"испытание со штатной загрузкой")
	_limits()
	if faults:return
	if "wait" in flags:await _waiting()
	elif first in Rail.POSTS:await _locked_lever()
	else:await _locked_motion()
