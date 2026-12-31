extends SceneTree
const Capture = preload("res://ice/tests/capture.gd")
## Same train and light for each material. Cut the side after a comparison frame.
const Ice = preload("res://ice/ice.gd")
const Car = preload("res://train/car.gd")
const Weather = preload("res://world/atmosphere.gd")
var eye := Camera3D.new()

func _init() -> void:
	if DisplayServer.get_name()!="headless":
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true)
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_MOUSE_PASSTHROUGH,true)
	exercise.call_deferred()

func exercise() -> void:
	var sky := Weather.new()
	root.add_child(sky)
	sky.settings(1,false)
	sky.update_sky(9.2,0)
	root.add_child(eye)
	eye.fov = 69
	eye.position = Vector3(5.5,1.9,7.6)
	eye.look_at(Vector3(1.51,1.97,5.6))
	var train := Car.new()
	root.add_child(train)
	train.setup(0,0,{},true)
	var ice := Ice.new()
	root.add_child(ice)
	ice.setup(0,0,0.84,{},true)
	ice.dig(Vector3(2.66,1.88,5.8), Vector3(.56,.61,.85), 1300.,Vector3(-1,.05,-.2))
	ice.flush_mesh()
	for k in 6:
		ice._kind = k
		for body in ice._chunks.values():
			body.get_child(0).material_override = ice._material()
		for _frame in 5: await process_frame
		if DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
			Capture.save(root, "kind%d" % k)
	ice.queue_free()
	train.queue_free()
	sky.queue_free()
	await process_frame
	quit()
