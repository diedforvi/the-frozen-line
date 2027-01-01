extends "res://tests/halt_journey.gd"
## Заезд от №409 до №500 без смены машины или пополнения груза извне.
## Сначала запустить с -- regular. Затем -- local, чтобы сравнить с ним.
## Дополнительный режим -- skip даёт обе награды и оставляет их без дела.
## В каждом случае работают прежние рейки, рамы и обычная головка.
## Флаг reopen после имени режима заново открывает его итоговый слот.
const Sample=preload("res://tests/halt_lake_work.gd")
const Results="res://.cache/halt_lake_work/"
## Флаг visit у local и skip заменяет готовые разрешения двумя поездками
## через карту, пешим подходом и работой с приборами. В контрольном
## regular visit есть такой же доступ к карте, но без заезда во двор.
var result_dir:=Results
var elapsed_ticks:=0

func _trace()->void:
	# В полном рейсе дополнительные участки попадают в towns.json.
	# Полевой отчёт по озеру по-прежнему содержит их и в общем списке.
	for section in extra:
		spans.append({"type":"Кожух" if SLEEVES.has(section[0]-1) else "Скоба с оптикой",
			"first":section[0],"last":section[1],"mine":section[2],"seconds":section[3],"premiums":section[4]})
	spans.sort_custom(func(a,b):return a.first<b.first)
	super()

func go()->void:
	seed(78192)
	var args:=OS.get_cmdline_user_args()
	use_local_equipment="local" in args
	tag="local" if use_local_equipment else ("skip" if "skip" in args else "regular")
	var with_map:="visit" in args
	itinerary=[6,7] if with_map and tag!="regular" else []
	if with_map:result_dir="user://halt_lake_work/visits/"
	var slot:="user://halt_lake_work/"+("visits/" if with_map else "")+"route_"+tag+"/"
	folder=result_dir+"route_"+tag+"/"
	for path in [folder,slot]:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path))
	scene=load("res://main.tscn").instantiate()
	scene.test_mode=true
	root.add_child(scene)
	scene.set_process_input(false)
	scene.prefs.defaults()
	scene.prefs.save_path=slot+"settings.cfg"
	scene.prefs.opts.autosave=false
	scene.configure()
	session=scene.run
	session.save_path=slot+"route.sav"
	if "reopen" in args:
		await _reopen()
		return
	if not scene.begin():
		quit(2)
		return
	Sample.prepare(scene,408,-C.STEP*408+15.,tag!="regular" and not with_map)
	if with_map:
		session.d.mods.post=true
		for n in [6,7]:session.d.halts[n].visited=false
	player=scene.player
	smelter=session.d.stations[0]
	started=Time.get_ticks_msec()
	tick_sec=1./Engine.physics_ticks_per_second
	machine=5
	hood_map=Sample.H
	first_drive=session.d.cleared
	session.transaction.connect(_receipt)
	await _advance(32)
	line_initial=_now()
	base_elapsed=session.d.elapsed
	var first_tick:=frames
	await _all()
	elapsed_ticks=frames-first_tick
	_neutral()
	var elapsed:float=session.d.elapsed-base_elapsed
	if not failed:
		for t in 1700:
			if session.d.mined-session.d.sold<.001:break
			await _ticks()
		_inventory()
		await _check_save()
	if not failed:_compare(elapsed)
	_trace()
	_flush()
	if failed:printerr("НЕУДАЧА ",failed)
	scene.queue_free()
	await process_frame
	await process_frame
	quit(0 if not failed else 2)

func _reopen()->void:
	var source:=folder+"summary.json"
	if not FileAccess.file_exists(source) or not scene.begin(true) or session.from_backup:
		printerr("Не загружена партия ",tag)
		quit(2)
		return
	var saved:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(source))
	player=scene.player
	smelter=session.d.stations[0]
	started=Time.get_ticks_msec()
	session.transaction.connect(_receipt)
	var d:Dictionary=session.d
	var stock:Array=d.production.duplicate()
	_inventory()
	await _advance(120)
	_inventory()
	if d.cleared!=500 or d.riding!=5 or d.production!=stock:_fail("Состояние состава и машины")
	if absf(d.money-saved.cash)>.01 or rewards.size()>0:_fail("После перезапуска изменилась касса")
	for n in [6,7]:
		if d.halts[n].done!=(tag!="regular"):_fail("Разрешение на оборудование")
	if failed:printerr("НЕУДАЧА ",failed)
	else:print("Перезапуск ",tag," · 500/500 · без новых выплат")
	scene.queue_free()
	await process_frame
	await process_frame
	quit(0 if not failed else 2)

