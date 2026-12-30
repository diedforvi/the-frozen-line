extends SceneTree
const Route=preload("res://world/route.gd")
const Session=preload("res://core/session.gd")
const Hands=preload("res://hands/viewmodel.gd")
var world=Route.new()
var session=Session.new()
var camera=Camera3D.new()
var hands=Hands.new()
func _initialize():
	call_deferred("go")
func go():
	root.add_child(world)
	world.setup(session)
	root.add_child(camera)
	camera.add_child(hands)
	hands.show_hands(false)
	camera.fov=65.
	camera.far=460.
	world.sync(Vector3.ZERO,.1,true)
	print("loaded in ",world.last_load_usec,"us")
	await snap("title",Vector3(8.6,3.55,15.2),Vector3(-4.,2.,2.8),9.4)
	await snap("side",Vector3(10.,2.,8.15),Vector3(.1,2.1,1.),13.)
	hands.show_hands(true)
	camera.fov=76.
	await snap("start",Vector3(4.22,1.64,7.15),Vector3(1.86,1.86,5.8),9.2)
	hands.show_hands(false)
	await snap("depot",Vector3(4.2,1.7,7.),Vector3(14.,2.,3.),18.)
	await snap("night",Vector3(4.2,1.7,7.),Vector3(14.,2.,3.),1.)
	await snap("alley",Vector3(5.,1.61,8.),Vector3(3.,2.,-19.),10.)
	quit()
func snap(id:String,pos:Vector3,target:Vector3,hour:float):
	camera.look_at_from_position(pos,target)
	session.d.clock=hour
	world.air.update_sky(hour,0)
	hands.set_light(world.air.daylight)
	for i in range(24):
		world.sync(Vector3.ZERO,.017)
		hands.pose(.017,0.,false,Vector2.ZERO,true)
		await process_frame
	await RenderingServer.frame_post_draw
	var pic=root.get_texture().get_image()
	pic.save_png("res://.cache/"+id+".png")
	print(id," ",pic.get_size()," fps ",Engine.get_frames_per_second()," draw ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," tri ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))

