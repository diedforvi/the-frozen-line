extends "res://tests/station_trip.gd"
## Из партии, пройденной station_trip.gd, бежим вдоль полотна и обратно.
## В этом тесте нет подготовленных стадий, денег, телепорта и смены времени.
var durations:=[]
var loads:=[]
var last_usec:=0
var monitor:=false
var loaded:=true

func _process(_dt:float) -> bool:
	if not monitor:return false
	var now:=Time.get_ticks_usec()
	var here:=scene.route.land.station!=null
	if last_usec>0:
		var frame_ms:float=(now-last_usec)*.001
		durations.append(frame_ms)
		if here!=loaded:
			loads.append([here,player.position.z,frame_ms])
			loaded=here
	last_usec=now
	return false

func go()->void:
	var args:=OS.get_cmdline_user_args()
	var source_tag:=args[0] if not args.is_empty() else "zero_logic"
	graphical=DisplayServer.get_name()!="headless"
	profile="return_"+source_tag+("_metal" if graphical else "_logic")
	folder="res://.cache/"+profile+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	scene=load("res://main.tscn").instantiate()
	scene.test_mode=true
	root.add_child(scene)
	scene.set_process_input(false)
	scene.run.save_path="user://iney_"+source_tag+".sav"
	if not scene.begin(true):
		printerr("Нужен завершённый маршрут station_trip ",source_tag)
		quit(3)
		return
	session=scene.run
	session.save_path="user://"+profile+".sav"
	player=scene.player
	smelter=session.d.stations[0]
	started=Time.get_ticks_msec()
	await _advance(20)
	var original:WeakRef=weakref(_district())
	expect(_local().flags().count(true)==5 and _local().state.jig==1,"результат всех заданий")
	var money:float=session.d.money
	var rock:int=session.d.crystals
	var stamp:String=_local().mark()
	var met:Dictionary=_local().state.known.duplicate(true)
	var stock:=all_mass()
	await via([[5.12,4.52],[5.41,-9.32]])
	monitor=true
	await _walk(Vector3(5.41,.0,-323.))
	monitor=false
	expect(_district()==null and original.get_ref()==null,"двор действительно выгружен")
	expect(_local().fixed() and _local().mark()==stamp,"издалека видны результат и клеймо")
	await mark("departed")
	await station_map("map_far")
	await checkpoint("remote_reload")
	expect(_district()==null and not scene.route.land.chunks.has(0),"нулевая секция отсутствует после загрузки")
	last_usec=0
	monitor=true
	await _walk(Vector3(5.41,.0,-9.6))
	monitor=false
	if expect(_district()!=null and original.get_ref()==null,"двор загружен заново"):
		expect(_district().site.active,"показание семафора")
		expect(_local().state.known==met,"жители помнят встречи")
		expect(_local().state.jig==1 and _local().flags().count(true)==5,"вернулись задания и наладка")
		await _aim(Vector3(12.7,3.8,-8.6))
		await mark("arrive")
		await key_position()
		await visit("key","lever_again")
		expect(not _local().reply("signal"),"повторное замыкание недоступно")
		await reply("leave")
		await _walk(CROSS)
		await to_square()
		await enter_shop()
		await _walk(Plan.at(17.569,0.,-10.481))
		await visit("bench","jig_again")
		await reply("jig2")
		await checkpoint("new_profile")
		expect(_local().state.jig==2,"новая правка после возвращения")
		expect(session.d.money==money and session.d.crystals==rock,"нет повторных наград")
		check_mass(stock)
	_release()
	_flush()
	durations.sort()
	if not durations.is_empty():
		print("Переходы ",loads," по ",durations.size()," кадрам, медиана / 95% / максимум в мс ",durations[durations.size()/2]," ",durations[int(durations.size()*.95)]," ",durations.back())
	print("Возвращение ",tests," проверок, пройдено ",walked," м, ",failed)
	if failed!="":quit(2)
	else:scene._exit_clean()

