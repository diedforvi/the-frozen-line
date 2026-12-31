extends "res://tests/novice.gd"
## Полный поход, без warp, подмены покупок и выдачи ресурсов.
## Ноль — сперва из дома к башне. Поезд — сперва сумка, щит и лоток.
## В обоих случаях одно и то же начало партии, отдельное от слотов игрока.
const Course=preload("res://station/course.gd")
const Plan=Course.Plan
const PLAZA=Vector3(24.199,.0,-3.176)
const CROSS=Vector3(11.469,.0,-7.079)
const FRONT=Vector3(10.664,.0,.856)
const AT_TRACK=Vector3(8.344,.0,5.935)
const GATEWAY=Vector3(14.037,.0,-7.08)
const SPOT=Vector3(14.03,.0,.771)
const YARD_ROUTE=[[18.757,-7.093],[20.269,-6.812],[22.557,-4.918],[24.199,-3.176]]
const TOWER_ROUTE=[[12.627,-11.241],[16.555,-13.105],[18.784,-13.833],[20.76,-15.474],
	[22.85,-19.364],[23.143,-22.883],[25.31,-25.899],[27.117,-28.138],[28.33,-30.12]]
var tests:=0
var restarts:=0
var menu_clicks:=0
var path_label:=""
var before_cash:=.0
var before_ice:=.0
var before_rock:=0
var gained:=0
var success:=false
var full_report:=[]
var early:=false
var route_type:=""
var station_seconds:=.0
var checkpoint_time:=.0
var last_camera:=Vector3.ZERO
var no_photos:=false

func _local():
	return scene.route.local

func _district():
	return scene.route.land.station

func expect(ok:bool,description:String) -> bool:
	if not failed.is_empty():return false
	tests+=1
	if not ok:
		_fail(description)
		printerr("НЕСООТВЕТСТВИЕ ",description,"  у ",player.position,"  взгляд ",player.cross," меню ",scene.ui.page," ",_local().card)
		return false
	return true

func go() -> void:
	var args:=OS.get_cmdline_user_args()
	route_type=args[0] if not args.is_empty() else "zero"
	var use_checkpoint:=route_type=="more"
	early=route_type=="zero"
	graphical=DisplayServer.get_name()!="headless"
	no_photos="fast" in args
	profile="iney_"+route_type+("_%d"%root.size.y if graphical else "_logic")
	folder="res://.cache/"+profile+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	scene=load("res://main.tscn").instantiate()
	scene.test_mode=true
	root.add_child(scene)
	scene.set_process_input(false)
	scene.run.save_path="user://"+profile+".sav"
	if use_checkpoint:
		scene.run.save_path="user://iney_practice.sav"
		if not scene.begin(true):
			quit(3)
			return
		scene.run.save_path="user://"+profile+".sav"
	else:scene.begin(false)
	session=scene.run
	player=scene.player
	smelter=session.d.stations[0]
	started=Time.get_ticks_msec()
	await _advance(20)
	goal=2
	print("ПРОХОЖДЕНИЕ ",profile,"  ",Time.get_datetime_string_from_system(true),"  ",Engine.physics_ticks_per_second," Гц")
	if not use_checkpoint:
		expect(session.d.money==0. and session.d.tools==[0] and session.d.mined==0.,"честный старт")
		var gaze:Vector3=-player.camera.global_basis.z
		await mark("start")
		if early:
			await first_meeting()
			await read_stamp()
			await find_coil()
			await visit_timur(true)
			await from_square()
			await via([[10.349,-3.874],[9.059,1.016],AT_TRACK])
			await _walk(Vector3(4.083,0.,7.15))
			await _aim(player.camera.global_position+gaze*10.)
			if expect(session.d.money==0. and session.d.mined==0. and session.d.crystals==0,"осмотр до первого удара"):await mark("station_first")
			station_seconds=session.d.elapsed
		if failed=="":await _tour()
		if failed=="":await send_cargo()
		if failed=="" and not early:
			var p:String=session.save_path
			session.save_path="user://iney_practice.sav"
			expect(scene.save_game(),"репетиционная копия после обычного рейса")
			session.save_path=p
	if failed=="":
		before_cash=session.d.money
		before_ice=session.d.mined
		before_rock=session.d.crystals
		await do_jobs()
	if failed=="":await final_run()
	if failed=="":success=true
	_release()
	var data:=_now()
	if failed!="":
		printerr("ОШИБКА ",failed," ",player.position," ",session.goal()," ",scene.prompt())
		await _snap("error")
	_flush()
	var log:=FileAccess.open(folder+"review.json",FileAccess.WRITE)
	log.store_string(JSON.stringify({"version":Engine.get_version_info().string,"mode":profile,"graphical":graphical,
		"entry":checkpoints,"events":full_report,"steps":steps,"batches":deliveries,"extra":extra,"loads":saved_count,
		"dialogs":menu_clicks,"checks":tests,"seal":_local().state.seal,"elapsed_before_train":station_seconds,
		"flags":_local().flags(),"end":data,"error":failed},"\t"))
	log.close()
	print("РЕЗУЛЬТАТ ",profile," ",tests," проверок, кликов по меню ",menu_clicks,", загрузок ",saved_count," · ",_local().flags()," · ",_now()," · ",failed)
	if failed!="":quit(2)
	else:scene._exit_clean()

