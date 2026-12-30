extends SceneTree
## Изолированный тест баллистики у снега и обшивки. Ручное продвижение
## имитирует плотную серию ударов, сохраняя один и тот же шаг физики.
const Burst = preload("res://ice/shards.gd")
const Ice = preload("res://ice/ice.gd")
const G = preload("res://world/geometry.gd")
var area := Node3D.new()
var checks := 0
var errors := 0
var rebounds := 0
var landings := 0

func _init() -> void:
	exercise.call_deferred()

func check(ok: bool,reason: String) -> void:
	checks+=1
	if not ok:
		errors+=1
		if errors<=8:
			push_error(reason)

func exercise() -> void:
	seed(417670)
	root.add_child(area)
	area.position.z = -9980.
	G.collider(area,Vector3(0.,-.25,0.),Vector3(20.,.5,20.))
	G.collider(area,Vector3(1.37,2.,0.),Vector3(.34,4.,20.))
	await physics_frame
	var ice := Ice.new()
	area.add_child(ice)
	ice.setup(499,5,1.33,{},true)
	var p := ice.global_position+Vector3(3.1,1.67,-4.)
	var mass := ice.remaining_kg()
	var count := ice.get_child_count()
	ice.shards(p,Vector3.RIGHT,0.)
	check(count==ice.get_child_count(),"Пустой удар породил осколки")
	ice.shards(p,Vector3.RIGHT,5.27)
	check(count+1==ice.get_child_count(),"Нет осколков после удара")
	check(mass==ice.remaining_kg() and ice.get_state().get("progress",.0)==.0,"Визуальная крошка изменила массу")
	ice.free()
	await physics_frame
	for dt: float in [1./60.,1./30.,1./20.]:
		await _impacts(dt)
	var robot := Ice.new()
	area.add_child(robot)
	robot.setup_robot(499,5,1.33,{})
	robot.shards(p,Vector3.UP,260.)
	check(robot.get_child_count()==0,"У удалённого робота появились частицы")
	area.queue_free()
	await process_frame
	await process_frame
	check(rebounds>0 and landings>0,"Нет физического отскока")
	print("Отскоков от стенки ",rebounds,", от земли ",landings,", проверок ",checks,", ошибок ",errors)
	quit(1 if errors else 0)

func _impacts(dt: float) -> void:
	var active: Array[Burst] = []
	var watch := []
	var costs := PackedFloat32Array()
	var peak := 0
	var max_pieces := 0
	var sequence := 0
	for frame in ceili(3.41/dt):
		var time := frame*dt
		if time>=(sequence*.16) and sequence<12:
			var burst := Burst.new()
			burst.position = Vector3(0.,1.61,.0)
			area.add_child(burst)
			burst.set_physics_process(false)
			var n := Vector3.RIGHT if sequence%4 else Vector3(1.,.32,-.25).normalized()
			if sequence==5:
				n=Vector3.UP
			burst.launch(n,.312 if sequence%5==0 else 132.,Ice.COLORS[sequence%6])
			var amount := burst.positions.size()
			check(amount>=14 and amount<=33,"Некорректное число осколков")
			check(burst.multimesh.mesh.get_faces().size()==72,"Форма осколка")
			check(burst.multimesh.instance_count==amount,"Число записей не совпало")
			check(burst.powder.multimesh.instance_count==8,"Число облачков")
			active.append(burst)
			watch.append(weakref(burst))
			sequence+=1
		var pieces := 0
		var total := 0
		peak=maxi(peak,active.size())
		for j in range(active.size()-1,-1,-1):
			var burst := active[j]
			var before := burst.speeds.duplicate()
			var tick := Time.get_ticks_usec()
			burst._physics_process(dt)
			total += Time.get_ticks_usec()-tick
			if burst.is_queued_for_deletion():
				active.remove_at(j)
				continue
			if burst.elapsed>=Burst.MIST_LIFE:
				check(burst.powder==null,"Пыль пережила удар")
			for i in burst.positions.size():
				var p := burst.positions[i]+burst.position
				var v := burst.speeds[i]
				if burst.elapsed>=burst.lives[i]:
					continue
				pieces+=1
				check(v.is_finite() and p.is_finite(),"Некорректная траектория")
				check(p.y>=-.002 and p.x<1.202,"Фрагмент прошёл сквозь препятствие")
				if before[i].x>.01 and v.x<-.001 and p.x>1.14:
					rebounds+=1
				if before[i].y<-.01 and v.y>.001 and p.y<.066:
					landings+=1
		if active.size()>=4:
			costs.append(total*.001)
		max_pieces=maxi(max_pieces,pieces)
		if frame%18==0:
			await physics_frame
	await process_frame
	await process_frame
	for item: WeakRef in watch:
		check(item.get_ref()==null,"Узел завершившегося эффекта не освобождён")
	check(active.is_empty(),"Взвесь не рассеялась")
	costs.sort()
	print("%d Гц, пик групп %d, осколков %d, CPU p50 %.3f, p95 %.3f, пик %.3f мс" % [
		roundi(1./dt),peak,max_pieces,costs[costs.size()/2],costs[floori(.95*costs.size())],costs[-1]])
