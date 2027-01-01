extends "res://tests/halt_book.gd"
## Проверка поездки из карты. Переход открывается на подготовленной
## отметке маршрута. Рюкзак, снегоход и накопленный прогресс не меняются.
## Режим resume запускается вторым процессом на том же профиле.
const ORIGIN:=Vector3(0.,0.,-2960.)
const Fixture=preload("res://tests/line_fixture.gd")
var ride
var samples:=0
var max_angle:=.0
var max_delta:=.0
var no_recording:=true
var record:=AudioEffectRecord.new()

func _go()->void:
	resume="resume" in args
	tag="%dx%d"%[root.size.x,root.size.y] if render else "logic"
	profile="user://halt_draisine/"+tag+"/"
	folder="res://.cache/halt_draisine/"+tag+("/resume/" if resume else "/first/")
	for p in [folder,profile]:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(p))
	game=load("res://main.tscn").instantiate()
	game.test_mode=true
	root.add_child(game)
	ui=game.ui
	ride=game.draisine
	game.prefs.save_path=profile+"prefs.cfg"
	game.prefs.defaults()
	game.prefs.opts.autosave=false
	game.prefs.opts.fullscreen=false
	game.prefs.opts.motion=true
	game.prefs.opts.fov=88. if "wide" in args else 63.
	game.prefs.opts.scale=1.
	game.prefs.opts.music=.0
	game.configure()
	run=game.run
	run.save_path=profile+"platform.sav"
	no_recording="record" not in args or AudioServer.get_driver_name()!="Dummy"
	if not no_recording:
		game.audio.setup(game.prefs.opts,false)
		game.audio.music.stop()
		AudioServer.add_bus_effect(0,record)
	expect(game.begin(resume) and not run.from_backup,"Своя партия")
	await step(6)
	_bind()
	if resume:
		await _restore()
	else:
		await _first()
	if not no_recording:
		AudioServer.remove_bus_effect(0,AudioServer.get_bus_effect_count(0)-1)
		for p in game.audio.pool+game.audio.loops.values()+[game.audio.music]:
			p.stop()
			p.stream=null
	if failures:await shot("failure")
	print("HALT_DRAISINE resume=",resume," mode=",tag," samples=",samples," max_step=%.3f"%max_delta," max_angle=%.3f"%max_angle," checks=",checks," errors=",failures)
	game.queue_free()
	for i in 12:await process_frame
	quit(1 if failures>0 else 0)

func _sheet()->void:
	await _open_list()
	await click("stop_index",2)
	await step(3)

