extends SceneTree
## Независимая проверка постановки. Никаких сохранений и пользовательского ввода.
const Reel=preload("res://story/reels.gd")
const Sequence=preload("res://story/sequence.gd")
const TEST={
	"stairs":[.129,.554,.746],"cabinet":[.073,.367,.891],"projector":[.013,.475,.813],
	"wall":[.131,.314,.496],"boxes":[.072,.272,.876],"news":[.283,.535,.784],
	"note":[.013,.213,.87],"dial":[.257,.58,.612],"wire":[.028,.413,.818],"quiet":[.083,.478,.896]
}
const OUT:="res://.cache/reels124/frames/"
var take:=Reel.new()
var view:=SubViewport.new()
var camera:=Camera3D.new()
var args:=OS.get_cmdline_user_args()
var graphical:=false
var checks:=0
var failures:=0
var count:=0
var peak:=0
var shot_list:=[]

func _initialize() -> void:
	graphical=DisplayServer.get_name()!="headless"
	if graphical:
		root.unfocusable=true
		root.mouse_passthrough=true
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true)
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_MOUSE_PASSTHROUGH,true)
	_go.call_deferred()

func _check(ok:bool,what:String) -> void:
	checks+=1
	if not ok:
		failures+=1
		if failures<=12:
			push_error(what)

func _go() -> void:
	if not take:
		quit(2)
		return
	view.own_world_3d=true
	view.size=Vector2i(1280 if args.has("wide") else 1152,720)
	if args.has("small"):view.size=Vector2i(768 if args.has("wide") else 688,432)
	view.gui_disable_input=true
	if args.has("narrow"):view.size=Vector2i(1024,720)
	if args.has("large"):view.size=Vector2i(1920,1080)
	view.msaa_3d=Viewport.MSAA_2X if args.has("msaa") else Viewport.MSAA_DISABLED
	view.scaling_3d_scale=.8 if args.has("low") else 1.
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	view.add_child(camera)
	view.add_child(take)
	var started:=Time.get_ticks_usec()
	take.install(camera)
	print("Сборка %.2f мс • узлов %d • %s" % [(Time.get_ticks_usec()-started)*.001,take.find_children("*","",true,false).size(),view.size])
	_check(camera.current and take._sets.size()==5,"Камера или одна из площадок не запущена")
	for arg in args:
		var name:=arg.get_slice("@",0)
		if name in Reel.ROOMS:
			shot_list.append(arg)
	if shot_list.is_empty():shot_list=Reel.ROOMS.keys()
	if graphical:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	if args.has("contacts"):
		_physical()
	elif not graphical:
		for part in shot_list:_sweep(part.get_slice("@",0))
		_timing()
		_safe_zone()
		_reload()
	elif args.has("trail"):
		await _trail()
	elif args.has("hands"):
		await _gestures()
	elif args.has("clip"):
		await _clip()
	elif args.has("bench"):
		await _measure()
	elif args.has("verify"):
		await _same_image()
		await _lights()
	elif args.has("board"):
		await _contact()
	else:
		for part in shot_list:
			var name:String=part.get_slice("@",0)
			var moments:Array=TEST[name] if args.has("range") else [.5]
			if "@" in part:moments=[float(part.get_slice("@",1))]
			for u in moments:
				await _picture(name,u)
	print("Проверок ",checks," • ошибок ",failures," • снимков ",count," • пик ",peak," мкс")
	view.queue_free()
	await process_frame
	await process_frame
	quit(1 if failures>0 else 0)

func _picture(name:String,u:float) -> void:
	take.sample(name,u,not args.has("still"))
	for j in 3:
		await RenderingServer.frame_post_draw
	var pic:=view.get_texture().get_image()
	var stem:=name+"_%03d"%roundi(100.*u)
	for kind in ["wide","narrow","large","still","low"]:
		if args.has(kind):stem+="-"+kind
	_check(not pic.is_empty() and pic.get_size()==view.size,"Размер снимка "+stem)
	_check(pic.save_jpg(OUT+stem+".jpg",.947)==OK,"Снимок "+stem)
	count+=1

