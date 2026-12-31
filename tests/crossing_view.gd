extends SceneTree
## Изолированный контроль начальных планов. Управление только временем
## площадки. Все кадры — из собственного SubViewport, без интерфейса.
const Scene=preload("res://story/crossing.gd")
const OUT="res://.cache/crossing124/"
const PICK=["hood@0","hood@22","hood@55","hood@86","level@4","level@39","level@56","level@87","glass@14","glass@86","forest@0","forest@27","forest@100"]
var scene:=Scene.new()
var lens:=Camera3D.new()
var area:=SubViewport.new()
var args:=OS.get_cmdline_user_args()
var motion:=true
var folder:=""
var failures:=0
var checks:=0
var size:=Vector2i(1280,800)
var minima:={}
var maxima:={}
var samples:={}
const O=Scene.Optic
var bodies:=[]
var pad_solid:=TriangleMesh.new()
var edges:={}
var segments:=0
var contacts:=0
var penetrations:=0
var previous:={}

func _initialize():
	root.unfocusable=true
	root.mouse_passthrough=true
	if DisplayServer.get_name()!="headless":
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true)
	call_deferred("_go")

func _check(ok:bool,what:String):
	checks+=1
	if ok:return
	if failures<14:printerr("Ошибка   ",what)
	failures+=1

func _go():
	var frames:=[]
	for s in args:
		if s.begins_with("size="):size=Vector2i(int(s.get_slice("=",1).get_slice("x",0)),int(s.get_slice("x",1)))
		if s.begins_with("out="):folder=s.get_slice("=",1).validate_filename()+"/"
		if s=="static":motion=false
		if s.contains("@"):frames.append(s)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT+folder))
	area.own_world_3d=true
	area.size=size
	area.msaa_3d=Viewport.MSAA_2X if args.has("msaa") else Viewport.MSAA_DISABLED
	area.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(area)
	area.add_child(lens)
	area.add_child(scene)
	var started:=Time.get_ticks_usec()
	scene.install(lens)
	print("Сборка %.2f мс   "%[(Time.get_ticks_usec()-started)*.001],size,"   ",RenderingServer.get_video_adapter_name(),"   движение ",motion)
	print("Вагонов ",scene.distant.coach_poses.size(),", деревьев рядом ",scene.distant.woods,", вдали ",scene.distant.distant)
	_check(area.world_3d!=root.world_3d and lens.current,"Собственный мир")
	if args.has("grip") or args.has("triangles"):_prepare_solids()
	_geometry()
	if args.has("triangles"):
		print("Проверено рёбер ",segments,"   касаний в месте захвата ",contacts,"   зацепов ",penetrations)
		_check(contacts>0 and segments>0,"Контакты на реальных мешах")
		_check(penetrations==0,"Нет зацепов за твёрдые поверхности")
	if DisplayServer.get_name()!="headless":
		for i in 6:
			await process_frame
			RenderingServer.force_draw(false)
		if args.has("measure"):await _measure()
		if args.has("clip"):await _clip()
		if args.has("compare"):await _compare()
		if args.has("seek"):await _seek()
		if args.has("visibility"):await _visibility()
		if args.has("strip"):await _strip()
		if frames.is_empty() and not args.has("skip"):frames=PICK.duplicate()
		for item in frames:
			var action:String=item.get_slice("@",0)
			var percentage:float=float(item.get_slice("@",1))
			var picture:Image=await _take(action,.01*percentage)
			var path:=OUT+folder+"%s_%03d"%[action,roundi(percentage)]
			_check(picture.save_jpg(path+".jpg",.973)==OK,"Запись снимка")
			_check(picture.get_size()==size,"Размер снимка")
			print(path,"   камера ",lens.position.snapped(Vector3.ONE*.001))
	area.queue_free()
	await process_frame
	await process_frame
	print("ПЕРЕЕЗД   ",checks-failures,"/",checks,"   ошибок ",failures)
	quit(1 if failures>0 else 0)

func _uv(p:Vector3)->Vector2:
	return lens.unproject_position(p)/Vector2(size)

