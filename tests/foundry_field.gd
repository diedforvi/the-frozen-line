extends SceneTree
## Действующая плавильня в основной сцене. Первый груз добывает персонаж.
## Затем для отслеживания сортов задаются контрольные партии известной массы.
const SAVE:="user://foundry_field.sav"
const S=preload("res://core/session.gd")
const C=preload("res://core/catalog.gd")
const HOME:=Vector3(6.7,.0,10.4)
const EPS:=.0001
var game
var run
var failures:=0
var checks:=0
var reloads:=0
var rack:=0
var belt:=0
var second:=0

func _initialize():
	if DisplayServer.get_name()!="headless":
		root.unfocusable=true
		root.mouse_passthrough=true
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true)
	_go.call_deferred()

func _ok(yes:bool,note:String) -> bool:
	checks+=1
	if not yes:
		failures+=1
		if failures<=24: printerr("Ошибка · ",note)
	return yes

func _step(frames:int=3):
	for j in frames: await physics_frame
	await process_frame

func _press(key:String):
	var e:=InputEventAction.new()
	e.action=key
	e.pressed=true
	game._input(e)

func _face(from:Vector3,target:Vector3):
	var dir:=(target-from-Vector3.UP*1.619).normalized()
	game.player.warp(from+Vector3.UP*.004,atan2(-dir.x,-dir.z),asin(dir.y))

func _near(offset:Vector3,y:float=1.35):
	var site:Dictionary=run.station(0)
	var base:Vector3=site.pos
	_face(base+offset.rotated(Vector3.UP,site.rot),base+Vector3.UP*y)

func _target() -> bool:
	var ray:Dictionary=game.player.cross
	return not ray.is_empty() and ray.collider.get_meta("action","")=="works" and ray.collider.get_meta("device_id",-1)==0

func _cargo(stock:Array,factor:float):
	for k in 6:
		var kg:float=(k+1)*factor
		stock[k]+=kg
		run.charge(k,kg,"bench")

func _ledger():
	for k in 6:
		var kg:float=run.d.bag[k]+run.d.processed[k]
		for s in run.d.stations+run.d.vehicles:
			kg+=s.stock[k]
		_ok(absf(kg-run.d.production[k])<EPS,"Баланс по сорту %s %.6f вместо %.6f"%[C.ICE[k],kg,run.d.production[k]])

func _view(id:int=0) -> Dictionary:
	return game.fleet.machines.get(id,{})

func _visible(key:String,id:int=0) -> bool:
	var p=_view(id).model._foundry.gear.get(key)
	return p!=null and p.visible and p.mesh!=null

func _variant(kit:Vector4i,rare:bool,chain:int,id:int=0):
	var v:=_view(id)
	if not _ok(not v.is_empty(),"Модель станции № %d"%id): return
	var m=v.model
	_ok(m._foundry_levels==kit and m._crystal==rare,"Уровни станции № %d"%id)
	_ok(_visible("heater",id) and _visible("intake",id),"Основа")
	_ok(_visible("pump",id)==(kit.w>0) and _visible("crystal",id)==rare and _visible("filters",id)==(kit.z>0),"Водоподготовка")
	_ok(m._mod_levels.x==chain and m._body.get_shader_parameter("module_level")==chain,"Состояние каскада")
	_ok(m.size_box()==v.size and (v.size.y>3.7)==(chain>0),"Габарит узла")
	_ok(v.body.get_meta("action")=="works" and v.body.get_meta("device_id")==id and v.body.collision_layer==1,"Физика станции")
	_ok(v.node.position.is_equal_approx(run.station(id).pos),"Смещение корпуса")
	_ledger()

func _beam(from:Vector3,to:Vector3,id:int=0) -> bool:
	var ray:=PhysicsRayQueryParameters3D.create(from,to,1)
	var hit:Dictionary=game.player.get_world_3d().direct_space_state.intersect_ray(ray)
	return not hit.is_empty() and hit.collider.get_meta("action","")=="works" and hit.collider.get_meta("device_id",-1)==id

