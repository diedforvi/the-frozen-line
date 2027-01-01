extends "res://tests/expedition.gd"
## Продолжение умеренной ветки с «Эхо» или ротором. Обычный маршрут
## выполняет личные действия у № 001, 032 и 100 и отвечает по рации,
## когда собраны улики. С флагом detour водитель всегда сначала пробует
## пройти дальше. Открывает только рацию, журнал не используется.
const L=preload("res://train/layout.gd")
const TEST_SAVE="user://route_all_test.sav"
const LATE_SAVE="user://route_detour_test.sav"
const STORY_STOPS={0:"switch",31:"phone",99:"exchange"}
var line_story:=false
var crossing=preload("res://tests/through_line.gd").new(self)
var chapter_stops:=[]
var story_seconds:=.0
var story_in_play:=.0
var story_jumps:=0
var water_error:=.0
var line_initial:={}
var line_midpoint:=.0
var trip_result:={}
var stages:=[]
var work_stats:=[]
var machine:int=4
var first_cleared:=0
var completed_at:=0.
var delay:=0.
var checkpoint:=0
var stall:=0
var base_elapsed:=0.
var forks:=false
var verifications:=0
var balance_err:=0.
# Контрольный слот непосредственно перед каждым пультом и началом рейки.
# Обычный маршрут с этими же настройками едет без специального привода.
var branch_points:=[3,76,108,138,175,191,205,228,256,293,320,335,360,380,381,412,433,470,487,499]

func go() -> void:
	var args:=OS.get_cmdline_user_args()
	var profile:="mixedChapter" if FileAccess.file_exists("user://expedition_mixedChapter.sav") else "mixed3"
	for argument in args:
		if argument not in ["forks","detour","tactics","right","duet"]:profile=argument
	line_story="detour" not in args
	var route_file:=TEST_SAVE if line_story else LATE_SAVE
	if not profile.is_valid_identifier(): quit(2); return
	var resume:=profile=="resume"
	forks="forks" in args
	goal=9
	graphical=false
	folder="user://route_all_test/" if line_story else "user://route_detour_test/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	scene=load("res://main.tscn").instantiate()
	scene.test_mode=true
	root.add_child(scene)
	scene.run.save_path=route_file if resume else ("user://expedition_"+profile+".sav")
	if not scene.begin(true) or scene.run.d.tool not in [8,9] or scene.run.from_backup:
		printerr("Требуется основное сохранение tests/expedition.gd с «Эхо» или ротором")
		quit(2)
		return
	session=scene.run
	session.save_path=route_file
	player=scene.player
	smelter=session.d.stations[0]
	started=Time.get_ticks_msec()
	tick_sec=1./Engine.physics_ticks_per_second
	speed_scale=1.22
	base_elapsed=session.d.elapsed
	Engine.max_fps=0
	print("Начало  ",session.d.player,"  ", session.d.money, "   ", session.d.sold, "   ",session.d.elapsed,"  ",profile,"   ","по пути" if line_story else "до ограждения")
	line_initial=_now()
	_inventory()
	await _advance(32)
	if session.d.tool==8:
		tag=profile
		# После загрузки курсор снова у ближнего торца текущего вагона.
		# Дальше идём по правому борту тем же вводом, что в экспедиции.
		aim_count=1
		last_target=Vector3(1.95,2.3,-C.STEP*C.index_at(player.position.z)+9.1)
		await _step_to(9)
		targets.clear()
		if failed=="":_stage_done("Покупка ротора")
	if failed=="" and (not resume or session.d.vehicles.is_empty()): await _earn()
	if failed.is_empty(): await _all()
	if failed.is_empty(): await _cabin()
	_release()
	Input.action_release("primary")
	_trace()
	if not failed.is_empty():
		printerr("НЕУДАЧА ",failed," ",_now()," riding ",session.d.riding)
	else: print("ГОТОВО ",session.d.cleared," за ",session.d.elapsed," с в полях. ",frames*tick_sec," с от загрузки с учётом меню. По часам ",(Time.get_ticks_msec()-started)*.001)
	quit(0 if failed.is_empty() else 2)