func _geometry():
	# Статика пути, зазор между кассетой и опорой, выход варежки за край
	# аппарата и положение болтов проверяются в обеих пропорциях экрана.
	var frames:=0
	var old:=Transform3D.IDENTITY
	var cars:Array=scene.distant.coach_poses.duplicate()
	_check(cars.size()>30,"Полоса вагонов")
	for k in range(1,cars.size()):
		var end:Vector3=cars[k-1]*(Vector3.FORWARD*10.)
		_check(end.distance_to(cars[k]*(Vector3.BACK*10.))<.001,"Положение сцепок")
	for action:String in Scene.DURATIONS:
		var length:float=Scene.DURATIONS[action]
		var count:=roundi(length*60.)
		for i in count+1:
			var u:=float(i)/count
			scene.sample(action,u,motion)
			frames+=1
			_check(lens.transform.is_finite() and scene.camera.transform.is_finite() and scene.driver.right.transform.is_finite(),"Координаты")
			_check((lens.position.y< -100.)==(action=="forest"),"Склейка")
			var cut:=action=="level" and u>=.592 and float(i-1)/count<.592
			if i>0 and not cut:
				if not motion:_check(lens.transform.is_equal_approx(old),"Стабильная камера")
				else:
					var maximum:=.31 if action=="forest" else .019
					_check(lens.position.distance_to(old.origin)<maximum,"Шаг камеры")
			old=lens.transform
			if action=="hood" or (action=="level" and u<.592):
				if (args.has("grip") or args.has("triangles")) and (i%2==0 or args.has("dense")):_grip(action,length*u)
			if action=="hood":
				var t:=length*u
				if t<1.:
					var base:=scene.thermos.global_transform*Scene.Optic.FLASK_HANDLE
					var middle:=scene.driver.left.global_transform*(-Scene.Witness.Grasp.wrist(.0))
					_check(middle.distance_to(base)<.00001,"Хват за ручку термоса")
				if t>=.951:
					_check(absf(scene.car.to_local(scene.thermos.global_position).y)<.00001,"Термос касается капота")
				if t>=2.651:
					_check(absf(scene.car.to_local(scene.camera.global_position).y)<.00001,"Камера касается капота")
			elif action=="level":
				if u>.456:
					_check(absf(scene.camera.global_basis.x.y)<.0001,"База камеры горизонтальна")
					var tip:=scene.camera.to_local(scene.driver.pad.global_transform*Vector3(-.196,.006,.0))
					_check(absf(tip.x)<.069 and absf(tip.z)<.101 and absf(tip.y)<.015,"Варежка под аппаратом")
				if u>.811:
					var a:=_uv(scene.set_near.bolts[0])
					var b:=_uv(scene.set_near.bolts[1])
					_check(a.x>.2 and b.x<.8 and b.x-a.x>.41 and a.y>.43 and a.y<.59,"Положение болтов")
					_check(absf(b.y-a.y)*size.y<.25,"Линия болтов")
			elif action=="glass":
				var mark:=_uv(scene.car.global_transform*scene.car._corner(.435,.577,.0))
				_check(Rect2(.236,.224,.56,.511).has_point(mark),"Положение царапины")
			elif action=="forest":
				_check(scene.distant.coach_poses==cars,"Состав неподвижен")
				if u>.781:
					var moon:Vector3=scene.sky_mat.get_shader_parameter("luna")
					_check(Rect2(.562,.151,.285,.226).has_point(_uv(lens.position+moon*120.)),"Луна в кадре")
	for key in minima:print("  ",key,"    мин ",minima[key],"    макс ",maxima[key],"   ",samples[key])
	scene.sample("level",.895,motion)
	print("Геометрия   ",frames," шагов   болты ",_uv(scene.set_near.bolts[0])," и ",_uv(scene.set_near.bolts[1]),"   подъём %.2f мм"%((scene.camera.position.y-scene.car.to_global(Scene.FILM).y)*1000.))
	scene.sample("hood",.0,motion)

func _take(action:String,u:float)->Image:
	scene.sample(action,u,motion)
	await process_frame
	RenderingServer.force_draw(false)
	return area.get_texture().get_image()

