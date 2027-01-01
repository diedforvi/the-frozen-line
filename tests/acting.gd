extends SceneTree
## Проверка поз актёров на отдельных сценических площадках.
## Без главной сцены, пользовательских настроек и игровых сохранений.
const Cut=preload("res://story/sequence.gd")
const PATH:="res://.cache/acting140/"
const CUES:={
	"stairs":[5.22,6.11],
	"cabinet":[.43,1.56,2.13,2.67,4.35],
	"projector":[2.96],
	"boxes":[1.31,1.55,2.15,3.54],
	"note":[.27],
	"dial":[3.016,3.163],
	"ribbon":[2.31,3.43,5.23,7.01],
	"trowel":[1.71,2.46,3.01,3.84,4.89],
	"lamp":[1.86,3.33,4.21,5.44],
	"tape":[1.95,2.78,3.37,4.03],
	"give":[2.23,2.78,3.23,3.95],
	"other":[.37,1.76,2.69,3.66,4.93],
	"silence":[.44,1.74,2.89]
}
const Motion=preload("res://station/motion.gd")
const Building=preload("res://station/building.gd")
const Sound=preload("res://story/sound.gd")
const Calls=preload("res://story/channel.gd")
const Ch=preload("res://core/chapter.gd")
const ANGLES:={
	"ribbon":[2.1,5.481],"trowel":[1.36,3.12],"lamp":[1.193,3.49],
	"tape":[1.791,4.181],"give":[1.15,2.1],"other":[],"silence":[]
}

var opts:=OS.get_cmdline_user_args()
var draw:=false
var view:=SubViewport.new()
var lens:=Camera3D.new()
var stage
var current:=""
var failures:=0
var checks:=0
var count:=0
var out:=""
var board:=Image.new()
var heads:=Image.new()
var moving:=true

func _initialize()->void:
	draw=DisplayServer.get_name()!="headless"
	if draw:
		root.unfocusable=true
		root.mouse_passthrough=true
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true)
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_MOUSE_PASSTHROUGH,true)
	_run.call_deferred()

func _check(ok:bool,what:String)->void:
	checks+=1
	if ok:return
	failures+=1
	if failures<=10:push_error(what)

func _run()->void:
	view.own_world_3d=true
	view.size=Vector2i(1280,720)
	if "small" in opts:view.size=Vector2i(800,450)
	if "tall" in opts:view.size=Vector2i(1152,720)
	if "large" in opts:view.size=Vector2i(1920,1080)
	view.scaling_3d_scale=.8 if "low" in opts else 1.
	view.gui_disable_input=true
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	view.add_child(lens)
	lens.current=true
	moving=not "still" in opts
	out=PATH+("before" if "before" in opts else "after")
	for key in ["small","tall","large","low","still"]:
		if key in opts:out+="-"+key
	out+="/"
	var list:=[]
	for arg in opts:
		var shot:=arg.get_slice("@",0)
		if shot in CUES:
			if "@" in arg:
				for x in arg.get_slice("@",1).split(","):list.append([shot,float(x)])
			else:
				for t in CUES[shot]:list.append([shot,t])
	if "compare" in opts and not draw:
		_compare()
	elif "audit" in opts and not draw:
		_audit()
	elif list.is_empty():
		for shot in CUES:
			for t in CUES[shot]:list.append([shot,t])
	if draw:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
		board=Image.create(4*352,198*ceili(list.size()/4.),false,Image.FORMAT_RGB8)
		heads=Image.create(6*208,208*ceili(list.size()/6.),false,Image.FORMAT_RGB8)
	for mark in list:
		var shot:String=mark[0]
		var t:float=mark[1]
		_room(shot)
		stage.sample(shot,t/Cut.TIME[shot],moving)
		_check(lens.global_transform.is_finite() and lens.current,"Объектив "+shot)
		if draw:await _capture(shot,t,list.size())
	if draw:
		_check(board.save_jpg(out+"plans.jpg",.943)==OK,"Сводный лист")
		_check(heads.save_jpg(out+"faces.jpg",.963)==OK,"Портреты")
	print("Проверок %d · ошибок %d · кадров %d"%[checks,failures,count])
	view.queue_free()
	await process_frame
	await process_frame
	quit(1 if failures>0 else 0)

