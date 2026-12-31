extends "res://tests/field_lanes.gd"
## Скорость наведения, избирательность, старые режимы и парный излучатель.
const Scan=preload("res://core/soundings.gd")
const Orders=preload("res://core/work_orders.gd")

func _coords(ice,point:Vector3) -> Vector3i:
	return Vector3i(((point-ice.global_position-ice._field.origin)*Density.INVERSE).round())

func _nearest_plain(field:Density,low:Vector3i,high:Vector3i,wish:Vector3) -> float:
	var best:=INF
	for z in range(low.z,high.z+1):
		for y in range(low.y,high.y+1):
			var row:int=z*field.stride_z+y*field.stride_y
			for x in range(low.x,high.x+1):
				if field.values[row+x]<.5:continue
				best=minf(best,wish.distance_squared_to(Vector3(x,y,z)))
	if not is_finite(best):
		for c:Vector3i in field.loose.values():
			if c==c.clamp(low,high):best=minf(best,wish.distance_squared_to(Vector3(c)))
	return best

func _boxes(ice) -> void:
	var field:Density=ice._field
	var rng:=RandomNumberGenerator.new()
	rng.seed=500231
	var valid:=0
	var dims:=field.dimensions-Vector3i.ONE*2
	var base:Vector3=ice.global_position+field.origin
	for n in 158:
		var low:=Vector3i(rng.randi_range(1,dims.x-5),rng.randi_range(1,dims.y-2),rng.randi_range(1,dims.z-2))
		var delta:=Vector3i(rng.randi_range(1,27),rng.randi_range(1,9),rng.randi_range(1,13))
		var high:Vector3i=(low+delta).min(dims)
		var wish:=low+Vector3i(rng.randi_range(-11,34),rng.randi_range(-9,27),rng.randi_range(-6,13))
		var weight:=_nearest_plain(field,low,high,Vector3(wish))
		var found:=Scan._nearest(field,ice.global_position,base+Vector3(wish)*Density.STEP,base+Vector3(low)*Density.STEP,base+Vector3(high)*Density.STEP)
		_ok(found.is_finite()==is_finite(weight),"занятость объёма")
		if not found.is_finite():continue
		valid+=1
		var cell:=_coords(ice,found)
		_ok(cell.clamp(low,high)==cell,"цель внутри заданной области")
		_ok(cell.distance_squared_to(wish)==int(weight),"расстояние как при полном переборе")
	print("  Поиск · 158 областей, из них ",valid," непустых · ",field.dimensions)

func _stats(label:String,list:PackedFloat64Array) -> void:
	list.sort()
	if list.is_empty():return
	print("  Время · %s · %d замеров · медиана %.4f мс, 95-й %.4f мс, 99-й %.4f мс, макс. %.4f мс"%[label,list.size(),list[list.size()/2],list[floori((list.size()-1)*.95)],list[floori((list.size()-1)*.99)],list[-1]])

func _bench(label:String) -> void:
	var p=game.player
	var probe:Dictionary=p.contact(p.probe)
	var calc=p.miner._technique
	var head:Vector3=-p.camera.global_basis.z
	var target:Dictionary=calc.plan(probe,head)
	if not _ok(not target.is_empty(),"контрольный прицел"):return
	var timings:=PackedFloat64Array()
	var before:=_account()
	var ice=game.route.fields[idx]
	var grid:Density=ice._field
	for point:Vector3 in target.sites:
		var cell:=_coords(ice,point)
		var offset:=cell.z*grid.stride_z+cell.y*grid.stride_y+cell.x
		_ok(grid.values[offset]>.0,"под меткой действительно есть лёд")
		_ok(point.is_equal_approx(ice.global_position+grid.origin+Vector3(cell)*Density.STEP),"метка у действительного узла поля")
	for i in 270:
		var time:=Time.get_ticks_usec()
		var result:Dictionary=calc.plan(probe,head)
		timings.append((Time.get_ticks_usec()-time)*.001)
		if result!=target:
			_ok(false,"стабильность прицела")
			break
	_stats("прогноз "+label,timings)
	_check_restored(before,_account())

func _physics(label:String,frames:=360) -> void:
	if view and "frames" in flags:frames=94
	var list:=PackedFloat64Array()
	for i in frames:
		var time:=Time.get_ticks_usec()
		await physics_frame
		list.append((Time.get_ticks_usec()-time)*.001)
	_stats("такт "+label,list)

func _both(id:int,alt:bool) -> void:
	var title:="Прежние %d %s"%[id,"ПКМ" if alt else "ЛКМ"]
	group=title
	await _tool(id)
	var z:float=-20.*idx
	await _place(Vector3(5.77,.2,z),Vector3(1.6,2.52,z))
	_ok(game.player.miner.preview().is_empty(),"прежний прицел на льду")
	_snapshot("classic")
	if not await _reload("classic",true):return
	var a:=await _swing(alt)
	var first:=_account()
	if not await _reload("classic"):return
	var b:=await _swing(alt)
	_check_restored(first,_account())
	_ok(a.mass>.0 and absf(a.mass-b.mass)<.0001,"идентичная масса")
	_ok(absf(a.time-b.time)<.0001 and absf(a.delay-b.delay)<.0001,"идентичное время")
	_ok(a.act.is_empty() and b.act.is_empty(),"сохранён прежний удар")
	print("  ",title," · %.6f кг = %.6f кг · %.3f с = %.3f с"%[a.mass,b.mass,a.time,b.time])

