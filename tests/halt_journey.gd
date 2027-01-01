extends "res://tests/drive_through.gd"
## Цельный рейс на деньги и кристаллы экспедиции. К дворам переходим
## через обычную карту, идём ногами, наводим камеру мышью. Смену
## начинаем снова у той же машины. Перед пуском и после него проверяем
## результаты. Режим drills проверяет отдельно пешие пути от вагонов.
const Places=preload("res://core/halts.gd")
const AFTER:=[7,69,152,196,240,286,362,410]
const SLEEVES:={422:430,455:459}
const HOOKS:={462:467,481:484}
var town:=-1
var halt
var origin:=Vector3.ZERO
var journey:=[]
var extra:=[]
var sample:=false
var visits:=0
var itinerary:=range(8)
var use_local_equipment:=true
var excursions:=[]

func go()->void:
	var args:=OS.get_cmdline_user_args()
	if "reopen" in args:
		await _reopen()
		return
	if not args.has("drills"):
		await super()
		return
	sample=true
	graphical=false
	folder="user://halt_drills/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	scene=load("res://main.tscn").instantiate()
	scene.test_mode=true
	root.add_child(scene)
	scene.prefs.defaults()
	scene.prefs.save_path=folder+"prefs.cfg"
	scene.run.save_path=folder+"walk.sav"
	scene.set_process_input(false)
	scene.begin()
	session=scene.run
	player=scene.player
	smelter=session.d.stations[0]
	started=Time.get_ticks_msec()
	tick_sec=1./Engine.physics_ticks_per_second
	goal=9
	await _advance(20)
	for n in 8:
		if args.size()>1 and n!=int(args[1]):continue
		await _visit(n)
		if failed!="":break
	_inventory()
	print("ПРОГУЛКА ",journey.size()," · ",walked," м · ",visits," взаимодействий · ",failed)
	scene.queue_free()
	await process_frame
	await process_frame
	quit(0 if failed=="" and journey.size()==(1 if args.size()>1 else 8) else 2)

func _reopen()->void:
	# Читаем последний штатный контрольный слот из другого процесса.
	# Не сохраняем поверх него проверку посещений после финала.
	scene=load("res://main.tscn").instantiate()
	scene.test_mode=true
	root.add_child(scene)
	scene.set_process_input(false)
	session=scene.run
	session.save_path=TEST_SAVE
	if not scene.begin(true) or session.from_backup:
		printerr("Требуется полное прохождение halt_journey в этом профиле")
		quit(2)
		return
	player=scene.player
	tick_sec=1./Engine.physics_ticks_per_second
	var d:Dictionary=session.d
	if not d.won or not d.ride_played or d.cleared!=500 or Places.completed(d)!=8 or Places.quiet(d) or scene.ui.page!="":
		_fail("Свободная игра после загрузки")
	var gained:float=d.earned
	var total:float=d.mined
	var goods:Array=d.bag.duplicate()
	var crew:=0
	for n in 8:
		if failed!="":break
		scene.open_menu("map")
		scene.ui._action("station_tab",8)
		scene.ui._action("stop_index",n)
		scene.ui._action("move",Places.SPOTS[n])
		await _advance(20)
		halt=scene.route.land.halt
		if not halt or halt.zone!=n or not halt.state.done or not d.restored.get(n,false) and n>0:
			_fail("Местный результат после загрузки "+str(n))
			break
		if halt.residents.size()!=Places.ROSTER[n].size():_fail("Неполная смена "+str(n))
		crew+=halt.residents.size()
		if n==0:crew+=scene.route.land.station.residents.size()
		if Places.restore(d,n) or d.mined!=total or d.bag!=goods:_fail("Повтор результата "+str(n))
		_inventory()
	if crew!=44:_fail("Жителей после загрузки "+str(crew))
	# Автоматическая продажа накопленной воды возможна. В отдельном
	# тесте без производства проверяется также точное равенство денег.
	print("ПОВТОРНЫЙ ЗАПУСК · ",d.cleared," · ",Places.completed(d)," из 8 · жителей ",crew," · добыто ",d.mined-total," кг · счёт изменился на ",d.earned-gained," · ",failed)
	scene.queue_free()
	await process_frame
	await process_frame
	quit(0 if failed=="" else 2)