func _room(shot:String)->void:
	var name:=Cut.stage(shot)
	if name==current:return
	if stage:
		view.remove_child(stage)
		stage.free()
	lens.environment=null
	lens.attributes=null
	lens.set_perspective(55.,.02,120.)
	lens.h_offset=.0
	lens.v_offset=.0
	current=name
	var now:=Time.get_ticks_usec()
	stage=load("res://story/"+name+".gd").new()
	view.add_child(stage)
	if name=="platform":stage.configure(shot,{},false)
	stage.install(lens)
	print("%s • %d узлов • %.1f мс"%[name,stage.find_children("*","",true,false).size(),(Time.get_ticks_usec()-now)*.001])

func _subject(shot:String,t:float):
	if shot in ["other","silence"]:return stage.girl
	if shot=="tape" or shot=="ribbon" and t<5.481:return stage.vera
	if shot in ["ribbon","trowel","lamp","give"]:return stage.timur
	return null

func _capture(shot:String,t:float,total:int)->void:
	for i in 3:await RenderingServer.frame_post_draw
	var pic:=view.get_texture().get_image()
	var stem:=shot+"_%04d"%roundi(100.*t)
	_check(not pic.is_empty() and pic.get_size()==view.size,"Размер снимка "+stem)
	if not "sheet" in opts:
		_check(pic.save_jpg(out+stem+".jpg",.960)==OK,"Снимок "+stem)
	pic.convert(Image.FORMAT_RGB8)
	var actor=_subject(shot,t)
	if actor:
		var portrait=actor.person.portrait
		for i in 2:
			var state:Vector4=portrait.eyes[i].get_instance_shader_parameter(&"pupil")
			var p:Vector3=portrait.pupils[i].position
			_check(Vector2(state.x,state.y).distance_to(Vector2(p.x,p.y)*1000.)<.001,
				"Центр радужки "+stem)
		var mouth:Vector4=portrait.smile.get_instance_shader_parameter(&"expression")
		_check(absf(portrait.smile.scale.y-1.-1.748*mouth.w)<.00001
			and portrait.face.get_instance_shader_parameter(&"expression")==mouth,"Челюсть "+stem)
		var head:Node3D=actor.person.head
		var point:=head.to_global(Vector3(.0,.076,-.073))
		var c:=lens.unproject_position(point)
		var dy:=maxf(48.,(lens.unproject_position(point+lens.global_basis.y*.146)-c).length())
		var crop:=pic.get_region(Rect2i(Vector2i(c-Vector2.ONE*dy),Vector2i.ONE*roundi(2.*dy)))
		if not crop.is_empty():
			crop.resize(208,208,Image.INTERPOLATE_LANCZOS)
			heads.blit_rect(crop,Rect2i(0,0,208,208),Vector2i(208*(count%6),208*(count/6)))
	pic.resize(352,198,Image.INTERPOLATE_LANCZOS)
	board.blit_rect(pic,Rect2i(0,0,352,198),Vector2i(352*(count%4),198*(count/4)))
	print("Кадр %s · %d/%d"%[stem,count+1,total])
	count+=1

## Восстанавливаем направление из положения центра на развёрнутой
## роговице. Координата из шейдера при повороте глаза не равна
## координате зрачка в системе головы.
func _difference(face)->float:
	var mismatch:=.0
	for j in 2:
		var eye:Node3D=face.eyes[j]
		var point:Vector3=eye.basis*(face.pupils[j].position-face.OPTIC_AXIS)
		var ray:=Vector3(point.x/face.RADIUS.x,point.y/face.RADIUS.y,.0)
		ray.z=-sqrt(maxf(.0,1.-ray.length_squared()))
		var real:Vector3=face.face.global_basis.orthonormalized()*ray
		var goal:Vector3=face.attention-eye.to_global(face.OPTIC_AXIS)
		mismatch=maxf(mismatch,rad_to_deg(real.angle_to(goal)))
	return mismatch

