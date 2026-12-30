extends SceneTree
## Изолированный профиль рельефа при неизменной камере. Сценарий сохраняет
## данные видеокарты отдельно от интервалов между кадрами приложения.
const Air=preload("res://world/atmosphere.gd")
const Ridges=preload("res://landmarks/ridges.gd")
const OUTPUT:="res://landmarks/tests/qa.tmp/terrain/verification/"
var eye:=Camera3D.new()
var weather:=Air.new()
var ridges:=Ridges.new()
var slopes:=Node3D.new()
var report:={}
var count:=64
var key:="terrain"

func _initialize() -> void:
	if DisplayServer.get_name()=="headless":
		printerr("Требуется графическое устройство")
		quit(2)
		return
	root.unfocusable=true
	root.mouse_passthrough=true
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	_run.call_deferred()

func _run() -> void:
	var args:=OS.get_cmdline_user_args()
	if not args.is_empty():key=args[0].get_file()
	if args.size()>1:count=clampi(int(args[1]),24,4096)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT))
	root.add_child(weather)
	weather.settings(1,false)
	weather.update_sky(9.2,0)
	weather.particles.visible=false
	weather.mountains.visible=false
	root.add_child(eye)
	root.add_child(ridges)
	root.add_child(slopes)
	eye.far=496.
	eye.fov=76.
	eye.near=.049
	eye.current=true
	eye.position=Vector3(10.,1.617,5.46)
	eye.rotation=Vector3(.158,-1.23,0.)
	weather.follow(eye.position,.32,9.2,0,false)
	ridges.follow(eye.position,.0)
	for k in range(-3,4):
		var section:=Node3D.new()
		section.position.z=-60.*k-20.
		slopes.add_child(section)
		Ridges.slopes(section,0,true)
	var floor_mesh:=MeshInstance3D.new()
	var box:=BoxMesh.new()
	box.size=Vector3(129.,1.,470.)
	floor_mesh.mesh=box
	floor_mesh.position=Vector3.DOWN*.5
	root.add_child(floor_mesh)
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
	report.os=OS.get_processor_name()
	report.gpu=RenderingServer.get_video_adapter_name()
	report.resolution=root.size
	report.scale=root.scaling_3d_scale
	report.samples=count
	for pass_id in 2:
		eye.rotation.y=-1.38 if pass_id==0 else .19
		var axis:="side" if pass_id==0 else "forward"
		for item in ["sky","peaks","hills","woods","full","no_woods","slopes"]:
			slopes.visible=item in ["full","no_woods","slopes"]
			ridges._peaks.visible=item not in ["sky","slopes"]
			for bank in ridges._banks:
				bank.visible=item in ["hills","woods","full","no_woods"]
				for child in bank.get_children():
					if child.get_index()%2==1:
						child.visible=item in ["woods","full"]
			await _sample(axis+"_"+item)
		# В ранней версии проекта в сцене ещё есть исходная сетка.
		if weather.has_method("_peaks"):
			slopes.visible=false
			ridges.visible=false
			weather.mountains.visible=true
			await _sample(axis+"_old")
			weather.mountains.visible=false
			ridges.visible=true
	var data:=FileAccess.open(OUTPUT+key+".json",FileAccess.WRITE)
	if data:
		data.store_string(JSON.stringify(report,"\t"))
		data.close()
	weather.free()
	eye.free()
	ridges.free()
	slopes.free()
	floor_mesh.free()
	await process_frame
	await process_frame
	quit()

func _sample(label:String) -> void:
	var rid:=root.get_viewport_rid()
	var dt:Array[float]=[]
	var gpu:Array[float]=[]
	var start:=Time.get_ticks_usec()
	var last:=start
	for i in range(-24,count):
		await process_frame
		var now:=Time.get_ticks_usec()
		if i<0:
			start=now
		else:
			dt.append((now-last)*.001)
			gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
		last=now
	dt.sort()
	gpu.sort()
	report[label]={"fps":count*1e6/(last-start),"p50_ms":dt[count/2],"p95_ms":dt[int(count*.95)],"p99_ms":dt[int(count*.99)],
		"gpu_p50_ms":gpu[count/2],"gpu_p95_ms":gpu[int(count*.95)],"draws":int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		"tris":int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))}
	var r:Dictionary=report[label]
	print("%s %d вызовов   медиана GPU %.3f мс   p95 %.3f мс   %.2f кадр/с"%[label,r.draws,r.gpu_p50_ms,r.gpu_p95_ms,r.fps])