func via(waypoints:Array,backward:bool=false) -> void:
	var stepset:=waypoints.duplicate()
	if backward:stepset.reverse()
	for pt in stepset:
		if failed!="":return
		var point:Vector3=pt if pt is Vector3 else Vector3(pt[0],.0,pt[1])
		await _walk(point)

func _snap(name_text:String) -> void:
	if not no_photos:await super(name_text)

func mark(code:String) -> void:
	if failed!="":return
	await _advance(6)
	var c=_local()
	var now:=_now()
	now["event"]=code
	now["flags"]=c.flags()
	now["jig"]=c.state.jig
	now["look"]=scene.prompt()
	now["crystals"]=session.d.crystals
	now["actors"]=[c.state.actors.vera.job,c.state.actors.timur.job]
	now["local_money"]=session.d.money-before_cash
	full_report.append(now)
	print("Станция ",code,"   ",snappedf(session.d.elapsed,.01)," с   ",player.position,"   ",c.flags(),"  ",now.look)
	await _snap("st_"+code)

func click(act:String,data) -> void:
	if failed!="":return
	if graphical:
		await _advance(6)
		var point:=Vector2(-1.,-1.)
		for b in scene.ui.buttons:
			if b[1]==act and b[2]==data:
				point=b[0].get_center()
				break
		if not expect(point.x>0. and point.x<scene.ui.size.x and point.y>0. and point.y<scene.ui.size.y,"видна кнопка %s %s"%[act,str(data)]):return
		var e:=InputEventMouseButton.new()
		e.pressed=true
		e.position=point
		e.button_index=MOUSE_BUTTON_LEFT
		scene._input(e)
		e.pressed=false
		scene._input(e)
	else:scene.ui._action(act,data)
	menu_clicks+=1
	await _advance(6)

func reply(code:String) -> void:
	if not expect(scene.ui.page=="dialogue","перед ответом открыт разговор "+code):return
	var valid:=false
	for row in _local().card.get("rows",[]):
		if row[1]==code:valid=true
	if not expect(valid,"доступна реплика "+code):return
	await click("answer",code)

func checkpoint(label_text:String) -> void:
	if failed!="":return
	var c=_local()
	var state:Dictionary=c.state.duplicate(true)
	var old:Array=c.flags()
	var bag:Array=session.d.bag.duplicate()
	var rewards:int=session.d.crystals
	await reload_game()
	if not expect(session.d.bag==bag and session.d.crystals==rewards,"вернулись груз и кристаллы "+label_text):return
	expect(_local().flags()==old,"рабочие состояния после "+label_text)
	for id in ["grid","part","coil","seal","plate","misses","signed","yard","jig","door","known","selected","accepted","greeted","calls"]:
		expect(_local().state[id]==state[id],"сохранение "+id)
	for id in ["vera","timur"]:
		expect(_local().state.actors[id].pos.distance_to(state.actors[id].pos)<.96,"положение "+id)
	restarts+=1
	await mark(label_text)

