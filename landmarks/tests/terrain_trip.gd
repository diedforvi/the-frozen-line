extends SceneTree
## Камера в игре на уровне глаз без рук и интерфейса для проверки контуров,
## стыков участков и освещения. Отдельная сессия живёт только в памяти.
const Route = preload("res://world/route.gd")
const Session = preload("res://core/session.gd")
var route := Route.new()
var session := Session.new()
var eye := Camera3D.new()
var directory := "res://landmarks/tests/qa.tmp/terrain/"
var choices := PackedStringArray()
var errors := 0

func _initialize() -> void:
	if DisplayServer.get_name()!="headless":
		root.unfocusable=true
		root.mouse_passthrough=true
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true)
	run.call_deferred()

func run() -> void:
	choices = OS.get_cmdline_user_args()
	if not choices.is_empty():
		directory=directory.path_join(choices[0].get_file())+"/"
		choices.remove_at(0)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(directory))
	var ignore := FileAccess.open("res://landmarks/tests/qa.tmp/.gdignore",FileAccess.WRITE)
	if ignore:
		ignore.close()
	session.save_path="user://terrain_test_only.sav"
	root.add_child(route)
	route.setup(session)
	route.settings(1,false)
	root.add_child(eye)
	eye.far=496.
	eye.fov=76.
	eye.near=.049
	eye.current=true
	await _pose("start",Vector3(4.18,1.617,7.15),1.05,.094)
	await _pose("right",Vector3(4.18,1.617,7.15),.25,.25)
	await _pose("side",Vector3(4.18,1.617,7.15),-1.42,.235)
	await _pose("ridge",Vector3(4.18,1.617,7.15),1.42,.253)
	await _pose("view",Vector3(4.18,1.617,7.15),2.52,.213)
	await _pose("sunset",Vector3(4.18,1.617,7.15),1.42,.253,17.69)
	await _pose("sunrise",Vector3(4.18,1.617,7.15),1.42,.253,6.45)
	await _pose("night",Vector3(4.18,1.617,7.15),1.42,.253,22.69)
	await _pose("fog",Vector3(4.18,1.617,7.15),1.42,.253,9.2,3)
	await _pose("forest",Vector3(4.18,1.617,-1359.),.44,.224)
	await _pose("valley",Vector3(6.6,1.617,-2123.2),-1.11,.43)
	await _pose("bridge",Vector3(9.4,1.617,-3557.),-1.24,.124)
	await _pose("bridge_bank",Vector3(9.1,1.617,-3491.),-.337,.125)
	await _pose("yards",Vector3(7.21,1.617,-4219.4),-1.143,.174)
	await _pose("cirque",Vector3(5.43,1.617,-5631.7),1.293,.17)
	await _pose("portal",Vector3(8.43,1.617,-6366.17),.25,.07)
	await _pose("lake",Vector3(9.34,1.617,-7854.2),-1.48,.21)
	await _pose("reflection",Vector3(16.29,1.617,-9584.32),-1.198,.16,17.33)
	await _pose("engine",Vector3(5.4,1.617,-9998.51),-2.441,.122)
	route.queue_free()
	eye.queue_free()
	await process_frame
	await process_frame
	print("Проверка гор ",directory,"  ошибок ",errors)
	quit(1 if errors else 0)

func _pose(key: String,p: Vector3,yaw: float,pitch: float,hour: float=9.2,weather: int=0) -> void:
	if not choices.is_empty() and not choices.has(key):
		return
	eye.position=p
	eye.rotation=Vector3(pitch,yaw,0)
	session.d.clock=hour
	session.d.weather=weather
	route.air.wind=.91 if weather else .22
	route.sync(p,.31,true)
	for j in 10:
		route.sync(p,.017)
		await process_frame
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		var shot:=root.get_texture().get_image()
		if shot.save_png(directory+key+".png")!=OK:
			errors+=1
			push_error("Не удалось записать "+key)
		var frames:int=Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		var triangles:int=Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
		print(key,"  вызовы ",frames,"  треугольники ",triangles)