func _check_hits(chain:int):
	var view:=_view()
	var n:Node3D=view.node
	var m=view.model
	var kit:Vector4i=m._foundry_levels
	var grade:int=m._foundry.grade
	var placard:Vector3=m.Foundry.Frame.board(grade).get_center()
	var probes:=[
		Vector3(-.84,.216,-.818),Vector3(-.54,.532,-.513),Vector3(-.54,1.089,-.41),
		Vector3(.671,.79,-.301),placard]
	if kit.x>0:probes.append(Vector3(-.974,2.073,.439))
	if kit.y>0:probes.append(Vector3(.56,1.232,-.287))
	if kit.z>0:probes.append(Vector3(.554,.518,-.827))
	if kit.w>0:probes.append(Vector3(-.528,1.287,.856))
	if m._crystal:probes.append(Vector3(1.063,1.052,-.741))
	if chain>0:
		for j in chain:probes.append(m.Extra.vessel(chain,j)+Vector3.UP*.366)
	for tip:Vector3 in probes:
		var dir:=Vector3.FORWARD if tip.z<.1 else Vector3.BACK
		var point:=n.to_global(tip)
		var origin:=n.to_global(Vector3(tip.x,tip.y,dir.z*1.493))
		_ok(_beam(origin,point),"Прицел мимо детали "+str(tip))
	# Снег и котёл остаются непроходимыми. Участки над низкой ёмкостью
	# и между трубой и надстройкой после покупки остаются свободными.
	var a:=n.to_global(Vector3(.816,.17,-1.558))
	var b:=n.to_global(Vector3(.816,.17,.383))
	_ok(_beam(a,b),"Салазки")
	var free:=n.to_global(Vector3(.94,2.948,-1.39))
	_ok(not _beam(free,n.to_global(Vector3(.94,2.948,.975))),"Воздух у каскада")
	_ok(_beam(n.to_global(Vector3(-.974,2.943,-1.096)),n.to_global(Vector3(-.974,2.943,.97)))==(kit.x>=5),"Высокая труба")
	_ok(_beam(n.to_global(Vector3(.087,3.257,-1.096)),n.to_global(Vector3(.087,3.257,.97)))==(chain>0),"Зона навесных котлов")

func _reload(kit:Vector4i,rare:bool,chain:int):
	var pos:Vector3=run.station(0).pos
	var shape:Vector3=_view().size
	if not _ok(game.save_game(),"Запись тестового слота"): return
	if not _ok(game.begin(true),"Возврат в партию"): return
	reloads+=1
	await _step(6)
	_ok(run.save_path==SAVE,"Изолированный путь")
	_ok(pos.is_equal_approx(run.station(0).pos) and _view().size==shape,"Сохранение положения и размеров")
	_variant(kit,rare,chain)
	_check_hits(chain)

func _pause():
	var m=_view().model
	var before:=Vector4(run.d.elapsed,m._time,m._power,m._drive)
	var kg:float=S.weight(run.station(0).stock)
	var water:float=run.station(0).water
	var t:float=m._foundry.flame.get_shader_parameter("elapsed")
	game.open_menu("pause")
	await _step(18)
	_ok(before==Vector4(run.d.elapsed,m._time,m._power,m._drive),"Пауза станка")
	_ok(t==m._foundry.flame.get_shader_parameter("elapsed"),"Пауза языков пламени")
	_ok(kg==S.weight(run.station(0).stock) and water==run.station(0).water,"Пауза партии")
	game.close_menu()

