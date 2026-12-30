extends SceneTree
## Проверка швов ближних склонов по маршруту и через оборот декораций меню.
## В режиме Metal сравнивает пары кадров по обе стороны от стыков.
const Ridges=preload("res://landmarks/ridges.gd")
const Catalog=preload("res://core/catalog.gd")
const Air=preload("res://world/atmosphere.gd")
const OUTPUT:="res://landmarks/tests/qa.tmp/terrain/verification/"
var COLS:int=Ridges.COURSE.size()
var STRIDE:int=COLS*(Ridges.ROWS+1)
var checks:=0
var errors:=0
var ms: Array[float]=[]
var highest:=-INF
var minimum:=INF
var jumps:=0
var deviation:=.0
var deltas: Array[float]=[]
var samples:=0
var visible_pass:=false
var eye:=Camera3D.new()
var weather:Air
var ridges:=Ridges.new()
var terrain:=Node3D.new()
var rng:=RandomNumberGenerator.new()
var report:={}

func _initialize() -> void:
	visible_pass=DisplayServer.get_name()!="headless"
	if visible_pass:
		root.unfocusable=true
		root.mouse_passthrough=true
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true)
	_run.call_deferred()

func _check(ok:bool,reason:String) -> void:
	checks+=1
	if not ok:
		errors+=1
		if errors<=8:
			push_error(reason)

func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT))
	var marker:=FileAccess.open("res://landmarks/tests/qa.tmp/.gdignore",FileAccess.WRITE)
	if marker:
		marker.close()
	rng.seed=45117
	_shape()
	if visible_pass:
		await _screen()
	report.checks=checks
	report.errors=errors
	var log:=FileAccess.open(OUTPUT+("metal.json" if visible_pass else "geometry.json"),FileAccess.WRITE)
	if log:
		log.store_string(JSON.stringify(report,"\t"))
		log.close()
	if weather:weather.free()
	terrain.free()
	ridges.free()
	eye.free()
	await process_frame
	await process_frame
	print("Проверено ",checks,", ошибок ",errors)
	quit(1 if errors>0 else 0)

func _shape() -> void:
	var previous: Array=[]
	for key in range(-1,168):
		var zone:=Catalog.zone(key*3+1)
		var z:=float(-60*key-20)
		var start:=Time.get_ticks_usec()
		var data:=Ridges._mesh_data(z,zone)
		ms.append((Time.get_ticks_usec()-start)*.001)
		_check_geometry(data,z,zone)
		if not previous.is_empty():
			_edge(previous,data)
		previous=data
	for center in [-20.,40.]:
		var station:=Ridges._mesh_data(center,0)
		var walk:PackedVector3Array=station[Mesh.ARRAY_VERTEX]
		var order:PackedInt32Array=station[Mesh.ARRAY_INDEX]
		var clear:=true
		for i in range(0,order.size(),3):
			var a:=walk[order[i]]
			var b:=walk[order[i+1]]
			var c:=walk[order[i+2]]
			if a.x<0. or minf(a.x,minf(b.x,c.x))>43.3:
				continue
			if maxf(a.z,maxf(b.z,c.z))+center< -42. or minf(a.z,minf(b.z,c.z))+center>28.:
				continue
			clear=clear and maxf(a.y,maxf(b.y,c.y))<=.0
		_check(clear,"Рельеф за вокзалом перекрыл террасу")
	var first:=Ridges._mesh_data(-20.,0,true)
	previous=first
	for k in range(1,9):
		var data:=Ridges._mesh_data(-60.*k-20.,0,true)
		_edge(previous,data)
		previous=data
	_check(first[Mesh.ARRAY_VERTEX]==previous[Mesh.ARRAY_VERTEX],"Геометрия меню")
	_check(first[Mesh.ARRAY_NORMAL]==previous[Mesh.ARRAY_NORMAL],"Нормали меню")
	_check(deviation<.0002,"Один из корней над рельефом")
	ms.sort()
	deltas.sort()
	report.terrain={
		"sections":ms.size(),"median_ms":ms[ms.size()/2],"p95_ms":ms[int(ms.size()*.95)],
		"max_ms":ms[-1],"max_intrusion":highest,"root_error_max":deviation,"root_error_p99":deltas[int(deltas.size()*.99)],
		"min_area":minimum,"root_count":samples,"unrooted":jumps}
	print("Участки ",report.terrain)