func _differences(a:PackedByteArray,b:PackedByteArray)->void:
	var max_delta:=0
	var changed:=0
	var diff:=.0
	var peak:=0
	var area_px:=Rect2i()
	for i in a.size():
		if a[i]==b[i]: continue
		var amount:=absi(a[i]-b[i])
		var pos:=Vector2i((i>>2)%size.x,floori((i>>2)/float(size.x)))
		if amount>max_delta:
			max_delta=amount
			peak=i
		diff+=amount
		area_px=Rect2i(pos,Vector2i.ONE) if changed==0 else area_px.expand(pos)
		changed+=1
	print("  Каналов ",changed," пик ",max_delta," Δ ",diff/maxf(1.,a.size()),"   область ",area_px,"   в ",Vector2i((peak>>2)%size.x,floori((peak>>2)/float(size.x))))

func _seek():
	# Сверяем пиксели после чужого ракурса и двух одинаковых отсчётов.
	for key:String in ["hood@19","hood@28","hood@47","hood@54","hood@72","level@7","level@36","level@53","level@88","glass@77","forest@94"]:
		var action:=key.get_slice("@",0)
		var u:=float(key.get_slice("@",1))*.01
		var initial:Image=await _take(action,u)
		var paused:Image=await _take(action,u)
		await _take("level" if action=="forest" else "forest",.154)
		var again:Image=await _take(action,u)
		var a:=initial.get_data()
		var b:=paused.get_data()
		var c:=again.get_data()
		if a!=b:_differences(a,b)
		if a!=c:_differences(a,c)
		_check(a==b,"Пауза "+key)
		_check(a==c,"Перемотка "+key)
		print("  ",key,"   побайтовое совпадение   пауза ",a==b,"   после перехода ",a==c)

func _strip():
	var width:=302
	var height:=roundi(width*float(size.y)/size.x)
	var board:=Image.create_empty(width*5,height*7,false,Image.FORMAT_RGB8)
	var n:=0
	for action:String in Scene.DURATIONS:
		var length:int={"hood":10,"level":10,"glass":5,"forest":10}[action]
		for k in length:
			var frame:Image=await _take(action,float(k)/(length-1))
			frame.resize(width,height,Image.INTERPOLATE_LANCZOS)
			frame.convert(Image.FORMAT_RGB8)
			var bar:=roundi(height*.06)
			frame.fill_rect(Rect2i(0,0,width,bar),Color.BLACK)
			frame.fill_rect(Rect2i(0,height-bar,width,bar),Color.BLACK)
			board.blit_rect(frame,Rect2i(0,0,width,height),Vector2i((n%5)*width,floori(n/5.)*height))
			n+=1
	_check(board.save_jpg(OUT+folder+"contact.jpg",.96)==OK,"Сводный лист")

func _measure():
	var id:=area.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(id,true)
	var elapsed:=0
	var frames:=0
	for action:String in Scene.DURATIONS:
		var num:=roundi(float(Scene.DURATIONS[action])*30.)
		var samples:=PackedFloat32Array()
		var gpu:=PackedFloat32Array()
		var peak:=0
		for i in range(-9,num):
			var start:=Time.get_ticks_usec()
			scene.sample(action,maxf(0.,float(i)/(num-1)),motion)
			await process_frame
			RenderingServer.force_draw(false)
			var took:=Time.get_ticks_usec()-start
			if i<0:continue
			samples.append(took*.001)
			gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(id))
			peak=maxi(peak,area.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME))
			elapsed+=took
			frames+=1
		samples.sort()
		gpu.sort()
		print("  %s   %d кадров   вызовов до %d   цикл p50 %.2f мс   p95 %.2f мс   пик %.2f мс   GPU p50 %.2f мс   p95 %.2f мс"%[action,num,peak,samples[floori(num*.5)],samples[floori(num*.95)],samples[-1],gpu[floori(num*.5)],gpu[floori(num*.95)]])
	RenderingServer.viewport_set_measure_render_time(id,false)
	print("Прогон ",frames," кадров   %.2f мс на такт через force_draw"%(elapsed*.001/frames))


func _range(key:String,value:float,t:float):
	if not minima.has(key) or value<minima[key].x:minima[key]=Vector2(value,t)
	if not maxima.has(key) or value>maxima[key].x:maxima[key]=Vector2(value,t)
	samples[key]=samples.get(key,0)+1