func _trace() -> void:
	var file:=FileAccess.open(folder+"complete.json",FileAccess.WRITE)
	file.store_string(JSON.stringify({"version":Engine.get_version_info().string,"steps":stages,"seconds":frames*tick_sec,"initial":base_elapsed,
		"en_route":line_story,"initial_state":line_initial,"chapter_visits":chapter_stops,"chapter_time":story_seconds,
		"chapter_active":story_in_play,"chapter_jumps":story_jumps,"chapter_complete":session.d.chapter.exchange,
		"line_events":crossing.events,"line_inputs":crossing.interruptions,"line_checks":crossing.checks,
		"journal_frames":crossing.book_ticks,"line_entries":crossing.panel_entries,
		"line_step":crossing.stage(),"history":session.d.chapter.get("line",{}).get("visits",[]),
		"motion_midpoint":line_midpoint,"final_trip":trip_result,"water_error":water_error,
		"stops":work_stats,"now":_now(),"error":failed,"won":session.d.won,"ride":session.d.ride_played,"zones":session.d.zone_clear,"loads":checkpoint,"checked_sorts":verifications,"max_error":balance_err,"produced":session.d.production,"processed":session.d.processed},"\t"))
	file.close()

func _inventory() -> void:
	for k in range(6):
		var tally:float=session.d.processed[k]+session.d.bag[k]
		for s in session.d.stations+session.d.vehicles+[session.d.swift]+session.d.swift.get("wing",[]):
			tally+=s.stock[k]
			if s.stock[k]<-.00001:_fail("Отрицательная масса у "+str(s.get("id","")))
		verifications+=1
		var variation:=absf(tally-session.d.production[k])
		balance_err=maxf(variation,balance_err)
		if variation>.001:_fail("Потери сорта "+C.ICE[k]+" "+str(variation)+" кг")
	if absf(S.weight(session.d.processed)-session.d.melted)>.001:_fail("Расхождение при плавке")
	if absf(S.weight(session.d.production)-session.d.mined)>.001:_fail("Расхождение при добыче")
	var water:float=session.d.sold
	for device in session.d.stations+session.d.vehicles:
		water+=device.water
		if device.water<-.00001:_fail("Отрицательный остаток воды")
	water_error=maxf(water_error,absf(water-session.d.melted))
	if water_error>.001:_fail("Потери воды между плавкой и продажей")

func _stage_done(message:String) -> void:
	_inventory()
	print(message,"  ",session.d.cleared,"/500  ",roundi(session.d.elapsed)," с  ",C.money(session.d.money),"  ",C.mass(session.d.sold))
	stages.append([message,session.d.cleared,session.d.elapsed,frames,session.d.money,session.d.sold,player.position,session.d.riding])
	_trace()

func _earn() -> void:
	cursor_z=player.position.z-4.
	aim_count=4
	var need:int=C.VEHICLES[4][1]
	var start:=frames
	while session.d.money<need and failed.is_empty():
		await _manual()
		if failed.is_empty(): await _sales(need)
		if frames-start>36000: _fail("До комбайна слишком долго")
	if not failed.is_empty(): return
	while S.weight(smelter.stock)>.003 and failed.is_empty(): await _advance()
	_stage_done("Накоплено на «Борей»")
	scene.open_menu("map")
	await _advance(215)
	scene.travel(0)
	await _advance(50)
	# Ставим оборудование у начала пути, позади стартовой позиции.
	scene.open_menu("network",0)
	await _advance(196)
	if not scene.logistics.relocate(0,player.position): _fail("Нет места для плавильни");return
	scene.close_menu()
	await _vehicle(4)
	await _check_save()

func _check_save() -> void:
	if not failed.is_empty():return
	_release()
	Input.action_release("primary")
	await _advance(42)
	_inventory()
	var snapshot:=_now()
	var chapter:Dictionary=session.d.chapter.duplicate(true)
	var inventory:Array=[session.d.production.duplicate(),session.d.processed.duplicate(),session.d.stations.duplicate(true),session.d.vehicles.duplicate(true),session.d.bag.duplicate(),session.d.money]
	var i:int=session.d.riding
	if not scene.save_game() or not scene.begin(true):
		_fail("Ошибка контрольного сохранения")
		return
	player=scene.player
	session=scene.run
	smelter=session.d.stations[0]
	_check_restored(snapshot)
	if inventory!=[session.d.production,session.d.processed,session.d.stations,session.d.vehicles,session.d.bag,session.d.money]:
		_fail("Баланс, груз или машины изменились при загрузке")
	if session.d.riding!=i: _fail("Не восстановилась машина")
	if session.d.chapter!=chapter: _fail("Не восстановились действия в главе")
	await _advance(24)
	checkpoint+=1
	_stage_done("Загрузка партии №%d" % checkpoint)

