extends SceneTree
## Запускать в окне без --fixed-fps. Первый аргумент — имя опыта.
## По умолчанию смотрим из двора. В режиме road едем на «Вихре» с
## неподгруженного участка. Режим source отключает готовые модули.
const C=preload("res://core/catalog.gd")
const H=preload("res://core/halts.gd")
const Modules=preload("res://station/stops/modules.gd")
const OUT:="res://.cache/halt_perf/"
const VIEWS:=[
	[10.,-22.,16.,-26.],[12.33,1.56,20.72,-2.16],
	[14.18,-.21,21.14,-4.1],[14.5,2.43,23.41,-.44],
	[16.01,.653,24.6,2.5],[14.998,-4.71,23.8,-5.7],
	[16.44,.0,23.73,-2.386],[14.81,.21,23.71,-.81]]
var args:=OS.get_cmdline_user_args()
var game
var p
var d:Dictionary
var profile:=""
var level:=1
var frames:=220
var results:=[]
var failures:=0
var road:=false
var night:=false
var saved:={}
var stamps:=[]
var folder:=""
var bad:=false

func _initialize()->void:
	if DisplayServer.get_name()=="headless" or args.is_empty() or not args[0].is_valid_identifier():
		printerr("Нужны графический рендерер и имя опыта")
		quit(2)
		return
	root.unfocusable=true
	root.mouse_passthrough=true
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_MOUSE_PASSTHROUGH,true)
	_run.call_deferred()

func _run()->void:
	profile=args[0]
	level=2 if "high" in args else (0 if "low" in args else 1)
	night="night" in args
	road="road" in args
	Modules.drawing="source" in args
	var trial:="user://halt_perf/"+profile+"/"
	folder=OUT+profile+"/"
	for path in [folder,trial]:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path))
	game=load("res://main.tscn").instantiate()
	game.test_mode=true
	root.add_child(game)
	game.prefs.save_path=trial+"options.cfg"
	game.run.save_path=trial+"view.sav"
	game.prefs.defaults()
	var opts:Dictionary=game.prefs.opts
	opts.quality=level
	opts.scale=[.72,.92,1.][level]
	opts.vsync=false
	opts.fps=false
	opts.snow=true
	opts.autosave=false
	opts.fullscreen=false
	game.configure()
	var first:=Time.get_ticks_usec()
	if not game.begin(false):
		quit(2)
		return
	var initial:float=(Time.get_ticks_usec()-first)*.001
	Engine.max_fps=0 if "uncapped" in args else 60
	p=game.player
	d=game.run.d
	# Фиксируем время и снег только в этом профиле.
	d.weather=0
	d.sky_timer=3600.
	d.next_event=3600.
	saved={"gpu":RenderingServer.get_video_adapter_name(),"engine":Engine.get_version_info().string,"mode":args,
		"size":[root.size.x,root.size.y],"quality":level,"scale":opts.scale,"limit":Engine.max_fps,"first_ms":initial,"results":results}
	print(profile," · ",saved.gpu," · ",root.size," · ",opts.scale," · ",Engine.max_fps," · ",initial," мс")
	if road:
		# В этом замере покупка на предоставленный запас не входит в путь.
		d.money=C.VEHICLES[5][1]+C.TOOLS[1][1]+100.
		game.run.equip(1)
		d.levels.speed=2
	await _wait(69)
	var indices:Array=[1,2,3,4,5,6,7] if road else [0,1,2,3,4,5,6,7]
	if "three" in args:indices=[1,2,7]
	if "reverse" in args:indices.reverse()
	for n in indices:
		if road:await _drive(n)
		else:await _inspect(n)
		if bad:break
	if results.size()!=indices.size():failures+=1
	print("HALT_PERF ",profile," · ",results.size()," / ",indices.size()," · ошибок ",failures)
	game.queue_free()
	await _wait(3)
	quit(1 if failures>0 else 0)

func _wait(count:int)->void:
	for tick in count:await process_frame

