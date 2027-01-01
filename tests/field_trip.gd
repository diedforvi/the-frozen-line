extends SceneTree
## Натурный замер начальных покупок. Время физики штатное, вся добыча через
## контроллер персонажа. Курсор ОС не трогаем. После -- задайте номер покупки.
const C=preload("res://core/catalog.gd")
const S=preload("res://core/session.gd")
const SAVE="user://field_trip.sav"
const EPS=.0001

var scene
var session
var player
var smelter:Dictionary
var frames:=0
var walked:=0.
var clicks:=0
var skipped:=0
var waited:=0.
var travel:=0.
var aiming:=0.
var started:=0
var steps:Array=[]
var deliveries:Array=[]
var failed:=""
var folder:=""
var graphical:=true
var goal:=1
var targets:Array[Vector3]=[]
var last_target:=Vector3(2.,1.8,8.85)

func _initialize() -> void:
	if DisplayServer.get_name()!="headless":
		root.unfocusable=true
		root.mouse_passthrough=true
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true)
	call_deferred("go")

func go() -> void:
	var args:=OS.get_cmdline_user_args()
	if not args.is_empty(): goal=clampi(int(args[0]),1,4)
	graphical=DisplayServer.get_name()!="headless"
	folder="user://field_trip_%s/" % Time.get_datetime_string_from_system(true).replace(":","-")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	print("Данные ",ProjectSettings.globalize_path(folder))
	scene=load("res://main.tscn").instantiate()
	scene.test_mode=true
	root.add_child(scene)
	# Не подмешиваем случайные движения физической мыши в действия сценария.
	# События сценария по-прежнему проходят через scene._input и игрока.
	scene.set_process_input(false)
	scene.begin(false)
	scene.run.save_path=SAVE
	session=scene.run
	player=scene.player
	smelter=session.d.stations[0]
	started=Time.get_ticks_msec()
	await _advance(20)
	await _snap("00_start")
	print("Старт ",player.position,"  прицел ",player.probe)
	await _advance(60)
	for next in range(1,goal+1):
		if not failed.is_empty(): break
		await _stage(next)
		if next<goal and failed.is_empty() and not scene.save_game():
			_fail("Не удалось записать промежуточную покупку")
	_release()
	if failed.is_empty():
		var final:=_now()
		if not scene.save_game() or not scene.begin(true):
			_fail("Тестовое сохранение не открылось")
		else:
			session=scene.run
			player=scene.player
			smelter=session.d.stations[0]
			_check_restored(final)
			await _advance(22)
			await _snap("99_reload")
	if not failed.is_empty():
		await _snap("error")
		printerr(failed)
	_flush()
	print("Итог ",_now(),"  ",failed)
	quit(0 if failed.is_empty() else 2)

func _check_restored(before:Dictionary) -> void:
	var after:=_now()
	for key in ["hits","trips","mined","sold","money","tool","bag","stock","water"]:
		if absf(float(after[key])-before[key])>.001:
			_fail("После загрузки изменился показатель "+key)

func _now() -> Dictionary:
	return {
		"seconds":(Time.get_ticks_msec()-started)*.001,"elapsed":session.d.elapsed,
		"frames":frames,"metres":walked,"clicks":clicks,"skipped":skipped,"wait":waited,
		"travel":travel,"aiming":aiming,"auto_kg":session.d.auto_kg,
		"hits":session.d.hits,"mined":session.d.mined,"sold":session.d.sold,"earned":session.d.earned,
		"money":session.d.money,"tool":session.d.tool,"trips":session.d.trips,
		"bag":S.weight(session.d.bag),"stock":S.weight(smelter.stock),"water":smelter.water,
		"capacity":session.value("bag"),"player":player.position
	}