func _edge(a:Array,b:Array) -> void:
	for side in 2:
		for col in COLS:
			var p:=side*STRIDE+col
			var q:=p+Ridges.ROWS*COLS
			var diff:Vector3=a[Mesh.ARRAY_VERTEX][p]-b[Mesh.ARRAY_VERTEX][q]+Vector3.BACK*60.
			_check(diff.length()<.0001,"Шов геометрии "+str(diff))
			var dn:Vector3=a[Mesh.ARRAY_NORMAL][p]-b[Mesh.ARRAY_NORMAL][q]
			_check(dn.length()<.0001,"Шов освещения "+str(dn))

func _check_geometry(data:Array,center:float,zone:int) -> void:
	var v:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
	var n:PackedVector3Array=data[Mesh.ARRAY_NORMAL]
	var indices:PackedInt32Array=data[Mesh.ARRAY_INDEX]
	_check(v.size()==STRIDE*2 and n.size()==v.size(),"Число вершин")
	var slope_ok:=true
	for k in v.size():
		if not v[k].is_finite() or not n[k].is_normalized() or n[k].y<=.0:
			slope_ok=false
	_check(slope_ok,"Нормали склонов")
	var faces_ok:=true
	for k in range(0,indices.size(),3):
		var p:=v[indices[k]]
		var c:Vector3=(v[indices[k+1]]-p).cross(v[indices[k+2]]-p)
		minimum=minf(minimum,c.length()*.5)
		if c.y>=-.0001:
			faces_ok=false
	_check(faces_ok,"Вырожденная грань")
	for side:float in [-1.,1.]:
		for j in 128:
			var z:=center+rng.randf_range(-30.,30.)
			var x:=Ridges.toe(side,z,zone)+rng.randf_range(0.,8.)
			var floor_y:=_sample(v,side*x,z-center)
			var guessed:=Ridges.ground(side*x,z,zone)
			var dy:=absf(floor_y-guessed)
			deviation=maxf(deviation,dy)
			deltas.append(dy)
			if guessed-floor_y>.5:
				jumps+=1
			samples+=1
		for j in Ridges.ROWS+1:
			var edge_y:=_sample(v,26.18*side,j*Ridges.Z_STEP-30.)
			highest=maxf(highest,edge_y)
			if zone not in [3,6,7]:
				_check(edge_y<.39,"Снег закрывает обзор у края пути")

func _sample(v:PackedVector3Array,x:float,z:float) -> float:
	var row:=clampi(floori((z+30.)/Ridges.Z_STEP),0,Ridges.ROWS-1)
	var zt:=clampf((z+30.-row*Ridges.Z_STEP)/Ridges.Z_STEP,.0,1.)
	var ix:=row*COLS+(STRIDE if x>0. else 0)
	var offset:=absf(x)-absf(lerpf(v[ix+1].x,v[ix+1+COLS].x,zt))
	if offset<=0.:
		return .0
	var hi:=clampi(Ridges.COURSE.bsearch(offset),1,COLS-1)
	var u:=inverse_lerp(Ridges.COURSE[hi-1],Ridges.COURSE[hi],offset)
	var left:=ix+hi-1
	var right:=left+1
	if u>=zt:
		return maxf(.0,v[left].y*(1.-u)+v[right].y*(u-zt)+v[right+COLS].y*zt)
	return maxf(.0,v[left].y*(1.-zt)+v[left+COLS].y*(zt-u)+v[right+COLS].y*u)

