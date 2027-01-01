extends SceneTree
## Геометрия проездов и станционных дворов с настоящей сценой игры.
## После основного прохода запуск с -- reopen читает тот же профиль.
const Sites=preload("res://landmarks/restoration.gd")
const Catalog=preload("res://core/catalog.gd")
const Ridges=preload("res://landmarks/ridges.gd")
const Grove=preload("res://landmarks/grove.gd")
const Treads=preload("res://world/treads.gd")
const Doorway=preload("res://core/doorway.gd")
const Landscape=preload("res://world/landscape.gd")
const OUT:="res://.cache/halt_land/"
const PROFILE:="user://halt_land/"
var game
var failures:=0
var checks:=0
var visible_pass:=false

func _initialize()->void:
	visible_pass=DisplayServer.get_name()!="headless"
	if visible_pass:
		root.unfocusable=true
		root.mouse_passthrough=true
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true)
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_MOUSE_PASSTHROUGH,true)
	_run.call_deferred()

func _check(condition:bool,description:String)->void:
	checks+=1
	if not condition:
		failures+=1
		if failures<=12:push_error(description)

func _run()->void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(PROFILE))
	game=load("res://main.tscn").instantiate()
	game.test_mode=true
	root.add_child(game)
	game.set_process_input(false)
	game.run.save_path=PROFILE+"route.sav"
	game.prefs.save_path=PROFILE+"options.cfg"
	var reopen:=OS.get_cmdline_user_args().has("reopen")
	var ok:bool=game.begin(reopen)
	_check(ok,"Открытие профиля "+game.run.save_path)
	if ok:
		game.prefs.opts.quality=1
		game.prefs.opts.motion=false
		game.prefs.opts.snow=false
		game.prefs.opts.scale=1.
		game.configure()
		game.ui.visible=false
		game.player.hands.show_hands(false)
		if reopen:await _restored()
		else:await _journey()
	print("HALT_LAND reopen=%s checks=%d failures=%d"%[reopen,checks,failures])
	game.queue_free()
	await process_frame
	await process_frame
	quit(1 if failures>0 else 0)

func _journey()->void:
	_steps()
	_check(game.route.land.station and game.route.land.halt and game.route.land.halt.zone==0 and game.route.land.halt.yard,"Иней и его двор")
	var previous:WeakRef
	for zone in range(1,8):
		var spot:int=Sites.SPOTS[zone]
		if not visible_pass:game.route.settings(0 if zone%2 else 2,false)
		game.travel(spot,-1,true)
		await physics_frame
		await physics_frame
		await process_frame
		var land=game.route.land
		if previous:_check(previous.get_ref()==null,"Выгрузка прежнего участка")
		var chunk:Node3D=land.chunks[spot/3]
		previous=weakref(chunk)
		var site=land.site
		_check(site and site.zone==zone and not site.active,"Место до обустройства № %03d"%(spot+1))
		_check(land.halt_key==spot/3,"Номер секции двора")
		_check(land.halt!=null and land.halt.yard and land.halt.zone==zone and land.halt.global_position.is_equal_approx(Vector3(0.,0.,-20.*spot)),"Узел двора № %03d"%(spot+1))
		_terrain(zone)
		_free_area(zone)
		if visible_pass:
			await _shoot(zone,"entry",Vector3(6.,1.62,0.),Vector3(18.,2.8,0.),10.7)
			if zone in [3,6]:
				await _shoot(zone,"exit",Vector3(16.,1.62,.45),Vector3(11.,2.53,0.),10.7)
				await _shoot(zone,"night",Vector3(8.,1.62,3.8),Vector3(19.,2.8,0.),22.1)
		# Контроль подгрузки. Установка тестового флага не является
		# прохождением задания. Смена фасада не меняет габариты прохода.
		game.run.d.restored[zone]=true
		await process_frame
		await process_frame
		await physics_frame
		_check(site.active and not site.is_processing(),"Управление механизмом № %03d"%(spot+1))
		if site.moving:
			var before:Transform3D=site.moving.transform
			await process_frame
			await process_frame
			_check(not before.is_equal_approx(site.moving.transform),"Механизм неподвижен № %03d"%(spot+1))
			var clock:float=site.time
			game.open_menu("pause")
			await process_frame
			await process_frame
			_check(is_equal_approx(site.time,clock),"Движение при паузе № %03d"%(spot+1))
			game.close_menu()
		else:_check(false,"Нет механизма № %03d"%(spot+1))
		_free_area(zone)
		if visible_pass:
			await _shoot(zone,"ready",Vector3(7.,1.62,2.4),Vector3(17.,3.6,.0),12.7)
		if not visible_pass or zone in [3,6]:await _walk(zone)
		print("№ %03d  секция %d  активна=%s  ошибок %d"%[spot+1,spot/3,site.active,failures])
	game.travel(Sites.SPOTS[1],-1,true)
	await process_frame
	await physics_frame
	_check(previous.get_ref()==null,"Освобождение секции № 500")
	_check(game.route.land.site.active,"Повторная загрузка лесопилки")
	game.player.warp(Vector3(10.98,.04,-20.*Sites.SPOTS[1]),0.,0.)
	_check(game.save_game(),"Запись контрольного профиля")
	_check(game.begin(true),"Повторная загрузка")
	await _restored()

