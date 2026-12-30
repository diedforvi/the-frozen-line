extends "res://landmarks/tests/terrain_checks.gd"
## Полоса леса с учётом всех треугольников рельефа. Замеры до и после
## используют одни и те же матрицы деревьев и одни и те же камеры.
const Grove=preload("res://landmarks/grove.gd")
const G=preload("res://world/geometry.gd")
const BASELINE:="res://landmarks/tests/qa.tmp/terrain/old_firs.scn"
var before:=Node3D.new()
var after:=Node3D.new()
var prepared:Array[Mesh]=[]
var name_id:="grove"
var frames:=56
var alternatives:=false

func _initialize() -> void:
	visible_pass=DisplayServer.get_name()!="headless"
	if visible_pass:
		root.unfocusable=true
		root.mouse_passthrough=true
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true)
	_run_forest.call_deferred()

func _run_forest() -> void:
	var args:=OS.get_cmdline_user_args()
	if args.size():name_id=args[0].get_file()
	if args.size()>1:frames=clampi(int(args[1]),24,1024)
	alternatives=args.has("alternatives")
	if args.has("preview"):
		var models:Node3D=load("res://landmarks/tests/qa.tmp/terrain/crowns.scn").instantiate()
		for node in models.get_children():Grove._models.append(node.mesh)
		models.free()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT))
	var marker:=FileAccess.open("res://landmarks/tests/qa.tmp/.gdignore",FileAccess.WRITE)
	if marker:marker.close()
	_placements()
	if visible_pass:
		await _pictures()
	if weather:weather.free()
	eye.free()
	terrain.free()
	ridges.free()
	after.free()
	before.free()
	await process_frame
	await process_frame
	var log:=FileAccess.open(OUTPUT+name_id+".json",FileAccess.WRITE)
	if log:
		log.store_string(JSON.stringify(report,"\t"))
		log.close()
	print("Лес. Проверено ",checks,", ошибок ",errors)
	quit(1 if errors else 0)

func _placements() -> void:
	var trees:=0
	var tufts:=0
	var planted:=0
	for k in range(-1,168):
		var zone:=Catalog.zone(k*3+1)
		var center:=-60.*k-20.
		var groups:=[[],[],[],[],[],[],[],[]]
		var start:=Time.get_ticks_usec()
		var bodies:=Grove._plan(center,k,zone,false,groups)
		ms.append((Time.get_ticks_usec()-start)*.001)
		var setup:=Ridges._mesh_data(center,zone)
		var v:PackedVector3Array=setup[Mesh.ARRAY_VERTEX]
		var duplicate:=[[],[],[],[],[],[],[],[]]
		var same:=Grove._plan(center,k,zone,false,duplicate)
		_check(bodies==same and groups==duplicate,"Воспроизводимость участка "+str(k))
		for q in 7:
			for pose:Transform3D in groups[q]:
				var p:=pose.origin
				trees+=1
				var actual:=_sample(v,p.x,p.z)
				deviation=maxf(deviation,absf(actual-p.y))
				_check(analytic(p,actual),"Высота корня "+str(p))
				_check(p.x<10.6 or p.x>44.5 or p.z+center< -47. or p.z+center>29.,"Дерево во дворе станции")
				if absf(p.x)<28.:
					_check(bodies.has(p),"Отсутствует ствол")
					planted+=1
			tufts+=groups[7].size() if q==0 else 0
		_check(zone!=6 or bodies.is_empty(),"В тоннеле появились деревья")
	for k in range(-2,10):
		var a:=[[],[],[],[],[],[],[],[]]
		var b:=[[],[],[],[],[],[],[],[]]
		var v:PackedVector3Array=Ridges._mesh_data(k*60.,1,true)[Mesh.ARRAY_VERTEX]
		var p:=Grove._plan(k*60.,k,1,true,a)
		var q:=Grove._plan((k+8)*60.,k+8,1,true,b)
		_check(p==q and a==b,"Повторяемость кольца")
		for j in 7:
			for pose:Transform3D in a[j]:
				var root_pos:=pose.origin
				_check(analytic(root_pos,_sample(v,root_pos.x,root_pos.z)),"Опора в меню")
				if posmod(k,8)==4 and root_pos.z>= -18. and root_pos.z<=9.:
					_check(root_pos.x< -14. or root_pos.x> -7.,"Лес занял сторожку")
	ms.sort()
	report.planting={"trees":trees,"tufts":tufts,"stumps":planted,"maximum_root_error":deviation,
		"p50_ms":ms[ms.size()/2],"p95_ms":ms[int(ms.size()*.95)],"p99_ms":ms[int(ms.size()*.99)],"maximum_ms":ms[-1]}
	print("План леса ",report.planting)

func analytic(p:Vector3,y:float) -> bool:
	return p.is_finite() and absf(p.y-y)<.0002