func _screen() -> void:
	weather=Air.new()
	root.add_child(weather)
	weather.settings(1,false)
	weather.update_sky(9.2,0)
	weather.particles.visible=false
	weather.mountains.visible=false
	root.add_child(eye)
	root.add_child(terrain)
	root.add_child(ridges)
	eye.far=496.
	eye.fov=76.
	eye.near=.049
	eye.current=true
	eye.rotation=Vector3(.158,1.128,0.)
	var near: Array[float]=[]
	for k in range(-6,15):
		var piece:=Node3D.new()
		piece.position.z=-60.*k-20.
		terrain.add_child(piece)
		var start:=Time.get_ticks_usec()
		Ridges.slopes(piece,0,true)
		near.append((Time.get_ticks_usec()-start)*.001)
		_check(piece.get_child_count()==1,"Нет рельефа в графической сцене")
		_check(is_equal_approx(piece.get_child(0).get_instance_shader_parameter("anchor_z"),fposmod(piece.position.z,480.)),"Привязка породы")
		Ridges.slopes(piece,0,true)
		_check(piece.get_child_count()==1,"Повтор рельефа")
	near.sort()
	report.rebuild={"median_ms":near[near.size()/2],"p95_ms":near[int(near.size()*.95)],"max_ms":near[-1]}
	print("Создание с выводом ",report.rebuild)
	var plane:=MeshInstance3D.new()
	var box:=BoxMesh.new()
	box.size=Vector3(129.,1.,1170.)
	plane.mesh=box
	plane.position=Vector3(.0,-.5,-240.)
	terrain.add_child(plane)
	var a:=await _frame(.0,"opening")
	var b:=await _frame(-480.,"restart")
	_compare("Оборот",a,b,.001,.2)
	var c:=await _frame(-239.99,"swap_before")
	var d:=await _frame(-240.01,"swap_after")
	_compare("Смена декораций",c,d,.0018,1.)
	var e:=await _frame(-479.99,"loop_before")
	var f:=await _frame(-.01,"loop_after")
	_compare("Переход через стык",e,f,.0018,1.)
	var distant:=ridges._peaks
	var before:Vector3=distant.position
	var marker:=Ridges.new()
	root.add_child(marker)
	marker.follow(Vector3(15.,1.78,-9952.3))
	_check(distant.position==before,"Заставка зависит от игровой камеры")
	_check(marker._peaks.position!=before,"Игровая камера не сместилась")
	marker.free()
	await _performance()
	ridges.follow(Vector3(12.,1.73,-9810.))
	var piece:WeakRef=weakref(terrain.get_child(0))
	terrain.get_child(0).queue_free()
	await process_frame
	await process_frame
	_check(piece.get_ref()==null,"Участок остался в памяти")

func _frame(phase:float,key:String) -> Image:
	eye.position=Vector3(7.37,2.38,phase+3.46)
	ridges.follow(eye.position,phase)
	for j in 5:
		await RenderingServer.frame_post_draw
	var pic:=root.get_texture().get_image()
	_check(pic.save_png(OUTPUT+key+".png")==OK,"Кадр "+key)
	return pic

func _compare(title:String,a:Image,b:Image,limit:float,peak:float) -> void:
	a.convert(Image.FORMAT_RGB8)
	b.convert(Image.FORMAT_RGB8)
	var left:=a.get_data()
	var right:=b.get_data()
	var total:=0
	var maximum:=0
	var changed:=0
	for k in left.size():
		var delta:=absi(left[k]-right[k])
		total+=delta
		maximum=maxi(maximum,delta)
		if delta>8:
			changed+=1
	var mean:=total/(255.*left.size())
	report[title]={"mean":mean,"peak":maximum/255.,"changed":changed/float(left.size())}
	print(title,"   ",report[title])
	_check(mean<limit and maximum/255.<=peak,"Скачок освещения на стыке")

func _performance() -> void:
	var rid:=root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid,true)
	var count:=192
	for test in 2:
		var frame_time: Array[float]=[]
		var gpu: Array[float]=[]
		var calls: Array[int]=[]
		var tris: Array[int]=[]
		var start:=Time.get_ticks_usec()
		var last:=start
		var calls_start:=0
		for j in range(-48,count):
			var phase:=(-15.27*float(j)/60.)-163.
			eye.position=Vector3(7.37,2.38,phase+3.46)
			eye.rotation.y=.27+test*.91
			var before:=Time.get_ticks_usec()
			ridges.follow(eye.position,phase)
			calls_start+=Time.get_ticks_usec()-before
			await process_frame
			var now:=Time.get_ticks_usec()
			if j<0:
				start=now
			else:
				frame_time.append((now-last)*.001)
				gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
				calls.append(int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
				tris.append(int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)))
			last=now
		gpu.sort()
		frame_time.sort()
		calls.sort()
		tris.sort()
		var result:={"frames":count,"avg":count*1e6/(last-start),"p50":frame_time[count/2],"p95":frame_time[int(count*.95)],
			"p99":frame_time[int(count*.99)],"max":frame_time[-1],"gpu_p50":gpu[count/2],"calls":calls[count/2],"triangles":tris[count/2],"follow_us":calls_start/float(count+48)}
		report["scene_"+str(test)]=result
		print("Проезд ",test,"  ",result)

