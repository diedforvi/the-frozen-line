extends SceneTree
## Изолированный профиль без загрузки и записи игры. Для реального шага
## запускайте с --headless --max-fps 60. Единица всех замеров в логе — мс.
const Ice = preload("res://ice/ice.gd")
const Catalog = preload("res://core/catalog.gd")
const Route = preload("res://world/route.gd")
const Session = preload("res://core/session.gd")
var errors := 0

func _init() -> void:
	exercise.call_deferred()

func exercise() -> void:
	var start_objects := Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
	var start_resources := Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)
	var args := OS.get_cmdline_user_args()
	if not args.has("route"):
		for depth: float in [.4,1.8,3.]:
			await _stage(depth)
		await _abort()
	if not args.has("stage"):
		await _ride()
	await process_frame
	await process_frame
	print("Остаток узлов ",Performance.get_monitor(Performance.OBJECT_NODE_COUNT)-start_objects,
		", ресурсов ",Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)-start_resources)
	print("Ошибок ",errors)
	quit(1 if errors else 0)

func _check(ok: bool, message: String) -> void:
	if not ok:
		errors += 1
		push_error(message)

func _stamp() -> int:
	return Time.get_ticks_usec()

func _ms(start: int) -> float:
	return (_stamp()-start)*.001

func _stage(depth: float) -> void:
	var ice := Ice.new()
	root.add_child(ice)
	var start := _stamp()
	ice.setup(282,2,depth,{},true)
	var cold := _ms(start)
	var n := ice._chunks.size()
	start = _stamp()
	ice.demote()
	var demote := _ms(start)
	await process_frame
	var far := 0.
	for j in 10:
		var other := Ice.new()
		root.add_child(other)
		start = _stamp()
		other.setup(307+j,2,depth,{},false)
		far += _ms(start)
		other.queue_free()
	await process_frame
	print("Глубина %.2f. Блоков %d. Холодная сборка %.3f, дальняя %.3f, выгрузка %.3f" % [depth,n,cold,far*.1,demote])
	ice.free()
	ice = Ice.new()
	root.add_child(ice)
	ice.setup(282,2,depth,{},false)
	for j in 2:
		var begin := _stamp()
		ice.prewarm()
		var launch := _ms(begin)
		ice.set_process(false)
		var ready := 0.
		var frames := 0
		var total := 0.
		var worst := 0.
		while not ice.is_warm():
			start = _stamp()
			ice._process(.016667)
			if ice._field != null and ready == 0.:
				ready = _ms(begin)
			var part := _ms(start)
			total += part
			worst = maxf(worst,part)
			frames += 1
			await process_frame
		var elapsed := _ms(begin)
		start = _stamp()
		ice.promote()
		var promoted := _ms(start)
		_check(ice._detailed and ice._chunks.size()>0,"После загрузки нет блоков")
		for body in ice._chunks.values():
			_check(body.visible and body.collision_layer==2,"После загрузки нет коллизии")
		if j == 0:
			ice.dig(Vector3(1.717+depth,1.437,5.194),Vector3(1.6,1.32,1.1),1100.)
			ice.flush_mesh()
		start = _stamp()
		var saved := ice.get_state()
		var snapshot := _ms(start)
		start = _stamp()
		ice.demote()
		demote = _ms(start)
		_check(ice.get_state() == saved and ice._chunks.is_empty(),"Выгрузка не соответствует состоянию")
		print("  %s %.3f, поток %.2f, применение %.2f / %d кадров / максимум %.3f. До готовности %.2f" % [
			"Подготовка" if j==0 else "Возврат",launch,ready,total,frames,worst,elapsed])
		print("  Активация %.3f, снимок %.3f, выгрузка %.3f" % [promoted,snapshot,demote])
		await process_frame
		await process_frame
	ice.queue_free()
	await process_frame

