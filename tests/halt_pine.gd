extends "res://tests/field_trip.gd"
## Обход Сосновой пешком, с проверкой реального прицела. Единственное
## постановочное условие — начальная позиция на снегу у вагона № 066.
const H=preload("res://core/halts.gd")
const ORIGIN:=Vector3(.0,.0,-1300.)
var stop
var checks:=0
var eyes:={}
var passed:=[]
var climbed:=0
var descended:=0

func go()->void:
	graphical=DisplayServer.get_name()!="headless"
	var mode:="window" if graphical else "logic"
	folder="res://.cache/pine/"+mode+"/"
	var profile:="user://halt_pine/"+mode+"/"
	for path in [folder,profile]:
		if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path))!=OK:
			printerr("Не удалось создать ",path)
			quit(2)
			return
	scene=load("res://main.tscn").instantiate()
	scene.test_mode=true
	root.add_child(scene)
	scene.set_process_input(false)
	scene.prefs.save_path=profile+"preferences.cfg"
	session=scene.run
	session.save_path=profile+"walk.sav"
	session.reset()
	session.d.player=ORIGIN+Vector3(9.,.04,.136)
	session.d.yaw=-PI*.5
	session.d.chapter.introduced=true
	started=Time.get_ticks_msec()
	if not session.write_save() or not scene.begin(true):
		printerr("Не открылось тестовое сохранение у № 066")
		quit(2)
		return
	await _resident_list()
	if failed.is_empty():await _tour()
	_release()
	print("СОСНОВАЯ   ",checks," проверок, пройдено ",snappedf(walked,.01),
		" м, подъёмов ",climbed,", спусков ",descended,", цели ",passed,"   ",failed)
	if not failed.is_empty():
		printerr("Остановка ",player.position,"   ",player.cross)
		await _snap("error")
		quit(1)
		return
	scene._exit_clean()

func _resident_list()->void:
	player=scene.player
	smelter=session.d.stations[0]
	await _advance(20)
	stop=scene.route.land.halt
	if not _test(is_instance_valid(stop),"Не подгрузился двор"):return
	eyes.clear()
	for k in H.ROSTER[1]:
		var person=stop.find_child(k,true,false)
		if not _test(person!=null and person.head!=null,"Нет жителя "+k):return
		eyes[k]=person.head
	_ice_mass()

func _ice_mass()->void:
	# В том числе после повторного монтажа из кэша. Считаем объём по
	# проекциям готовых граней на YZ независимо от расчёта при сборке.
	var chips:Array=stop.yard.crust
	var masses:Array=stop.yard.chip_kg
	if not _test(chips.size()==3 and masses.size()==3,"Неверное число сколов"):return
	for i in chips.size():
		if not _test(chips[i].is_visible_in_tree() and masses[i]>.0,"Нет скола "+str(i)):return
		var data:Array=chips[i].mesh.surface_get_arrays(0)
		var v:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
		var indices:PackedInt32Array=data[Mesh.ARRAY_INDEX]
		var volume:=.0
		for j in range(0,indices.size(),3):
			var a:=v[indices[j]]
			var b:=v[indices[j+1]]
			var c:=v[indices[j+2]]
			volume+=(a.x+b.x+c.x)*(b-a).cross(c-a).x/6.
		var kg:=absf(volume)*preload("res://ice/field.gd").DENSITY
		if not _test(is_equal_approx(kg,masses[i]),"Масса не соответствует объёму скола "+str(i)):return

func _test(ok:bool,reason:String)->bool:
	if failed.is_empty():
		checks+=1
		if not ok:_fail(reason)
	return failed.is_empty()

func _to(x:float,z:float,height:float=.0)->void:
	if not failed.is_empty():return
	var previous:float=player.position.y
	var dest:=ORIGIN+Vector3(x,height,z)
	await _walk(dest)
	await _advance(12)
	if not _test(player.is_on_floor() and absf(player.position.y-height)<.08,
			"Высота площадки у "+str(dest)+" равна "+str(player.position.y)):return
	if height>previous+.3:climbed+=1
	if height<previous-.3:descended+=1

func _look(id:String,goal:Vector3=Vector3.ZERO)->void:
	if not failed.is_empty():return
	for j in 4:
		var at:Vector3=eyes[id].global_position if eyes.has(id) else ORIGIN+goal
		await _aim(at)
		await _advance(3)
		if player.cross.is_empty() or player.cross.collider.get_meta("point","")!=id:continue
		if not _test(not scene.prompt().is_empty(),"У "+id+" нет действия"):return
		passed.append(id)
		print("   ",id,"   ",scene.prompt(),"     ",player.position)
		if id in ["bench","foot_b","cook","stacker2"]:await _snap(id)
		return
	_fail("Луч не находит "+id+" из "+str(player.position))

func _tour()->void:
	await _aim(ORIGIN+Vector3(19.2,2.4,-2.16))
	await _snap("arrival")
	await _to(14.86,.132)
	await _to(18.47,.132,.48)
	await _look("egor")
	await _to(18.58,-3.55,.48)
	await _look("bench",Vector3(20.36,1.03,-3.55))
	if not _test(stop.yard.covered(player.position-ORIGIN),"Веранда не укрывает от снега"):return
	# Сохранение на настиле не должно сдвигать человека под ступени.
	var before:Vector3=player.position
	var section:WeakRef=weakref(stop)
	if not _test(scene.save_game() and scene.begin(true),"Возврат на веранду"):return
	await _resident_list()
	if not _test(section.get_ref()==null and player.position.distance_to(before)<.05,"Загрузка на веранде"):return
	await _look("bench",Vector3(20.36,1.03,-3.55))
	await _to(18.59,-7.095,.48)
	await _to(14.88,-7.095)
	await _to(14.88,-5.5)
	await _look("foot_a",Vector3(16.88,.35,-5.5))
	await _to(14.88,-3.55)
	await _look("plank",Vector3(17.18,1.08,-3.55))
	await _to(14.88,-1.6)
	await _look("foot_b",Vector3(16.747,.211,-1.6))
	if not _test(not stop.yard.covered(player.position-ORIGIN),"У опоры крыша выходит на снег"):return
	# Подъём с другого торца, спуск к столовой. Не перепрыгиваем перила.
	await _to(14.96,-7.095)
	await _to(18.67,-7.095,.48)
	await _to(18.67,.88,.48)
	await _to(21.026,.96,.48)
	await _to(21.023,3.54)
	await _to(23.165,3.51)
	await _to(25.15,4.36)
	await _look("cook")
	await _look("sawyer")
	if not _test(stop.yard.covered(player.position-ORIGIN),"Под навесом столовой идёт снег"):return
	await _to(25.72,6.51)
	await _look("trucker")
	await _to(24.332,8.398)
	await _look("stacker2")
	await _to(19.31,8.68)
	await _look("stacker1")
	await _to(19.55,2.14)
	await _to(13.518,2.13)
	await _to(9.,.136)
	if not _test(climbed==2 and descended==2,"Проверить переходы между площадками"):return
	for k in H.ROSTER[1]+H.DEVICES[1]:_test(k in passed,"Пропущен объект "+k)
	_test(session.d.money==.0 and session.d.mined==.0 and session.d.tools==[0],"Прогулка изменила ресурсы")