func _flush() -> void:
	var log:=FileAccess.open(folder+"results.json",FileAccess.WRITE)
	log.store_string(JSON.stringify({"version":Engine.get_version_info().string,"graphical":graphical,
		"hz":Engine.physics_ticks_per_second,"scale":Engine.time_scale,"goal":goal,
		"steps":steps,"deliveries":deliveries,"now":_now(),"error":failed},"\t"))
	log.close()

func _fail(reason:String) -> void:
	if failed.is_empty():
		failed=reason
		_release()
		if session!=null and player!=null and smelter.has("stock") and not folder.is_empty():_flush()
		else:printerr(reason)

func _advance(n:int=1) -> void:
	for i in range(n):
		if not failed.is_empty(): return
		var previous:Vector3=player.position
		await physics_frame
		frames+=1
		var distance:=previous.distance_to(player.position)
		walked+=distance
		if distance>.5: _fail("Резкий скачок позиции")
		if Time.get_ticks_msec()-started>(180 if goal==9 else 45)*60*1000: _fail("Превышено время замера")

func _snap(label:String) -> void:
	if not graphical: return
	await RenderingServer.frame_post_draw
	var pic:=root.get_texture().get_image()
	if pic.save_png(folder+label+".png")!=OK: _fail("Не удалось записать снимок "+label)

func _press(name:String) -> void:
	var e:=InputEventAction.new()
	e.action=name
	e.pressed=true
	scene._input(e)
	e.pressed=false
	scene._input(e)

func _release() -> void:
	for name in ["north","sprint"]: Input.action_release(name)

func _pan(target:Vector3) -> bool:
	var ray:Vector3=(target-player.camera.global_position).normalized()
	var gap:=Vector2(wrapf(atan2(-ray.x,-ray.z)-player.yaw,-PI,PI),asin(ray.y)-player.pitch)
	var step:=gap.limit_length(5.1/Engine.physics_ticks_per_second)
	var e:=InputEventMouseMotion.new()
	e.relative=Vector2(-step.x,step.y*(1. if scene.prefs.opts.inverse else -1.))/(scene.prefs.opts.sensitivity*.011)
	e.screen_relative=e.relative
	scene._input(e)
	return gap.length()<=5.1/Engine.physics_ticks_per_second

func _aim(target:Vector3) -> void:
	var before:float=session.d.elapsed
	for i in range(100):
		if not failed.is_empty(): return
		var ready:=_pan(target)
		await _advance()
		if ready:
			aiming+=session.d.elapsed-before
			return
	_fail("Прицел не доходит до цели %s" % target)

func _walk(point:Vector3) -> void:
	var start:=frames
	var before:float=session.d.elapsed
	var max_ticks:=300+ceili(point.distance_to(player.position)*15.)
	var check:Vector3=player.position
	var check_time:=frames
	var contacts:={}
	while failed.is_empty():
		var offset:Vector3=point-player.position
		offset.y=0.
		var gap:=offset.length()
		if gap<.37: break
		if frames-check_time>60 and gap>3. and player.position.x>3.:
			if player.position.distance_to(check)<.20:
				# На старой схеме коллизий посылка могла появиться прямо на пути.
				# Обычный обход в сторону от вагона, без подбора и получения награды.
				print("Обход ",player.position,"  страница ",scene.ui.page)
				_release()
				await _aim(player.camera.global_position+Vector3.RIGHT*2.)
				Input.action_press("north")
				await _advance(20)
				_release()
				await _advance(6)
			check=player.position
			check_time=frames
		if frames-start>max_ticks:
			for i in range(player.get_slide_collision_count()):
				var c:KinematicCollision3D=player.get_slide_collision(i)
				print("Контакт ",c.get_position()," нормаль ",c.get_normal()," лёд ",
					c.get_collider().get_meta("ice_id",-1)," узел ",c.get_collider().get_path())
			_fail("Маршрут заблокирован между %s и %s" % [player.position,point])
			return
		var facing:=_pan(player.camera.global_position+offset.normalized()*3.5+Vector3.DOWN*.3)
		if facing:
			Input.action_press("north")
			if gap>1.8: Input.action_press("sprint")
			else: Input.action_release("sprint")
		else: _release()
		await _advance()
		if point.x<1. and player.is_on_wall() and contacts.size()<5:
			for j in player.get_slide_collision_count():
				var hit:KinematicCollision3D=player.get_slide_collision(j)
				if not hit.get_collider().has_meta("ice_id"): continue
				var key:=hit.get_position().snapped(Vector3.ONE*.05)
				if not contacts.has(key):
					print("Контакт со льдом ",hit.get_position()," нормаль ",hit.get_normal())
					contacts[key]=true
	_release()
	await _advance(9)
	travel+=session.d.elapsed-before

