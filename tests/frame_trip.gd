extends "res://tests/cab_reading.gd"
## Ветка от настоящей точки № 138. Сесть, выбрать ручной инструмент
## и передать усилие на раму можно только через игровой ввод.
const Rail=preload("res://core/rail_frame.gd")
var base:=138
var sign_dir:=1
var chosen:=9
var paid:={}
var stroke:=0.
var resume_frame:={}
var initial_kg:=.0
var frame_start:=.0
var notes:=[]
var times:={}
var trips_end:=-1
var trial_mode:=""
var stops:=0

func _ticket(entry:Dictionary)->void:
	if entry.kind=="clear":
		paid[entry.car]=paid.get(entry.car,0)+1
		if paid[entry.car]>1:_fail("Повторная выплата за № "+str(entry.car+1))

func go()->void:
	var args:=OS.get_cmdline_user_args()
	stem=args[0] if not args.is_empty() else "current"
	if args.size()>1:chosen=int(args[1])
	var origin:=138
	if args.size()>2:origin=int(args[2])
	base=origin if args.size()<4 else int(args[3])
	if args.size()>4:sign_dir=int(args[4])
	graphical=DisplayServer.get_name()!="headless"
	folder="res://.cache/cab/"+stem+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	scene=load("res://main.tscn").instantiate()
	scene.test_mode=true
	root.add_child(scene)
	scene.set_process_input(false)
	scene.prefs.defaults()
	scene.prefs.opts.autosave=false
	session=scene.run
	session.save_path="user://crossing_%03d.sav"%origin
	tick_sec=1./Engine.physics_ticks_per_second
	if not scene.begin(true) or session.d.riding!=5 or session.d.cleared!=origin:
		printerr("Требуется исходная точка ",origin)
		quit(2)
		return
	session.save_path="user://frame_"+stem+".sav"
	started=Time.get_ticks_msec()
	player=scene.player
	smelter=session.d.stations[0]
	await _wait_ticks(24)
	session.transaction.connect(_ticket)
	initial_values=[session.d.mined,session.d.money,session.d.elapsed,player.position.z,session.d.sold]
	initial_kg=session.d.rail_kg
	if "race" in args:
		trial_mode=args[args.find("race")+1]
		trips_end=origin+int(args[args.find("race")+2])
	if trial_mode in ["stops","gear","fast"]:
		await _paired(origin)
	else:await _run_path(origin,args)
	for key in ["primary","north","south","sprint","jump"]:Input.action_release(key)
	_inventory()
	var fin:Dictionary=session.finishers()
	var result={"points":notes,"times":times,"fin":fin,"frame":session.d.rail_kg-initial_kg,"paid":paid,"halts":stops,"error":failed,"remaining":session.d.rail_frame,"kgerr":balance_err,"checks":verifications,"loads":checkpoint,"now":_now()}
	print("РЕЗУЛЬТАТ ",stem," ",failed," ",session.d.cleared," кг ",result.frame," ",fin," ",times," ",session.d.rail_frame)
	FileAccess.open(folder+"frame.json",FileAccess.WRITE).store_string(JSON.stringify(result,"\t"))
	quit(2 if failed!="" else 0)

func checkpoint_at(label:String,shot:=false)->void:
	var measure:Dictionary={"stage":label,"time":session.d.elapsed-initial_values[2],"count":session.d.cleared,"pos":str(player.position),"kg":session.d.mined-initial_values[0],"rub":session.d.money-initial_values[1],"frame":session.d.rail_frame.duplicate(true)}
	notes.append(measure)
	times[label]=measure.time
	_inventory()
	print(label," ",player.position," ",session.d.cleared," ",snappedf(measure.time,.01)," ",scene.prompt())
	if shot and graphical:await _snap(label)

func _run_path(origin:int,args)->void:
	await frame_step(origin,args)