func _first()->void:
	await _sheet()
	ui._action("draisine",null)
	expect(not ride.active and not ride.allowed(game) and ui.page=="map","Нет обхода ограничений")
	game.close_menu()
	var d:Dictionary=run.d
	Fixture.clearances(d)
	d.best=148
	d.clock=10.4
	d.weather=0
	var car:Dictionary=S.device(1,Vector3(7.7,.0,-3.18),d.next_id)
	car.vehicle=true
	car.stock=[3.,1.,0.,0.,0.,0.]
	d.vehicles.append(car)
	d.next_id+=1
	game.logistics.layout_changed.emit()
	player.warp(car.pos+Vector3.RIGHT*2.7,.0,-.08)
	game.route.sync(car.pos,.15,true)
	game.fleet.mount(car.kind)
	expect(d.riding==1 and not ride.allowed(game),"В кабине не пересаживаем")
	game.fleet.dismount()
	await step(6)
	var origin:Vector3=player.position
	var stock:Dictionary=car.duplicate(true)
	var bag:Array=d.bag.duplicate()
	await _sheet()
	game.prefs.assign("interact",KEY_U)
	_key(KEY_ESCAPE)
	expect(not ride.active and player.position.distance_to(origin)<.02 and car==stock,"Отказ до старта")
	await _sheet()
	await shot("map")
	await click("draisine",null)
	if not expect(ride.active and game.view.current and ui.page=="draisine","Поездка с карты"):return
	_bind()
	_key(KEY_E)
	press("primary")
	press("dispatch")
	press("map")
	await step(3)
	expect(ride.active and ui.page=="draisine" and not player.hit_time,"Только назначенные действия")
	await shot("first")
	_key(KEY_ESCAPE)
	var target:Transform3D=game.view.global_transform
	var money:float=d.money
	var elapsed:float=d.elapsed
	var tick:float=halt.state.time
	var pose:Transform3D=halt.yard._trolley.transform
	var axle:int=ride.next_axle
	await step(15)
	await shot("pause")
	expect(ride.paused and ride.active and game.view.global_transform==target and halt.yard._trolley.transform==pose,"Камера и вагонетка на паузе")
	expect(money==d.money and elapsed==d.elapsed and tick==halt.state.time,"Остановка смены и экономики")
	expect(ride.next_axle==axle and not ride.braking,"На паузе не доходят до следующего стыка")
	if render:await click("halt_trip",null)
	else:_key(KEY_ESCAPE)
	await step(34)
	press("save")
	await step(3)
	expect(FileAccess.file_exists(run.save_path) and ride.active and ui.save_flash>.0,"Запись в движении")
	await shot("saved")
	_key(KEY_U)
	expect(not ride.active and ui.page=="" and player.camera.current,"Сойти по переназначенной клавише")
	await _at_platform()
	if failures:return
	_key(KEY_U)
	expect(ui.page=="dialogue" and game.route.local.object=="sonya","Разговор через прицел")
	await answer("leave")
	game.travel(0)
	await _sheet()
	if not no_recording:record.set_recording_active(true)
	await click("draisine",null)
	if not expect(ride.active,"Повторный приезд"):return
	var prev:Transform3D=game.view.global_transform
	var mid:=false
	for k in 800:
		await process_frame
		if not ride.active:break
		samples+=1
		var now:Transform3D=game.view.global_transform
		max_delta=maxf(max_delta,now.origin.distance_to(prev.origin))
		max_angle=maxf(max_angle,rad_to_deg(now.basis.z.angle_to(prev.basis.z)))
		var hit:Dictionary=player.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(now.origin,now.origin-now.basis.z*.18,3))
		if not expect(hit.is_empty(),"Объектив вне стен"):break
		if render and not mid and ride.elapsed>1.85:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_jpg(folder+"moving.jpg",.95)
			mid=true
		prev=now
	expect(not ride.active and samples>68 and max_angle<4. and max_delta<.23,"Плавная остановка")
	expect(ride.next_axle==4 and ride.braking,"Обе оси прошли два стыка, тормоз сработал")
	for i in 4:
		expect(ride.marks[i]>(.0 if not i else ride.marks[i-1]) and ride.marks[i]<1.,"Порядок стыков")
	await _at_platform()
	if not no_recording:
		record.set_recording_active(false)
		await step(3)
		var clip:=record.get_recording()
		expect(clip!=null and clip.save_to_wav(folder+"draisine.wav")==OK,"Запись в микшере")
	expect(d.bag==bag and d.money==money and car==stock,"Посадка без переноса денег, машины и груза")
	expect(not halt.state.done and halt.state.help==0,"Прибытие не решает задачу")
	game.travel(0)
	game.prefs.opts.motion=false
	await _sheet()
	await click("draisine",null)
	expect(not ride.active,"Отключённое движение камеры")
	await _at_platform()
	game.travel(0)
	game.prefs.opts.motion=true
	await _sheet()
	await click("draisine",null)
	await step(5)
	if not expect(ride.active and game.begin(true),"Загрузка внутри проезда"):return
	_bind()
	expect(not ride.active and ui.page=="" and player.camera.current,"Повторное открытие без заезда")
	await _at_platform()

func _at_platform()->void:
	if failures:return
	_bind()
	await step(15)
	expect(player.camera.current and player.position.distance_to(ORIGIN+halt.yard.stand())<.125,"Место у окошка")
	player.update_cursor()
	var target=player.cross.get("collider")
	expect(is_instance_valid(target) and target.get_meta("point","")=="sonya","Прицел у окошка")
	expect(ride.fade==.0 and halt.yard._standstill.collision_layer==1,"Перрон и освещение")
	await shot("landing")

func _restore()->void:
	if failures:return
	await _at_platform()
	if failures:return
	var v:Dictionary=run.vehicle(1)
	expect(v.pos==Vector3(7.7,.0,-3.18) and v.stock==[3.,1.,0.,0.,0.,0.],"Положение и груз снегохода")
	game.return_by_beacon()
	await step(5)
	expect(run.d.riding==1 and player.position.distance_to(v.pos)<.5,"Возвращение к снегоходу")