func _vehicle(id:int) -> void:
	if not failed.is_empty(): return
	if session.d.riding>=0:
		_press("interact")
		await _advance(28)
	_press("tech")
	await _advance(235)
	scene.ui._action("call",id)
	var v:Dictionary=session.vehicle(id)
	await _advance(22)
	if v.is_empty(): _fail("Нет машины после покупки");return
	var loc:Vector3=v.pos
	var diff:Vector3=player.position-loc
	diff.y=0.
	if diff.length()>3.5:
		var side:=signf(diff.z)
		var d:Vector3=scene.fleet.vehicles[id].size
		var point:=loc+Vector3(-d.x*.5-.85,0.,side*minf(1.0,d.z*.2))
		if absf(diff.x)<d.x*.5 and absf(diff.z)>d.z*.5:
			await _walk(Vector3(point.x,0.,player.position.z))
		await _walk(point)
	if not failed.is_empty():return
	await _aim(loc+Vector3.UP*1.35)
	await _advance(14)
	if player.cross.is_empty() or player.cross.collider.get_meta("action","")!="vehicle":
		_fail("Нет машины под прицелом %s  %s  %s" % [loc,player.position,player.cross]);return
	_press("interact")
	await _advance(18)
	if session.d.riding!=id: _fail("Не удалось сесть");return
	machine=id
	_stage_done("Покупка "+C.VEHICLES[id][0])

func _mods() -> void:
	for key in ["melt","melt","speed","speed","cargo","yield"]:
		var price:int=session.upgrade_cost(key)
		if price<0: continue
		if price>session.d.money: return
		scene.open_menu("upgrades")
		await _advance(136)
		if not session.improve(key): _fail("Не удалось улучшить "+key); return
		scene.close_menu()
	if session.d.money>=32900 and not session.d.mods.has("geyser"):
		scene.open_menu("upgrades")
		await _advance(107)
		if not session.prototype("geyser"): _fail("Не удалось установить «Гейзер»"); return
		scene.close_menu()
	if session.d.crystals>=S.Tech.EXTRAS.cutter[1] and not session.d.mods.has("cutter"):
		scene.open_menu("upgrades")
		await _advance(139)
		session.prototype("cutter")
		scene.close_menu()

func _detour(_i:int)->bool:
	return false

func _approach(i:int)->void:
	var before:=frames
	var v:Dictionary=session.vehicle(machine)
	var here:float=-i*C.STEP
	while absf(here-v.pos.z)>6. and failed.is_empty():
		var off:float=v.pos.z-here
		var speed:float=scene.fleet.speed
		var braking_distance:=speed*absf(speed)/52.
		if off-braking_distance>1.:
			Input.action_release("south")
			Input.action_press("north")
		elif off-braking_distance< -1.:
			Input.action_release("north")
			Input.action_press("south")
		else:
			Input.action_release("north")
			Input.action_release("south")
		await _ticks()
		if frames-before>900:
			_fail("Дорога к вагону %d заблокирована %s, цель %.1f" % [i+1,v.pos,here])
	_release()
	Input.action_release("south")

