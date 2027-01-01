extends "res://tests/halts_run.gd"
## Дрезина у касс. «-- resume» читает высадку в отдельном процессе.
## «-- source» собирает двор из исходника, обычный запуск проверяет модель игры.
const Modules=preload("res://station/stops/modules.gd")
const C=preload("res://core/catalog.gd")
const ORIGIN:=Vector3(.0,.0,-2960.)
const FACE:=Vector3(20.54,1.52,-6.308)
const STOP:=148
const SAMPLES:=240

func _go()->void:
	resume=args.has("resume")
	var mode:="source" if args.has("source") else "packed"
	if args.has("isolated"):mode="isolated"
	profile="res://.cache/alder/rail/%s_%s/"%[mode,"screen" if render else "logic"]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(profile))
	if mode=="source":Modules.drawing=true
	if mode=="isolated":
		Modules.Kit.library[Modules.key(2)]=load("res://.cache/alder/rail/stop_149.scn")
	game=load("res://main.tscn").instantiate()
	game.test_mode=true
	root.add_child(game)
	run=game.run
	game.prefs.save_path=profile+"prefs.cfg"
	game.prefs.defaults()
	game.prefs.opts.autosave=false
	game.prefs.opts.fullscreen=false
	game.prefs.opts.snow=false
	game.prefs.opts.scale=1.
	game.configure()
	run.save_path=profile+"landing.sav"
	if expect(game.begin(resume),"Загрузка контрольного профиля"):
		if not resume:
			run.d.best=STOP
			run.d.clock=10.4
			run.d.weather=0
			game.travel(STOP)
		await step(5)
		if _station():
			if resume:await _restored()
			else:await _first()
	print("HALT_SPUR mode=",mode," resume=",resume," checks=",checks," failures=",failures)
	game.queue_free()
	await process_frame
	await process_frame
	quit(1 if failures>0 else 0)

func _station()->bool:
	_bind()
	if not expect(halt!=null and halt.zone==2 and halt.global_position==ORIGIN,"Двор Ольховой"):return false
	var y=halt.yard
	if not expect(y._trolley!=null and y._standstill!=null and y._axles.size()==2,"Дрезина есть в загруженной модели"):return false
	return expect(y._standstill.collision_layer==1 and y._trolley.transform.is_equal_approx(y._standstill.transform),"Дрезина на стоянке")

func _first()->void:
	await _walk([Vector3(10.,.0,.15),Vector3(16.73,.0,-4.75),halt.yard.stand()])
	await _walk([Vector3(14.98,.0,-2.62),Vector3(9.18,.0,.14)])
	for id in halt.residents.keys()+halt.yard.props.keys():await focus(id)
	if failures:return
	await _drive()
	if failures:return
	# Реальная плавильня на пределе допустимой полосы, у начала ответвления.
	expect(game.logistics.build(0,ORIGIN+Vector3(10.9,.0,-18.48)),"Плавильня у дальней стрелки")
	await step(4)
	await _sweep()
	var old:WeakRef=weakref(halt.yard._trolley)
	halt.yard.ride_at(.24)
	game.travel(0)
	await step(3)
	expect(old.get_ref()==null,"Выгрузка дрезины даже посередине поездки")
	game.travel(STOP)
	await step(4)
	if not _station():return
	# Прежде свободные точки под дрезиной, упором и тележкой. Чистые
	# места рядом, на настиле и у окна должны остаться в точности прежними.
	for place in [Vector3(14.19,.01,-7.18),Vector3(14.373,.0,-5.337),halt.yard._cargo_at(17./24.)]:
		await _legacy(place,true)
	for place in [Vector3(12.81,.0,-7.03),Vector3(15.85,.075,-7.55),halt.yard.stand()]:
		await _legacy(place,false)
	if failures:return
	var p:Vector3=halt.yard.stand()
	var dir:Vector3=(FACE-p-Vector3.UP*1.619).normalized()
	player.warp(ORIGIN+p,atan2(-dir.x,-dir.z),asin(dir.y))
	game.route.sync(player.position,.0,true)
	await step(5)
	_landing()
	halt.yard.ride_at(.57)
	run.save_path=profile+"landing.sav"
	expect(game.save_game(),"Запись во время проезда")
	expect(game.begin(true) and not run.from_backup,"Чтение высадки")
	await step(5)
	if _station():await _restored()

func _walk(points:Array)->void:
	var start:Vector3=player.position-ORIGIN
	var steps:=0
	for p in points:
		for i in 200:
			var move:Vector3=ORIGIN+p-player.position
			move.y=.0
			if move.length()<.185:break
			player.yaw=atan2(-move.x,-move.z)
			player.rotation.y=player.yaw
			Input.action_press("north")
			await physics_frame
			steps+=1
		Input.action_release("north")
		await step(8)
		if not expect(player.position.distance_to(ORIGIN+p)<.45,"Пешком без прыжка к %s, получено %s"%[p,player.position-ORIGIN]):return
	print("Пешком ",start," → ",player.position-ORIGIN,"   движение ",steps/60.," с")