func _object(shot:String,t:float)->Vector3:
	match shot:
		"ribbon":
			if t>=2.24 and t<=4.86 or t>=6.48:return lens.global_position
			if t>=5.2 and t<=5.97:return stage.book.end.to_global(Vector3(.0,-.097,.003))
		"trowel":
			if t>=1.83 and t<=3.03 or t>=4.46:return lens.global_position
			if t>=3.41 and t<=4.13:return stage.shovel.to_global(Vector3(.0,.081,.0))
		"lamp":
			if t>=1.2 and t<=3.23:return stage.to_global(stage.HIT)
			if t>=3.66:return lens.global_position
		"tape":
			# Независимые коэффициенты смещения в центрах отпечатков.
			var bend:float=stage.strip.sheet.get_shader_parameter("curling")
			var fold:float=stage.strip.sheet.get_shader_parameter("fold")
			if t>=1.8 and t<=2.22:
				return stage.strip.to_global(Vector3(-.118848,-.029553,.006663)
					+Vector3(.0,-.024371,-.001747)*bend+Vector3(.0,-.000015,.002151)*fold)
			if t>=3.33 and t<4.18:
				return stage.strip.to_global(Vector3(.115881,-.030292,.005605)
					+Vector3(.0,-.024697,.028755)*bend+Vector3(.0,-.000012,-.004344)*fold)
			if t>=2.59 and t<=2.98:return lens.global_position
		"give":
			if t>=2.1 and t<2.56:return stage.hands.toy.to_global(Vector3.UP*.119)
			if t>=2.92:return lens.global_position
		"other","silence":
			if shot=="other" and t>=1.87 and t<=2.19:return stage.console.to_global(stage.DIODE)
			if shot=="silence" and t>=1.4 and t<=1.85:
				return stage.hall.to_global(stage.Desk.Course.NODES.log+Vector3.UP*.057)
	return Vector3.INF

func _pose(a)->Array:
	var f=a.person.portrait
	return [a.person.head.transform,f.pupils[0].position,f.pupils[1].position,
		f.smile.transform,f.feeling,f.attention,lens.global_transform]

func _test_marks(shot:String)->void:
	var worst:=.0
	var worst_t:=.0
	var locked:=.0
	var locked_t:=.0
	var coasting:=.0
	var arm:=.0
	var marks:=0
	var poses:=0
	var fixed:={}
	var fps:=60. if "fine" in opts else 30.
	var start:=Time.get_ticks_usec()
	var end:float={"other":5.409,"silence":3.509}.get(shot,Cut.TIME[shot])
	for motion in [false,true]:
		var past:Node3D
		var angle:=Quaternion.IDENTITY
		for i in ceili(fps*end)+1:
			var t:=minf(end,float(i)/fps)
			var u:float=t/Cut.TIME[shot]
			stage.sample(shot,u,motion)
			var actor=_subject(shot,t)
			var face=actor.person.portrait
			if not motion:
				var cut:=0
				for at in ANGLES[shot]:
					if Cut.TIME[shot]*u>=at:cut+=1
				if not fixed.has(cut):fixed[cut]=[lens.global_transform,lens.fov]
				_check(fixed[cut][0].is_equal_approx(lens.global_transform)
					and is_equal_approx(lens.fov,fixed[cut][1]),"Камера "+shot+" %.3f"%t)
			var target:=_object(shot,t)
			var mismatch:=_difference(face)
			_check(face.attention.is_finite() and is_finite(mismatch),"Цель "+shot)
			poses+=1
			if mismatch>worst:
				worst=mismatch
				worst_t=t
			if target.is_finite():
				_check(face.attention.distance_to(target)<.00001,"Неверная опора "+shot+" %.3f"%t)
				if target==lens.global_position:
					var mid:Vector3=actor.person.head.to_global(Vector3(.0,.087,-.085))
					var uv:=lens.unproject_position(mid)/Vector2(view.size)
					_check(Rect2(.03,.06,.94,.79).has_point(uv),"Глаза вне кадра "+shot+" %.3f"%t)
				if mismatch>locked:
					locked=mismatch
					locked_t=t
				marks+=1
			# В начале ribbon Вера указывает издалека, в руке нет предмета.
			if shot!="ribbon" or actor==stage.timur:
				arm=maxf(arm,actor.error)
				_check(actor.error<.004,"Контакт "+shot)
			var turn:Quaternion=actor.person.head.quaternion
			if past==actor:coasting=maxf(coasting,rad_to_deg(angle.angle_to(turn)))
			angle=turn
			past=actor
			if i%11==3:
				var p:=_pose(actor)
				if i%22==3:stage.sample(shot,.026,!motion)
				stage.sample(shot,u,motion)
				var repeated:=_pose(actor)
				for k in p.size():
					_check(p[k].is_equal_approx(repeated[k]),"Повтор "+shot+" %.3f · %d"%[t,k])
			if "trace" in opts and motion and i%6==0:
				print("%s %.2f  %s  %s  %.2f  %.2f"%[shot,t,actor.person.head.rotation,face.attention,mismatch,actor.error*1000.])
	_check(marks>0 and locked<.08 and worst<.3,"Расхождение "+shot)
	_check(coasting<232./fps,"Рывок головы "+shot)
	print("%s · %d поз · %d опор · при фиксации %.4f° (%.2f) · с переходами %.3f° (%.2f) · шаг головы %.2f° · рука %.4f мм · %.0f мс"%[
		shot,poses,marks,locked,locked_t,worst,worst_t,coasting,arm*1000.,(Time.get_ticks_usec()-start)*.001])