func look_at_key(id:String) -> void:
	if failed!="":return
	if id in ["vera","timur"]:
		for k in 6:
			var person=_district().residents[id].person
			await _aim(person.global_position+Vector3.UP*1.438)
			await _advance(3)
			if not player.cross.is_empty() and player.cross.collider.get_meta("point","")==id:break
	else:
		await _aim(Course.NODES[id])
		await _advance(5)
	if not expect(_tag()=="station" and player.cross.collider.get_meta("point","")==id,"достижимость "+id+" из "+str(player.position)):return
	expect(scene.prompt().contains(scene.prefs.label("interact")),"клавиша и подсказка "+id)

func visit(id:String,pic:String="") -> void:
	await look_at_key(id)
	if failed!="":return
	_press("interact")
	await _advance(6)
	if id in ["clock","workshop","rear"]:
		await _advance(51)
		expect(_local().state.door.get(id,false),"дверь открыта "+id)
	else:
		if not expect(scene.ui.page=="dialogue" and _local().object==id,"интерактивный объект "+id):return
		var pause:Dictionary=session.d.duplicate(true)
		await _advance(17)
		expect(pause==session.d,"полная остановка в диалоге "+id)
	if pic!="":await mark(pic)

func first_meeting() -> void:
	await _walk(Vector3(10.131,0.,7.534))
	await visit("vera","invite")
	await reply("air")
	await mark("frequency")
	await reply("again")
	await reply("leave")
	expect(_local().state.selected==-1,"разговор можно отложить")
	await visit("vera","recognise")
	expect(_local().card.get("body","").begins_with("С возвращением"),"узнала при возвращении")
	await reply("power")
	await reply("leave")
	expect(_local().state.selected==0,"питание отмечено")
	await checkpoint("met")
	await _walk(AT_TRACK)
	await via([[8.747,-4.],[10.849,-7.21],CROSS])

func read_stamp() -> void:
	await via(TOWER_ROUTE)
	if failed!="":return
	await visit("tower","stamp")
	expect(not _local().card.body.contains("Р-42") and not _local().card.body.contains("К-17") and not _local().card.body.contains("Т-09"),"тайна номера")
	await reply("papers")
	await mark("sheet")
	await reply("leave")
	expect(_local().knows() and not _local().pouch(),"узнали по башне")
	await checkpoint("label_loaded")
	await via(TOWER_ROUTE,true)
	await _walk(CROSS)
	await _walk(GATEWAY)
	await via(YARD_ROUTE)

func from_square() -> void:
	await via(YARD_ROUTE,true)
	await _walk(GATEWAY)
	await _walk(CROSS)

func to_square() -> void:
	await _walk(GATEWAY)
	await via(YARD_ROUTE)

func check_box(index:int,correct:bool) -> void:
	if failed!="":return
	var id:="box%d"%index
	var path:Array
	match index:
		0:path=[[23.984,1.517],[24.189,5.072],[22.281,7.77],[18.47,9.418],[14.163,9.465],[11.182,8.634],[11.343,6.53]]
		1:path=[[26.214,-1.348],[29.036,.479],[30.592,2.067]]
		2:path=[[22.114,-5.079],[21.572,-8.4],[21.243,-12.124],[20.391,-15.286],[18.177,-18.844],[14.158,-20.765],[14.23,-22.269]]
	await via(path)
	if failed!="":return
	await visit(id,"parcel"+str(index))
	await reply("take_box")
	if correct:
		expect(not _local().state.part,"бирка ещё не выдаёт предмет")
		await mark("label")
		await reply("unseal")
		expect(not _local().reply("unseal"),"повторное получение недоступно")
	expect(_local().state.part==correct,"сверка пломбы")
	await mark("chosen" if correct else "neighbour")
	await reply("leave")
	await visit(id)
	expect(_local().card.get("rows",[]).size()==1,"нельзя дважды вскрыть "+id)
	await reply("leave")
	await via(path,true)
	await _walk(PLAZA)

