extends SceneTree
# Замеры кадров в том же окружении, что и у путей. Задание машин через -- 0 1 2 3 4 5
const Car = preload("res://train/car.gd")
const Ice = preload("res://ice/ice.gd")
const Atmosphere = preload("res://world/atmosphere.gd")
const Vehicle = preload("res://fleet/vehicle.gd")
const OUT := "/tmp/fg_fleet"
var camera := Camera3D.new()
var machine := Vehicle.new()
var weather = Atmosphere.new()
var car := Car.new()
var ice := Ice.new()

func _initialize():
	call_deferred("_preview")

func _preview():
	DirAccess.make_dir_recursive_absolute(OUT)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	root.add_child(weather)
	weather.settings(1, false)
	weather.follow(Vector3(5, 0, 3.2), 0.1, 10.1, 0, false)
	weather.update_sky(10.3, 0)
	var terrain := MeshInstance3D.new()
	terrain.mesh = BoxMesh.new()
	terrain.mesh.size = Vector3(377, 0.2, 396)
	terrain.position.y = -0.105
	root.add_child(terrain)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("deebf2")
	terrain.material_override = mat
	root.add_child(camera)
	camera.current = true
	camera.near = 0.049
	camera.far = 495
	root.add_child(machine)
	root.add_child(car)
	car.setup(0, 0, {}, true)
	root.add_child(ice)
	ice.setup(0, 0, 0.4, {}, true)
	var list := OS.get_cmdline_user_args()
	if list.is_empty():
		for i in 6:
			list.append(str(i))
	for arg in list:
		var id := int(arg)
		machine.position = Vector3(5.301, 0, 2.71)
		machine.setup(id)
		machine.set_driver(false)
		machine.tick(0.016, 0, false, 0.713)
		var d := machine.size_box().z
		var h := machine.size_box().y
		var factor := d * 0.864
		weather.update_sky(10.3, 0)
		await snap("outside%d" % id, Vector3(1.121 * factor, h * 0.923, -0.794 * factor), Vector3(0, h * 0.498, 0), 52)
		await snap("rear%d" % id, Vector3(0.875 * factor, h * 1.137, 1.027 * factor), Vector3(0, h * 0.491, 0), 54)
		machine.set_driver(true)
		var eye := machine.eye()
		machine.tick(0.016, 13.1, false, 0.461)
		await snap("ride%d" % id, eye, eye + Vector3(0, -0.081, -1), 76)
		await snap("panel%d" % id, eye, eye + Vector3(0, -0.432, -1), 72)
		if id >= 3:
			var target := Vector3(-3.236, 1.701, -1.164)
			for j in 35:
				machine.tick(0.016, 6.17, true, 0.621, target)
			await snap("work%d" % id, eye, target, 76)
			machine.set_driver(false)
			await snap("deployed%d" % id, Vector3(-1.321, 3.716, -6.849), Vector3(-1.524, 1.871, -0.312), 65)
			if id == 5:
				await snap("frame", Vector3(-4.913, 7.374, -7.344), Vector3(-4.783, 2.161, -0.681), 64)
			machine.set_driver(true, 0.1)
			weather.update_sky(2.1, 0)
			await snap("night%d" % id, eye, eye + Vector3(-0.2, -0.241, -1), 76)
		machine.set_driver(false)
	quit()

func snap(id: String, p: Vector3, at: Vector3, fov: float):
	camera.position = machine.position + p
	camera.look_at(machine.position + at, Vector3.UP)
	camera.fov = fov
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	image.save_png(OUT + "/" + id + ".png")