func _audit()->void:
	_room("cabinet")
	stage.sample("cabinet",2.67/Cut.TIME.cabinet,true)
	for hand in [stage._sets[1].pull,stage._sets[1].palm]:
		var deg:=rad_to_deg(hand.tip.basis.y.angle_to(Vector3.UP))
		print("Большой палец · сторона %d · угол на ободе %.2f°"%[int(hand.side),deg])
		_check(deg<54.,"Резкий сгиб большого пальца")
	for shot in ["ribbon","trowel","lamp","tape","give","other","silence"]:
		_room(shot)
		_test_marks(shot)
	for tag in ["safe","catch"]:
		_line(tag,false)
		_line(tag,true)
	_residents()

# Обе ветки с действующей очередью. У движка нет доступа к настройкам
# игрока. Синхронизацию проверяем также без звукового выхода.
class SilentMixer:
	var disabled:=false
	func _emphasis(_db:float,_fade:float)->void:
		pass

class QuietStation:
	var audio:=SilentMixer.new()
	var prefs:={"opts":{"voice":.0,"subtitles":true}}
	var player:={"position":Vector3(3.909,.0,6.519)}
	var run:={"d":{"chapter":Ch.fresh(),"player":player.position,"riding":-1,"vehicles":{}}}
	var state:={"actors":{},"greeted":true,"patrol":.0}

	func _in_saloon(_i:int)->bool:
		return false

func _line(tag:String,delayed:bool)->void:
	var desk:=QuietStation.new()
	var d:Dictionary=desk.run.d
	var v:Dictionary=d.chapter
	desk.audio.disabled=delayed
	var world:=Node3D.new()
	view.add_child(world)
	var call:=Calls.new()
	call.game=desk
	call.sound=Sound.new()
	world.add_child(call.sound)
	call.sound.install(desk)
	var clerk:=Motion.new()
	clerk.install(world,desk,"vera",Building.new())
	clerk.wait_for_strip()
	if delayed:Ch.offer(d,"early")
	Ch.note_edge(d,tag=="catch")
	_check(v.radio.back()==tag,"Вариант "+tag)
	var samples:=0
	var peak:=.0
	var after:=0
	var previous:=.0
	var restored:=false
	for i in 648:
		call.tick(1./60.)
		clerk.tick(1./60.,desk.player.position)
		var jaw:float=(clerk.person.portrait.smile.scale.y-1.)/1.748
		var speaking:=call.current==tag and call.caption.size()==5
		if speaking:
			var spec:Array=call.caption
			var t:float=v.cursor-spec[0]
			var expected:=Motion.Pickup.aperture(spec[4],t)
			samples+=1
			peak=maxf(peak,jaw)
			if not clerk.pickup and jaw>.12:after+=1
			_check(absf(jaw-expected)<.00001,"Речь не совпала с субтитрами "+tag)
			if not restored and t>.342:
				# Пересобираем жителя из данных такого же формата, как в партии.
				var reload:=QuietStation.new()
				reload.state=bytes_to_var(var_to_bytes(desk.state))
				reload.run.d=bytes_to_var(var_to_bytes(d))
				var copy:=Motion.new()
				var duplicate_world:=Node3D.new()
				view.add_child(duplicate_world)
				copy.install(duplicate_world,reload,"vera",Building.new())
				var face:=copy.person.portrait
				_check(absf(face.smile.scale.y-1.-1.748*jaw)<.00001,"Положение после перезагрузки "+tag)
				_check(face.smile!=clerk.person.portrait.smile and face.smile.mesh==clerk.person.portrait.smile.mesh,
					"Повторное использование геометрии "+tag)
				face.say(.0)
				_check(absf(clerk.person.portrait.smile.scale.y-1.-1.748*jaw)<.00001,"Независимые лица "+tag)
				duplicate_world.free()
				restored=true
		else:_check(absf(jaw)<.00001,"Лишнее движение губ "+tag+" %.3f"%v.cursor)
		if i%6==0:
			previous=clerk.person.portrait.smile.scale.y
			clerk._reply()
			_check(is_equal_approx(clerk.person.portrait.smile.scale.y,previous),"Остановка "+tag)
		if v.radio.is_empty():break
	_check(peak>.7 and samples>120 and restored and v.heard.has(tag),"Диалог "+tag)
	if tag=="catch" or delayed:_check(after>=16,"Продолжение речи после перехвата "+tag)
	print("%s · %s · в реплике %d · после жеста %d открытых · пик %.3f"%[
		tag,"в очереди" if delayed else "без задержки",samples,after,peak])
	world.free()

