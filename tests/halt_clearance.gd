extends "res://tests/halts_run.gd"
## Правый край дороги у восьми станций. «-- resume» продолжает поездку
## с № 149 из предыдущего процесса. В графическом режиме проверяем также
## сдвиг наста, стекло и ночной свет у входов.
const C=preload("res://core/catalog.gd")
const F=preload("res://fleet/layout.gd")
const Motion=preload("res://station/motion.gd")
const Landscape=preload("res://world/landscape.gd")
const Doorway=preload("res://core/doorway.gd")
const RIGHT:=9.43
const KIND:=F.VORTEX
const SLOTS:="user://halt_clearance/"
enum Ride { CENTER, EDGE, AUTO }
var collisions:=0
var lamps:=0
var narrowest:=INF
var frame_count:=0

func _go()->void:
	resume=args.has("resume")
	profile=SLOTS+("screen/" if render else "logic/")
	folder="res://.cache/lanes/after/"
	for path in [profile,folder]:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path))
	game=load("res://main.tscn").instantiate()
	game.test_mode=true
	root.add_child(game)
	game.set_process_input(false)
	run=game.run
	game.prefs.save_path=profile+"prefs.cfg"
	game.prefs.defaults()
	game.prefs.opts.autosave=false
	game.prefs.opts.motion=false
	game.prefs.opts.quality=1
	game.prefs.opts.fullscreen=false
	game.prefs.opts.snow=false
	game.prefs.opts.scale=1.
	game.configure()
	# В окне снимаем виды. Для повторного проезда берём контрольную
	# точку, записанную при проверке траектории без графики.
	run.save_path=SLOTS+"logic/edge.sav" if resume else profile+"edge.sav"
	if expect(game.begin(resume),"Профиль для проверки проезда"):
		game.ui.visible=false
		await step(4)
		_bind()
		if resume:
			await _resume()
		else:await _line()
	print("HALT_CLEARANCE resume=",resume," frames=",frame_count," lamps=",lamps," contacts=",collisions,
		" gap=%.3f"%narrowest," checks=",checks," failures=",failures)
	game.queue_free()
	await process_frame
	await process_frame
	quit(1 if failures>0 else 0)

func _line()->void:
	if not render:_all_poles()
	run.d.money=4000000.
	expect(run.equip(1) and run.improve("speed") and run.improve("cargo") and run.prototype("pilot"),"Покупка проекта")
	for n in H.SPOTS.size():
		var spot:int=H.SPOTS[n]
		game.travel(spot,-1,true)
		await step(4)
		_bind()
		expect(halt and halt.zone==n,"Станция № %03d"%(spot+1))
		_lighting(spot)
		_envelope(spot)
		if render:
			if n in [0,2,3,6]:await _pictures(n,spot)
		else:
			for mode in [Ride.CENTER,Ride.EDGE,Ride.AUTO]:await _drive(n,mode)
		print("№ %03d  проверено фонарей %d  контактов %d  ошибок %d"%[spot+1,lamps,collisions,failures])
	if not render:await _older()

func _all_poles()->void:
	# Проходим всю линию отдельными секциями. Проверяем реальные стойки,
	# стекло и физические тела, не только параметры маршрута в каталоге.
	var land:=Landscape.new()
	var total:=0
	var base:=.0
	for vertex:Vector3 in land.kit.lamp.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		if vertex.y<1.:base=maxf(base,Vector2(vertex.x,vertex.z).length())
	expect(is_equal_approx(base,C.LAMP_BASE),"Габарит цоколя по сетке")
	for key in ceili(float(C.COUNT)/3.):
		land._spawn(key)
		var section:Node3D=land.chunks[key]
		for i in range(key*3,mini(key*3+3,C.COUNT)):
			var z:float=-C.STEP*i+C.LAMP_Z-section.position.z
			var p:=Vector3(C.lamp_x(i),.0,z)
			var found:=0
			for child in section.get_children():
				if not child is Node3D or absf(child.position.z-z)>.002:continue
				if child is MeshInstance3D and child.mesh==land.kit.lamp:
					found+=1
					expect(p.distance_to(child.position)<.001,"Положение фонаря № %03d"%(i+1))
					expect(child.position.x-C.LAMP_BASE>9.93+F.BODY_SIZE[KIND].x*.5+.075,"Внешний габарит № %03d"%(i+1))
				elif child is MeshInstance3D and child.mesh==land.kit.lamp_glass:
					expect(p.distance_to(child.position)<.001,"Плафон № %03d"%(i+1))
					found+=1
				elif child is StaticBody3D and child.position.distance_to(p+Vector3.UP*2.)<.001:
					var shape:BoxShape3D=child.get_child(0).shape
					expect(child.collision_layer==1 and shape.size.is_equal_approx(Vector3(.23,4.,.23)),"Тело фонаря № %03d"%(i+1))
					found+=1
			var wanted:=i%2==0 or C.zone(i) in [0,4,6]
			expect(found==(3 if wanted else 0),"Число частей фонаря № %03d"%(i+1))
			if wanted:total+=1
		land.chunks.erase(key)
		section.free()
	land.free()
	print("Линия из %d вагонов, проверено опор %d"%[C.COUNT,total])

