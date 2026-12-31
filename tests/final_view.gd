extends "res://tests/end_to_end.gd"
## Последний вагон из подлинной развилки. Маршрут педалей, ключа и посадки
## общий с end_to_end. --fixed-fps 30, аргумент film записывает все кадры.
var mode:=""
var rendered:={}
var marks:=[.3,1.8,3.8,5.6,7.8,9.3,10.8,12.36]
var frames_out:=0
var peak:=.0
var previous:=.0
var start_motion:={}
var initial_train:={}
var soft_camera:=[]
var repeated:=0
var watching:=true

func go()->void:
	var args:=OS.get_cmdline_user_args()
	mode="actual" if args.is_empty() else args[0]
	folder="res://.cache/final_"+mode+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	scene=load("res://main.tscn").instantiate()
	scene.test_mode=true
	root.add_child(scene)
	scene.set_process_input(false)
	scene.prefs.defaults()
	scene.prefs.opts.autosave=false
	if mode=="gentle":scene.prefs.opts.motion=false
	if mode=="film":scene.prefs.opts.quality=2
	session=scene.run
	session.save_path="user://crossing_499.sav"
	started=Time.get_ticks_msec()
	graphical=DisplayServer.get_name()!="headless"
	goal=9
	if not scene.begin(true) or session.d.cleared!=499 or session.d.won:
		printerr("Нужна развилка перед последним вагоном")
		quit(2)
		return
	session.save_path="user://final_check_"+mode+".sav"
	player=scene.player
	smelter=session.d.stations[0]
	tick_sec=1./Engine.physics_ticks_per_second
	speed_scale=1.22
	base_elapsed=session.d.elapsed
	if mode in ["evening","film","gentle"]:session.d.clock=18.85
	if mode=="night":session.d.clock=23.8
	scene.launch()
	if session.d.won or scene.ui.page!="":_fail("Преждевременный пуск")
	if graphical:RenderingServer.frame_post_draw.connect(view)
	await _advance(32)
	await _snap("499")
	if failed.is_empty():await _all()
	if failed.is_empty():
		for n in scene.ui.notes:
			if "двигайтесь дальше" in n.text.to_lower():_fail("Устаревшая подсказка")
		if "500" not in session.goal():_fail("Нет цели у локомотива")
		await _snap("500")
	if failed.is_empty():await _cabin()
	if failed=="":
		await _advance(20)
		if scene.ui.page!="" or session.d.riding>=0 or scene.route.train.position!=Vector3.ZERO:_fail("Положение в свободной игре")
		if player.collision_mask!=3 or player.collision_layer!=4:_fail("Герой перестал быть твёрдым")
		await _snap("free")
		watching=false
		check_rest()
		for interval in [10,43,196]:
			if failed!="":break
			await _aim(Vector3(0.,0.,-9980.)+L.IGNITION)
			await _advance(20)
			_press("interact")
			await _advance(interval)
			if scene.ui.page!="cinema":_fail("Нет повторной поездки");break
			_press("menu")
			await _advance(6)
			if scene.ui.page!="victory":_fail("Кнопка пропуска");break
			check_rest()
			_press("menu")
			await _advance(8)
			check_rest()
			repeated+=1
		await _walk_inside(Vector3(.0,.0,-9975.))
		await _walk_inside(Vector3(.0,.0,-9974.2))
		await _walk_inside(Vector3(4.05,.0,-9974.2))
		if absf(player.position.y)>.15:_fail("Не спустился с трапа")
		await _advance(16)
		_inventory()
		if graphical and (rendered.size()<10 or peak<21.):_fail("Неполная съёмка")
	if graphical:RenderingServer.frame_post_draw.disconnect(view)
	_release()
	Input.action_release("primary")
	_trace()
	var out=FileAccess.open(folder+"review.json",FileAccess.WRITE)
	out.store_string(JSON.stringify({"version":Engine.get_version_info().string,"mode":mode,"saved":checkpoint,"max_error":balance_err,"skipped":repeated,"frames":frames_out,"metres":peak,"views":rendered,"final":_now(),"error":failed},"\t"))
	out.close()
	print("Пуск ",mode,"   Кадров ",frames_out,"   ",peak," м   ",session.d.cleared,"/500     ",session.d.clock,"   ",failed)
	if failed!="":printerr("ОШИБКА ",failed)
	quit(0 if failed.is_empty() else 2)

func check_rest():
	var car=scene.route.cars[499]
	if scene.route.land.outbound.open or scene.route.train.position!=Vector3.ZERO:_fail("Пост не закрыт")
	if not car._open or not car._step.visible or car._ramp.collision_layer!=1 or car.ramp_blocked():_fail("Нет трапа после поездки")
	if absf(car._step.position.x-car.Ramp.END)>.001:_fail("Ступени не в рабочем положении")
	if scene.departure or player.collision_mask!=3:_fail("Недоступен игрок после рейса")

func frame_to_disk(title:String):
	var img:=root.get_texture().get_image()
	if img.save_png(folder+title+".png")!=OK:_fail("Не сохранён кадр")
	rendered[title]=[scene.film_time,scene.route.train.position.z,str(scene.view.position),session.d.clock]

func view():
	if not scene.playing or not watching:return
	if scene.ui.page=="cinema":
		var t:float=scene.film_time
		var m:float=-scene.route.train.position.z
		var car=scene.route.cars[499]
		if car._ramp.collision_layer!=0:_fail("Трап активен в движении")
		if m>.0:
			if car._step.visible or absf(car._door.position.z-L.DOOR.z)>.001:_fail("Движение с высунутой лестницей или дверью")
			if not scene.route.land.outbound.open:_fail("Закрыт выходной пост")
		if mode=="gentle":
			if soft_camera.is_empty():soft_camera=[scene.view.transform]
			if soft_camera[0]!=scene.view.transform:_fail("Камера не стоит")
		if m<previous or m-previous>1.:_fail("Рывок состава")
		previous=m
		peak=maxf(m,peak)
		if start_motion.is_empty():
			start_motion={"cash":session.d.money,"elapsed":session.d.elapsed,"stock":session.d.mined}
			for i in scene.route.cars:
				initial_train[i]=scene.route.cars[i].global_position.z
		elif session.d.elapsed!=start_motion.elapsed or session.d.money!=start_motion.cash or session.d.mined!=start_motion.stock:
			_fail("Добыча шла во время отправления")
		for i in initial_train:
			if absf(scene.route.cars[i].global_position.z+m-initial_train[i])>.002:_fail("Разрыв сцепки "+str(i))
		if marks.size() and t>=marks[0]:
			frame_to_disk("departure_%02d"%(9-marks.size()))
			marks.pop_front()
		if mode=="film":
			var img:=root.get_texture().get_image()
			if img.save_jpg(folder+"frame_%05d.jpg"%frames_out,.965)!=OK:_fail("Ошибка записи кадров")
		frames_out+=1
	elif scene.ui.page=="victory" and not rendered.has("victory"):frame_to_disk("victory")
	elif scene.ui.page=="" and session.d.cleared==500 and session.d.riding<0:
		if player.cross.get("collider") and player.cross.collider.get_meta("action","")=="ignition" and player.hands._carry_low>.87 and not rendered.has("key"):frame_to_disk("key")
