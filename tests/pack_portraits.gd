extends SceneTree
## Снимает два исходных плана без плашек и рамок. По умолчанию кадры
## сохраняются в .cache. Для обновления игровых ресурсов передать -- pack,
## для раскадровки жеста и проверки телевизора в игре — -- trail.
const News=preload("res://story/reels/news.gd")
const Glasses=preload("res://story/reels/spectacles.gd")
const G=preload("res://story/reels/props.gd")
const Alder=preload("res://station/stops/alder.gd")
const OUT:="res://.cache/poses_2014/"
const RES:="res://story/reels/"
const SIZE=Vector2i(720,400)
const SMALL=Vector2i(346,192)
const Y=Vector3.UP
var opts:=OS.get_cmdline_user_args()
var graphics:=false
var failures:=0
var checks:=0
var view:=SubViewport.new()
var set_news:=News.new()
var gesture:Glasses
var board:=Image.create(SMALL.x*2,SMALL.y,false,Image.FORMAT_RGB8)

func _initialize()->void:
	graphics=DisplayServer.get_name()!="headless"
	if graphics:
		root.unfocusable=true
		root.mouse_passthrough=true
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true)
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_MOUSE_PASSTHROUGH,true)
	_go.call_deferred()

func _check(ok:bool,what:String)->void:
	checks+=1
	if ok:return
	if failures<12:push_error(what)
	failures+=1

func _go()->void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	view.own_world_3d=true
	view.size=Vector2i(1248,702)
	view.render_target_update_mode=SubViewport.UPDATE_DISABLED
	root.add_child(view)
	view.add_child(set_news)
	set_news.setup()
	gesture=set_news.spectacles
	_check(gesture.glasses.get_child_count()==4,"Линзы и оправа")
	_motion()
	if graphics:
		if "trail" in opts:
			await _trail()
			await _screen()
		else:await _pictures()
	for key in ["interview","ticket"]:
		var texture:=ResourceLoader.load(RES+key+".res","ImageTexture",ResourceLoader.CACHE_MODE_IGNORE) as ImageTexture
		_check(texture!=null and texture.get_size()==Vector2(SIZE),"Упаковка "+key)
	print("PORTRAITS checks=%d failures=%d"%[checks,failures])
	view.queue_free()
	await process_frame
	await process_frame
	quit(1 if failures>0 else 0)

func _sample(t:float)->void:
	set_news.pose("news",t/set_news.Sequence.TIME.news,true)

# Углы и длины костей на 60 Гц. Проверка кожи дороже, поэтому зазоры
# меряем отдельно на 10 Гц, включая весь поворот кисти у лица.
func _motion()->void:
	var hand:=gesture.palm
	var joints:=[gesture.glasses,gesture.upper,gesture.lower,hand]
	for chain in hand.bones.digits:joints.append_array(chain)
	var wire:=PackedVector3Array()
	for child in gesture.glasses.get_children():
		if child.mesh is ArrayMesh:wire.append_array(child.mesh.surface_get_arrays(0)[0])
	var before:=[]
	var wrist:=.0
	var peak:=.0
	var speed:=.0
	var face:=1.
	var pressure:=Vector2(1.,-1.)
	var contact:=Vector2(INF,-INF)
	var stamps:={}
	for j in 742:
		var t:=j/60.
		_sample(t)
		if j in [0,64,99,118,127,162,192,218,241,266,299,331,339,426,454,522,740]:
			stamps[j]=_snapshot(set_news)
		if t>=set_news.CUT_IN:continue
		var delta:=hand.position-gesture.lower.position
		_check(absf(delta.length()-Glasses.FOREARM)<.0001 and absf(gesture.lower.position.distance_to(Glasses.SHOULDER)-Glasses.UPPER)<.0001,"Длина рукава %.3f"%t)
		wrist=maxf(wrist,rad_to_deg(delta.angle_to(hand.basis.y)))
		for i in joints.size():
			var joint:Node3D=joints[i]
			var now:=joint.transform
			_check(now.is_finite() and is_equal_approx(now.basis.determinant(),1.),"Сустав %d в %.3f"%[i,t])
			if before.size()<=i:
				before.append(now)
			else:
				var prior:Transform3D=before[i]
				speed=maxf(speed,prior.origin.distance_to(now.origin)*60.)
				peak=maxf(peak,rad_to_deg(prior.basis.get_rotation_quaternion().angle_to(now.basis.get_rotation_quaternion())))
				before[i]=now
		if t>3.85 and t<4.44:
			var point:=gesture.glasses.transform*Glasses.TIP
			_check(point.distance_to(gesture.brow(t))<.0002,"Касание брови %.3f"%t)
			contact=Vector2(minf(contact.x,point.x),maxf(contact.y,point.x))
		if j%6==0:
			face=minf(face,_clearance(wire))
			if t>=2.15:
				var gap:=_hold()
				pressure=Vector2(minf(pressure.x,gap.x),maxf(pressure.y,gap.y))
	_check(contact.y-contact.x>.008,"Дужка не движется вдоль брови")
	_check(wrist<63. and peak<13. and speed<1.6,"Рывок или неестественный изгиб кисти")
	_check(face>-.0002,"Оправа проходит сквозь лицо")
	_check(pressure.x>-.0012 and pressure.y<.001,"Пальцы не держат шарнир")
	print("Запястье %.1f° · шаг %.2f° · скорость %.3f м/с · до кожи %.2f мм · захват %.2f…%.2f мм"%[wrist,peak,speed,face*1000.,pressure.x*1000.,pressure.y*1000.])
	_reload(stamps)

