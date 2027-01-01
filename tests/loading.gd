extends "res://tests/station_trip.gd"
## Стенд готовой воды и нового груза. Контроль с реальными ударами с нуля
## выполняет link_run. Здесь подобраны две партии из пользовательского отчёта.
const Drop=preload("res://core/unload.gd")
const Arm=preload("res://core/service_line.gd")
const EPSILON=.00001

func _key(k:int)->void:
	var e:=InputEventKey.new()
	e.physical_keycode=k as Key
	e.keycode=k as Key
	e.pressed=true
	scene._input(e)
	e.pressed=false
	scene._input(e)

func _band()->String:
	var offer:=Drop.resolve(scene)
	return scene.ui.shipping_text(offer,S.weight(session.d.bag),session.value("bag"),scene.prompt(offer),true)

func _check_bins()->void:
	for k in 6:
		var net:float=session.d.bag[k]+session.d.processed[k]
		for s in session.d.stations+session.d.vehicles:net+=s.stock[k]
		expect(absf(session.d.production[k]-net)<EPSILON,"баланс сорта "+str(k))
	expect(absf(session.d.melted-session.d.sold-smelter.water)<EPSILON,"одна продажа на литр")
	expect(absf(session.d.money+smelter.bill-session.d.melted)<EPSILON,"плавка по прежней цене")

func go()->void:
	graphical=DisplayServer.get_name()!="headless"
	profile="loading_"+(str(root.size.y) if graphical else "logic")
	folder="res://.cache/"+profile+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	scene=load("res://main.tscn").instantiate()
	scene.test_mode=true
	root.add_child(scene)
	scene.set_process_input(false)
	scene.prefs.defaults()
	scene.prefs.save_path="user://"+profile+".cfg"
	scene.run.save_path="user://"+profile+".sav"
	scene.begin(false)
	session=scene.run
	player=scene.player
	smelter=session.d.stations[0]
	started=Time.get_ticks_msec()
	await _advance(20)
	await receive()
	if failed=="":await boilers()
	_release()
	print("Разгрузка ",tests," проверок, ",saved_count," загрузок, ",failed)
	if failed!="":quit(2)
	else:scene._exit_clean()

