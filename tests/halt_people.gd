extends SceneTree
## Изолированная площадка с небом игры. Настройки и слоты не открываются.
## С графикой собирает два сводных листа. Аргумент full после -- сохраняет
## и отдельные кадры. Там же можно перечислить нужных жителей.
const Person=preload("res://station/stops/person.gd")
const Gear=preload("res://station/stops/wardrobe_tools.gd")
const Air=preload("res://world/atmosphere.gd")
const G=preload("res://world/geometry.gd")
const OUT:="res://.cache/halt_people/"
const JOBS:=["idle","talk","walk","sit","work","read","wave","carry","drink","paint","watch","warm","sweep","measure","write","pull"]
const DUTY:={
	"lida":"wave","stoker":"warm","egor":"measure","sawyer":"sit","cook":"work",
	"stacker1":"pull","stacker2":"sit","trucker":"work","sonya":"write","raya":"wave",
	"anton":"work","porter":"carry","granny":"wave","boy":"walk","vendor":"write","cleaner":"sweep",
	"grisha":"paint","welder":"pull","trolley":"warm","asya":"paint","marat":"work",
	"miner1":"work","miner2":"warm","keeper":"paint","crane":"sit","foreman":"sit",
	"tamara":"watch","radio":"work","tech":"pull","chef":"carry","observer":"drink",
	"zoya":"read","rescue1":"pull","rescue2":"work","electric":"work",
	"seamstress":"work","driver":"sweep","arkady":"read","helper":"warm",
	"boatman":"wave","dock1":"pull","dock2":"work",
}
var failures:=0
var checks:=0
var graphics:=false
var view:=SubViewport.new()
var lens:=Camera3D.new()
var scene:=Node3D.new()
var faces:Image
var work:Image
var args:=OS.get_cmdline_user_args()
var selected:=[]
var seat:Node3D

func _initialize()->void:
	graphics=DisplayServer.get_name()!="headless"
	if graphics:
		root.unfocusable=true
		root.mouse_passthrough=true
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true)
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_MOUSE_PASSTHROUGH,true)
	_go.call_deferred()

func _check(test:bool,reason:String)->void:
	checks+=1
	if test:return
	if failures<12:push_error(reason)
	failures+=1

func _go()->void:
	for id in args:
		if DUTY.has(id):selected.append(id)
	if selected.is_empty():selected=DUTY.keys()
	_check(DUTY.size()==42 and DUTY.size()==Person.Wardrobe.COATS.size() and DUTY.size()==Person.Features.LOOK.size(),"Состав жителей")
	view.size=Vector2i(832,832)
	view.own_world_3d=true
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	view.scaling_3d_scale=1.
	root.add_child(view)
	view.add_child(scene)
	scene.add_child(lens)
	if graphics:_stage()
	var cold:=0
	var warm:=0
	var times:=[]
	var count:=0
	var worst:=0
	var stage_nodes:=Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
	for id in selected:
		var human:=_create(id)
		var start:=Time.get_ticks_usec()
		human.setup(id)
		var elapsed:=Time.get_ticks_usec()-start
		cold+=elapsed
		worst=maxi(worst,elapsed)
		_check(human.contact.collision_layer==8 and human.contact.get_meta("point")==id and human.contact.get_meta("action")=="halt","Цель "+id)
		_skeleton(human)
		var face_mesh:=human.body.portrait.face.mesh
		var coat_mesh:=human.body.bust.find_children("*","MeshInstance3D",false,false)[0].get("mesh") as Mesh
		var tracked:={}
		start=Time.get_ticks_usec()
		for job in JOBS:
			_check_pose(human,job,.91,"Фигура "+id)
			tracked[job]=_snapshot(human)
			_check_pose(human,job,3.8,"Жест "+id)
		times.append((Time.get_ticks_usec()-start)*.001/(2.*JOBS.size()))
		_contacts(human)
		if graphics:await _record(human,id,count)
		human.queue_free()
		await process_frame
		var again:=_create(id)
		start=Time.get_ticks_usec()
		again.setup(id)
		var elapsed2:=Time.get_ticks_usec()-start
		warm+=elapsed2
		_skeleton(again)
		_check(again.body.portrait.face.mesh==face_mesh and again.body.bust.find_children("*","MeshInstance3D",false,false)[0].get("mesh")==coat_mesh,"Повторное использование сеток "+id)
		for job in JOBS:
			_check_pose(again,job,.91,"Загрузка "+id)
			var second:=_snapshot(again)
			for j in second.size():
				_check(tracked[job][j].is_equal_approx(second[j]),"Разная поза %s %s, часть %d"%[id,job,j])
		again.queue_free()
		await process_frame
		_check(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)==stage_nodes,"Не все детали выгружены "+id)
		count+=1
		print("%s · %.3f / %.3f мс"%[id,elapsed*.001,elapsed2*.001])
	times.sort()
	if graphics:
		_check(faces.save_jpg(OUT+"faces.jpg",.973)==OK,"Сводный лист лиц")
		_check(work.save_jpg(OUT+"work.jpg",.97)==OK,"Сводный лист работ")
	print("HALT_PEOPLE people=%d checks=%d failures=%d cold_avg_ms=%.3f peak_ms=%.3f warm_avg_ms=%.3f pose_check_med_ms=%.3f"%[count,checks,failures,cold*.001/count,worst*.001,warm*.001/count,times[times.size()/2]])
	view.queue_free()
	await process_frame
	await process_frame
	quit(1 if failures>0 else 0)

