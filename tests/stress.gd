extends SceneTree
# Замер интервалов между соседними кадрами на реальном графическом устройстве.
# Для нагрузки закуплено снаряжение и выбран участок без долгого марша пешком.
const C=preload("res://core/catalog.gd")
const S=preload("res://core/session.gd")
var scene
var run
var output:=[]
var profile:String="medium"
var n:int=298
var stamp:=0
var warm:=81
var filename:String
var details:=[]
var fixed:=false

func _initialize():
	if DisplayServer.get_name()=="headless":
		printerr("Требуется графический рендерер")
		quit(2)
		return
	root.unfocusable=true
	root.mouse_passthrough=true
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true)
	call_deferred("go")

func frames(k:int):
	for j in k: await process_frame

func go():
	var args:=OS.get_cmdline_user_args()
	if not args.is_empty():profile=args[0]
	if args.size()>1:n=maxi(85,int(args[1]))
	filename="res://.cache/stress_"+profile
	var level:int=0 if profile.begins_with("eco") else (2 if profile.begins_with("high") else 1)
	scene=load("res://main.tscn").instantiate()
	scene.test_mode=true
	root.add_child(scene)
	run=scene.run
	run.save_path="user://stress_"+profile+".sav"
	scene.prefs.opts.quality=level
	scene.prefs.opts.snow=true
	scene.prefs.opts.vsync="vsync" in args
	scene.prefs.opts.scale=[.78,.92,1.][level]
	scene.prefs.opts.fps=false
	scene.configure()
	scene.begin(false)
	scene.prefs.defaults()
	print(RenderingServer.get_video_adapter_name()," / ",OS.get_processor_name()," / ",root.size," / ",profile," · ",n," кадров, ",scene.prefs.opts)
	await trial("Старт")
	Input.action_press("north")
	Input.action_press("sprint")
	scene.player.warp(Vector3(7.7,.1,5.),.0,.03)
	await trial("Бег у состава")
	Input.action_release("north")
	Input.action_release("sprint")
	run.earn(10000000.)
	run.equip(1)
	run.improve("hold")
	run.d.sold=1280000.
	for key in ["tempo","width","power","bag","melt","cargo"]:
		while run.upgrade_cost(key)>0: run.improve(key)
	run.d.mods.post=true
	scene.travel(278)
	run.equip(5)
	scene.player.switch()
	scene.player.warp(Vector3(5.2,.1,-5551.8),1.53,.1)
	await frames(24)
	Input.action_press("primary")
	await trial("Отбойник",1)
	Input.action_release("primary")
	scene.travel(34)
	scene.fleet.call_vehicle(5)
	scene.fleet.mount(5)
	if run.d.riding!=5: printerr("Не удалось вызвать машину"); quit(2);return
	Input.action_press("north")
	await trial("Рейс шнекохода",2)
	scene.player.yaw=.88
	Input.action_press("primary")
	await trial("Расчистка на ходу",2)
	Input.action_release("primary")
	Input.action_release("north")
	await frames(62)
	scene.fleet.dismount()
	scene.travel(197)
	await trial("Мост")
	scene.travel(257)
	scene.player.warp(Vector3(8.6,.1,-5132.),.29,.0)
	await trial("Лавинный цирк")
	scene.travel(491)
	run.d.weather=2
	run.d.clock=1.6
	scene.route.air.update_sky(run.d.clock,run.d.weather)
	scene.player.warp(Vector3(6.7,.1,-9812.),.26,.14)
	await trial("Озеро ночью")
	scene.open_menu("tools")
	await trial("Магазин")
	scene.open_menu("upgrades")
	await trial("Чертёж")
	flush()
	quit()

func flush():
	var file:=FileAccess.open(filename+".json",FileAccess.WRITE)
	file.store_string(JSON.stringify({"profile":profile,"resolution":root.size,"frames":n,"results":output,"samples":details},"\t"))
	file.close()

func trial(title:String,mode:int=0):
	await frames(warm)
	await RenderingServer.frame_post_draw
	var pic:=root.get_texture().get_image()
	pic.save_png(filename+"_"+str(output.size())+".png")
	await frames(5)
	var start:=Time.get_ticks_usec()
	var prev:=start
	var frames_in_ms:=[]
	var main:=[]
	var counts:=[]
	var triangles:=[]
	var slow:=0
	var hiccups:=0
	var kg:float=run.d.mined
	var pos:Vector3=scene.player.position
	var worst:=[]
	var work:=0
	var measurements:=[]
	for i in range(n):
		await process_frame
		var now:=Time.get_ticks_usec()
		var dt:float=(now-prev)*.001
		prev=now
		var cpu:float=Performance.get_monitor(Performance.TIME_PROCESS)*1000.
		var count:=int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		var tris:=int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
		frames_in_ms.append(dt)
		main.append(cpu)
		counts.append(count)
		triangles.append(tris)
		if dt>20.:slow+=1
		if dt>34.:hiccups+=1
		if dt>25.: worst.append([i,dt,scene.route.current,scene.route.last_load_usec])
		measurements.append([dt,cpu,count,tris,scene.route.current])
		if mode==1:
			var dir:Vector3=Vector3(1.7,1.86+sin(i*.18)*1.62,-5558.1+cos(i*.027)*6.)-scene.player.camera.global_position
			scene.player.yaw=atan2(-dir.x,-dir.z)
			scene.player.rotation.y=scene.player.yaw
			scene.player.pitch=asin(dir.normalized().y)
			scene.player.camera.rotation.x=scene.player.pitch
	frames_in_ms.sort()
	main.sort()
	counts.sort()
	triangles.sort()
	var elapsed:float=(prev-start)*.000001
	var d={"scene":title,"avg":n/elapsed,"p50":frames_in_ms[n/2],"p95":frames_in_ms[int(n*.95)],"p99":frames_in_ms[int(n*.99)],
		"max":frames_in_ms[-1],"cpu":main[n/2],"over20":slow,"over34":hiccups,"calls":counts[n/2],"triangles":triangles[n/2],
		"delta":run.d.mined-kg,"dist":scene.player.position.distance_to(pos),"vram":Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1e6,
		"ram":OS.get_static_memory_usage()/1e6}
	output.append(d)
	details.append(measurements)
	print("%s %.2f кадр/с · p50 %.2f  p95 %.2f  p99 %.2f  max %.2f  ·  >34 мс %d  ·  осн %.2f мс  прим %d   %.1f м  %.1f кг  %.0f MБ" % [title,d.avg,d.p50,d.p95,d.p99,d.max,d.over34,d.cpu,d.triangles,d.dist,d.delta,d.vram])
	flush()