func _grip(action:String,t:float):
	var both:=action=="hood"
	var total:=t if both else t+4.3
	var inv_a:=scene.camera.transform.affine_inverse()
	var inv_b:=scene.thermos.transform.affine_inverse()
	var inv_h:=scene.car.transform.affine_inverse()
	var driver:=scene.driver
	for hand in [driver.left,driver.right]:
		var left:bool=hand==driver.left
		if not both and not left:continue
		var frame:Transform3D=hand.transform
		var wrist:=frame.origin
		var elbow:=driver.lower[0 if left else 1].position
		var points:PackedVector3Array=hand.points()
		_frame_contact(left,points,frame,inv_a,inv_b,inv_h,total,hand.thumb_start,hand.thumb_end)
		if args.has("triangles"):_against(hand,points,frame,total)
		if left and args.has("cord"):_cord(total,frame*points)
		var heading:float=frame.basis.x.dot((wrist-elbow).normalized())
		var label:="Л " if left else "П "
		_range(label+"угол в запястье, °",rad_to_deg(acos(clampf(heading,-1.,1.))),total)
		_check(heading>.21,"Допустимый сгиб запястья")
		if previous.has(hand):
			var prior:Transform3D=previous[hand][0]
			var dt:float=total-previous[hand][1]
			if dt>.001:
				var turn:=frame.basis.get_rotation_quaternion().angle_to(prior.basis.get_rotation_quaternion())
				_range(label+"скорость, м/с",frame.origin.distance_to(prior.origin)/dt,total)
				_range(label+"поворот, °/с",rad_to_deg(turn)/dt,total)
				_check(turn<dt*17. and frame.origin.distance_to(prior.origin)<dt*4.5,"Нет скачка кисти "+str(total))
		previous[hand]=[frame,total]
		if args.has("trace") and absf(10.*total-roundf(10.*total))<.001:
			print(" Л" if left else " П","  %.2f   локоть "%total,elbow.snapped(Vector3.ONE*.001),"   кисть ",wrist.snapped(Vector3.ONE*.001),"   направление ",frame.basis.x.snapped(Vector3.ONE*.001),"  угол %.1f"%rad_to_deg(acos(clampf(heading,-1.,1.))))
	if not both:_pad_grip(inv_a,inv_h,total)
	if args.has("triangles"):
		if args.has("body"):
			var unit:MeshInstance3D=scene.camera.get_child(0)
			_against(unit,unit.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX],scene.camera.transform,total)
		for sleeve in driver.lower:
			_against(sleeve,sleeve.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX],sleeve.transform,total)
		if not both:
			for node in [driver.palm,driver.pad]:
				var points:PackedVector3Array=driver.pad_points() if node==driver.pad else node.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
				_against(node,points,node.transform,total)