func _abort() -> void:
	var cold := PackedFloat64Array()
	var patch := PackedFloat64Array()
	for i in 6:
		var ice := Ice.new()
		root.add_child(ice)
		ice.setup(300+i,2,3.,{},false)
		ice.prewarm()
		if i>0:
			await process_frame
		var start := _stamp()
		ice.free()
		cold.append(_ms(start))
		ice = Ice.new()
		root.add_child(ice)
		ice.setup(299+i,2,3.,{},true)
		ice.dig(Vector3(1.11,2.,5.),Vector3(5.,4.,4.),7000.)
		ice.get_state()
		start = _stamp()
		ice.demote()
		patch.append(_ms(start))
		ice.queue_free()
		await process_frame
	print("Отмена загрузки ",cold)
	print("Выгрузка во время выемки ",patch)

func _ride() -> void:
	var route := Route.new()
	root.add_child(route)
	var session := Session.new()
	route.setup(session)
	route.settings(1,false)
	var abrupt := OS.get_cmdline_user_args().has("abrupt")
	for pos: Vector2i in [Vector2i(273,283),Vector2i(490,499),Vector2i(499,494)]:
		var begin := _stamp()
		var point := Vector3(7.92,1.8,-20.*pos.x)
		route.sync(point,.016667,true)
		var setup := _ms(begin)
		var top := 26.1 if pos.y==499 else 47.85
		var speed := top if abrupt else 0.
		var active := PackedFloat64Array()
		var streamed := PackedFloat64Array()
		var peaks: Array[String] = []
		var max_chunks := 0
		var live_sum := 0
		var parked := 0
		var max_ms := 0.
		var frame := 0
		var last := Time.get_ticks_usec()
		var late := 0
		while absf(point.z+20.*pos.y) > .001:
			var now := _stamp()
			var delta := clampf((now-last)*.000001,.001,.1)
			last = now
			speed = move_toward(speed,top,16.*delta)
			point.z = move_toward(point.z,-20.*pos.y,delta*speed)
			var before := route.detailed.size()
			begin = _stamp()
			route.sync(point,delta)
			var ms := _ms(begin)
			active.append(ms)
			if ms>4. and peaks.size()<12:
				peaks.append("%d:%.2f(%d>%d)" % [route.current,ms,before,route.detailed.size()])
			max_ms = maxf(max_ms,ms)
			if not route.detailed.has(Catalog.index_at(point.z)):
				late += 1
			var chunks := 0
			var ready := 0
			var count := 0
			for i in route.fields:
				var ice: Ice = route.fields[i]
				count += 1 if ice._field != null else 0
				chunks += ice._chunks.size()
				if not ice._detailed and absi(i-route.current)>3:
					ready += ice._chunks.size()
			max_chunks = maxi(max_chunks,chunks)
			live_sum = maxi(live_sum,count)
			parked = maxi(parked,ready)
			frame += 1
			var current_frame := Engine.get_process_frames()
			await process_frame
			var spent := Ice._spent_usec*.001 if Ice._budget_frame==current_frame else 0.
			streamed.append(ms+spent)
		active.sort()
		streamed.sort()
		print("Проезд %s, %.1f м/с, запуск %.2f, %d кадров. sync p95 %.2f, p99 %.2f, максимум %.2f" %
			[pos,speed,setup,frame,active[floori(.95*frame)],active[floori(.99*frame)],max_ms])
		print("  Пиковые кадры ",peaks,". Блоков ",max_chunks,", готово полей ",live_sum,", неиспользуемых блоков ",parked,", опозданий ",late)
		print("  С учётом сеток p95 %.2f, p99 %.2f, максимум %.2f" %
			[streamed[floori(.95*frame)],streamed[floori(.99*frame)],streamed[frame-1]])
		_check(late==0,"Задержка активации")
		_check(parked==0,"Подготовленные сетки остались за границей предварительной загрузки")
	route.queue_free()
	await process_frame
