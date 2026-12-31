extends SceneTree
## Автономный просмотр внутреннего отделения. Основная игровая сцена,
## слоты, настройки, ввод и звук не создаются.
const Stage=preload("res://story/switchboard.gd")
const PATH="res://.cache/switch124/"
const TIMES={
	"lid":[.07,.42,.78,1.04,1.54,2.06,2.61,3.26],
	"pull":[.07,.4,1.19,1.368,1.688],
	"lamp":[.13,.53,1.1,1.26,1.82,1.94,2.64,3.04,3.22,4.52,5.91],
	"meter":[.16,1.101,1.224,2.15],
	"tape":[.18,1.06,2.13,3.21,3.819,4.268,5.64,6.98],
	"give":[.18,.68,1.07,1.43,1.67,1.9,2.16,2.78,3.08,3.39,3.78,4.212]
}
var viewport:SubViewport
var scene:Stage
var camera:Camera3D
var dest:String
var args:PackedStringArray
var measure:=0
var failed:=0
var pictures:=0
var movement:=true

var fixed_views:={}
var limits:={}
var worst_pose:=.0
var worst_bone:=-1
var max_error:=.0
var max_gap:=.0
var timing:=PackedInt32Array()
var return_speed:=.0
var elbow_speed:=.0
var elbow_last:=Vector3.ZERO
var handle_last:=Vector3.ZERO
var jaw_sampled:=false

func _snapshot() -> Array[Transform3D]:
	var out:Array[Transform3D]=[camera.global_transform]
	var nodes:=[scene.parts.lid,scene.parts.stay,scene.parts.lever,scene.parts.cap,
		scene.parts.wheel,scene.parts.flag]
	if scene.vera.visible:nodes.append(scene.strip)
	if scene.timur.visible:nodes.append(scene.parts.bag)
	for actor in [scene.timur,scene.vera]:
		if not actor.visible:continue
		var rig=actor.person
		nodes.append_array([rig.pelvis,rig.bust,rig.head,rig.portrait.smile])
		nodes.append_array(rig.portrait.pupils)
		nodes.append_array(rig.portrait.eyes)
		for limb in rig.arm+rig.leg:nodes.append_array(limb.slice(0,3))
		if actor.mechanic and rig.props.spanner.visible:nodes.append(rig.props.spanner)
	for hand in scene.hands.gloves+scene.hands.sleeves+[scene.hands.toy,scene.hands.thigh]:
		if hand.is_visible_in_tree():nodes.append(hand)
	for item:Node3D in nodes:out.append(item.global_transform)
	return out

func _compare(a:Array[Transform3D],b:Array[Transform3D]) -> float:
	if a.size()!=b.size():return INF
	var error:=.0
	for i in a.size():
		if not b[i].is_finite():return INF
		var diff:=a[i].origin.distance_to(b[i].origin)
		for j in 3:diff=maxf(diff,a[i].basis[j].distance_to(b[i].basis[j]))
		if diff>maxf(worst_pose,error):worst_bone=i
		error=maxf(error,diff)
	return error

func _frame(key:String,p:Vector3) -> void:
	var uv:=camera.unproject_position(p)/Vector2(viewport.size)
	if not limits.has(key):limits[key]=Rect2(uv,Vector2.ZERO)
	limits[key]=limits[key].expand(uv)
	_check(not camera.is_position_behind(p) and uv.is_finite(),"в поле камеры · "+key)