func _create(id:String)->Person:
	var p:=Person.new()
	scene.add_child(p)
	p.position=Vector3(26.,.046,-1300.)
	p.rotation.y=.4 if id=="lida" else -.21
	return p

func _snapshot(p:Person)->Array[Transform3D]:
	var result:Array[Transform3D]=[p.head.transform,p.body.pelvis.transform,p.body.bust.transform]
	for part in p.actor.joints:result.append(part.transform)
	for prop in p.gestures.props+p.body.fists:
		result.append(prop.transform if prop.visible else Transform3D.IDENTITY)
	return result

func _check_pose(human:Person,job:String,t:float,what:String)->void:
	var eye:=human.to_global(Vector3(.081,1.601,-2.14))
	human.pose(t,job,t*TAU,1. if job=="walk" else 0.,eye,job=="talk")
	var pos:=human.head.global_position
	var h:=pos.y-human.global_position.y
	_check(human.head.global_transform.is_finite() and h>.78 and h<1.84,what+" "+job+" голова")
	var bottom:=INF
	for chain in human.body.leg:
		bottom=minf(bottom,chain[2].to_global(Vector3(0.,-.092,0.)).y-human.global_position.y)
	_check(absf(bottom)<.017,what+" "+job+" стопы %.3f"%bottom)
	for limb in human.body.arm:
		_check(limb[2].global_transform.is_finite() and limb[2].global_position.distance_to(limb[0].global_position)<.709*human.size_factor,what+" "+job+" рука")
	for i in 2:
		_check(human.body.fists[i].visible!=human.body.resting[i].visible,what+" "+job+" рукавица")
		if job=="idle":_check(not human.gestures.props[i].visible and human.body.resting[i].visible,what+" предмет остался в руке")
	if job=="wave":
		var glove:=human.body.fists[1]
		_check(glove.visible and glove.get_blend_shape_value(0)>.95,what+" открытая ладонь")

func _skeleton(p:Person)->void:
	var portrait:=p.body.portrait
	for part in [portrait.face,portrait.smile]+portrait.eyes:
		_check(part.is_inside_tree() and p.head.get_node_or_null(NodePath(part.name))==part,p.key+" деталь головы")
	for j in 2:
		var palm:Node3D=p.body.arm[j][2]
		for part in [p.body.resting[j],p.body.fists[j]]:
			_check(palm.get_node_or_null(NodePath(part.name))==part,p.key+" деталь ладони")

func _contacts(p:Person)->void:
	var left:=p.gestures.props[0]
	var right:=p.gestures.props[1]
	var eye:=p.to_global(Vector3(.0,1.66,-1.2))
	for side in 2:
		var ankle:Node3D=p.body.leg[side][2]
		for phase in [.048,.449]:
			p.pose(.72,"walk",TAU*(phase+.5*side),1.,eye,false)
			var local:=p.to_local(ankle.global_position)
			_check(absf(local.z-(1.22*phase-.305))<.003 and absf(local.y-.092*p.size_factor)<.003,p.key+" скольжение опорной ноги")
			_check(p.marks[side+1].position.y>.05 and absf(p.marks[side+1].position.z-local.z+.064*p.size_factor)<.003,p.key+" тень под подошвой")
	var height:=p.contact.position.y
	p.pose(.72,"sit",.0,.0,eye,false)
	_check(p.contact.position.y<height and absf(p.body.pelvis.position.y-p.seat_height-.098*p.size_factor)<.001,p.key+" высота посадки")
	match p.key:
		"egor":
			p.pose(.31,"measure",.0,.0,eye,false)
			for j in 2:
				var grip:=left.transform*Vector3(.205*(j*2-1),.0,.0)
				_check(left.visible and grip.distance_to(p.actor.grip[j])<.006,"Хват складного метра")
		"stacker1","stacker2":
			var start:=.0 if p.key=="stacker1" else 5.
			for phase in [.23,.89]:
				p.pose(start+phase,"pull",.0,.0,eye,false)
				for j in 2:
					var grip:=Vector3(.2*(j*2-1),1.05,-.58 if phase<.6 else -.72)
					_check(p.body.fists[j].visible and grip.distance_to(p.actor.grip[j])<.012,"Толчок тележки "+p.key+" "+str(p.actor.grip[j]))
		"asya","keeper":
			p.pose(.93,"paint",.0,.0,eye,false)
			var brush:=p.key=="asya"
			var tip:=right.transform*(Vector3.UP*.213 if brush else Vector3.FORWARD*.029)
			_check(right.visible and absf(tip.z+(.58 if brush else .60))<.004 and absf(tip.y-1.38)<(.03 if brush else .2),"Контакт с поверхностью "+p.key)
			if not brush:_check(p.actor.grip[1].distance_to(right.position+Vector3.BACK*.034)<.003,"Захват тряпки")
		"driver":
			p.pose(.93,"sweep",.0,.0,eye,false)
			var bristles:=left.position.y-.142*absf(left.basis.x.y)
			_check(left.visible and absf(left.position.z+.665)<.002 and absf(bristles-.296)<.016,"Нижняя ступенька автобуса")
		"porter":
			for job in ["talk","walk","carry","watch"]:
				p.pose(.27,job,1.24,1. if job=="walk" else .0,eye,false)
				_check(right.visible and absf((right.transform*Gear.WHEEL).y-.043)<.004,"Колёса чемодана "+job)
		"sonya","raya","tamara","vendor","observer":
			for t in [.14,1.27,3.54]:
				p.pose(t,"write",.0,.0,eye,false)
				var mark:=left.transform.affine_inverse()*(right.transform*Gear.MARK)
				_check(left.visible and right.visible and left.basis.y.z>.36 and absf(mark.y-.024)<.004 and absf(mark.x)<.11 and absf(mark.z)<.13,"Карандаш на бумаге "+p.key+" "+str(mark))
		"zoya":
			var pencil:=p.features.writing.mesh
			p.exchange_pencil(true)
			_check(p.features.writing.mesh!=pencil,"Смена карандаша")
			p.exchange_pencil(false)
			_check(p.features.writing.mesh==pencil,"Возврат карандаша")
		"crane","foreman":
			for k in 21:
				p.pose(.33+.06*k-p.offset,"sit",.0,.0,eye,false)
				var grip:=p.actor.grip[1]
				_check(grip.z>-.407 or grip.y>.891,"Над доской "+p.key)
	p.pose(1.47,"idle",.0,.0,eye,false)
	_check(not left.visible and not right.visible and is_equal_approx(p.contact.position.y,height),"Сброс позы "+p.key)

