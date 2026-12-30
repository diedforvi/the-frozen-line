extends SceneTree
# Внешние виды и показания контура с контрольными значениями уровней.
const Heat=preload("res://core/heat.gd")
const Gear=preload("res://works/thermal.gd")
const Forms=preload("res://works/thermal_form.gd")
const Layout=preload("res://fleet/layout.gd")
const Vehicle=preload("res://fleet/vehicle.gd")
const Boiler=preload("res://works/machine.gd")
const Atmosphere=preload("res://world/atmosphere.gd")
const Run=preload("res://core/session.gd")
const Project=preload("res://core/projects.gd")
const OUTPUT="user://works_review/"
const PROJECTS=["heat_drive","heat_reserve","heat_grid","heat_pipes","heat_idle","heat_nozzle","heat_salt","heat_boost"]
var stage:=Node3D.new()
var view:SubViewport
var camera:=Camera3D.new()
var sky
var boiler:=Boiler.new()
var args:PackedStringArray
var folder:=""
var checks:=0
var failures:=0
var snaps:=0
var perf:=[]

func _initialize() -> void:
	args=OS.get_cmdline_user_args()
	if DisplayServer.get_name()!="headless":
		root.unfocusable=true
		root.mouse_passthrough=true
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true)
	call_deferred("_start")

func _ok(yes:bool,note:String) -> bool:
	checks+=1
	if not yes:
		failures+=1
		if failures<=15:printerr("ОШИБКА · ",note)
	return yes

func _files() -> void:
	for key in Forms.PARTS:
		var file:="res://works/baked/heat_"+str(key)+".res"
		_ok(ResourceLoader.exists(file),"сетка "+file)
		var m:=Gear._form(key)
		var procedural:=Forms.new().construct(key)
		_ok(m.get_surface_count()==1 and m.surface_get_array_len(0)==procedural.surface_get_array_len(0),"форма "+key)
		var geometry:Array=m.surface_get_arrays(0)
		var clean:=true
		for point in geometry[Mesh.ARRAY_VERTEX]:
			if not point.is_finite():clean=false
		_ok(clean,"координаты "+key)
		print("Форма ",key," · запечено ",m.surface_get_array_len(0)," вершин · габарит ",m.get_aabb())

func _viewport() -> void:
	view=SubViewport.new()
	view.size=Vector2i(1280,810)
	view.own_world_3d=true
	view.gui_disable_input=true
	view.msaa_3d=Viewport.MSAA_4X
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	view.add_child(stage)
	sky=Atmosphere.new()
	stage.add_child(sky)
	sky.settings(2,false)
	stage.add_child(camera)
	camera.fov=52.
	var pad:=MeshInstance3D.new()
	var snow:=StandardMaterial3D.new()
	snow.albedo_color=Color("#dce8f1")
	snow.roughness=.83
	pad.mesh=PlaneMesh.new()
	pad.mesh.size=Vector2(210,210)
	pad.material_override=snow
	stage.add_child(pad)
	stage.add_child(boiler)
	boiler.setup(0)
	boiler.visible=false
	folder=OUTPUT+("thermal" if args.is_empty() else args[0])+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))

func _snap(name:String,at:Vector3,aim:Vector3,fov:float=52.,hour:float=10.4) -> void:
	camera.fov=fov
	camera.look_at_from_position(at,aim)
	sky.follow(aim,.21,hour,0,false)
	camera.force_update_transform()
	await process_frame
	for i in 4:RenderingServer.force_draw(false,1./60.)
	var pic:=view.get_texture().get_image()
	_ok(not pic.is_empty() and pic.save_png(folder+name+".png")==OK,"снимок "+name)
	var warm:=0
	for y in range(10,view.size.y-10,15):
		for x in range(10,view.size.x-10,15):
			var pixel:=pic.get_pixel(x,y)
			if pixel.r>pixel.b*1.2 and pixel.r>.21:warm+=1
	_ok(warm>4,"видны детали техники на снимке "+name)
	snaps+=1