func _detour(i:int)->bool:
	if failed!="":return false
	var n:int=itinerary[journey.size()] if journey.size()<itinerary.size() else -1
	if n>=0 and i>=AFTER[n] and (scene.can_travel(Places.SPOTS[n]) or n==7):
		var left_at:=frames
		var active_before:float=session.d.elapsed
		if not scene.can_travel(Places.SPOTS[n]):
			if not session.prototype("post") or not scene.can_travel(Places.SPOTS[n]):
				_fail("Не хватает кристаллов на передвижную почту")
				return false
		_neutral()
		await _advance(35)
		var prev:int=C.index_at(session.vehicle(machine).pos.z)
		await _visit(n)
		if failed!="":return false
		scene.open_menu("map")
		scene.ui._action("move",prev)
		await _advance(15)
		await _case_mount()
		if failed!="":return false
		if n==1 and S.weight(session.d.bag)>.0001:
			# Настоящий груз дворов передаём в кузов по возвращении.
			# Комбайн сам отправит его в плавку вместе с остальным льдом.
			var carried:float=S.weight(session.d.bag)
			var mined:float=session.d.mined
			_press("transfer")
			await _advance(32)
			_inventory()
			if S.weight(session.d.bag)>.0001 or session.d.mined!=mined:
				_fail("Передача сколов у машины "+scene.prompt())
				return false
			print("В кузов передано ",carried," кг из дворов")
		var returned_at:=frames
		var active:float=session.d.elapsed-active_before
		await _check_save()
		excursions.append({"station":Places.SPOTS[n]+1,"ticks":returned_at-left_at,
			"active":active,"check_ticks":frames-returned_at})
		if not session.d.halts[n].done:_fail("Дело пропало при проверке")
	if failed!="":return false
	if not use_local_equipment or not SLEEVES.has(i) and not HOOKS.has(i):return await super(i)
	var last:int=SLEEVES.get(i,HOOKS.get(i,-1))
	var kg:float=session.d.mined
	var start:=frames
	var before:=rewards.size()
	_neutral()
	if SLEEVES.has(i):await _hood(i,last)
	else:await _couple(i,last)
	_neutral()
	_inventory()
	if rewards.size()!=before+last-i+1:_fail("Лишняя награда или пропуск на озере")
	for j in range(i,last+1):
		if session.clear_fraction(j)<1.:_fail("Остаток льда у № %03d"%(j+1))
	extra.append([i+1,last+1,session.d.mined-kg,(frames-start)*tick_sec,rewards.size()-before])
	_stage_done("Оснащение станций   ·   № %03d–%03d"%[i+1,last+1])
	return true

func _visit(n:int)->void:
	if failed!="":return
	town=n
	var i:int=Places.SPOTS[n]
	origin=Vector3(.0,.0,-C.STEP*i)
	print("Пешком   ·   ",Places.NAMES[n],"   ·   ",i+1,"   ·   ",session.d.cleared,"/500")
	var before:float=session.d.elapsed
	var km:=walked
	var freight:float=session.d.mined
	var fare:int=session.d.cleared
	if sample:scene.travel(i,-1,true)
	else:
		scene.open_menu("map")
		scene.ui._action("station_tab",8)
		scene.ui._action("stop_index",n)
		scene.ui._action("move",i)
	await _advance(16)
	halt=scene.route.land.halt
	if not halt or halt.zone!=n or session.d.riding>=0 or scene.ui.page!="":
		_fail("Переход из карты "+str(n))
		return
	if n==0:
		await _path([[8.52,6.11],[8.65,-19.35],[13.88,-20.71],[14.23,-22.269],[14.065,-23.3]])
		await _chip("chute",2)
	else:await _path([[8.81,.247]])
	match n:
		1:
			await _path([[14.88,.18],[14.88,-3.55]])
			await _inspect("plank",["lay"])
			await _path([[14.88,-1.6]])
			await _chip("foot_b",3)
			await _inspect("foot_b",["wedge"])
		2:
			await _path([[10.,.15],[16.8,-4.75],[18.378,-6.308]])
			await _inspect("sonya")
			await _path([[18.329,-3.923]])
			await _inspect("timetable")
			await _path([[18.946,-.121]])
			await _inspect("map")
			await _path([[19.,2.8],[23.357,4.821]])
			await _inspect("bus",["turn_bus","send_bus"])
		3:
			await _path([[14.336,.0],[18.91,.261],[22.83,.012],[23.877,3.443]])
			await _inspect("winch",["down"])
			await _path([[24.51,5.719]])
			await _inspect("cradle",["down","focus","snap"])
		4:
			await _path([[14.7,.1],[20.64,.1],[20.64,1.47]])
			await _inspect("feed",["flip1","flip2"])
			await _path([[20.64,.1],[17.31,.1],[17.31,6.57]])
			await _inspect("tins",["left_tin","right_tin","new"])
			if not halt.state.lunch:_fail("Второе дело в Заречье")
		5:
			await _path([[8.81,-4.59],[18.14,-4.59],[23.26,-4.59],[23.26,-7.41]])
			await _inspect("photos",["ccw","ccw","plus","align"])
			await _path([[23.26,-4.59],[18.14,-4.59],[18.06,-9.519]])
			await _inspect("tripod",["right_leg"])
		6:
			await _path([[12.29,.0],[27.4,.0],[27.4,-5.4]])
			await _inspect("vents",["vent0","vent1","vent1","test"])
		7:
			await _path([[14.316,.223],[14.316,-5.065],[16.371,-4.891],[19.742,-5.616],[23.05,-5.784]])
			await _inspect("ship")
			await _path([[20.556,-5.712],[19.743,-3.064],[20.391,1.219]])
			await _inspect("lens",["beam1","beam2","beam2","beam2","shine"])
	if failed!="":return
	if not halt.state.done or halt.state.help!=0 or fare!=session.d.cleared:_fail("Независимое решение "+Places.NAMES[n])
	if n>=2 and session.d.mined!=freight:_fail("Выемка без удара")
	_inventory()
	journey.append({"zone":n,"walked":walked-km,"seconds":session.d.elapsed-before,"kg":session.d.mined-freight,"cleared":fare})
	print("Двор пройден   ·   ",journey[-1])
	halt=null

