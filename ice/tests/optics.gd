extends SceneTree
## Вид от первого лица с реальными моделями, освещением и положением камеры.
## Окно не принимает ввод. Между парными снимками меняются только материалы
## льда и разлетающиеся осколки. Для сравнения нужна локальная копия шейдера.

const Ice = preload("res://ice/ice.gd")
const Catalog = preload("res://core/catalog.gd")
const Weather = preload("res://world/atmosphere.gd")
const Landscape = preload("res://world/landscape.gd")
const Car = preload("res://train/car.gd")
const Hands = preload("res://hands/viewmodel.gd")
const OUT := "res://ice/tests/qa.tmp/optics/"
const OLD := "res://ice/tests/qa.tmp/old/ice/"
const EYE := Vector3(4.18,1.669,7.15)
const HANDLE := Vector3(1.63,1.88,5.8)
var stage := SubViewport.new()
var camera := Camera3D.new()
var sky := Weather.new()
var land := Landscape.new()
var hands := Hands.new()
var ice := Ice.new()
var car := Car.new()
var distant: Array[Ice] = []
var args := OS.get_cmdline_user_args()
var paired := false
var perf := false
var reference := {}
var baseline_shadow := false
var flakes: Array[Node3D] = []
var errors := 0

func _init() -> void:
	if DisplayServer.get_name()!="headless":
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true)
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_MOUSE_PASSTHROUGH,true)
		paired = args.has("compare")
		perf = args.has("perf")
	run.call_deferred()

func run() -> void:
	seed(72781)
	var path := ProjectSettings.globalize_path(OUT)
	DirAccess.make_dir_recursive_absolute(path)
	var marker := FileAccess.open("res://ice/tests/qa.tmp/.gdignore",FileAccess.WRITE)
	if marker:
		marker.close()
	if args.has("reference"):
		_capture_reference()
		return
	if paired:
		for name in ["glacier.gdshader","quarry.gdshader","shards.gd"]:
			if not FileAccess.file_exists(OLD+name):
				push_error("Нет материала для сравнения "+name)
				quit(1)
				return
		baseline_shadow = FileAccess.get_file_as_string(OLD+"glacier.gdshader").contains("depth_prepass_alpha")
	stage.size = Vector2i(1440,900) if not args.has("small") else Vector2i(960,600)
	stage.msaa_3d = Viewport.MSAA_2X
	stage.gui_disable_input = true
	stage.own_world_3d = true
	stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(stage)
	if perf:
		RenderingServer.viewport_set_measure_render_time(stage.get_viewport_rid(),true)
	stage.add_child(sky)
	stage.add_child(land)
	stage.add_child(camera)
	stage.add_child(car)
	stage.add_child(ice)
	camera.add_child(hands)
	sky.settings(1,false)
	camera.fov = 76.
	camera.near = .055
	camera.far = 600.
	camera.current = true
	hands.equip(0,true)
	car.setup(0,0,{},true)
	land.tick(EYE,false,true)
	for j in range(1,10):
		var far := Car.new()
		far.position.z = -20.*j
		stage.add_child(far)
		far.setup(j,Catalog.car(j),{},j==1)
		var field := Ice.new()
		field.position.z = -20.*j
		stage.add_child(field)
		field.setup(j,Catalog.sort_id(j),Catalog.thickness(j),{},j==1)
		distant.append(field)
	if not args.has("types"):
		await _first()
	if not args.has("quick"):
		await _materials()
	if not args.has("quick") and not args.has("types"):
		await _bedrock()
	stage.queue_free()
	await process_frame
	await process_frame
	print("Проверка оптики завершена. Ошибок ",errors)
	quit(1 if errors else 0)

