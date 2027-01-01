extends "res://tests/novice.gd"
## Три запуска Godot --headless --fixed-fps 60 с одним тестовым HOME.
## В извлечённых исходниках 1.5.0 запускаем этот файл по абсолютному пути
## с -- make имя. В рабочей версии с -- read имя и затем -- again имя.
## Первичные файлы при чтении остаются нетронутыми. Для новой серии
## используйте новое имя. Все пути находятся внутри user://halts_legacy.
const DOORWAY=preload("res://core/doorway.gd")
const Keys=preload("res://tests/line_input.gd")
const SPOTS:={
	"walk":Vector3(12.12,.05,-1301.),
	"wall":Vector3(22.65,.05,-1303.55),
	"room":Vector3(25.5,.05,-1304.),
	"frost":Vector3(16.424,.05,-1302.056),
}
const FILES:=["water","scraper","iney","walk","wall","room","frost","ride","line"]
const KEEP:=[
	"bag","money","earned","sold","mined","melted","processed","production","ledger","crystals",
	"hits","tool","tools","levels","progress","cleared","train","cars","stations","vehicles",
	"riding","ice","chapter","outposts","restored","tutorial","personal","first_ramp",
	"delivered","yaw","pitch","elapsed","mods","research","permits","lit","zone_clear",
	"contracts","best","finds","visited","won","objective","clock","dockets","orders"]
var checks:=0
var bad:=0
var complete:=0

func check(ok:bool,what:String)->bool:
	checks+=1
	if not ok:
		bad+=1
		printerr("Расхождение при переходе с 1.5.0 · ",what)
	return ok

func go()->void:
	var args:=OS.get_cmdline_user_args()
	if args.size()!=2 or args[0] not in ["make","read","again"] or not args[1].is_valid_identifier():
		printerr("Нужны режим make, read или again и имя тестового профиля")
		quit(2)
		return
	folder="user://halts_legacy/"+args[1]+"/"
	graphical=false
	started=Time.get_ticks_msec()
	seed(150)
	scene=load("res://main.tscn").instantiate()
	scene.test_mode=true
	root.add_child(scene)
	session=scene.run
	session.save_path=folder+"route.sav"
	scene.prefs.save_path=folder+"keys.cfg"
	scene.prefs.defaults()
	var version:String=ProjectSettings.get_setting("application/config/version")
	print("Переход с 1.5.0 · ",args[0]," · ",version," · ",ProjectSettings.globalize_path(folder))
	if args[0]=="make":
		if check(version=="1.5.0" and not session.d.has("halts"),"источник должен быть исходной 1.5.0") and check(not DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(folder)),"нужна новая папка"):
			if check(DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))==OK,"создание каталога"):
				await _samples()
				if failed!="":check(false,failed)
				for key in FILES:check(FileAccess.file_exists(folder+key+".sav"),"нет исходника "+key)
	elif check(session.d.get("halts") is Dictionary,"нужна версия со станциями"):
		for key in FILES:
			await _restore(key,args[0]=="again")
		check(complete==FILES.size(),"должны открыться все маршруты")
	_release()
	print("Переход 1.5.0 · ",args[0]," · проверок ",checks,", ошибок ",bad)
	quit(0 if bad==0 else 1)

func _start()->void:
	scene.begin()
	player=scene.player
	smelter=session.d.stations[0]
	await _advance(20)

func _sample(key:String)->void:
	var path:String=session.save_path
	session.save_path=folder+key+".sav"
	check(scene.save_game(),"запись "+key)
	session.save_path=path
	_balance(session.d)
	print("Снимок ",key," · ",player.position," · ",session.d.money," ₽ · ",session.d.mined," кг")