func _all() -> void:
	if session.d.riding<0:
		if session.d.cleared==500:return
		_fail("Нет активной машины");return
	machine=session.d.riding
	for i in range(C.COUNT):
		if not failed.is_empty():return
		if line_story:await crossing.early()
		if failed!="":return
		if session.d.progress.get(i,0.)>=1.: continue
		if forks and i in branch_points:
			_inventory()
			if not scene.save_game():_fail("Не записана развилка");return
			var prefix:="detour_" if session.save_path==LATE_SAVE else ""
			var path:=ProjectSettings.globalize_path("user://"+prefix+"crossing_%03d.sav"%i)
			if DirAccess.copy_absolute(ProjectSettings.globalize_path(session.save_path),path)!=OK:_fail("Копия развилки");return
		var before:=frames
		var kg:float=session.d.mined
		var sold_start:float=session.d.sold
		var work_before:=0
		# Участок может начинаться с рейки. Сначала проверяем кабель,
		# затем отдаём управление специализированному манёвру.
		if crossing.locked(i):
			await _approach(i)
			if failed!="":return
			work_before=await crossing.push(i)
			if failed!="":return
			while crossing.locked(i) and failed=="":
				await crossing.contact("на границе",i)
			if failed!="":return
		if await _detour(i):continue
		if failed!="":return
		await _approach(i)
		if failed!="":return
		var v:Dictionary=session.vehicle(machine)
		Input.action_press("primary")
		var at:=frames
		var last:float=session.d.mined
		stall=0
		var gone:=0
		while session.d.progress.get(i,0.)<1. and failed.is_empty():
			await _ticks()
			if not crossing.enabled and i==499 and session.d.chapter.crew_hold and not session.d.chapter.exchange:
				Input.action_release("primary")
				var off_duty:=frames
				await _case_trip()
				if not failed.is_empty():return
				gone+=frames-off_duty
				v=session.vehicle(machine)
				Input.action_press("primary")
				stall=0
				last=session.d.mined
			if last==session.d.mined: stall+=1
			else:
				stall=0
				last=session.d.mined
			if frames-at-gone>4900 or stall>1120:
				_fail("Гидравлика застыла у вагона %d, %s   %.4f, груз %.2f" % [i+1,v.pos,session.d.progress.get(i,0.),S.weight(v.stock)])
		Input.action_release("primary")
		if not failed.is_empty():return
		_inventory()
		work_stats.append([i+1,machine,frames-before,work_before+frames-at-gone,session.d.mined-kg,session.d.sold-sold_start,session.d.money])
		if (i+1)%10==0 or i<4 or i in C.START: _stage_done(C.NAMES[C.zone(i)]+" · вагон %03d" % (i+1))
		if line_story and i in STORY_STOPS and not S.Chapter.watched(session.d.chapter,STORY_STOPS[i]):
			await _case_on_route(i)
			if failed!="":return
		if (i+1)%50==0 or i==0: await _check_save()
		if i<4 or i%12==6: await _mods()
		# Новую машину берём с безопасной стороны через карту к следующему
		# посещённому вагону, избегая вызова сквозь снежный отвал.
		if machine==4 and session.d.money>=C.VEHICLES[5][1] and C.thickness(i)<1.3 and C.thickness(maxi(0,i-1))<1.7:
			await _vehicle(5)
			await _check_save()
	if not session.d.chapter.exchange or not S.Chapter.may_start(session.d): _fail("Нет разрешения у ключа")
	elif session.d.cleared!=500: _fail("Остались вагоны")
	elif absf(session.d.train-500.)>.0001: _fail("Неверный прогресс")
	else: _stage_done("Все вагоны освобождены")

func _ticks() -> void:
	var prev:Vector3=player.position
	await physics_frame
	frames+=1
	walked+=prev.distance_to(player.position)
	if Time.get_ticks_msec()-started>25*60*1000: _fail("Превышен предел времени заезда")

func _walk_inside(point:Vector3) -> void:
	var start:=frames
	var before:float=session.d.elapsed
	var limit:=300+ceili(point.distance_to(player.position)*18.)
	while failed.is_empty():
		var offset:Vector3=point-player.position
		offset.y=0.
		if offset.length()<.23: break
		if frames-start>limit:
			_fail("Заблокирован проход между %s и %s" % [player.position,point]); return
		if _pan(player.camera.global_position+offset.normalized()*3.5+Vector3.DOWN*.3): Input.action_press("north")
		else: _release()
		await _advance()
	_release()
	await _advance(12)
	travel+=session.d.elapsed-before

