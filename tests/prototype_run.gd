extends "res://tests/field_trip.gd"
# Проверяет оборот сменных капсул, четыре проекта, сохранения и физические эффекты.
# Стенд задаёт только начальный бюджет и пройденный порог выдачи рамы.
const Tech=preload("res://core/rail_tech.gd")
var verified:=0
var report:=[]
var out:="res://.cache/"
var chamber:=[]
var stage:=""

func _initialize():
	if DisplayServer.get_name()!="headless":
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true)
		root.mouse_passthrough=true
	call_deferred("go")

func _ok(yes:bool,note:String):
	verified+=1
	if not yes:
		printerr("ПРОВЕРКА ",stage," ",note)
		_fail(note)

func go() -> void:
	graphical=DisplayServer.get_name()!="headless"
	folder=out
	goal=0
	scene=load("res://main.tscn").instantiate()
	scene.test_mode=true
	root.add_child(scene)
	scene.run.save_path="user://prototype_stand.sav"
	session=scene.run
	session.reset()
	started=Time.get_ticks_msec()
	await _prepare()
	if failed=="": await _route(false)
	if failed=="": await _route(true)
	if failed=="": await _route(true,true)
	if failed=="":
		_ok(report[2].hits==report[1].hits and report[2].mass==report[0].mass and report[2].money==report[0].money,"совпадение маршрута звена")
		_ok(report[2].time<report[1].time,"преимущество звена")
	if failed=="": await _tests()
	if failed=="":
		_ok(report[0].mass==report[1].mass,"отличается масса за два заезда")
		_ok(report[0].money==report[1].money,"отличается выручка")
		_ok(report[1].walk<report[0].walk*.45,"дрон не сэкономил ходьбу")
	_release()
	print("ПРОЕКТЫ · ",verified," проверок, ",failed," ",report)
	var stream:=FileAccess.open(out+"prototype_report.json",FileAccess.WRITE)
	stream.store_string(JSON.stringify({"routes":report,"error":failed,"tests":verified},"\t"))
	quit(0 if failed=="" else 2)

func _prepare():
	stage="старт"
	session.d.money=1750000.
	session.d.sold=3600.
	session.d.player=Vector3(3.55,.006,-12.1)
	_ok(not session.prototype("swift"),"проект куплен без скребка")
	_ok(session.equip(1) and session.equip(2),"инструменты")
	_ok(not session.prototype("swift"),"проект куплен без замка")
	_ok(session.improve("bag"),"вместимость")
	_ok(not session.prototype("swift"),"пропущен обязательный узел")
	_ok(session.improve("boots"),"снегоступы")
	_ok(session.write_save(),"базовое сохранение")
	await physics_frame

func _load_profile(path:String):
	_release()
	session.save_path=path
	_ok(scene.begin(true),"загрузка "+path)
	player=scene.player
	smelter=session.d.stations[0]
	await _advance(20)

func _shoot():
	# Стандартное управление. На каждом рейсе начинаем новую полосу.
	for j in range(20):
		if not failed.is_empty(): return
		if chamber.is_empty(): _fail("не хватило лёда");return
		var point:Vector3=chamber.pop_front()
		if absf(player.position.z-point.z)>.64 or player.position.x>4.06: await _walk(Vector3(3.50,0.,point.z-.19))
		await _aim(point)
		await _advance(11)
		var hit:Dictionary=player.look_ray(3.4)
		if hit.is_empty() or not hit.collider.has_meta("ice_id"): continue
		while player.miner.rest>0. and failed=="": await _advance()
		_press("primary")
		while player.miner.windup>=0. and failed=="": await _advance()
		if S.weight(session.d.bag)>=session.value("bag")-.002: return
		if scene.logistics.swarm.in_transit() and S.weight(session.d.bag)<.001:return
	_fail("20 ударов не заполнили рюкзак")

func _station_visit():
	await _walk(smelter.pos+Vector3(-1.32,0,-2.16))
	await _aim(smelter.pos+Vector3.UP*1.35)
	await _advance(15)
	_ok(not player.cross.is_empty() and player.cross.collider.get_meta("action","")=="works","плавильня под прицелом")
	if failed=="": _press("interact")
	await _advance(18)
	_ok(S.weight(session.d.bag)<.002,"разгрузка")
	_ok(scene.ui.page=="","не открыто лишнее меню")

func _wait_handover() -> void:
	for q in 1400:
		if failed!="" or S.weight(session.d.bag)<.001: return
		await _advance()
	_fail("«Стриж» не забрал рюкзак "+str(session.d.swift))