func _permit() -> void:
	var n:=Orders.order(257)
	# Отдельный стенд готового заказа с обычной покупкой из остатка кассы.
	# Условия выдачи заказа и прохождение квеста здесь не проверяются.
	_ok(run.prototype("sonar"),"покупка боковых излучателей")
	_ok(run.invest("field_aim"),"покупка указателя")
	run.d.orders[n]={"finished":true,"owned":false}
	var amount:float=run.d.money
	_ok(Orders.install(run,n),"покупка разрешения")
	_ok(absf(amount-run.d.money-Orders.TASKS[n].price)<.0001,"стоимость разрешения")
	await _frames(294 if view else 12)

func _angles() -> void:
	if not await _roof(108):return
	group="Дальность и направление"
	var p=game.player
	var technique=p.miner._technique
	var plan:Dictionary=p.miner.preview()
	var dist:float=plan.range
	var frame:Dictionary=_account()
	_boxes(game.route.fields[idx])
	_bench("одна полоса")
	await _physics("крыша")
	await _aim(.045,-.498)
	await _frames(9)
	_view("Короткая полоса")
	_ok(not p.miner.preview().is_empty() and p.miner.preview().range<dist,"управление дальностью")
	await _aim(.0,-1.47)
	await _frames(10)
	_ok(p.miner.preview().is_empty(),"под ногами прежняя шапка")
	await _aim(1.316,-.627)
	await _frames(10)
	_ok(p.miner.preview().is_empty(),"поперёк крыши прежняя шапка")
	await _aim(.045,-.212)
	await _frames(11)
	_ok(p.miner.preview().get("mode")=="rotor","выход на продольную линию")
	_check_restored(frame,_account())
	await _permit()
	_view("Две линии")
	_bench("две полосы")
	var pair:Dictionary=p.miner.preview()
	_ok(pair.sites.size()==2*plan.sites.size(),"добавлена встречная линия")
	_ok(p.miner.blade(p.probe,-p.camera.global_basis.z,false).is_empty(),"в покое одна разметка")
	_ok(p.miner.blade(p.probe,-p.camera.global_basis.z,true).is_empty(),"нет конфликтующего эллипса на полосе")
	var a:=_account()
	var act:=await _swing(true,"mirror")
	_ok(act.act.get("mode")=="rotor" and act.act.sites.size()>plan.sites.size(),"реальная вторая линия")
	await _settle(4)
	_weigh(a,_account(),run.ice_kind(idx),act.mass,true)
	_boxes(game.route.fields[idx])
	var reader=technique.trace
	_ok(reader.pouring(),"видимый выброс")
	await _physics("полёт и затухание",180)
	_ok(not reader.pouring() and reader._chips.visible_instance_count==0,"полёт завершён")
	# Заказ на два борта распознаётся и после восстановления слота.
	_snapshot("mirrored")
	if not await _reload("mirrored"):return
	_ok(run.d.permits.echo and run.enabled("field_aim"),"модули после загрузки")
	if not await _roof(108):return
	_ok(run.invest("field_aim"),"указатель для ЛКМ")
	await _frames(8)
	p=game.player
	_press("primary")
	await _frames(4)
	_ok(not p.optics.blade.is_empty(),"разметка ЛКМ возвращается с замахом")
	_ok(p.miner._technique.trace._aim.is_empty(),"одна разметка при ЛКМ")
	await _frames(52)
	_mass()

func _acoustic() -> void:
	if not await _prep_side(108):return
	group="Звукопровод"
	var p=game.player
	var z:float=-20.*idx
	await _place(Vector3(.0,1.21,z-.5),Vector3(-1.415,1.67,z+.4))
	var normal:Dictionary=p.miner.preview()
	_ok(normal.inside and normal.side<.0 and not normal.roof,"из салона к левому борту")
	_bench("из салона")
	await _physics("салон")
	var tested:=false
	for pane in L.windows(C.car(idx)):
		var toward:=Vector3(-1.421,2.643,z+pane[0])
		if absf(pane[0])>3.:continue
		await _face(toward)
		await _frames(10)
		var probe:Dictionary=p.probe
		if probe.is_empty() or probe.collider.get_parent()!=game.route.cars[idx]:continue
		if absf(probe.position.y-toward.y)>.073:continue
		tested=true
		_view("Стекло")
		_ok(p.miner.preview().is_empty(),"окно не проводит")
		break
	_ok(tested,"состоялся тест окна")
	await _face(Vector3(-.25,4.05,z-.31))
	await _frames(10)
	_view("Вверх")
	_snap("ceiling_a")
	_ok(p.miner.preview().get("roof",false),"обработка крыши из салона")
	for point:Vector3 in p.miner.preview().get("sites",[]):_ok(point.y>=3.44,"при работе по потолку не выбран низ")
	await _face(Vector3(-1.41,1.67,z+.4))
	await _frames(12)
	await _permit()
	_view("Встречная волна")
	_ok(p.miner.preview().get("sites",[]).size()>normal.sites.size(),"отражение добавляет реальную точку")
	_bench("акустика с отражением")
	var act:=await _swing(true,"double_echo")
	_ok(act.act.get("mode")=="echo" and act.act.sites.size()>normal.sites.size(),"сняты обе стороны")
	_mass()

func _classic() -> void:
	for i:int in [8,9]:
		for alt:bool in [false,true]:
			if not await _begin():return
			idx=108
			await _both(i,alt)

func _start() -> void:
	if not _boot():return
	if flags.is_empty():flags=PackedStringArray(["angles","acoustic","classic"])
	if "angles" in flags:await _angles()
	if "acoustic" in flags:await _acoustic()
	if "classic" in flags:await _classic()
	print("Измерения · проверок ",checks," · кадров ",snaps," · ошибок ",failures)
	game.queue_free()
	await process_frame
	await process_frame
	quit(0 if failures==0 else 2)
