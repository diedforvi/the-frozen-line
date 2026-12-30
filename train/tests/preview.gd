extends SceneTree
# Экранные проверки сеток без ледяной оболочки. Запуск из корня проекта.
const Car = preload("res://train/car.gd")
var camera: Camera3D
var car
const OUT := "/tmp/fg_train"
func _initialize():
	call_deferred("_preview")

func _preview():
	DirAccess.make_dir_recursive_absolute(OUT)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("a6cfe1")
	env.background_energy_multiplier = 1.1
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("b8daff")
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 4.0
	env.ambient_light_energy = 0.79
	env.reflected_light_source = Environment.REFLECTION_SOURCE_BG
	root.world_3d.environment = env
	var sun := DirectionalLight3D.new()
	root.add_child(sun)
	sun.rotation_degrees = Vector3(-39.6, 39.5, 0)
	sun.light_energy = 1.63
	sun.light_color = Color("ffe6c8")
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 80
	sun.shadow_bias = 0.042
	var snow := MeshInstance3D.new()
	snow.mesh = BoxMesh.new()
	snow.mesh.size = Vector3(80, 0.2, 80)
	snow.position.y = -0.105
	root.add_child(snow)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("deebf2")
	snow.material_override = mat
	camera = Camera3D.new()
	root.add_child(camera)
	camera.current = true
	camera.near = 0.05
	camera.far = 110
	camera.fov = 63
	var list := OS.get_cmdline_user_args()
	if list.is_empty():
		list.append("0")
	for value in list:
		var type := int(value)
		car = Car.new()
		root.add_child(car)
		car.setup(0 if type == 0 else 17 + type, type, {}, true)
		await snap("exterior%d" % type, Vector3(9.8, 3.09, 6.72), Vector3(0, 1.87, 0.63), 61)
		if type == 0:
			await snap("handle", Vector3(4.596, 1.644, 6.398), Vector3(1.48, 1.947, 5.761), 65)
			await snap("postal", Vector3(6.31, 1.643, 2.98), Vector3(1.479, 1.907, 0.661), 64)
			await snap("tail", Vector3(4.668, 3.899, 13.635), Vector3(0.422, 1.997, 8.812), 60)
		if type == 7:
			await snap("engine", Vector3(3.89, 1.491, -13.721), Vector3(0.21, 2.012, -8.13), 58)
		car.state.open = true
		car.refresh()
		car.update_ramp(null)
		await create_timer(0.76).timeout
		await snap("entry%d" % type, Vector3(4.27, 1.637, 5.916), Vector3(0.218, 1.766, 5.777), 69)
		await snap("interior%d" % type, Vector3(0.293, 2.479, 5.773), Vector3(-0.174, 2.113, -2.251), 74)
		var lp: Vector3 = car.loot_pos()
		await snap("pickup%d" % type, Vector3(0, 2.465, lp.z + (0.678 if type != 5 else -0.746)), lp, 71)
		if type == 7:
			await snap("cabin", Vector3(-0.201, 2.463, -5.788), Vector3(0.047, 2.104, -8.795), 71)
		if type == 0 or type == 5:
			var d: float = car.L.direction(type)
			await snap("archive%d" % type, Vector3(-0.016, 2.476, 5.717 * d), car.secret_pos(), 74)
			car.state.secret = true
			car.refresh()
			await create_timer(0.82).timeout
			await snap("secret%d" % type, Vector3(0, 2.458, 6.368 * d), car.bonus_pos(), 74)
		car.queue_free()
		await process_frame
	quit()

func snap(id: String, p: Vector3, at: Vector3, fov: float):
	camera.position = p
	camera.look_at(at, Vector3.UP)
	camera.fov = fov
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	image.save_png(OUT + "/" + id + ".png")