func _cabin() -> void:
	if session.d.riding>=0:
		_press("interact")
		await _advance(25)
	var base:=Vector3(0.,0.,-9980.)
	scene.open_menu("map")
	await _advance(196)
	scene.travel(499)
	await _advance(24)
	await _walk_inside(base+Vector3(3.43,0.,5.8))
	await _aim(base+L.HANDLE)
	await _advance(17)
	_press("interact")
	await _advance(67)
	if not session.d.cars[499].get("open",false):
		_fail("Дверь кабины не открывается");return
	await _walk_inside(base+Vector3(0.,0.,5.8))
	await _walk_inside(base+Vector3(0.,0.,-6.44))
	await _aim(base+L.IGNITION)
	await _advance(26)
	if player.cross.is_empty() or player.cross.collider.get_meta("action","")!="ignition":
		_fail("Ключ вне досягаемости %s" % [player.cross]);return
	if crossing.enabled and not session.d.chapter.line.doors:
		await crossing.play("gates")
		if failed!="":return
		if not session.d.chapter.line.doors or session.d.won:
			_fail("Пуск до личной проверки ворот");return
		await _aim(base+L.IGNITION)
		await _advance(10)
	_press("interact")
	await _advance(25)
	if scene.ui.page!="cinema" or not session.d.won: _fail("Поезд не тронулся");return
	await _advance(372)
	line_midpoint=-scene.route.train.position.z
	if line_midpoint<1.: _fail("Поезд стоит на месте")
	await _advance(405)
	if crossing.enabled and scene.ui.page=="line":
		await crossing.play("epilogue")
		if failed!="":return
	if scene.ui.page!="victory" or not session.d.ride_played: _fail("Нет итогового экрана");return
	scene.menu_command("back")
	await _advance(5)
	if scene.ui.page!="": _fail("Нельзя продолжить игру"); return
	await _check_save()
	if not session.d.won or not session.d.ride_played: _fail("Финал не сохранён")
	elif scene.ui.page!="" or session.d.riding>=0 or scene.route.train.position!=Vector3.ZERO:_fail("Неверное положение после рейса")
	elif player.collision_mask!=3 or player.collision_layer!=4 or not player.camera.current:_fail("Не возвращено управление")
	elif not session.d.chapter.exchange:_fail("Дело потеряно при возврате из рейса")
	else:
		trip_result={"sold":session.d.sold,"earned":session.d.earned,"cash":session.d.money,
			"free":true,"ride":session.d.ride_played,"movement":line_midpoint,"position":player.position}
		_stage_done("Состав тронулся, свободная игра доступна")


## Поздний возврат без подсчёта личного участия за работу комбайна.
## Вход через дверь, физический рычаг и трубка, переходы по журналу.
func _case_jump(index:int,back:=false)->void:
	if failed!="":return
	_press("worklog")
	await _advance(12)
	if scene.ui.page!="casebook":
		scene.ui._action("casebook",null)
		await _advance(10)
	if scene.ui.page!="casebook":_fail("Нет журнала");return
	if not scene.can_travel(index):_fail("Не пройдена линия до "+str(index+1));return
	story_jumps+=1
	scene.ui._action("case_return" if back else "case_travel",null)
	await _advance(40)
	if scene.ui.page!="" or C.index_at(player.position.z)!=index:
		_fail("Ошибка перехода в журнале "+str(index+1))

func _case_inside(index:int)->void:
	if failed!="":return
	var c:=Vector3(0.,0.,-20.*index)
	await _walk_inside(c+Vector3(3.43,0.,5.8))
	if not session.d.cars.get(index,{}).get("open",false):
		await _aim(scene.route.cars[index].handle_pos())
		await _advance(13)
		_press("interact")
		await _advance(73)
		if not session.d.cars.get(index,{}).get("open",false):
			_fail("Не открылась дверь "+str(index+1)+" "+scene.prompt());return
	await _walk_inside(c+Vector3(.06,0.,5.8))
	if not scene._in_saloon(index):_fail("Нет входа "+str(index+1))

func _case_id(id:String)->void:
	if failed!="":return
	await _advance(16)
	var expected:String={"switch":"breaker","phone":"handset","exchange":"patch_jack"}[id]
	if player.cross.is_empty() or player.cross.collider.get_meta("action","")!=expected:
		_fail("Прицел вне точки "+id+" "+str(player.cross));return
	if id in ["phone","exchange"] and player.cross.collider.get_meta("device_id",-1)!=1:
		_fail("Выбрана не та точка "+id);return
	_press("interact")
	if not scene.chapter.cinematic or scene.chapter.f.id!=id:_fail("Нет действия "+id+" "+scene.prompt());return
	await _advance(24)
	scene.menu_command("skip")
	if id=="switch":
		await _advance(40)
		if not scene.chapter.lever():_fail("Нет рычага");return
		var e:=InputEventAction.new()
		e.action="interact"
		e.pressed=true
		scene._input(e)
		await _advance(109)
		e.pressed=false
		scene._input(e)
	await _advance(16)
	if scene.chapter.cinematic or not S.Chapter.watched(session.d.chapter,id):
		_fail("Не сохранилось действие "+id)

