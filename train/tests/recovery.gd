extends SceneTree
## Независимая съёмка салонов без главной сцены, пользовательского ввода и сохранений.
const Car = preload("res://train/car.gd")
const L = preload("res://train/layout.gd")
const FOLDER:="/tmp/fg_train_restore/"
var camera:Camera3D
var view:SubViewport
var by_day:=false
var args:PackedStringArray
var folder:String
var sun:DirectionalLight3D
var stage:Node3D
var original:=false
var fast:=false
var car
var bad:=0

func _initialize():
	if DisplayServer.get_name()=="headless":
		printerr("Для проверки света нужен видеодрайвер")
		quit(1)
		return
	root.unfocusable=true
	root.mouse_passthrough=true
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true)
	args=OS.get_cmdline_user_args()
	if args.has("--offscreen"):
		# В паре с --disable-render-loop. SubViewport можно отрисовать даже
		# при недоступном буфере окна. Системное окно кадрами не заполняется.
		process_frame.connect(_offscreen)
	original=args.has("--before")
	fast=args.has("--quick")
	by_day=args.has("--day")
	folder=FOLDER+("before/" if original else "after/")+("day/" if by_day else "evening/")
	DirAccess.make_dir_recursive_absolute(folder)
	call_deferred("_test")

func _offscreen():
	RenderingServer.force_draw(false,1./60.)

func _stage():
	view=SubViewport.new()
	view.size=Vector2i(1280,800)
	view.world_3d=World3D.new()
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	view.msaa_3d=Viewport.MSAA_2X
	root.add_child(view)
	RenderingServer.viewport_set_measure_render_time(view.get_viewport_rid(),true)
	stage=Node3D.new()
	view.add_child(stage)
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("accdda" if by_day else "445272")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("c4e6f4" if by_day else "a0b7df")
	env.ambient_light_energy=.81 if by_day else .43
	env.reflected_light_source=Environment.REFLECTION_SOURCE_BG
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	env.tonemap_white=4.
	view.world_3d.environment=env
	sun=DirectionalLight3D.new()
	stage.add_child(sun)
	sun.rotation_degrees=Vector3(-39.6 if by_day else -19.,39.5,0.)
	sun.light_energy=1.61 if by_day else .57
	sun.light_color=Color("ffe6c8" if by_day else "a9c8fb")
	sun.shadow_enabled=true
	sun.directional_shadow_max_distance=80.
	sun.shadow_bias=.042
	var snow:=MeshInstance3D.new()
	snow.mesh=BoxMesh.new()
	snow.mesh.size=Vector3(80,.2,80)
	snow.position.y=-.105
	stage.add_child(snow)
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=Color("dfedf4")
	snow.material_override=mat
	for s:float in [-1,1]:
		var rail:=MeshInstance3D.new()
		rail.mesh=BoxMesh.new()
		rail.mesh.size=Vector3(.127,.1,80.)
		rail.position=Vector3(s*.758,.05,.0)
		var steel:=StandardMaterial3D.new()
		steel.albedo_color=Color("41505d")
		rail.material_override=steel
		stage.add_child(rail)
	camera=Camera3D.new()
	stage.add_child(camera)
	camera.current=true
	camera.near=.042
	camera.far=111.
	camera.fov=73.