func _frame_contact(is_left:bool,points:PackedVector3Array,frame:Transform3D,inv_a:Transform3D,inv_b:Transform3D,inv_h:Transform3D,t:float,thumb_start:int,thumb_end:int):
	var label:="Л " if is_left else "П "
	var obj:=""
	if is_left and t<=1.021:obj="Термос"
	elif is_left and t>=1.948 and t<=2.19:obj="Оправа"
	elif (is_left and t>=4.656 and t<=6.157) or (not is_left and t<=2.727):obj="Дужка"
	var grip:=1.
	var thumb:=1.
	var bottle:=1.
	var device:=1.
	var hood:=1.
	var reels:=1.
	var lens:=1.
	var handle:=1.
	var flask:=1.
	var cam:=inv_a*frame
	var therm:=inv_b*frame
	var car:=inv_h*frame
	for i in points.size():
		var vertex:=points[i]
		var p:=cam*vertex
		var a:=therm*vertex
		var b:=car*vertex
		if b.z<.38 and b.x<.695:hood=minf(hood,b.y)
		var f:=a-O.FLASK_HANDLE
		var fl:=maxf(absf(f.y)-.076,sqrt(f.x*f.x+f.z*f.z)-.014)
		flask=minf(flask,fl)
		var cylinder:=maxf(maxf(-a.y,a.y-.322),sqrt(a.x*a.x+a.z*a.z)-(.056 if a.y<.237 else .051))
		bottle=minf(bottle,cylinder)
		var base:=maxf(absf(p.x)-.069,maxf(absf(p.z)-.102,maxf(-p.y,p.y-.1625)))
		device=minf(device,base)
		var r:=Vector2(p.y-.207,absf(p.z-.001)-.065)
		var wheel:=maxf(absf(p.x)-.054,r.length()-.066)
		reels=minf(reels,wheel)
		var l:=p-O.SADDLE
		var dist:=sqrt(l.x*l.x+l.y*l.y)
		var ring:=maxf(absf(l.z)-.017,dist-.0474)
		var casing:=minf(ring,maxf(absf(l.z+.039)-.0045,dist-.048))
		casing=minf(casing,maxf(absf(l.z-.052)-.007,dist-.043))
		casing=minf(casing,maxf(absf(l.z-.075)-.006,dist-.049))
		lens=minf(lens,casing)
		var h:=p-O.HANDLE
		var bar:=maxf(absf(h.z)-.078,sqrt(h.x*h.x+h.y*h.y)-.014)
		handle=minf(handle,bar)
		var contact:=bar if obj=="Дужка" else fl if obj=="Термос" else casing
		if i>=thumb_start and i<thumb_end:thumb=minf(thumb,contact)
		else:grip=minf(grip,contact)
	if not obj.is_empty():
		_check(absf(grip)<.00025 and absf(thumb)<.00025,label+obj+" есть опора и упор большого пальца")
		_range(label+obj+" пальцы, мм",1000.*grip,t)
		_range(label+obj+" большой, мм",1000.*thumb,t)
	var names:=["бок термоса","ручка термоса","кинокамера","кассеты","объектив","дужка","капот"]
	var stats:=[bottle,flask,device,reels,lens,handle,hood]
	for k in stats.size():
		_check(stats[k]>-.00055,label+names[k]+" без проникновения")
		_range(label+names[k]+" зазор, мм",1000.*stats[k],t)
		if args.has("issue") and stats[k]<-.0006:print("ЗАЦЕП %.3f  "%t,label,names[k],"   %.1f мм"%(stats[k]*1000.))

func _pad_grip(inv_a:Transform3D,inv_h:Transform3D,t:float):
	var driver:=scene.driver
	var pad_cam:=inv_a*driver.pad.transform
	var pad_car:=inv_h*driver.pad.transform
	var gap:=1.
	var hood:=1.
	var data:=driver.pad_points()
	for p in data:
		var x:=pad_cam*p
		if absf(x.x)<.069 and absf(x.z)<.1:gap=minf(gap,-x.y)
		hood=minf(hood,(pad_car*p).y)
	_check(absf(hood)<.0001 and gap>-.0002,"Подкладка лежит на краске под подошвой")
	_range("Снятая → капот, мм",hood*1000.,t)
	if t>6.105:_check(gap<.00015,"Вес передан на подкладку")
	if t>6.105:_range("Снятая → подошва, мм",gap*1000.,t)
	var palm:=driver.pad.transform.affine_inverse()*driver.palm.transform
	data=driver.palm.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var finger:=1.
	for p in data:
		var q:=palm*p
		if absf(q.x)<.044 and absf(q.z)<.052 and q.y<.03:
			var result:=pad_solid.intersect_segment(Vector3(q.x,.045,q.z)*1000.,Vector3(q.x,-.01,q.z)*1000.)
			if result.has("position"):finger=minf(finger,q.y-result.position.y*.001)
	if t<=6.096:
		_range("Кисть → манжета, мм",finger*1000.,t)
		_check(absf(finger)<.0004,"Кончик пальца касается манжеты")


