extends "res://tests/advanced_line.gd"
## Живая сцена, обычный такт логистики. На стенд выданы деньги и начальный
## сертификат депо, первая контрольная партия шести сортов и позиции баз.
## Дальше добычу, расчистку, обработку и оплату выполняют игровые механизмы.
var reports:=[]
var max_payload_ratio:=0.
var reserve_time:=0.
var max_jobs:=0
var swept:=false
var ceiling_hits:=0
var max_height:=.0

func struck(id:int,point:Vector3)->void:
	# Проверяем только успешные выемки этого робота после загрузки.
	# Прицел теперь передаётся модели в сигнале и не лежит в сохранении.
	if id!=6:return
	max_height=maxf(max_height,point.y)
	if point.y>=3.9:ceiling_hits+=1

func check_total():
	var total:Array=run.d.processed.duplicate()
	for k in range(6):
		total[k]+=run.d.bag[k]
		for s in run.d.stations+run.d.vehicles+[run.d.swift]+run.d.swift.get("wing",[]):
			total[k]+=s.stock[k]
			check(s.stock[k]>=-0.000001,"отрицательный остаток № "+str(s.get("id","")))
		check(absf(total[k]-input[k]-run.d.production[k])<.0005,"баланс "+C.ICE[k]+" "+str(total[k])+" ожидалось "+str(input[k]+run.d.production[k]))
	check(absf(run.d.money-capital+spent-run.d.earned)<.0001,"доход и покупки")
	check(absf(run.d.mined-run.d.auto_kg)<.0001,"весь новый лёд добыт роботами")
	check(absf(run.d.mined-S.weight(run.d.production))<.0001,"по сортам добыча")
	check(absf(run.d.melted-S.weight(run.d.processed))<.0001,"по сортам вода")
	check(absf(run.d.sold-1110000.-run.d.melted)<.0001,"вода у водовоза")

func record(tag:String):
	var entry:={"stage":tag,"elapsed":run.d.elapsed,"work":run.d.auto_kg,"paid":spent,"balance":run.d.money,"processed":run.d.processed.duplicate(),"cleared":run.d.cleared}
	for s in run.d.stations:
		entry[str(s.id)]={"state":line.net.status(s),"target":s.target,"zone":s.zone,"position":str(s.pos),"trips":s.trips,"kg":s.stock.duplicate(),"carry":s.get("delivered",0.),"intercepted":s.get("intercepted",0.)}
	reports.append(entry)
	print(tag,"  ",snappedf(run.d.elapsed,.01)," с  ",C.mass(run.d.auto_kg),"  ",run.d.cleared,"  ",C.money(run.d.earned))

func exit_checks():
	var review=FileAccess.open(folder+"review.json",FileAccess.WRITE)
	review.store_string(JSON.stringify({"checks":good+bad,"errors":bad,"clicks":clicks,"loads":loads,"max_payload_ratio":max_payload_ratio,"events":reports,"roof_hits":ceiling_hits,"top_y":max_height},"\t"))
	review.close()
	print("RELAY checks=",good+bad," errors=",bad," clicks=",clicks," loads=",loads," peak=",max_payload_ratio)
	scene.queue_free()
	await frames(4)
	quit(1 if bad>0 else 0)