func _case_action(index:int)->void:
	if failed!="":return
	var id:String=STORY_STOPS[index]
	var v:Dictionary=session.d.chapter
	if not scene._in_saloon(index) or S.Chapter.watched(v,id):
		_fail("Неверное место или повтор действия "+id);return
	if S.Chapter.target(session.d)!=index:
		_fail("Журнал ведёт к другому месту вместо № %03d"%(index+1));return
	match index:
		0:
			if not v.ribbon:_fail("Нет ленты после открытия двери");return
			await _aim(scene.route.cars[0].breaker_pos())
		31:
			if not S.Chapter.Wire.connected(v):
				_fail("Нет непрерывной линии через № 007 и № 021");return
			await _walk_inside(Vector3(.01,.94,-625.94))
			await _aim(scene.route.services[index].clue.far_point())
		99:
			if not v.answer or not S.Chapter.Wire.branch(v):
				_fail("Нет ответа ресторана или питания с № 053 / 066");return
			var desk=scene.route.services[index].clue
			if not desk or not desk.has_method("jack_point"):
				_fail("Нет гнезда в узловой почте");return
			if crossing.enabled:
				# До обновления у щитка были только два гнезда.
				var wire:Script=S.Chapter.Wire
				await _aim(desk.jack_point(2))
				await _advance(16)
				_press("interact")
				if v.tape_mark!=wire.CALL_MARK or scene.chapter.cinematic:
					_fail("Не найдена метка перед звонком "+scene.prompt());return
			await _aim(desk.jack_point(1))
	if failed!="":return
	var mark:=frames
	var before:Vector3=player.position
	var ray:String=player.cross.collider.get_meta("action","") if not player.cross.is_empty() else ""
	await _case_id(id)
	if failed!="":return
	if crossing.enabled and not session.d.won:
		if crossing.stage()!=STORY_STOPS.keys().find(index)+1 or S.Chapter.may_start(session.d):
			_fail("Нарушена очередность подключения после "+id);return
	elif (index==99)!=S.Chapter.may_start(session.d) and not session.d.won:
		_fail("Нарушена очередность допуска к ключу после "+id);return
	if index==99 and (v.receiver!=1 or not crossing.enabled and v.crew_hold):
		_fail("Не восстановлена линия у узловой почты");return
	if not S.Chapter.valid(v):_fail("Неполное состояние дела "+id);return
	chapter_stops.append({"scene":id,"place":index+1,"done":session.d.cleared,"position":before,"action":ray,
		"target":S.Chapter.target(session.d),"active":session.d.elapsed,"frames":frames,"duration":frames-mark,
		"hold":v.crew_hold,"trace":v.trace.keys(),"receiver":v.receiver,"return":v.return_to})
	_stage_done("Дело у № %03d · %s"%[index+1,S.Chapter.COURSE[S.Chapter.CLIPS.find(id)]])

func _leave_car(index:int)->void:
	if failed!="":return
	var door:=Vector3(.0,.0,5.8-C.STEP*index)
	await _walk_inside(door)
	await _walk_inside(door+Vector3.RIGHT*3.43)
	if failed!="":return
	# Оставляем вход закрытым. Следующий посетитель может снова войти
	# обычным действием, в том числе к прибору редкого вагона № 100.
	await _aim(scene.route.cars[index].handle_pos())
	await _advance(13)
	_press("interact")
	await _advance(48)
	if session.d.cars[index].get("open",false):
		_fail("Не удалось закрыть дверь № %03d"%(index+1))