func _path(points:Array)->void:
	for q in points:
		if failed!="":return
		var goal_at:=origin+Vector3(q[0],.0,q[1])
		var length_before:=walked
		for k in 540:
			var gap:Vector3=goal_at-player.position
			gap.y=.0
			if gap.length()<.154:break
			if _pan(player.camera.global_position+gap.normalized()*4.+Vector3.DOWN*.206):Input.action_press("north")
			else:_release()
			await _advance()
			if failed!="":return
		_release()
		await _advance(10)
		var delta:Vector3=player.position-goal_at
		if Vector2(delta.x,delta.z).length()>.328:
			_fail("Путь к "+str(q)+" завершился у "+str(player.position-origin)+" после "+str(walked-length_before)+" м")

func _see(id:String)->void:
	if failed!="":return
	for k in 4:
		var pos:Vector3=halt.residents[id].person.head.global_position if halt.residents.has(id) else halt.yard.props[id].global_position
		await _aim(pos+Vector3.UP*[.0,-.116,.121,-.25][k])
		await _advance(3)
		if player.cross.has("collider") and player.cross.collider.get_meta("point","")==id:return
	_fail("Не попасть в "+id+" из "+str(player.position-origin)+" · "+scene.prompt())

func _chip(id:String,total:int)->void:
	for k in total:
		await _see(id)
		if failed!="":return
		_press("primary")
		await _advance(83)
		if halt.state.chips!=k+1:
			_fail("Не скалывается "+id+" "+scene.prompt()+" "+str(session.d.bag))
			return
		visits+=1

func _inspect(id:String,codes:Array=[])->void:
	await _see(id)
	if failed!="":return
	_press("interact")
	await _advance(4)
	visits+=1
	for code in codes+["leave"]:
		if scene.ui.page!="dialogue" or scene.route.local.object!=id:
			_fail("Не открылось "+id)
			return
		var rows:Array=scene.route.local.card.rows
		var k:=-1
		for j in rows.size():
			if rows[j][1]==code:k=j
		if k<0:
			_fail("Пропал ответ "+code+" у "+id)
			return
		var event:=InputEventKey.new()
		event.keycode=KEY_1+k
		event.physical_keycode=event.keycode
		event.pressed=true
		scene._input(event)
		event.pressed=false
		scene._input(event)
		await _advance(6)
	if scene.ui.page!="":_fail("Разговор не закрыт у "+id)

func _cabin()->void:
	if Places.completed(session.d)!=8 or session.d.restored.size()<7 or extra.size()!=4:
		_fail("Не все дворы восстановлены "+str(session.d.restored)+" "+str(extra))
		return
	var before:Dictionary=session.d.halts.duplicate(true)
	await super()
	if failed!="":return
	if not session.d.won or not session.d.ride_played or Places.completed(session.d)!=8:_fail("Дела после поездки")
	for n in 8:
		if session.d.halts[n].seen!=before[n].seen:_fail("Пропали записи "+str(n))

func _trace()->void:
	super()
	var f:=FileAccess.open(folder+"towns.json",FileAccess.WRITE)
	f.store_string(JSON.stringify({"visits":visits,"walks":journey,"equipment":extra,"excursions":excursions,"error":failed},"\t"))
	f.close()
