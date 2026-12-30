extends SceneTree
const Capture = preload("res://ice/tests/capture.gd")
## Run with a window for GPU screenshots or --headless for physics-only checks.
const Ice = preload("res://ice/ice.gd")

var scene := Node3D.new()
var camera := Camera3D.new()
var physical := DisplayServer.get_name() != "headless"
var err := 0

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	root.add_child(scene)
	_setup_scene()
	var ice := Ice.new()
	scene.add_child(ice)
	var t := Time.get_ticks_usec()
	ice.setup(0, 0, 0.4, {}, true)
	print("detail took ", (Time.get_ticks_usec()-t)/1000.0, "ms")
	var proof := Ice.new()
	scene.add_child(proof)
	proof.position.z = -20.0
	t = Time.get_ticks_usec()
	proof.setup(1, 2, 1.75, {}, false)
	print("far took ", (Time.get_ticks_usec()-t)/1000.0, "ms")
	proof.prewarm()
	while not proof.is_warm():
		await process_frame
	print("prewarm wall time ", (Time.get_ticks_usec()-t)/1000.0, "ms")
	t = Time.get_ticks_usec()
	proof.promote()
	print("promote took ", (Time.get_ticks_usec()-t)/1000.0, "ms")
	await physics_frame
	await physics_frame
	var handle := Vector3(1.63, 1.88, 5.80)
	_check(ice.has_ice(handle), "handle initially covered")
	var hit := _ray(Vector3(4.2, 1.88, 5.8), Vector3(1.51, 1.88, 5.8))
	_check(not hit.is_empty(), "starting ray hits")
	if not hit.is_empty():
		print("ray ", hit)
		_check(hit.collider.get_meta("ice_id") == 0, "correct collider ID")
		_check(hit.normal.x > 0.75, "surface normal facing player")
		_check(absf(hit.position.x - 2.08) < .15, "nearest surface")
		await _photo("01-start", Vector3(4.22, 1.69, 7.15), Vector3(1.95, 1.8, 5.8))
		await _photo("02-side", Vector3(10, 2.6, 12.5), Vector3(0, 1.75, 0))
		t = Time.get_ticks_usec()
		var mined := ice.dig(hit.position, Vector3(.31,.30,.30), 34.)
		print("first cut ", mined, "kg in ", (Time.get_ticks_usec()-t)/1000.0, "ms")
		ice.shards(hit.position, hit.normal, mined)
		_check(mined > 2.0 and mined < 8.0, "first cut volume")
		_check(ice.dig(hit.position, Vector3(.31,.30,.30), 34.) == 0., "no double harvest")
		await physics_frame
		await physics_frame
		await _photo("03-chip", Vector3(3.43, 1.92, 6.62), Vector3(1.85, 1.82, 5.8))
		var second := _ray(Vector3(4.2, 1.88, 5.8), Vector3(1.51, 1.88, 5.8))
		_check(not second.is_empty() and second.position.x < hit.position.x-.12, "dent physically cut")
		if not second.is_empty():
			var tiny := ice.dig(second.position, Vector3(.29,.40,.65), 1.0)
			_check(absf(tiny - 1.) < .001, "clipped exactly to 1kg")
		t = Time.get_ticks_usec()
		ice.dig(handle, Vector3(.73,.59,.65), 5000.)
		print("medium cut ", (Time.get_ticks_usec()-t)/1000.0, "ms")
		_check(not ice.has_ice(handle), "handle uncovered")
		await physics_frame
		await physics_frame
		_check(_ray(Vector3(4.2, 1.88, 5.8), Vector3(1.51, 1.88, 5.8)).is_empty(), "hole ray")
		await _photo("04-hole", Vector3(4.22, 1.69, 7.15), Vector3(1.95, 1.8, 5.8))
		var state := ice.get_state()
		var before := ice.remaining_kg()
		ice.demote()
		ice.prewarm()
		while not ice.is_warm():
			await process_frame
		ice.promote()
		_check(ice.get_state() == state and before == ice.remaining_kg(), "saved state stable")
		await physics_frame
		await physics_frame
		_check(_ray(Vector3(4.2, 1.88, 5.8), Vector3(1.51, 1.88, 5.8)).is_empty(), "hole survives reload")
		t = Time.get_ticks_usec()
		var big := proof.dig(Vector3(3, 1.65, -12.4), Vector3(6,5,4), 50000.0)
		print("big cut ", big, "kg in ", (Time.get_ticks_usec()-t)/1000.0, "ms")
		while proof.is_rebuilding():
			await process_frame
		await _photo("05-massive", Vector3(8.7, 3.8, -9.0), Vector3(1.1, 1.8, -15.0))
		proof.demote()
		ice.demote()
		while proof._preview_task != -1 or ice._preview_task != -1:
			await process_frame
		await _photo("06-far", Vector3(15, 5.0, 10.5), Vector3(0, 2.5, -12.5))
	scene.queue_free()
	await process_frame
	print("visual_test errors: ", err)
	quit(err)

func _check(condition: bool, message: String) -> void:
	if not condition:
		push_error(message)
		err += 1

func _ray(a: Vector3, b: Vector3) -> Dictionary:
	return scene.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a,b,2))

func _photo(label: String, eye: Vector3, target: Vector3) -> void:
	if not physical:
		return
	camera.position = eye
	camera.look_at(target)
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	Capture.save(root, label)

func _box(p: Vector3, size: Vector3, tint: String) -> void:
	var shape := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	shape.mesh = box
	shape.position = p
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(tint)
	shape.material_override = mat
	scene.add_child(shape)

func _setup_scene() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-47, 42, -7)
	sun.light_energy = 1.35
	sun.shadow_enabled = true
	scene.add_child(sun)
	var surroundings := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = Sky.new()
	environment.sky.sky_material = ProceduralSkyMaterial.new()
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("b0c9e6")
	environment.ambient_light_energy = 0.88
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	surroundings.environment = environment
	scene.add_child(surroundings)
	camera.fov = 69
	scene.add_child(camera)
	_box(Vector3(0,-.05,0), Vector3(200,.1,200), "e1f3fd")
	for z in [0., -20.]:
		_box(Vector3(0,2.4,z), Vector3(3.,3.2,18.75), "c64d3e")
		_box(Vector3(0,3.98,z), Vector3(3.1,.19,18.81), "2d424c")
		_box(Vector3(0,1.52,z), Vector3(3.04,.18,18.79), "fff0bc")
		for i in 10:
			_box(Vector3(1.526,2.7,z-7.5+i*1.6), Vector3(.05,1.1,1.1), "293d48")
		_box(Vector3(1.539,2.12,z+5.8), Vector3(.04,2.57,1.52), "843f21")
		_box(Vector3(1.57,2.75,z+5.8), Vector3(.04,.77,.94), "202c41")
		_box(Vector3(1.607,1.88,z+5.8), Vector3(.063,.06,.42), "feb12a")