func go():
	scene=load("res://main.tscn").instantiate()
	scene.test_mode=true
	root.add_child(scene)
	run=scene.run
	ui=scene.ui
	var suffix:=str(root.size.y) if metal else "logic"
	folder="res://.cache/contact140/relay_"+suffix+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	run.save_path="user://relay_advanced_"+suffix+".sav"
	scene.begin(false)
	scene.prefs.opts.autosave=false
	line=scene.logistics
	began=Time.get_ticks_msec()
	capital=11900000.
	run.d.money=capital
	run.d.sold=1110000.
	check(run.equip(1),"скребок")
	spent+=C.TOOLS[1][1]
	scene.player.warp(Vector3(8.7,.04,-118.),1.12,-.14)
	await frames(6)
	for key in ["auto","line","transfer","dispatch","robot","robot","robot","drill","drill","drill"]:buy(key)
	install(1,1,Vector3(8.,.0,-144.))
	install(2,4,Vector3(7.7,.0,-128.))
	line.set_zone(machine(2),6,3)
	await ready_menu(2)
	await push("sort",[2,-2])
	for k in [1,3,5]:await push("sort",[2,k])
	await capture("filter")
	scene.close_menu()
	put(machine(1),[40.,50.,60.,70.,80.,90.])
	await spin(77)
	check(machine(2).stock==[.0,50.,.0,70.,.0,90.],"курьер забрал только разрешённые сорта")
	check(machine(1).stock==[40.,.0,60.,.0,80.,.0],"прочие сорта остались на складе")
	resume()
	await spin(407)
	check(machine(2).trips==1 and machine(2).delivered==210.,"адрес и доставленный вес курьера после загрузки")
	check(line.net.status(machine(2))=="Нет груза в зоне","ожидание при отсутствии подходящего груза")
	await ready_menu(2)
	await push("sort",[2,-1])
	scene.close_menu()
	await spin(648)
	check(S.weight(machine(1).stock)==0. and machine(2).trips==2,"добор разрешённых сортов")
	record("Курьер с фильтром")
	if bad:await exit_checks();return
	await team()
	if not bad:await far_end()
	await exit_checks()

func team():
	# Стенд дальности начинается после № 001. Серия № 007–009 в открытом районе.
	S.Chapter.note_edge(run.d,true)
	S.Chapter.finish(run.d,"switch",true)
	scene.route.release_head()
	install(3,5,Vector3(7.85,.0,-121.))
	install(4,3,Vector3(7.7,.0,-117.))
	var tests:={}
	for j in [3,4]:
		line.set_zone(machine(j),6,3)
	for j in range(6,9):tests[j]=scene.route.field_for_worker(j).total_kg()
	await spin(15)
	check(machine(3).target==machine(4).target,"без бригады общая цель")
	check(machine(2).phase=="waiting","до челнока нет перехватов")
	var base:float=run.room(machine(3))+S.weight(machine(3).stock)
	record("До покупки «Эстафеты»")
	for key in ["relay","relay_link","relay_pack","relay_pack","relay_pack","relay_return","relay_seek","relay_shuttle","relay_roof","relay_roof","relay_team"]:buy(key)
	check(is_equal_approx(run.room(machine(3))+S.weight(machine(3).stock),base*4.),"расширение клети до четырёх раз")
	await spin(14)
	check(machine(3).target!=machine(4).target,"бригада разделила вагоны")
	record("После покупки «Бригады»")
	await ready_menu(3)
	var before:Dictionary=run.d.duplicate(true)
	await capture("brigade")
	await frames(15)
	check(before==run.d,"роботы, деньги и выработки замерли на паузе")
	scene.close_menu()
	var previous:=0.
	var saved:=false
	var photographed:=false
	for k in range(1200):
		for step in 12:await physics_frame
		var m:=machine(3)
		var d:=machine(4)
		var c:=machine(2)
		for a in [m,d]:
			if tests.has(a.target):
				max_payload_ratio=maxf(max_payload_ratio,a.spent/tests[a.target])
		if k%11==0:check_total()
		if not saved and c.get("intercepted",0.)>.01 and S.weight(c.stock)>.0:
			record("Перехват в движении")
			resume()
			saved=true
		if not photographed and k>9 and metal:
			await capture("work")
			photographed=true
		if run.d.auto_kg>previous:
			previous=run.d.auto_kg
		if not m.active and not d.active and c.phase=="waiting" and absf(run.d.auto_kg+390.-run.d.melted)<.0001:break
		if k in [350,750,1199]:record("Контроль длительной работы "+str(k))
	check_total()
	record("Возврат к местам установки")
	check(saved and machine(2).get("intercepted",0.)>0.,"есть перехват работающего добытчика")
	check(max_payload_ratio<=.140001,"добыча за выезд ограничена 14%")
	check(run.d.cleared==3 and run.d.lit==3,"очищены и запитаны три вагона")
	for j in [2,3,4]:
		var a:=machine(j)
		check(a.pos.distance_to(a.anchor)<.07,"возврат робота № "+str(j))
		check(S.weight(a.stock)<.0001,"последний груз сдан № "+str(j))
	for j in tests:check(run.clear_fraction(j)==1.,"нет пропуска "+str(j+1))
	check(absf(run.d.auto_kg+390.-run.d.melted)<.0001,"поступил весь груз")
	resume()
	await spin(60)
	check(not machine(3).active and not machine(4).active,"бригада закончила работу")