func _clearance(wire:PackedVector3Array)->float:
	var face:=gesture.actor.head
	var offset:=face.transform.affine_inverse()*gesture.glasses.transform
	var near:=1.
	for p in offset*wire:
		if p.y<.0 or p.y>.205 or absf(p.x)>.073 or p.z>.119:continue
		near=minf(near,p.z-face._z(p.x,p.y))
	return near

# Подушечки большого и указательного пальцев. Вершины пальцев
# деформируются теми же двумя костями, что при выводе в эфир.
func _hold()->Vector2:
	var palm:=gesture.palm
	var skeleton:=palm.bones
	var model:=skeleton.model
	var arrays:=model.mesh.surface_get_arrays(0)
	var pos:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var bone:PackedInt32Array=arrays[Mesh.ARRAY_BONES]
	var weights:PackedFloat32Array=arrays[Mesh.ARRAY_WEIGHTS]
	var origin:=gesture.glasses.transform.affine_inverse()*palm.transform
	origin.origin-=Glasses.HINGE
	var bones:Array[Transform3D]=[]
	for i in skeleton.get_bone_count():
		bones.append(origin*skeleton.get_bone_global_pose(i)*model.skin.get_bind_pose(i))
	var finger:=[1.,1.]
	for i in pos.size():
		var a:=bone[i*4]
		if a>=6 and a<24:continue
		var b:=bone[i*4+1]
		var point:=bones[a]*pos[i]*weights[i*4]+bones[b]*pos[i]*weights[i*4+1]
		var d:=point.abs()-Vector3(.004,.003,.0035)
		var k:=int(a>=24)
		finger[k]=minf(finger[k],maxf(d.x,maxf(d.y,d.z)))
	return Vector2(minf(finger[0],finger[1]),maxf(finger[0],finger[1]))

func _snapshot(stage:News)->Array[Transform3D]:
	var transforms:Array[Transform3D]=[stage.lens.transform]
	var shown:Node3D=stage.interview if stage.interview.visible else stage.family
	for part in shown.find_children("*","Node3D",true,false):
		if part.is_visible_in_tree():transforms.append(part.transform)
	return transforms

func _reload(stamps:Dictionary)->void:
	var again:=News.new()
	view.add_child(again)
	again.setup()
	var times:=stamps.keys()
	for i in times.size():
		# Перемотка через границы двух планов. Начинаем с середины.
		var j:int=times[(7*i+8)%times.size()]
		again.show()
		var fraction:=j/(60.*again.Sequence.TIME.news)
		for pause in 2:
			again.pose("news",fraction,true)
			var after:=_snapshot(again)
			_check(after.size()==stamps[j].size(),"План после перехода")
			for k in mini(after.size(),stamps[j].size()):
				_check(after[k].is_equal_approx(stamps[j][k]),"Повтор кадра %d, часть %d"%[j,k])
		again.suspend()
		_check(not again.visible and again.transmission.render_target_update_mode==SubViewport.UPDATE_DISABLED,"Остановка сигнала")
	again.free()

func _trail()->void:
	var plate:=set_news.transmission
	var reel:=Image.create(320*5,240*6,false,Image.FORMAT_RGB8)
	for j in 30:
		var t:=.73+j*.164
		_sample(t)
		for i in 2:await RenderingServer.frame_post_draw
		var pic:=plate.get_texture().get_image()
		pic.convert(Image.FORMAT_RGB8)
		pic.resize(320,240,Image.INTERPOLATE_LANCZOS)
		reel.blit_rect(pic,Rect2i(0,0,320,240),Vector2i((j%5)*320,(j/5)*240))
	_check(reel.save_png(OUT+"trail.png")==OK,"Раскадровка")