func _play():
	await _step(7)
	if not _ok(run.save_path==SAVE and run.station(0).pos.is_equal_approx(HOME),"Новая игра"): return
	_variant(Vector4i.ZERO,false,0)
	_check_hits(0)
	_ok(not run.improve("melt"),"Нет бесплатной покупки")
	_ok(not game.logistics.relocate(0,Vector3(7.,.0,-32.)),"Перенос до открытия")
	run.d.money=40000000.
	run.d.crystals=16
	_ok(run.equip(1),"Покупка скребка")
	game.player.switch()
	_face(Vector3(4.18,.0,-.7333),Vector3(2.03,1.93,-1.4433))
	await _step(14)
	_press("primary")
	await _step(25)
	var cut:float=S.weight(run.d.bag)
	if not _ok(cut>EPS and is_equal_approx(cut,run.d.manual),"Удар по настоящему льду"):return
	# Повторяем три позиции из игровых сценариев разгрузки.
	for pos:Vector3 in [Vector3(-1.32,.0,-2.16),Vector3(-.84,.0,-2.45),Vector3(-1.78,.0,-1.89)]:
		_near(pos,1.35 if pos.x> -1.7 else 1.01)
		await _step(5)
		_ok(_target(),"Доступ к жаровне из "+str(pos))
	if not _ok(_target(),"Плавильня под прицелом"):return
	_press("interact")
	_ok(S.weight(run.d.bag)<EPS and is_equal_approx(cut,S.weight(run.station(0).stock)),"Разгрузка настоящего льда")
	await _step(28)
	var furnace=_view().model
	_ok(run.station(0).busy and furnace._power>.7 and furnace._fire.visible and furnace._foundry.light.visible,"Рабочая жаровня")
	await _pause()
	await _reload(Vector4i.ZERO,false,0)
	print("Скребок, приём клавишей E и первая загрузка · %.3f кг, в воде %.3f л"%[cut,run.station(0).water])
	await _step(ceili(cut/run.value("melt")*60.)+9)
	_ok(absf(cut-run.station(0).water)<EPS,"Первая партия растоплена")
	_press("interact")
	_ok(absf(cut-run.d.sold)<EPS and is_zero_approx(run.station(0).bill),"Продажа на жаровне")
	_press("interact")
	_ok(game.ui.page=="network","Пустая установка открывает управление")
	game.close_menu()
	# Обратный порядок. Полировка воды, отдельный кристалл, договор,
	# и только потом увеличиваются приёмник и топка.
	run.station(0).active=false
	_ok(run.improve("yield"),"Первая колба")
	await _step(3)
	_variant(Vector4i(0,0,1,0),false,0)
	_ok(run.prototype("filter"),"Кристаллический фильтр")
	_ok(run.improve("auto"),"Договор водовоза")
	await _step(50)
	var m=_view().model
	_ok(not m._foundry.light.visible and not m._fire.visible and not m._steam.visible,"Остановка огня и пара")
	_variant(Vector4i(0,0,1,1),true,0)
	await _reload(Vector4i(0,0,1,1),true,0)
	_ok(run.improve("tank"),"Первый бункер")
	await _step(4)
	_variant(Vector4i(0,1,1,1),true,0)
	_ok(run.improve("melt"),"Первая печь")
	await _step(4)
	_variant(Vector4i(1,1,1,1),true,0)
	_check_hits(0)
	run.station(0).active=true
	game.fleet.call_vehicle(0)
	await _step()
	var wagon:Dictionary=run.vehicle(0)
	if not _ok(not wagon.is_empty() and wagon.pos.distance_to(HOME)<8.5,"Парковка для разгрузки"): return
	_cargo(run.d.bag,1.)
	_cargo(wagon.stock,2.)
	var amount:=S.weight(run.d.bag)+S.weight(wagon.stock)
	var expected:float=.0
	for k in 6: expected+=3.*(k+1)*run.price_per_litre(k)
	var cash:float=run.d.money
	var litres:float=run.d.sold
	_near(Vector3(-.84,.0,-2.45))
	await _step()
	_ok(_target(),"Доступ после замены бункера")
	_press("interact")
	_ok(absf(amount-S.weight(run.station(0).stock))<EPS and S.weight(wagon.stock)<EPS and S.weight(run.d.bag)<EPS,"Шесть сортов из рюкзака и машины")
	await _step(37)
	await _pause()
	await _reload(Vector4i(1,1,1,1),true,0)
	await _step(ceili(amount/run.value("melt")*60.)+12)
	_ok(absf(cash+expected-run.d.money)<EPS and absf(litres+amount-run.d.sold)<EPS,"Доход водовоза и масса партии")
	_ok(is_zero_approx(run.station(0).water),"Вода не копится при откачке")
	print("Колба → кристалл → водовоз → бункер → печь · партия %.2f кг · выручка %.3f ₽"%[amount,run.d.money-cash])
	_ledger()
	await _network()

