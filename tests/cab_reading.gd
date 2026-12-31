extends "res://tests/choice_trip.gd"
## Эталон 1.2.2. От той же точки в № 138 две попытки по одному плану
## ввода и одна в режиме медленного хода. Открыта обычная камера машины.
var log_rows:=[]
var initial_values:=[]
var stem:=""
var before:=""

func go()->void:
	var args:=OS.get_cmdline_user_args()
	before=args[0] if not args.is_empty() else "current"
	graphical=DisplayServer.get_name()!="headless"
	folder="res://.cache/cab/"+before+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	scene=load("res://main.tscn").instantiate()
	scene.test_mode=true
	root.add_child(scene)
	scene.set_process_input(false)
	scene.prefs.defaults()
	scene.prefs.opts.autosave=false
	session=scene.run
	tick_sec=1./Engine.physics_ticks_per_second
	var modes=["run","stop"]
	if before!="old":modes.append("gear")
	for mode in modes:
		if failed!="":break
		stem=mode
		session.save_path="user://crossing_138.sav"
		if not scene.begin(true) or session.d.riding!=5 or session.d.cleared!=138:
			_fail("Требуется исходная точка после 138 вагонов")
			break
		session.save_path="user://drive_"+mode+".sav"
		player=scene.player
		smelter=session.d.stations[0]
		await _wait_ticks(24)
		initial_values=[session.d.mined,session.d.money,session.d.elapsed,player.position.z,session.d.sold]
		await _mark("начало")
		if mode=="stop":
			await _held(["north"],62)
			await _wait_ticks(87)
			await _mark("подъезд")
			await _held(["primary"],37)
			await _mark("работа")
			await _held(["primary"],88)
			await _mark("готово")
			if session.d.cleared<139:_fail("Не закончен № 139")
		else:
			var keys:=["north","primary"]
			if mode=="gear":keys.append("jump")
			await _held(keys,130)
			await _mark("старт")
			if mode=="run":await _held(keys,360)
			else:
				for key in keys:Input.action_press(key)
				var now:int=0
				while initial_values[3]-player.position.z<326. and now<4000:
					await _wait_ticks(1)
					now+=1
				for key in keys:Input.action_release(key)
			await _mark("в_пути")
			await _wait_ticks(94)
			await _mark("итог")
		_press("map")
		var t:float=session.d.elapsed
		await _wait_ticks(16)
		if session.d.elapsed!=t:_fail("Время идёт поверх карты")
		if graphical:await _snap(mode+"_карта")
		_press("map")
		await _wait_ticks(4)
		await _check_save()
		await _mark("загрузка")
	FileAccess.open(folder+"results.json",FileAccess.WRITE).store_string(JSON.stringify({"rows":log_rows,"divergence":balance_err,"checks":verifications,"error":failed},"\t"))
	if failed!="":printerr("НЕУДАЧА ",failed)
	else:print("Кабина · масса по сортам ",balance_err," · ",checkpoint," загрузок")
	quit(2 if failed!="" else 0)

func _mark(label:String)->void:
	var i:=C.index_at(player.position.z)
	var row:Dictionary={"mode":stem,"step":label,"n":i+1,"money":session.d.money-initial_values[1],"kg":session.d.mined-initial_values[0],"metres":initial_values[3]-player.position.z,"secs":session.d.elapsed-initial_values[2],"sold":session.d.sold-initial_values[4],"cleared":session.d.cleared,"remaining":1.-session.clear_fraction(i)}
	if not before=="old" and scene.fleet.has_method("reading"):
		row.dial=scene.fleet.reading()
	log_rows.append(row)
	_inventory()
	print(stem," ",label," №",i+1," ",row.cleared,"/500  ",snappedf(row.metres,.01)," м  ",snappedf(row.secs,.01)," с  ",snappedf(row.kg,.01)," кг  ",snappedf(row.money,.01)," ₽")
	if graphical and label not in ["начало","загрузка"]:await _snap(stem+"_"+label)

func _held(keys:Array,ticks:int)->void:
	for key in keys:Input.action_press(key)
	await _wait_ticks(ticks)
	for key in keys:Input.action_release(key)

func _wait_ticks(n:int)->void:
	for tick in n:
		frames+=1
		await physics_frame