func _older()->void:
	# На старой линии в этих точках опоры не было. Подставляем только
	# положение игрока, запись и загрузка выполняются самой игрой.
	run.save_path=profile+"older.sav"
	for i in [0,84,148,352]:
		game.travel(i,-1,true)
		var pole:=Vector3(C.lamp_x(i),0.,-C.STEP*i+C.LAMP_Z)
		game.player.warp(pole+Vector3.UP*.012,.0,.0)
		expect(game.save_game() and game.begin(true),"Возврат к прежней обочине № %03d"%(i+1))
		await step(10)
		var p:Vector3=game.player.position
		var clearance:=(p-pole).abs()-Vector3(C.LAMP_HALF,.0,C.LAMP_HALF)
		var free:=Vector2(maxf(.0,clearance.x),maxf(.0,clearance.z)).length()
		print("После загрузки № %03d отступ от стойки %.3f, точка "%[i+1,free],p)
		expect(free>=Doorway.RADIUS-.004 and p.distance_to(pole)<1.2,"Загрузка на месте новой опоры № %03d"%(i+1))
		Input.action_press("west")
		await step(18)
		Input.action_release("west")
		expect(game.player.position.x<p.x-.48,"Выход к поезду после загрузки № %03d"%(i+1))

func _machine(length_m:float=.0)->PhysicsShapeQueryParameters3D:
	var query:=PhysicsShapeQueryParameters3D.new()
	var box:=BoxShape3D.new()
	box.size=F.BODY_SIZE[KIND]+Vector3.BACK*length_m
	query.shape=box
	query.collision_mask=1
	return query

func _envelope(spot:int)->void:
	var space:PhysicsDirectSpaceState3D=halt.get_world_3d().direct_space_state
	var query:=_machine(53.)
	query.transform.origin=Vector3(RIGHT,F.BODY_SIZE[KIND].y*.5+.003,-C.STEP*spot)
	var hits:=space.intersect_shape(query)
	collisions+=hits.size()
	for hit in hits:print("Край дороги № %03d  "%(spot+1),hit.collider.global_position," ",hit.collider.get_path())
	expect(hits.is_empty(),"Габарит дороги у № %03d"%(spot+1))

func _lighting(spot:int)->void:
	var land=game.route.land
	for i in range(maxi(0,spot-1),mini(C.COUNT,spot+2)):
		var section:Node3D=land.chunks[i/3]
		var z:float=-C.STEP*i+C.LAMP_Z
		var pole:MeshInstance3D
		var glass:MeshInstance3D
		var light:OmniLight3D
		for node in section.get_children():
			if not node is Node3D or absf(node.global_position.z-z)>.002:continue
			if node is MeshInstance3D and node.mesh==land.kit.lamp:pole=node
			if node is MeshInstance3D and node.mesh==land.kit.lamp_glass:glass=node
			if node is OmniLight3D and node.position.x>6.:light=node
		var zone:=C.zone(i)
		var expected:=i%2==0 or zone in [0,4,6]
		expect((pole!=null)==expected,"Расстановка фонарей № %03d"%(i+1))
		if not pole:continue
		lamps+=1
		if not expect(light and glass and glass.material_override,"Комплект фонаря"):continue
		var p:=pole.global_position
		var gap:float=p.x-C.LAMP_BASE-RIGHT-F.BODY_SIZE[KIND].x*.5
		narrowest=minf(narrowest,gap)
		expect(glass.global_position.is_equal_approx(p),"Стекло на опоре")
		expect(light.global_position.distance_to(p+Vector3(-.88,4.003,.0))<.003,"Свет под плафоном")
		if render:
			var mat:ShaderMaterial=land.powder.loaded[i].mat
			var params:Vector4=mat.get_shader_parameter("shape_info")
			var local_z:float=mat.get_shader_parameter("lamp_z")
			expect(is_equal_approx(params.y,p.x) and absf(p.z+C.STEP*i-local_z)<.002,"Снег вокруг основания № %03d"%(i+1))
		land.decoration.weather(1.,.0,false)
		expect(light.visible==(zone==6),"Дневной режим фонаря")
		land.decoration.weather(.0,.0,false)
		expect(light.visible and light.light_energy>3. and light.omni_range>p.x-7.7,"Свет для проезда")
		expect(gap>.075+(9.93-RIGHT),"Цоколь у габарита кузова № %03d"%(i+1))
		if i==0:
			var clerk:=Geometry3D.get_closest_point_to_segment(p,Motion.SIDE,Motion.POST)
			expect(p.distance_to(clerk)>.52,"Проход дежурной к посту")
	land.decoration.weather(game.route.air.daylight,.0,false)

