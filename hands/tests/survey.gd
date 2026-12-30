extends SceneTree
## Повторяемый игровой ракурс. Сначала сохраняем один кадр мира без рук.
## Следующие прогоны используют эти же пиксели, камеру, свет и секунду позы.
const Model=preload("res://hands/viewmodel.gd")
const Mining=preload("res://core/mining.gd")
const Catalog=preload("res://core/catalog.gd")
const SIZE=Vector2i(1440,900)
var HOME:="user://hands_review/"
const VIEWS=[
	[9.2,0,Vector3.ZERO,Vector3.ZERO],
	[10.8,0,Vector3(5.77,1.63,6.41),Vector3(6.7,1.55,10.4)],
	[16.9,1,Vector3(5.3,1.64,13.7),Vector3(1.,1.24,-3.3)],
	[23.3,0,Vector3(4.18,1.62,7.15),Vector3(2.,1.49,5.74)],
	[6.1,0,Vector3(4.91,1.62,-3.2),Vector3(1.,1.57,-1.7)],
	[22.3,1,Vector3(0.,2.78,5.8),Vector3(0.,2.16,-5.7)],
	[22.3,1,Vector3(0.,2.78,5.8),Vector3(0.,2.16,-5.7)],
]
var vp:SubViewport
var args:PackedStringArray
var target:=""

func _initialize() -> void:
	if DisplayServer.get_name()=="headless":
		print("Для этого испытания нужен Metal")
		quit(2)
		return
	root.unfocusable=true
	root.mouse_passthrough=true
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true)
	args=OS.get_cmdline_user_args()
	if "fresh" in args: HOME+="scene/"
	call_deferred("_start")

func _start() -> void:
	vp=SubViewport.new()
	vp.own_world_3d=true
	vp.size=SIZE
	vp.handle_input_locally=false
	vp.gui_disable_input=true
	vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(HOME))
	if args.is_empty() or args[0]=="capture":
		await _capture()
	else:
		target=HOME+args[0]+"/"
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(target))
		await _inspect()
	vp.queue_free()
	await process_frame
	await process_frame
	quit()

func _frames(count:int=3) -> void:
	for i in count:
		if "offscreen" in args:
			RenderingServer.force_draw(false,1./60.)
			await process_frame
		else: await RenderingServer.frame_post_draw

func _capture() -> void:
	var scene=load("res://main.tscn").instantiate()
	scene.test_mode=true
	vp.add_child(scene)
	scene.run.save_path="user://field_hands.sav"
	scene.prefs.save_path="user://field_hands_options.cfg"
	scene.begin(false)
	scene.prefs.opts.quality=1
	scene.prefs.opts.scale=.92
	scene.prefs.opts.fov=76.
	scene.configure()
	seed(711)
	await _frames(12)
	scene.process_mode=Node.PROCESS_MODE_DISABLED
	scene.set_process(false)
	scene.set_physics_process(false)
	scene.player.hands.show_hands(false)
	scene.layer.visible=false
	var camera:Camera3D=scene.player.camera
	var air=scene.route.air
	var shots:=[]
	if "cabin" in args:
		var old:=FileAccess.open(HOME+"light.var",FileAccess.READ)
		shots=old.get_var().slice(0,5)
		old.close()
	for i in VIEWS.size():
		if i<5 and "cabin" in args: continue
		var pair:Array=VIEWS[i]
		scene.run.d.clock=pair[0]
		scene.run.d.weather=pair[1]
		if i>0:
			camera.look_at_from_position(pair[2],pair[3])
		scene.player.lantern.visible=i==3
		if i>=5:
			var car=scene.route.cars[0]
			car.state.powered=i==6
			car.state.switched=i==6
			car._service(true)
		for j in 22: scene.route.sync(camera.global_position,.19,j==0)
		await _frames(7)
		var data={"basis":camera.global_basis,"daylight":air.daylight,"wind":air.wind,
			"sun":{"global_basis":air.sun.global_basis,"light_color":air.sun.light_color,"light_energy":air.sun.light_energy},
			"env":{"ambient_light_color":air.env.ambient_light_color,"ambient_light_energy":air.env.ambient_light_energy}}
		shots.append(data)
		var pic:=vp.get_texture().get_image()
		pic.save_png(HOME+"view%d.png"%i)
		print("Кадр %d · %s · свет %.2f" % [i,camera.global_position,air.daylight])
	var file:=FileAccess.open(HOME+"light.var",FileAccess.WRITE)
	file.store_var(shots)
	file.close()