func _test_frame(shot:String,t:float,moves:bool) -> void:
	var caption:=shot+" %.3f"%t
	var parts:=scene.parts
	var hands:=scene.hands
	var tim:=scene.timur
	var vera:=scene.vera
	_check(camera.global_transform.is_finite(),"конечный ракурс "+caption)
	if not moves:
		var view:=scene.frame_name
		if not fixed_views.has(view):fixed_views[view]=[camera.global_transform,camera.fov]
		_check(camera.global_transform.is_equal_approx(fixed_views[view][0]) and is_equal_approx(camera.fov,fixed_views[view][1]),"движение камеры "+caption)
	for actor in [tim,vera]:
		if not actor.visible:continue
		max_error=maxf(max_error,actor.error)
		_check(actor.error<.004,"рука %.4f м · "%actor.error+caption)
	if (shot=="lid" and t>=3.09) or shot=="pull":
		var point:=hands.toy.to_global(Vector3(.0,.363,.01))
		var inside:=parts.lid.to_local(point)
		var base:=hands.toy.transform*Vector3(0.,-.084,.0)
		var gap:=absf(inside.z+.019)
		max_gap=maxf(max_gap,gap)
		_check(gap<.006 and absf(inside.x)<.275 and inside.y<.0 and inside.y>-.62,"подпорка около створки "+caption)
		_check(base.distance_to(parts.STOP)<.002,"гнездо "+caption)
	match shot:
		"lid":
			if t>=2.693 and t<=3.176:_frame("Лопатка",hands.toy.to_global(Vector3(0.,.274,.008)))
		"pull":
			if t>=.22 and t<=1.53:
				var handle:Vector3=parts.lever.transform*Stage.BOLT
				for i in 2:
					var p:=handle+Vector3.RIGHT*(2*i-1)*.063
					_check(hands.gloves[i].position.distance_to(p)<.0003,"рубильник "+caption)
					_frame("Рубильник",hands.gloves[i].global_position)
			if t>=1.36:_check(parts.lever.rotation.x<-.79,"щелчок рубильника "+caption)
		"lamp":
			if t>=1.153:
				var top:=parts.bag.position.y+.254*parts.bag.scale.y
				for leg in tim.person.leg:
					var y:float=leg[2].global_position.y-.092*tim.person.length
					_check(absf(y-top)<.006,"ступня %.4f м · "%(y-top)+caption)
			if t>2.267 and t<3.035:_check(scene.illuminance<.001,"лампа должна погаснуть "+caption)
			if t>3.079:_check(scene.illuminance>=.999,"свет должен остаться "+caption)
		"meter":
			if t<.881 or t>=1.38:
				for digit in [0,1 if t<.881 else 2]:
					var label:Label3D=parts.wheel_digits[digit]
					var p:=label.global_position
					_check(absf(parts.meter.to_local(p).y-.013)<.0001 and label.text==["2","7","6"][digit],"барабан "+caption)
					for side:float in [-1,1]:_frame("Счётчик",p+Vector3.UP*.044*side)
		"tape":
			if t>=4.21:
				_check(scene.strip.sheet.get_shader_parameter("warmth")>.989,"свет через бумагу "+caption)
				for x:float in [-.12148,.11747]:
					for k in 16:
						var edge:=Vector3.RIGHT.rotated(Vector3.BACK,k*TAU/16.)*.058
						_frame("Штемпели",scene.strip.to_global(Vector3(x,-.004,.012)+edge))
		"give":
			if t>=.328:
				var hold:Vector3=parts.lid.transform*Vector3(-.256,-.404,-.028)
				_check(tim.grip[0].distance_to(hold)<.003,"механик держит крышку "+caption)
			if t>.368 and t<.881:
				_frame("Крышка",tim.get_parent().to_global(tim.grip[0]))
			var elbow:Vector3=tim.person.arm[1][1].global_position
			if t>=3.057 and t<=3.81:
				return_speed=maxf(return_speed,hands.toy.position.distance_to(handle_last)*60.)
			if t>=2.166:
				elbow_speed=maxf(elbow_speed,elbow.distance_to(elbow_last)*60.)
			handle_last=hands.toy.position
			elbow_last=elbow
			if tim.person.portrait.smile.scale.y>1.795 and t>2.66:jaw_sampled=true
			if t>=2.74 and t<=3.756:
				var stem:Vector3=hands.toy.transform*(Vector3.UP*.119)
				_check(tim.grip[1].distance_to(stem)<.003,"принято "+caption)
				_frame("Передача",tim.get_parent().to_global(stem))
			if t>=.31:
				_check(hands.gloves[1].position.distance_to(hands.toy.position)<.001,"хват Ильи "+caption)
			if t>=4.21:
				var handle:Vector3=hands.toy.transform*(Vector3.UP*.119)
				_check(tim.grip[1].distance_to(handle)>.259,"рука свободна "+caption)
				_frame("Снова у Ильи",hands.toy.to_global(Vector3(0.,.274,.008)))
			if t>=1.372 and t<=1.91:
				var edge:Vector3=hands.toy.transform*(Vector3.UP*.356)
				var cloth:Vector3=hands.thigh.to_local(hands.to_global(edge))
				_check(absf(cloth.x-.121)<.01,"касание ткани "+caption)
				_frame("Обтирание",hands.toy.to_global(Vector3.UP*.274))