# Узкая фаза по мешам проверяет торчащие детали, которые не входят
# в простые цилиндры. Деформируемые руки берутся с текущими весами.
func _prepare_solids():
	for item in [scene.camera,scene.thermos,scene.driver.head,scene.driver.body,scene.driver.pad]:
		if not args.has("triangles") and item!=scene.driver.pad:continue
		var data:=PackedVector3Array()
		var box:=AABB()
		for piece in ([item] if item is MeshInstance3D else item.get_children()):
			if not piece is MeshInstance3D or piece==scene.camera.rail:continue
			var shift:Transform3D=piece.transform if item!=piece else Transform3D.IDENTITY
			data.append_array(shift*piece.mesh.get_faces())
			box=box.merge(shift*piece.mesh.get_aabb())
		for i in data.size():data[i]*=1000.
		var triangles:=TriangleMesh.new()
		_check(triangles.create_from_faces(data),"Сборка треугольников")
		if item==scene.driver.pad:pad_solid=triangles
		else:bodies.append([item,triangles,box.grow(.0002)])
		print("  ",item.name,"  треугольников ",int(data.size()/3))

func _edge_pairs(node:MeshInstance3D)->PackedInt32Array:
	var indices:PackedInt32Array=node.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX]
	var unique:={}
	var pairs:=PackedInt32Array()
	for i in range(0,indices.size(),3):
		for j in 3:
			var a:=indices[i+j]
			var b:=indices[i+(j+1)%3]
			var key:=Vector2i(mini(a,b),maxi(a,b))
			if not unique.has(key):
				pairs.append(a)
				pairs.append(b)
				unique[key]=true
	return pairs

func _against(node:MeshInstance3D,points:PackedVector3Array,frame:Transform3D,t:float):
	if not edges.has(node):edges[node]=_edge_pairs(node)
	var hood:=scene.car.transform.affine_inverse()*frame
	if node in scene.driver.lower or node==scene.driver.palm:
		var min_height:=1.
		for p in points:
			var world:=hood*p
			if world.z<.38 and world.x<.695:min_height=minf(min_height,world.y)
		_check(min_height>-.0001,"Рукав или кисть над капотом")
		_range(node.name+" капот, мм",1000.*min_height,t)
		if args.has("issue") and min_height<-.001:print("Рука на капоте ",node.name,"   ",t," ",min_height)
	var pairs:PackedInt32Array=edges[node]
	for body in bodies:
		var item:Node3D=body[0]
		if item==scene.driver.body and node in scene.driver.lower:continue
		if node==scene.camera.get_child(0) and item==scene.camera:continue
		var local:=item.transform.affine_inverse()*frame
		var bounds:AABB=body[2]
		var box:AABB=local*node.mesh.get_aabb()
		if node==scene.driver.left or node==scene.driver.right:box=box.grow(.111)
		if not bounds.intersects(box):continue
		var triangles:TriangleMesh=body[1]
		var vertices:=local*points
		var rejected:=0
		for i in range(0,pairs.size(),2):
			var a:=vertices[pairs[i]]
			var b:=vertices[pairs[i+1]]
			if not bounds.has_point(a) and not bounds.has_point(b) and bounds.intersects_segment(a,b)==null:continue
			segments+=1
			var result:=triangles.intersect_segment(a*1000.,b*1000.)
			if result.is_empty():continue
			var hit:Vector3=result.position*.001
			if _touch(node,item,hit,t):
				contacts+=1
				continue
			if rejected<1 and penetrations<320:print("ПЕРЕСЕЧЕНИЕ %.3f   "%t,node.name,"  ",item.name,"   ",hit)
			rejected+=1
			penetrations+=1

func _touch(node:MeshInstance3D,item:Node3D,point:Vector3,t:float)->bool:
	if item==scene.driver.body or item==scene.driver.head:return false
	if node==scene.driver.pad:
		# Упругий контакт шерсти с ребром опоры.
		return item==scene.camera and absf(point.y)<.00025
	if node!=scene.driver.left and node!=scene.driver.right:return false
	if item==scene.thermos:
		var d:=point-O.FLASK_HANDLE
		return node==scene.driver.left and t<1.28 and absf(d.y)<.072 and absf(Vector2(d.x,d.z).length()-.014)<.00038
	if point.y>.30:
		var d:=point-O.HANDLE
		return absf(d.z)<.074 and absf(Vector2(d.x,d.y).length()-.014)<.0006
	var ring:=point-O.SADDLE
	return node==scene.driver.left and t>1.68 and t<2.35 and absf(ring.z)<.049 and absf(Vector2(ring.x,ring.y).length()-.0474)<.0009

