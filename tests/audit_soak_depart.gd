extends SceneTree
## Ранний выход у границы подгрузки Сосновой. Отдельная партия из scripts/audit_soak.py.
const Modules = preload("res://station/stops/modules.gd")
var scene
var mode: String
var failed := false
var departed := 0
var requested_at := 0

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if not "/.cache/audit_soak/" in OS.get_user_data_dir().replace("\\","/") or AudioServer.get_driver_name()!="Dummy" or args.size()!=1 or args[0] not in ["loading","ready","home","drive"]:
		quit(2)
		return
	mode = args[0]
	root.unfocusable = true
	root.mouse_passthrough = true
	_run.call_deferred()

func _demand(ok:bool, why:String) -> bool:
	if not ok:
		failed = true
		print("SOAK ",JSON.stringify({"event":"fault","cycle":1,"ticks_ms":Time.get_ticks_msec(),"reason":why}))
		quit(1)
	return ok

func _when_land_exits() -> void:
	departed += 1
	var remaining:int = Modules.pending.size()
	var ms:float = (Time.get_ticks_usec()-requested_at)*.001
	print("SOAK ",JSON.stringify({"event":"land_exit","cycle":1,"ticks_ms":Time.get_ticks_msec(),
		"remaining":remaining,"elapsed_ms":ms,"number":departed}))
	_demand(remaining==0, "После выхода остался необслуженный запрос модели.")

func _run() -> void:
	var test_slot := "user://soak_current.sav"
	if DirAccess.copy_absolute(ProjectSettings.globalize_path("user://soak_seed.sav"),ProjectSettings.globalize_path(test_slot))!=OK:
		_demand(false,"Не скопирован снимок.")
		return
	scene=load("res://main.tscn").instantiate()
	scene.test_mode=true
	root.add_child(scene)
	scene.run.save_path=test_slot
	scene.prefs.opts.autosave=false
	scene.audio.setup(scene.prefs.opts,false)
	if not _demand(scene.begin(true),"Не открыт маршрут."):return
	if not _demand(Modules.pending.has(1),"Нужен снимок у № 076 с фоновой загрузкой Сосновой."):return
	var land=scene.route.land
	land.tree_exited.connect(_when_land_exits)
	var path:String=Modules.pending[1]
	var status:=ResourceLoader.load_threaded_get_status(path)
	# Не передаём управление сцене, чтобы готовый результат не был получен обычным tick.
	if mode=="ready":
		var limit:=Time.get_ticks_msec()+8000
		while status==ResourceLoader.THREAD_LOAD_IN_PROGRESS and Time.get_ticks_msec()<limit:
			OS.delay_msec(1)
			status=ResourceLoader.load_threaded_get_status(path)
		if not _demand(status==ResourceLoader.THREAD_LOAD_LOADED,"Не дождались готовой модели."):return
	print("SOAK ",JSON.stringify({"event":"pending","cycle":1,"ticks_ms":Time.get_ticks_msec(),"status":status,"mode":mode}))
	if mode=="drive":
		# В обычном мире сменяем видимые секции и даём tick забрать результат.
		scene.travel(78,-1,true)
		var frames:=0
		while Modules.pending.has(1) and frames<240:
			await process_frame
			frames+=1
		if not _demand(not Modules.pending.has(1) and scene.route.land==land and departed==0,"Рельеф должен остаться на месте."):return
		print("SOAK ",JSON.stringify({"event":"travel","cycle":1,"ticks_ms":Time.get_ticks_msec(),"frames":frames}))
	if mode=="home":
		requested_at=Time.get_ticks_usec()
		scene.open_menu("pause")
		scene.menu_command("home")
		for frame in 5:await process_frame
		if failed or not _demand(departed==1 and scene.ui.page=="title","После выхода ожидается меню."):return
		scene.menu_command("load")
		if not _demand(scene.playing and scene.run.save_path==test_slot and not scene.run.from_backup,"Не загружена последняя партия."):return
		scene.route.land.tree_exited.connect(_when_land_exits)
	requested_at=Time.get_ticks_usec()
	print("SOAK ",JSON.stringify({"event":"close","cycle":1,"ticks_ms":Time.get_ticks_msec()}))
	scene.menu_command("quit")