func _samples()->void:
	await _start()
	for k in 2:
		_press("primary")
		await _advance(48)
	_press("interact")
	await _advance(60)
	_press("transfer")
	await _advance(254)
	check(session.d.hits==2 and session.d.cars[0].get("open",false) and scene.route.ramp_blocked(0),"незавершённая работа у двери")
	check(session.d.money==0. and smelter.bill>0. and S.weight(smelter.stock)==0.,"вода до первой продажи")
	_sample("water")
	# Самостоятельный маршрут из novice. До скребка обычные управление,
	# продажи, покупки и загрузки, без зачисления ресурсов из сценария.
	await _start()
	goal=2
	await _tour()
	if failed!="":return
	if not check(session.d.chapter.panel and session.d.first_ramp and session.d.delivered.has(0) and session.d.tools==[0,1],"щиток, награды и купленный скребок"):return
	_sample("scraper")
	# Дальше работа с открытыми карточками Инея. Ответ прерывается
	# после первого контакта, затем завершается с обычной наградой.
	var local=scene.route.local
	var steps_iney:=[["board","connect"],["box%d"%local.state.seal,"take_box"],["","unseal"],
		["bench","fit"],["key","call"],["","pulse"+local.answer()[0]],["","leave"]]
	for pair in steps_iney:
		if pair[0]!="":local.open(pair[0])
		if not check(local.reply(pair[1]),"подготовка семафора · "+pair[1]):return
	_sample("iney")
	_finish_iney()
	# Далее подготовленный стенд. Выемка через реальное поле, перенос
	# только полученной массы и продажа воды через штатный расчёт.
	var d:Dictionary=session.d
	for _step in 90:
		if d.money>=2100.:break
		_mine_for(2,d.bag,session.value("bag")-S.weight(d.bag))
		S.move_stock(d.bag,smelter.stock,session.room(smelter))
		session.melt(smelter,60.)
		session.sell(smelter)
	if not check(session.improve("bag"),"покупка улучшения"):return
	player.warp(Vector3(8.3,.05,-1268.),.34,-.07)
	scene.route.sync(player.position,.0,true)
	await _advance(20)
	scene.fleet.call_vehicle(1)
	var v:Dictionary=session.vehicle(1)
	if not check(not v.is_empty(),"покупка снегохода"):return
	_mine_for(64,v.stock,19.)
	_mine_for(65,v.stock,12.)
	_mine_for(64,d.bag,7.)
	_mine_for(0,d.bag,4.)
	check(v.stock[0]>0. and v.stock[4]>0. and d.bag[0]>0. and d.bag[4]>0.,"два сорта в кузове и рюкзаке")
	for key in SPOTS:
		player.warp(SPOTS[key],PI*.5,-.04)
		await _advance(12)
		check(_free(player.position) and player.position.distance_to(SPOTS[key])<.09,"площадка свободна в 1.5.0 "+key)
		_sample(key)
	player.warp(v.pos+Vector3.LEFT*1.72,.0,-.08)
	scene.fleet.mount(1)
	await _advance(8)
	check(d.riding==1,"посадка в снегоход")
	_sample("ride")
	scene.fleet.dismount()
	await _late()

func _finish_iney()->void:
	var local=scene.route.local
	var answer:String=local.answer()
	var before:int=session.d.crystals
	local.open("key")
	if not check(local.state.input==answer.left(1),"прерванный сигнал Инея"):return
	for digit in answer.substr(1):check(local.reply("pulse"+digit),"очередной контакт")
	check(local.reply("confirm_key") and local.reply("signal"),"окончание работы")
	local.open("key")
	check(not local.reply("signal") and session.d.crystals==before+2,"одна награда за семафор")

func _late()->void:
	# Улики и позиция заданы для стенда. Сами рабочие операции, выбор
	# и одно смещение последнего прибора выполняются через диспетчерскую.
	var d:Dictionary=session.d
	d.chapter.trace={6:true,20:true,52:true}
	d.chapter.receiver=1
	d.chapter.tape_mark=S.Chapter.Wire.CALL_MARK
	for clip in ["phone","exchange"]:S.Chapter.finish(d,clip,true)
	for id in S.Chapter.RouteLine.OBJECTS:S.Chapter.RouteLine.collect(d,id,true,true)
	player.warp(Vector3(7.7,.05,-9979.),.0,-.08)
	scene.route.sync(player.position,.0,true)
	await _advance(20)
	for stage in range(3,9):
		var error:=await Keys.solve(self,scene)
		if not check(error.is_empty(),"связь · %d · %s"%[stage,error]):return
	_press("dispatch")
	scene.menu_command("line_next")
	scene.menu_command("line_next")
	scene.menu_command("line_move",1)
	check(scene.dispatch.kind()=="bolts" and scene.dispatch.model.x==0,"остановка на незавершённой операции")
	_sample("line")

func _mine_for(index:int,stock:Array,limit:float)->void:
	var p:Vector3=scene.route.field_for_worker(index).next_target()
	var kg:float=scene.route.mine(index,p,Vector3(2.6,2.,2.),limit,"player")
	stock[session.ice_kind(index)]+=kg
	check(kg>.0 and kg<=limit+.001,"масса скола № %03d · %.6f кг из %.6f"%[index+1,kg,limit])