func _capture_reference() -> void:
	# Снимок хранится в исключённой из экспорта рабочей папке. Обе версии
	# будут сняты одной камерой с одним и тем же светом, вагоном и инструментом.
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OLD))
	for filename in ["glacier.gdshader","quarry.gdshader","optics.gdshaderinc",
			"shards.gd","shard.gdshader","powder.gdshader"]:
		var data := FileAccess.get_file_as_string("res://ice/"+filename)
		var out := FileAccess.open(OLD+filename,FileAccess.WRITE)
		if not out or data.is_empty():
			errors+=1
		else:
			out.store_string(data.replace("res://ice/",OLD))
			out.close()
	for file in ["pressure.res","rime.res"]:
		var code := DirAccess.copy_absolute(ProjectSettings.globalize_path("res://ice/"+file),
			ProjectSettings.globalize_path(OLD+file))
		if code!=OK:
			errors+=1
	print("Контрольный образ ",OLD,", ошибок ",errors)
	for item in [stage,camera,sky,land,hands,ice,car]:
		item.free()
	quit(1 if errors else 0)

func _first() -> void:
	ice.setup(0,Catalog.sort_id(0),Catalog.thickness(0),{},true)
	await physics_frame
	var start := EYE-Basis.from_euler(Vector3(.094,1.05,0.)).z*3.
	await _frame("01-start",EYE,start,9.2,true)
	var ray := PhysicsRayQueryParameters3D.create(EYE,start,2)
	var hit := camera.get_world_3d().direct_space_state.intersect_ray(ray)
	if hit.is_empty():
		push_error("Первый удар не попал в лёд")
		errors += 1
		return
	var kg := ice.dig(hit.position,Catalog.TOOLS[0][4],34.)
	ice.flush_mesh()
	await physics_frame
	_burst(hit.position,hit.normal,kg,6)
	await _frame("02-first",EYE,start,9.2)
	if args.has("sequence"):
		hands.show_hands(false)
		for i in 6:
			await _frame("chips-%d"%i,Vector3(3.41,1.722,6.469),hit.position,9.2)
			for j in 7:
				for cluster in flakes:
					cluster._physics_process(1./60.)
		hands.show_hands(true)
	_clear_flakes()
	var closer := Vector3(3.017,1.682,6.049)
	await _frame("03-near",closer,HANDLE,9.2,true)
	ice.dig(hit.position-Vector3.RIGHT*.24,Vector3(.32,.33,.31),31.)
	ice.flush_mesh()
	await _frame("04-open",EYE,HANDLE,9.2)
	await _frame("05-sunset",Vector3(6.34,1.73,10.43),Vector3(.81,2.38,1.14),17.84)
	await _frame("06-night",EYE,HANDLE,22.53)
	hands.show_hands(false)
	await _frame("07-route",Vector3(9.8,2.26,13.85),Vector3(.1,2.55,-4.),9.2,true)
	hands.show_hands(true)

func _materials() -> void:
	ice.setup(0,0,1.473,{},true)
	hands.equip(3,true)
	var eye := Vector3(5.48,1.669,7.292)
	var at := Vector3(2.98,1.738,5.618)
	ice.dig(at,Vector3(1.007,.71,.745),340.,Vector3(-1.,.04,-.376))
	ice.flush_mesh()
	for k in 6:
		ice._kind = k
		await _frame("kind-%d"%k,eye,at,9.2,k==0)
		if args.has("close"):
			await _frame("detail-%d"%k,Vector3(4.129,1.661,6.419),Vector3(3.,1.882,5.81),9.2)
	ice._kind = 2
	var kg := ice.dig(Vector3(2.933,1.724,6.592),Vector3(.87,.75,.66),115.)
	ice.flush_mesh()
	await physics_frame
	_burst(Vector3(2.933,1.724,6.592),Vector3.RIGHT,kg,9)
	await _frame("08-fragments",Vector3(4.89,1.67,7.31),Vector3(2.91,1.717,6.393),9.2,true)
	_clear_flakes()

func _bedrock() -> void:
	hands.equip(6,true)
	ice.setup(0,2,2.73,{},true)
	var camera_pos := Vector3(7.7,1.67,7.99)
	await _frame("09-wall",camera_pos,HANDLE,9.2)
	ice.dig(Vector3(4.03,1.671,6.55),Vector3(2.873,1.37,1.34),2600.,Vector3(-1.,0.,-.32))
	ice.flush_mesh()
	await _frame("10-bore",camera_pos,HANDLE,9.2)
	hands.show_hands(false)
	ice.position = Vector3(0.,0.,20.)
	ice.setup_quarry(-1,2,1,{},true)
	await _frame("11-grotto",Vector3(1.54,1.85,9.83),Vector3(0.,2.71,16.),9.2,true)
	ice.dig(ice.position + Vector3.UP*1.12, Vector3(7.2,2.24,1.26),30000.)
	ice.flush_mesh()
	await _frame("12-tunnel",Vector3(6.2,1.47,20),Vector3(-4.2,1.45,20),9.2)

