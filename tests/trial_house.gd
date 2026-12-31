extends "res://tests/trial_base.gd"
## Водитель сам расчищает оранжерею, передаёт соседние вагоны машине,
## идёт к прибору и забирает ключи в конце участка.
const Layout = preload("res://train/layout.gd")
const Stand = preload("res://world/exhibits.gd")
const House := Vector3(0.,0.,-C.STEP*T.HOUSE)
var kind := F.VORTEX
var frames := 0

func _look(point:Vector3):
	var p = game.player
	var ray:Vector3 = (point-p.camera.global_position).normalized()
	var motion := InputEventMouseMotion.new()
	motion.screen_relative = Vector2(-angle_difference(p.yaw,atan2(-ray.x,-ray.z)),p.pitch-asin(ray.y))/(game.prefs.opts.sensitivity*.011)
	game._input(motion)

func _walk(point:Vector3) -> bool:
	var player = game.player
	var arrived := false
	for tick in 1190:
		var offset:Vector3 = point-player.position
		offset.y = .0
		if offset.length()<.215:
			arrived = true
			break
		_look(player.camera.global_position+offset.normalized()*4.+Vector3.DOWN*.36)
		Input.action_press("north")
		await physics_frame
	Input.action_release("north")
	await _frames(11)
	return _check(arrived,"проход в %s, игрок %s"%[point,player.position])

func _snap(name:String):
	if graphics:
		await RenderingServer.frame_post_draw
		var frame := view.get_texture().get_image()
		if _check(frame and not frame.is_empty() and frame.save_png(PICS+name+".png")==OK,"кадр "+name):
			frames += 1
	print("  %s   %.2f с   игрок %s   машина %s   %.1f кг   %s"%[name,run.d.elapsed,game.player.position,run.vehicle(kind).pos,run.d.trial.get("kg",.0),pilot.trial_status().phase])

func _interact(point:Vector3,key:String) -> bool:
	_look(point)
	await _frames(8)
	var h:Dictionary = game.player.cross
	if not _check(h.get("collider") and h.collider.get_meta("action","")==key,"под прицелом "+key+" в "+str(point)+" · "+game.prompt()): return false
	_key("interact")
	return true

func _driver() -> bool:
	if not _begin("Уход к оранжерее и возвращение за машиной"): return false
	run.earn(1200000.,"Испытательный бюджет")
	game.ui._action("equip",1)
	_check(run.d.tool==1 and run.improve("cargo"),"скребок и грузовая рама")
	if kind==F.BOREAL: _check(run.improve("cargo"),"рама под увеличенный рейс")
	run.d.clock = 17.45 if "--dusk" in args else 9.2
	var home := CENTRE+Vector3.BACK*9.6
	game.player.warp(home,.0,.0)
	game.route.sync(home,.16,true)
	await _frames(16)
	game.fleet.call_vehicle(kind)
	game.fleet.mount(kind)
	if not _check(run.d.riding==kind,"в кабине"): return false
	await _frames(6)
	Input.action_press("primary")
	for n in 2500:
		if run.clear_fraction(T.HOUSE)>=1.: break
		await physics_frame
	Input.action_release("primary")
	if not _check(S.Power.on(run.d,T.HOUSE),"вручную с поста водителя расчищен № 053"): return false
	await _frames(87)
	_audit("Подготовка")
	_key("map")
	await _frames(8)
	await _snap("01_map")
	if not _check(_button("trial_go") and pilot.trial_status().active and run.d.riding==-1,"передача управления"): return false
	await _frames(41)
	await _snap("02_departure")
	if not await _walk(House+Vector3(5.41,.0,-6.54)): return false
	var amount:float = run.d.trial.kg
	for tick in 155:
		if run.d.trial.kg>amount: break
		await physics_frame
	_check(run.d.trial.kg>amount,"контакт со льдом")
	await _frames(7)
	_look(run.vehicle(kind).pos+Vector3(.61,1.91,-.65))
	await _frames(5)
	await _snap("03_cut")
	return true

func _house() -> bool:
	if not await _walk(House+Vector3(3.43,.0,5.8)): return false
	if not await _interact(House+Layout.HANDLE,"door"): return false
	await _frames(59)
	if not _check(run.car_data(T.HOUSE).open and not game.route.cars[T.HOUSE].ramp_blocked(),"свободный трап"): return false
	if not await _walk(House+Vector3(.0,.0,5.8)): return false
	if not await _walk(House+Vector3(.15,.0,6.8)): return false
	_look(House+Stand.HIT+Vector3(-.26,.34,-.08))
	await _frames(19)
	await _snap("04_greenhouse")
	if not await _interact(House+Stand.HIT,"workbench"): return false
	await _frames(5)
	if not _check(game.ui.page=="workbench" and game.ui.bench_id==T.HOUSE,"прибор доступен"): return false
	_check(pilot.trial_status().active and run.d.trial.kg>0.,"на пути к оранжерее смена работает")
	var prior:Dictionary = run.d.shift.duplicate(true)
	var cash:float = run.d.money
	var gems:int = run.d.crystals
	for k in [0,1,1,2,2,0,1,2,0,1,1,2,2,0]:
		await _frames(4)
		if not _check(_button("panel_turn",[k,1]),"переливание в оранжерее"): return false
	_check(prior==run.d.shift and cash==run.d.money,"прибор приостанавливает движение и экономику")
	_check(run.d.discoveries.has(T.HOUSE) and run.d.crystals==gems+3,"собственная награда оранжереи")
	_key("menu")
	_cycle()
	await _frames(10)
	if not _check(pilot.shift_active() and game._in_saloon(T.HOUSE) and run.d.discoveries.has(T.HOUSE),"на месте внутри вагона после загрузки"): return false
	if not await _walk(House+Vector3(.0,.0,5.8)): return false
	if not await _walk(House+Vector3(3.48,.0,5.8)): return false
	return await _walk(House+Vector3(9.83,.0,4.73))

func _recover():
	# Обходим фонари и не встаём поперёк пути машины.
	if not await _walk(House+Vector3(9.86,.0,-49.7)): return
	for n in 4200:
		if not pilot.shift_active(): break
		await physics_frame
	var car:Dictionary = run.vehicle(kind)
	if not _check(pilot.trial_status().done and C.index_at(car.pos.z)==55,"смена завершена у № 056"): return
	_look(car.pos+Vector3(1.02,1.48,.0))
	await _frames(12)
	await _snap("05_parking")
	if not await _walk(car.pos+Vector3(2.07,.0,.45)): return
	if not await _interact(car.pos+Vector3.UP*1.35,"vehicle"): return
	_check(run.d.riding==kind and not pilot.shift_active(),"посадка в ту же машину")
	_check(announcements==1 and completions==1 and receipts.size()==4,"без повторов подсказок и выплат")
	_cycle()
	_audit("Маршрут завершён")

func _test():
	if not _install("trial_house"):
		quit(2)
		return
	if graphics:
		view.size = Vector2i(1600,1000)
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(PICS))
	if "--boreal" in args: kind = F.BOREAL
	if await _driver() and await _house(): await _recover()
	_check(not graphics or frames==5,"полный набор кадров")
	await _finished("TRIAL_HOUSE")