func _strip(tool:int) -> void:
	# Маршрут вдоль правой стенки. Каждый образец проверяется через реальный
	# прицел, без чтения содержимого вокселей и внутренних целей роботов.
	var spacing:float=[.52,1.04,1.33,1.13][tool]
	var rows:Array=[
		[.34,.83,1.32,1.81,2.30,2.79,3.28,3.74],
		[.42,1.08,1.74,2.40,3.06,3.72],
		[.52,1.34,2.16,2.98,3.80],
		[.63,1.70,2.77,3.84]
	][tool]
	targets.clear()
	if tool==0: targets.append(Vector3(2.,1.86,5.84))
	var z:=last_target.z-spacing*.65 if tool>0 else 8.86
	for col in range(115):
		for ix in range(rows.size()):
			var idx:int=rows.size()-1-ix if col%2 else ix
			targets.append(Vector3(2.03,rows[idx],z))
		z-=spacing

func _mine(stop_at_pickup:bool=false,one_hit:bool=false) -> void:
	var before:int=session.d.hits
	while S.weight(session.d.bag)<session.value("bag")-EPS and failed.is_empty():
		if stop_at_pickup and S.weight(session.d.swift.stock)>EPS: return
		if one_hit and session.d.hits>before: return
		if targets.is_empty():
			_fail("Закончилось место вдоль пути для выбранного маршрута")
			return
		var target:Vector3=targets.pop_front()
		if session.d.hits>0 and (absf(target.z-player.position.z)>.94 or absf(player.position.x)>3.9):
			await _walk(Vector3(3.49*signf(target.x),0.,target.z-.27))
		await _aim(target)
		if not failed.is_empty(): return
		var ray:Dictionary=player.look_ray(C.TOOLS[session.d.tool][3])
		if ray.is_empty() or not ray.collider.has_meta("ice_id"):
			skipped+=1
			continue
		while player.miner.rest>0. and failed.is_empty(): await _advance()
		await _advance(7)
		var total:int=session.d.hits
		_press("primary")
		clicks+=1
		while player.miner.windup>=0. and failed.is_empty(): await _advance()
		if total==0 or clicks%25==0:
			print("Удар ",clicks,"  цель ",target,"  прицел ",ray.position,"  кг ",session.d.mined)
		if session.d.hits>total:
			last_target=target
			if session.d.hits==1:
				await _advance(3)
				await _snap("01_first_hit")
		if clicks>=12 and session.d.hits==0:
			_fail("Нет добычи после 12 попаданий по видимому льду")