func _inspect() -> void:
	var file:=FileAccess.open(HOME+"light.var",FileAccess.READ)
	if not file:
		printerr("Требуется исходный снимок через -- capture")
		return
	var shots:Array=file.get_var()
	file.close()
	var world:=TextureRect.new()
	world.size=SIZE
	vp.add_child(world)
	var camera:=Camera3D.new()
	camera.fov=76.
	vp.add_child(camera)
	var m:=Model.new()
	camera.add_child(m)
	if "msaa4" in args: m._vp.msaa_3d=Viewport.MSAA_4X
	var list:=[]
	for token in args:
		if token.is_valid_int(): list.append(int(token))
	if list.is_empty(): list=range(10)
	if "gallery" in args:
		await _gallery(m,camera,world,shots,list)
		return
	var pages:=range(shots.size()) if "all" in args else [0]
	if "cabin" in args: pages=[5,6]
	for k in pages:
		var air:Dictionary=shots[k]
		world.texture=ImageTexture.create_from_image(Image.load_from_file(HOME+"view%d.png"%k))
		camera.basis=air.basis
		for id in list:
			if "perf" in args and "only" in args: break
			m._clock=.94
			m._snow=.145
			m.equip(id,true)
			m.set_light(air.daylight,air,k>=5,k==3,k==6)
			await _frames(4)
			var stem=target+"%d_%d" % [k,id]
			vp.get_texture().get_image().save_png(stem+".png")
			if "action" in args and k==0:
				m.strike(1.,"alt" in args)
				var last:=0.
				for t in ([.16,.33,.4,.55,.72] if "motion" in args else [.4]):
					m.pose(t-last,0.,false,Vector2.ZERO,true)
					m.set_light(air.daylight,air,false,false)
					await _frames(3)
					var label:="_hit" if t==.4 else "_%02d"%roundi(t*100.)
					vp.get_texture().get_image().save_png(stem+label+".png")
					last=t
	if "perf" in args: await _benchmark(m,list)

func _gallery(m:Node3D,camera:Camera3D,world:TextureRect,shots:Array,list:Array) -> void:
	# Обе анимации проходят с настоящей длительностью и 120 обновлениями в
	# секунду. Время остановлено только на время сохранения кадра.
	var lights:=[0,3,6] if "lights" in args else [0]
	if "single" in args: lights=[1]
	var prefix:="Установлены модули" if "mods" in args else "Без навесных модулей"
	for k in lights:
		var air:Dictionary=shots[k]
		var frame:=Image.load_from_file(HOME+"view%d.png"%k)
		world.texture=ImageTexture.create_from_image(frame)
		camera.basis=air.basis
		var mode:String={0:"Декабрьский день",1:"У станции",3:"Ночь, фонарь",6:"Свет в вагоне"}[k]
		for id in list:
			var stem:String=target+"%d_%d"%[k,id]
			for alt in [false,true]:
				m._debris.clear()
				if "mods" in args and m.has_method("sync_mods"):
					m.call("sync_mods",3,3,1,2,true)
				m._clock=.94
				m._snow=.145
				m.equip(id,true)
				if "wear" in args:
					m.impact(38.,id%6)
					m.impact(38.,id%6)
				m.set_light(air.daylight,air,k>=5,k==3,k==6)
				await _frames(3)
				if not alt: vp.get_texture().get_image().save_png(stem+".png")
				var span:=Mining.duration(id,alt)
				m.strike(span,alt,"ramp" in args)
				var elapsed:=0.
				for t in [.16,.40,.56]:
					var goal:float=t*span
					while goal-elapsed>.000001:
						var dt:=minf(goal-elapsed,1./120.)
						m.pose(dt,0.,false,Vector2.ZERO,true)
						elapsed+=dt
					if t==.4: m.impact(16.,0)
					m.set_light(air.daylight,air,k>=5,k==3,k==6)
					await _frames(3)
					var tag:=("_alt_" if alt else "_main_")+str(roundi(100.*t))
					vp.get_texture().get_image().save_png(stem+tag+".png")
			print("%s · %s"%[mode,Catalog.TOOLS[id][0]])
		for q in range(0,list.size(),5):
			var cases:=list.slice(q,q+5)
			await _board(cases,k,mode,prefix,q)

func _label(parent:Node,s:String,p:Vector2,font_size:int,tone:Color) -> void:
	var label:=Label.new()
	label.text=s
	label.position=p
	label.add_theme_font_size_override("font_size",font_size)
	label.add_theme_color_override("font_color",tone)
	parent.add_child(label)