func find_coil() -> void:
	if not expect(_local().knows(),"есть накладная или клеймо"):return
	_press("map")
	await _advance(8)
	await click("station_tab",1)
	await click("station_entry",1)
	var local=_local()
	var expected:=-1
	# Сопоставляем текст реально полученной улики со строками ведомости.
	for row in local.notes(1):
		for n in 3:
			if row[1].contains(Course.FIGURES[n]):expected=n
	if not expect(expected>=0 and local.destination(1)=="" and local.short_goal().is_empty(),"есть рисунок, точной метки нет"):return
	await mark("manifest")
	var neighbour:=(expected+1)%3
	await click("station_stamp",neighbour)
	expect(not local.state.part and local.state.crossed.has(neighbour),"ошибка без пробежки к другому ящику")
	await mark("comparison")
	await click("station_stamp",expected)
	expect(local.state.guess==expected and local.short_goal().is_empty(),"совпадение не включает метку")
	await mark("match")
	if early:
		await click("station_point",null)
		expect(local.destination(1)=="box%d"%expected and not local.short_goal().is_empty(),"путь к выбранному ящику")
		await mark("mapped")
	_press("map")
	await _advance(6)
	if early:await checkpoint("seal_paused")
	# Только один реальный ящик даже при неверной первой гипотезе.
	await check_box(expected,true)
	await checkpoint("parcel_loaded")

func enter_shop() -> void:
	await _walk(Plan.at(12.124,.0,-11.006))
	if not _local().state.door.get("workshop",false):await visit("workshop")
	await _walk(Plan.at(15.543,.0,-11.006))
	expect(_district().shop.inside(Plan.local(player.position)),"порог мастерской пройден")

func exit_shop() -> void:
	await via([Plan.at(15.471,.0,-11.006),Plan.at(12.448,.0,-11.006),PLAZA])
	expect(not _district().indoor,"вышли из мастерской")

func visit_timur(fit:bool) -> void:
	await enter_shop()
	if failed!="":return
	for j in 35:
		if _district().residents.timur.who.job in ["work","check"]:break
		await _advance(19)
	await _walk(Plan.at(16.524,.0,-10.217))
	await visit("timur","mechanic")
	if fit:
		await reply("tower_story")
		await mark("mittens")
		await reply("mittens")
		expect(not _local().reply("parts"),"не спрашиваем о поиске с предметом")
		await mark("today")
		await reply("waits")
		await reply("again")
		await reply("parts")
		await reply("leave")
		await _walk(Plan.at(17.869,0.,-11.19))
		await visit("bench","winding")
		await reply("fit")
		expect(_local().state.coil,"катушка установлена")
		await checkpoint("drive")
		await _walk(Plan.at(16.524,.0,-10.217))
		await visit("timur","installed")
		expect(not _local().reply("parts"),"установленную катушку не предлагают искать")
		await reply("leave")
	else:await reply("leave")
	await exit_shop()

func send_cargo() -> void:
	if not expect(follow and _local().pouch() and _local().lit(),"обнаружены сумка и питание"):return
	await via([[.0,5.827],STAND])
	if S.weight(session.d.bag)<.05:
		await _aim(Vector3(1.84,1.35,4.23))
		await _advance(13)
		await _hit()
	if not expect(S.weight(session.d.bag)>.001 and scene.logistics.port_at(player.position)==0,"лоток принимает груз"):return
	var mass:=all_mass()
	await _aim(Vector3(1.54,1.4,5.86))
	await mark("port")
	_press("transfer")
	await _advance(16)
	expect(_local().shipped() and S.weight(session.d.bag)<.001,"сдали в почтовый лоток")
	check_mass(mass)
	await _advance(253)
	_press("transfer")
	await _advance(25)
	await mark("posted")
	await checkpoint("shipment")
	await _walk(AT_TRACK)

func all_mass() -> Array:
	var stock:Array=session.d.bag.duplicate()
	for k in 6:
		stock[k]+=session.d.processed[k]
		for s in session.d.stations+session.d.vehicles:stock[k]+=s.stock[k]
	return stock

func check_mass(old:Array) -> void:
	var now:=all_mass()
	for k in 6:expect(absf(now[k]-old[k])<.0001,"сорт "+C.ICE[k])

func do_jobs() -> void:
	await hall_shift()
	if failed!="":return
	await back_door()
	if failed!="":return
	if not early:
		await find_coil()
		await visit_timur(true)
	if failed!="":return
	await from_square()
	await test_signal()

func final_run() -> void:
	await visit_jig()



func station_map(label_text:String,set_task:int=-1) -> void:
	if failed!="":return
	_press("map")
	await _advance(8)
	if not expect(scene.ui.page=="map","назначаемая клавиша карты"):return
	await click("station_tab",1)
	expect(scene.ui.group==2,"город на карте")
	await mark(label_text)
	if set_task<0:_press("map")
	elif _local().state.selected!=set_task:
		await click("station_mark",set_task)
		expect(_local().state.selected==set_task,"ручной выбор следующей работы")
	else:_press("map")
	await _advance(5)
	expect(scene.ui.page=="","возврат в игру")

