extends SceneTree
## Стенд с условным бюджетом. Все узлы покупаются штатными методами с
## проверкой цены и зависимостей. Тестовый лёд задаётся отдельно по сортам.
const Session=preload("res://core/session.gd")
const Swarm=preload("res://core/swarm.gd")
const Hangar=preload("res://works/hangar.gd")
const HOME=Vector3(4.,0.,0.)
const SLOT="user://field_swarm.sav"
var run
var swarm
var hangar
var checks:=0
var failures:=0
var min_gap:=999.
var group:=""
var payload:=0.

func _initialize() -> void:
	if DisplayServer.get_name()!="headless":
		root.unfocusable=true
		root.mouse_passthrough=true
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true)
	call_deferred("_start")

func _ok(yes:bool,note:String) -> void:
	checks+=1
	if yes: return
	failures+=1
	if failures<=15: printerr("ОШИБКА ",group," · ",note)

func _fresh(title:String) -> void:
	group=title
	print("Проверка · ",title)
	run=Session.new()
	run.save_path=SLOT
	run.d.money=4000000.
	swarm=Swarm.new(run)
	_ok(swarm.units().is_empty() and not swarm.send(HOME),"выдача до покупки")
	_ok(not run.invest("swift_speed"),"двигатель до аппарата")
	_ok(run.equip(1) and run.improve("bag") and run.improve("boots") and run.prototype("swift"),"покупка")
	payload=run.value("bag")
	_ok(swarm.range_m()==64. and swarm.capacity()==payload,"стартовые характеристики")
	swarm.tick(HOME,.1)
	_ok(swarm.available()==1 and not swarm.in_transit(),"готовность после запуска")

func _buy(key:String,count:int=1) -> void:
	for i in count:
		var price:int=run.quote(key)
		var prev:int=run.tier(key)
		var before:float=run.d.money
		_ok(run.invest(key),key+" не куплен")
		_ok(absf(before-run.d.money-price)<.001 and run.tier(key)==prev+1,key+" неверная оплата")

func _extra() -> void:
	_buy("swift_speed")
	_buy("swift_early")
	_buy("swift_range")
	_buy("swift_sort")
	_buy("swift_extra",2)
	swarm.tick(HOME,.1)
	_ok(swarm.units().size()==3 and swarm.available()==3,"нет звена")

func _give(box:Array,k:int,kg:float) -> void:
	box[k]+=kg
	run.charge(k,kg,"player")

func _mass() -> void:
	var all:Array=[run.d.bag]
	for item in run.d.stations+run.d.vehicles+swarm.units(): all.append(item.stock)
	for k in 6:
		var sum:float=run.d.processed[k]
		for a in all:
			if a[k]<-.0001: _ok(false,"отрицательный запас")
			sum+=a[k]
		_ok(absf(sum-run.d.production[k])<.001,"потеря сорта %d" % k)

func _reload() -> void:
	var before:Dictionary=run.d.swift.duplicate(true)
	_ok(run.write_save(),"запись")
	run=Session.new()
	run.save_path=SLOT
	_ok(run.load_save(),"загрузка")
	_ok(before==run.d.swift,"словарь полёта изменился")
	swarm=Swarm.new(run)
	_mass()

func _step(n:int=1,where:Vector3=HOME) -> void:
	for i in n:
		swarm.tick(where,.1)
		if hangar:
			for j in 6:
				hangar.sync(swarm,where,1./60.)
				for a in hangar.models.size():
					for b in a:
						if not hangar.models[a].visible or not hangar.models[b].visible: continue
						var d:float=hangar.models[a].position.distance_to(hangar.models[b].position)
						min_gap=minf(min_gap,d)
	_mass()

func _vehicle(k:int,z:float) -> Dictionary:
	var v:=Session.device(k,Vector3(6.,0.,z),k)
	v.vehicle=true
	v.drive=0.
	run.d.vehicles.append(v)
	return v