func _case_mount()->void:
	if failed!="":return
	var p:Vector3=session.vehicle(machine).pos
	var size:Vector3=scene.fleet.vehicles[machine].size
	var side:=signf(player.position.z-p.z)
	var edge:=Vector3(p.x-size.x*.5-.95,.0,p.z+side*size.z*.146)
	if absf(player.position.x-p.x)<size.x*.5 and absf(player.position.z-p.z)>size.z*.5:
		await _walk_inside(Vector3(edge.x,.0,player.position.z))
	await _walk_inside(edge)
	await _aim(p+Vector3.UP*1.35)
	await _advance(13)
	_press("interact")
	await _advance(18)
	if session.d.riding!=machine or session.d.chapter.crew_hold and not crossing.enabled:
		_fail("Не смог вернуться в кабину "+scene.prompt())

func _case_cost(entered:int,when:float)->void:
	var gross:float=(frames-entered)*tick_sec
	var work:float=session.d.elapsed-when
	story_seconds+=gross
	story_in_play+=work
	print("Выход за уликой    %.2f с   %.2f с в игре   переходов по журналу %d"%[gross,work,story_jumps])
	_stage_done("Возврат к комбайну")

func _case_on_route(index:int)->void:
	var entered:=frames
	var when:float=session.d.elapsed
	var mass:float=session.d.mined
	var cleared:int=session.d.cleared
	var back:int=session.d.chapter.return_to
	if cleared!=index+1 or session.clear_fraction(index)<1.:
		_fail("Пропущена первая остановка у № %03d"%(index+1));return
	await _advance(15)
	var parked:Vector3=session.vehicle(machine).pos
	if C.index_at(parked.z)!=index:
		_fail("Комбайн проехал мимо места действия");return
	_press("interact")
	await _advance(24)
	if session.d.riding>=0:_fail("Водитель остался в кабине");return
	# После высадки машина стоит между игроком и трапом. Обходим её
	# с того торца, который ближе к входу, не перенося игрока по карте.
	var size:Vector3=scene.fleet.vehicles[machine].size
	var side:=1. if 5.8-C.STEP*index>=parked.z else -1.
	var end_z:=parked.z+side*(size.z*.5+.84)
	if player.position.x>parked.x:
		await _walk_inside(Vector3(player.position.x,.0,end_z))
		await _walk_inside(Vector3(parked.x-size.x*.5-.86,.0,end_z))
	await _case_inside(index)
	await _case_action(index)
	if failed!="":return
	await _check_save()
	await _leave_car(index)
	await _case_mount()
	if failed!="":return
	if session.vehicle(machine).pos.distance_to(parked)>.001 or session.d.chapter.return_to!=back:
		_fail("Перемещение стоявшего комбайна или изменение точки возврата");return
	if absf(mass-session.d.mined)>.001 or cleared!=session.d.cleared:
		_fail("При личном визите изменилась добыча");return
	_case_cost(entered,when)

func _case_trip()->void:
	if failed!="":return
	var entered:=frames
	var when:float=session.d.elapsed
	var kg:float=session.d.mined
	var score:int=session.d.cleared
	var at:=C.index_at(player.position.z)
	if score!=499 or at!=499 or not S.Chapter.held(session.d):_fail("Неполная проверка ограждения");return
	_stage_done("Ограждение у локомотива")
	await _check_save()
	if not session.d.chapter.crew_hold or session.d.cleared!=score:
		_fail("Обход допуска при загрузке");return
	if session.d.riding>=0:
		_press("interact")
		await _advance(28)
	for index in STORY_STOPS:
		if S.Chapter.watched(session.d.chapter,STORY_STOPS[index]):continue
		await _case_jump(index)
		await _case_inside(index)
		await _case_action(index)
		if failed!="":return
		if session.d.chapter.return_to!=at:
			_fail("Не сохранилась обратная точка "+str(session.d.chapter.return_to));return
		if index<99 and not session.d.chapter.crew_hold:
			_fail("Ограждение снято до восстановления линии");return
		if index==99:await _leave_car(index)
		await _check_save()
		if failed!="":return
	if not S.Chapter.may_start(session.d):_fail("Ограждение не снято");return
	await _case_jump(at,true)
	if failed!="":return
	if session.d.chapter.return_to!=-1 or session.d.cleared!=score or absf(session.d.mined-kg)>.001:
		_fail("Неверная обратная точка или за историю начислена расчистка");return
	await _case_mount()
	if failed=="":_case_cost(entered,when)