func _clip():
	# Запуск площадки в реальном времени 30 кадров/с. Симуляция и
	# кодирование не работают одновременно, звук в ролик не входит.
	var frames:=roundi((Scene.DURATIONS.hood+Scene.DURATIONS.level)*30.)
	var start:=Time.get_ticks_usec()
	var misses:=0
	var peak:=0
	for k in frames:
		var seconds:=k/30.
		var action:="hood" if seconds<Scene.IN.level else "level"
		var u:float=(seconds-Scene.IN[action])/Scene.DURATIONS[action]
		var still:Image=await _take(action,u)
		var write:=still.save_jpg(OUT+folder+"take_%04d.jpg"%k,.967)
		_check(write==OK,"Запись кадра")
		var remain:=roundi((k+1)/30.*1000000.)+start-Time.get_ticks_usec()
		if remain>0:OS.delay_usec(remain)
		else:
			misses+=1
			peak=maxi(peak,-remain)
	print("Сцена 1×  %d кадров  %.3f с  опозданий %d  макс. %.2f мс"%[frames,(Time.get_ticks_usec()-start)*.000001,misses,peak*.001])

func _compare():
	await _sheet("comparison",["hood@47","hood@65","level@40"])
	await _sheet("release",["hood@31","hood@72","level@53"])

func _sheet(title:String,keys:Array):
	var board:=Image.create_empty(size.x*2,size.y*keys.size(),false,Image.FORMAT_RGB8)
	var k:=0
	for entry:String in keys:
		var action:String=entry.get_slice("@",0)
		var n:=int(entry.get_slice("@",1))
		var path:=OUT+"grip_before/%s_%03d.jpg"%[action,n]
		_check(FileAccess.file_exists(path),"Сохранён исходный кадр "+path)
		if not FileAccess.file_exists(path):return
		var before:=Image.load_from_file(path)
		var after:Image=await _take(action,n*.01)
		for frame in [before,after]:
			frame.resize(size.x,size.y,Image.INTERPOLATE_LANCZOS)
			frame.convert(Image.FORMAT_RGB8)
			board.blit_rect(frame,Rect2i(Vector2i.ZERO,size),Vector2i((k%2)*size.x,floori(k/2.)*size.y))
			k+=1
	_check(board.save_jpg(OUT+folder+title+".jpg",.972)==OK,"Сравнение с прежней сценой")

func _visibility():
	# Тот же кадр с варежкой и без неё. В области захвата считаем только
	# изменившиеся тёплые пиксели вне верхней и нижней полос.
	var actor:=scene.driver
	for key in ["термос","объектив","перенос","подкладка","выравнивание","пальцы"]:
		var minimum:=size.x*size.y
		var clock:=.0
		var plan:Array={
			"термос":[actor.left,[.3,.653,.954]],
			"объектив":[actor.left,[1.95,2.025,2.10,2.18]],
			"перенос":[actor.right,[1.95,2.025,2.10,2.18,2.29,2.394,2.5,2.602,2.73]],
			"подкладка":[actor.pad,[5.736,5.937,6.20]],
			"выравнивание":[actor.left,[4.7,5.26,5.61,5.976]],
			"пальцы":[actor.palm,[5.61,5.948,6.06]]
		}[key]
		var part:MeshInstance3D=plan[0]
		for t:float in plan[1]:
			var shot:="hood" if t<4.3 else "level"
			var u:float=(t-Scene.IN[shot])/Scene.DURATIONS[shot]
			var whole:Image=await _take(shot,u)
			var mark:=scene.camera.transform*O.HANDLE
			if key=="термос":mark=scene.thermos.transform*O.FLASK_HANDLE
			if key=="объектив":mark=scene.camera.transform*O.SADDLE
			if key=="подкладка":mark=actor.pad.transform*Vector3(-.097,.0,.0)
			if key=="пальцы":mark=actor.pad.position
			part.visible=false
			await process_frame
			RenderingServer.force_draw(false)
			var plain:=area.get_texture().get_image()
			part.visible=true
			var center:=Vector2i(lens.unproject_position(mark))
			var r:=roundi(size.y*.12)
			var count:=0
			for y in range(maxi(center.y-r,roundi(size.y*.06)),mini(center.y+r,roundi(size.y*.94))):
				for x in range(maxi(center.x-r,0),mini(center.x+r,size.x)):
					var p:=whole.get_pixel(x,y)
					if p.r<.34 or p.r-p.b<.107:continue
					var q:=plain.get_pixel(x,y)
					if absf(p.r-q.r)+absf(p.g-q.g)+absf(p.b-q.b)>.187:count+=1
			if count<minimum:
				minimum=count
				clock=t
			_check(count>size.x*size.y*.00051,"Виден захват "+key+" в "+str(t))
		print("  ",key,"  минимум тёплых пикселей у контакта ",minimum,"  в %.3f с"%clock)