func _burst(at: Vector3,n: Vector3,kg: float,ticks: int) -> void:
	for former in ([false,true] if paired else [false]):
		var script = load(OLD+"shards.gd") if former else Ice.Shards
		var burst = script.new()
		ice.add_child(burst)
		burst.global_position=at
		seed(592861)
		burst.launch(n,kg,Ice.COLORS[ice._kind])
		burst.set_physics_process(false)
		for frame in ticks:
			burst._physics_process(1./60.)
		flakes.append(burst)

func _clear_flakes() -> void:
	for part in flakes:
		part.free()
	flakes.clear()

func _appearance(field: Ice,former: bool) -> void:
	var mat := field._material()
	if former:
		if not reference.has(mat):
			var copy := mat.duplicate()
			var quarry := field._field_type==Ice.Quarry
			copy.shader = load(OLD+("quarry.gdshader" if quarry else "glacier.gdshader"))
			copy.set_shader_parameter("ice_tint",Ice.COLORS[field._kind])
			copy.set_shader_parameter("cloudiness",Ice.CLOUDS[field._kind])
			copy.set_shader_parameter("micro_air",Ice.AIR[field._kind])
			copy.set_shader_parameter("kind",field._kind)
			for map in ["pressure","rime"]:
				if FileAccess.file_exists(OLD+map+".res"):
					copy.set_shader_parameter(map,load(OLD+map+".res"))
			reference[mat] = copy
		mat = reference[mat]
	for node in field._chunks.values():
		node.get_child(0).material_override = mat
		node.get_child(0).cast_shadow = 0 if former and not baseline_shadow and field._field_type!=Ice.Quarry else 1
	if field._proxy!=null:
		field._proxy.material_override = mat
		field._proxy.cast_shadow = 0 if former and not baseline_shadow else 1

func _frame(key: String,eye: Vector3,target: Vector3,hour: float,measure := false) -> void:
	if args.has("only") and not args.has(key):
		return
	if perf and not measure:
		return
	camera.look_at_from_position(eye,target)
	sky.follow(eye,.17,hour,0,false)
	land.tick(eye,sky.daylight<.52)
	hands.set_light(sky.daylight)
	hands.pose(.12,.0,false,Vector2.ZERO,true)
	if DisplayServer.get_name()=="headless":
		await process_frame
		return
	for former in ([true,false] if paired else [false]):
		var label := key+("-before" if former else "-after")
		_appearance(ice,former)
		for field in distant:
			_appearance(field,former)
		for j in flakes.size():
			flakes[j].visible = (j==1)==former
		for frame in (18 if perf else 6):
			await RenderingServer.frame_post_draw
		if perf:
			await _measure(label)
		else:
			var file := ProjectSettings.globalize_path(OUT+label+".png")
			if stage.get_texture().get_image().save_png(file)!=OK:
				push_error("Ошибка вывода "+file)
				errors+=1

func _measure(label: String) -> void:
	var rid := stage.get_viewport_rid()
	var gpu := PackedFloat32Array()
	var cpu := PackedFloat32Array()
	var elapsed := PackedFloat32Array()
	var begin := Time.get_ticks_usec()
	for frame in 64:
		await RenderingServer.frame_post_draw
		var t := Time.get_ticks_usec()
		gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
		cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(rid))
		elapsed.append(float(t-begin)*.001)
		begin=t
	gpu.sort()
	cpu.sort()
	elapsed.sort()
	print("%-21s GPU %5.2f/%5.2f  CPU %5.2f/%5.2f  wall %5.2f/%5.2f мс" % [label,
		gpu[32],gpu[60],cpu[32],cpu[60],elapsed[32],elapsed[60]])