func _drive(n:int)->void:
	var spot:int=H.SPOTS[n]
	var z:float=-C.STEP*spot
	game.travel(spot-19,-1,true)
	p.warp(Vector3(7.7,.06,z+380.),.0,.0)
	game.fleet.call_vehicle(5)
	game.fleet.mount(5)
	d.clock=22. if night else 10.83
	await _wait(68)
	if d.riding!=5 or game.route.land.halt:
		printerr("Неправильная исходная точка ",n)
		failures+=1
		bad=true
		return
	Input.action_press("north")
	var sample:=[]
	var at:=Time.get_ticks_usec()
	var prev_count:=-1
	var build:=[]
	var v:Dictionary=game.run.vehicle(5)
	var origin:Vector3=v.pos
	for j in 6900:
		await process_frame
		var now:=Time.get_ticks_usec()
		var cost:float=(now-at)*.001
		at=now
		sample.append(cost)
		var dist:float=v.pos.z-z
		var stop=game.route.land.halt
		var current:int=stop.residents.size() if stop else -1
		if current>prev_count:
			build.append({"at":dist,"frame":cost,"people":current,"seq":j})
			prev_count=current
		if dist< -18.:break
	Input.action_release("north")
	if prev_count!=H.ROSTER[n].size() or v.pos.z>z-18.:
		printerr("Не завершён участок ",n," · ",v.pos," · ",prev_count)
		failures+=1
		bad=true
	_finish(n,sample,{"distance":origin.distance_to(v.pos),"events":build})
	game.fleet.dismount()
	await _wait(3)

func _inspect(n:int)->void:
	var first:=Time.get_ticks_usec()
	game.travel(H.SPOTS[n],-1,true)
	var cold:float=(Time.get_ticks_usec()-first)*.001
	var halt=game.route.land.halt
	var v:Array=VIEWS[n]
	var point:Vector3=halt.global_position+Vector3(v[0],.07,v[1])
	var delta:=Vector2(v[2]-v[0],v[3]-v[1])
	var angle:=atan2(-delta.x,-delta.y)
	p.warp(point,angle,.034)
	d.clock=22.03 if night else 10.83
	await _wait(81)
	if not halt or halt.zone!=n or halt.residents.size()!=H.ROSTER[n].size() or (not Modules.drawing and not halt.yard.shell.has_meta("смена")):
		printerr("Не готова станция ",n)
		failures+=1
		bad=true
		return
	if "pictures" in args:
		await RenderingServer.frame_post_draw
		var img:=root.get_texture().get_image()
		if img.save_jpg(folder+"%d.jpg"%n,.91)!=OK:failures+=1
		await _wait(7)
	var sample:=[]
	var cpu:=[]
	var draw:=[]
	var triangles:=[]
	var at:=Time.get_ticks_usec()
	for j in frames:
		await process_frame
		var now:=Time.get_ticks_usec()
		sample.append((now-at)*.001)
		at=now
		cpu.append(Performance.get_monitor(Performance.TIME_PROCESS)*1000.)
		draw.append(int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
		triangles.append(int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)))
		p.yaw=angle+sin(TAU*j/frames)*.342
		p.rotation.y=p.yaw
	for series in [cpu,draw,triangles]:series.sort()
	_finish(n,sample,{"jump_ms":cold,"cpu":cpu[frames/2],"draw":draw[frames/2],"triangles":triangles[frames/2],
		"vram":Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1e6,"ram":OS.get_static_memory_usage()/1e6})

func _finish(n:int,data:Array,stats:Dictionary)->void:
	var total:=.0
	var count:=data.size()
	var slow:=0
	for k in data:
		total+=k
		if k>34.:slow+=1
	stamps.append(data.duplicate())
	data.sort()
	stats.merge({"station":n,"frames":count,"fps":count*1000./total,"p50":data[count/2],"p95":data[int(.95*count)],
		"p99":data[int(.99*count)],"max":data[-1],"over34":slow})
	print("%s · %d кадр. · %.2f кадр/с · p50 %.2f p95 %.2f p99 %.2f макс. %.2f · дольше 34 мс %d"%[H.NAMES[n],count,stats.fps,stats.p50,stats.p95,stats.p99,stats.max,slow])
	results.append(stats)
	if not stats.fps>0. or count<frames:failures+=1
	var record:=FileAccess.open(folder+"results.json",FileAccess.WRITE)
	record.store_string(JSON.stringify(saved,"\t"))
	record.close()
	var raw:=FileAccess.open(folder+"frames.json",FileAccess.WRITE)
	raw.store_string(JSON.stringify(stamps))
	raw.close()
