extends SceneTree
## Серия ударов быстрее игровых пауз. Проверяем, что очередь успевает
## закрыться, а сохранённое поле и физика сохраняют все выемки.
const Ice = preload("res://ice/ice.gd")
const Surface = preload("res://ice/surface.gd")
var errors := 0

func _init() -> void:
	exercise.call_deferred()

func exercise() -> void:
	for mode in 3:
		await _series(mode)
	print("Ошибок ",errors)
	quit(1 if errors else 0)

func check(ok: bool, message: String) -> void:
	if not ok:
		errors += 1
		push_error(message)

func _series(mode: int) -> void:
	var samples := PackedFloat64Array()
	var peak_pending := 0
	var peak_staged := 0
	var total := 0.
	var misses := 0
	var ice := Ice.new()
	root.add_child(ice)
	ice.setup(282,2,3.,{},true)
	var first := ice.remaining_kg()
	var radius: Vector3 = [Vector3(.31,.30,.30),Vector3(1.3,1.,1.02),Vector3(7.5,6.6,5.9)*1.26][mode]
	var count: int = [120,72,8][mode]
	for step in count:
		if ice.is_clear():
			break
		var point := Vector3(6.674,.37+((step*7)%29)*.138, -9.29+((step*31)%89)*.207)
		var cap := 1900.
		if mode < 2:
			while point.x>1.46 and not ice.has_ice(point):
				point.x -= .05
			if point.x<1.46:
				point = ice.next_target()
			else:
				point.x += .03
		else:
			point = ice.next_target()
			point = point.lerp(Vector3(0.,2.34,point.z),.39)
			cap = 225000. if step%2==0 else 5400.
		var begin := Time.get_ticks_usec()
		var amount := ice.dig(point,radius,cap)
		var ms := (Time.get_ticks_usec()-begin)*.001
		if mode==2 and OS.get_cmdline_user_args().has("verbose"):
			print("  Операция %d, лимит %.0f кг, снято %.1f кг, %.2f мс" % [step,cap,amount,ms])
		samples.append(ms)
		misses += 1 if amount<=0. else 0
		total += amount
		peak_pending = maxi(peak_pending,ice._pending.size())
		peak_staged = maxi(peak_staged,ice._staged.size())
		check(amount>=0. and amount<=cap,"Лимит удара")
		await process_frame
	var tail := 0
	while ice.is_rebuilding() and tail<300:
		await process_frame
		tail += 1
	check(tail<300 and ice._pending.is_empty() and ice._staged.is_empty(),"Очередь не закрылась")
	check(ice.is_clear() or absf(first-total-ice.remaining_kg())<.001,"Потерянная масса")
	if not ice.is_clear():
		var field := ice._field
		var grid := (field.dimensions - Vector3i.ONE*2)/ice._span + Vector3i.ONE
		for z in grid.z:
			for y in grid.y:
				for x in grid.x:
					var block := Vector3i(x,y,z)
					var arrays := Surface.extract(field,block,ice._span)
					var body: StaticBody3D = ice._chunks.get(block)
					check((body == null)==arrays.is_empty(),"Пропущен блок")
					if body != null and not arrays.is_empty():
						var mesh: ArrayMesh = body.get_child(0).mesh
						var gpu := mesh.surface_get_arrays(0)
						check(gpu[Mesh.ARRAY_VERTEX] == arrays[Mesh.ARRAY_VERTEX],"Устаревшая вершина")
						check(gpu[Mesh.ARRAY_INDEX] == arrays[Mesh.ARRAY_INDEX],"Устаревшая грань")
						check(body.visible and body.collision_layer==2,"Невидимая коллизия")
	else:
		check(ice._chunks.is_empty() and ice._proxy==null,"Осталась пустая оболочка")
	samples.sort()
	var n := samples.size()
	print("Полуоси %s · ударов %d, промахов %d, масса %.2f кг · p50 %.2f, p95 %.2f, пик %.2f мс" %
		[radius,n,misses,total,samples[n/2],samples[floori(.95*n)],samples[n-1]])
	print("  Пиковые очереди ",peak_pending," / ",peak_staged,", после серии потребовалось кадров ",tail)
	ice.queue_free()
	await process_frame
