extends SceneTree
# Реальные лучи прицела, команда E, физическое перемещение, новое создание мира.
# Стенд ускоряет только добычу и подход к нужному номеру. Масса снятой оболочки
# поступает во внешнюю мерную ёмкость, не связанную с рюкзаком или экономикой.
const L=preload("res://train/layout.gd")
const C=preload("res://core/catalog.gd")
const S=preload("res://core/session.gd")
const STAGES:=[0,1,2,5,3,4,6,499]
const FOLDER:="/tmp/fg_train_restore/game/"
const SAVE:="user://train_restore_qa.sav"
var game
var view:SubViewport
var checks:=0
var failed:=0
var graphical:=false
var current:=0
var collector:=S.empty()

func _initialize():
	graphical=DisplayServer.get_name()!="headless"
	if graphical:
		root.unfocusable=true
		root.mouse_passthrough=true
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true)
		DirAccess.make_dir_recursive_absolute(FOLDER)
	call_deferred("_test")

func _check(ok:bool,label:String):
	checks+=1
	if not ok:
		failed+=1
		printerr("Не пройдено | № %03d • "%(current+1),label," • позиция ",game.player.position)

func _frames(n:int):
	for j in n:
		await physics_frame

func _aim(target:Vector3):
	var toward:Vector3=(target-game.player.camera.global_position).normalized()
	game.player.yaw=atan2(-toward.x,-toward.z)
	game.player.pitch=asin(toward.y)
	game.player.rotation.y=game.player.yaw
	game.player.camera.rotation.x=game.player.pitch
	await _frames(3)

func _use(action:String):
	var h:Dictionary=game.player.cross
	var tag:String=h.collider.get_meta("action","") if not h.is_empty() else ""
	_check(tag==action and h.collider.get_meta("car_id",-1)==current,"прицел видит "+action)
	if tag!=action:return
	var e:=InputEventAction.new()
	e.action="interact"
	e.pressed=true
	game._input(e)
	e.pressed=false
	game._input(e)

func _gear(car,switched:bool,powered:bool):
	var data:Dictionary=game.run.d.cars[current]
	_check(data.get("switched",false)==switched and data.get("powered",false)==powered,"сигнал и питание в партии")
	_check(car._powered==powered and car._switched==switched,"состояние модели")
	_check(car._fixtures.back().visible==powered and car._fixtures.front().visible==powered,"свет над трапом и в салоне")
	_check(car._breaker_lever.rotation.x*(-1. if switched else 1.)>.767,"положение рубильника")
	var params:Vector4=car._motor.get_instance_shader_parameter(&"machinery")
	_check(params.x==float(powered) and absf(params.w)>1.,"управление механизмом")
	_check(not car._ramp_blocked and car._step.visible and car._ramp.collision_layer==1,"ступени не изменились")
	if car.kind==L.ENGINE:
		_check(car._headlights.visible==powered,"состояние фар")

func _photo(label:String,car):
	if not graphical:return
	game.ui.visible=false
	game.player.hands.show_hands(false)
	var target:=Vector3(-.26,2.079,4.213 if car.kind==L.TANK else -.848)
	await _aim(car.to_global(target))
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var pic:=view.get_texture().get_image()
	_check(pic.save_png(FOLDER+"%d_%s.png"%[car.kind,label])==OK,"снимок "+label)
	await _aim(car.breaker_pos())

