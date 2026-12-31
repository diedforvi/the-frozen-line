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
var air_freight:=false
var extended:=false
var bad:=false
var benchmark:={}
var charges:=[0.,0.,0.,0.,0.,0.]
var strikes:=0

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
	extended="extra" in args
	air_freight="freight" in args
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
	scene.prefs.opts.scale=[.72,.92,1.][level]
	scene.prefs.opts.fps=false
	scene.configure()
	if "title" in args:
		print(RenderingServer.get_video_adapter_name()," / ",OS.get_processor_name()," / ",root.size," / ",profile," · ",n," кадров, ",scene.prefs.opts)
		var fresh=scene.journey
		demand(fresh!=null and scene.ui.page=="title" and not scene.playing,"запуск сцены меню")
		await trial("Главное меню при запуске",3)
		demand(fresh==scene.journey and not scene.playing and run.d.mined==0.,"отдельная сцена без партии")
		demand(not scene.prefs.opts.motion or n<1570 or fresh.distance>0.,"движение состава")
		flush()
		quit(2 if bad else 0)
		return
	var developed:bool="developed" in args
	if not scene.begin(developed):
		printerr("Ожидалась отдельная копия сохранения со стенда производства")
		quit(2)
		return
	if developed:demand(run.d.stations.size()==23 and run.d.vehicles.size()==3,"развитая база")
	scene.prefs.defaults()
	if "60" in args:Engine.max_fps=60
	print(RenderingServer.get_video_adapter_name()," / ",OS.get_processor_name()," / ",root.size," / ",profile," · ",n," кадров, ",scene.prefs.opts)
	if "return" in args:
		await frames(120)
		var walk:float=run.d.elapsed
		scene.open_menu("pause")
		await frames(9)
		scene.menu_command("home")
		demand(not scene.playing and run.has_save() and scene.ui.page=="title","возврат в меню")
		await trial("Меню после работы базы" if developed else "Меню после короткой игры",3)
		scene.menu_command("load")
		demand(scene.playing and absf(walk-run.d.elapsed)<.01,"продолжение из меню")
		await frames(122)
		scene.open_menu("pause")
		await frames(9)
		scene.menu_command("home")
		await trial("Меню после повторной загрузки базы" if developed else "Меню после загрузки",3)
		flush()
		quit(2 if bad else 0)
		return
	if "only" in args:
		await measure_workshop()
		flush()
		quit(2 if bad else 0)
		return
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
	if extended:
		scene.close_menu()
		await measure_workshop()
		scene._show_title()
		await trial("Поезд в меню",3)
	flush()
	quit(2 if bad else 0)

func flush():
	var file:=FileAccess.open(filename+".json",FileAccess.WRITE)
	file.store_string(JSON.stringify({"profile":profile,"resolution":root.size,"frames":n,"setup":benchmark,"results":output,"samples":details},"\t"))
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
	var pos:Vector3=scene.player.position if scene.player else Vector3.ZERO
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
		if dt>25. and scene.route: worst.append([i,dt,scene.route.current,scene.route.last_load_usec])
		measurements.append([dt,cpu,count,tris,scene.route.current if scene.route else -1])
		if mode in [1,4]:
			var z:float=-5558.1 if mode==1 else -200.
			var dir:Vector3=Vector3(1.7,1.86+sin(i*.18)*1.62,z+cos(i*.027)*6.)-scene.player.camera.global_position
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
		"delta":run.d.mined-kg,"worst":worst,"dist":scene.player.position.distance_to(pos) if scene.player else .0,"vram":Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1e6,
		"ram":OS.get_static_memory_usage()/1e6}
	output.append(d)
	details.append(measurements)
	print("%s %.2f кадр/с · p50 %.2f  p95 %.2f  p99 %.2f  max %.2f  ·  >34 мс %d  ·  осн %.2f мс  прим %d   %.1f м  %.1f кг  %.0f MБ" % [title,d.avg,d.p50,d.p95,d.p99,d.max,d.over34,d.cpu,d.triangles,d.dist,d.delta,d.vram])
	flush()


func demand(yes:bool,text:String):
	if not yes:
		printerr("Нагрузка не создана · ",text)
		bad=true

