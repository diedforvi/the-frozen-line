extends "res://tests/chapter_flow.gd"
## Наладочный маршрут. Кредит на покупку и срезы удалённого работника
## заданы здесь. Вождение, поле льда, меню, смена мест и загрузка штатные.
const W=Ch.Wire
const KIND:=3
var mass:=[]
var depot:=.0
var sampled:=false

func _paint():
	if sampled:RenderingServer.force_draw(false)

func _take_control(label:String,data=null):
	await frames(4)
	_paint()
	if not graphic:
		ui._action(label,data)
	else:
		var b:Array=_has(label,data)
		check(not b.is_empty(),"доступна кнопка "+label)
		if not b.is_empty():_click(b[0].get_center())
	await frames(5)

func _photo(label:String):
	if not graphic:return
	await frames(3)
	_paint()
	if not sampled:await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(folder+label+".png")==OK,"кадр "+label)
	screenshot_count+=1

func _cargo():
	var car:Dictionary=run.vehicle(KIND)
	check(not car.is_empty(),"транспорт на месте")
	for k in 6:
		check(absf(car.stock[k]-mass[k])<.0001 and absf(run.d.production[k]-mass[k])<.0001,"в кузове сорт "+str(k))
	check(absf(run.d.money-depot)<.001 and absf(S.weight(car.stock)-run.d.mined)<.0001,"касса и масса")

func _stock(i:int,p:Vector3,r:Vector3,cap:float):
	var field=scene.route.field_for_worker(i)
	var start:float=field.remaining_kg()
	var amount:float=scene.route.mine(i,p,r,cap,"bot")
	check(amount>.0001 and amount<=cap+.0001 and absf(field.remaining_kg()+amount-start)<.001,"срез "+str(i))
	var k:int=run.ice_kind(i)
	run.vehicle(KIND).stock[k]+=amount
	mass[k]+=amount
	_cargo()

func _store(stamp:String):
	var prev:Dictionary=run.d.chapter.duplicate(true)
	var riding:int=run.d.riding
	check(scene.save_game() and scene.begin(true),"загрузка "+stamp)
	check(run.d.chapter==prev and run.d.riding==riding,"без потери закладки "+stamp)
	_cargo()
	await frames(6)

