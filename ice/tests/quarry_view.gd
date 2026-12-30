extends SceneTree
## Стационарные виды полигона в отдельной сцене без ввода и сохранений.
const Capture = preload("res://ice/tests/capture.gd")
const Landscape = preload("res://world/landscape.gd")
const Atmosphere = preload("res://world/atmosphere.gd")
const Ice = preload("res://ice/ice.gd")
const ORIGIN := Vector3(0.,0.,20.)
var stage := SubViewport.new()
var camera := Camera3D.new()
var sky := Atmosphere.new()

func _init() -> void:
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true)
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_MOUSE_PASSTHROUGH,true)
	exercise.call_deferred()

func exercise() -> void:
	stage.size = Vector2i(1056,660)
	stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	stage.msaa_3d = Viewport.MSAA_2X
	stage.own_world_3d = true
	root.add_child(stage)
	stage.add_child(sky)
	sky.settings(1,false)
	sky.update_sky(9.2,0)
	var terrain := Landscape.new()
	stage.add_child(terrain)
	terrain.tick(ORIGIN,false,true)
	camera.fov = 69.
	stage.add_child(camera)
	camera.current = true
	var ice := Ice.new()
	ice.position = ORIGIN
	stage.add_child(ice)
	for id in 5:
		ice.setup_quarry(-1,[0,2,5,4,3][id],id,{},true)
		var eye := Vector3(11.9,2.4,11.3)
		var at := Vector3(0,2.8,20)
		match id:
			1:
				eye = Vector3(1.54,1.85,8.94)
				at = Vector3(.0,2.4,16)
			2:
				eye = Vector3(12.4,2.06,22.58)
			3:
				eye = Vector3(9.45,1.76,23.64)
				at = Vector3(2.,2.58,20.5)
			4:
				eye = Vector3(8.67,13.3,15.87)
				at = Vector3(.0,4.52,20)
		await picture("quarry-%d" % id,eye,at)
		if id==1:
			ice.dig(ORIGIN+Vector3.UP*1.12,Vector3(7.2,2.24,1.26),30000.)
			ice.flush_mesh()
			await picture("quarry-tunnel",Vector3(6.2,1.47,20),Vector3(-4.2,1.45,20))
	stage.queue_free()
	await process_frame
	quit()

func picture(label: String,eye: Vector3,at: Vector3) -> void:
	camera.position = eye
	camera.look_at(at)
	sky.follow(eye,.2,9.2,0,false)
	for frame in 5:
		await process_frame
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		Capture.save(stage,label)
