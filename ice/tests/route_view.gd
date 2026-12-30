extends SceneTree
const Capture = preload("res://ice/tests/capture.gd")
## Visual integration check using the production train, sky, snow and input-free camera.
const Route = preload("res://world/route.gd")
const Session = preload("res://core/session.gd")
const C = preload("res://core/catalog.gd")
var route := Route.new()
var run := Session.new()
var view := Camera3D.new()

func _init() -> void:
	exercise.call_deferred()

func exercise() -> void:
	root.add_child(route)
	route.setup(run)
	route.settings(1,true)
	root.add_child(view)
	view.fov = 70
	view.position = Vector3(4.22,1.66,7.15)
	view.rotation = Vector3(0.02,1.02,0)
	route.sync(view.position,.2,true)
	for j in 35:
		route.sync(view.position,.016)
		await process_frame
	await picture("A-first")
	for i in 4:
		var eye := view.position
		var forward := -view.global_basis.z
		var hit := route.get_world_3d().direct_space_state.intersect_ray(
			PhysicsRayQueryParameters3D.create(eye,eye + forward * 3.2,3))
		if hit.is_empty():
			print("empty")
			break
		if not hit.collider.has_meta("ice_id"):
			print("found ", hit.collider.get_meta("action","coach"))
			break
		var volume := route.mine(0,hit.position,Vector3(.31,.30,.3),34., "player", hit.normal)
		print("collected ",volume, " at ",hit.position)
		for _frame in 6:
			await physics_frame
		await picture("B-hit%d" % i)
	view.position = Vector3(10,2.4,12.4)
	view.look_at(Vector3(0,2.4,-5.8))
	await picture("C-far")
	run.d.clock=18.4
	route.sync(view.position,.3)
	await picture("D-sunset")
	run.d.clock=23.2
	route.sync(view.position,.3)
	await picture("E-night")
	run.d.clock=10.4
	view.position = Vector3(8.7,2.5,-70.1)
	view.look_at(Vector3(0.,2.8,-84.4))
	route.sync(view.position,.3,true)
	for j in 65:
		route.sync(view.position,.016)
		await process_frame
	await picture("F-glacier")
	var i := 4
	var ice = route.field_for_worker(i)
	var p := Vector3(3.0,1.55,-75.)
	for j in 3:
		var t := Time.get_ticks_usec()
		var kg := route.mine(i,p,Vector3(2.2,1.50,1.45),10000.,"player",Vector3.RIGHT)
		print("cut ",kg," in ",(Time.get_ticks_usec()-t)*.001,"ms")
		p.z -= 1.8
	for j in 20:
		await process_frame
	view.position = Vector3(7.5,1.55,-76.8)
	view.look_at(Vector3(1.,1.4,-77.0))
	await picture("G-tunnel")
	route.queue_free()
	await process_frame
	quit()

func picture(label: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	for _frame in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	Capture.save(root, label)