func _residents()->void:
	var platform:=Node3D.new()
	view.add_child(platform)
	platform.rotation.y=-.373
	platform.position=Vector3(5.,.0,-12.)
	for key in ["vera","timur"]:
		var resident:=Motion.Resident.new()
		platform.add_child(resident)
		resident.setup(key)
		var observer:=resident.to_global(Vector3(.85,1.58,-1.81))
		var jobs:=["work","talk"] if resident.mechanic else ["log","boxes","talk"]
		for job in jobs:
			var error:=.0
			for i in 121:
				resident.pose(.016,i/60.,job,.0,.0,observer,job=="talk",true)
				var aim:=observer
				match job:
					"log":aim=resident.props.pencil.to_global(Vector3(.0,-.149,.038))
					"boxes":aim=resident.props.workbook.to_global(Vector3(.0,.019,-.041))
					"work":aim=resident.props.spanner.to_global(Vector3(.0,-.164,.0))
				_check(aim.distance_to(resident.portrait.attention)<.00001,"Цель сотрудника "+key+" "+job)
				error=maxf(error,_difference(resident.portrait))
			print("Станция · %s · %s · %.4f°"%[key,job,error])
			_check(error<.1,"Погрешность на рабочем месте "+key+" "+job)
	platform.free()

# Слева прежняя версия, справа те же мгновения на текущей.
# Снимки берём только из собственной изолированной папки.
func _compare()->void:
	var hand:=Image.create(1448,1044,false,Image.FORMAT_RGB8)
	var face:=Image.create(1272,850,false,Image.FORMAT_RGB8)
	hand.fill(Color("#182326"))
	face.fill(Color("#182326"))
	var index:=[16,17,20,21,24,26,28,29,30,31,34,42]
	var fingers:={"cabinet_0267":Vector2i(207,85),"boxes_0155":Vector2i(273,93),"dial_0316":Vector2i(237,314)}
	for side in 2:
		var set_name:="after" if side else "before"
		var folder:=ProjectSettings.globalize_path(PATH+set_name+"/")
		var heads_img:=Image.load_from_file(folder+"faces.jpg")
		_check(heads_img!=null and heads_img.get_size() in [Vector2i(1248,1664),Vector2i(1248,1040)],
			"Нужен полный ряд или все 29 портретных кадров "+set_name)
		if not heads_img or failures>0:return
		var offset:=15 if heads_img.get_height()==1040 else 0
		for i in index.size():
			var n:int=index[i]-offset
			var region:=Rect2i(208*(n%6),208*(n/6),208,208)
			var pos:=Vector2i(424*(i%3)+208*side,214*(i/3))
			face.blit_rect(heads_img,region,pos)
		var row:=0
		for stem in fingers:
			var p:=Image.load_from_file(folder+stem+".jpg")
			_check(p!=null and p.get_size()==Vector2i(1280,720),"Размер "+stem)
			if not p or failures>0:return
			var thumb:=p.get_region(Rect2i(fingers[stem],Vector2i(856,405)))
			thumb.resize(720,341,Image.INTERPOLATE_LANCZOS)
			hand.blit_rect(thumb,Rect2i(0,0,720,341),Vector2i(728*side,351*row))
			row+=1
	_check(hand.save_jpg(PATH+"compare-hands.jpg",.963)==OK,"Сравнение рук")
	_check(face.save_jpg(PATH+"compare-faces.jpg",.97)==OK,"Сравнение портретов")