func frame_step(origin:int,args)->void:
	await checkpoint_at("01_подъезд",true)
	if "parked" in args:pass
	elif base!=origin:
		Input.action_press("north")
		if "passing" in args:Input.action_press("primary")
		var n:=0
		while player.position.z+C.STEP*base-scene.fleet.speed*scene.fleet.speed/52.>7. and n<2100:
			await _wait_ticks(1)
			n+=1
		Input.action_release("north")
		Input.action_release("primary")
		await _wait_ticks(112)
	else:
		await _held(["north"],62)
		await _wait_ticks(87)
	if "hand" not in args:
		Input.action_press("primary")
		for t in range(500):
			if session.clear_fraction(base)>=1.:break
			await _wait_ticks(1)
		Input.action_release("primary")
		if session.clear_fraction(base)<1.:_fail("Нет подхода к № "+str(base+1));return
	await checkpoint_at("02_рама",true)
	_press("interact")
	await _wait_ticks(15)
	if session.d.riding>=0:_fail("Выход заблокирован");return
	if "quiet" in args:_press("hint")
	var button:=Rail.plate(base,sign_dir)
	var key:=InputEventKey.new()
	key.physical_keycode=KEY_0 if chosen==9 else KEY_1+chosen
	key.pressed=true
	scene._input(key)
	key.pressed=false
	scene._input(key)
	if session.d.tool!=chosen:_fail("Нет инструмента");return
	var pass_at:float=button.z-2.6
	await _walk(Vector3(player.position.x,.0,pass_at))
	if failed!="":return
	await _walk(Vector3(5.1,.0,pass_at))
	await _aim(button)
	await _advance(6)
	await checkpoint_at("03_снаружи",true)
	if "hand" in args:
		for j in 8:
			if session.clear_fraction(base)>=1. or (not player.probe.is_empty() and player.probe.collider.get_meta("action","")=="rail_frame" and scene.route.rails.blocker(scene.route,base,sign_dir)==Vector3.ZERO):break
			await _aim(button)
			_press("primary")
			await _advance(57)
			print("Ручной удар ",j," ",session.d.hits," ",session.d.bag)
			if S.weight(session.d.bag)>session.value("bag")*.95:
				_press("transfer")
				await _advance(10)
	await _walk(Vector3(3.62,.0,button.z))
	await _aim(button)
	await _advance(12)
	# На озере толстый край может стать ступенькой. Если встали выше
	# рычага, снимаем настоящий выступ под ногами и снова наводимся.
	for attempt in 4:
		if player.position.y<1.38 or not player.cross.is_empty() and player.cross.collider.get_meta("action","")=="rail_frame":break
		await _aim(player.position+Vector3(.32,-.1,.14))
		_press("primary")
		await _advance(62)
		if S.weight(session.d.bag)>session.value("bag")*.95:
			_press("transfer")
			await _advance(10)
		await _aim(button)
		await _advance(8)
	await checkpoint_at("04_рукоятка",true)
	if failed!="":return
	_press("interact")
	await _advance(2)
	if session.d.rail_frame.is_empty():
		_fail("Пуск не удался "+str(player.cross)+" "+scene.prompt())
		return
	frame_start=session.d.elapsed
	if session.d.rail_frame.dir!=sign_dir:_fail("Неверное плечо");return
	if "both" in args:
		key.physical_keycode=KEY_0 if chosen==8 else KEY_9
		key.pressed=true
		scene._input(key)
		key.pressed=false
		scene._input(key)
		await _advance(20)
		if session.d.tool!=17-chosen:_fail("Переключение инструмента");return
		await checkpoint_at("04_второй",true)
		_press("interact")
		await _advance(4)
		if session.d.rail_frame.get("mode",0)!=Rail.PAIRED:_fail("Второй привод не подсоединён "+scene.prompt());return
		chosen=8
	await _aim(Vector3(-.2,5.7,-base*20.-sign_dir*23.))
	await _advance(37)
	await checkpoint_at("05_проход",true)
	if trial_mode=="rail":
		await _return_to_vehicle()
		if failed=="":await _paired(base)
		return
	_press("map")
	resume_frame=session.d.rail_frame.duplicate(true)
	var time:float=session.d.elapsed
	var mass:float=session.d.mined
	await _wait_ticks(72)
	if resume_frame!=session.d.rail_frame or session.d.elapsed!=time or session.d.mined!=mass:_fail("Подвижная пауза");return
	await _snap("05_карта")
	if "cancel" in args:
		await _cancel_and_repeat()
		if failed!="":return
	else:_press("map")
	if "unbroken" not in args:
		await _advance(4)
		var prev:Dictionary=session.d.rail_frame.duplicate(true)
		var money:float=session.d.money
		if not scene.save_game() or not scene.begin(true):_fail("Сохранение");return
		player=scene.player
		smelter=session.d.stations[0]
		if session.d.rail_frame!=prev or session.d.money!=money:_fail("Потери при загрузке");return
		checkpoint+=1
		await _wait_ticks(25)
	await checkpoint_at("06_в_пути",true)
	if "return" in args:await _return_to_vehicle()
	if failed!="":return
	for t in 2400:
		if session.d.rail_frame.is_empty():break
		await _wait_ticks(1)
		if t%60==0:_inventory()
	if not session.d.rail_frame.is_empty():_fail("Заказ не окончен");return
	await checkpoint_at("07_плечо",true)
	var last:=Rail.reach(base,chosen if chosen in [8,9] else 0)
	for j in range(last+1):
		if session.clear_fraction(base+j*sign_dir)<1.:_fail("Пропущен № "+str(base+j*sign_dir+1));return
	if session.d.rail_kg<=initial_kg:_fail("Нет переданного льда");return
	if session.d.riding<0:
		await _aim(button)
		await _advance(4)
		_press("interact")
		if not session.d.rail_frame.is_empty():_fail("Повторный заказ без льда");return
	await _check_save()
	await checkpoint_at("08_после_загрузки")

func _return_to_vehicle()->void:
	var v:Dictionary=session.vehicle(5)
	var spot:Vector3=v.pos+Vector3(-2.87,.0,-1.)
	await _walk(spot)
	await _aim(v.pos+Vector3.UP*1.52)
	await _advance(10)
	_press("interact")
	await _advance(6)
	if session.d.riding!=5:_fail("Посадка "+str(player.cross))

