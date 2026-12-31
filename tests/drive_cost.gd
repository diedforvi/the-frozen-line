extends "res://tests/cab_reading.gd"
## Один и тот же кадр с места водителя и 490 шагов добычи с разгоном.
## Не делаем снимков в измерительном окне. Настоящие интервалы рендера
## по монотонным часам отделены от игрового времени (--fixed-fps 60).
var scores:=[]

func go()->void:
	if DisplayServer.get_name()=="headless" or Engine.physics_ticks_per_second!=60:
		quit(2)
		return
	scene=load("res://main.tscn").instantiate()
	scene.test_mode=true
	root.add_child(scene)
	scene.set_process_input(false)
	scene.prefs.defaults()
	var opts:Dictionary=scene.prefs.opts
	opts.quality=1
	opts.snow=true
	opts.scale=.92
	opts.autosave=false
	opts.vsync=false
	scene.configure()
	Engine.max_fps=0
	session=scene.run
	session.save_path="user://crossing_138.sav"
	if not scene.begin(true) or session.d.riding!=5 or session.d.cleared!=138:
		printerr("Требуется исходное сохранение у № 138")
		quit(2)
		return
	session.save_path="user://bench_138.sav"
	player=scene.player
	smelter=session.d.stations[0]
	await _wait_ticks(115)
	await benchmark(150,false)
	await benchmark(584,true)
	var path:="res://.cache/cab_perf.json"
	var info={"version":ProjectSettings.get_setting("application/config/version"),"resolution":root.size,
		"device":RenderingServer.get_video_adapter_name(),"rows":scores,"error":failed,"mass_error":balance_err}
	FileAccess.open(path,FileAccess.WRITE).store_string(JSON.stringify(info,"\t"))
	quit(2 if failed!="" else 0)

func benchmark(count:int,drive:bool)->void:
	await RenderingServer.frame_post_draw
	var sec:float=session.d.elapsed
	var ice:float=session.d.mined
	var z:float=player.position.z
	var speed:=[]
	var series:=[]
	var calls:=[]
	var at:=Time.get_ticks_usec()
	var prev:=at
	if drive:
		Input.action_press("north")
		Input.action_press("primary")
	for k in count:
		if drive and k==490:
			Input.action_release("north")
			Input.action_release("primary")
		await RenderingServer.frame_post_draw
		var now:=Time.get_ticks_usec()
		var frame:float=(now-prev)*.001
		prev=now
		speed.append(frame)
		calls.append(int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
		series.append([frame,scene.route.current,calls[-1]])
	speed.sort()
	calls.sort()
	_inventory()
	var r={"drive":drive,"n":count,"p50":speed[count/2],"p95":speed[floori(count*.95)],"p99":speed[floori(count*.99)],
		"max":speed[-1],"fps":count*1000000./(prev-at),"over34":speed.filter(func(t):return t>34.).size(),
		"calls":calls[count/2],"time":session.d.elapsed-sec,"kg":session.d.mined-ice,"dist":z-player.position.z}
	print("Участок ",r)
	if absf(r.time-count/60.)>.001:_fail("Несовпадение шагов")
	if drive and (absf(r.dist-332.)>.6 or absf(r.kg-194203.72)>.05 or session.d.cleared!=138):
		_fail("Различается пробег")
	r.samples=series
	scores.append(r)