func hall_shift() -> void:
	await via([[9.814,3.994],FRONT])
	if not _local().state.door.get("clock",false):await visit("clock")
	await _walk(SPOT)
	if not expect(_district().hall.inside(player.position),"вход со стороны поезда"):return
	await _aim(Vector3(16.427,1.432,-.129))
	await mark("hall")
	await via([[13.853,-1.264],[14.659,-2.865]])
	await visit("board","feed")
	await reply("connect")
	await _advance(101)
	expect(_local().state.grid and _district().hall.shutter>.998,"питание и раскрытые ставни")
	await mark("panel")
	await checkpoint("lights_loaded")
	await visit("board")
	expect(not _local().reply("connect"),"повторное подключение отвергнуто")
	await reply("leave")
	await via([[14.187,-2.272],[14.206,-.374]])
	if failed!="":return
	for k in 128:
		if _district().residents.vera.who.job in ["log","check"]:break
		await _advance(12)
	await visit("vera","hall_vera")
	if not early:expect(_local().state.known.get("vera",0)==1,"поздняя первая встреча")
	await reply("mail")
	await mark("mail_received")
	await reply("leave")
	await visit("log","ledger")
	await reply("sign")
	gained+=1
	expect(session.d.crystals==before_rock+gained and _local().state.signed,"штамп без повторной отправки")
	await checkpoint("receipt")
	await visit("log","stamp_confirmed")
	expect(not _local().reply("sign"),"повторный штамп отвергнут")
	await reply("listen")
	await reply("leave")
	await _walk(Vector3(14.029,0.,1.192))
	await visit("radio")
	await reply("listen")
	await mark("radio")
	await reply("leave")
	await station_map("map_mid",4)

func back_door() -> void:
	await via([[14.217,2.911],[16.739,2.901],[17.497,1.935],[17.425,-1.318],[18.401,-1.418]])
	if failed!="":return
	await visit("rear","gate")
	await via([[20.852,-1.378],[22.536,-1.412],PLAZA])
	expect(not _district().indoor,"выход во двор через вокзал")
	await _aim(Plan.NODE_WH)
	await mark("square")
	await via([[26.272,-1.258],[29.848,.425],[31.164,2.267],[31.576,4.522],[31.487,6.055],[31.03,8.27]])
	await visit("yard","yard_power")
	await reply("wire")
	await _advance(64)
	expect(_local().state.yard and _district().yard.flag_level>.98,"цепочка фонарей")
	await checkpoint("porch")
	await via([[31.487,6.055],[31.576,4.522],[31.164,2.267],[29.848,.425],[26.272,-1.258],PLAZA])

func key_position() -> void:
	await via([CROSS,[10.931,-8.818]])