func _sweep(name:String) -> void:
	for motion in [false,true]:
		var cuts:={}
		for j in 121:
			var u:=float(j)/120.
			var tick:=Time.get_ticks_usec()
			take.sample(name,u,motion)
			peak=maxi(peak,Time.get_ticks_usec()-tick)
			var before:=camera.global_transform
			_check(before.is_finite() and camera.fov>9. and camera.fov<90.,name+" — камера")
			take.sample(name,u,motion)
			_check(camera.global_transform.is_equal_approx(before),"Сдвиг при паузе "+name)

			if not motion:
				var sec:float=u*Sequence.TIME[name]
				var k:=0
				match name:
					"stairs":k=int(sec>=4.326)+int(sec>=7.494)
					"cabinet":k=int(u>=.483)
					"wire":k=int(sec>=8.188)
				if not cuts.has(k):cuts[k]=[before,camera.fov]
				_check(before.is_equal_approx(cuts[k][0]) and is_equal_approx(camera.fov,cuts[k][1]),
					"Движение статичного объектива "+name)
			if j%23==0:
				var saved:=_visible()
				take.sample("dial" if name!="dial" else "stairs",.51,!motion)
				take.sample(name,.088,!motion)
				take.sample(name,u,motion)
				_check(_same_pose(saved,_visible()),"Возврат к позе "+name)

func _visible() -> Dictionary:
	var result:={}
	for node in take._active.find_children("*","Node3D",true,false):
		if node.is_visible_in_tree():result[node.get_instance_id()]=node.transform
	return result

func _same_pose(a:Dictionary,b:Dictionary) -> bool:
	if a.size()!=b.size():return false
	for id in a:
		if not b.has(id) or not a[id].is_equal_approx(b[id]):return false
	return true

func _timing() -> void:
	var past:=take._sets[2]
	var k:=take._sets[4]
	var count_up:=0
	var count_down:=0
	var previous:=true
	for j in roundi(Sequence.TIME.wall*120.):
		var now:bool=past.middle(float(j)/(Sequence.TIME.wall*120.))>.5
		if now!=previous:
			if now:count_up+=1
			else:count_down+=1
		previous=now
	_check(count_down==3 and count_up==3 and previous,"Две короткие вспышки и восстановление")
	for i in [3.99,6.35,6.92,7.35,7.66,7.93]:
		var on:bool=past.middle(i/Sequence.TIME.wall)>.97
		_check(on==(i in [6.35,7.35,7.93]),"Сигнал в %.2f с"%i)
	take.sample("dial",Sequence.DIAL_AT/Sequence.TIME.dial,true)
	_check(not k.on_call and k.history.is_visible_in_tree() and not k.outgoing.is_visible_in_tree(),
		"До ручного подтверждения нет исходящего звонка")
	take.sample("dial",3.167/Sequence.TIME.dial,true)
	_check(k.on_call and not k.history.is_visible_in_tree() and k.outgoing.is_visible_in_tree(),
		"Нажатие и вызов")
	take.sample("quiet",.0,true)
	var still:Transform3D=k.spoon.global_transform
	for t in [6.18,7.23,11.86,12.04,13.63]:
		take.sample("quiet",t/Sequence.TIME.quiet,true)
		_check(k.spoon.global_transform==still,"Неподвижная ложка")
	var end:=camera.global_transform
	take.sample("quiet",12.04/Sequence.TIME.quiet,true)
	_check(end.is_equal_approx(camera.global_transform),"Финальная выдержка")

func _point(name:String,p:Vector3,low:=.194,high:=.796) -> void:
	var xy:=camera.unproject_position(p)/Vector2(view.size)
	_check(not camera.is_position_behind(p) and xy.x>.06 and xy.x<.94 and xy.y>low and xy.y<high,
		"%s выходит за поле титров %s"%[name,xy])

func _safe_zone() -> void:
	var shelves:=take._sets[1]
	var k:=take._sets[4]
	for motion in [false,true]:
		for u in [.483,.513,.676,.873,1.]:
			take.sample("cabinet",u,motion)
			_point("Визитка сверху",shelves.card.to_global(Vector3(-.028,.013,.0007)))
			_point("Визитка снизу",shelves.card.to_global(Vector3(.032,-.015,.0007)))
		for u in [.531,.676,.873,1.]:
			take.sample("stairs",u,motion)
			if u<.6:_point("Ключ",take._sets[0].key.global_position)
			else:_point("Взгляд",take._sets[0].man.head.to_global(Vector3(0.,.096,.076)))
			take.sample("boxes",u,motion)
			_point("Начало записки",shelves.note.to_global(Vector3(-.06,.017,0.)))
			_point("Конец записки",shelves.note.to_global(Vector3(.078,-.015,0.)))
			take.sample("note",u,motion)
			for p in k.script_lines:_point("Записная книжка",p)
		take.sample("dial",.58,motion)
		_point("Время звонка",k.label_at.global_position)
		_point("Длительность",k.data_at.global_position)
		_point("Кнопка",k.display.to_global(Vector3(.0,-.035,.001)))
		take.sample("quiet",12.04/Sequence.TIME.quiet,motion)
		_point("Ложка",k.glass.to_global(Vector3(.043,.124,.006)))

