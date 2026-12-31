extends "res://landmarks/tests/iney.gd"
## Игровой маршрут с реальной секцией, постройками и светофильтрами.
## Камера заменяет голову игрока. Содержимое окон пользователя не читается.
const Route=preload("res://world/route.gd")
const FOLDER:="res://landmarks/tests/qa.tmp/iney/"
var route
var eye:=Camera3D.new()
var output:=FOLDER
var choices:=PackedStringArray()

func _run() -> void:
	choices=OS.get_cmdline_user_args()
	if not choices.is_empty():
		output=output.path_join(choices[0].get_file())+"/"
		choices.remove_at(0)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))
	var ignore:=FileAccess.open("res://landmarks/tests/qa.tmp/.gdignore",FileAccess.WRITE)
	if ignore:ignore.close()
	run=Session.new()
	run.save_path="user://iney_landmarks_route.sav"
	root.add_child(eye)
	eye.far=496.
	eye.fov=76.
	eye.near=.049
	eye.current=true
	await _load()
	rays()
	await _pose("station",Vector3(4.18,1.617,7.15),Vector3(13.4,2.426,1.85))
	await _pose("trolley",Vector3(10.113,1.617,7.327),Vector3(13.534,1.182,6.561))
	await _pose("letter",Vector3(12.067,1.617,6.217),Course.NODES.box0)
	await _pose("stack",Vector3(30.276,1.617,2.52),Course.NODES.box1)
	await _pose("seal",Vector3(31.188,1.617,2.174),Course.NODES.box1)
	await _pose("freight",Vector3(10.814,1.617,-20.256),Vector3(17.16,1.596,-23.21))
	await _pose("wheel",Vector3(14.845,1.617,-22.148),Course.NODES.box2)
	await _pose("tower",Vector3(22.09,1.617,-24.779),Vector3(31.988,4.52,-30.09))
	await _pose("gauge",Vector3(27.737,1.617,-30.029),Vector3(29.955,1.655,-30.278))
	await _pose("stamp",Vector3(28.767,1.617,-30.109),Course.NODES.tower)
	await _pose("mittens",Vector3(29.414,1.617,-27.555),Vector3(30.575,1.389,-28.716))
	await _pose("red",Vector3(6.871,1.617,-4.573),Vector3(12.455,2.476,-8.796))
	await _pose("key",Vector3(11.559,1.617,-9.097),Course.NODES.key)
	await _pose("cold",Vector3(7.556,1.617,2.663),Vector3(13.662,2.765,-6.561),23.62)
	course.open("tower")
	course.open("box1")
	course.reply("take_box")
	course.reply("unseal")
	course.open("bench")
	course.reply("fit")
	run.car_data(0).powered=true
	course.open("board")
	course.reply("connect")
	for i in 12:_step(.084)
	await _pose("open",Vector3(31.023,1.617,2.34),Vector3(32.61,1.376,2.05))
	await _pose("ready",Vector3(11.53,1.617,-9.219),Course.NODES.key)
	course.open("key")
	course.reply("call")
	for digit in course.message():course.reply("pulse"+digit)
	course.reply("confirm_key")
	course.reply("signal")
	for i in 20:_step(.075)
	_green()
	await _pose("green",Vector3(6.871,1.617,-4.573),Vector3(12.455,2.476,-8.796))
	await _pose("warm",Vector3(7.556,1.617,2.663),Vector3(13.662,2.765,-6.561),23.62)
	await _pose("lamp",Vector3(10.489,1.617,7.227),Vector3(13.534,1.182,6.561),23.62)
	await _pose("tube",Vector3(22.09,1.617,-24.779),Vector3(31.988,4.52,-30.09),23.62)
	await _pose("mark",Vector3(27.737,1.617,-30.029),Vector3(29.955,1.655,-30.278),23.62)
	await _pose("warehouse",Vector3(10.814,1.617,-20.256),Vector3(17.16,1.596,-23.21),23.62)
	_check(run.write_save(),"Сохранение станции")
	route.free()
	run=Session.new()
	run.save_path="user://iney_landmarks_route.sav"
	_check(run.load_save(),"Загрузка станции")
	await _load(true)
	_lids(1)
	_green()
	rays()
	await _pose("reload",Vector3(6.871,1.617,-4.573),Vector3(12.455,2.476,-8.796))
	route.free()
	eye.free()
	await process_frame
	await process_frame
	for suffix in ["",".tmp",".bak",".bad"]:
		if FileAccess.file_exists(run.save_path+suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(run.save_path+suffix))
	print("Проверка двора в игре ",tests,", ошибок ",errors)
	quit(1 if errors else 0)

func _load(reloaded:bool=false) -> void:
	route=Route.new()
	root.add_child(route)
	route.setup(run)
	route.settings(1,false)
	course=route.local
	if not reloaded:course.state.seal=1
	eye.position=Vector3(6.966,1.617,-5.012)
	route.sync(eye.position,.05,true)
	var base:Node3D=route.land.station
	section=base.get_parent()
	yard=base.depot
	site=base.site
	await physics_frame
	await physics_frame
	_step(.02)

func _step(dt:float) -> void:
	route.sync(eye.position,dt)

func _pose(key:String,pt:Vector3,target:Vector3,hour:float=9.2) -> void:
	if choices.size() and key not in choices:return
	eye.position=pt
	eye.look_at(target)
	run.d.clock=hour
	for i in 5:
		_step(.036)
		await process_frame
	if DisplayServer.get_name()=="headless":return
	await RenderingServer.frame_post_draw
	var pic:=root.get_texture().get_image()
	_check(pic.save_png(output+key+".png")==OK,"Кадр "+key)
	print(key," ",int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))," вызовов   ",
		int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))," треугольников")
