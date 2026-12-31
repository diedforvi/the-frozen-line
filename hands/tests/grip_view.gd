extends SceneTree
## Повторяемый контроль кисти на неподвижном игровом фоне.
## Сначала выполнить hands/tests/survey.gd -- capture fresh offscreen.
## Для реальной сессии предназначен отдельный прогон grip_field.gd.
const Glove=preload("res://hands/outfit.gd")
const Model=preload("res://hands/viewmodel.gd")
const Mining=preload("res://core/mining.gd")
const SOURCE="user://hands_review/scene/"
const OUT="res://.cache/grasp130/"
var args:PackedStringArray
var target:="trial"
var stage:SubViewport
var sky:Dictionary
var m:Model
var camera:Camera3D
var light:=0
var images:=0

func _initialize() -> void:
	if DisplayServer.get_name()=="headless":
		quit(2)
		return
	root.unfocusable=true
	root.mouse_passthrough=true
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true)
	args=OS.get_cmdline_user_args()
	if not args.is_empty():target=args[0].get_file().validate_filename()
	if target in [".","..",""]:target="trial"
	target=OUT+target+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(target))
	call_deferred("_begin")

func _begin() -> void:
	var bag:=FileAccess.open(SOURCE+"light.var",FileAccess.READ)
	if not bag:
		push_error("Сначала нужен контрольный кадр из survey.gd")
		quit(1)
		return
	if "night" in args:light=3
	if "warm" in args:light=6
	sky=bag.get_var()[light]
	bag.close()
	stage=SubViewport.new()
	stage.handle_input_locally=false
	stage.own_world_3d=true
	stage.gui_disable_input=true
	stage.size=Vector2i(1280,800) if "final" in args else Vector2i(928,580)
	if "wide" in args: stage.size.y=roundi(float(stage.size.x)*9./16.)
	stage.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(stage)
	var back:=TextureRect.new()
	back.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	back.size=stage.size
	back.texture=ImageTexture.create_from_image(Image.load_from_file(SOURCE+"view%d.png"%light))
	stage.add_child(back)
	camera=Camera3D.new()
	camera.basis=sky.basis
	stage.add_child(camera)
	m=Model.new()
	camera.add_child(m)
	var list:=[]
	for token in args:
		if token.is_valid_int():list.append(int(token))
	if list.is_empty():list=range(10)
	if "mods" in args:m.sync_mods(3,3,1,2,true)
	for id in list:
		m._clock=.94
		m._snow=.145
		m._step=.0
		m._debris.clear()
		m.equip(id,true)
		if "swap" in args:
			var dest:int=(id+1)%10
			m.equip(dest)
			for k in 21:
				m.pose(1./60.,.0,false,Vector2.ZERO,true)
				await _save("swap%d_%02d"%[id,k])
			m.equip(id,true)
		if "grips" in args:
			var candidate:Array=[.0,.4,.8,1.2,1.6,2.,2.4,2.8,3.2]
			var grip=m._gloves[0].transform
			for i in candidate.size():
				m._gloves[0].basis=Basis(Vector3.UP,candidate[i])
				m.pose(.0,.0,false,Vector2.ZERO,true)
				await _save("grips%d_%d"%[id,i])
			m._gloves[0].transform=grip
			m.pose(.0,.0,false,Vector2.ZERO,true)
		if "stage" in args:
			for g in m._gloves:g.mesh=load(OUT+"stage/glove.res")
			var item:=OUT+"stage/body%d.res"%id
			if ResourceLoader.exists(item):m._body.mesh=load(item)
		m.set_light(sky.daylight,sky,light==6,light==3,light==6)
		await _save("rest_%d"%id)
		if "fit" in args:
			for side in 2:
				if side==1 and not m._gloves[1].visible:continue
				var x:=m._camera.global_transform
				var fov:=m._camera.fov
				var point:Vector3=m._gloves[side].global_position
				m._camera.look_at(point)
				m._camera.fov=rad_to_deg(2.*atan(.107/point.length()))
				await _save("near%d_%d"%[side,id])
				if side==0 and "reverse" in args:
					var v:Vector3=m._gloves[side].global_basis*Vector3(-.281,.082,.281)
					m._camera.look_at_from_position(point+v,point,m._gloves[side].global_basis.y)
					m._camera.fov=27.
					await _save("thumb_%d"%id)
				if side==0 and "arc" in args:
					for arc in 4:
						var v:Vector3=m._gloves[side].global_basis*Vector3(-.292,.037,.302)
						m._camera.look_at_from_position(point+v,point,m._gloves[side].global_basis.y)
						m._camera.fov=27.
						Glove.fit(m._gloves[side],.016,arc/3.,.0)
						await _save("arc%d_%d"%[arc,id])
					m._body.visible=false
					for k in 5:
						var v:Vector3=m._gloves[side].global_basis*Vector3(.0,.42,.053)
						m._camera.look_at_from_position(point+v,point,-m._gloves[side].global_basis.z)
						m._camera.fov=34.
						Glove.fit(m._gloves[side],.016,k*.25,.45)
						await _save("palm%d_%d"%[id,k])
					m._body.visible=true
					Glove.fit(m._gloves[side],.016,.0,.45)
				m._camera.global_transform=x
				m._camera.fov=fov
		if "inspect" in args:
			m.inspect_item=true
			for i in 29:m.pose(1./60.,.0,false,Vector2.ZERO,true)
			await _save("inspect_%d"%id)
			m.inspect_item=false
			for i in 29:m.pose(1./60.,.0,false,Vector2.ZERO,true)
		if "action" in args:
			for mode in 2:
				m.equip(id,true)
				var span:=Mining.duration(id,mode==1)
				m.strike(span,mode==1)
				var previous:=.0
				for u:float in [.16,.40,.57]:
					var goal:=u*span
					while previous<goal-.00001:
						var dt:=minf(goal-previous,1./60.)
						m.pose(dt,.0,false,Vector2.ZERO,true)
						previous+=dt
					await _save("a%d_%d_%02d"%[mode,id,roundi(100.*u)])
		print("Проверена модель ",id)
	stage.queue_free()
	await process_frame
	await process_frame
	print("Сохранено кадров ",images)
	quit()

func _save(tag:String) -> void:
	await process_frame
	RenderingServer.force_draw(false,1./60.)
	RenderingServer.force_draw(false,1./60.)
	var pic:=stage.get_texture().get_image()
	var stem:=target+tag
	var result:=pic.save_png(stem+".png") if "png" in args else pic.save_jpg(stem+".jpg",.949)
	if result==OK:images+=1
	else:push_error("Не удалось сохранить "+stem)
