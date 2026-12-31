extends "res://tests/ui_game.gd"
## Один и тот же обход для сравнения экспортированных версий.
## Положение задаётся только для начала участка и съёмки деталей.
## Проход, следы, колея и контроль времени сделаны с игровым движением.
var frame_data:Array=[]
var pictures:=false
var config_tag:=""
var failures:Array=[]
var fps60:=false
var cadence:=0
var trajectory:=[]
var saving:={}
var record_video:=false

func go()->void:
	root.unfocusable=true
	seed(71183)
	var args=OS.get_cmdline_user_args()
	config_tag=args[0] if not args.is_empty() else "test"
	pictures=not "time" in args
	record_video="video" in args
	fps60="sixty" in args
	folder="res://.cache/snow_"+config_tag+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	scene=load("res://main.tscn").instantiate()
	scene.test_mode=true
	root.add_child(scene)
	run=scene.run
	ui=scene.ui
	run.save_path="user://snow_walk_"+config_tag+".sav"
	scene.prefs.defaults()
	scene.prefs.opts.limit=60
	scene.prefs.opts.vsync=false
	scene.prefs.opts.snow=true
	scene.prefs.opts.motion=true
	scene.prefs.opts.quality=1
	scene.prefs.opts.scale=.92
	scene.configure()
	scene.begin(false)
	scene.prefs.defaults()
	Engine.max_fps=60 if fps60 else 0
	run.d.clock=10.4
	run.d.weather=1
	run.d.sky_timer=1000.
	scene.route.air.update_sky(10.4,1)
	ui.notes.clear()
	await frames(36)
	if pictures and not record_video:
		await snap("start")
		await pose("train",Vector3(5.15,0.,8.22),Vector3(5.35,1.58,-7.))
		await pose("long",Vector3(4.12,0.,7.42),Vector3(3.13,.37,-.98))
		await pose("lamp",Vector3(7.7,0.,-2.85),Vector3(10.,.52,-5.78))
		await pose("furnace",Vector3(4.18,0.,7.15),Vector3(6.7,1.357,10.4))
		await pose("base",Vector3(4.16,0.,8.83),Vector3(6.48,.31,10.33))
		await pose("wall",Vector3(5.21,0.,4.69),Vector3(2.28,.17,.46))
		await pose("threshold",Vector3(4.1,0.,6.61),Vector3(1.87,.08,5.74))
		await pose("sign",Vector3(8.13,0.,10.4),Vector3(13.79,1.1,12.06))
		await pose("lane",Vector3(3.45,0.,5.42),Vector3(6.74,.34,10.18))
	if record_video:
		await movie()
	elif pictures:
		await footprints()
	else:
		scene.player.warp(Vector3(5.15,.048,8.22),.09,-.25)
		await frames(94)
		await measure(437)
	if not pictures:
		print("Дорога ",frame_data.front()," ",frame_data.back())
	var log_data={"checks":good,"errors":bad,"shots":screenshot_count,"engine":Engine.get_version_info().string,
			"preset":config_tag,"version":ProjectSettings.get_setting("application/config/version"),"resolution":root.size,
			"stops":trajectory,"intervals":frame_data,"save":saving,"video":cadence}
	var f=FileAccess.open(folder+"motion.json",FileAccess.WRITE)
	f.store_string(JSON.stringify(log_data,"\t"))
	f.close()
	print("Снег ",config_tag," · ",good," проверок, ",bad," ошибок, ",screenshot_count," снимков, ",cadence," кадров")
	if bad:quit(2)
	else:scene._exit_clean()

func move_to(eye:Vector3,target:Vector3):
	var aim:Vector3=(target-eye-Vector3.UP*1.619).normalized()
	scene.player.warp(eye+Vector3.UP*.045,atan2(-aim.x,-aim.z),asin(aim.y))
	await frames(12)

func pose(tag:String,eye:Vector3,target:Vector3):
	await move_to(eye,target)
	await snap(tag)
	trajectory.append([tag,scene.player.position,scene.player.yaw,scene.player.pitch])

func stride(end:Vector3,backward:bool=false):
	var pl=scene.player
	var start:Vector3=pl.position
	var delta:=end-start
	delta.y=0.
	var dir=delta.normalized()
	pl.yaw=atan2(-dir.x,-dir.z)+(PI if backward else 0.)
	pl.pitch=-.48
	pl.rotation.y=pl.yaw
	var act:="south" if backward else "north"
	Input.action_press(act)
	var steps:=0
	while (pl.position-start).dot(dir)<delta.length()-.187 and steps<218:
		await physics_frame
		steps+=1
	Input.action_release(act)
	await frames(12)
	trajectory.append([act,pl.position])
	check(pl.position.distance_to(end)<.18,"без остановки у входа "+str(pl.position)+" "+str(end))