func _route(enabled:bool,advanced:bool=false):
	stage="звено" if advanced else ("дрон" if enabled else "пешком")
	await _load_profile("user://prototype_stand.sav")
	session.save_path="user://prototype_group.sav" if advanced else ("user://prototype_swift.sav" if enabled else "user://prototype_foot.sav")
	if enabled:
		scene.open_menu("upgrades")
		scene.ui._action("tech_node","swift")
		await _advance(12)
		await _snap("project_available")
		var before:float=session.d.money
		scene.ui._action("buy_kit","swift")
		_ok(session.d.mods.has("swift") and absf(before-session.d.money-Tech.RARE.swift[1])<.001,"покупка")
		_ok(not session.prototype("swift"),"повторная покупка")
		await _advance(12)
		await _snap("project_owned")
		if advanced:
			for tag in ["swift_range","swift_speed","swift_speed","swift_speed","swift_sort","swift_early","swift_extra","swift_extra"]:
				var cost:int=session.quote(tag)
				var balance:float=session.d.money
				_ok(session.invest(tag) and is_equal_approx(balance-session.d.money,cost),"сборка "+tag)
			session.d.swift.threshold=1.
			_ok(scene.logistics.swarm.units().size()==3,"три аппарата")
		scene.close_menu()
		await _advance(20)
	var base:=_now()
	chamber.clear()
	for k in range(42):
		for h in [1.32,2.60,.35,3.8]: chamber.append(Vector3(2.,h,-12.26-1.6*k))
	for repeat in range(8):
		if failed!="": return
		await _shoot()
		if enabled:
			await _wait_handover()
			if repeat==2:
				var flying:=false
				for u in scene.logistics.swarm.units():
					if S.weight(u.stock)>.01 and u.phase=="to_station":flying=true
				_ok(flying,"груз в пути")
				_ok(scene.save_game(),"запись в полёте")
				var snapshot:Dictionary=session.d.swift.duplicate(true)
				_ok(scene.begin(true),"чтение в полёте")
				player=scene.player
				smelter=session.d.stations[0]
				_ok(session.d.swift==snapshot,"положение и содержимое капсулы")
				await _advance(7)
			if repeat==3: await _snap("squad_shipment" if advanced else "project_shipment")
		else: await _station_visit()
	if enabled:
		while session.d.swift.trips<8 and failed=="" and session.d.elapsed-base.elapsed<380.: await _advance()
		_ok(session.d.swift.trips==8 and S.weight(session.d.swift.stock)<.001,"восемь рейсов")
		await _station_visit()
	while S.weight(smelter.stock)>.001 and failed=="": await _advance()
	if smelter.bill>.001:
		_press("interact")
		await _advance(12)
	var now:=_now()
	_ok(absf(now.sold-base.sold-now.mined+base.mined)<.001,"сохранение массы льда")
	_ok(S.weight(session.d.bag)<.001 and smelter.bill<.001,"нет незавершённых переводов")
	var final:={"type":stage,"initial":base.money,"fleet":session.d.swift.get("wing",[]).size()+(1 if enabled else 0),"flights":session.d.swift.trips,"helpers":session.d.swift.get("wing",[]).map(func(a):return a.trips),"time":now.elapsed-base.elapsed,"walk":walked-base.metres,"mass":snappedf(now.sold-base.sold,.001),"hits":now.hits-base.hits,"money":snappedf(now.money-base.money,.001),"trips":now.trips-base.trips}
	report.append(final)
	print(final)
	_ok(scene.save_game(),"запись по итогу")
	await _load_profile(session.save_path)
	_ok(enabled==session.d.mods.has("swift") and session.d.swift.trips==(8 if enabled else 0),"результат после загрузки")

func _tests():
	stage="Якорь"
	_ok(not session.prototype("winch"),"ограничение")
	_ok(session.improve("power") and session.improve("jump"),"условия")
	_ok(session.prototype("winch"),"покупка")
	player.warp(Vector3(5.26,0.,2.2),PI*.5,.73)
	await _advance(8)
	await _aim(Vector3(2.0,4.11,2.2))
	_ok(player.probe.get("collider")!=null and player.probe.collider.has_meta("ice_id"),"лёд у крыши")
	_press("winch")
	_ok(player.hooked,"трос выпущен")
	var top_y:=0.
	for j in range(135):
		await _advance()
		top_y=maxf(top_y,player.position.y)
		if j==18: await _snap("project_anchor")
		if failed!="": return
	print("Вертикальный подъём ",top_y)
	_ok(top_y>3.6 and not player.hooked,"подъём и снятие троса")
	stage="Гейзер"
	_ok(not session.prototype("geyser"),"ограничение")
	_ok(session.improve("melt") and session.improve("melt") and session.improve("speed"),"условия")
	scene.fleet.call_vehicle(1)
	var v:Dictionary=session.vehicle(1)
	_ok(v.size()>0,"машина")
	player.warp(v.pos+Vector3(2.,0.,0.),1.56,0.)
	scene.fleet.mount(1)
	v.stock[0]=340.
	Input.action_press("north")
	await _advance(80)
	_ok(is_equal_approx(S.weight(v.stock),340.),"до установки")
	_ok(session.prototype("geyser"),"покупка")
	var start:float=session.d.money
	await _advance(120)
	Input.action_release("north")
	_ok(S.weight(v.stock)<310. and is_equal_approx(start+340.-S.weight(v.stock),session.d.money),"плавка при движении")
	print("В пути обработано ",340.-S.weight(v.stock)," кг")
	scene.fleet.dismount()
	stage="Эстафета"
	_ok(not session.prototype("relay"),"ограничение")
	_ok(session.improve("robot") and session.improve("drill") and session.prototype("relay"),"покупка")
	var robot:Dictionary=session.new_device(3,Vector3(6.,0.,-16.),)
	robot.zone=0
	robot.target=1
	robot.reach=1
	robot.extend=true
	var prev:float=session.d.auto_kg
	for j in range(500):
		await _advance()
		if failed!="" or session.d.auto_kg>prev: break
	_ok(robot.zone==1 and robot.target==1 and session.d.auto_kg>prev,"робот на следующем вагоне")
	stage="Проводник"
	_ok(not session.prototype("pilot"),"блокировка без рамы")
	_ok(session.improve("cargo") and session.prototype("pilot"),"покупка")
	stage="Север"
	_ok(not session.prototype("dispatch"),"ограничение")
	_ok(session.improve("line") and session.improve("transfer") and session.prototype("dispatch"),"покупка")
	session.save_path="user://prototype_all.sav"
	_ok(scene.save_game(),"сохранение устройств")
	await _load_profile(session.save_path)
	for key in Tech.RARE: _ok(session.d.mods.has(key),key+" после загрузки")
	_ok(session.station(robot.id).get("extend",false),"автопереход после загрузки")
	_ok(S.weight(session.vehicle(1).stock)>0.,"сохранился частичный груз")