func _test():
	_stage()
	var types:=[]
	for token in args:
		if token.is_valid_int():
			types.append(int(token))
	if types.is_empty():
		types=range(8)
	for k:int in types:
		var state:={"open":true,"secret":false,"loot":false,"powered":false}
		car=Car.new()
		stage.add_child(car)
		car.setup(k if k!=7 else 499,k,state,true)
		car.update_ramp(null)
		if args.has("--motors"):
			await _motor(k,state)
			car.free()
			continue
		var about:=Vector3(.124,2.52,5.818)
		var focus:=Vector3(-.081,2.093,-1.85)
		if k==L.TANK:
			about=Vector3(.19,2.52,6.476)
			focus=Vector3(-.326,2.084,4.521)
		if not original:
			await _shoot(k,"off",about,focus,72)
			await _shoot(k,"breaker_off",Vector3(.413,2.52,6.384),Vector3(1.219,2.293,6.849),62)
			await _shoot(k,"outside_off",Vector3(8.76,1.73,5.19),Vector3(1.117,2.12,1.281),64)
			state.powered=true
			state.switched=true
			car.refresh()
			for i in 45:
				await process_frame
		await _shoot(k,"inside",about,focus,72,true)
		await _shoot(k,"breaker",Vector3(.413,2.52,6.384),Vector3(1.219,2.293,6.849),62)
		await _shoot(k,"outside",Vector3(8.76,1.73,5.19),Vector3(1.117,2.12,1.281),64)
		if not fast:
			await _shoot(k,"entry",Vector3(4.411,1.625,5.846),Vector3(.0,1.991,5.66),69)
			var target:Vector3=car.loot_pos()
			await _shoot(k,"loot",Vector3(.0,2.52,target.z+(.75 if k!=L.TANK else -.8)),target,65)
			if k!=L.TANK:
				await _shoot(k,"center",Vector3(-.04,2.52,1.764),Vector3(.22,2.084,-2.671),70)
				await _shoot(k,"reverse",Vector3(.069,2.52,-5.623),Vector3(-.069,2.094,1.091),72)
			if k==L.MAIL:
				await _shoot(k,"sorting",Vector3(.376,2.512,.177),Vector3(-1.068,2.489,-.472),67)
				if not original:
					await _shoot(k,"bill",Vector3(-.351,2.52,4.13),Vector3(-.896,1.748,3.892),47)
					await _shoot(k,"scale",Vector3(.041,2.52,4.529),Vector3(.971,1.879,3.721),47)
					await _shoot(k,"bags",Vector3(.041,2.52,-2.681),Vector3(-.93,2.149,-4.834),64)
					await _shoot(k,"typewriter",Vector3(-.15,2.52,2.048),Vector3(-.963,1.961,2.089),47)
				await _shoot(k,"wheel",Vector3(2.51,.399,-5.581),Vector3(.759,.483,-5.367),45)
				if not original:
					car.set_travel(.381)
					await _shoot(k,"rolled",Vector3(2.51,.399,-5.581),Vector3(.759,.483,-5.367),45)
			if k==L.ENGINE:
				await _shoot(k,"controls",Vector3(-.137,2.519,-6.086),Vector3(.067,2.109,-8.411),69)
			if not original:
				match k:
					L.PASSENGER:
						await _shoot(k,"nets",Vector3(.158,2.52,3.892),Vector3(-1.005,3.068,3.181),60)
						await _shoot(k,"seats",Vector3(-.14,2.52,2.977),Vector3(.88,1.644,3.816),63)
					L.DINER:
						await _shoot(k,"food",Vector3(.091,2.52,3.832),Vector3(-.921,1.768,3.517),53)
					L.FREIGHT:
						await _shoot(k,"freight",Vector3(.246,2.52,3.974),Vector3(-.847,2.085,3.116),66)
					L.LUGGAGE:
						await _shoot(k,"claims",Vector3(-.317,2.52,3.047),Vector3(.869,1.968,3.313),63)
						await _shoot(k,"skis",Vector3(-.171,2.52,7.73),Vector3(1.165,1.929,7.436),64)
					L.TANK:
						await _shoot(k,"samples",Vector3(.027,2.52,6.376),Vector3(-.843,1.891,6.474),59)
					L.WORKSHOP:
						await _shoot(k,"bench",Vector3(-.024,2.52,.645),Vector3(.917,1.856,.4),53)
						await _shoot(k,"tools",Vector3(-.184,2.52,-.457),Vector3(1.146,2.369,-1.318),61)
			if not original:
				var wall:float = L.direction(k)
				await _shoot(k,"archive",Vector3(.097,2.52,7.618*wall),Vector3(-.713,2.048,8.643*wall),72)
		car.free()
		if not original:
			car=Car.new()
			stage.add_child(car)
			car.setup(k,k,state,false)
			await _shoot(k,"far",Vector3(18.,2.11,4.6),Vector3(.0,2.193,.0),44)
			car.free()
	print("Изображения в ",folder," • ошибок ",bad)
	quit(1 if bad else 0)

func _motor(k:int,state:Dictionary):
	var pos:Vector3=[Vector3(.302,2.52,4.217),Vector3(-.121,2.52,5.331),
		Vector3(-.304,2.52,4.963),Vector3(-.04,2.52,3.051),Vector3(-.06,2.52,-2.636),
		Vector3(.07,2.52,5.316),Vector3(-.009,2.52,-2.64),Vector3(-.212,2.52,2.704)][k]
	var aim:Vector3=L.MACHINES[k]
	match k:
		L.FREIGHT: aim.y-=.162
		L.LUGGAGE: aim.y-=.24
		L.DINER:
			aim.z+=.199
			aim.x-=.096
		L.ENGINE: aim=Vector3(.502,1.832,2.385)
	var fov:float=[44.,58.,72.,76.,59.,47.,72.,78.][k]
	await _shoot(k,"motor_off",pos,aim,fov)
	state.powered=true
	car.refresh()
	await _shoot(k,"motor",pos,aim,fov)
	var a:=view.get_texture().get_image()
	for i in 23: await process_frame
	await _shoot(k,"motor_moved",pos,aim,fov)
	var b:=view.get_texture().get_image()
	var changed:=0
	for y in range(63,735,3):
		for x in range(172,1106,3):
			var d:=a.get_pixel(x,y)-b.get_pixel(x,y)
			if absf(d.r)+absf(d.g)+absf(d.b)>.16:
				changed+=1
	if changed<44:
		bad+=1
		printerr("Мало изменившихся пикселей ",L.MACHINE_NAMES[k])
	print(k," ",L.MACHINE_NAMES[k]," • изменение ",changed)

func _shoot(kind:int,label:String,p:Vector3,at:Vector3,fov:float,measure:=false):
	camera.position=p
	camera.look_at(at,Vector3.UP)
	camera.fov=fov
	for i in 4:
		await RenderingServer.frame_post_draw
	var filename:=folder+"%d_%s.png" % [kind,label]
	var pic:=view.get_texture().get_image()
	if pic==null or pic.is_empty() or pic.save_png(filename)!=OK:
		printerr("Кадр отсутствует ",filename)
		bad+=1
	if not measure:
		return
	var ts:=Time.get_ticks_usec()
	var wall:=PackedFloat32Array()
	var gpu:=PackedFloat32Array()
	var cpu:=PackedFloat32Array()
	var nframes:=12 if fast else 48
	for i in nframes+7:
		await RenderingServer.frame_post_draw
		var now:=Time.get_ticks_usec()
		if i>=7:
			wall.append((now-ts)*.001)
			gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(view.get_viewport_rid()))
			cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(view.get_viewport_rid()))
		ts=now
	wall.sort()
	gpu.sort()
	cpu.sort()
	var count:=view.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
	var tris:=view.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
	print("%d %s • вызовов %d • треугольников %d • медиана CPU %.3f GPU %.3f кадр %.3f • P95 %.3f мс" %
			[kind,L.SIGNS[kind],count,tris,cpu[nframes >> 1],gpu[nframes >> 1],wall[nframes >> 1],wall[floori(nframes*.95)]])