func _balance(d:Dictionary)->void:
	for kind in d.production.size():
		var total:float=d.processed[kind]+d.bag[kind]
		for store in d.vehicles+d.stations:total+=store.stock[kind]
		check(absf(d.production[kind]-total)<.001,"сорт %d, добыто %.6f кг, учтено %.6f кг"%[kind,d.production[kind],total])

func _free(pos:Vector3,mask:int=3)->bool:
	var shape:=CapsuleShape3D.new()
	shape.radius=DOORWAY.RADIUS
	shape.height=DOORWAY.HEIGHT
	var q:=PhysicsShapeQueryParameters3D.new()
	q.shape=shape
	q.collision_mask=mask
	q.transform=Transform3D(Basis.IDENTITY,pos+Vector3.UP*(DOORWAY.CENTER+.01))
	return player.get_world_3d().direct_space_state.intersect_shape(q,1).is_empty()

func _data(path:String)->Dictionary:
	var f:=FileAccess.open(path,FileAccess.READ)
	if not f:return {}
	if f.get_buffer(4)!="FRZN".to_ascii_buffer():return {}
	var d=f.get_var(false)
	f.close()
	return d if d is Dictionary else {}

func _restore(key:String,again:bool)->void:
	var source:=folder+key+".sav"
	var copy:=folder+key+"_new.sav"
	session.save_path=copy if again else source
	var original:=_data(source)
	if not check(original.has("ice") and not original.has("halts"),"исходник 1.5.0 "+key):return
	var before:=_data(copy) if again else original
	if again and not check(before.get("halts") is Dictionary,"не найдена обновлённая копия "+key):return
	if not check(not before.is_empty() and scene.begin(true) and not session.from_backup,"открытие "+key):return
	player=scene.player
	if key=="line":check(scene.ui.page=="line" and scene.dispatch.kind()=="bolts","возврат в открытый прибор")
	else:scene.open_menu("pause")
	var d:Dictionary=session.d
	var halt=scene.route.land.get("halt")
	var zone:=7 if key=="line" else (0 if key in ["water","scraper","iney"] else 1)
	check(halt!=null and halt.zone==zone,"новая станция "+key)
	check(d.get("halts") is Dictionary,"отдельное состояние станций "+key)
	for field in KEEP:
		check(original.has(field) and original.get(field)==d.get(field),key+" · прежнее значение "+field)
	if again:check(before.halts==d.halts,key+" · состояние станций после перезапуска")
	_balance(d)
	var here:Vector3=player.position
	var moved:bool=here.distance_to(before.player)>.1
	check(moved==(not again and key in ["wall","room","frost"]),key+" · перенос только при новом препятствии")
	if key=="frost":
		check(_free(original.player,1) and not _free(original.player,2),"в исходной позиции только наледь")
		check(_free(here) and here.distance_to(original.player)<1.,"с первого кадра рядом с наледью без соприкосновения")
	if not moved:check(here==before.player,key+" · точная позиция")
	check(d.player==here and here.distance_to(original.player)<18.,key+" · позиция вблизи исходной точки")
	for j in 3:await physics_frame
	if d.riding<0:check(_free(here),key+" · капсула свободна до движения")
	check(d.elapsed==before.elapsed and d.money==before.money,key+" · пауза")
	if not again:
		session.save_path=copy
		check(scene.save_game(),key+" · запись в отдельный файл")
	if key=="line":
		scene.menu_command("line_move",-1)
		check(scene.dispatch.model.x==-1,"прибор отвечает после загрузки")
	scene.close_menu()
	for j in 30:await physics_frame
	if key=="ride":
		Input.action_press("north")
		for j in 220:await physics_frame
		_release()
		check(player.position.z< -1320. and d.riding==1,"проезд мимо станции")
		check(session.vehicle(1).stock==original.vehicles[0].stock and d.bag==original.bag,"груз после проезда")
	elif key=="water":
		_press("transfer")
		_press("transfer")
		check(is_equal_approx(d.money,original.stations[0].bill) and d.ledger.size()==1,"однократная первая продажа")
	elif key=="iney":_finish_iney()
	else:
		if key in SPOTS:
			scene.route.local.open("key")
			check(not scene.route.local.reply("signal"),key+" · награда уже получена")
		check(player.is_on_floor(),key+" · опора после входа")
		check(d.money==original.money and d.crystals==original.crystals,key+" · нет повторных наград")
	_balance(d)
	check(_data(source)==original,key+" · исходный файл остался прежним")
	complete+=1
	print("Вход ",key," · ",original.player," → ",here," → ",player.position)