func footprints():
	var from:=Vector3(3.42,0.,5.435)
	var to:=Vector3(5.817,0.,8.721)
	await move_to(from,to)
	for rep in range(6):
		var drift:=Vector3(.191,-.0,-.142)*sin(rep*2.56)
		await stride(to+drift)
		await stride(from+drift*.64,true)
		if rep==0:await snap("trace")
	await pose("packed",Vector3(3.19,0.,5.11),Vector3(5.14,.11,8.13))
	await pose("sole",Vector3(3.555,0.,5.72),Vector3(4.46,.0,6.99))
	var prev:Vector3=scene.player.position
	var cash:float=run.d.money
	var supplies:Array=run.d.bag.duplicate()
	var hashcode=hash(run.d.get("snow_pass",{}))
	scene.open_menu("pause")
	await frames(16)
	check(hash(run.d.get("snow_pass",{}))==hashcode,"пауза следов")
	scene.close_menu()
	check(scene.save_game() and scene.begin(true),"загрузка между рейсами")
	saving={"same":hash(run.d.get("snow_pass",{}))==hashcode,"bytes":FileAccess.get_file_as_bytes(run.save_path).size()}
	await frames(36)
	check(saving.same,"следы после загрузки")
	check(prev.distance_to(scene.player.position)<.02 and run.d.money==cash and run.d.bag==supplies,"та же позиция, груз и деньги")
	await snap("loaded")
	# Для сопоставимых дальних ракурсов на стенде доступен переезд.
	run.d.mods.post=true
	scene.travel(31)
	await frames(16)
	check(not scene.route.land.chunks.has(0),"станция выгружена")
	await pose("forest",Vector3(5.75,0.,-612.8),Vector3(3.7,.3,-621.3))
	scene.travel(257)
	await pose("crest",Vector3(7.08,0.,-5132.3),Vector3(4.7,.33,-5141.9))
	scene.travel(190)
	await pose("bridge",Vector3(6.7,0.,-3792.1),Vector3(4.5,.51,-3800.))
	scene.travel(390)
	await pose("lake",Vector3(6.36,0.,-7791.9),Vector3(5.03,.22,-7802.8))
	scene.travel(0)
	await pose("again",Vector3(3.555,0.,5.72),Vector3(4.46,.0,6.99))
	check(scene.route.land.chunks.has(0),"станция вернулась")
	run.d.clock=23.2
	scene.route.air.update_sky(23.2,1)
	await pose("night",Vector3(3.45,0.,5.42),Vector3(6.74,.34,10.18))
	run.d.clock=10.4
	scene.route.air.update_sky(10.4,1)
	scene.player.warp(Vector3(7.7,.05,-9.),.0,.0)
	run.d.money=1000000.
	run.d.sold=112000.
	check(run.equip(1),"скребок")
	scene.fleet.call_vehicle(1)
	scene.fleet.mount(1)
	check(run.d.riding==1,"посадка")
	Input.action_press("north")
	var start:Vector3=run.vehicle(1).pos
	for i in 115:await physics_frame
	Input.action_release("north")
	await frames(29)
	var finish:Vector3=run.vehicle(1).pos
	var length_road:=start.distance_to(finish)
	print("Снегоход ",start," → ",finish,"  ",length_road)
	check(length_road>23.,"проезд")
	scene.fleet.dismount()
	await pose("tires",Vector3(start.x,0.,start.z-2.6),Vector3(start.x,.1,start.z-6.15))
	await pose("tracks",Vector3(start.x-1.773,0.,start.z-2.),Vector3(start.x,.11,start.z-5.22))
	var last=hash(run.d.get("snow_pass",{}))
	check(scene.save_game() and scene.begin(true),"после колеи")
	check(hash(run.d.get("snow_pass",{}))==last,"отпечатки и колея восстановлены")
	await frames(20)
	await snap("tire_load")

func measure(ticks:int):
	var start:Vector3=scene.player.position
	var previous:=Time.get_ticks_usec()
	var last:Vector3=start
	var max_y:=0.
	var measured:=0
	Input.action_press("north")
	for k in ticks:
		await process_frame
		var now:=Time.get_ticks_usec()
		var dt:float=(now-previous)*.001
		previous=now
		var p:Vector3=scene.player.position
		max_y=maxf(max_y,absf(last.y-p.y))
		last=p
		frame_data.append([dt,p.z,Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),p.y])
		measured+=1
	Input.action_release("north")
	check(max_y<.009,"ровный шаг в движении")
	check(last.distance_to(start)>26.,"проход трёх секций")
	trajectory.append(["длина",last.distance_to(start),"перепад",max_y,"кадров",measured])

func movie():
	await move_to(Vector3(4.6,0.,8.2),Vector3(3.29,.34,.61))
	scene.ui.hide()
	Input.action_press("north")
	for i in range(162):
		var angle:=smoothstep(.0,1.,i/161.)
		scene.player.yaw=lerpf(.165,-.161,angle)
		scene.player.rotation.y=scene.player.yaw
		scene.player.pitch=lerpf(-.40,-.08,sin(i*.0175))
		await RenderingServer.frame_post_draw
		var pic=root.get_texture().get_image()
		pic.save_jpg(folder+"take%04d.jpg"%cadence,.945)
		cadence+=1
		await process_frame
	Input.action_release("north")
	scene.ui.show()
