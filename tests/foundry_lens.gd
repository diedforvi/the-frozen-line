extends SceneTree
## Съёмка одной установки в игровой сцене. Исходные кадры снимаются
## до замены корпуса, остальные с тех же точек уже после покупок.
const SAVE := "user://foundry_lens.sav"
const PICTURES := "res://docs/screenshots/foundry/"
const LOGS := "res://docs/measurements/foundry/"
const HOME := Vector3(6.7,.0,10.4)
const FRONT := Vector3(-1.90,1.619,-3.87)
const OTHER := Vector3(2.51,1.619,-3.56)
const BACK := Vector3(-2.48,1.619,3.89)
const AIM := Vector3(.0,1.59,.0)
const HOUR := 9.2
const FOV := 58.
var game
var run
var view:SubViewport
var camera:Camera3D
var model
var opts:PackedStringArray
var folder := "/tmp/fg_foundry/"
var log_folder := "/tmp/fg_foundry/"
var notes := PackedStringArray()
var failed := 0
var shots := 0
var weather := 0

func _initialize():
	if DisplayServer.get_name()=="headless":
		printerr("Требуется графический рендерер")
		quit(2)
		return
	root.unfocusable = true
	root.mouse_passthrough = true
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true)
	opts = OS.get_cmdline_user_args()
	if "--offscreen" in opts: process_frame.connect(_render)
	call_deferred("_test")

func _render():
	RenderingServer.force_draw(false,1./60.)

func _report(line:String):
	print(line)
	notes.append(line)

func _ok(yes:bool,note:String) -> bool:
	if not yes:
		failed+=1
		_report("Ошибка · "+note)
	return yes

func _frames(n:int):
	for f in n: await physics_frame

func _sample(ice:float):
	var s:Dictionary = run.station(0)
	var load_kg:float = maxf(run.value("tank")*ice-run.weight(s.stock),.0)
	s.stock[0] += load_kg
	run.charge(0,load_kg,"machine")

func _angle(local_eye:Vector3,target:Vector3,fov:float,hour:float):
	run.d.clock = hour
	run.d.weather = weather
	game.route.air.update_sky(hour,weather)
	var vec := (target-local_eye).normalized()
	game.player.warp(HOME+local_eye-Vector3.UP*1.619,atan2(-vec.x,-vec.z),asin(vec.y))
	camera.fov = fov
	game.player.hands.show_hands(false)
	game.ui.visible = false

func _snap(name:String,eye:=FRONT,aim:=AIM,fov:=FOV,hour:=HOUR):
	_angle(eye,aim,fov,hour)
	await _frames(8)
	await RenderingServer.frame_post_draw
	var frame := view.get_texture().get_image()
	var s:Dictionary = run.station(0)
	_ok(frame and not frame.is_empty() and frame.get_size()==Vector2i(1280,800) and frame.save_png(folder+name+".png")==OK,"фото "+name)
	_report("%s   камера %s   цель %s   угол %.1f°   %.2f ч   габарит %s   лёд %.2f кг   вода %.2f л   работа %s   уровни %s   кристалл %s   каскад %d   погода %d"%[
		name,camera.global_position,HOME+aim,fov,hour,model.size_box(),run.weight(s.stock),s.water,s.busy,model._foundry_levels,model._crystal,model._mod_levels.x,weather])
	shots+=1

