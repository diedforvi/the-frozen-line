extends SceneTree
## Тест геометрии выдвижения трапа. Сохранения и сцена пользователя не нужны.
const Ice = preload("res://ice/ice.gd")
const Field = preload("res://ice/field.gd")
const Intersection = preload("res://ice/intersection.gd")
const Ramp = preload("res://train/ramp.gd")
const C = preload("res://core/catalog.gd")
const Mining = preload("res://core/mining.gd")
const Session = preload("res://core/session.gd")
var errors := 0
var checks := 0

func _init() -> void:
	exercise.call_deferred()

func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		errors += 1
		if errors < 8:
			push_error(what)

func exercise() -> void:
	_exact_box()
	for i in [0,499]:
		await _car(i)
		_sweep(i)
	for i in [0,4,8,282,499]:
		_guided(i)
	print("Проверок ",checks,", ошибок ",errors)
	quit(1 if errors else 0)

func _exact_box() -> void:
	# У единственного занятого узла в пустом поле восемь вершин Surface
	# Nets задают аналитически известный куб со стороной в треть ячейки.
	var f := Field.new()
	f.setup(0,3.,{})
	var cell := Vector3i(48,4,65)
	f.values.fill(0.)
	f.values[cell.x+cell.y*f.stride_y+cell.z*f.stride_z] = 1.
	f.index_signs()
	var p := f.origin+Vector3(cell)*Field.STEP
	var d := Field.STEP/6.
	var cube := AABB(p-Vector3.ONE*d,Vector3.ONE*d*2.)
	var tiny := Vector3.ONE*.002
	check(Intersection.test(f,AABB(p-tiny,tiny*2.),Plane()),"Полное погружение")
	check(Intersection.test(f,AABB(p+Vector3.ONE*d,tiny),Plane()),"Касание угла")
	check(not Intersection.test(f,AABB(p+Vector3.ONE*d+Vector3.UP*.0005,tiny),Plane()),"Просвет за углом")
	check(Intersection.test(f,AABB(p+Vector3(d*.9,-.002,-.009),Vector3(.003,.004,.004)),Plane()),"Центр грани")
	check(Intersection.test(f,AABB(p+Vector3(d,d,-.009),Vector3(.003,.004,.004)),Plane()),"Касание ребра")
	var rng := RandomNumberGenerator.new()
	rng.seed = 692943
	for j in 3072:
		var low := p+Vector3(rng.randfn(),rng.randfn(),rng.randfn())*d*1.12
		var size := Vector3(rng.randf(),rng.randf(),rng.randf())*d*1.88
		var area := AABB(low,size)
		var clip := Plane(Vector3(rng.randfn(),rng.randfn(),rng.randfn()).normalized(),p+Vector3.UP*rng.randfn()*d)
		var overlap := area.intersection(cube)
		var expected := cube.intersects(area)
		if expected:
			var bottom := overlap.get_center()-clip.normal.sign()*overlap.size*.5
			if absf(clip.distance_to(bottom)) < .00015:
				continue
			expected = clip.distance_to(bottom) <= 0.
		elif cube.grow(.00015).intersects(area):
			continue
		var got := Intersection.test(f,area,clip)
		check(got == expected, "Ошибка пересечения %d %s %s %s %s" % [j,got,area,clip,cube])
		if got:
			var marker := PackedVector3Array([Vector3.INF])
			var located := Intersection.test(f,area,clip,marker)
			check(located and cube.grow(.0001).has_point(marker[0]),"Метка лежит на льду")
			check(area.grow(.0001).has_point(marker[0]) and clip.distance_to(marker[0])<=.0001,
				"Метка лежит на проверяемом объёме")