func _drive()->void:
	const KIND:=5
	run.d.money=C.VEHICLES[KIND][1]+C.TOOLS[1][1]+C.BUILD[0][1]+100.
	expect(run.equip(1),"Инструмент")
	player.warp(ORIGIN+Vector3(7.7,.04,29.),.0,.0)
	game.fleet.call_vehicle(KIND)
	game.fleet.mount(KIND)
	if not expect(run.d.riding==KIND,"Посадка в шнекоход"):return
	var v:Dictionary=run.vehicle(KIND)
	var q:=PhysicsShapeQueryParameters3D.new()
	var shape:=BoxShape3D.new()
	shape.size=game.fleet.vehicles[KIND].size-Vector3.UP*.1
	q.shape=shape
	q.collision_mask=1
	var space:PhysicsDirectSpaceState3D=halt.get_world_3d().direct_space_state
	Input.action_press("north")
	Input.action_press("east")
	for j in 290:
		if v.pos.x>=8.94:Input.action_release("east")
		await physics_frame
		q.transform.origin=v.pos+Vector3.UP*(shape.size.y*.5+.1)
		if not expect(space.intersect_shape(q,1).is_empty(),"Габарит шнекохода "+str(v.pos)):break
		# На крайней правой полосе отдельно сверяем отступ нового двора.
		q.transform.origin.x=9.43
		for hit in space.intersect_shape(q):
			expect(not halt.is_ancestor_of(hit.collider),"Двор выступает на дорогу "+str(v.pos))
		if v.pos.z<ORIGIN.z-23.:break
	Input.action_release("east")
	Input.action_release("north")
	expect(v.pos.z<ORIGIN.z-23. and v.pos.x>=8.94,"Проезд вдоль платформы "+str(v.pos-ORIGIN))
	game.fleet.dismount()
	await step(3)

func _sweep()->void:
	var y=halt.yard
	var space:PhysicsDirectSpaceState3D=halt.get_world_3d().direct_space_state
	var q:=PhysicsShapeQueryParameters3D.new()
	var shape:=BoxShape3D.new()
	shape.size=Vector3(1.634,2.021,2.261)
	q.shape=shape
	q.collision_mask=3
	var park:Transform3D=y._trolley.transform
	q.transform=Transform3D(park.basis,ORIGIN+park.origin+Vector3.UP*1.235)
	var hits:=space.intersect_shape(q)
	expect(hits.size()==1 and hits[0].collider==y._standstill,"Физическая стоянка свободна вокруг дрезины")
	var start:Transform3D=y.ride_at(-.01)
	await step(2)
	expect(y._standstill.collision_layer==0 and space.intersect_shape(q).is_empty(),"Стоянка снята")
	var last:=start
	var length:=.0
	var min_x:=100.
	var wheel:Basis=y._axles[0].basis
	for j in SAMPLES+1:
		var frame:Transform3D=y.ride_at(float(j)/SAMPLES)
		q.transform=Transform3D(frame.basis,ORIGIN+frame.origin+Vector3.UP*1.235)
		if not expect(space.intersect_shape(q,1).is_empty(),"Препятствие на ветке "+str(frame.origin)):break
		min_x=minf(min_x,frame.origin.x-absf(frame.basis.x.x)*.817-absf(frame.basis.z.x)*1.131)
		var d:=frame.origin.distance_to(last.origin)
		if j>0:
			expect(d>.046 and d<.048 and (frame.origin-last.origin).dot(last.basis.z)>.045,"Равная длина участка "+str(d))
			expect(not wheel.is_equal_approx(y._axles[0].basis),"Поворот колёс")
		else:expect(frame.is_equal_approx(start),"Ограничение начальной точки")
		length+=d
		last=frame
		wheel=y._axles[0].basis
	print("Ход ",length," м   край x ",min_x,"   финиш ",last.origin)
	expect(min_x>12.2 and absf(length-11.25)<.08,"Длина и зазор до плавильни")
	expect(last.is_equal_approx(park) and y.ride_at(1.1).is_equal_approx(park),"Конечная позиция дрезины")
	y.ride_at(.16)
	y.park()
	await step(2)
	expect(y._trolley.transform.is_equal_approx(park) and not space.intersect_shape(q).is_empty(),"Досрочная высадка возвращает коллизию")

func _legacy(p:Vector3,blocked:bool)->void:
	run.save_path=profile+"legacy.sav"
	player.warp(ORIGIN+p,1.22,-.16)
	if not expect(game.save_game() and game.begin(true) and not run.from_backup,"Старое положение "+str(p)):return
	if not _station():return
	var dist:float=player.position.distance_to(ORIGIN+p)
	expect((dist>.01)==blocked and dist<2.1,"Перенос только из занятой точки %s → %s"%[p,player.position-ORIGIN])
	expect(is_equal_approx(player.yaw,1.22) and is_equal_approx(player.pitch,-.16),"Сохранение направления взгляда")
	await step(6)
	var capsule:=PhysicsShapeQueryParameters3D.new()
	capsule.shape=player.get_child(0).shape
	capsule.collision_mask=3
	capsule.transform=Transform3D(Basis.IDENTITY,player.position+Vector3.UP*.934)
	expect(player.is_on_floor() and player.get_world_3d().direct_space_state.intersect_shape(capsule,1).is_empty(),"Место после переноса свободно "+str(player.position-ORIGIN))

func _landing()->void:
	var p:Vector3=player.position-ORIGIN
	expect(p.distance_to(halt.yard.stand())<.05 and halt.is_inside(player.position),"Высадка под навесом")
	expect((p+Vector3.UP*1.619).distance_to(FACE)<3.35,"Окно в радиусе разговора")
	player.update_cursor()
	expect(player.cross.has("collider") and player.cross.collider.get_meta("point","")=="sonya","Прицел у кассы")

func _restored()->void:
	_landing()
	expect(run.d.riding<0 and run.d.vehicles.size()==1 and run.vehicle(5).pos.z<ORIGIN.z-23.,"Свой транспорт остался на месте")
	await _sweep()
	await _walk([Vector3(14.98,.0,-2.62),Vector3(9.18,.0,.14)])