func _network():
	# Контрольная отметка продаж открывает уже существующее право на
	# перенос. Первое возможное место занято контейнером, поэтому
	# установка разворачивается на 180 градусов при переносе.
	run.d.sold=C.SALES[3]
	var near:=Vector3(8.65,.0,-28.)
	_face(near,near+Vector3.BACK)
	await _step(12)
	var logic=game.logistics
	if not _ok(logic.build(1,near+Vector3.BACK*3.6),"Контейнер у первого места"):return
	rack=run.d.stations.back().id
	if not _ok(logic.relocate(0,near),"Перенос"):return
	await _step(5)
	var dest:Vector3=run.station(0).pos
	_ok(dest.distance_to(near+Vector3.FORWARD*3.6)<.01 and is_equal_approx(run.station(0).rot,PI),"Вторая площадка и разворот")
	_ok(not _beam(HOME+Vector3(-.54,.66,-1.34),HOME+Vector3(-.54,.66,.05)),"Старые формы сняты")
	_near(Vector3(-.84,.0,-2.45))
	await _step(5)
	_ok(_target(),"Доступ к развёрнутой установке")
	_check_hits(0)
	await _reload(Vector4i(1,1,1,1),true,0)
	logic=game.logistics
	if not _ok(logic.build(0,Vector3(4.41,.0,-30.7)),"Вторая плавильня"): return
	second=run.d.stations.back().id
	for key in ["transfer","line"]: _ok(run.improve(key),"Поставка "+key)
	_ok(run.prototype("dispatch"),"Диспетчер")
	_ok(run.invest("line_buffer"),"Стеллаж")
	_ok(run.invest("line_furnace"),"Первый дополнительный котёл")
	await _step()
	_variant(Vector4i(1,1,1,1),true,0)
	_variant(Vector4i(1,1,1,1),true,0,second)
	if not _ok(logic.link(rack,0),"Монтаж подающей линии"):return
	belt=run.d.stations.back().id
	await _step()
	_variant(Vector4i(1,1,1,1),true,1)
	_variant(Vector4i(1,1,1,1),true,0,second)
	_check_hits(1)
	_ok(not logic.relocate(0,near),"Нельзя переносить с лентой")
	_ok(run.invest("line_furnace"),"Второй дополнительный котёл")
	for key in ["tank","melt","yield","yield","melt","melt","tank","tank","yield","tank","melt","melt","tank"]:
		_ok(run.improve(key),"Повышение "+key)
		await _step(2)
		_variant(Vector4i(run.tier("melt"),run.tier("tank"),run.tier("yield"),1),true,2)
	var kit:=Vector4i(6,6,4,1)
	_variant(kit,true,2)
	_variant(kit,true,0,second)
	_check_hits(2)
	_ok(not run.improve("melt") and not run.prototype("filter") and not run.improve("tank"),"Повторный предел")
	var a=_view().model
	var b=_view(second).model
	_ok(a._hull.mesh==b._hull.mesh and a._body!=b._body,"Одинаковая рама, независимая индикация")
	_ok(a._mod_levels!=b._mod_levels and a.size_box().y>b.size_box().y,"Каскад локален")
	run.station(belt).active=false
	logic.layout_changed.emit()
	await _step(6)
	_variant(kit,true,0)
	_check_hits(0)
	run.station(belt).active=true
	logic.layout_changed.emit()
	_cargo(run.station(rack).stock,3.)
	await _step(17)
	_ok(S.weight(run.station(belt).stock)>EPS,"Подача на ленту из контейнера")
	await _reload(kit,true,2)
	_variant(kit,true,0,second)
	var initial:float=run.d.sold
	var seen:=false
	for i in 550:
		await physics_frame
		if run.station(0).busy: seen=true
		if run.d.sold>initial+63.-EPS: break
	_ok(seen and absf(run.d.sold-initial-63.)<EPS,"Вся партия с ленты растоплена")
	_ledger()
	print("Переезд ",HOME," → ",dest," · поворот 180° · высоты соседей ",_view().size.y," / ",_view(second).size.y," м · через ленту ",run.d.sold-initial," л")
	# Отгрузка с растущей станции не должна создавать новых равных
	# обработчиков или накладывать две схемы после стриминга.
	_face(Vector3(8.65,.0,-208.),Vector3(8.65,1.3,-211.))
	await _step(39)
	_ok(_view().is_empty(),"Дальняя станция выгружена")
	_near(Vector3(-1.32,.0,-2.16))
	await _step(39)
	if not _ok(not _view().is_empty(),"Возвращение станции"):return
	_variant(kit,true,2)
	_check_hits(2)
	# Пройти через установку вперёд и сквозь основание нельзя.
	_near(Vector3(.0,.0,-2.306))
	game.player.gamepad_walk=Vector2.UP
	await _step(47)
	game.player.gamepad_walk=Vector2.ZERO
	var local:Vector3=_view().node.to_local(game.player.position)
	_ok(local.z< -1.243 and local.z> -1.48,"Остановка капсулы у салазок "+str(local))
	print("Капсула у салазок на локальной Z %.3f м · повторных загрузок %d"%[local.z,reloads])
	_ledger()
	await _return_trip(kit)