func _test():
	game=load("res://main.tscn").instantiate()
	game.test_mode=true
	if graphical:
		view=SubViewport.new()
		view.size=Vector2i(1280,800)
		view.world_3d=World3D.new()
		view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
		root.add_child(view)
		view.add_child(game)
	else:
		root.add_child(game)
	game.run.save_path=SAVE
	game.prefs.opts.autosave=false
	game.prefs.opts.motion=false
	game.prefs.opts.quality=1 if graphical else 0
	game.prefs.opts.scale=1.
	game.prefs.opts.fov=73.
	game.prefs.opts.vsync=false
	game.configure()
	if not game.begin(false):
		quit(2)
		return
	game.run.d.clock=18.82
	game.run.d.weather=1
	game.run.d.sky_timer=1000.
	for k in 8:
		current=STAGES[k]
		var car_id:=current
		var base:=Vector3(0.,0.,-C.STEP*current)
		var full:=k%2==1
		# В первый момент поле гарантированно загружено с нужной детализацией.
		var start:=base+Vector3(4.2,.04,L.DOOR.z)
		game.route.sync(start,.016,true)
		game.player.warp(start,PI*.5,.0)
		await _frames(9)
		var field=game.route.field_for_worker(current)
		var car=game.route.cars[current]
		_check(car.details and car.kind==k and field!=null,"правильная секция вблизи")
		var before:float=field.remaining_kg()
		var p:=base+(Vector3(0.,2.8,.0) if full else Vector3(2.27,1.67,5.84))
		var size:=Vector3.ONE*22. if full else Vector3(3.21,3.8,1.68)
		var amount:float=game.route.mine(current,p,size,1.e8,"bot")
		collector[C.sort_id(current)]+=amount
		_check(amount>.0 and is_equal_approx(before-field.remaining_kg(),amount),"извлечена точная масса")
		_check(field.is_clear()==full,"вид расчистки")
		for i in 300:
			await physics_frame
			if not field.is_rebuilding():break
		await _frames(6)
		await _aim(car.handle_pos())
		_use("door")
		await _frames(44)
		_gear(car,false,full)
		await _aim(base+Vector3(.0,1.67,L.DOOR.z))
		game.player.gamepad_walk=Vector2(0.,-1.)
		for i in 105:
			await physics_frame
			if game.player.position.x<.32:break
		game.player.gamepad_walk=Vector2.ZERO
		await _frames(14)
		_check(absf(game.player.position.x)<.52 and absf(game.player.position.y-.9)<.048,"подъём без прыжка")
		await _aim(car.breaker_pos())
		await _photo("before",car)
		var count:int=game.run.d.lit
		var reward:int=game.run.d.crystals
		var mass:float=game.run.d.mined
		_use("breaker")
		await _frames(25)
		_gear(car,true,true)
		await _photo("lit",car)
		_check(game.run.d.lit==count+(0 if full else 1),"учёт включённых вагонов")
		_check(game.run.d.crystals==reward+1,"первая связь")
		_use("breaker")
		await _frames(3)
		_check(game.run.d.crystals==reward+1 and game.run.d.mined==mass,"нет повторной награды или снятия льда")
		if not game.save_game() or not game.begin(true):
			printerr("Ошибка отдельного сохранения ",SAVE)
			quit(2)
			return
		var fresh=game.route.cars[car_id]
		_check(fresh!=car and fresh.details and fresh._switch_motion==null,"модель загружена заново")
		await _frames(12)
		_gear(fresh,true,true)
		_check(game.player.cross.get("collider") and game.player.cross.collider.get_meta("action","")=="breaker","сохранение прицела над щитком")
		_check(is_equal_approx(S.weight(collector),game.run.d.mined),"полный баланс стенда после загрузки")
		_check(game.run.d.crystals==reward+1 and game.run.d.started.has(k),"состояние службы после загрузки")
		await _photo("reload",fresh)
		# Переводим тот же вагон на дальнюю модель, затем возвращаемся.
		var distant:=base+Vector3(7.,.02,-80. if current<495 else 80.)
		game.player.warp(distant,.0,.0)
		game.route.sync(distant,.016,true)
		var lod=game.route.cars[current]
		var state:Vector4=lod._coach.get_instance_shader_parameter(&"machinery")
		_check(not lod.details and state.x==1. and state.y==1.,"свет в окнах дальней секции")
		var inside:=base+Vector3(.117,.919,5.807)
		game.player.warp(inside,.0,.0)
		game.route.sync(inside,.016,true)
		await _frames(7)
		var loaded=game.route.cars[current]
		if loaded.details:
			_gear(loaded,true,true)
		_check(loaded.details and loaded.state.get("open",false),"возврат к детальной модели")
		print("№ %03d  "%(car_id+1),L.SIGNS[k],"  ",checks-failed,"/",checks)
	_check(game.run.d.lit==8 and game.run.d.started.size()==8,"учтены все типы")
	print("ВОССТАНОВЛЕНИЕ В ИГРЕ  ",checks-failed,"/",checks)
	quit(1 if failed>0 else 0)