func _contacts(moves:bool) -> void:
	scene.sample("lid",.78/3.5,moves)
	var hand:=scene.hands.gloves[1]
	var edge:=scene.parts.lid.to_local(hand.global_position)
	print("Пальцы в системе крышки · ",edge)
	_check(absf(edge.y+.623)<.023 and absf(edge.z+.051)<.028,"кромка над кистью")
	_frame("Пальцы",hand.global_position)
	for strike:float in [1.82,3.04]:
		scene.sample("lamp",strike/6.2,moves)
		var key:Node3D=scene.timur.person.props.spanner
		var tip:=key.to_global(Vector3.UP*.213)
		_check(tip.distance_to(Stage.HIT)<.001,"ключ у плафона")
		_frame("Ключ",tip)
		scene.sample("lamp",(strike+.047)/6.2,moves)
		_check(scene.illuminance>1.0,"вспышка %.2f"%strike)

func _audit() -> void:
	var count:=scene.get_child_count()
	scene.install(camera)
	_check(count==scene.get_child_count(),"повторная подготовка мира")
	scene.sample("lid",-.31,true)
	_check(scene.fraction==.0,"нижняя граница")
	scene.sample("give",1.109,true)
	_check(scene.fraction==1.,"верхняя граница")
	var fixtures:=[]
	for moves in [true,false]:
		for shot:String in Stage.DURATION:
			var duration:float=Stage.DURATION[shot]
			for i in range(roundi(duration*60.)+1):
				var t:=float(i)/60.
				var start:=Time.get_ticks_usec()
				scene.sample(shot,t/duration,moves)
				timing.append(Time.get_ticks_usec()-start)
				_test_frame(shot,t,moves)
				if i%13==0:fixtures.append([shot,t/duration,moves,_snapshot()])
		_contacts(moves)
	fixtures.reverse()
	for pose:Array in fixtures:
		scene.sample("give" if pose[0]!="give" else "lamp",.9345,not pose[2])
		scene.sample(pose[0],pose[1],pose[2])
		var delta:=_compare(pose[3],_snapshot())
		worst_pose=maxf(worst_pose,delta)
		_check(delta<.000002,"обратная перемотка %s %.3f · расхождение %.6f · узел %d"%[pose[0],pose[1],delta,worst_bone])
	_check(jaw_sampled,"фраза после вытирания")
	print("Обратный жест · черенок %.3f м/с · локоть %.3f м/с"%[return_speed,elbow_speed])
	_check(return_speed<.8 and return_speed>.231,"плавная передача")
	_check(elbow_speed<3.59,"плавное сгибание локтя")
	timing.sort()
	print("Установка кадра без вывода · выборка %d · медиана %d мкс · p95 %d мкс"%[timing.size(),timing[timing.size()/2],timing[floori(timing.size()*.95)]])
	print("Статичных ракурсов ",fixed_views.size()," · перемоток ",fixtures.size()," · отклонение поз %.7f"%worst_pose)
	print("Ошибка захвата %.3f мм · зазор подпорки %.3f мм"%[max_error*1000.,max_gap*1000.])
	for k in limits:
		var area:Rect2=limits[k]
		print(k+" · по X %.1f–%.1f %% · по Y %.1f–%.1f %%"%[100.*area.position.x,100.*area.end.x,100.*area.position.y,100.*area.end.y])
		_check(area.position.x>.04 and area.end.x<.96 and area.position.y>.19 and area.end.y<.8,"безопасная зона "+k)