func _pace(name:String):
	await _frames(30)
	var ms := PackedFloat64Array()
	var draws := PackedInt32Array()
	var triangles := PackedInt32Array()
	var last := Time.get_ticks_usec()
	for i in 121:
		await process_frame
		var now := Time.get_ticks_usec()
		if i>0:
			ms.append(float(now-last)*.001)
			draws.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
			triangles.append(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
		last = now
	ms.sort()
	draws.sort()
	triangles.sort()
	_report("Замер 120 кадров · %s · медиана %.2f мс   p95 %.2f мс   p99 %.2f мс   максимум %.2f мс   %d вызовов   %d примитивов"%[
		name,ms[60],ms[114],ms[118],ms[-1],draws[60],triangles[60]])

func _series():
	await _snap("01_first")
	await _snap("01_first_side",OTHER)
	await _snap("01_first_rear",BACK)
	_sample(.83)
	await _frames(21)
	await _snap("01_first_active")
	await _pace("самодельная, в работе")
	await _snap("01_evening",FRONT,AIM,FOV,20.56)
	await _snap("01_evening_detail",Vector3(-1.44,1.619,-2.62),Vector3(-.204,.912,-.084),52.,20.56)
	await _snap("01_hearth",Vector3(-1.44,1.619,-2.62),Vector3(-.204,.912,-.084),49.)
	_finance()
	_buy("melt")
	await _snap("02_oven")
	_buy("tank")
	_buy("melt")
	_sample(.853)
	await _snap("03_boiler")
	_buy("yield")
	_buy("melt")
	_buy("tank")
	_sample(.886)
	await _frames(175)
	await _snap("04_gauge")
	await _snap("04_gauge_detail",Vector3(-1.926,1.619,-2.151),Vector3(-.212,1.19,-.024),54.)
	for key in ["tank","melt","yield","yield","tank"]: _buy(key)
	_sample(.91)
	await _frames(71)
	await _snap("05_shop")
	await _snap("05_shop_back",BACK,Vector3(.0,1.331,.0),44.)
	for key in ["melt","tank","melt","yield","tank"]: _buy(key)
	_ok(run.prototype("filter"),"кристаллический фильтр")
	_sample(.94)
	await _snap("06_works")
	_buy("auto")
	await _frames(21)
	await _snap("06_pump",Vector3(-2.01,1.619,2.973),Vector3(-.173,1.172,.028),48.)
	await _snap("06_pump_detail",Vector3(-2.574,1.619,1.995),Vector3(-.31,1.093,.439),54.)
	await _snap("06_vessels",Vector3(1.05,1.619,-2.76),Vector3(.256,.904,-.238),47.)
	for key in ["transfer","line"]: _buy(key)
	_ok(run.prototype("dispatch"),"диспетчер")
	_ok(run.invest("line_buffer"),"контейнерный стеллаж")
	var logic=game.logistics
	if not _ok(logic.build(1,Vector3(10.18,.0,16.98)),"контейнер"): return
	var container:Dictionary=run.d.stations.back()
	if not _ok(logic.link(container.id,0),"входящая лента"): return
	container.stock[3]+=1700.
	run.charge(3,1700.,"machine")
	_ok(run.invest("line_furnace"),"второй котёл")
	await _frames(21)
	await _snap("07_tandem")
	_ok(run.invest("line_furnace"),"третий котёл")
	await _frames(19)
	await _snap("08_cascade")
	await _pace("комплект, три котла, стеллаж и лента")
	await _snap("08_side",OTHER)
	await _snap("08_line",Vector3(-3.29,1.619,4.76),Vector3(.51,1.722,.226),48.)
	await _snap("08_joint",Vector3(3.767,1.619,1.61),Vector3(.653,1.132,.689),49.)
	await _snap("08_inlet",Vector3(-2.064,1.619,-2.61),Vector3(-.096,1.098,-.107),52.)
	await _snap("08_evening",FRONT,AIM,FOV,20.56)
	game.route.air.settings(2,true)
	weather=1
	_sample(.91)
	_angle(OTHER,AIM,FOV,17.386)
	await _frames(95)
	await _snap("08_snow",Vector3(-2.63,1.619,-4.413),Vector3(-.009,1.729,.0),47.,17.386)
	weather=0
	game.route.air.settings(2,false)
	# Остальные первые покупки. Каждый раз используется отдельный старт.
	for key in ["tank","yield","auto","filter"]:
		if not _ok(game.begin(false),"новая партия "+key):return
		model=game.fleet.machines[0].model
		camera=game.player.camera
		_finance()
		if key=="filter": _ok(run.prototype("filter"),"кристалл первым")
		else: _buy(key)
		_sample(.861)
		_angle(FRONT,AIM,FOV,HOUR)
		await _frames(28)
		await _snap("09_first_"+key)
		if key=="auto": await _snap("09_auto_back",BACK,Vector3(.0,1.103,.04),41.)

func _finance():
	run.d.money=100000000.
	run.d.crystals=400
	_ok(run.equip(1),"скребок")

func _buy(key:String):
	_ok(run.improve(key),"покупка "+key)

func _rack(key:String):
	_finance()
	_sample(.83)
	await _frames(24)
	for level in 7:
		if level>0:
			if key in ["melt","all"]: _ok(run.improve("melt"),"теплообменник")
			if key in ["tank","all"]: _ok(run.improve("tank"),"бункер")
			if key in ["yield","all"] and level<=4: _ok(run.improve("yield"),"колбы")
			if key in ["yield","all"] and level==5: _ok(run.prototype("filter"),"кристаллы")
			if key in ["yield","all"] and level==6: _ok(run.improve("auto"),"помпа")
			_sample(.83)
		var id:="rack_%s_%d"%[key,level]
		await _snap(id)
		if "--angles" in opts:
			var h:=.98+level*.06
			await _snap(id+"_side",OTHER,Vector3(.34,h,.0),42.)
			await _snap(id+"_back",BACK,Vector3(.0,h,.0),42.)
			await _snap(id+"_close",Vector3(-2.01,1.619,-2.24),Vector3(-.32,h,.0),51.)

func _test():
	var before := "--before" in opts
	if "--release" in opts:
		folder = PICTURES
		log_folder = LOGS
	for path in [folder,log_folder]:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path))
	seed(73748)
	view = SubViewport.new()
	view.size = Vector2i(1280,800)
	view.world_3d = World3D.new()
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	game = load("res://main.tscn").instantiate()
	game.test_mode = true
	view.add_child(game)
	game.set_process_input(false)
	run = game.run
	run.save_path = SAVE
	game.prefs.save_path = "user://foundry_lens.cfg"
	game.prefs.opts.merge({"fullscreen":false,"autosave":false,"quality":2,"scale":1.,"snow":false,"motion":false,"vsync":false,"fov":FOV},true)
	game.configure()
	if not _ok(game.ui!=null and game.begin(false),"новая партия"):
		game.queue_free()
		quit(2)
		return
	Engine.max_fps = 0
	camera = game.player.camera
	model = game.fleet.machines[0].model
	_ok(run.station(0).pos.distance_to(HOME)<.001,"расположение")
	_angle(FRONT,AIM,FOV,HOUR)
	await _frames(16)
	_report("%s   %s   %s   окно %s   игровой кадр %s   масштаб %.3f   MSAA %s   качество %d   снег %s"%[
		Engine.get_version_info().string,RenderingServer.get_video_adapter_name(),OS.get_processor_name(),root.size,
		view.size,view.scaling_3d_scale,view.msaa_3d,game.prefs.opts.quality,game.prefs.opts.snow])
	if before:
		if model.has_method("sync_foundry"):
			printerr("Старые кадры сохраняются только до замены установки.")
			quit(2)
			return
		await _snap("00_before")
		await _snap("00_before_side",OTHER)
		await _snap("00_before_rear",BACK)
		_sample(.83)
		await _frames(21)
		await _snap("00_before_active")
		await _pace("до замены")
		await _snap("00_before_evening",FRONT,AIM,FOV,20.56)
	elif "--rack" in opts and not "--release" in opts:
		await _rack(opts[opts.find("--rack")+1])
	else:
		await _series()
	_report("ПЛАВИЛЬНЯ   кадров %d   ошибок %d"%[shots,failed])
	var file := FileAccess.open(log_folder+("before.txt" if before else "after.txt"),FileAccess.WRITE)
	file.store_string("\n".join(notes)+"\n")
	file.close()
	game.queue_free()
	await process_frame
	quit(2 if failed>0 else 0)