## Возобновление из чистого экземпляра с тем же кадром.
func _reload() -> void:
	take.sample("dial",.58,false)
	var before:=camera.global_transform
	var phone:Transform3D=take._sets[4].phone.global_transform
	view.remove_child(take)
	take.free()
	take=Reel.new()
	view.add_child(take)
	take.install(camera)
	take.sample("dial",.58,false)
	_check(camera.global_transform.is_equal_approx(before),"Возобновление объектива")
	_check(take._sets[4].phone.global_transform.is_equal_approx(phone) and not take._sets[4].on_call,
		"Новый экземпляр на точке ожидания")

func _render(name:String,u:float,motion:bool) -> Image:
	take.sample(name,u,motion)
	for j in 3:
		await RenderingServer.frame_post_draw
	return view.get_texture().get_image()

func _difference(pic:Image,other:Image) -> Vector2:
	var largest:=0.
	var sum_sq:=0.
	var n:=0
	for y in range(0,pic.get_height(),7):
		for x in range(0,pic.get_width(),7):
			var d:=pic.get_pixel(x,y)-other.get_pixel(x,y)
			largest=maxf(largest,maxf(absf(d.r),maxf(absf(d.g),absf(d.b))))
			sum_sq+=d.r*d.r+d.g*d.g+d.b*d.b
			n+=3
	return Vector2(largest,sqrt(sum_sq/n))*255.

func _same_image() -> void:
	var motion:=not args.has("still")
	# На первом показе Mobile ещё собирает варианты шейдеров.
	# Измеряем неподвижность уже загруженных материалов на каждом плане.
	for arg in shot_list:
		var warm:=str(arg).get_slice("@",0)
		take.sample(warm,TEST[warm][1]+.0001,motion)
		for i in 4:await RenderingServer.frame_post_draw
	for arg in shot_list:
		var name:=str(arg).get_slice("@",0)
		var u:float=.58 if name=="dial" else TEST[name][1]
		var first:=await _render(name,u,motion)
		var hold:=await _render(name,u,motion)
		await _render("stairs" if name!="stairs" else "note",.912,not motion)
		await _render(name,.159,not motion)
		var back:=await _render(name,u,motion)
		var pause:=_difference(first,hold)
		var seek:=_difference(first,back)
		print("%s • пауза пик %.0f • возврат пик %.0f СКО %.4f"%[name,pause.x,seek.x,seek.y])
		# На паузе ожидаем точное совпадение. После смены площадок
		# допускаем малое округление каналов при повторной отрисовке.
		_check(pause.x<.5 and seek.x<3.1 and seek.y<.34,"Пауза и перемотка "+name)

func _lights() -> void:
	var wall:Node3D=take._sets[2].wall
	for t in [1.01,4.19,6.35,6.92,7.35,7.66,7.93,15.38]:
		var pic:=await _render("wall",t/Sequence.TIME.wall,not args.has("still"))
		var state:=""
		for j in 3:
			var at:=wall.to_global(Vector3((j-1)*.226,.062,.003))
			var xy:=Vector2i(camera.unproject_position(at))
			var peak_value:=.0
			for dx in range(-9,10):
				for dy in range(-6,7):
					peak_value=maxf(peak_value,pic.get_pixel(xy.x+dx,xy.y+dy).get_luminance())
			state+="1" if peak_value>.7 else "0"
		print("Стена %.2f с   %s"%[t,state])
		_check(state==("101" if t in [4.19,6.92,7.66] else "111"),"Яркость трёх точек %.2f"%t)

func _contact() -> void:
	var motion:=not args.has("still")
	var w:=384 if args.has("wide") else 352
	var h:=216 if args.has("wide") else 220
	var sheet:=Image.create(w*3,h*shot_list.size(),false,Image.FORMAT_RGB8)
	var i:=0
	for arg in shot_list:
		var name:=str(arg).get_slice("@",0)
		for j in 3:
			var pic:=await _render(name,TEST[name][j],motion)
			pic.resize(w,h,Image.INTERPOLATE_LANCZOS)
			pic.convert(Image.FORMAT_RGB8)
			sheet.blit_rect(pic,Rect2i(0,0,w,h),Vector2i(w*j,h*i))
		i+=1
	var tag:="режиссура" if motion else "без-движения"
	if args.has("wide"):tag+="-16x9"
	if args.has("low"):tag+="-08"
	_check(sheet.save_jpg(OUT+tag+".jpg",.954)==OK,"Сводный лист")