func _bounds(item:MeshInstance3D,size:Vector3) -> void:
	var box:=item.transform*item.mesh.get_aabb()
	var tolerance:=.063
	_ok(box.position.y>=.0 and box.end.y<=size.y+tolerance,item.name+" по высоте "+str(box))
	_ok(-box.position.x<=size.x*.5+tolerance and box.end.x<=size.x*.5+tolerance,item.name+" по ширине "+str(box))
	_ok(-box.position.z<=size.z*.5+tolerance and box.end.z<=size.z*.5+tolerance,item.name+" по длине "+str(box))

func _pair(heat,car:Dictionary,v:Dictionary) -> void:
	# Попеременно скрываем и возвращаем оснащение в одном окне. Корпус,
	# котёл, освещение и размер изображения во всей паре неизменны.
	var rig=car.thermal
	var rid:=view.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid,true)
	for shown in ([false,true] if v.kind%2==1 else [true,false]):
		rig.visible=shown
		var gpu:=[]
		var cpu:=[]
		var script:=[]
		for i in 168:
			var start:=Time.get_ticks_usec()
			if shown:
				# Держим активными оба соединения для верхней оценки.
				heat.signals[v.kind].grid=.19
				heat.signals[v.kind].feed=.03+.53*(i%33)/33.
				heat.sync(car,v,false,1./60.)
			var cost:float=(Time.get_ticks_usec()-start)*.001
			RenderingServer.force_draw(false,1./60.)
			await process_frame
			if i<40:continue
			gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
			cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(rid))
			script.append(cost)
		gpu.sort()
		cpu.sort()
		script.sort()
		var sample:={"id":v.kind,"active":shown,"gpu":gpu[64],"gpu95":gpu[121],"cpu":cpu[64],"sync":script[64],
			"draws":view.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)}
		_ok(gpu[64]>.0,"таймер GPU")
		print("Время · ",sample)
		perf.append(sample)
	RenderingServer.viewport_set_measure_render_time(rid,false)
	heat.signals[v.kind].feed=.11
	rig.visible=true