func _stage()->void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var layers:=ceili(selected.size()/6.)
	work=Image.create(6*254,layers*337,false,Image.FORMAT_RGB8)
	faces=Image.create(6*254,layers*254,false,Image.FORMAT_RGB8)
	var air:=Air.new(false)
	scene.add_child(air)
	air.settings(2,false)
	air.follow(Vector3(26.,1.62,-1300.),.2,9.2,0,false)
	lens.near=.023
	lens.far=240.
	lens.current=true
	var floor_mesh:=G.new()
	floor_mesh.box(Vector3(26.,-.062,-1300.),Vector3(66.,.205,66.),Color("#d7dee4"))
	floor_mesh.box(Vector3(26.,2.55,-1297.),Vector3(12.,5.2,.22),Color("#8d907b"))
	floor_mesh.node(scene)
	var stool:=G.new()
	stool.box(Vector3(.0,.437,.0),Vector3(.68,.046,.34),Color("#815439"))
	for side in [-1,1]:stool.box(Vector3(.26*side,.21,.0),Vector3(.051,.42,.3),Color("#694936"))
	seat=stool.node(scene)
	seat.visible=false

func _record(p:Person,id:String,n:int)->void:
	var focus:=p.to_global(Vector3(.0,1.59*p.size_factor,-.09))
	var eye:=p.to_global(Vector3(.22,1.61,-1.38))
	lens.look_at_from_position(eye,focus,Vector3.UP)
	lens.fov=17.
	p.pose(.791,"talk",.0,.0,eye,true)
	focus=p.head.to_global(Vector3(.0,.094,-.067))
	lens.look_at(focus)
	var face:=await _frame(id+"_face")
	face.resize(254,254,Image.INTERPOLATE_LANCZOS)
	faces.blit_rect(face,Rect2i(0,0,254,254),Vector2i(254*(n%6),254*(n/6)))
	var task:String=DUTY[id]
	if task=="sit":
		seat.transform=p.transform
		seat.show()
	eye=p.to_global(Vector3(1.48,1.507,-2.75))
	focus=p.to_global(Vector3(.0,.885,-.097))
	lens.look_at_from_position(eye,focus,Vector3.UP)
	lens.fov=39.
	var t:=.281 if id in ["stacker1","egor"] else 1.69
	if id=="lida":t=.819
	if id=="tamara":t=3.19-p.offset
	if id=="sawyer":t=2.91-p.offset
	p.pose(t,task,.411,1. if task=="walk" else .0,eye,false)
	var figure:=await _frame(id+"_work")
	figure=figure.get_region(Rect2i(104,0,624,832))
	figure.resize(254,337,Image.INTERPOLATE_LANCZOS)
	work.blit_rect(figure,Rect2i(0,0,254,337),Vector2i(254*(n%6),337*(n/6)))
	seat.hide()

func _frame(key:String)->Image:
	for i in 2:await RenderingServer.frame_post_draw
	var pic:=view.get_texture().get_image()
	pic.convert(Image.FORMAT_RGB8)
	if "full" in args:_check(pic.save_jpg(OUT+key+".jpg",.971)==OK,"Кадр "+key)
	return pic
