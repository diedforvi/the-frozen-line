extends SceneTree
## Настоящий путь от вызова машины до заряда и добычи. Только бюджет
## испытательный. Грузы и запас энергии получаем в рабочей физике игры.
const C=preload("res://core/catalog.gd")
const S=preload("res://core/session.gd")
const Heat=preload("res://core/heat.gd")
const SAVE="user://field_heat_drive.sav"
const OUTPUT="user://works_review/"
var game
var run
var flags:PackedStringArray
var view:SubViewport
var folder:=""
var checks:=0
var failures:=0
var kind:=0
var snaps:=0

func _initialize() -> void:
	flags=OS.get_cmdline_user_args()
	if DisplayServer.get_name()!="headless":
		root.unfocusable=true
		root.mouse_passthrough=true
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true)
	call_deferred("_start")

func _ok(yes:bool,note:String) -> bool:
	checks+=1
	if not yes:
		failures+=1
		if failures<=22:printerr("ОШИБКА · машина ",kind," · ",note)
	return yes

func _frames(n:=4) -> void:
	for i in n:await physics_frame
	await process_frame

func _snap(name:String) -> void:
	if not view:return
	for i in 3:RenderingServer.force_draw(false,1./60.)
	var pic:=view.get_texture().get_image()
	var path:=folder+str(kind)+"_"+name+".png"
	_ok(not pic.is_empty() and pic.save_png(path)==OK,"снимок "+name)
	snaps+=1

func _press(action:String) -> void:
	var e:=InputEventAction.new()
	e.action=action
	e.pressed=true
	game._input(e)
	e.pressed=false
	game._input(e)

func _aim(yaw:float,pitch:float) -> void:
	var look:=InputEventMouseMotion.new()
	look.relative=Vector2(-wrapf(yaw-game.player.yaw,-PI,PI),(pitch-game.player.pitch)*(1. if game.prefs.opts.inverse else -1.))/(game.prefs.opts.sensitivity*.011)
	game._input(look)
	await _frames(3)

func _face(point:Vector3) -> void:
	var dir:Vector3=(point-game.player.camera.global_position).normalized()
	await _aim(atan2(-dir.x,-dir.z),asin(dir.y))

func _mass() -> void:
	var all:Array=[run.d.bag]
	for item in run.d.stations+run.d.vehicles:all.append(item.stock)
	for k in 6:
		var sum:float=run.d.processed[k]
		for a in all:
			_ok(a[k]>=-.00001,"масса без займов")
			sum+=a[k]
		_ok(absf(sum-run.d.production[k])<.0001,"баланс сорта "+str(k))
	var liquid:float=run.d.sold
	for s in run.d.stations+run.d.vehicles:liquid+=s.water
	_ok(absf(liquid-run.d.melted)<.0001,"баланс воды")

func _ready_vehicle() -> bool:
	if not _ok(game.begin(false),"новая игра"):return false
	game.ui.visible="ui" in flags
	run.d.money=10000000.
	_ok(run.equip(1) and run.improve("melt") and run.improve("melt") and run.improve("speed") and run.improve("yield"),"основа")
	_ok(run.prototype("geyser"),"контур")
	for key in ["heat_drive","heat_drive","heat_reserve","heat_reserve","heat_pipes","heat_nozzle","heat_salt"]:
		_ok(run.invest(key),key)
	if kind>=3:
		_ok(run.invest("heat_idle") and run.invest("heat_boost"),"усиление")
	var cash:float=run.d.money
	game.fleet.call_vehicle(kind)
	await _frames(9)
	var v:Dictionary=run.vehicle(kind)
	if not _ok(not v.is_empty() and cash-C.VEHICLES[kind][1]==run.d.money,"покупка транспорта"):return false
	_ok(S.weight(v.stock)==0. and not v.has("heat"),"пустые кузов и термос")
	game.fleet.mount(kind)
	await _frames(7)
	if not _ok(run.d.riding==kind,"посадка"):return false
	_ok("Тепло" in game.prompt(),"индикация в кабине")
	_press("primary")
	await _frames(10)
	if kind<3:
		_ok(run.d.mined==0.,"слабый заряд")
	else:
		# У тяжёлой машины штатная насадка работает и без заряда.
		_ok(run.d.mined>0.,"штатная работа после покупки")
	var start:Vector3=v.pos
	Input.action_press("north")
	await _frames(234)
	Input.action_release("north")
	await _frames(94)
	var heat=game.logistics.heat
	_ok(game.fleet.speed==0. and v.pos.distance_to(start)>26.,"разгон и торможение")
	if not _ok(heat.stored(v)>1.34,"заряд за поездку %.3f"%heat.stored(v)):return false
	print("Машина ",kind," · путь %.2f м · заряд %.3f с · положение "%[v.pos.distance_to(start),heat.stored(v)],v.pos)
	_snap("forward")
	await _aim(0.,-.43)
	_snap("panel")
	return true