func go():
	_setup("crew_"+str(root.size.y))
	sampled=graphic and "sampled" in args
	scene.prefs.opts.autosave=false
	scene.begin()
	await frames(12)
	run.d.money=C.VEHICLES[KIND][1]+C.TOOLS[1][1]
	check(run.equip(1),"скребок перед транспортом")
	scene.fleet.call_vehicle(KIND)
	var car:Dictionary=run.vehicle(KIND)
	if car.is_empty():
		check(false,"покупка рыси")
		await _end_run()
		return
	depot=run.d.money
	mass=S.empty()
	scene.player.warp(car.pos+Vector3.RIGHT*2.7,.0,-.08)
	scene.fleet.mount(KIND)
	await frames(4)
	check(run.d.riding==KIND and depot==.0,"выезд от первого вагона")
	Input.action_press("north")
	var got:=[]
	for n in 2550:
		await physics_frame
		var ix:=C.index_at(scene.player.position.z)
		if ix>33:break
		if ix>=4 and got.is_empty():
			_stock(W.FUSE,W.center(W.FUSE)+Vector3(0.,0.,-4.),Vector3.ONE*.45,11.)
			check(not run.d.chapter.trace.has(W.FUSE),"срез далеко от контакта")
			got.append(-1)
		for pair in [[8,W.FUSE],[12,W.LETTER],[15,W.PINE],[19,0]]:
			if ix<pair[0] or got.has(pair[1]):continue
			var i:int=pair[1]
			var p:=W.center(i) if i else Vector3(1.62,1.88,5.8)
			_stock(i,p,Vector3(2.77,.67,.64),1300.)
			if i:
				check(run.d.chapter.trace.get(i,false),"оттиск сохранён бригадой № %03d"%(i+1))
				scene.route.retire_worker(i)
			else:check(run.d.chapter.ribbon and run.d.chapter.helped,"лента перехвачена")
			got.append(i)
			check(not m.cinematic and run.d.riding==KIND and ui.page=="","за рулём остаётся игрок")
			if i==W.LETTER:await _photo("enroute")
	Input.action_release("north")
	await frames(62)
	var origin:=C.index_at(scene.player.position.z)
	check(origin>31 and run.d.best>=origin and got.size()==5,"проехал мимо трёх точек "+str(origin))
	check(not run.d.chapter.panel and not run.d.chapter.answer and Ch.target(run.d)==0,"камера не включилась")
	if bad:
		await _end_run()
		return
	var parked:Vector3=run.vehicle(KIND).pos
	print("Путь   ",parked,"   кг   ",mass,"   следы   ",run.d.chapter.trace)
	await _store("кабина")
	_key(KEY_J)
	await _photo("stop")
	await _take_control("case_travel")
	check(run.d.riding<0 and run.d.chapter.return_to==origin and scene.parked_for_case()==KIND,"сход к щитку")
	check(C.index_at(scene.player.position.z)==0 and run.vehicle(KIND).pos==parked,"машина не перемещена")
	await _store("пешком")
	# Само взаимодействие с щитком отработано в chapter_play.
	Ch.finish(run.d,"switch",false)
	check(Ch.target(run.d)==31 and not run.d.chapter.phone_help,"в конце линии нет готовой подсказки")
	_key(KEY_J)
	await _photo("case")
	await _take_control("case_air",-2)
	await _photo("evidence")
	await _take_control("case_air",-1)
	await _take_control("case_help",2)
	check(run.d.chapter.phone_hint==1 and not run.d.chapter.phone_help and ui.page=="casebook","вопрос без указателя")
	await _photo("question")
	await _take_control("case_answer",2)
	check(run.d.chapter.phone_hint==2 and run.d.chapter.phone_help and ui.page=="casebook","ответ по отдельному запросу")
	await _photo("answer")
	_key(KEY_ESCAPE)
	_key(KEY_J)
	await _take_control("case_travel")
	check(C.index_at(scene.player.position.z)==31 and scene.parked_for_case()==KIND,"пересадка сохраняет кабину")
	await _store("у ресторана")
	check(run.d.chapter.phone_help and Ch.Wire.branch(run.d.chapter),"помощь и запасная ветвь на месте")
	check("red" in run.d.chapter.radio or run.d.chapter.heard.has("red"),"можно узнать метку от машины")
	_key(KEY_J)
	await _photo("back")
	await _take_control("case_return")
	check(run.d.riding==KIND and run.d.chapter.return_to==-1 and scene.parked_for_case()<0,"обратно за руль")
	check(scene.player.position.distance_to(parked)<.01 and run.vehicle(KIND).pos==parked and is_zero_approx(scene.fleet.speed),"без рывка и потери места")
	_cargo()
	await _store("возвращение")
	await _photo("returned")
	# Проверяем также случай, когда технику перегнали до возвращения.
	_key(KEY_J)
	await _take_control("case_travel")
	_key(KEY_J)
	var current:=run.vehicle(KIND) as Dictionary
	current.pos.z+=60.
	check(scene.parked_for_case()==-1,"уехавшую машину не забираем")
	await _take_control("case_return")
	check(run.d.riding==-1 and C.index_at(scene.player.position.z)==origin,"обычная высадка у прежнего места")
	_cargo()
	# Допуск и последний контакт задаём только для сравнения карт.
	_key(KEY_M)
	await _photo("map_before")
	check(scene.beacon_vehicle().is_empty() and _has("return_vehicle").is_empty(),"до ответа маяк закрыт")
	_key(KEY_M)
	await frames(5)
	Ch.finish(run.d,"phone",false)
	run.d.chapter.receiver=1
	Ch.finish(run.d,"exchange",false)
	scene.route.release_head()
	check(run.d.chapter.exchange and not scene.beacon_vehicle().is_empty(),"маяк готов")
	scene.travel(0)
	await _store("маяк")
	var signal_position:Vector3=run.vehicle(KIND).pos
	_key(KEY_M)
	await _photo("map_after")
	await _take_control("return_vehicle")
	check(run.d.riding==KIND and scene.player.position.distance_to(signal_position)<.01,"маяк возвращает в машину")
	check(run.vehicle(KIND).pos==signal_position and scene.beacon_vehicle().is_empty(),"техника не перемещалась, во время движения второго вызова нет")
	_cargo()
	await _store("в машине по маяку")
	_key(KEY_M)
	await _take_control("move",0)
	check(run.d.riding==-1 and C.index_at(scene.player.position.z)==0,"после спуска другая поездка")
	await _store("второй визит")
	_key(KEY_M)
	await _take_control("return_vehicle")
	check(run.d.riding==KIND and scene.player.position.distance_to(signal_position)<.01,"второй вызов")
	_cargo()
	await _end_run()