func far_end():
	# На удалённом полигоне проверить обе границы радиуса при смене адреса.
	install(5,0,Vector3(9.2,0.,-7620.))
	install(6,5,Vector3(9.2,0.,-9970.))
	line.set_zone(machine(6),499,1)
	machine(6).extend=true
	for n in range(100):
		await spin(24)
		if machine(6).phase=="blocked":break
	check(machine(6).phase=="blocked" and S.weight(machine(6).stock)>0.,"до второй антенны за радиусом, груз сохранён")
	var kg:float=S.weight(machine(6).stock)
	resume()
	await spin(20)
	check(machine(6).phase=="blocked" and S.weight(machine(6).stock)==kg,"приёмник по-прежнему далеко")
	buy("relay_link")
	await spin(12)
	check(machine(6).destination==5 and machine(6).phase=="unload","теперь видит адрес в 2,36 км")
	record("Расширенная связь")
	install(7,0,Vector3(9.75,.0,-9950.))
	await spin(20)
	check(machine(6).destination==7 or machine(6).trips>0,"локатор видит ближнюю базу")
	buy("relay_skip")
	resume()
	line.drill_contact.connect(struck)
	var waited:=false
	for k in range(1250):
		for n in 12:await physics_frame
		var s:=machine(6)
		if k%14==0:check_total()
		if s.phase=="permit" and not waited:
			waited=true
			var fraction:float=run.clear_fraction(499)
			check(fraction>0. and fraction<1. and S.Chapter.held(run.d) and run.d.chapter.crew_hold,"реальная остановка у связи")
			check(s.active and s.target==499 and s.zone==499 and S.weight(s.stock)<.0001,"в ожидании груз сдан, заказ сохранён")
			var extracted:float=run.d.mined
			record("Ожидание у %.3f%%"%[100.*fraction])
			resume()
			await spin(117)
			check(run.clear_fraction(499)==fraction and machine(6).phase=="permit" and absf(run.d.mined-extracted)<.00001,"после загрузки неприкосновенная часть цела")
			# Настоящий допуск в полном походе. Здесь выдаём проверенные
			# действия, не меняя ни занятость, ни состояние автоматики.
			var v:Dictionary=run.d.chapter
			check(v.panel,"подключение у № 001 сохранилось")
			for i in [6,20,52]:S.Chapter.expose(run.d,i,"bot")
			S.Chapter.finish(run.d,"phone",true)
			check(S.Chapter.held(run.d) and v.crew_hold,"звонка недостаточно для доступа")
			v.receiver=1
			S.Chapter.finish(run.d,"exchange",true)
			check(v.crew_hold and not S.Chapter.may_start(run.d),"проверка продолжается за узловой почтой")
			preload("res://tests/line_fixture.gd").clearances(run.d)
			scene.route.release_head()
			check(not v.crew_hold and S.Chapter.may_start(run.d),"теперь продолжение разрешено")
			resume()
			continue
		if s.zone==498:
			record("Найден пропуск перед локомотивом")
			s.extend=false
			resume()
			break
	check(waited,"остановка и возобновление проверены")
	print("На крыше ",ceiling_hits," выемок, максимальная высота ",max_height)
	check(ceiling_hits>0 and run.enabled("relay_roof"),"верхний захват")
	check(machine(6).zone==498 and machine(6).target==498 and run.clear_fraction(499)==1.,"после № 500 назначен № 499")
	for k in 1300:
		if not machine(6).active:break
		for n in 12:await physics_frame
		if k%16==0:check_total()
	check(run.d.cleared==5 and run.clear_fraction(498)==1. and run.clear_fraction(497)==0.,"без лишних вагонов")
	check(not machine(6).active and machine(6).anchor.distance_to(machine(6).pos)<.07,"дальний робот вернулся")
	check_total()
	record("Второй участок завершён")
	resume()
	await spin(30)
	check(not machine(6).active and run.d.cleared==5,"после загрузки без повторной работы")