func _measure() -> void:
	var rid:=view.get_viewport_rid()
	var second:SubViewport=take._sets[3].transmission
	var nested:=second.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid,true)
	RenderingServer.viewport_set_measure_render_time(nested,true)
	var steps:=48 if not args.has("full") else 0
	for arg in shot_list:
		var name:=str(arg).get_slice("@",0)
		for effect in [true,false]:
			if not effect and args.has("full"):continue
			take.sample(name,.0,true)
			take._active.film.visible=effect
			var stage:=PackedFloat64Array()
			var gpu:=PackedFloat64Array()
			var update:=PackedFloat64Array()
			var calls:=0
			var total:=steps if steps>0 else roundi(Sequence.TIME[name]*30.)
			for j in range(-12,total):
				var u:=maxf(0.,float(j)/(total-1))
				var begin:=Time.get_ticks_usec()
				take.sample(name,u,true)
				var pose:=Time.get_ticks_usec()-begin
				await RenderingServer.frame_post_draw
				if j<0:continue
				update.append(pose)
				stage.append((Time.get_ticks_usec()-begin)*.001)
				var frame:=RenderingServer.viewport_get_measured_render_time_gpu(rid)
				if name=="news":frame+=RenderingServer.viewport_get_measured_render_time_gpu(nested)
				gpu.append(frame)
				calls=maxi(calls,view.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,
					Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME))
			update.sort()
			stage.sort()
			gpu.sort()
			var half:=total/2
			var high:=floori(total*.95)
			print("%s   фокус %s   %d кадров   поза %.0f/%.0f мкс   цикл %.2f/%.2f мс   GPU %.2f/%.2f мс   вызовов до %d"%
				[name,"да" if effect else "нет",total,update[half],update[high],stage[half],stage[high],
				gpu[half],gpu[high],calls])
			_check(gpu[half]>=.0,"Замер "+name)
	RenderingServer.viewport_set_measure_render_time(rid,false)
	RenderingServer.viewport_set_measure_render_time(nested,false)

const GRIPS={
	"stairs":[.371,.406,.473,.585], "cabinet":[.073,.176,.303,.379,.499,.682],
	"projector":[.414,.739,.81,.887],"boxes":[.11,.171,.22,.266,.365,.556],
	"news":[.251,.47,.54],"note":[.026,.092,.146,.299],
	"dial":[.102,.477,.58,.609,.67,.859]
}
const CLIP={
	"stairs":[.368,.54], "cabinet":[.02,.593], "projector":[.54,.93],
	"boxes":[.052,.528], "news":[.45,.53], "note":[.01,.24], "dial":[.384,.705]
}

func _folder(prefix:String) -> String:
	var name:=prefix+("0" if args.has("before") else "1")
	if args.has("still"):name+="-still"
	if args.has("wide"):name+="-wide"
	var path:=OUT+name+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path))
	return path

func _gestures() -> void:
	var path:=_folder("hands")
	var w:=320
	var h:=180 if args.has("wide") else 200
	var sheet:=Image.create(w*5,h*7,false,Image.FORMAT_RGB8)
	var i:=0
	for part in shot_list:
		var name:=str(part).get_slice("@",0)
		if name not in GRIPS:continue
		for u in GRIPS[name]:
			var pic:=await _render(name,u,not args.has("still"))
			_check(pic.save_jpg(path+name+"_%03d.jpg"%roundi(1000.*u),.946)==OK,"Снимок "+name)
			pic.resize(w,h,Image.INTERPOLATE_LANCZOS)
			pic.convert(Image.FORMAT_RGB8)
			sheet.blit_rect(pic,Rect2i(0,0,w,h),Vector2i(w*(i%5),h*(i/5)))
			i+=1
	count=i
	_check(sheet.save_jpg(path+"all.jpg",.954)==OK,"Сводный лист движений")

func _clip() -> void:
	var path:=_folder("clip")
	for name in CLIP:
		var interval:Array=CLIP[name]
		var span:float=Sequence.TIME[name]
		var frames:=roundi((interval[1]-interval[0])*span*24.)
		for i in range(-2,frames):
			take.sample(name,interval[0]+maxi(0,i)/(24.*span),not args.has("still"))
			await RenderingServer.frame_post_draw
			if i<0:continue
			var pic:=view.get_texture().get_image()
			_check(pic.save_jpg(path+"frame%04d.jpg"%count,.916)==OK,"Фрагмент "+name)
			count+=1