func test_signal() -> void:
	await key_position()
	if failed!="":return
	await visit("key","lever")
	expect(not _local().reply("signal"),"нет пробы в обход контактов")
	await reply("call")
	await _advance(180)
	var bits:=""
	var reverse:=-1
	var rule:=false
	for row in _local().notes(2):
		if row[0]=="Вызов из зала":
			for value in ["короткий","длинный"]:expect(row[1].contains(value),"оба вида контакта на ленте")
			for word in row[1].replace("Порядок вспышек — ","").replace(".","").split(" · "):
				bits+=("0" if word=="короткий" else "1")
		if row[1].contains("одна глубокая риска"):reverse=0
		if row[1].contains("две глубокие риски"):reverse=2
		if row[0]=="Поля журнала · Тимур":rule=row[1].contains("первый") and row[1].contains("последний")
	if not expect(bits.length()==3 and reverse>=0 and rule,"две записи и три импульса"):return
	expect(_local().assistance(2)==0,"задача без подсказок")
	var documents:Dictionary=_local().state.sources.duplicate(true)
	await reply("see_notes")
	await mark("evidence")
	await reply("notes_key")
	await mark("sender")
	for digit in bits:await reply("pulse"+digit)
	await reply("confirm_key")
	expect(not _local().state.verified and _local().state.input==bits,"прямой повтор не подходит, лента осталась")
	await mark("second")
	await reply("leave")
	await checkpoint("contact")
	await visit("key")
	expect(_local().state.input==bits and _local().state.sources==documents,"сохранены исходные записи и неудачная попытка")
	await reply("clear_key")
	bits=bits.left(reverse)+("0" if bits[reverse]=="1" else "1")+bits.substr(reverse+1)
	for digit in bits:await reply("pulse"+digit)
	await mark("reply")
	await reply("confirm_key")
	expect(not _local().fixed() and _local().state.verified,"рукоятка отдельно")
	await reply("leave")
	await checkpoint("key_ready")
	await visit("key")
	await reply("signal")
	gained+=2
	await _advance(105)
	expect(_local().fixed() and _district().site.active and _district().machine.ready>.99,"сигнал и станок")
	expect(session.d.crystals==before_rock+gained,"проба добавила два кристалла")
	await _aim(Vector3(12.73,3.724,-8.5))
	await mark("green")
	await via([[9.362,-9.141]])
	await _aim(Vector3(11.18,1.54,-8.33))
	await checkpoint("patrol_loaded")
	for j in 160:
		if _local().state.patrol==3.:break
		await _advance(10)
	if not expect(_local().state.patrol==3.,"Вера осматривает сигнал"):return
	await mark("lantern")
	await visit("vera","together")
	await reply("tools")
	await reply("leave")
	for j in 190:
		if _local().state.patrol==0.:break
		await _advance(10)
	expect(_local().state.patrol==0. and _district().hall.inside(_local().state.actors.vera.pos),"дежурная вернулась с семафора")
	await key_position()
	await visit("key","check_again")
	expect(not _local().reply("signal"),"повторная проба без выдачи")
	await reply("leave")
	expect(_local().flags()==[true,true,true,true,true],"все четыре задания и фонари")
	expect(session.d.crystals==before_rock+3,"точные награды")
	expect(absf(session.d.money-before_cash)<.0001 and session.d.mined==before_ice,"станция не даёт денег и льда")
	await station_map("map_done")
	await _walk(CROSS)
	await to_square()

func visit_jig() -> void:
	if failed!="":return
	await enter_shop()
	await _walk(Plan.at(17.569,0.,-10.481))
	if "wait" in OS.get_cmdline_user_args():
		await look_at_key("bench")
		for j in 700:
			await _advance(3)
			if not expect(not player.cross.is_empty() and player.cross.collider.get_meta("point","")=="bench","верстак постоянно доступен 35 секунд"):return
		await checkpoint("held_sight")
	var initial:Vector3=player.miner.head(1,0,false)
	var motor:Vector3=player.miner.head(6,0,false)
	var previous:=all_mass()
	for mode in [1,2,0,1]:
		if failed!="":return
		await visit("bench","jig%d"%mode)
		await reply("jig%d"%mode)
		var changed:Vector3=player.miner.head(1,0,false)
		expect(_local().state.jig==mode,"изменился режим верстака")
		expect(is_equal_approx(initial.x*initial.y*initial.z,changed.x*changed.y*changed.z),"объём головки неизменен")
		expect(motor==player.miner.head(6,0,false),"правка только ручных инструментов")
		expect(changed.is_equal_approx(initial*[Vector3.ONE,Vector3(.8,1.,1.25),Vector3(1.25,1.,.8)][mode]),"эффект выбранного профиля")
	await checkpoint("sharpened")
	expect(_local().state.jig==1,"профиль после загрузки")
	check_mass(previous)
	expect(session.d.crystals==before_rock+3 and session.d.money==before_cash,"повторное использование мастерской бесплатно")
	_press("store")
	await mark("tool_shop")
	_press("store")
	await exit_shop()
	await from_square()
	await via([[9.119,-3.645],[8.839,1.503],[5.35,5.742],[3.55,5.99]])
	if failed!="":return
	await _aim(Vector3(1.85,1.38,4.272))
	await _advance(13)
	var start:float=session.d.mined
	_press("primary")
	await _advance(77)
	expect(session.d.mined>start+.001,"свежий удар после настройки")
	var after:=all_mass()
	after[0]-=session.d.mined-start
	for k in 6:expect(absf(after[k]-previous[k])<.001,"после новой выемки сорт %d"%k)
	await checkpoint("back_to_train")
	expect(_local().flags().count(true)==5 and _local().fixed(),"полный результат после повторной загрузки")