func _screen()->void:
	var camera:=Camera3D.new()
	view.add_child(camera)
	camera.near=.013
	camera.far=52.
	camera.current=true
	camera.environment=set_news.environment
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	for move in [true,false]:
		var before:=PackedByteArray()
		for i in 4:
			var t:float=[Glasses.MARK,6.39,8.1,Glasses.MARK][i]
			set_news.show()
			set_news.pose("news",t/set_news.Sequence.TIME.news,move)
			camera.fov=set_news.field
			camera.look_at_from_position(set_news.eye,set_news.subject,Y)
			for j in 3:await RenderingServer.frame_post_draw
			if i in [0,3]:
				var shot:=view.get_texture().get_image()
				if i==0:
					before=shot.get_data()
					var name:="television" if move else "still"
					_check(shot.save_png(OUT+name+".png")==OK,"Телевизор "+name)
				else:
					_check(before==shot.get_data(),"Изображение при возврате к жесту")
			set_news.suspend()

func _pictures()->void:
	var plate:=set_news.transmission
	plate.size=SIZE*2
	plate.msaa_3d=Viewport.MSAA_4X
	for part in plate.get_children():
		if part is Control:part.hide()
	for text in set_news.mic.get_children():
		if text is Label3D:text.hide()
	_sample(Glasses.MARK)
	set_news.lower.hide()
	set_news.film.reparent(set_news.interview,false)
	# Объектив архива и камера над окошком пишут с разных высот.
	var eye:=Vector3(-.004,1.586,1.08)
	var aim:=Vector3(-.137,1.465,.067)
	_camera(eye,aim,20.2)
	await _save("interview",0)
	_counter()
	var actor:=set_news.presenter
	actor.act(Glasses.MARK,Vector3(-.094,.249,-.038),Vector2(.016,.14),.0,.41)
	gesture.sample(Glasses.MARK)
	eye=Vector3(-.142,1.956,1.127)
	aim=Vector3(-.119,1.465,.074)
	_camera(eye,aim,17.38)
	await _save("ticket",1)
	_check(board.save_png(OUT+"pair.png")==OK,"Размер планшета")

func _counter()->void:
	for part in set_news.interview.get_children():
		if part!=set_news.presenter and part!=set_news.film:part.hide()
	var place:=Alder.new()
	place.start(set_news.interview,"Касса")
	place._hall()
	place.finish()
	var world:=Transform3D(Basis(Y,Alder.HALL_TURN),Alder.HALL)
	var counter:=Transform3D(Basis(Y,1.247),Vector3(-.047,.0,-.051))
	place.shell.transform=counter*Transform3D(Basis.IDENTITY,Vector3(-1.152,.051,-1.708)).affine_inverse()*world.affine_inverse()
	for label in place.shell.find_children("*","Label3D",true,false):label.hide()
	var env:=set_news.lens.environment
	env.background_color=Color("#b2ccda")
	env.ambient_light_color=Color("#96bfd9")
	env.ambient_light_energy=.345
	G.omni(set_news.interview,Vector3(-.76,1.93,.79),Color("#b1dbff"),.47,3.8)
	G.omni(set_news.interview,Vector3(.521,1.797,-.689),Color("#ffac5d"),1.038,1.85)
	G.omni(set_news.interview,Vector3(.18,1.133,.91),Color("#dce8f4"),.242,2.48)

func _camera(eye:Vector3,aim:Vector3,fov:float)->void:
	set_news.lens.fov=fov
	set_news.lens.look_at_from_position(eye,aim,Y)
	set_news.frame(eye,aim,fov,.45,3.47)

func _save(id:String,index:int)->void:
	var plate:=set_news.transmission
	var frame:=gesture.glasses.transform
	_check((frame*Glasses.TIP).distance_to(gesture.brow(Glasses.MARK))<.0002,"Положение дужки "+id)
	var delta:=gesture.palm.position-gesture.lower.position
	_check(rad_to_deg(delta.angle_to(gesture.palm.basis.y))<63.,"Угол кисти "+id)
	_check(_hold().abs().length()<.0012,"Захват оправы "+id)
	plate.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	for i in 3:await RenderingServer.frame_post_draw
	var photo:=plate.get_texture().get_image()
	photo.convert(Image.FORMAT_RGB8)
	photo.resize(SIZE.x,SIZE.y,Image.INTERPOLATE_LANCZOS)
	_check(photo.save_png(OUT+id+".png")==OK,"Сохранение "+id)
	if "pack" in opts and failures==0:
		var texture:=ImageTexture.create_from_image(photo)
		_check(ResourceSaver.save(texture,RES+id+".res",ResourceSaver.FLAG_COMPRESS)==OK,"Ресурс "+id)
		var saved:=ResourceLoader.load(RES+id+".res","ImageTexture",ResourceLoader.CACHE_MODE_IGNORE) as ImageTexture
		_check(saved!=null and saved.get_image().get_data()==photo.get_data(),"Точность записи "+id)
	photo.resize(SMALL.x,SMALL.y,Image.INTERPOLATE_LANCZOS)
	board.blit_rect(photo,Rect2i(Vector2i.ZERO,SMALL),Vector2i(index*SMALL.x,0))