func _target() -> bool:
	var v:Dictionary=run.vehicle(kind)
	var i:=C.index_at(v.pos.z)
	for delta in [-4.,-2.,1.,3.,5.,-6.,7.,0.]:
		await _face(Vector3(1.95,2.1,-20.*i+delta))
		var hit:Dictionary=game.player.look_ray(Heat.STEAM_REACH)
		if not hit.is_empty() and hit.collider.get_meta("ice_id",-2)==i:
			return true
	return false

func _pause() -> void:
	var v:Dictionary=run.vehicle(kind)
	var charge:float=game.logistics.heat.stored(v)
	var previous:float=run.d.melted
	var moment:float=run.d.elapsed
	var hot=game.fleet.vehicles[kind].thermal
	var frame:float=hot._time
	game.open_menu("pause")
	await _frames(29)
	_ok(run.d.elapsed==moment and run.d.melted==previous,"расчёт на паузе")
	_ok(frame==hot._time and game.logistics.heat.stored(v)==charge,"заряд и привод на паузе")
	game.close_menu()

func _snapshot() -> bool:
	var v:Dictionary=run.vehicle(kind)
	var charge:float=game.logistics.heat.stored(v)
	var kg:float=run.d.mined
	if not _ok(game.save_game(),"сохранение"):return false
	if not _ok(game.begin(true),"загрузка"):return false
	game.ui.visible="ui" in flags
	v=run.vehicle(kind)
	_ok(run.d.riding==kind,"снова в кабине")
	_ok(kg==run.d.mined and game.logistics.heat.stored(v)==charge,"масса и тепло после загрузки")
	await _frames(5)
	_mass()
	return true

func _hot() -> void:
	var v:Dictionary=run.vehicle(kind)
	var heat=game.logistics.heat
	# Уход луча и выключенное сопло не должны менять ни один счётчик.
	var start:float=run.d.mined
	var charge:float=heat.stored(v)
	await _aim(.66,1.08)
	_press("primary")
	await _frames(14)
	_ok(run.d.mined==start and heat.stored(v)==charge,"промах")
	if not _ok(await _target(),"свежий лёд в пределах сопла"):return
	run.toggle_part("heat_nozzle")
	_press("primary")
	await _frames(14)
	_ok(run.d.mined==start and heat.stored(v)==charge,"сопло без питания")
	run.toggle_part("heat_nozzle")
	_snap("aim")
	_press("primary")
	await _frames(5)
	var first:float=run.d.mined-start
	if not _ok(first>0. and is_equal_approx(S.weight(v.stock),first),"правильный приёмник сопла"):return
	_ok(is_equal_approx(charge-heat.stored(v),Heat.STEAM_COST),"оплата одного импульса")
	_ok(heat.signals[kind].get("jet",0.)>0.,"горячая струя")
	_snap("jet")
	_press("primary")
	await _frames(5)
	_ok(run.d.mined==start+first,"ограничение частоты")
	await _pause()
	if not await _snapshot():return
	heat=game.logistics.heat
	v=run.vehicle(kind)
	var strikes:=1
	var id:=C.index_at(v.pos.z)
	for delta in [-2.2,-1.,.34,1.7,3.3,4.6,5.9]:
		if heat.stored(v)<Heat.STEAM_COST:break
		await _face(Vector3(1.94,1.7,-20.*id+delta))
		var before:float=run.d.mined
		_press("primary")
		await _frames(21)
		if run.d.mined>before:strikes+=1
	_ok(strikes>=3,"серия точных импульсов")
	_ok(is_equal_approx(charge-heat.stored(v),Heat.STEAM_COST*strikes),"списано за успешные импульсы")
	print("Сопло ",kind," · попаданий ",strikes," · скол %.3f кг · партия %.3f кг"%[first,S.weight(v.stock)])
	_mass()
	if kind==1: await _return_to_depot()