func _compare(elapsed:float)->void:
	var d:Dictionary=session.d
	var ice:Array=d.production.duplicate()
	ice[2]-=Sample.START_LITRES
	var value:=.0
	for k in 6:value+=ice[k]*session.price_per_litre(k)
	for i in range(408,500):
		var prize:=150+C.zone(i)*155+60*22
		if rewards.get(i)!=prize:_fail("Премия у № %03d"%(i+1))
		value+=prize
		ice[C.sort_id(i)]+=d.cars.get(i,{}).get("rime_kg",.0)
	if rewards.size()!=92 or absf(d.money-value)>.01:_fail("Премии и продажа по сортам")
	if absf(d.mined-d.sold)>.001 or session.from_backup:_fail("Загрузка после расчёта")
	var end:=0
	var brief:=0
	var timeline:=[]
	for stop in work_stats:
		timeline.append([stop[0],stop[3]])
		if stop[0]>450:
			end+=1
			if stop[3]<=120:brief+=1
	if excursions.size()!=itinerary.size():_fail("Количество поездок через карту")
	var visit_ticks:=0
	var visit_active:=0.
	var probe_ticks:=0
	for trip in excursions:
		visit_ticks+=trip.ticks
		visit_active+=trip.active
		probe_ticks+=trip.check_ticks
	# Убираем из сравнения время дополнительных контрольных загрузок после дворов.
	var field_seconds:float=elapsed-visit_active-probe_ticks*tick_sec
	if absf((elapsed_ticks-probe_ticks-visit_ticks)*tick_sec-field_seconds)>.04:
		_fail("Разошлось время в пути и на участке")
	if extra.size()!=(4 if use_local_equipment else 0):_fail("Количество дополнительных участков")
	var summary:={"hz":Engine.physics_ticks_per_second,"total_ticks":elapsed_ticks,"probe_ticks":probe_ticks,
		"visits":excursions,"visit_seconds":visit_ticks*tick_sec,"field_seconds":field_seconds,
		"total_seconds":(elapsed_ticks-probe_ticks)*tick_sec,
		"route":tag,"all":work_stats.size(),"last50":end,"short50":brief,
		"elapsed":elapsed,"settled":d.elapsed-base_elapsed,"ice":ice,"cash":d.money,
		"checks":verifications,"error":balance_err,"water":water_error,"loads":checkpoint,
		"pairs":double_strokes,"jets":hood_shots,"awards":rewards.size(),"timeline":timeline}
	if tag!="regular":
		var source:=result_dir+"route_regular/summary.json"
		if not FileAccess.file_exists(source):
			_fail("Требуется исходный проезд с -- regular")
			return
		var baseline:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(source))
		for k in 6:
			if absf(ice[k]-baseline.ice[k])>.001:_fail("Масса вместе с изморозью · "+C.ICE[k])
		if use_local_equipment:
			if end>=baseline.last50 or brief>=baseline.short50 or field_seconds>=baseline.elapsed:
				_fail("Нет выигрыша у озера")
			if double_strokes!=5 or hood_shots!=56:_fail("Пуски и выемки")
		# Время наведения старого рычага может различаться на несколько
		# тактов. Для обычной головки сверяем каждый номер и длительность.
		else:
			if timeline.size()!=baseline.timeline.size() or absf(d.money-baseline.cash)>.01 or double_strokes or hood_shots:
				_fail("Открытое оборудование изменило обычный заезд")
				return
			for j in timeline.size():
				var old:Array=baseline.timeline[j]
				if timeline[j]!=[int(old[0]),int(old[1])]:_fail("Изменилась работа у № %03d"%int(old[0]))
	if failed:return
	print("Замер №409–500 · ",summary)
	var log:=FileAccess.open(folder+"summary.json",FileAccess.WRITE)
	log.store_string(JSON.stringify(summary,"\t"))
	log.close()