func _deliver(price:int) -> void:
	var first:bool=session.d.trips==0
	var kg:=S.weight(session.d.bag)
	if first: await _snap("02_bag")
	await _walk(smelter.pos+Vector3(-.84,0.,-2.45))
	await _aim(smelter.pos+Vector3.UP*1.35)
	await _advance(15)
	if not failed.is_empty(): return
	if player.cross.is_empty() or player.cross.collider.get_meta("action","")!="works":
		_fail("Плавильня не под прицелом %s" % player.cross)
		return
	if first: await _snap("03_unload")
	_press("interact")
	await _advance(10)
	if S.weight(session.d.bag)>.001 or scene.ui.page!="":
		_fail("Плавильня не приняла рюкзак")
		return
	if first: await _snap("04_melting")
	# На первом инструменте следуем подсказкам. Позже плавка идёт, пока
	# игрок добывает новый рюкзак. Ещё раз жмём E перед походом в магазин.
	var before:float=session.d.elapsed
	var pending:float=smelter.bill
	for kind in range(smelter.stock.size()): pending+=smelter.stock[kind]*C.PRICE[kind]
	if session.d.tool==0 or session.d.money+pending+EPS>=price:
		while S.weight(smelter.stock)>EPS and failed.is_empty():
			await _advance()
			if session.d.elapsed-before>12.: _fail("Остановилась плавка")
		await _advance(18)
		if smelter.bill>0.:
			_press("interact")
			await _advance(13)
		waited+=session.d.elapsed-before
		if first or session.d.trips==6: await _snap("05_paid_%d" % session.d.trips)
	if absf(session.d.mined-session.d.sold-S.weight(smelter.stock)-smelter.water-S.weight(session.d.bag))>.001:
		_fail("Нарушен баланс массы")
	if session.d.auto_kg>0. or absf(session.d.manual-session.d.mined)>.001:
		_fail("Добыча шла не только вручную")
	var data:=_now()
	data["batch"]=kg
	data["last"]=last_target
	deliveries.append(data)
	print("Рейс %d · %.1f с · %.2f кг · %.2f ₽ · рама %.0f кг · %d попаданий · %.1f м" % [
		data.trips,data.seconds,kg,data.money,data.capacity,data.hits,data.metres])
	_flush()

func _stage(next:int) -> void:
	var price:int=C.TOOLS[next][1]
	var before:=_now()
	if next==1:
		for key in ["seconds","elapsed","frames"]: before[key]=0.
	_strip(session.d.tool)
	while session.d.money+EPS<price and failed.is_empty():
		await _mine()
		if not failed.is_empty(): return
		await _deliver(price)
	if not failed.is_empty(): return
	_press("store")
	await _advance(60)
	if scene.ui.page!="tools" or scene.ui.selected!=next:
		_fail("Магазин не открыл нужный инструмент")
		return
	await _snap("10_%d_shop" % next)
	await _advance(120)
	var funds:float=session.d.money
	if graphical:
		var found:=false
		for button in scene.ui.buttons:
			if button[1]=="equip" and button[2]==next: found=true
		if not found:
			_fail("В магазине не видна кнопка покупки")
			return
	scene.ui._action("equip",next)
	if session.d.tool!=next or scene.ui.page!="" or absf(session.d.money-funds+price)>.001:
		_fail("Не удалось купить "+C.TOOLS[next][0])
		return
	await _advance(25)
	var after:=_now()
	var result:={"name":C.TOOLS[next][0],"price":price,"balance":session.d.money,"player":player.position}
	for key in ["seconds","elapsed","frames","metres","clicks","hits","skipped","wait","travel","aiming","mined","sold","earned","trips"]:
		result[key]=after[key]-before[key]
	steps.append(result)
	print("КУПЛЕНО ",result)
	await _snap("11_%d_purchased" % next)
	_flush()

# Общее действие у аварийного щитка в измерениях добычи. Пропуск
# не нажимает за игрока, поэтому удерживаем назначенное действие.
func _hold_action(action:String,down:bool)->void:
	var e:=InputEventAction.new()
	e.action=action
	e.pressed=down
	scene._input(e)

func _take_lever()->void:
	if not scene.get("chapter") or not scene.chapter.cinematic:return
	_hold_action("jump",true)
	await _advance(36)
	_hold_action("jump",false)
	_hold_action("interact",true)
	await _advance(108)
	_hold_action("interact",false)
	if scene.chapter.cinematic or not session.d.chapter.panel:_fail("Не замкнут аварийный рубильник")