func _pictures() -> void:
	if FileAccess.file_exists(BASELINE):
		var holder:Node3D=load(BASELINE).instantiate()
		for inst in holder.get_children():prepared.append(inst.mesh)
		holder.free()
	else:
		var old=load("res://world/scenery.gd").new()
		if old.has_method("tree"):
			for n in 5:prepared.append(old.call("tree",n))
		else:print("Исходные модели отсутствуют. Замер только текущей версии.")
	weather=Air.new()
	root.add_child(weather)
	weather.settings(1,false)
	weather.update_sky(9.2,0)
	weather.particles.visible=false
	root.add_child(eye)
	root.add_child(terrain)
	root.add_child(after)
	root.add_child(before)
	eye.far=496.
	eye.near=.049
	eye.fov=76.
	eye.current=true
	var plane:=MeshInstance3D.new()
	var box:=BoxMesh.new()
	box.size=Vector3(144.,1.,560.)
	plane.mesh=box
	plane.position=Vector3.DOWN*.5
	terrain.add_child(plane)
	var times:Array[float]=[]
	for k in 8:
		var newer:=Node3D.new()
		newer.position.z=k*60.
		after.add_child(newer)
		var begin:=Time.get_ticks_usec()
		Grove.populate(newer,k,1,true)
		times.append((Time.get_ticks_usec()-begin)*.001)
		var older:=Node3D.new()
		older.position.z=k*60.
		before.add_child(older)
		if prepared.size():
			var groups:=[[],[],[],[],[],[],[],[]]
			Grove._plan(older.position.z,k,1,true,groups)
			for i in 7:G.batch(older,prepared[i%prepared.size()],groups[i])
		var patch:=Node3D.new()
		patch.position.z=k*60.
		terrain.add_child(patch)
		Ridges.slopes(patch,1,true)
	var cold:=times[0]
	times.sort()
	report.make={"first":cold,"p50":times[times.size()/2],"max":times[-1]}
	print("Установка леса ",report.make)
	before.visible=false
	eye.position=Vector3(7.385,2.139,-10.397)
	eye.look_at(Vector3(-2.682,3.696,1.139))
	var first:=await _scene(0.,"opening")
	var last:=await _scene(480.,"restart")
	_compare("Кольцо",first,last,.001,.21)
	var lead:=await _scene(479.97,"lead")
	var a:=await _scene(479.99,"end")
	var b:=await _scene(.01,"start")
	var tail:=await _scene(.03,"tail")
	_compare("Перед стыком",lead,a,.018,1.)
	_compare("После стыка",b,tail,.018,1.)
	# Пиксельный сдвиг ветвей в 10 м гораздо сильнее сдвига дальних гор.
	# По обе стороны кольца сравниваем одинаковый шаг 2 см.
	var ordinary:=maxf(report["Перед стыком"].mean,report["После стыка"].mean)
	_compare("Переход",a,b,ordinary*1.17+.00015,1.)
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
	for i in 3:
		if i==1:
			eye.position=Vector3(6.83,1.617,4.12)
			eye.look_at(Vector3(36.,5.859,-16.46))
		elif i==2:
			eye.position=Vector3(-6.13,1.617,-11.621)
			eye.look_at(Vector3(-29.,6.38,-17.166))
		var versions:=["before","after"]
		if alternatives:versions.append("no_shadows")
		for version in versions:
			if version=="before" and prepared.is_empty():continue
			after.visible=version!="before"
			if alternatives:
				for patch in after.get_children():
					for inst in patch.get_children():
						if not inst.has_meta("shadow"):
							inst.set_meta("shadow",inst.cast_shadow)
						inst.cast_shadow=0 if version=="no_shadows" else inst.get_meta("shadow")
			before.visible=not after.visible
			await _sample_scene(["menu","east","west"][i]+"_"+version,i==0)

func _set_phase(progression:float) -> void:
	for k in 8:
		var center:=fposmod(k*60.+progression+240.,480.)-240.
		terrain.get_child(k+1).position.z=center
		after.get_child(k).position.z=center
		before.get_child(k).position.z=center
	weather.follow(eye.position,.016,9.2,0,false,-fposmod(progression,480.))

func _scene(t:float,key:String) -> Image:
	_set_phase(t)
	for i in 6:await RenderingServer.frame_post_draw
	var pic:=root.get_texture().get_image()
	_check(pic.save_png(OUTPUT+name_id+"_"+key+".png")==OK,"Кадр "+key)
	return pic

func _sample_scene(tag:String,moving:bool) -> void:
	var rid:=root.get_viewport_rid()
	var dt:Array[float]=[]
	var gpu:Array[float]=[]
	var calls:Array[int]=[]
	var tris:Array[int]=[]
	var start:=Time.get_ticks_usec()
	var last:=start
	for i in range(-24,frames):
		_set_phase((i+24)/3. if moving else .0)
		await process_frame
		var now:=Time.get_ticks_usec()
		if i<0:start=now
		else:
			dt.append((now-last)*.001)
			gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
			calls.append(int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
			tris.append(int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)))
		last=now
	dt.sort()
	gpu.sort()
	calls.sort()
	tris.sort()
	report[tag]={"fps":frames*1e6/(last-start),"p50_ms":dt[frames/2],"p95_ms":dt[int(frames*.95)],
		"gpu_p50_ms":gpu[frames/2],"gpu_p95_ms":gpu[int(frames*.95)],"draws":calls[frames/2],"tris":tris[frames/2]}
	var r:Dictionary=report[tag]
	print("%s %d вызовов   медиана GPU %.3f мс   p95 %.3f мс   %.2f кадр/с"%[tag,r.draws,r.gpu_p50_ms,r.gpu_p95_ms,r.fps])