func receive()->void:
	var d:Dictionary=session.d
	var dist:float=player.position.distance_to(smelter.pos)
	expect(dist>3.2 and dist<5. and Drop.resolve(scene).type=="station","переходная зона у первой двери")
	d.hits=8
	scene.open_menu("tools")
	S.Wish.toggle(session,"tools",1)
	expect(scene.ui.notes.any(func(n):return n.tone=="pin"),"цель подтверждена в депо")
	scene.close_menu()
	expect(not scene.ui.notes.any(func(n):return n.tone=="pin") and d.wish.get("key")==1,"после закрытия остаётся закреплённая цена без повтора")
	d.bag[0]=34.
	d.production[0]=34.
	d.mined=34.
	expect(scene.prompt().begins_with("R") and not scene.prompt().contains("Отнесите"),"актуальная сдача")
	await mark("before")
	_key(KEY_R)
	expect(S.weight(d.bag)==0. and d.money==0. and d.trips==1,"34 кг ещё не деньги")
	expect(not (scene.prompt()+_band()).contains("полон") and _band().contains("Принято"),"предупреждение снято")
	await mark("after")
	while S.weight(smelter.stock)>.00001 and failed=="" and d.elapsed<60.:await _advance(1)
	expect(absf(smelter.bill-34.)<EPSILON,"предыдущая вода готова")
	d.bag[0]=12.6
	d.production[0]+=12.6
	d.mined+=12.6
	scene.prefs.assign("transfer",KEY_U)
	await checkpoint("old_batch")
	d=session.d
	expect((_band()+scene.prompt()).contains("U") and Drop.resolve(scene).type=="station","переназначенная клавиша у двери")
	_key(KEY_R)
	expect(d.trips==1 and d.money==0.,"старое назначение снято")
	_key(KEY_U)
	expect(S.weight(d.bag)==0. and d.trips==2 and absf(d.money-34.)<EPSILON and absf(S.weight(smelter.stock)-12.6)<EPSILON,"принято 12,6 кг и продано 34 л")
	if not expect(scene.ui.cash_rows.size()==1,"одна строка выручки"):return
	var payment:Dictionary=scene.ui.cash_rows[0]
	expect(scene.ui._cash_title(payment)=="Продано 34 л воды" and payment.entry.litres>33.999 and payment.entry.label=="Продажа воды","отдельная подпись предыдущей партии")
	expect(_band().contains("Принято") and _band().contains("12,6 кг льда") and _band().contains("В плавке"),"сданный лёд и текущий остаток")
	for n in scene.ui.notes:expect(not n.text.contains("Рюкзак полон") and not n.text.contains("Отнесите"),"нет старого сообщения")
	await _advance(4)
	await mark("combined")
	if graphical:expect(scene.ui.info_shift>38.,"цель покупки и приём без наложения")
	var virtual:={"type":"wire","dst":smelter,"via":65}
	var word:String=scene.ui.shipping_text(virtual,13.86,84.,"E   Перевести рукав к № 100",true)
	expect(word.begins_with("U") and word.contains("066"),"сдача у привода видна даже поверх старой квитанции")
	scene.ui.leave_receiver()
	expect(scene.ui.recent_goods.is_empty() and scene.ui.goods_life==0. and scene.ui.cash_rows.has(payment),"при смене участка последняя выплата остаётся у счёта")
	_check_bins()
	var before:Dictionary=d.duplicate(true)
	_press("pack")
	await _advance(70)
	expect(d.elapsed==before.elapsed and d.processed==before.processed and d.ledger==before.ledger,"чтение останавливает плавку")
	_press("pack")
	await checkpoint("combined_after")
	d=session.d
	expect(d.trips==2 and d.ledger.size()==1 and absf(d.money-34.)<EPSILON,"повторное открытие без денег")
	_check_bins()
	while S.weight(smelter.stock)>.00001 and failed=="" and d.elapsed<80.:await _advance()
	_key(KEY_U)
	_key(KEY_U)
	expect(absf(d.money-46.6)<EPSILON and d.ledger.size()==2 and d.trips==2,"продажа без льда ровно один раз")
	_check_bins()
	smelter.active=false
	expect(Drop.resolve(scene).type!="station","выключенная установка")
	smelter.active=true
	var overflow:float=session.value("tank")
	smelter.stock[0]=overflow
	d.bag[0]=5.
	d.production[0]+=overflow+5.
	d.mined+=overflow+5.
	expect(not Drop.can_accept(scene,Drop.resolve(scene)) and (scene.prompt()+_band()).contains("нет места"),"нет ложного предложения у полного бака")
	_key(KEY_U)
	expect(d.bag[0]==5. and d.trips==2,"переполненный приёмник")
	_check_bins()

func rate()->float:
	var initial:float=session.d.melted
	scene.logistics.accumulator=0.
	scene.logistics.tick(.25,player.position)
	return (session.d.melted-initial)*4.

func boilers()->void:
	var d:Dictionary=session.d
	var base_rate:=rate()
	for i in 4:
		var car:Dictionary=session.car_data(i)
		car.powered=true
		car.switched=true
	d.lit=4
	expect(not Arm.enabled(d,1) and not Arm.usable(d,2),"свет сам не крутит маховик")
	Arm.operate(session,1)
	Arm.operate(session,2)
	expect(Arm.usable(d,1) and Arm.usable(d,2) and not Arm.usable(d,3),"первое направление")
	expect(absf(rate()-base_rate)<EPSILON,"пока обогрев только у кухни")
	Arm.operate(session,2)
	expect(not Arm.usable(d,2) and not Arm.usable(d,3),"закрытое окно не принимает лёд")
	d.delivered[3]=true
	expect(Arm.usable(d,3) and not Arm.usable(d,2),"второе направление")
	var more:=rate()
	expect(absf(more-base_rate*1.25)<EPSILON,"обогрев ближайшей плавильни")
	d.cars[1].powered=false
	expect(absf(rate()-base_rate)<EPSILON,"разрыв питания прекращает обогрев")
	d.cars[1].powered=true
	_check_bins()
	await checkpoint("heat")
	expect(Arm.usable(session.d,1) and Arm.usable(session.d,3) and absf(rate()-more)<EPSILON,"режим после загрузки")
	Arm.operate(session,2)
	expect(Arm.usable(session.d,2) and not Arm.usable(session.d,3) and absf(rate()-base_rate)<EPSILON,"возврат в исходный режим")
	_check_bins()
	print("Скорость без линии ",base_rate,", с линией ",more," кг/с")
