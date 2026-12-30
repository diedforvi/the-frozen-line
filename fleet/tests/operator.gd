extends SceneTree
# Вид из рабочей кабины. Сохраняет отдельную тестовую смену и проверяет
# выход после загрузки. Ввод синтезируется только для собственной сцены.
const F=preload("res://fleet/layout.gd")
const S=preload("res://core/session.gd")
const C=preload("res://core/catalog.gd")
const SAVE:="user://fleet_driver_view_test.sav"
const OUTPUT:="/tmp/fg_fleet_drive/"
const SCENARIOS:=[
	["angle",.88,-.09,false],
	["side",1.568,.009,false],
	["right",-1.561,-.119,false],
	["speed",.88,-.09,true],
]
var game
var view:SubViewport
var args:PackedStringArray
var folder:String
var graphical:=false
var checks:=0
var failed:=0
var model
var label:String

func _initialize():
	args=OS.get_cmdline_user_args()
	graphical=DisplayServer.get_name()!="headless"
	if graphical:
		root.unfocusable=true
		root.mouse_passthrough=true
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true)
		if args.has("--offscreen"): process_frame.connect(_render)
		folder=OUTPUT+("before/" if args.has("--before") else "after/")
		DirAccess.make_dir_recursive_absolute(folder)
	call_deferred("_test")

func _render():
	RenderingServer.force_draw(false,1./60.)

func _check(ok:bool,msg:String):
	checks+=1
	if not ok:
		failed+=1
		printerr("Не выполнено | ",label," • ",msg)

func _frames(n:int):
	for i in n:await physics_frame

func _press(action:String):
	var e:=InputEventAction.new()
	e.action=action
	e.pressed=true
	game._input(e)
	e.pressed=false
	game._input(e)

func _snap(name:String):
	if not graphical:return
	var pic:=view.get_texture().get_image()
	_check(pic!=null and not pic.is_empty() and pic.save_png(folder+label+"_"+name+".png")==OK,"кадр "+name)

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
	game.prefs.opts.fov=75.
	game.prefs.opts.vsync=false
	game.configure()
	var types:=[]
	for token in args:
		if token.is_valid_int(): types.append(int(token))
	if types.is_empty():types=[F.LYNX,F.BOREAL,F.VORTEX]
	for id:int in types:
		for spec in SCENARIOS:
			if args.has("--quick") and spec[0] not in ["angle","side"]:continue
			await _stage(id,spec)
	print("МАШИНЫ В РАБОТЕ  ",checks-failed,"/",checks)
	quit(1 if failed>0 else 0)

func _stage(id:int,spec:Array):
	var side:=signf(spec[1])
	label="%d_%s"%[id,spec[0]]
	if not game.begin(false):
		_check(false,"новая партия")
		return
	game.run.d.clock=10.14
	game.run.d.weather=0
	game.run.d.sky_timer=99.
	game.route.air.update_sky(10.14,0)
	var pos:=Vector3(6.654*side,.0,-38.962)
	game.player.warp(pos+Vector3.RIGHT*2.15*side,.0,.0)
	game.route.sync(pos,.2,true)
	var v:=S.device(id,pos,id)
	v.vehicle=true
	game.run.d.vehicles.append(v)
	game.ui.visible=args.has("--ui")
	await _frames(11)
	game.fleet.mount(id)
	_check(game.run.d.riding==id,"посадка")
	model=game.fleet.vehicles[id].model
	await _frames(14)
	if spec[0]=="angle":
		_snap("dashboard")
		game.player.pitch=-.37
		await _frames(3)
		_snap("panel")
	game.player.yaw=spec[1]
	game.player.pitch=spec[2]
	await _frames(7)
	var hit:Dictionary=game.player.probe
	var at_ice:bool=not hit.is_empty() and hit.collider.get_meta("ice_id",-2)==2
	_check(at_ice,"луч попал в лёд третьего вагона")
	if not at_ice:return
	var target:Vector3=hit.position
	if not args.has("--before"):
		_check(model._arm._spread>.15 and is_zero_approx(model._arm._rpm),"предварительное наведение без вращения")
		_check(is_zero_approx(game.run.d.mined) and not model._spray.visible,"прицел не добывает лёд")
	_snap("aim")
	_press("primary")
	if spec[3]:Input.action_press("north")
	var first_mode:=false
	for i in 37:
		if spec[3]:
			# Разгон до установившейся скорости до следующего шага, ввод остаётся
			# внутри процесса Godot. Системные события клавиатуры не отправляются.
			game.fleet.speed=C.VEHICLES[id][3]
		await physics_frame
		if i==1:
			_check(game.fleet.target.distance_to(target)<.042,"цель совпадает с видимым попаданием")
			_check(game.fleet.cooldown>.0,"начало движения")
			_check(game.run.d.mined>.1,"снята положительная масса")
			if not args.has("--before"):
				_check(model._spray.visible and model._spray.global_position.distance_to(target)<.042,"стружка у места выемки")
		if model._arm._spread>.97:first_mode=true
		if i in [3,9,16,24,33]:_snap("cut%02d"%i)
	if spec[3]:Input.action_release("north")
	_check(first_mode,"рабочая головка выдвинута")
	_check(game.player.camera.global_position.distance_to(model.to_global(model.eye()))<.008,"глаза в кабине")
	var total:float=S.weight(v.stock)+game.run.d.melted
	_check(is_equal_approx(total,game.run.d.mined),"масса в кузове и уже растопленная")
	var saved_pos:Vector3=v.pos
	if not game.save_game() or not game.begin(true):
		_check(false,"отдельное сохранение")
		return
	await _frames(14)
	model=game.fleet.vehicles[id].model
	_check(game.run.d.riding==id and model._occupied,"посадка восстановлена")
	_check(game.run.vehicle(id).pos.distance_to(saved_pos)<.01,"позиция машины при загрузке")
	_check(absf(game.player.yaw-spec[1])<.001 and absf(game.player.pitch-spec[2])<.001,"ориентация в кабине")
	_check(is_equal_approx(S.weight(game.run.vehicle(id).stock)+game.run.d.melted,total),"загрузка без дублирования")
	_check(is_zero_approx(model._arm._rpm) and not model._spray.visible and is_equal_approx(game.run.d.mined,total),"нет резания после загрузки")
	if model._arm._spread>.001:
		var ray:Dictionary=game.player.probe
		_check(not ray.is_empty() and ray.collider.has_meta("ice_id"),"наведение после загрузки только по льду")
	_press("interact")
	await _frames(14)
	_check(game.run.d.riding==-1 and game.player.is_on_floor(),"выход на снег")
	_check(game.player.collision_layer==4 and not model._occupied,"коллизия и руки игрока")
	print(label," • цель ",target," • масса ",total," • ",checks-failed,"/",checks)