func _legacy() -> void:
	_fresh("Первоначальное сохранение")
	var a:Dictionary=run.d.swift
	_give(run.d.bag,1,7.)
	_step()
	_ok(Session.weight(a.stock)==0.,"автопогрузка неполного рюкзака до покупки")
	_ok(not swarm.send(Vector3.ZERO),"погрузка в вагоне")
	_ok(swarm.send(HOME) and a.delivery==0 and a.phase=="to_station","ручная отправка")
	_step(5)
	a.erase("wing")
	_reload()
	_step(40)
	_ok(run.d.swift.trips==1 and is_equal_approx(run.d.swift.total,7.),"рейс прежнего слота")
	_ok(is_equal_approx(run.d.stations[0].stock[1],7.),"сорт из старого слота")

func _speed() -> void:
	_fresh("Дальность и скорость")
	for index in 4:
		if index:
			_buy("swift_range")
			_buy("swift_speed")
		var s:Dictionary=run.d.stations[0]
		var distance:float=[64.,115.,240.,480.][index]
		_ok(swarm.range_m()==distance,"радиус %d" % index)
		s.pos=HOME+Vector3.FORWARD*(distance+.03)
		_ok(swarm.receiver(HOME).is_empty(),"превышение радиуса")
		s.pos=HOME+Vector3.FORWARD*distance
		_ok(not swarm.receiver(HOME).is_empty(),"доступность на пределе")
		_give(run.d.bag,index,10.)
		_ok(swarm.send(HOME),"старт на пределе")
		_step(2)
		var pos:Vector3=run.d.swift.pos
		_step()
		var speed:float=pos.distance_to(run.d.swift.pos)*10.
		_ok(absf(speed-12.5*[1.,1.4,1.9,2.6][index])<.002,"скорость %f" % speed)
		_step(360)
		_ok(swarm.available()==1 and run.d.swift.trips==index+1,"нет возврата")
	_ok(not run.invest("swift_speed") and not run.invest("swift_range"),"выход за уровни")

func _early() -> void:
	_fresh("Отправка по порогу")
	run.d.swift.threshold=.5
	_give(run.d.bag,1,payload*.6)
	_step()
	_ok(not swarm.in_transit(),"порог сработал без модуля")
	_buy("swift_speed")
	_buy("swift_early")
	_step()
	_ok(not swarm.in_transit() and run.d.swift.threshold==.7,"заводской порог")
	run.d.swift.threshold=.5
	_step()
	_ok(swarm.in_transit() and Session.weight(run.d.bag)==0.,"половина")
	_step(35)
	for t in [.7,1.]:
		run.d.swift.threshold=t
		_give(run.d.bag,1,payload*t-.05)
		_step()
		_ok(not swarm.in_transit(),"погрузка ниже порога "+str(t))
		_give(run.d.bag,1,.05)
		_step()
		_ok(swarm.in_transit() and Session.weight(run.d.bag)<.001,"граница "+str(t))
		_step(35)
	_ok(run.d.swift.trips==3,"счётчик после изменения порогов")

func _distribution() -> void:
	_fresh("Три маршрута и пауза с тремя капсулами")
	_extra()
	hangar=Hangar.new()
	root.add_child(hangar)
	var s:Dictionary=run.d.stations[0]
	s.pos=Vector3(7.,0.,-37.)
	var b:Dictionary=run.new_device(1,Vector3(8.,0.,-39.))
	var c:Dictionary=run.new_device(1,Vector3(-7.,0.,-42.))
	_give(s.stock,5,run.room(s)-payload)
	_give(b.stock,2,run.room(b)-payload)
	_step(2)
	_ok(hangar.primary==hangar.models[0] and hangar.models.size()==3,"модели ведомых")
	_ok(hangar.models[0]._hull.mesh!=hangar.models[1]._hull.mesh and hangar.models[1]._hull.mesh!=hangar.models[2]._hull.mesh,"корпуса совпали")
	for k in 3:
		_give(run.d.bag,k,payload)
		_step()
		_ok(swarm.units()[k].delivery==k and swarm.reserved(k),"резерв "+str(k))
	_ok(swarm.available()==0 and swarm.in_transit(),"статус трёх рейсов")
	_give(run.d.bag,3,4.)
	_ok(not swarm.send(HOME) and is_equal_approx(Session.weight(run.d.bag),4.),"четвёртая капсула")
	_step(7)
	run.d.swift.active=false
	var frozen:Dictionary=run.d.swift.duplicate(true)
	_step(20)
	_ok(frozen==run.d.swift,"отключение сдвинуло груз")
	_reload()
	run.d.swift.active=true
	run.d.stations[0].active=false
	_step()
	_ok(run.d.swift.delivery==c.id,"автоматический запасной приёмник")
	_step(145)
	_ok(swarm.available()==3 and run.d.swift.trips==3,"не все вернулись")
	_ok(run.d.swift.total==payload*3 and run.d.trips==3,"суммарный учёт")
	_ok(run.d.swift.wing[0].trips==1 and run.d.swift.wing[1].trips==1,"учёт ведомых")
	_ok(not swarm.reserved(c.id),"резерв после выгрузки")
	_ok(min_gap>=Hangar.CLEARANCE-.001,"сближение моделей "+str(min_gap))
	print("Минимальная дистанция между аппаратами %.3f м" % min_gap)

