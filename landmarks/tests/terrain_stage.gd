extends SceneTree
## Дальний план и склоны в отдельной сцене. Аргументы после -- задают
## папку снимков и названия ракурсов. Игровые слоты здесь не используются.
const Ridges=preload("res://landmarks/ridges.gd")
const Air=preload("res://world/atmosphere.gd")
const PREVIEW="res://landmarks/tests/qa.tmp/terrain/"
var sky:=Air.new()
var view:=Camera3D.new()
var model: Node3D
var terrain:=Node3D.new()
var raw:=false
var directory:=PREVIEW
var selected:=PackedStringArray()
var errors:=0

func _initialize() -> void:
	if DisplayServer.get_name()!="headless":
		root.unfocusable=true
		root.mouse_passthrough=true
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true)
	run.call_deferred()

func run() -> void:
	selected=OS.get_cmdline_user_args()
	if not selected.is_empty():
		directory=PREVIEW+selected[0].get_file()+"/"
		selected.remove_at(0)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(directory))
	root.add_child(sky)
	root.add_child(view)
	view.fov=76.
	view.far=496.
	view.near=.049
	view.current=true
	sky.settings(1,false)
	sky.mountains.visible=false
	raw=selected.has("raw")
	if raw:
		selected.erase("raw")
		var scene=load(PREVIEW+"alps.scn")
		if not scene:
			quit(2)
			return
		model=scene.instantiate()
	else:
		model=Ridges.new()
		root.add_child(terrain)
		for j in range(-4,5):
			var part:=Node3D.new()
			part.position.z=j*60.-20.
			terrain.add_child(part)
			Ridges.slopes(part,2 if selected.has("cliff") else 0,true)
		var floor_mesh:=MeshInstance3D.new()
		floor_mesh.mesh=BoxMesh.new()
		floor_mesh.mesh.size=Vector3(98.,2.,390.)
		floor_mesh.position=Vector3.DOWN
		terrain.add_child(floor_mesh)
		selected.erase("cliff")
	root.add_child(model)
	await pose("start",1.05,.094)
	await pose("north",.25,.25)
	await pose("west",1.42,.235)
	await pose("east",-1.42,.235)
	await pose("south",2.92,.235)
	await pose("sunset",1.42,.253,17.69)
	await pose("sunrise",1.42,.253,6.45)
	await pose("night",1.42,.253,22.69)
	await pose("fog",1.42,.253,9.2,3)
	view.fov=37.
	await pose("detail",.35,.385,9.33)
	await pose("detail_sunset",.35,.385,17.68)
	await pose("detail_peak",2.15,.42,9.45)
	terrain.queue_free()
	model.queue_free()
	view.queue_free()
	sky.queue_free()
	await process_frame
	await process_frame
	print("Проверка гор ",directory,"  ошибок ",errors)
	quit(1 if errors else 0)

func pose(key: String,yaw:float,pitch:float,hour:float=9.2,weather:int=0) -> void:
	if not selected.is_empty() and not selected.has(key):
		return
	view.position=Vector3(4.18,1.617,7.15)
	view.rotation=Vector3(pitch,yaw,0)
	if raw:
		model.position=Vector3(view.position.x*.9,0.,view.position.z*.993)
	else:
		model.follow(view.position)
	sky.wind=.91 if weather else .22
	sky.follow(view.position,.31,hour,weather,false)
	for i in 4:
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