func _restored()->void:
	await physics_frame
	await process_frame
	var p:Vector3=game.player.position
	_check(p.distance_to(Vector3(10.98,0.,-20.*Sites.SPOTS[1]))<.12,"Положение после загрузки "+str(p))
	_check(game.route.land.site and game.route.land.site.zone==1 and game.route.land.site.active,"Лесопилка после загрузки")
	for zone in range(7,0,-1):
		_check(game.run.d.restored.get(zone,false),"Состояние места "+str(zone))
		game.travel(Sites.SPOTS[zone],-1,true)
		await physics_frame
		await process_frame
		_check(game.route.land.site.active and game.route.land.site.zone==zone,"Механизм после загрузки "+str(zone))
		_free_area(zone)
		if not visible_pass or zone in [3,6]:await _walk(zone)
		if not visible_pass:await _drive(zone)

func _walk(zone:int)->void:
	# В Северной пешеходная дорожка обходит несущую опору, которая
	# проходит ровно через ось вагона. У копра держимся ближе к арке.
	var offset:float=[0.,0.,0.,0.,1.4,-4.5,0.,0.][zone]
	var z:float=-20.*Sites.SPOTS[zone]+offset
	game.player.warp(Vector3(8.7,.04,z),0.,0.)
	var goal:=15.68 if zone==6 else 13.42
	for action in ["east","west"]:
		var to_yard:bool=action=="east"
		Input.action_press(action)
		for frame in 170:
			await physics_frame
			if (to_yard and game.player.position.x>=goal) or (not to_yard and game.player.position.x<=9.):break
		Input.action_release(action)
		await physics_frame
		var p:Vector3=game.player.position
		_check(p.x>=goal if to_yard else p.x<=9.,"Проход %s № %03d, точка %s"%[action,Sites.SPOTS[zone]+1,p])
		_check(absf(p.z-z)<.15 and absf(p.y)<.22,"Отклонение от оси входа")

func _drive(zone:int)->void:
	# После загрузки проезжаем двор в кабине с реальными размерами кузова.
	# Резерв на покупку существует только в этой проверке, после записи.
	const KIND:=5
	var z:float=-20.*Sites.SPOTS[zone]
	game.player.warp(Vector3(7.7,.04,z+29.),0.,0.)
	if game.run.vehicle(KIND).is_empty():
		game.run.d.money=Catalog.VEHICLES[KIND][1]+Catalog.TOOLS[1][1]
		_check(game.run.equip(1),"Покупка первого инструмента")
	game.fleet.call_vehicle(KIND)
	game.fleet.mount(KIND)
	_check(game.run.d.riding==KIND,"Посадка в шнекоход "+str(zone))
	if game.run.d.riding!=KIND:return
	var v:Dictionary=game.run.vehicle(KIND)
	var space:PhysicsDirectSpaceState3D=game.route.land.get_world_3d().direct_space_state
	var span:=PhysicsShapeQueryParameters3D.new()
	var body:=BoxShape3D.new()
	body.size=game.fleet.vehicles[KIND].size-Vector3.UP*.1
	span.shape=body
	span.collision_mask=1
	_check(v.pos.z>z+20.,"Начало до площадки "+str(zone))
	Input.action_press("north")
	for frame in 260:
		await physics_frame
		span.transform.origin=v.pos+Vector3.UP*(body.size.y*.5+.1)
		_check(space.intersect_shape(span,1).is_empty(),"Наезд на препятствие "+str(v.pos))
		if v.pos.z<z-20.:break
	Input.action_release("north")
	_check(v.pos.z<z-20. and absf(v.pos.x-7.7)<.2,"Проезд вдоль станции "+str(zone)+" "+str(v.pos))
	game.fleet.dismount()
	await physics_frame