func _roof() -> void:
	_fresh("Получение груза с крыши и расхождение в повороте")
	_extra()
	var roof:=Vector3(0.,5.2,-25.)
	_step(45,roof)
	for k in 3:
		_give(run.d.bag,k,payload)
		_step(1,roof)
		_ok(swarm.units()[k].phase=="to_station","недоступен с крыши "+str(k))
	_step(85,roof)
	_ok(run.d.swift.trips==3 and swarm.available()==3,"возврат к крыше")
	hangar.models[0].position=Vector3(0.,1.4,0.)
	hangar.models[1].position=Vector3.ZERO
	var top:Vector3=hangar._separate(Vector3(0.,.1,0.),2)
	_ok(top.y>=1.4+Hangar.CLEARANCE-.001,"обход двух бортов по высоте")

func _partial() -> void:
	_fresh("Частичная выгрузка и закреплённый адрес")
	var s:Dictionary=run.d.stations[0]
	var other:Dictionary=run.new_device(1,Vector3(7.,0.,1.))
	_give(s.stock,2,run.room(s)-13.)
	_give(run.d.bag,5,payload)
	run.d.swift.chosen=0
	_step(40)
	_ok(run.d.swift.phase=="blocked" and run.d.swift.total==13. and run.d.swift.trips==0,"частичная выгрузка")
	_ok(Session.weight(other.stock)==0. and Session.weight(run.d.swift.stock)==payload-13.,"смена закреплённого адреса")
	_reload()
	run.d.swift.chosen=-1
	_step(45)
	_ok(run.d.swift.total==payload and run.d.swift.trips==1,"возобновление после блокировки")
	_ok(Session.weight(run.d.stations[1].stock)==payload-13.,"неверный остаток")