## Проверяем расстояния от вершин кожи до поверхности реквизита.
## Знак минус означает след на мягкой подушечке или пересечение.
func _skin(hand:Node3D) -> Array:
	var result:=[PackedVector3Array(),PackedVector3Array(),PackedVector3Array(),PackedVector3Array(),PackedVector3Array()]
	var model:MeshInstance3D=hand.bones.model
	var arrays:=model.mesh.surface_get_arrays(0)
	var pos:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var bone:PackedInt32Array=arrays[Mesh.ARRAY_BONES]
	var weights:PackedFloat32Array=arrays[Mesh.ARRAY_WEIGHTS]
	var state:Array[Transform3D]=[]
	for i in hand.bones.get_bone_count():
		state.append(hand.bones.get_bone_global_pose(i)*model.skin.get_bind_pose(i))
	for i in pos.size():
		var a:=bone[i*4]
		var b:=bone[i*4+1]
		var at:=state[a]*pos[i]*weights[i*4]+state[b]*pos[i]*weights[i*4+1]
		result[(1+a/6)%5].append(at)
	return result

func _gap(hand:Node3D,at:Transform3D,kind:String) -> PackedFloat32Array:
	var inv:=at.affine_inverse()*hand.global_transform
	var values:=PackedFloat32Array()
	for digit in _skin(hand):
		var points:PackedVector3Array=inv*digit
		var distance:=1.
		for p in points:
			var q:Vector3=p.abs()
			var d:float
			match kind:
				"коробка":
					d=maxf(maxf(.0004-p.y,p.y-.03377),Vector2(p.x,p.z).length()-(.096 if p.y>.024 else .092))
				"ручка":d=maxf(q.y-.065,Vector2(p.x,p.z).length()-.008)
				"рукоять":d=maxf(q.z-.0395,Vector2(p.x,p.y).length()-.013)
				"телефон":d=maxf(maxf(q.x-.0391,q.y-.078),absf(p.z+.00037)-.00736)
				"микрофон":d=maxf(q.y-.061,Vector2(p.x,p.z).length()-.019)
				"резинка":d=maxf(maxf(q.x-.5,q.y-.003),q.z-.0008)
				"записка":d=maxf(maxf(absf(p.x-.012)-.089,absf(p.y-.013)-.058),q.z-.000235)
				"ключ":d=maxf(maxf(absf(p.x-.022)-.01,q.y-.011),q.z-.00193)
			distance=minf(distance,d)
		values.append(snappedf(distance*1000.,.01))
	return values

func _trail() -> void:
	var name:=str(shot_list[0]).get_slice("@",0)
	var interval:Array=CLIP[name]
	if name=="boxes":interval=[.062,.53]
	var w:=320
	var h:=180 if args.has("wide") else 200
	var sheet:=Image.create(w*5,h*8,false,Image.FORMAT_RGB8)
	for i in 40:
		var u:=lerpf(interval[0],interval[1],float(i)/39.)
		var pic:=await _render(name,u,not args.has("still"))
		pic.resize(w,h,Image.INTERPOLATE_LANCZOS)
		pic.convert(Image.FORMAT_RGB8)
		sheet.blit_rect(pic,Rect2i(0,0,w,h),Vector2i(w*(i%5),h*(i/5)))
	_check(sheet.save_jpg(OUT+name+"-trail.jpg",.931)==OK,"Движение "+name)

func _height(hand:Node3D,plane:Transform3D,sign_y:float,sign_x:float) -> PackedFloat32Array:
	var inv:=plane.affine_inverse()*hand.global_transform
	var values:=PackedFloat32Array()
	var i:=0
	for digit in _skin(hand):
		var points:PackedVector3Array=inv*digit
		var distance:=1.
		for p in points:
			if p.x*sign_x<.0 or p.x*sign_x>(.101 if sign_x>0. else .077):continue
			if sign_y==.0:
				if p.y<-.045 or p.y>.071:continue
			elif p.y*sign_y<.0 or p.y*sign_y>(.071 if sign_y>0. else .045):continue
			distance=minf(distance,p.z if i==0 else -p.z)
		values.append(snappedf(distance*1000.,.01))
		i+=1
	return values

func _palm(hand:Node3D) -> PackedVector3Array:
	for child in hand.get_children():
		if child is MeshInstance3D:return child.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	return PackedVector3Array()

func _rest(hand:Node3D,key:Node3D) -> Vector2:
	var palm:PackedVector3Array=key.transform.affine_inverse()*_palm(hand)
	var head:=1.
	var stem:=1.
	for p in palm:
		if absf(p.x-.022)<.01 and absf(p.y)<.011:head=minf(head,-.0019-p.z)
		if absf(p.x+.007)<.021 and absf(p.y)<.00425:stem=minf(stem,-.00145-p.z)
	return Vector2(head,stem)*1000.