func _pictures(n:int,spot:int)->void:
	var z:float=-C.STEP*spot
	for hour in ([11.,22.] if n==0 else [22.]):
		run.d.clock=hour
		run.d.weather=0
		game.route.air.update_sky(hour,0)
		var at:=Vector3(6.7,1.62,z+.86)
		var target:=Vector3(13.13,2.06,z-4.1)
		if n==3:
			at.z-=20.
			target.z-=20.
		var direction:Vector3=(target-at).normalized()
		player.warp(at-Vector3.UP*1.619,atan2(-direction.x,-direction.z),asin(direction.y))
		player.hands.show_hands(false)
		await step(8)
		await shot("%03d_%02d"%[spot+1,int(hour)])

func _drive(n:int,mode:Ride)->void:
	var spot:int=H.SPOTS[n]
	var reverse:=mode==Ride.AUTO and spot==C.COUNT-1
	var z:float=-C.STEP*spot
	var target:=spot+(-2 if reverse else 2)
	var bay:=clampf(z+(-20. if reverse else 31.),-10003.,25.)
	player.warp(Vector3(7.7,.04,bay),.0,.0)
	game.fleet.call_vehicle(KIND)
	game.fleet.mount(KIND)
	if not expect(run.d.riding==KIND,"Посадка в «Вихрь»"):return
	var v:Dictionary=run.vehicle(KIND)
	if mode==Ride.AUTO:
		if not expect(game.fleet.pilot.start(target),"Включение автопилота"):return
	else:
		if mode==Ride.EDGE:
			Input.action_press("east")
			await step(26)
			Input.action_release("east")
			expect(absf(v.pos.x-RIGHT)<.001,"Ручное руление до упора")
		Input.action_press("north")
	await _travel(spot,v,mode,target)
	if mode!=Ride.AUTO:Input.action_release("north")
	game.fleet.dismount()
	await step(3)

func _travel(spot:int,v:Dictionary,mode:Ride,target:int)->void:
	var z:float=-C.STEP*spot
	var space:PhysicsDirectSpaceState3D=halt.get_world_3d().direct_space_state
	var query:=_machine()
	var written:=resume
	var min_x:float=v.pos.x
	var max_x:float=v.pos.x
	for tick in 640:
		await physics_frame
		frame_count+=1
		min_x=minf(min_x,v.pos.x)
		max_x=maxf(max_x,v.pos.x)
		query.transform=Transform3D(Basis(Vector3.UP,v.rot),v.pos+Vector3.UP*(F.BODY_SIZE[KIND].y*.5+.003))
		var hits:=space.intersect_shape(query,1)
		if not hits.is_empty():
			collisions+=1
			expect(false,"Наезд у %s на %s"%[v.pos,hits[0].collider.get_path()])
			break
		if mode==Ride.AUTO:
			if not game.fleet.pilot.active():break
			continue
		if mode==Ride.EDGE:expect(absf(v.pos.x-RIGHT)<.001,"Смещение с правого края "+str(v.pos))
		# В начале поезда на оси движения стоит стартовая плавильня.
		# В лавинном цирке от стены оттесняет широкая кромка льда.
		elif spot==0:expect(v.pos.x>=4.249 and v.pos.x<=7.701,"Объезд первого котла "+str(v.pos))
		else:expect(v.pos.x>=7.699 and v.pos.x<=RIGHT+.001,"Обычная полоса "+str(v.pos))
		if mode==Ride.EDGE and spot==H.SPOTS[2] and not written and v.pos.z<=z:
			expect(game.save_game(),"Запись перед опорой")
			written=true
		if v.pos.z<=z-26.1:break
	if mode==Ride.AUTO:
		expect(not game.fleet.pilot.active() and absf(v.pos.z+C.STEP*target)<.01 and is_zero_approx(game.fleet.speed),"Автоматическая остановка "+str(v.pos))
	else:expect(v.pos.z<=z-26.1,"Проезд вдоль двора № %03d"%(spot+1))
	print("№ %03d   %s   x=[%.3f, %.3f]"%[spot+1,["обычно","правый край","автопилот"][mode],min_x,max_x])

func _resume()->void:
	var spot:int=H.SPOTS[2]
	var v:Dictionary=run.vehicle(KIND)
	if not expect(run.d.riding==KIND and halt and halt.zone==2,"Загрузка поездки № 149"):return
	expect(absf(v.pos.z+C.STEP*spot)<.9 and absf(v.pos.x-RIGHT)<.001,"Место записи "+str(v.pos))
	_lighting(spot)
	Input.action_press("north")
	await _travel(spot,v,Ride.EDGE,0)
	Input.action_release("north")