func _grab() -> void:
	_fresh("Бортовой захват")
	var v:=_vehicle(1,6.)
	_give(v.stock,3,100.)
	_step(3)
	_ok(not swarm.in_transit(),"самовывоз до модуля")
	_buy("swift_grab")
	_buy("swift_lift")
	_ok(swarm.capacity()==payload*1.5,"усиленная капсула")
	_buy("swift_lift")
	_ok(swarm.capacity()==payload*2.5,"увеличенная капсула")
	run.d.swift.vehicle=false
	_step(3)
	_ok(not swarm.in_transit(),"отключённый захват")
	run.d.swift.vehicle=true
	v.drive=.75
	_step(3)
	_ok(not swarm.in_transit(),"транспорт движется")
	v.drive=0.
	v.pos=HOME+Vector3.FORWARD*9.01
	_step(3)
	_ok(not swarm.in_transit(),"захват за пределами девяти метров")
	v.pos=HOME+Vector3.FORWARD*9.
	_give(run.d.bag,0,payload)
	_step()
	_ok(run.d.swift.stock[0]==payload and run.d.swift.stock[3]==payload*1.5,"очередность рюкзака")
	_step(85)
	_ok(Session.weight(v.stock)==0. and run.d.swift.total==payload+100. and run.d.swift.trips==2,"пустой рюкзак и остаток")

	# Щепотка льда при ручной добыче не должна останавливать работу захвата.
	_give(v.stock,5,13.25)
	_give(run.d.bag,1,7.25)
	_step()
	_ok(run.d.bag[1]==7.25 and run.d.swift.stock[1]==0.,"порог рюкзака сохранён")
	_ok(Session.weight(v.stock)==0. and run.d.swift.stock[5]==13.25,"независимая разгрузка кузова при неполном рюкзаке")
	_reload()
	_step(42)
	_ok(run.d.swift.trips==3 and run.d.bag[1]==7.25,"после загрузки в пути рюкзак остался у игрока")
	_give(run.vehicle(1).stock,3,7.5)
	_buy("swift_speed")
	_buy("swift_early")
	run.d.swift.threshold=.5
	_give(run.d.bag,1,payload*.5-7.25)
	_step()
	_ok(run.d.swift.stock[1]==payload*.5 and run.d.swift.stock[3]==7.5,"при достижении порога сначала рюкзак, затем кузов")
	_step(46)
	_ok(run.d.swift.trips==3 and run.d.swift.phase=="blocked" and absf(Session.weight(run.d.swift.stock)-13.75)<.0001,"в приёмнике кончилось место")
	_reload()
	_ok(run.improve("tank"),"расширение бункера")
	_step(42)
	_ok(run.d.swift.trips==4 and Session.weight(run.d.bag)<.000001 and Session.weight(run.d.swift.stock)<.000001,"четыре доставки с учётом дозагрузки")

func _dock() -> void:
	_fresh("Переносная плавильня")
	_buy("swift_grab")
	_buy("swift_lift")
	_ok(not run.invest("swift_dock"),"палуба до Гейзера")
	_ok(run.improve("melt") and run.improve("melt") and run.improve("speed") and run.prototype("geyser"),"развитие машины")
	var x:=_vehicle(4,5.)
	var y:=_vehicle(5,8.)
	run.d.stations[0].active=false
	_ok(swarm.receiver(HOME).is_empty(),"мобильная цель без узла")
	_buy("swift_dock")
	run.d.swift.mobile=false
	_ok(swarm.receiver(HOME).is_empty(),"отключённая палуба")
	run.d.swift.mobile=true
	run.d.stations[0].active=true
	_ok(swarm.receiver(HOME).id==0,"стационарная цель не в приоритете")
	_give(run.d.stations[0].stock,4,run.room(run.d.stations[0])-1.)
	_give(run.d.bag,1,payload)
	_ok(swarm.receiver(HOME).has("vehicle"),"недостаточно места в стационарном пункте")
	run.d.swift.chosen=0
	_ok(swarm.receiver(HOME).id==0,"назначение стационарного приёмника")
	run.d.swift.chosen=-1
	run.d.stations[0].active=false
	_step()
	_ok(swarm.reserved(-104) and not swarm.reserved(4),"мобильный идентификатор")
	x.drive=1.
	_step(5)
	_ok(swarm.reserved(-105),"переадресация на Вихрь")
	run.d.riding=5
	_step(8)
	_ok(run.d.swift.phase=="blocked" and Session.weight(run.d.swift.stock)==payload,"потеря при запуске машин")
	run.d.riding=-1
	_step(62)
	_ok(run.d.swift.trips==1 and Session.weight(y.stock)==payload,"доставка в Вихрь")
	x.drive=0.
	_step(45)
	_ok(run.d.swift.trips==1,"перевозка льда между мобильными печами")
	_give(run.d.bag,2,payload)
	_step(50)
	_ok(run.d.swift.trips==2 and Session.weight(x.stock)==payload,"доставка в Борей")

