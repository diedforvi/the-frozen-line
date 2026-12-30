extends SceneTree
# Замена физической и упрощённой модели на всём маршруте туда и обратно.
# Время включает создание, присоединение к дереву, положение и setup().
# Построение поля льда и дополнительные службы путейцев измеряются отдельно.
const C=preload("res://core/catalog.gd")
const Car=preload("res://train/car.gd")
var checks:=0
var bad:=0
var consist:=Node3D.new()
var sample:=[[],[]]
var pool:=0

func _initialize():
	if DisplayServer.get_name()!="headless":
		root.unfocusable=true
		root.mouse_passthrough=true
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true)
	call_deferred("_test")

func _check(ok:bool,id:int,hint:String):
	checks+=1
	if not ok:
		bad+=1
		printerr("Не пройдено | № ",id+1," • ",hint)

func _test():
	root.add_child(consist)
	for turn in 2:
		for n in C.COUNT:
			var id:=n if turn==0 else C.COUNT-1-n
			var kind:=C.car(id)
			var open:=id%2==1
			var state:={"powered":id%3!=2,"switched":id%3==1,"secret":id%4==0,"open":open,"loot":id%3==1}
			var shell:=_create(id,kind,state,false)
			var shallow:=shell._coach.mesh
			var paint:=shell._enamel
			shell.hide()
			shell.queue_free()
			var entry:=_create(id,kind,state,true)
			entry.update_ramp(null)
			_check(entry._enamel==paint and entry._coach.mesh!=shallow,id,"смена геометрии с сохранением цвета")
			_check(entry._powered==state.powered and entry._switched==state.switched,id,"освещение и рычаг")
			_check(entry._step.visible==open and entry._open==open and entry._secret==state.secret,id,"двери")
			_check(entry._loot.visible!=state.loot and entry._bonus.visible==state.secret,id,"сохранённые находки")
			entry.hide()
			entry.queue_free()
			var far:=_create(id,kind,state,false)
			_check(far._coach.mesh==shallow and far._powered==state.powered,id,"возврат общей сетки")
			_check(far.get_child_count()==1 and far._car_meshes.size()==1,id,"дальний план без накладных деталей")
			far.queue_free()
			await process_frame
			_check(not is_instance_valid(shell) and not is_instance_valid(entry) and not is_instance_valid(far),id,"выгрузка к следующему кадру")
		if turn==0:pool=Car._boxes.size()
		else:_check(Car._boxes.size()==pool,0,"повторное использование форм")
	for k in 2:
		var times:Array=sample[k]
		times.sort()
		print("Ближний" if k else "Дальний"," план • ",times.size()," замеров • медиана / P95 / P99 / максимум %.3f / %.3f / %.3f / %.3f мс"%[
			times[times.size()>>1],times[floori(.95*times.size())],times[floori(.99*times.size())],times[-1]])
	print("Пул форм • ",pool," • ПЕРЕХОДЫ МЕЖДУ ПЛАНАМИ ",checks-bad,"/",checks)
	quit(1 if bad else 0)

func _create(id:int,kind:int,state:Dictionary,detail:bool)->Car:
	var start:=Time.get_ticks_usec()
	var car:=Car.new()
	consist.add_child(car)
	car.position.z=-C.STEP*id
	car.setup(id,kind,state,detail)
	sample[int(detail)].append((Time.get_ticks_usec()-start)*.001)
	return car
