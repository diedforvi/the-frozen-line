extends SceneTree
var game
const N=140
var rounds=0
func _initialize():
	call_deferred("go")
func go():
	game=load("res://main.tscn").instantiate()
	game.test_mode=true
	root.add_child(game)
	game.prefs.opts.vsync=false
	game.prefs.opts.quality=1
	game.prefs.opts.scale=.92
	game.configure()
	Engine.max_fps=0
	game.begin(false)
	game.ui.prefs.opts.fps=true
	print("OS ",OS.get_name()," screen ",DisplayServer.window_get_size()," viewport ",root.size," mode ",DisplayServer.window_get_vsync_mode())
	await test("spawn")
	game.player.warp(Vector3(5.,.04,7.),.16,.0)
	await test("along")
	if OS.has_environment("DIAGNOSE"):
		var air=game.route.air
		game.ui.hide()
		await test("no hud")
		game.player.hands.show_hands(false)
		await test("no hands")
		game.route.land.hide()
		await test("no land")
		air.sun.shadow_enabled=false
		await test("no shadows")
		air.draw_snow=false
		await test("no snow")
		for f in game.route.fields.values(): f.hide()
		await test("no ice")
		game.route.train.hide()
		await test("no train")
		air.mountains.hide()
		await test("no mountains")
	else:
		game.prefs.opts.quality=0
		game.prefs.opts.scale=.78
		game.configure()
		Engine.max_fps=0
		await test("eco")
		game.player.warp(Vector3(4.18,.05,7.15),1.05,.094)
		await test("eco start")
		game.player.warp(Vector3(4.18,.05,7.15),-2.6,.0)
		await test("eco station")
	quit()
func test(tag:String):
	for i in range(72): await process_frame
	var stamp=Time.get_ticks_usec()
	var samples=[]
	var cpu=[]
	var elapsed=0.
	for i in range(N):
		await process_frame
		var now=Time.get_ticks_usec()
		var dt=now-stamp
		elapsed+=dt
		samples.append(dt)
		cpu.append(Performance.get_monitor(Performance.TIME_PROCESS)*1000.)
		stamp=now
	samples.sort()
	cpu.sort()
	print("%s %.2f fps  p50 %.2fms p95 %.2fms p99 %.2fms main %.2fms  calls %d  prim %d mem %.0f MB" % [tag,1e6*N/elapsed,samples[N/2]*.001,samples[int(N*.95)]*.001,samples[int(N*.99)]*.001,cpu[N/2],Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1e6])