# Одинаковая финишная черта. Время заканчивается тогда, когда машина
# стоит у следующего вагона, а на проверяемом отрезке снят последний лёд.
func _paired(origin:int)->void:
	var v:Dictionary=session.vehicle(5)
	var fleet=scene.fleet
	var drive:=false
	var use_low:=trial_mode=="gear"
	var line_end:=origin
	var brake:float=session.amount("pilot_brake")*2.
	if trial_mode=="rail":
		line_end=origin+1+Rail.reach(base,chosen if chosen in [8,9] else 0)
		await checkpoint_at("06_в_кабине",true)
	var first:=frames
	var stopping:=false
	var mark_once:=false
	var slow_once:=false
	var next:int=line_end
	while failed=="" and frames-first<8000:
		var accel:=false
		var cut:=false
		var slow:=false
		var current:=C.index_at(v.pos.z)
		var behind:float=fleet.speed*fleet.speed/brake
		var left:float=v.pos.z+C.STEP*trips_end
		var over:=left-behind<=.42
		while next<trips_end and session.clear_fraction(next)>=1.:next+=1
		if current>next and next<trips_end:
			_fail("Проскочили № "+str(next+1)+" с остатком "+str(1.-session.clear_fraction(next)))
			break
		if not over:
			accel=true
			if current==next and next<trips_end:cut=true
			if next<trips_end and next>=line_end:
				var off:float=v.pos.z+C.STEP*next
				if use_low:
					slow=off-behind<29.
					if off-behind< -8.6:accel=false
				elif trial_mode=="fast":
					# Торможение у дальнего края до ухода стрелы.
					if off-behind< -8.6:accel=false
				else:
					accel=off-behind>1.
					cut=off<6.
		# Если шланг ещё работает, не уходим от конца рамы за
		# последнюю точку подсоединения, даже при полном газе.
		if not session.d.rail_frame.is_empty() and line_end>origin:
			if v.pos.z+C.STEP*line_end-behind< -6.:accel=false
		if stopping and not accel and fleet.speed<=.0001 and not over:
			stops+=1
			stopping=false
		if accel:stopping=true
		if accel and not drive:Input.action_press("north")
		if not accel and drive:Input.action_release("north")
		drive=accel
		if slow:Input.action_press("jump")
		else:Input.action_release("jump")
		if cut:Input.action_press("primary")
		else:Input.action_release("primary")
		if over and fleet.speed<=.001 and session.d.rail_frame.is_empty():break
		if not mark_once and current>=origin+mini(4,trips_end-origin-2):
			mark_once=true
			await checkpoint_at("07_середина",true)
		if current==trips_end and fleet.speed<.0001 and not slow_once:
			slow_once=true
			await checkpoint_at("08_у_финиша",true)
		await _wait_ticks(1)
		if frames%60==0:_inventory()
	_release()
	Input.action_release("jump")
	Input.action_release("primary")
	await checkpoint_at("09_финиш",true)
	if failed!="":return
	if not session.d.rail_frame.is_empty() or absf(v.pos.z+C.STEP*trips_end)>1.3 or fleet.speed>.001:_fail("Машина не у финиша "+str(v.pos));return
	if session.d.cleared!=trips_end or paid.size()!=trips_end-origin:_fail("Счёт и премии "+str(paid));return
	for k in range(origin,trips_end):
		if session.clear_fraction(k)<1.:_fail("Пропуск № "+str(k+1));return
	await _check_save()
	await checkpoint_at("10_загрузка")


func _cancel_and_repeat()->void:
	var ice_kg:float=session.d.mined
	var was_paired:bool=session.d.rail_frame.mode==Rail.PAIRED
	if graphical:
		var action:=[]
		for bit in scene.ui.buttons:
			if bit[1]=="stop_frame" and bit[2]==base:action=bit;break
		if action.is_empty():_fail("Нет остановки на карте");return
		var e:=InputEventMouseButton.new()
		e.pressed=true
		e.position=action[0].get_center()
		e.button_index=MOUSE_BUTTON_LEFT
		scene._input(e)
		e.pressed=false
		scene._input(e)
	else:scene.ui._action("stop_frame",base)
	if not session.d.rail_frame.is_empty():_fail("После отмены рама движется");return
	await _wait_ticks(8)
	await _snap("05_отмена")
	_press("map")
	await _wait_ticks(24)
	if ice_kg!=session.d.mined:_fail("Перемещение массы после отмены");return
	await _aim(Rail.plate(base,sign_dir))
	await _advance(20)
	_press("interact")
	await _advance(14)
	if session.d.rail_frame.is_empty():_fail("Нельзя заново запустить");return
	if was_paired:
		# После отмены в руках остался только второй инструмент.
		# Снова подключаем компаньона отдельным действием.
		var key:=InputEventKey.new()
		key.physical_keycode=KEY_9 if session.d.tool==9 else KEY_0
		key.pressed=true
		scene._input(key)
		key.pressed=false
		scene._input(key)
		await _advance(20)
		_press("interact")
		await _advance(4)
		if session.d.rail_frame.get("mode",0)!=Rail.PAIRED:_fail("Повторное соединение приводов")

