extends "res://tests/expedition.gd"
## Продолжение умеренной ветки после покупки ротора. Без выдачи средств,
## телепортации за пределы уже посещённого пути и прямой правки мира.
const L=preload("res://train/layout.gd")
const TEST_SAVE="user://route_all_test.sav"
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
var branch_points:=[3,76,108,138,175,205,256,320,380,412,470,499]

func go() -> void:
	var args:=OS.get_cmdline_user_args()
	var profile:String=args[0] if not args.is_empty() else "mixed3"
	if not profile.is_valid_identifier(): quit(2); return
	var resume:=profile=="resume"
	forks="forks" in args
	goal=9
	graphical=false
	folder="user://route_all_test/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	scene=load("res://main.tscn").instantiate()
	scene.test_mode=true
	root.add_child(scene)
	scene.run.save_path=TEST_SAVE if resume else ("user://expedition_"+profile+".sav")
	if not scene.begin(true) or scene.run.d.tool!=9:
		printerr("Требуется полное прохождение tests/expedition.gd со снаряжением до покупки ротора")
		quit(2)
		return
	session=scene.run
	session.save_path=TEST_SAVE
	player=scene.player
	smelter=session.d.stations[0]
	started=Time.get_ticks_msec()
	tick_sec=1./Engine.physics_ticks_per_second
	speed_scale=1.22
	base_elapsed=session.d.elapsed
	Engine.max_fps=0
	print("Начало  ",session.d.player,"  ", session.d.money, "   ", session.d.sold, "   ",session.d.elapsed)
	await _advance(32)
	if not resume or session.d.vehicles.is_empty(): await _earn()
	if failed.is_empty(): await _all()
	if failed.is_empty(): await _cabin()
	_release()
	Input.action_release("primary")
	_trace()
	if not failed.is_empty():
		printerr("НЕУДАЧА ",failed," ",_now()," riding ",session.d.riding)
	else: print("ГОТОВО ",session.d.cleared," за ",session.d.elapsed," с в полях. ",frames*tick_sec," с включая меню после покупки ротора. По часам ",(Time.get_ticks_msec()-started)*.001)
	quit(0 if failed.is_empty() else 2)

func _trace() -> void:
	var file:=FileAccess.open(folder+"complete.json",FileAccess.WRITE)
	file.store_string(JSON.stringify({"version":Engine.get_version_info().string,"steps":stages,"seconds":frames*tick_sec,"initial":base_elapsed,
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

func _all() -> void:
	if session.d.riding<0:
		if session.d.cleared==500:return
		_fail("Нет активной машины");return
	machine=session.d.riding
	for i in range(C.COUNT):
		if not failed.is_empty():return
		if session.d.progress.get(i,0.)>=1.: continue
		if await _detour(i):continue
		if failed!="":return
		if forks and i in branch_points:
			_inventory()
			if not scene.save_game():_fail("Не записана развилка");return
			var path:=ProjectSettings.globalize_path("user://crossing_%03d.sav"%i)
			if DirAccess.copy_absolute(ProjectSettings.globalize_path(TEST_SAVE),path)!=OK:_fail("Копия развилки");return
		var before:=frames
		var kg:float=session.d.mined
		var sold_start:float=session.d.sold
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
		Input.action_press("primary")
		var at:=frames
		var last:float=session.d.mined
		stall=0
		var gone:=0
		while session.d.progress.get(i,0.)<1. and failed.is_empty():
			await _ticks()
			if i==499 and session.d.chapter.crew_hold and not session.d.chapter.answer:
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
		work_stats.append([i+1,machine,frames-before,frames-at-gone,session.d.mined-kg,session.d.sold-sold_start,session.d.money])
		if (i+1)%10==0 or i<4 or i in C.START: _stage_done(C.NAMES[C.zone(i)]+" · вагон %03d" % (i+1))
		if (i+1)%50==0 or i==0: await _check_save()
		if i<4 or i%12==6: await _mods()
		# Новую машину берём с безопасной стороны через карту к следующему
		# посещённому вагону, избегая вызова сквозь снежный отвал.
		if machine==4 and session.d.money>=C.VEHICLES[5][1] and C.thickness(i)<1.3 and C.thickness(maxi(0,i-1))<1.7:
			await _vehicle(5)
			await _check_save()
	if session.d.cleared!=500: _fail("Остались вагоны")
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
	_press("interact")
	await _advance(25)
	if scene.ui.page!="cinema" or not session.d.won: _fail("Поезд не тронулся");return
	await _advance(372)
	if scene.route.train.position.z>-1.: _fail("Поезд стоит на месте")
	await _advance(405)
	if scene.ui.page!="victory" or not session.d.ride_played: _fail("Нет итогового экрана");return
	scene.menu_command("back")
	await _advance(5)
	if scene.ui.page!="": _fail("Нельзя продолжить игру"); return
	await _check_save()
	if not session.d.won or not session.d.ride_played: _fail("Финал не сохранён")
	else: _stage_done("Состав тронулся, свободная игра доступна")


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

func _case_trip()->void:
	if failed!="":return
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
	if not session.d.chapter.panel:
		await _case_jump(0)
		await _case_inside(0)
		if failed!="":return
		await _aim(scene.route.cars[0].breaker_pos())
		await _case_id("switch")
		if failed!="":return
		_stage_done("Рубильник после техники")
		await _check_save()
	await _case_jump(31)
	await _case_inside(31)
	if failed!="":return
	await _walk_inside(Vector3(.01,.94,-625.94))
	await _aim(scene.route.services[31].clue.far_point())
	await _case_id("phone")
	if failed!="":return
	_stage_done("Связь установлена")
	if session.d.chapter.return_to!=at or not S.Chapter.may_start(session.d):
		_fail("Не сохранилась обратная точка "+str(session.d.chapter.return_to));return
	await _check_save()
	await _case_jump(at,true)
	if failed!="":return
	if session.d.cleared!=score or absf(session.d.mined-kg)>.001:
		_fail("За историю начислена расчистка");return
	var car:Dictionary=session.vehicle(machine)
	var p:Vector3=car.pos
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
	if session.d.riding!=machine or session.d.chapter.crew_hold:
		_fail("Не смог вернуться в кабину "+scene.prompt());return
	_stage_done("Возврат к комбайну")