func measure_workshop() -> void:
	# Изолированный стенд. Капитал и ранг заданы, груз создаёт производство.
	scene.begin(false)
	scene.prefs.defaults()
	run.d.money=99000000.
	demand(run.equip(1),"скребок")
	run.d.sold=1280000.
	run.d.clock=10.4
	run.d.mods.post=true
	scene.travel(8)
	var line=scene.logistics
	for k in ["melt","bag","boots","auto","tank","line","transfer","robot","drill","hold","tempo","power","width"]:
		while run.upgrade_cost(k)>0:
			if k=="transfer" and run.tier(k)==1:break
			if not run.improve(k):
				demand(false,"улучшение "+k)
				break
	for k in ["swift","dispatch","relay"]:demand(run.prototype(k),k)
	for k in ["swift_range","swift_sort","swift_speed","swift_early","swift_extra","swift_extra","line_buffer","line_span","line_pulse","line_hub","relay_link","relay_pack","relay_return","relay_seek","relay_shuttle","relay_roof","relay_team"]:
		demand(run.invest(k),k)
	for i in 3:
		demand(line.build(0,Vector3(10.,0.,-143.-i*12.)),"котёл")
		demand(line.build(1,Vector3(6.7,0.,-132.-i*16.)),"склад")
	for k in [[2,1],[2,3],[2,5],[4,3],[4,5],[6,1],[6,5]]:demand(line.link(k[0],k[1]),"лента")
	for i in 9:
		demand(line.build([4,3,5][i%3],Vector3(9.,0.,-96.-i*3.)),"робот")
		line.set_zone(run.d.stations.back(),6,10)
	if bad:return
	for k in [2,4,6]:
		var a:Dictionary=run.station(k)
		for j in 6:
			a.stock[j]=run.value("tank")*.14
			charges[j]+=a.stock[j]
	if air_freight:
		demand(run.invest("swift_grab"),"захват")
		while run.upgrade_cost("cargo")>0:
			if not run.improve("cargo"):
				demand(false,"рама вездехода")
				break
	scene.player.warp(Vector3(-5.,.04,-153.),-1.,-.12)
	for id in [5,3,4]:
		if id==3 and air_freight:scene.player.warp(Vector3(4.,.04,-190.),1.54,-.12)
		elif id==4 and air_freight:scene.player.warp(Vector3(-5.,.04,-153.),-1.,-.12)
		scene.fleet.call_vehicle(id)
		demand(not run.vehicle(id).is_empty(),"машина")
	run.d.swift.threshold=.5
	demand(run.equip(9),"ротор")
	scene.player.switch()
	scene.player.warp(Vector3(4.5,.04,-118.),-1.6,-.18)
	await frames(38)
	demand(line.swarm.units().size()==3,"в воздухе")
	benchmark={"capital":run.d.money-run.d.earned,"equipment":run.d.stations.size(),"drones":line.swarm.units().size(),"vehicles":run.d.vehicles.size(),"robots":line.working_count}
	demand(scene.save_game() and scene.begin(true),"загрузка стенда")
	scene.logistics.drill_contact.connect(func(_id,_point):strikes+=1)
	await trial("Производственный двор")
	if air_freight:
		# Погрузка партии в стоящий вездеход только на нагрузочном стенде.
		var truck:Dictionary=run.vehicle(3)
		var weight:float=run.room(truck)
		for k in 6:
			truck.stock[k]=weight/6.
			charges[k]+=truck.stock[k]
		benchmark.truck=weight
	var start_auto:float=run.d.auto_kg
	scene.player.warp(Vector3(5.2,.1,-192.1),1.48,-.18)
	Input.action_press("primary")
	await trial("Ротор и бригада",4)
	Input.action_release("primary")
	benchmark.contacts=strikes
	demand(strikes>0,"работа приводов")
	for machine in run.d.stations:demand(not machine.has("aim"),"импульс не записывается в партию")
	benchmark.remote=run.d.auto_kg-start_auto
	benchmark.hand=run.d.manual
	benchmark.swarm=run.d.swift.trips
	if air_freight:
		var fleet:Array=scene.logistics.swarm.units()
		benchmark.wing=[fleet[1].trips,fleet[2].trips]
		demand(benchmark.swarm>0 and mini(fleet[1].trips,fleet[2].trips)>0,"загрузка ведомых")
	demand(benchmark.remote>.01 and benchmark.hand>.01,"работа игрока и роботов")
	tally()
	var before:Dictionary=run.d.duplicate(true)
	demand(scene.save_game() and scene.begin(true),"загрузка в разгар смены")
	for member in ["vehicles","bag","stations","production","processed","swift","sold","mined","money"]:
		if member=="stations" and run.d.stations!=before.stations:
			for index in mini(run.d.stations.size(),before.stations.size()):
				var a:Dictionary=before.stations[index]
				var b:Dictionary=run.d.stations[index]
				if a==b:continue
				for key in (a.keys()+b.keys()):
					if a.get(key)!=b.get(key):print("Разница объект ",index," ",a.kind," ",key," ",a.get(key)," → ",b.get(key))
		demand(run.d[member]==before[member],"масса и позиции при загрузке "+member)
	await frames(92)
	tally()
	print("Стенд ",benchmark)

func tally():
	var values:Array=run.d.processed.duplicate()
	for k in 6:
		values[k]+=run.d.bag[k]
		for box in run.d.stations+run.d.vehicles+scene.logistics.swarm.units():
			values[k]+=box.stock[k]
		var discrepancy:=absf(values[k]-charges[k]-run.d.production[k])
		demand(discrepancy<.001,"сохранность сорта № "+str(k))
		benchmark.max_error=maxf(benchmark.get("max_error",.0),discrepancy)
	demand(absf(S.weight(run.d.processed)-run.d.melted)<.001,"вода")
	demand(absf(run.d.sold-1280000.-run.d.melted)<.001,"выручка и продажа")
	demand(absf(run.d.earned+benchmark.capital-run.d.money)<.001,"поступление в кассу")