func _playback() -> void:
	if DisplayServer.get_name()=="headless":
		_check(false,"проверка вывода требует графической системы")
		return
	var capture:="reel" in args
	var count:=0
	var final_count:=0
	var begun:=Time.get_ticks_usec()
	for shot:String in Stage.DURATION:
		var times:=PackedInt32Array()
		var frames:=roundi(Stage.DURATION[shot]*60.)
		for frame in frames:
			scene.sample(shot,float(frame)/frames,movement)
			# В начале такта Godot переносит трансформации костей на сервер.
			# Для записи нужен каждый такт, иначе соседние кадры повторяются.
			await process_frame
			var start:=Time.get_ticks_usec()
			RenderingServer.force_draw(false,1./60.)
			times.append(Time.get_ticks_usec()-start)
			count+=1
			if (capture and count%2==1) or frame%25==0 or frame==frames-1:
				var picture:=viewport.get_texture().get_image()
				_check(picture and not picture.is_empty() and picture.get_size()==viewport.size,"вывод · "+shot)
				if capture and count%2==1:
					_check(picture.save_jpg(dest+"%04d.jpg"%pictures,.892)==OK,"запись кадра")
					pictures+=1
		final_count+=frames
		times.sort()
		print("Вывод %s · %d кадров · отправка p50 %.2f мс, p95 %.2f мс"%[shot,frames,times[frames/2]*.001,times[floori(frames*.95)]*.001])
	_check(count==final_count,"полный прогон")
	print("Прогон с выводом %d кадров за %.3f с · запись последовательности %s"%[count,(Time.get_ticks_usec()-begun)*.000001,"да" if capture else "нет"])

func _initialize() -> void:
	args=OS.get_cmdline_user_args()
	if DisplayServer.get_name()!="headless":
		root.unfocusable=true
		root.mouse_passthrough=true
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true)
	call_deferred("_begin")

func _check(ok:bool,what:String) -> void:
	measure+=1
	if not ok:
		failed+=1
		if failed<10:printerr("ОШИБКА · ",what)

func _init_world() -> void:
	viewport=SubViewport.new()
	viewport.size=Vector2i(1280,800) if "final" in args else Vector2i(768,480)
	if "wide" in args:viewport.size.y=roundi(viewport.size.x*.5625)
	viewport.own_world_3d=true
	viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	viewport.msaa_3d=Viewport.MSAA_4X if "final" in args else Viewport.MSAA_2X
	if "actual" in args or "basic" in args:
		viewport.msaa_3d=Viewport.MSAA_DISABLED
		viewport.scaling_3d_scale=.8 if "basic" in args else 1.
	root.add_child(viewport)
	camera=Camera3D.new()
	viewport.add_child(camera)
	scene=Stage.new()
	viewport.add_child(scene)
	var begin:=Time.get_ticks_usec()
	scene.install(camera)
	print("Сцена · ",viewport.size," · подготовка %.2f мс"%((Time.get_ticks_usec()-begin)*.001))

func _take(name_tag:String,t:float) -> void:
	scene.sample(name_tag,t/Stage.DURATION[name_tag],movement)
	_check(camera.global_transform.is_finite(),"камера "+name_tag)
	var tag:=name_tag+"_%04d"%roundi(100.*t)
	var msg:=tag+" · "+scene.frame_name
	if scene.timur.visible:msg+=" · контакт Тимур %.3f"%scene.timur.error
	if scene.vera.visible:msg+=" · контакт Вера %.3f"%scene.vera.error
	if name_tag=="lamp":msg+=" · свет %.3f"%scene.illuminance
	print(msg)
	if DisplayServer.get_name()=="headless":return
	await process_frame
	for draw in 3:RenderingServer.force_draw(false,1./60.)
	var image:=viewport.get_texture().get_image()
	var stem:=dest+tag
	var ok:=image.save_png(stem+".png") if "final" in args else image.save_jpg(stem+".jpg",.929)
	_check(ok==OK and not image.is_empty(),"снимок "+tag)
	pictures+=1

func _begin() -> void:
	movement=not "fixed" in args
	var folder:="stage" if args.is_empty() else args[0].get_file().validate_filename()
	if folder in [".","..",""]:folder="stage"
	dest=PATH+folder+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dest))
	_init_world()
	await process_frame
	var custom:="audit" in args or "playback" in args
	if "audit" in args:_audit()
	if "playback" in args:await _playback()
	for a:String in args:
		var pair:=a.split("=")
		if pair.size()==2 and pair[0] in TIMES:
			custom=true
			for time in pair[1].split(","):await _take(pair[0],float(time))
	if not custom:
		var chosen:=[]
		for name_tag:String in TIMES:
			if name_tag in args:chosen.append(name_tag)
		if chosen.is_empty():chosen=TIMES.keys()
		for item in chosen:
			for time:float in TIMES[item]:await _take(item,time)
	print("Почта · проверок ",measure," · кадров ",pictures," · ошибок ",failed)
	viewport.queue_free()
	await process_frame
	await process_frame
	quit(0 if failed==0 else 2)