func _segments(hand:Node3D) -> Array:
	var links:=[]
	for i in 5:
		var j:=0
		for bone in hand.bones.digits[i]:
			var size:float=hand.Bones.joint_length(i,j)
			var radius:float=hand.Bones.RADIUS[i]*(.976-.078*j)
			links.append([bone.global_position,bone.to_global(Vector3.UP*size),radius,i])
			j+=1
	return links

func _between(left:Node3D,right:Node3D) -> Vector3:
	var second:=_segments(right)
	var best:=Vector3(1000.,0.,0.)
	for a in _segments(left):
		for b in second:
			var p:=Geometry3D.get_closest_points_between_segments(a[0],a[1],b[0],b[1])
			var d:float=p[0].distance_to(p[1])-a[2]-b[2]
			if d*1000.<best.x:best=Vector3(d*1000.,a[3],b[3])
	return best

func _self(hand:Node3D) -> Vector3:
	var parts:=_segments(hand)
	var best:=Vector3(1000.,0.,0.)
	for a in parts:
		for b in parts:
			if a[3]<=b[3]:continue
			var p:=Geometry3D.get_closest_points_between_segments(a[0],a[1],b[0],b[1])
			var d:float=p[0].distance_to(p[1])-a[2]-b[2]
			if d*1000.<best.x:best=Vector3(d*1000.,a[3],b[3])
	return best

func _motion() -> void:
	var a:=take._sets[0]
	var s:=take._sets[1]
	var h:=take._sets[2]
	var n:=take._sets[3]
	var k:=take._sets[4]
	var targets:={
		"stairs":[a.right,a.other],"cabinet":[s.open,s.pull,s.palm],"projector":[h.hand],
		"boxes":[s.left,s.right],"news":[n.hand,n.reporter],"note":[k.palm,k.press],"dial":[k.hold,k.press]
	}
	for shot in targets:
		var hands:Array=targets[shot]
		for hand in hands:
			var joints:Array=[hand,hand.arm]
			for chain in hand.bones.digits:joints.append_array(chain)
			var before:=[]
			var peak:=[.0,.0,0]
			var worst:=Vector3(1000.,0.,0.)
			var when:=.0
			var steps:=ceili(Sequence.TIME[shot]*60.)
			for i in steps:
				var u:=float(i)/(steps-1)
				take.sample(shot,u,true)
				if not hand.is_visible_in_tree():
					before=[]
					continue
				var clip:=_self(hand)
				if clip.x<worst.x:
					worst=clip
					when=u
				for j in joints.size():
					var rot:Quaternion=joints[j].basis.get_rotation_quaternion()
					if j>=before.size():before.append(rot)
					else:
						var step:float=rad_to_deg(before[j].angle_to(rot))
						if step>peak[0]:peak=[step,u,j]
						before[j]=rot
			# В захвате уголка бумага сжата между подушечками. Капсулы
			# консервативны у торца. Плоскость проверяем по вершинам отдельно.
			_check(worst.x> -3.1,"Пальцы в "+shot+" %.3f"%when)
			_check(peak[0]<32.,"Резкий поворот в "+shot+" %.3f"%peak[1])
			print("%s %d  зазор капсул %.1f мм  поворот за шаг %.1f°"%[shot,hands.find(hand),worst.x,peak[0]])

func _physical() -> void:
	var a:=take._sets[0]
	var s:=take._sets[1]
	var h:=take._sets[2]
	var n:=take._sets[3]
	var k:=take._sets[4]
	_motion()
	print("Опора в мм • большой, указательный, средний, безымянный, мизинец")
	for j in 35:
		var u:=.37+.005*j
		take.sample("stairs",u,true)
		var gap:=_rest(a.right,a.key)
		_check(minf(gap.x,gap.y)> -1.2 and minf(gap.x,gap.y)<.8,"Просвет под ключом %.3f"%u)
		if j%8==0:print("Ключ %.3f головка / бородка %.2f / %.2f"%[u,gap.x,gap.y])
	take.sample("stairs",.373,true)
	_check(absf(_gap(a.right,a.key.global_transform,"ключ")[0])<1.,"Зажим ключа")
	for j in 22:
		var u:=.18+j*.03
		take.sample("projector",u,true)
		var knob:Transform3D=h.lever.global_transform.translated_local(Vector3(.067,0.,.067))
		_hold(_gap(h.hand,knob,"рукоять"),"Проектор",j==5)
	take.sample("news",.259,true)
	_hold(_gap(n.reporter,n.mic.global_transform.translated_local(Vector3(.0,.058,.0)),"микрофон"),"Микрофон",true)
	for j in 26:
		take.sample("news",(.075*j+n.CUT_IN)/Sequence.TIME.news,true)
		var far:=.0
		for digit in _skin(n.hand):
			for p in n.hand.transform*digit:far=maxf(far,p.z)
		_check(far<.334,"Пересечение со стеклом автобуса")
	_cabinet(s)
	_packet(s)
	_book(k)
	_dial(k)