func _car(index: int) -> void:
	var ice := Ice.new()
	ice.position.z = -20.*index
	root.add_child(ice)
	var thickness := .35 if index == 0 else 3.
	ice.setup(index,0,thickness,{},true)
	var p := ice.position
	var area := AABB(p+Vector3(1.21,-.064,5.072),Vector3(2.013,1.022,1.456))
	var slope := Plane(Vector3(.92,1.706,0.).normalized(),p+Vector3(1.509,.92,5.8))
	var handle := p+Vector3(1.63,1.88,5.8)
	check(ice.intersects_box(area,slope),"Исходный лёд перекрывает трап")
	var contact := ice.contact_point()
	check(area.grow(.001).has_point(contact) and slope.distance_to(contact)<.001,"Мировая метка")
	ice.dig(handle,Vector3(.73,.41,.37),400.)
	check(not ice.has_ice(handle),"Ручка открыта")
	check(ice.intersects_box(area,slope),"Снятия льда с ручки недостаточно")
	ice.dig(p+Vector3(2.2,.43,5.8),Vector3(2.1,1.01,.57),1500.)
	check(ice.intersects_box(area,slope),"Узкий проход оставляет боковой зацеп")
	contact = ice.contact_point()
	check(area.grow(.001).has_point(contact) and slope.distance_to(contact)<.001,"Боковая метка")
	ice.dig(p+Vector3(2.2,.43,5.8),Vector3(2.1,1.18,1.42),1500.)
	check(not ice.intersects_box(area,slope),"Трап свободен после снятия углов")
	check(not ice.contact_point().is_finite(),"Сброс метки")
	var start := Time.get_ticks_usec()
	for j in 100:
		ice._clearances.clear()
		ice.intersects_box(area,slope)
	print("Проверка освобождённого трапа ",index," без кэша ",(Time.get_ticks_usec()-start)*.00001," мс")
	var restored := Ice.new()
	restored.position = p
	restored.setup_robot(index,0,thickness,ice.get_state())
	check(not restored.intersects_box(area,slope),"После загрузки трап остаётся свободным")
	restored.free()
	ice.queue_free()
	await process_frame

func _sweep(index: int) -> void:
	var ice := Ice.new()
	ice.position.z = -20.*index
	var origin := ice.position
	ice.setup_robot(index,0,.35 if index == 0 else 3.,{})
	var labels := PackedStringArray()
	for i in 12:
		if i > 0:
			ice.dig(origin+Vector3(1.71,.12,5.8),Vector3(1.38+.14*i,.837+.07*i,.75+.055*i),3000.)
		var before := Time.get_ticks_usec()
		var hit := false
		for j in 10:
			ice._clearances.clear()
			hit = Ramp.intersects(ice,origin)
		var elapsed := (Time.get_ticks_usec()-before)*.0001
		if hit:
			var contact := ice.contact_point()
			check(contact.is_finite(),"Нет точки зацепа")
		labels.append("%s:%d:%.3f" % ["заперт" if hit else "свободен",ice._clearances.size(),elapsed])
		var cached := Time.get_ticks_usec()
		for j in 100:
			Ramp.intersects(ice,origin)
		if ice._clearances.size() > 5:
			print("Кэш ",(Time.get_ticks_usec()-cached)*.00001," мс")
	print("Трап ",index," ",labels)
	ice.free()

func _guided(index: int) -> void:
	var mining := Mining.new(Session.new())
	var counts := []
	for id in [1,0]:
		var radius := mining.head(id,C.sort_id(index),false)
		var ice := Ice.new()
		ice.position.z = -20.*index
		ice.setup_robot(index,C.sort_id(index),C.thickness(index),{})
		var steps := 0
		while steps<320:
			var part := Ramp.first_hit(ice,ice.position)
			if part<0:
				break
			var p := Ramp.obstacle(ice,ice.position,part)
			check(p.is_finite() and p!=Vector3.ZERO,"Нет точки приложения инструмента")
			var axis := Vector3.LEFT if id==1 else p-(ice.position+Vector3(3.21,1.66,5.8))
			var kg := ice.dig(p,radius,52.,axis)
			check(kg>.00001,"Нельзя снять остаток в %s" % p)
			if kg<=.00001:
				break
			steps += 1
		counts.append(steps)
		check(not Ramp.intersects(ice,ice.position),"Проход остался заперт")
		ice.free()
	print("Вагон ",index+1,", ударов по кромке скребком и лопаткой ",counts)
