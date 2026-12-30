extends SceneTree

const Unit = preload("res://works/machine.gd")
const Atmosphere = preload("res://world/atmosphere.gd")

func _initialize() -> void:
	if DisplayServer.get_name()!="headless":
		root.unfocusable=true
		root.mouse_passthrough=true
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true)
	run.call_deferred()

func run() -> void:
	var stage := Node3D.new()
	root.add_child(stage)
	var sky := Atmosphere.new()
	stage.add_child(sky)
	sky.settings(2,false)
	var camera := Camera3D.new()
	stage.add_child(camera)
	camera.fov = 49.0
	var ground := MeshInstance3D.new()
	var snow := StandardMaterial3D.new()
	snow.albedo_color = Color("#d9e7ee")
	snow.roughness = 0.86
	ground.mesh = PlaneMesh.new()
	ground.mesh.size = Vector2(220,220)
	ground.material_override = snow
	stage.add_child(ground)
	var directory := "/tmp/frozen_works/"
	DirAccess.make_dir_recursive_absolute(directory)
	var args = OS.get_cmdline_user_args()
	for arg in args:
		var id := int(arg)
		var unit := Unit.new()
		stage.add_child(unit)
		var start := Time.get_ticks_usec()
		unit.setup(id)
		var m = unit._hull.mesh
		if m==null:
			push_error("Нет модели")
			quit(1)
			return
		print(id, " мс ",(Time.get_ticks_usec()-start)*0.001," AABB ",m.get_aabb()," вершин ",m.surface_get_array_len(0))
		for spec in ["front","left","rear","night","high","off","hover","air"]:
			if not arg.contains("a") and spec!="front":
				continue
			if spec in ["air","hover"] and id not in [3,5]:
				continue
			var h := unit.size_box().y
			var w := maxf(unit.size_box().x,h*0.91)
			var pos := Vector3(0.21*w,h*0.646,-w*1.644)
			var target := Vector3.UP*h*0.5
			if spec=="left":
				pos = Vector3(-1.59*w,h*0.762,-w*0.994)
			if spec=="rear":
				pos = Vector3(w*0.881,h*0.877,w*1.417)
			if spec=="high":
				pos = Vector3(w*1.22,h*1.456,-w*1.062)
			if spec=="night":
				pos = Vector3(w*0.744,h*0.573,-w*1.42)
			sky.update_sky(1.0 if spec=="night" else 9.5,0)
			if spec=="hover":
				unit.position.y = 1.570
				camera.look_at_from_position(Vector3(-2.39,1.04,-1.34),Vector3(0,1.91,-0.01),Vector3.UP)
				unit.tick(1.0,true,0.55,true)
			elif spec=="air":
				unit.position.y = 1.570
				var ice := Vector3(-0.756,0.32,-1.092)
				camera.look_at_from_position(Vector3(-3.71,1.937,0.420),Vector3(-0.27,1.41,-0.41),Vector3.UP)
				unit.tick(1.0,true,0.58,true)
				unit.aim_at(ice)
				for j in 12:
					unit.tick(1.0/60,true,0.58,true)
			else:
				camera.look_at_from_position(pos,target,Vector3.UP)
				unit.tick(1.24,spec!="off",0.0 if spec=="off" else 0.90 if spec!="front" else 0.25,spec!="off")
			ground.position.y = -0.003
			await process_frame
			await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(directory+"unit%d_%s.png"%[id,spec])
		unit.queue_free()
		await process_frame
	quit()
