extends SceneTree
## Крайний срез на изоуровне, включая фрагмент на шве двух блоков.
## Физика должна принимать все исходные треугольники общей сетки.
const Ice = preload("res://ice/ice.gd")
const Field = preload("res://ice/field.gd")
const Surface = preload("res://ice/surface.gd")
const Intersection = preload("res://ice/intersection.gd")
const Builder = preload("res://ice/build.gd")
const Catalog = preload("res://core/catalog.gd")
const SPAN := Vector3i(20,20,20)
var checks := 0
var errors := 0
var verified := 0
var smallest := INF

func _init() -> void:
	exercise.call_deferred()

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		errors += 1
		if errors<=8:
			push_error(message)

func exercise() -> void:
	for amount: float in [.5,.50000006,.50027,.50265,.508]:
		await _crumb(amount,Vector3i(27,25,31))
		await _crumb(amount,Vector3i(40,25,31))
	if OS.get_cmdline_user_args().has("all"):
		for i: int in range(10,20)+range(40,50):
			await _machine(i,80,false)
			await _machine(i,80,true)
			print("Вагон ",i+1," освобождён обоими вариантами «Борея»")
	else:
		for i: int in [10,14,18,19,40,45,46,49]:
			await _machine(i,2,true)
	print("Проверок ",checks,", ошибок ",errors,", треугольников ",verified,
		", минимальная удвоенная площадь ",smallest*1000000.," мм²")
	quit(1 if errors else 0)

func _crumb(amount: float, point: Vector3i) -> void:
	var f := Field.new()
	f.setup(0,2.4,{},Callable(),true)
	f.values.fill(0.)
	f.values[point.x+point.y*f.stride_y+point.z*f.stride_z] = amount
	f.index_signs()
	var center := f.origin+Vector3(point)*Field.STEP
	var tiny := Vector3.ONE*.0001
	check(Intersection.test(f,AABB(center-tiny,tiny*2.),Plane()),"Погружённый уголок трапа не замечен")
	var ice := Ice.new()
	root.add_child(ice)
	ice._detailed = true
	var count := 0
	var blocks := 0
	var twin := PackedVector3Array()
	for x in [1,2]:
		var block := Vector3i(x,1,1)
		var arrays := Surface.extract(f,block,SPAN)
		if arrays.is_empty():
			continue
		var faces := Builder.faces_for(arrays)
		_validate(faces)
		ice._apply(block,arrays)
		blocks += 1
		count += faces.size()
		if point.x==40 and x==1:
			check(faces.size()==6,"У границы блока должна сохраниться одна пара граней")
			twin = faces
		elif point.x==40:
			for v in twin:
				check(faces.has(v),"На стыке появилась щель")
	check(count==36 and blocks==(2 if point.x==40 else 1),"Ожидается замкнутая поверхность из 12 треугольников")
	await physics_frame
	await physics_frame
	var space := ice.get_world_3d().direct_space_state
	for axis: Vector3 in [Vector3.LEFT,Vector3.RIGHT,Vector3.UP,Vector3.DOWN,Vector3.BACK,Vector3.FORWARD]:
		var query := PhysicsRayQueryParameters3D.create(center+axis*.05,center-axis*.05,2)
		var hit := space.intersect_ray(query)
		check(not hit.is_empty() and hit.normal.dot(axis)>.99,"Jolt не видит входную грань")
	ice.free()

func _validate(faces: PackedVector3Array) -> void:
	var valid := true
	for j in range(0,faces.size(),3):
		var a := faces[j]
		var area := (faces[j+1]-a).cross(faces[j+2]-a).length()
		smallest = minf(smallest,area)
		verified += 1
		if area<=.000001:
			valid = false
	check(valid,"Попытка передать в Jolt вырожденный треугольник")

func _machine(i: int,strokes: int,cutter: bool) -> void:
	var ice := Ice.new()
	ice.position.z = -20.*i
	root.add_child(ice)
	ice.setup(i,Catalog.sort_id(i),Catalog.thickness(i),{},true)
	var radii := Vector3(4.5,4.14,3.87)*(1.26 if cutter else 1.)
	for step in strokes:
		if ice.is_clear():
			break
		var p := ice.next_target()
		var aim := p.lerp(Vector3(0.,2.34,p.z),.39)
		var volume := ice.dig(aim,radii,110000.)
		if volume<=0.:
			volume = ice.dig(p,radii,110000.)
		check(volume>0.,"Пропущен ход комбайна")
		ice.flush_mesh()
		for body in ice._chunks.values():
			var mesh: ArrayMesh = body.get_child(0).mesh
			var shape: ConcavePolygonShape3D = body.get_child(1).shape
			var faces := shape.get_faces()
			check(faces==Builder.faces_for(mesh.surface_get_arrays(0)),"Расхождение сетки и коллайдера")
			_validate(faces)
		if i==45 and cutter and step==1:
			var fragment: StaticBody3D = ice._chunks.get(Vector3i(0,1,0))
			check(fragment!=null and fragment.get_child(1).shape.get_faces().size()==6,
				"На вагоне 046 потерялась нижняя грань фрагмента")
	if strokes==80:
		check(ice.is_clear() and ice._chunks.is_empty(),"Вагон не освободился")
	ice.queue_free()
	await process_frame