func _hold(gap:PackedFloat32Array,label:String,verbose:bool) -> void:
	var ok:=true
	var values:=PackedStringArray()
	for d in gap:
		values.append("%.2f"%d)
		ok=ok and absf(d)<1.17
	_check(ok,label+" • "+", ".join(values))
	if verbose:print(label+" • "+", ".join(values))

func _cabinet(s:Node3D) -> void:
	var pane:=1.
	var strike:=1.
	var mount:=1.
	var at:=.0
	var swing:=1.
	for j in 150:
		var u:=.002*j
		take.sample("cabinet",u,true)
		if u>.065 and u<.22:
			var knob:=s.glass.global_transform.translated_local(s.HANDLE) as Transform3D
			_hold(_gap(s.open,knob,"ручка"),"Створка",j==26)
		var inv:Transform3D=s.glass.global_transform.affine_inverse()*s.open.global_transform
		for digit in _skin(s.open):
			for p in inv*digit:
				if absf(p.y)>.233 or p.x>.762:continue
				pane=minf(pane,p.z-(.012 if p.x>.731 else .0))
				var stud:=Vector2(p.x-s.HANDLE.x,absf(p.y)-.062).length()-.011
				mount=minf(mount,maxf(stud,absf(p.z-.035)-.0205))
				if absf(p.y)<.065:
					var d:=Vector2(p.x-s.HANDLE.x,p.z-s.HANDLE.z).length()-.008
					if d<strike:
						strike=d
						at=u
		if not s.pull.visible:continue
		inv=s.glass.global_transform.affine_inverse()*s.pull.global_transform
		for cloud in _skin(s.pull)+[_palm(s.pull)]:
			for p in inv*cloud:
				var q:Vector3=(p-Vector3(.381,.0,.0)).abs()
				swing=minf(swing,maxf(maxf(q.x-.381,q.y-.233),q.z-.012))
	_check(pane>.0 and swing>.0,"Столкновение со стеклом")
	_check(mount>-.0011,"Крепёж %.2f мм"%(mount*1000.))
	_check(strike>-.0016,"Столкновение со скобой %.2f мм в %.3f"%[strike*1000.,at])
	print("Минимальный просвет до дверцы %.2f / %.2f мм, скоба %.2f мм, крепёж %.2f мм"%[pane*1000.,swing*1000.,strike*1000.,mount*1000.])
	_stacks(s)
	take.sample("cabinet",.251,true)
	_check(s.stocks[0].position.is_equal_approx(s.ORIGIN),"Коробка движется до захвата")
	for j in 45:
		var u:=.252+.011*j
		take.sample("cabinet",u,true)
		var tin:Transform3D=s.stocks[0].global_transform
		var right:=_gap(s.pull,tin,"коробка")
		_check(absf(right[1])<.9 and absf(right[2])<.9,"Опора на крышку")
		if u<.278 or u>.33:_hold(right,"Захват сверху",j==8)
		if u>.463:_hold(_gap(s.palm,tin,"коробка"),"Подхват снизу",j==24)

func _stacks(s:Node3D) -> void:
	var nearest:=Vector3(10.,0.,0.)
	var contact:=Vector3(10.,0.,0.)
	var lift:=Vector2(-1.,0.)
	for j in 87:
		var u:=.132+j*.004
		take.sample("cabinet",u,true)
		var tin:Transform3D=s.stocks[0].global_transform
		for hand in [s.pull,s.palm]:
			if not hand.visible:continue
			var desk:Transform3D=s.global_transform.affine_inverse()*hand.global_transform
			var box:Transform3D=tin.affine_inverse()*hand.global_transform
			var clouds:=_skin(hand)+[_palm(hand)]
			for i in clouds.size():
				for p in desk*clouds[i]:
					var col:=clampi(roundi((p.x-s.ORIGIN.x)/.224),0,2)
					var top:Vector3=s.place[maxi(1,col*9)]
					var d:=maxf(Vector2(p.x-top.x,p.z-top.z).length()-.096,p.y-top.y-.03377)
					if d<nearest.x:nearest=Vector3(d,u,i+10*int(hand==s.palm))
				var thumb:=1.
				for p in box*clouds[i]:
					var d:=maxf(maxf(.0004-p.y,p.y-.03377),Vector2(p.x,p.z).length()-(.096 if p.y>.024 else .092))
					if d<contact.x:contact=Vector3(d,u,i+10*int(hand==s.palm))
					thumb=minf(thumb,d)
				if hand==s.pull and i==0 and u>.25 and thumb>lift.x:lift=Vector2(thumb,u)
	print("До стопок %.2f мм • давление %.2f мм • охват не дальше %.2f мм"%[
		nearest.x*1000.,contact.x*1000.,lift.x*1000.])
	_check(nearest.x>-.0012,"Контакт с соседней коробкой "+str(nearest))
	_check(contact.x>-.0014,"Кисть проходит сквозь коробку "+str(contact))
	_check(lift.x<.001,"Палец отпустил стенку до подъёма "+str(lift))

