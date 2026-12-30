extends "res://tests/field_door.gd"
## Разбор входа с частично прорубленным центром. Воспроизведение позиции
## из повторного полевого теста на отдельной копии сохранения после скребка.
const SOURCE="res://.cache/preserved/playtest_Nj_purchase.sav"
const SLOT="user://shoulder_diagnostic.sav"
var before:=false
var contacts:=[]
var strikes:=0

func go() -> void:
	graphical=DisplayServer.get_name()!="headless"
	before="before" in OS.get_cmdline_user_args()
	folder="res://.cache/shoulder_"+("before/" if before else "after/")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	scene=load("res://main.tscn").instantiate()
	scene.test_mode=true
	root.add_child(scene)
	scene.set_process_input(false)
	scene.run.save_path=SOURCE if FileAccess.file_exists(SOURCE) else "user://field_early.sav"
	if not scene.begin(true) or scene.run.d.tool!=1:
		printerr("Требуется полевой тест с первым скребком")
		quit(2)
		return
	session=scene.run
	session.save_path=SLOT
	player=scene.player
	smelter=session.d.stations[0]
	started=Time.get_ticks_msec()
	await _advance(20)
	await _tour()
	_release()
	if not failed.is_empty():
		await _snap("error")
		printerr(failed)
	_flush()
	print("Итог ",_now(),"  ",failed)
	scene._exit_clean()
	if not failed.is_empty():quit(2)

func _tour():
	await _walk(STAND)
	if not session.d.cars[0].get("open",false):
		await _scrape(L.HANDLE)
		await _use("handle",L.HANDLE,"door","open")
	await _aim(Vector3(1.63,1.58,5.81))
	await _advance(20)
	await _photo("blocked")
	if scene.route.ramp_blocked(0): await _steps()
	if not failed.is_empty(): return
	await _walk(STAND)
	await _aim(Vector3(1.78,1.12,5.8))
	await _advance(48)
	await _photo("deployed")
	if scene.route.ramp_blocked(0):
		_fail("Трап остался сложен")
		return
	for height in [.8,1.31,1.85,2.38,2.87]:
		await _scrape(Vector3(1.82,height,5.8))
	if not failed.is_empty(): return
	await _aim(Vector3(1.6,1.9,5.8))
	await _advance(28)
	await _photo("try_enter")
	Input.action_press("north")
	var close:=0.
	for tick in 42:
		await _advance()
		for j in player.get_slide_collision_count():
			var hit=player.get_slide_collision(j)
			var body=hit.get_collider()
			if not body.has_meta("ice_id"): continue
			var p:Vector3=hit.get_position()
			var center:=Vector3(player.position.x,clampf(p.y,player.position.y+.322,player.position.y+1.462),player.position.z)
			if not contacts.has(p.snapped(Vector3.ONE*.025)):
				print("Лёд ",p,"  нормаль ",hit.get_normal(),"  до оси капсулы ",p.distance_to(center),"  слой ",body.collision_layer)
				contacts.append(p.snapped(Vector3.ONE*.025))
			else: continue
			var shape=body.get_child(1).shape
			var mesh=body.get_child(0).mesh
			if tick>=0:
				var minimum:=INF
				var p0:Vector3=body.to_local(p)
				var visual=mesh.get_faces()
				var faces=shape.get_faces()
				print("Поверхность ",visual.size()/3," физика ",faces.size()/3," идентичны ",faces==visual)
				for k in range(0,visual.size(),3):
					var pt:=Geometry3D.get_closest_point_to_segment(p0,visual[k],visual[k+1])
					var norm:Vector3=(visual[k+1]-visual[k]).cross(visual[k+2]-visual[k]).normalized()
					var projected:Vector3=p0-norm*norm.dot(p0-visual[k])
					if Geometry3D.ray_intersects_triangle(projected-norm*.02,norm,visual[k],visual[k+1],visual[k+2])!=null:pt=projected
					minimum=minf(minimum,pt.distance_to(p0))
				print("Отступ ",minimum)
				close=maxf(close,minimum)
	_release()
	await _advance(8)
	print("Расстояние от контакта до визуального треугольника, м ",close)
	await _photo("on_ramp")
	if player.position.x<1.6 or contacts.is_empty() or close>.016: _fail("Не удалось воспроизвести столкновение с видимой кромкой")
	if failed.is_empty() and not before: await _repair()

func _reload_here() -> void:
	var old:=_now()
	if not scene.save_game() or not scene.begin(true):
		_fail("Не удалось загрузить проверку прохода")
		return
	session=scene.run
	session.save_path=SLOT
	player=scene.player
	smelter=session.d.stations[0]
	_check_restored(old)
	await _advance(20)

func _repair():
	if player.doorway.point==Vector3.ZERO:
		_fail("На трапе нет метки")
		return
	var edge:Vector3=player.doorway.point
	print("Первая метка ",edge," ",player.doorway.description)
	await _reload_here()
	if player.doorway.point==Vector3.ZERO or scene.route.ramp_blocked(0):
		_fail("Метка пропала после загрузки на трапе")
		return
	await _photo("reload")
	if not player.camera.is_position_in_frustum(player.doorway.point):
		await _walk(STAND)
	for j in 12:
		if not failed.is_empty():return
		if player.doorway.point==Vector3.ZERO:break
		if S.weight(session.d.bag)>=session.value("bag")-EPS:
			await _deliver(10000)
			await _walk(STAND)
		var aim:Vector3=player.doorway.point
		await _aim(aim)
		await _advance(8)
		if not player.doorway.locked and (player.cross.is_empty() or not player.cross.collider.has_meta("ice_id")):
			_fail("Нельзя навестись на кромку "+str(aim))
			return
		var amount:float=session.d.mined
		var what:String=scene.prompt()
		print("Кромка ",j," ",aim," ",what)
		await _photo("aim_%02d"%j)
		_press("secondary" if what.contains("вертикали") else "primary")
		strikes+=1
		while (player.miner.windup>=0. or player.miner.rest>0.) and failed.is_empty():await _advance()
		await _advance(10)
		if session.d.mined<=amount+EPS:
			_fail("Проход по метке не изменился")
			return
		if scene.route.ramp_blocked(0):
			_fail("Сам трап закрылся после снятия верхнего льда")
			return
	await _aim(Vector3(1.6,1.9,5.8))
	await _advance(12)
	await _photo("expanded")
	if player.doorway.point!=Vector3.ZERO:
		_fail("Подсказка не исчезла после ручной расчистки")
		return
	await _walk(Vector3(0.,0.,5.8))
	if not failed.is_empty():return
	await _photo("inside")
	await _walk(STAND)
	await _aim(Vector3(1.6,1.9,5.8))
	await _reload_here()
	await _photo("expanded_reload")
	if player.doorway.point!=Vector3.ZERO or scene.route.ramp_blocked(0):
		_fail("Загруженный проём перестал быть свободным")
		return
	await _walk(Vector3(0.,0.,5.8))
	await _walk(STAND)
	print("Снято выступов ",strikes,". Вход и выход после загрузки ",failed)