func _free_area(zone:int)->void:
	var land=game.route.land
	var yard:float=-20.*Sites.SPOTS[zone]
	var space:PhysicsDirectSpaceState3D=land.get_world_3d().direct_space_state
	var span:=PhysicsShapeQueryParameters3D.new()
	span.collision_mask=1
	var machine:=BoxShape3D.new()
	machine.size=Vector3(3.49,4.46,41.)
	span.shape=machine
	span.transform.origin=Vector3(7.63,2.36,yard)
	_check(space.intersect_shape(span,1).is_empty(),"Габарит дороги № %03d"%(Sites.SPOTS[zone]+1))
	# Убираем из запроса только объекты нового двора. Здесь проверяем
	# базовый рельеф, сгенерированные препятствия, опоры и старые дома.
	if land.halt:
		var skipped:Array[RID]=[]
		for body in land.halt.find_children("*","StaticBody3D",true,false):skipped.append(body.get_rid())
		span.exclude=skipped
	var capsule:=CapsuleShape3D.new()
	capsule.radius=Doorway.RADIUS
	capsule.height=Doorway.HEIGHT
	span.shape=capsule
	for j in range(-20,21):
		for ix in range(12,39):
			var x:=float(ix)+.16
			if zone==3 and x<12.54 and absi(j)>=5:continue
			if zone==6 and x<15.43 and absi(j)>=5:continue
			if zone==5 and ix==12 and j in [0,20]:continue
			# Штатные основания у каждой станции сохранены на своих местах.
			if zone==1 and x>13.35 and x<18.45 and j in range(2,9):continue
			if zone==2 and absf(x-22.36)<.6 and absi(j)<=2:continue
			if zone==4 and absf(x-15.978)<2.42 and absf(j+4.194)<4.12:continue
			if zone==5 and x>=13.73 and x<21.45 and j in range(-2,6):continue
			if zone==7 and absf(x-18.574)<2.13 and absf(j+11.674)<2.13:continue
			var foot:=Vector3(x,.96,yard+j)
			span.transform.origin=foot
			var hit:=space.intersect_shape(span,1)
			_check(hit.is_empty(),"Постороннее препятствие "+str(foot)+(" "+str(hit[0].collider.get_path()) if not hit.is_empty() else ""))
	for z in [-21.,-15.,-10.1,-9.9,0.,10.,21.]:
		span.transform.origin=Vector3(38.68,.96,yard+z)
		_check(not space.intersect_shape(span,1).is_empty(),"Проход сквозь внешний край "+str(span.transform.origin))
	for side in [-1,1]:
		span.transform.origin=Vector3(34.15,.96,yard+side*22.2)
		_check(not space.intersect_shape(span,1).is_empty(),"Проход через торец "+str(span.transform.origin))
		if zone in [3,6]:
			span.transform.origin=Vector3(11.81,3.,yard+side*5.04) if zone==3 else Vector3(13.97,2.2,yard+side*3.76)
			_check(not space.intersect_shape(span,1).is_empty(),"Прыжок сквозь плафон "+str(span.transform.origin))