func _return_trip(kit:Vector4i):
	var logic=game.logistics
	for key in ["line_span","line_pulse","line_hub"]:
		if not _ok(run.invest(key),"Грузовая стрелка "+key):return
	if not _ok(logic.link(rack,second),"Соседняя печь как резервный выход"):return
	var standby:int=run.d.stations.back().id
	logic.net.set_standby(run.station(standby))
	_ok(logic.net.standby(run.station(standby)),"Запасная линия включена")
	var source:Dictionary=run.station(rack)
	_cargo(source.stock,3.)
	var line:Dictionary=run.station(belt)
	var gain:float=run.d.sold
	var position:=INF
	for i in 64:
		await _step(1)
		if S.weight(line.stock)<EPS:continue
		var cargo=_view(belt).cargo
		_ok(cargo.position.z<=position+EPS,"Идёт к котлу")
		position=cargo.position.z
		if line.travel>.56:break
	_ok(line.travel>.35 and line.travel<1.,"На пути к раструбу")
	# Обработчик _process переносит текущую позицию из такта логистики
	# на экран сразу после сигнала process_frame.
	await _step(1)
	position=_view(belt).cargo.position.z
	_ok(is_equal_approx(S.weight(line.stock),63.),"До разворота партия целиком на ленте")
	_ok(_view(belt).trim>1. and _view(belt).size.z>line.length-1.83,"Сохранена физическая длина")
	run.station(0).active=false
	logic.layout_changed.emit()
	for i in 12:
		await _step(1)
		if line.get("reversing",false):break
	if not _ok(line.get("reversing",false),"Реверс по отказу основной печи"):return
	await _step(1)
	_ok(_view(belt).cargo.position.z>position,"Направление в игре изменилось")
	var label:Node3D=_view(belt).node.get_child(_view(belt).node.get_meta("plate"))
	_ok("назад" in label.get_child(1).text,"Указатель разворота")
	await _reload(kit,true,2)
	_variant(kit,true,2,second)
	line=run.station(belt)
	for i in 134:
		await _step(1)
		if run.d.sold>=gain+63.-EPS:break
	var reserve:Dictionary=run.station(standby)
	_ok(absf(reserve.get("delivered",.0)-63.)<EPS,"Второй вход принял шесть сортов")
	_ok(line.get("reroutes",0)==1 and S.weight(line.stock)<EPS and not line.get("reversing",false),"Единственный возврат")
	_ok(absf(run.d.sold-gain-63.)<EPS,"Резервная печь продала весь груз")
	print("«Север» · один возврат и сохранение в пути, резерв получил %.3f кг · загрузок %d"%[reserve.get("delivered",.0),reloads])
	_ledger()

func _go():
	game=load("res://main.tscn").instantiate()
	game.test_mode=true
	root.add_child(game)
	game.set_process_input(false)
	run=game.run
	run.save_path=SAVE
	game.prefs.save_path="user://foundry_field.cfg"
	game.prefs.opts.autosave=false
	if _ok(game.ui!=null and game.begin(false),"Начало новой игры"): await _play()
	print("Плавильня в основной сцене · проверок ",checks," · ошибок ",failures)
	game.queue_free()
	await process_frame
	await process_frame
	quit(2 if failures else 0)
