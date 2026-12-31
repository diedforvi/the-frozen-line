extends "res://tests/field_door.gd"
## Два маршрута с одинаковым началом. Ветку определяет надпись у окна
## после первой продажи. До открытия цели не обращаемся к координатам груза.
var follow:=false
var profile:="beginner"
var checkpoints:=[]
var last_stage:=""
var extra:=0.
var saved_count:=0

func go() -> void:
	var args:=OS.get_cmdline_user_args()
	if not args.is_empty():profile=args[0]
	if not profile.is_valid_identifier():
		quit(2)
		return
	graphical=DisplayServer.get_name()!="headless"
	folder="res://.cache/"+profile+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	scene=load("res://main.tscn").instantiate()
	scene.test_mode=true
	root.add_child(scene)
	scene.set_process_input(false)
	scene.run.save_path="user://route_"+profile+".sav"
	scene.begin(false)
	session=scene.run
	player=scene.player
	smelter=session.d.stations[0]
	started=Time.get_ticks_msec()
	await _advance(20)
	await _snap("00_first_view")
	await _tour()
	_release()
	_flush()
	var log:=FileAccess.open(folder+"review.json",FileAccess.WRITE)
	log.store_string(JSON.stringify({"version":Engine.get_version_info().string,"mode":profile,"graphical":graphical,
		"follow":follow,"events":checkpoints,"batches":deliveries,"extra":extra,"loads":saved_count,"end":_now(),"error":failed},"\t"))
	log.close()
	print("РЕЗУЛЬТАТ ",profile," подсказка ",follow," получено ",extra," ",_now()," ",failed)
	if not failed.is_empty():
		printerr("НЕУДАЧА ",failed)
		await _snap("error")
		quit(2)
		return
	scene._exit_clean()

func event(name:String,pic:bool=true):
	var shot:=_now()
	shot["event"]=name
	shot["prompt"]=scene.prompt()
	if not checkpoints.is_empty() and checkpoints.back().event==name:return
	checkpoints.append(shot)
	last_stage=name
	print(name," %.1f с · %d попаданий · %.2f ₽ · %d сдач · %.1f м "%[shot.elapsed,shot.hits,shot.money,shot.trips,shot.metres],scene.prompt())
	if pic:await _snap("%02d_"%checkpoints.size()+name)

func reload_game():
	if not failed.is_empty():return
	var before:=_now()
	var copied:Dictionary=session.d.get("delivered",{}).duplicate(true)
	var ramp:bool=session.d.get("first_ramp",false)
	if not scene.save_game() or not scene.begin(true):
		_fail("Загрузка партии")
		return
	session=scene.run
	player=scene.player
	smelter=session.d.stations[0]
	saved_count+=1
	_check_restored(before)
	if copied!=session.d.get("delivered",{}) or ramp!=session.d.get("first_ramp",false):_fail("Сброшены награды")
	await _advance(20)

func _hit() -> void:
	if not failed.is_empty():return
	while player.miner.rest>0. and failed.is_empty():await _advance()
	await _advance(8)
	var before:int=session.d.hits
	_press("secondary" if scene.prompt().contains("Сгрести вдоль") else "primary")
	clicks+=1
	while player.miner.windup>=0. and failed.is_empty():await _advance()
	await _advance(10)
	if session.d.hits==before:_fail("Удар по метке не снял лёд "+str(player.cross))

func _tour():
	_press("store")
	await _advance(40)
	scene.ui._action("wish",["tools",1])
	_press("store")
	await _advance(19)
	# Первое действие с того же ракурса, куда смотрит игрок после высадки.
	await _hit()
	await event("first_hit")
	await _aim(scene.route.cars[0].handle_pos())
	for j in 4:
		if _tag()=="door":break
		await _hit()
	await event("handle")
	_press("interact")
	await _advance(51)
	if not session.d.cars[0].get("open",false):
		_fail("Ручка не сработала")
		return
	await event("door")
	# Частичная первая сдача. Открываем рюкзак в радиусе приёма.
	await _walk(smelter.pos+Vector3(-1.85,0.,-3.49))
	await _aim(smelter.pos+Vector3.UP*1.35)
	_press("pack")
	await _advance(12)
	await _snap("pack_empty_bill")
	if scene.ui.page!="pack":
		_fail("Нет рюкзака")
		return
	scene.ui._action("transfer",smelter)
	await _advance(4)
	if scene.ui.page=="":_press("pack")
	var melted:float=session.d.melted
	var elapsed:float=session.d.elapsed
	await _advance(102)
	if melted!=session.d.melted or elapsed!=session.d.elapsed:_fail("Плавка без закрытия рюкзака")
	await _snap("pack_paused")
	_press("pack")
	await _advance(71)
	_press("transfer")
	await _advance(18)
	if session.d.money<.01 or S.weight(session.d.bag)>EPS:
		_fail("Нет выручки")
		return
	await event("first_sale")
	await _aim(scene.route.cars[0].handle_pos())
	await _advance(18)
	follow=session.d.get("starter_shown",false) and player.get("package_hint") and player.get("package")!=null
	print("Проверка видимости ",session.d.get("starter_shown",false)," ",player.get("package")," вид ",root.get_visible_rect()," ",player.camera.unproject_position(player.package.pickup) if player.get("package") else Vector2.ZERO)
	await event("choice")
	if follow:
		await _window()
		if not failed.is_empty():return
		await _ramp()
		if not failed.is_empty():return
		await _center()
	if not failed.is_empty():return
	await event("finish_mining",false)
	if follow and session.d.money+S.weight(session.d.bag)>=C.TOOLS[1][1] and session.d.money<C.TOOLS[1][1]:
		await _deliver(C.TOOLS[1][1])
	await _stage(1)
	if not failed.is_empty():return
	await event("scraper")
	await reload_game()
	await event("restored")
	if absf(session.d.money+280.-session.d.sold-extra)>.001:_fail("Ошибка баланса выручки")
	if profile.begins_with("after") and not follow:_fail("Цель не видна с маршрута")
	if session.d.tools!=[0,1] or session.d.tool!=1:_fail("Скребок не сохранился")