func _vehicle(id:int) -> void:
	var run:=Run.new()
	var heat:=Heat.new(run)
	var pos:=Vector3(7.7,0.,0.)
	var v:=Run.device(id,pos,id)
	v.vehicle=true
	run.d.vehicles.append(v)
	var anchor:=Node3D.new()
	stage.add_child(anchor)
	anchor.position=pos
	var model:=Vehicle.new()
	anchor.add_child(model)
	model.setup(id)
	model.set_driver(false)
	model.tick(.14,0.,false,.57)
	var car:={"node":anchor,"model":model}
	heat.sync(car,v,false,.016)
	_ok(not car.has("thermal"),"пустая техника")
	run.d.mods.geyser=true
	heat.sync(car,v,false,.016)
	if id==0:
		_ok(not car.has("thermal"),"сани")
		anchor.free()
		return
	if not _ok(car.has("thermal"),"подключение"):
		anchor.free()
		return
	var mount=car.thermal
	var base_children:int=mount.get_child_count()
	_ok(not mount.meter.visible,"нет индикатора до накопителя")
	var rear:Vector3=mount.jacket.global_position
	for level in [0,1,2,3]:
		for key in PROJECTS:
			run.d.research[key]=mini(level,Project.limit(key))
		v.heat=heat.capacity()*.74
		run.d.salt_kg=7163.
		heat.sync(car,v,false,.036)
		_ok(mount.get_child_count()==base_children,"постоянное количество сеток")
		_ok(mount.meter.visible==(level>0),"оплаченный индикатор")
		_ok(is_equal_approx(mount.fraction,.74 if level>0 else .0),"показания")
		_ok(mount._levels.x==level and mount._levels.y==level,"уровни")
		_ok(mount._levels.z==mini(level,2) and mount._levels.w==mini(level,2),"патрубки")
		if id<3:_ok(mount.pivot.visible==(level>0) and mount.valve.visible==mount.pivot.visible,"колонка")
		if view and (id in [1,4] or level==3):
			var w:float=mount.jacket.scale.x
			await _snap("%d_%d_rear"%[id,level],rear+Vector3(.32,.33,1.36)*w,rear+Vector3.BACK*.041,38.)
	_bounds(mount.jacket,model.size_box())
	_bounds(mount.meter,model.size_box())
	if id<3:
		_bounds(mount.pivot,model.size_box())
		_bounds(mount.valve,model.size_box())
		run.toggle_part("heat_nozzle")
		heat.sync(car,v,false,.1)
		_ok(not mount.valve.visible and not mount.pivot.visible,"уборка сопла")
		run.toggle_part("heat_nozzle")
		heat.sync(car,v,false,.1)
	if view:
		var center:Vector3=pos+Vector3.UP*model.size_box().y*.5
		var distance:=1. if id==1 else 1.65
		await _snap(str(id)+"_outside",center+Vector3(2.24,1.13,3.015)*distance,center)
		if id<3:
			var valve:Vector3=mount.valve.global_position
			await _snap(str(id)+"_valve",valve+Vector3(-.72,.39,-.66),valve-Vector3.BACK*.117,44.)
		model.set_driver(true)
		heat.sync(car,v,true,.116)
		await _snap(str(id)+"_night",pos+model.eye(),pos+Layout.meter(id),62.,22.1)
		model.set_driver(false)
	var dst:Vector3=pos+Vector3(.48,0.,6.41)
	var kettle:=Run.device(0,dst,0)
	kettle.stock[0]=100.
	_ok(heat.grid(kettle,.14)>1.,"запрос котла")
	heat._pulse(v,"feed",.28,pos+Vector3(2.4,.74,2.4))
	heat.sync(car,v,false,.08)
	_ok(mount.link.visible and mount.plug.visible and mount.suction.visible,"муфта и горячая труба")
	_ok(mount.link.global_position.distance_to(rear)<.75,"подключение на кузове")
	if view:
		boiler.position=dst
		boiler.visible=true
		boiler.tick(.24,true,.64,true,.5)
		await _snap(str(id)+"_grid",pos+Vector3(6.,2.,3.2),pos+Vector3(0.,1.24,2.88),53.)
		if "perf" in args:await _pair(heat,car,v)
		boiler.visible=false
	heat.sync(car,v,false,.34)
	heat.sync(car,v,false,.01)
	_ok(not mount.link.visible and not mount.suction.visible,"завершение")
	run.d.riding=id
	var target:=pos+Vector3(-5.,1.6,-2.)
	heat._pulse(v,"jet" if id<3 else "burst",.26,target)
	heat.sync(car,v,true,.014)
	_ok(mount.cloud.visible,"вспышка")
	heat.sync(car,v,true,.3)
	heat.sync(car,v,true,.1)
	_ok(not mount.cloud.visible,"исчезновение")
	var start:=Time.get_ticks_usec()
	var original:Mesh=mount.jacket.mesh
	for i in 2500:heat.sync(car,v,true,.016)
	var elapsed:=Time.get_ticks_usec()-start
	_ok(original==mount.jacket.mesh and mount.get_child_count()==base_children+4,"переиспользование")
	print("Техника %d · 2 500 кадров %.3f мс · деталей %d · тепло %.2f с"%[id,elapsed*.001,mount.get_child_count(),v.heat])
	anchor.free()

func _start() -> void:
	_files()
	if DisplayServer.get_name()!="headless":_viewport()
	else:root.add_child(stage)
	var types:=[]
	for token in args:
		if token.is_valid_int():types.append(int(token))
	if types.is_empty():types=[0,1,2,3,4,5]
	for id in types:await _vehicle(id)
	if not perf.is_empty():
		var log:=FileAccess.open(folder+"timings.json",FileAccess.WRITE)
		log.store_string(JSON.stringify(perf,"\t"))
		log.close()
	print("Навески «Гейзера» · проверок ",checks," · кадров ",snaps," · ошибок ",failures)
	if view:view.queue_free()
	else:
		stage.queue_free()
		camera.free()
		boiler.free()
	await process_frame
	await process_frame
	quit(0 if failures==0 else 2)
