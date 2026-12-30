extends SceneTree
## Видовые точки для сравнения отделки. Для прохождения есть отдельный
## сценарий station_trip без перемещения камеры вручную.
const Plan=preload("res://station/plan.gd")
var game
var out:=""
var check:=0
var n:=0

func _initialize():
	root.unfocusable=true
	root.mouse_passthrough=true
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true)
	call_deferred("go")

func shot(tag:String,eye:Vector3,target:Vector3,fov:float=63.) -> void:
	var p=game.player
	var dir:Vector3=(target-eye).normalized()
	p.warp(eye-Vector3.UP*1.619,atan2(-dir.x,-dir.z),asin(dir.y))
	p.camera.fov=fov
	p.hands.show_hands(false)
	game.ui.visible=false
	for i in 12:await process_frame
	await RenderingServer.frame_post_draw
	if tag.ends_with("vera"):print(game.route.local.state.actors.vera)
	var pic:=root.get_texture().get_image()
	if pic.save_png(out+tag+".png")!=OK:check+=1
	n+=1
	print(tag," ",p.position," ",game.prompt()," ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," вызовов")

func go() -> void:
	var args:=OS.get_cmdline_user_args()
	out="res://.cache/lens_"+(args[0] if not args.is_empty() else "current")+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	game=load("res://main.tscn").instantiate()
	game.test_mode=true
	root.add_child(game)
	game.set_process_input(false)
	game.run.save_path="user://station_test_camera.sav"
	game.begin(false)
	game.prefs.opts.motion=false
	game.prefs.opts.snow=false
	game.configure()
	var town=game.route.local
	for i in 22:await process_frame
	var front:=Vector3(5.42,1.66,6.42)
	var view:=Vector3(16.,1.911,.8)
	var along:=Vector3(6.76,1.692,8.36)
	var aim:=Vector3(13.45,1.92,-3.12)
	var shots=[
		["track",Vector3(4.28,1.62,6.11),Vector3(14.765,1.963,-4.424),71.],
		["corner",Vector3(14.04,1.62,-7.01),Vector3(27.251,1.651,-6.991),72.],
		["furnace",Vector3(5.076,1.651,8.48),Vector3(13.981,1.924,.133),70.],
		["arrival",along,aim,63.],["house",front,view,53.],
		["platform",Vector3(10.,1.692,7.44),Vector3(13.2,1.6,1.48),62.],
		["signal",Vector3(6.46,1.899,-11.94),Vector3(14.69,3.16,-9.61),61.],
		["hall",Vector3(13.523,1.669,.868),Vector3(16.55,1.42,.317),72.],
		["west",Vector3(18.86,1.677,2.822),Vector3(14.55,1.62,-.211),68.],
		["power",Vector3(14.,1.68,-1.92),Vector3(14.76,1.66,-4.55),64.],
		["mechanic",Plan.at(15.402,1.68,-10.07),Plan.at(17.357,1.482,-12.687),70.],
		["vera",Vector3(14.619,1.69,-.224),Vector3(16.401,1.59,-.206),34.],
		["timur",Plan.at(16.802,1.682,-10.536),Plan.at(16.638,1.61,-12.156),37.],
		["square",Vector3(21.33,1.687,-1.543),Vector3(27.231,2.025,-8.589),69.],
		["clearing",Vector3(24.61,1.649,-3.23),Vector3(33.192,1.778,5.715),71.],
		["walkway",Vector3(11.25,1.62,-6.891),Vector3(20.3,1.75,-7.),66.],
		["cedars",Vector3(18.86,1.62,-13.457),Vector3(23.,1.85,-23.825),67.],
		["tower",Vector3(23.63,1.61,-24.015),Vector3(31.99,2.97,-30.411),65.],
		["back",Vector3(16.53,1.651,-1.1),Vector3(20.82,1.706,-1.394),69.],
		["mill",Vector3(36.56,1.637,-2.14),Vector3(22.727,2.153,-5.24),70.]]
	for step in 3:
		if step==1:
			town.state.grid=true
			town.state.yard=true
			town.state.coil=true
			town.state.door.clock=true
			town.state.door.rear=true
			town.state.door.workshop=true
			game.run.d.restored[0]=true
			town.revision+=1
			for i in (38 if args.size()>1 else 462):await process_frame
		if step==2:
			game.run.d.clock=22.8
			game.run.d.weather=0
			game.route.air.update_sky(22.8,0)
			for i in 12:await process_frame
		for row in shots:
			if args.size()>1 and (not row[0] in args[1].split(",") or step==1):continue
			await shot(["before_","day_","night_"][step]+row[0],row[1],row[2],row[3])
	print(n," кадров, ",check," ошибок")
	game._exit_clean()