func _marathon() -> void:
	# Нагрузка для испытания автоматики. Время в этой сцене модельное.
	_fresh("Группа на подвижном маршруте")
	_extra()
	_buy("swift_grab")
	_buy("swift_lift",2)
	_ok(run.improve("melt") and run.improve("melt") and run.improve("speed") and run.prototype("geyser"),"развитие машины")
	_buy("swift_dock")
	run.d.stations[0].pos=Vector3(8.,0.,-33.)
	run.new_device(0,Vector3(-7.,0.,-68.))
	run.new_device(0,Vector3(6.,0.,-92.))
	_vehicle(1,-26.)
	_vehicle(4,-71.)
	_vehicle(5,-88.)
	hangar=Hangar.new()
	root.add_child(hangar)
	var where:=HOME
	var snapshots:=0
	for tick in 12000:
		var x:=sin(tick*.0058)*10.
		where=Vector3(x,5.3 if absf(x)<2.1 else 0.,-61.+51.*cos(tick*.0043))
		run.d.swift.active=tick%271>19
		run.d.swift.vehicle=tick%491>72
		run.d.swift.mobile=tick%601>91
		run.d.swift.chosen=1 if tick%837<134 else -1
		run.d.swift.threshold=[.5,.7,1.][int(tick/419.)%3]
		if tick%9==0:
			_give(run.d.bag,tick%7%6,maxf(0.,minf(24.,run.value("bag")-Session.weight(run.d.bag))))
		if tick%375==0:
			var truck:Dictionary=run.vehicle(1)
			truck.pos=where+Vector3.RIGHT*4.
			_give(truck.stock,int(tick/375.)%6,minf(420.,run.room(truck)))
		for s in run.d.stations:
			s.active=(tick+s.id*111)%410>140 and tick%655>105
			run.melt(s,.1)
			if tick%120==0: run.sell(s,true)
		for v in run.d.vehicles:
			if v.kind<4: continue
			v.drive=1. if tick%267<75 else 0.
			run.melt(v,.1)
		_step(1,where)
		if tick%517==516:
			_reload()
			snapshots+=1
	run.d.swift.active=true
	run.d.swift.vehicle=false
	run.d.swift.chosen=-1
	for s in run.d.stations:
		s.active=true
	for tick in 750:
		for s in run.d.stations:
			run.melt(s,.1)
			if tick%110==0: run.sell(s,true)
		_step(1,where)
	_ok(swarm.available()==3 and not swarm.in_transit(),"не вернулись в конце смены")
	_ok(run.d.swift.trips>70 and snapshots>20,"слишком мало операций")
	_ok(min_gap>=Hangar.CLEARANCE-.001,"расхождение в полёте "+str(min_gap))
	print("Смена · рейсов %d · доставлено %.2f кг · загрузок %d · расстояние %.4f м" % [run.d.swift.trips,run.d.swift.total,snapshots,min_gap])
	hangar.free()
	hangar=null

func _start() -> void:
	_legacy()
	_speed()
	_early()
	_distribution()
	if DisplayServer.get_name()!="headless": await _render()
	_roof()
	hangar.free()
	hangar=null
	_partial()
	_grab()
	_dock()
	if "long" in OS.get_cmdline_user_args(): _marathon()
	print("Группа дронов · проверок ",checks," · ошибок ",failures)
	quit(0 if failures==0 else 2)

func _render() -> void:
	var vp:=SubViewport.new()
	vp.size=Vector2i(1680,570)
	vp.own_world_3d=true
	vp.transparent_bg=false
	vp.msaa_3d=Viewport.MSAA_4X
	vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var camera:=Camera3D.new()
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=1.02
	camera.position=Vector3.BACK*6.
	vp.add_child(camera)
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("#b9dbe6")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("#f3f5ff")
	env.ambient_light_energy=.55
	camera.environment=env
	var sun:=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-38.,-28.,0.)
	sun.light_color=Color("#fff2dd")
	sun.light_energy=.94
	vp.add_child(sun)
	hangar.reparent(vp)
	for i in hangar.models.size():
		var model:Node3D=hangar.models[i]
		model.visible=true
		model.position=Vector3((i-1)*.985,-.235,.0)
		model.basis=Basis(Vector3.RIGHT,.32)*Basis(Vector3.UP,2.78)
		model.tick(.14,false,.22+i*.34)
	for j in 4: await RenderingServer.frame_post_draw
	var pic:=vp.get_texture().get_image()
	pic.resize(1440,489,Image.INTERPOLATE_LANCZOS)
	_ok(pic.save_png("user://field_swarm.png")==OK,"снимок")
	hangar.reparent(root)
	vp.queue_free()
	await process_frame