func _packet(s:Node3D) -> void:
	take.sample("boxes",.12,true)
	var pinch:=_gap(s.left,s.ribbon[0].global_transform,"резинка")
	_check(absf(pinch[0])<.9 and absf(pinch[1])<.9,"Резинка срывается с пальцев")
	var near:=1.e3
	for j in 105:
		var u:=.11+.004*j
		take.sample("boxes",u,true)
		var tin:Transform3D=s.stocks[4].global_transform
		if u<.235:
			for hand in [s.right,s.left]:
				var gap:=_gap(hand,tin,"коробка")
				near=minf(near,Array(gap).min())
		var right:=_height(s.right,s.note.global_transform,-1. if u>.445 else 1.,1.)
		if .123<u and u<.41:
			_check(absf(right[0])<.52 and absf(right[1])<.52,"Правый сгиб %.3f "%u+str(right))
		if u>.216 and u<.396:
			var left:=_height(s.left,s.turns[3].global_transform,.0 if u>.333 else -1.,-1.)
			_check(absf(left[0])<.51 and absf(left[1])<.51,"Тяга за угол %.3f "%u+str(left))
		if u>.22:
			var close:=_between(s.left,s.right)
			_check(close.x>.0,"Пересечение кистей на сгибе")
	_check(near>.0,"Пальцы входят в крышку %.2f мм"%near)
	print("Просвет до банки %.2f мм"%near)
	take.sample("boxes",.556,true)
	for hand in [s.left,s.right]:
		_hold(_gap(hand,s.note.global_transform,"записка"),"Край листа",true)

func _book(k:Node3D) -> void:
	for j in 60:
		var u:=.005*j
		take.sample("note",u,true)
		for hand in [k.palm,k.press]:
			var inv:Transform3D=k.sheet.global_transform.affine_inverse()*hand.global_transform
			var desk:Transform3D=k.book.global_transform.affine_inverse()*hand.global_transform
			var sheet:=1.
			var book:=1.
			var edge:=.0
			for p in _skin(hand)[1]:
				var q:Vector3=(inv*p-Vector3(.061,.0,.0)).abs()
				sheet=minf(sheet,Vector3(maxf(.0,q.x-.06),maxf(.0,q.y-.0795),q.z).length()-.0002)
				if q.z<.00044 and q.y<.0795:edge=maxf(edge,.06-q.x)
				var page:Vector3=desk*p
				book=minf(book,maxf(maxf(absf(page.x)-.123,absf(page.y)-.081),page.z-.01417))
			_check(book>-.0007,"Блок страниц")
			if u<.099 and hand==k.press:
				_check(sheet<.0006,"Отрыв пальца от страницы")
				_check(edge<.00155,"Продавлен лист книги")
				if j%4==0:print("Ведущий край %.3f  %.2f мм  %.2f мм"%[u,sheet*1000.,edge*1000.])
			if .119<u and u<.198 and hand==k.palm:_check(sheet>.0,"Левый палец мешает листу")
			if u>.28 and hand==k.palm:_check(sheet<.00052,"Лист не прижат")

func _dial(k:Node3D) -> void:
	var least:=1000.
	for j in 57:
		var t:=2.98+.006*j
		take.sample("dial",t/Sequence.TIME.dial,true)
		var finger:=_gap(k.press,k.phone.global_transform,"телефон")
		var overlap:=_between(k.hold,k.press)
		least=minf(least,overlap.x)
		if t<=Sequence.DIAL_AT:_check(finger[1]>15.,"Преждевременный вызов")
		if t>=3.15 and t<3.19:_check(absf(finger[1])<.61,"Указательный на экране")
		_hold(_gap(k.hold,k.phone.global_transform,"телефон"),"Корпус",j==30)
	_check(least>.0,"Кисти пересекаются над экраном")
	print("Зазор между кистями при нажатии %.2f мм"%least)