func _cord(t:float,hand:PackedVector3Array):
	# Независимый расчёт средней линии шнурка по UV из string.gdshader.
	# Участки ладони проверяются по вершинам с шагом в четверть кольца.
	var camera:=scene.camera
	var roll:float=camera.cord.get_shader_parameter("roll")
	var air:float=camera.cord.get_shader_parameter("air")
	var a:=camera.rail.mesh.surface_get_arrays(0)
	var xyz:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
	var norm:PackedVector3Array=a[Mesh.ARRAY_NORMAL]
	var uv:PackedVector2Array=a[Mesh.ARRAY_TEX_UV]
	var min_dist:=1.
	var palm_dist:=1.
	var min_base:=1.
	var speed:=3.63*t
	var impact:=maxf(.0,t-2.65)
	var gust:=.57*sin(speed*1.3)+.21*cos(speed*.72)+.11*sin(1.86*speed)
	var swing:=.087*exp(-impact*2.6)*sin(impact*9.24)+.041*gust
	var sleeve:=scene.driver.lower[0].transform
	for i in range(0,xyz.size(),10):
		var f:=uv[i].x
		var slack:=sin(PI*f)
		var loose:=smoothstep(.285,.48,f)*(1.-smoothstep(.565,.744,f))
		var pos:=xyz[i]-norm[i]*.00365
		pos.x+=slack*(air*.033*sin(speed+f*1.3)+.005*gust)+loose*.33*swing
		pos.y-=.073*air*slack
		pos.z=lerpf(pos.z,.095+.243*(pos.z-.095),air)
		pos.x+=air*slack*.052
		var lag:=air*smoothstep(.058,.178,f)*(1.-smoothstep(.243,.387,f))
		pos+=Vector3(.037,.0,.057)*lag
		pos+=Vector3(.022,.0,.032)*air*smoothstep(.689,.832,f)*(1.-smoothstep(.88,.961,f))
		pos.z+=loose*maxf(-.008,swing+.013)
		pos.y-=(pos.x+.069)*roll*minf(1.,slack*3.1)
		var point:=camera.transform*pos
		var height:=.986-.091251*point.x+.0039
		point.y=lerpf(maxf(point.y,height),point.y,smoothstep(.383,.395,point.z))
		var near:=Geometry3D.get_closest_point_to_segment(point,sleeve.origin,sleeve*Vector3(0.,0.,-.34))
		var dist:=near.distance_to(point)-.072
		var local:=camera.transform.affine_inverse()*point
		min_base=minf(min_base,maxf(absf(local.x)-.069,maxf(absf(local.z)-.101,maxf(-local.y,local.y-.155)))-.00365)
		min_dist=minf(min_dist,dist)
		if scene.driver.left.position.distance_squared_to(point)>.092:continue
		for j in range(0,hand.size(),6):palm_dist=minf(palm_dist,hand[j].distance_squared_to(point))
	palm_dist=sqrt(palm_dist)-.00365
	_range("Шнур → варежка, мм",palm_dist*1000.,t)
	_range("Шнур → рукав, мм",min_dist*1000.,t)
	_range("Шнур → камера, мм",min_base*1000.,t)
	_check(min_dist>0. and min_base>0. and palm_dist>0.,"Шнур проходит свободно в "+str(t))