func _terrain(zone:int)->void:
	var base:int=Sites.SPOTS[zone]/3
	var yard:float=-20.*Sites.SPOTS[zone]
	var previous:=[]
	var count:=Ridges.COURSE.size()
	var stride:=count*(Ridges.ROWS+1)
	var old_land:=Landscape.new() if not visible_pass else null
	for key in range(base-2,base+3):
		var section:Node3D=game.route.land.chunks[key]
		if old_land and absi(key-base)<=1:
			old_land._spawn(key)
			var source:Node3D=old_land.chunks[key]
			_check(not source.has_meta("yard_z") and not old_land.halt and not old_land.site,"Двор вне игрового мира")
			var obstacles:=_props(source)
			for tr in _props(section):
				_check(obstacles.has(tr),"Сдвинутая опора секции %d в %s"%[key,tr.origin])
		var at:float=section.get_meta("terrace",INF)
		var here:=section.position.z
		var region:=Catalog.zone(key*3+1)
		var data:=Ridges._mesh_data(here,region,false,at)
		var v:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
		var normals:PackedVector3Array=data[Mesh.ARRAY_NORMAL]
		if not previous.is_empty():
			for k in count:
				var p:=stride+k
				var q:=p+Ridges.ROWS*count
				var diff:Vector3=previous[Mesh.ARRAY_VERTEX][p]-v[q]+Vector3.BACK*60.
				_check(diff.length()<.0001,"Шов склонов "+str(key))
				_check(normals[q].distance_to(previous[Mesh.ARRAY_NORMAL][p])<.0001,"Шов освещения "+str(key))
		previous=data
		var indices:PackedInt32Array=data[Mesh.ARRAY_INDEX]
		for k in range(0,indices.size(),3):
			var a:=v[indices[k]]
			var b:=v[indices[k+1]]
			var c:=v[indices[k+2]]
			if a.x<0. or minf(a.x,minf(b.x,c.x))>38.55:continue
			if maxf(a.z,maxf(b.z,c.z))+here<yard-22. or minf(a.z,minf(b.z,c.z))+here>yard+22.:continue
			_check(maxf(a.y,maxf(b.y,c.y))<.0,"Склон перекрывает двор "+str(key))
		var groups:=[[],[],[],[],[],[],[],[]]
		var roots:=Grove._plan(here,key,region,false,groups,at)
		var old:=Grove._plan(here,key,region,false,[[],[],[],[],[],[],[],[]])
		var prior:={}
		for p in old:prior[Vector2(p.x,p.z)]=true
		for p in roots:_check(prior.has(Vector2(p.x,p.z)),"Новый ствол вне площадки "+str(key))
		for tree in groups:
			for pose:Transform3D in tree:
				var p:=pose.origin
				_check(p.x<0. or p.x>=41. or absf(here+p.z-yard)>=24.,"Дерево во дворе "+str(key))
	if old_land:old_land.free()

func _props(section:Node3D)->Dictionary:
	# Убирая случайный декор из двора, нельзя переставлять опоры
	# под игрока за его пределами в сохранении со старого маршрута.
	var body:=section.get_node_or_null("Ориентиры/Опоры") as StaticBody3D
	var props:={}
	if body:
		for owner in body.get_shape_owners():props[body.shape_owner_get_transform(owner)]=true
	return props

func _steps()->void:
	# Старый след у дороги и новый у задней стены должны пережить
	# замену растровой карты при уходе из зоны детальной подгрузки.
	var t:=Treads.new(65,null,true)
	var marks:=PackedVector4Array([Vector4(7.,-1300.,.31,-1.),Vector4(36.,-1301.,1.5,1.)])
	var narrow:=Treads.new(65,null)
	narrow.press(marks[0])
	for mark in marks:t.press(mark)
	var normal:=t.presses.get_data()
	var detailed:=t.soles.get_data()
	_check(t.presses.get_pixel(52*Treads.LOW,10*Treads.LOW).r>.01,"След в дальней части двора")
	t.refresh(marks)
	_check(t.presses.get_data()==normal and t.soles.get_data()==detailed,"Восстановление карты следов")
	_check(t.presses.get_region(Rect2i(Vector2i.ZERO,narrow.presses.get_size())).get_data()==narrow.presses.get_data(),"Старая колея на широкой карте")
	_check(t.soles.get_region(Rect2i(Vector2i.ZERO,narrow.soles.get_size())).get_data()==narrow.soles.get_data(),"Старый отпечаток на широкой карте")

func _shoot(zone:int,tag:String,at:Vector3,target:Vector3,hour:float)->void:
	var station:=Vector3(0.,0.,-20.*Sites.SPOTS[zone])
	game.run.d.clock=hour
	game.run.d.weather=0
	game.route.air.update_sky(hour,0)
	var dir:Vector3=(target-at).normalized()
	game.player.warp(station+at-Vector3.UP*1.619,atan2(-dir.x,-dir.z),asin(dir.y))
	game.player.camera.fov=73.
	game.player.hands.show_hands(false)
	for i in 10:await process_frame
	await RenderingServer.frame_post_draw
	var pic:=root.get_texture().get_image()
	_check(pic.save_png(OUT+"%d_%s.png"%[zone,tag])==OK,"Снимок "+tag)