func _window():
	var point:Vector3=player.package.pickup
	await _walk(Vector3(3.43,0.,point.z))
	await _aim(point)
	await _advance(14)
	await event("window")
	var last_free:=0
	var recheck:=false
	for j in 40:
		if not failed.is_empty():return
		if S.weight(session.d.bag)>=session.value("bag")-EPS:
			await _deliver(280)
			await _walk(Vector3(3.43,0.,point.z))
			await _aim(point)
			await _advance(8)
		if not player.package:
			_fail("Сумка пропала")
			return
		var fasteners:int=player.package.count
		if fasteners>last_free:
			await event("pin_%d"%fasteners,fasteners in [1,3,6])
			last_free=fasteners
		if fasteners==6:break
		if not recheck and fasteners>=2:
			await reload_game()
			if not player.package or player.package.count!=fasteners:
				_fail("Не восстановлены свободные крепления")
				return
			recheck=true
		var target:Vector3=player.package.mark
		if target==Vector3.ZERO:
			_fail("Метка крепления не видна")
			return
		await _aim(target)
		await _advance(5)
		await _hit()
	await _aim(point)
	await _advance(16)
	if _tag()!="package":
		_fail("Не получается забрать сумку при "+str(last_free)+" креплениях. "+str(player.cross))
		return
	await event("package")
	var money:float=session.d.money
	var cap:float=session.value("bag")
	_press("interact")
	await _advance(8)
	if money+32.!=session.d.money or session.value("bag")!=cap+8.:
		_fail("Не начислен карман с сумкой")
		return
	extra+=32.
	await event("pocket")
	await reload_game()
	_press("interact")
	await _advance(12)
	if money+32.!=session.d.money or session.value("bag")!=cap+8.:_fail("Дважды получена награда за сумку")

func _ramp():
	await _walk(STAND)
	await _aim(Vector3(1.7,.64,5.8))
	await event("stairs")
	var sold0:float=session.d.sold
	var before:float=session.d.money
	for j in 78:
		if not failed.is_empty():return
		if not scene.route.ramp_blocked(0):break
		if S.weight(session.d.bag)>=session.value("bag")-EPS:
			await _deliver(280)
			await _walk(STAND)
		if player.foot_of_ramp==Vector3.ZERO:
			_fail("Ступени без метки")
			return
		await _aim(player.foot_of_ramp)
		await _advance(7)
		if not player.target_ramp:
			print("Кромка ",player.foot_of_ramp," ",scene.prompt()," дистанция ",player.foot_of_ramp.distance_to(player.camera.global_position))
			await _walk(Vector3(2.88,0.,5.8))
			await _aim(player.foot_of_ramp)
			await _advance(8)
		await _hit()
	await _advance(45)
	if scene.route.ramp_blocked(0) or not session.d.get("first_ramp",false):_fail("Не выдвигается трап")
	if absf(session.d.money-before-session.d.sold+sold0-25.)>.001:_fail("Неверная премия за восстановление трапа")
	extra+=25.
	await _aim(Vector3(1.7,1.05,5.8))
	await event("deployed")
	await reload_game()

func _center():
	for j in 40:
		if failed!="" or session.d.money>=280.:return
		if S.weight(session.d.bag)>=session.value("bag")-EPS:
			await _deliver(280)
			if session.d.money>=280.:return
			await _walk(STAND)
		if player.doorway.point==Vector3.ZERO:
			await event("entry_free")
			await _walk(Vector3(0.,0.,5.8))
			if failed!="":return
			await _aim(scene.route.cars[0].breaker_pos())
			await _advance(20)
			if _tag()!="breaker":
				_fail("Щиток недоступен")
				return
			_press("interact")
			await _take_lever()
			await _advance(48)
			await event("lights")
			var prev:float=session.d.money
			await _use("suitcase",L.PICKS[0],"loot","loot")
			extra+=session.d.money-prev
			await event("find")
			if session.d.money<280.:
				await _walk(Vector3(0.,0.,5.8))
				await _walk(STAND)
			return
		await _aim(player.doorway.point)
		await _advance(6)
		await _hit()