func _board(cases:Array,k:int,mode:String,prefix:String,page:int) -> void:
	var board:=SubViewport.new()
	board.disable_3d=true
	board.gui_disable_input=true
	board.handle_input_locally=false
	var cell:=Vector2i(424,265)
	var dx:=cell.x+8
	var dy:=cell.y+48
	board.size=Vector2i(5*dx+32,97+dy*cases.size())
	board.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(board)
	var bg:=ColorRect.new()
	bg.color=Color("#101b25")
	bg.size=board.size
	board.add_child(bg)
	_label(board,"ЗАМЁРЗШИЙ ПОЕЗД    /    "+mode+"    /    "+prefix,Vector2(20,8),24,Color("#d2ebf5"))
	var headers:=["Покой","Основной удар","Рабочий ход","Второй режим","Рабочий ход"]
	var tails:=["","_main_40","_main_56","_alt_40","_alt_56"]
	for j in 5:
		_label(board,headers[j],Vector2(20+dx*j,49),19,Color("#ffd48e" if j>2 else "#8cd9ec"))
	for i in cases.size():
		var id:int=cases[i]
		var stem:=target+"%d_%d"%[k,id]
		var tool:Array=Catalog.TOOLS[id]
		for j in 5:
			var img:=Image.load_from_file(stem+tails[j]+".png")
			img.resize(cell.x,cell.y,Image.INTERPOLATE_LANCZOS)
			var tex:=TextureRect.new()
			tex.texture=ImageTexture.create_from_image(img)
			tex.position=Vector2(20+dx*j,79+dy*i)
			tex.mouse_filter=Control.MOUSE_FILTER_IGNORE
			board.add_child(tex)
		var y:=85+dy*i+cell.y
		_label(board,"%02d   "%(id+1)+tool[0],Vector2(20,y),19,Color.WHITE)
		_label(board,tool[5],Vector2(20+dx,y),18,Color("#8cd9ec"))
		_label(board,"Сгрести вдоль ступени" if id==0 and "ramp" in args else tool[6],Vector2(20+dx*3,y),18,Color("#ffd48e"))
	await _frames(3)
	board.get_texture().get_image().save_png(target+"board_%d_%d.png"%[k,page])
	board.queue_free()
	await process_frame

func _benchmark(m,list:Array) -> void:
	Engine.max_fps=0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var rid:RID=m._vp.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid,true)
	var log:=[]
	# «paired» сравнивает два набора в одном окне и на одном контроллере.
	# Начинаем поочерёдно со старого и нового, чтобы сгладить прогрев GPU.
	var prior_mat:=ShaderMaterial.new()
	if "paired" in args:
		var old_shader:=Shader.new()
		old_shader.code=FileAccess.get_file_as_string(HOME+"archive/finish.gdshader")
		prior_mat.shader=old_shader
	for id in list:
		m.equip(id,true)
		var sequence:=([true,false] if id%2==0 else [false,true]) if "paired" in args or "fittings" in args else [false]
		var components:=[m._gloves[0],m._gloves[1],m._sleeves[0],m._sleeves[1],m._body]
		var original:=["glove","glove","sleeve","sleeve","body%d"%id]
		if id>=5:
			components.append(m._rotor)
			original.append("motion%d"%id)
		var mesh:=[]
		var paint:=[]
		for part in components:
			mesh.append(part.mesh)
			paint.append(part.material_override)
		for prior in sequence:
			if "fittings" in args:
				if prior: m.sync_mods(0,0,0,0)
				else: m.sync_mods(3,3,1,2,true)
			elif prior:
				for j in components.size():
					components[j].mesh=load(HOME+"archive/"+original[j]+".res")
					components[j].material_override=prior_mat
			var cpu:=[]
			var gpu:=[]
			var wall:=[]
			var submit:=[]
			await _frames(45)
			var last:=Time.get_ticks_usec()
			for i in 180:
				var start:=Time.get_ticks_usec()
				m.pose(1./60.,.78,false,Vector2.ZERO,true)
				submit.append((Time.get_ticks_usec()-start)*.001)
				if "offscreen" in args:
					RenderingServer.force_draw(false,1./60.)
					await process_frame
				else: await RenderingServer.frame_post_draw
				var stamp:=Time.get_ticks_usec()
				wall.append((stamp-last)*.001)
				last=stamp
				cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(rid))
				gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
			var info={"id":id,"archive":prior and "paired" in args,"kit":not prior and "fittings" in args,"cpu_ms":_summary(cpu),"gpu_ms":_summary(gpu),"pose_ms":_summary(submit),"wall_ms":_summary(wall),
				"triangles":m._vp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME),
				"draws":m._vp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)}
			print(info)
			log.append(info)
			for j in components.size():
				components[j].mesh=mesh[j]
				components[j].material_override=paint[j]
	RenderingServer.viewport_set_measure_render_time(rid,false)
	var out:=FileAccess.open(target+"render.json",FileAccess.WRITE)
	out.store_string(JSON.stringify(log,"\t"))
	out.close()

func _summary(a:Array) -> Array:
	a.sort()
	return [snappedf(a[a.size()>>1],.001),snappedf(a[floori(a.size()*.95)],.001)]