func _return_to_depot() -> void:
	# Возвращаем груз под ходом. Первую порцию воды двигатель продаёт сразу.
	var v:Dictionary=run.vehicle(kind)
	var heat=game.logistics.heat
	var start:float=run.d.sold
	await _aim(.0,-.08)
	Input.action_press("south")
	for tick in 660:
		if v.pos.z>=-4.8:break
		await physics_frame
	Input.action_release("south")
	await _frames(78)
	_ok(run.d.sold>start and run.d.money>0.,"продажа на ходу")
	var s:Dictionary=run.station(0)
	var cargo:float=S.weight(v.stock)
	print("У депо · ",v.pos," · остаток %.3f кг · продано %.3f л · тепло %.3f с"%[cargo,run.d.sold-start,heat.stored(v)])
	if not _ok(s.pos.distance_to(v.pos)<=8.5 and cargo>.1,"остаток у станции"):return
	_press("transfer")
	_ok(S.weight(s.stock)>.1,"выгрузка станции")
	_ok(run.invest("heat_idle") and run.invest("heat_grid"),"сеть")
	_press("interact")
	await _frames(9)
	_ok(run.d.riding==-1 and heat.signals[kind].get("grid",0.)>0.,"подача тепла после выхода")
	await _face(v.pos+Vector3.UP)
	_snap("network")
	await _face(v.pos.lerp(s.pos,.43)+Vector3.UP*.94)
	_snap("pipe")
	await _pause()
	_mass()
	if not await _snapshot_foot():return
	v=run.vehicle(kind)
	heat=game.logistics.heat
	# Проход к борту первого вагона. Держим технику рядом с точкой отбора.
	game.player.gamepad_walk=Vector2.UP.rotated(game.player.yaw)
	for tick in 67:
		if game.player.position.z<v.pos.z-2.29:break
		await physics_frame
	game.player.gamepad_walk=Vector2.LEFT.rotated(game.player.yaw)
	for tick in 146:
		if game.player.position.x<4.12:break
		await physics_frame
	game.player.gamepad_walk=Vector2.ZERO
	await _frames(9)
	_ok(game.player.position.x<4.6,"подход к вагону")
	await _face(Vector3(1.95,1.9,game.player.position.z-.71))
	var total:float=run.d.mined
	_press("primary")
	await _frames(27)
	var delta:float=run.d.mined-total
	print("Подбор с земли · позиция ",game.player.position," · расстояние %.2f м · добыто %.3f кг"%[game.player.position.distance_to(v.pos),delta])
	_ok(delta>.01 and S.weight(run.d.bag)<.00001,"лёд со скребка забран")
	_ok(heat.signals[kind].get("feed",0.)>0.,"змеевик втянул пробу")
	await _face(v.pos+Vector3.UP*.74)
	_snap("feed")
	_mass()

func _snapshot_foot() -> bool:
	var time:float=game.logistics.heat.stored(run.vehicle(kind))
	if not _ok(game.save_game() and game.begin(true),"перезапуск с активной сетью"):return false
	_ok(run.d.riding==-1 and game.logistics.heat.stored(run.vehicle(kind))==time,"сеть в сохранении")
	game.ui.visible="ui" in flags
	await _frames(7)
	_mass()
	return true

func _big() -> void:
	if not _ok(await _target(),"прицел рабочего органа"):return
	await _pause()
	if not await _snapshot():return
	var kg:float=run.d.mined
	var goal:Vector3=game.player.probe.position
	_press("primary")
	await _frames(7)
	var base:float=run.d.mined-kg
	_ok(base>.01 and game.fleet.target.distance_to(goal)<.03,"обычная выемка")
	_snap("normal")
	_mass()
	if not _ok(game.begin(true),"повтор из той же позиции"):return
	game.ui.visible="ui" in flags
	await _frames(5)
	var v:Dictionary=run.vehicle(kind)
	var heat=game.logistics.heat
	_ok(heat.stored(v)>=Heat.BOOST_COST[kind],"заряжен маховик")
	var before:float=heat.stored(v)
	Input.action_press("sprint")
	_press("primary")
	await _frames(3)
	Input.action_release("sprint")
	_ok(heat.signals.get(kind,{}).get("burst",0.)>0.,"форсирование")
	var hard:float=run.d.mined-kg
	print("Машина ",kind," · обычная %.3f кг · с разгоном %.3f кг · расход %.3f с"%[base,hard,before-heat.stored(v)])
	_ok(game.fleet.target.distance_to(goal)<.03 and hard>=base-.001,"один и тот же центр, размер не уменьшается")
	_ok(before-heat.stored(v)>=Heat.BOOST_COST[kind]-.001,"расход маховика")
	await _frames(4)
	_snap("burst")
	_mass()
	await _pause()
	await _snapshot()
	_ok(is_equal_approx(run.d.mined,hard+kg),"без повтора усиленного удара")
	_mass()

func _start() -> void:
	game=load("res://main.tscn").instantiate()
	game.test_mode=true
	if DisplayServer.get_name()!="headless":
		view=SubViewport.new()
		view.size=Vector2i(1280,800)
		view.world_3d=World3D.new()
		view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
		root.add_child(view)
		view.add_child(game)
		folder=OUTPUT+("hot" if flags.is_empty() or flags[0].is_valid_int() else flags[0])+"/"
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	else:root.add_child(game)
	game.set_process_input(false)
	run=game.run
	run.save_path=SAVE
	game.prefs.save_path="user://field_heat_drive_prefs.cfg"
	game.prefs.opts.autosave=false
	game.prefs.opts.motion=false
	game.prefs.opts.quality=2 if view else 0
	game.prefs.opts.vsync=false
	game.configure()
	var requested:=[]
	for token in flags:
		if token.is_valid_int():requested.append(int(token))
	if requested.is_empty():requested=[1,2,3,4,5]
	for k in requested:
		kind=k
		if await _ready_vehicle():
			if k<3:await _hot()
			else:await _big()
	print("Машины с контуром · проверок ",checks," · кадров ",snaps," · ошибок ",failures)
	game.queue_free()
	await process_frame
	await process_frame
	quit(0 if failures==0 else 2)
