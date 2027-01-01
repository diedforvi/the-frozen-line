extends "res://tests/link_run.gd"
## Маршруты с нуля, без правки состояния. Вручную режем лёд у трёх дверей
## штатным контроллером, в ресторан идём вдоль пути, с грузом возвращаемся
## через карту только к открытым точкам. Время в кадрах отделено от времени
## работающего мира. Позиции известны заранее, это не замер новичка.
const Phone=preload("res://story/telephone.gd")
const Ch=preload("res://core/chapter.gd")
var args:=OS.get_cmdline_user_args()
var fast:=false
var sled:=false
var rope:=false
var glass:=false
var go_early:=false
var at_diner:=0
var after_diner:=0
var upper:=0
var deposits:=0
var seen:={}
var detours:=0
var speech:=[]
var recorder:={}
var shot_tick:=0
var manual_panel:=false
var interact_key:Key=KEY_F
var reel

func go()->void:
	Engine.max_fps=0
	explore="look" in args
	fast="skip" in args
	sled="sled" in args
	rope="rope" in args
	glass="glass" in args
	go_early="early" in args
	graphical=DisplayServer.get_name()!="headless"
	profile="chapter_play_%s_%s_%d"%["look" if explore else "mine","skip" if fast else "film",root.size.y]
	if sled:profile+="_sled"
	if rope:profile+="_rope"
	if glass:profile+="_glass"
	if "both" in args:profile+="_both"
	if "exact" in args:profile+="_exact"
	if go_early:profile+="_early"
	if args.has("stock_keys"):profile+="_base"
	if args.has("remap"):profile+="_remap"
	if args.has("sampled"):profile+="_sampled"
	folder="res://.cache/"+("logic150" if "logic150" in args else "contact150")+"/views/"+profile+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	seed(7868)
	scene=load("res://main.tscn").instantiate()
	scene.test_mode=true
	root.add_child(scene)
	scene.run.save_path="user://"+profile+".sav"
	scene.prefs.save_path="user://"+profile+".cfg"
	scene.prefs.defaults()
	scene.prefs.opts.autosave=true
	if args.has("stock_keys"):
		interact_key=KEY_E
		if not check(scene.prefs.label("interact")=="E","клавиша действия по умолчанию"):return
	else:scene.prefs.assign("interact",interact_key)
	if args.has("remap"):
		scene.prefs.assign("transfer",KEY_U)
		if not check(scene.prefs.label("transfer")=="U","разгрузка переназначена"):return
	scene.menu_command("restart")
	session=scene.run
	player=scene.player
	smelter=session.d.stations[0]
	started=Time.get_ticks_msec()
	goal=2
	if graphical and args.has("sampled") and args.has("reel"):
		reel=preload("res://tests/drive_record.gd").new()
		process_frame.connect(_record_view)
	await normal()
	if reel:
		reel.stop()
		process_frame.disconnect(_record_view)
		check(not reel.bad and reel.written>15,"записаны рабочие приёмы")
	_release()
	_flush()
	var f=FileAccess.open(folder+"review.json",FileAccess.WRITE)
	f.store_string(JSON.stringify({"version":ProjectSettings.get_setting("application/config/version"),"mode":profile,
		"events":checkpoints,"stages":stage_points,"road":road,"extra":extra,"loads":saved_count,"end":_now(),
		"filmed":seen,"frames":shot_tick,"calls":speech,"checks":checks,"returns":detours,"at_diner":at_diner,"at_phone":after_diner,"diner_returns":after_diner-at_diner,"errors":failed,"mass":session.d.production},"\t"))
	f.close()
	print(profile," · ",checks," проверок, ",detours," возвратов, ",saved_count," загрузок   ",failed)
	print("Сцены ",seen.size(),"   %.2f с в сценах, %.2f с в мире   "%[shot_tick/60.,session.d.elapsed],"  эфир ",speech)
	if not failed.is_empty():
		printerr("НЕУДАЧА ",failed," · ",player.position," ",scene.prompt()," ",player.cross)
		await _snap("error")
		quit(2)
		return
	scene._exit_clean()

func _record_view()->void:
	if not scene.ui.page.is_empty() or scene.chapter.cinematic:return
	reel.sample(root)

func cut(alternate:bool=false):
	if reel:
		var at:=C.index_at(player.position.z)
		if at in [6,20,52,65] and not session.d.chapter.trace.has(at):
			reel.begin("work_%03d"%(at+1),210)
	await super.cut(alternate)

# Режим выборочной отрисовки — по одному реальному кадру Metal в местах
# контроля, без попытки выдать скорость этого стенда за частоту в игре.
func _snap(label:String)->void:
	if not graphical:return
	if reel:
		if label in ["under_glass","restored","handle_100","return_1_before"]:reel.stop()
		if label=="arrive_100":reel.begin("door_100",180)
	if not args.has("sampled"):
		await super._snap(label)
		return
	if label.begins_with("story_") and label not in ["story_patch","story_spool","story_vu","story_coast","story_bell","story_hood"]:return
	await process_frame
	RenderingServer.force_draw(false)
	var pic:=root.get_texture().get_image()
	if pic.save_jpg(folder+label+".jpg",.94)!=OK:_fail("Снимок "+label)

func _advance(n:int=1)->void:
	await super._advance(n)
	if failed!="" or not scene.chapter:return
	if scene.chapter.cinematic:shot_tick+=n
	var on_air:String=scene.chapter.channel.current
	if on_air!="" and not speech.has(on_air):
		speech.append(on_air)
		print("Эфир ",on_air,"   %.2f с   %d ударов   "%[session.d.elapsed,session.d.hits],session.d.money)

func normal():
	if not check(scene.chapter.cinematic and session.d.elapsed==.0 and session.d.tools==[0],"старт с переезда"):return
	await film()
	if not check(session.d.chapter.introduced and not session.d.chapter.panel and session.d.money==.0,"возврат к двери"):return
	await _advance(20)
	await state("start")
	if explore:await _tour()
	else:await rolling()
	if failed!="":return
	await state("first_purchase")
	if not session.d.chapter.panel:
		if session.d.cars[0].get("open",false):await crossing(0)
		else:await visit(0)
	if not check(manual_panel and session.d.chapter.ribbon and session.d.chapter.panel and S.Power.on(session.d,0),"подана аварийная шина"):return
	if not check(session.d.chapter.first_log==[0] and session.d.cleared==0,"личное действие отдельно от готовности"):return
	await leave(0)
	if failed!="":return
	await _advance(57)
	await state("ready")
	_press("worklog")
	await _advance(5)
	if not check(scene.ui.page=="casebook" and scene.ui._case_pages().size()==3 and not Ch.watched(session.d.chapter,"phone"),"после щитка есть цель, без ответа"):return
	await _snap("case_2")
	scene.ui._action("case_travel",null)
	await _advance(7)
	if not check(scene.ui.page=="" and session.d.marker==6 and not scene.can_travel(6),"до разведки только отметка"):return
	await reload_game()
	if sled:await earn_transport()
	await _walk(Vector3(4.6,.01,4.7))
	if go_early:
		await _walk(Vector3(4.6,.01,-614.2))
		await visit(31)
		if failed!="":return
		await _walk(Vector3(.01,.94,-625.94))
		await _aim(scene.route.services[31].clue.far_point())
		await _advance(20)
		_press("interact")
		if not check(not scene.chapter.cinematic and not session.d.chapter.answer and Ch.target(session.d)==6,"обрыв при раннем заходе"):return
		await state("open_circuit")
		await reload_game()
		await rail(20)
	for i in ([20,6] if go_early else [6,20]):
		if go_early and i==6:await rail(6)
		await uncover(i)
		if failed!="":return
	if not check(Ch.Wire.whole(session.d.chapter) and not session.d.chapter.answer,"обе жилы готовы"):return
	if go_early:await rail(31)
	if sled:await deliver_sled()
	if not go_early:await _walk(Vector3(4.6,.01,-614.2))
	if not check(scene.can_travel(31) and C.index_at(player.position.z)==31,"до ресторана дошли"):return
	at_diner=detours
	await state("restaurant")
	if rope and not go_early:await uncover(31)
	if go_early:
		await _walk(location(31))
		await _walk(Vector3(.04,.0,-614.2))
	else:await visit(31)
	if failed!="":return
	after_diner=detours
	await take_phone()
	if failed!="":return
	if sled:
		var contents:Array=session.vehicle(0).stock.duplicate()
		if not check(S.weight(contents)>0. and deposits>0 and after_diner==at_diner,"груз в санях, нет рейсов через карту"):return
		await reload_game()
		if not check(session.vehicle(0).stock==contents,"сохранение груза по сортам"):return
		print("Сани   %d остановок  "%deposits,contents)
	if not check(session.d.chapter.answer and not Ch.may_start(session.d) and Ch.held(session.d),"получен ответ"):return
	await reload_game()
	if not check(session.d.chapter.answer and not session.d.chapter.crew_hold,"сохранение ответа"):return
	await _advance(29)
	await state("completed")
	_press("worklog")
	await _advance(6)
	if scene.ui.page!="casebook":scene.ui._action("casebook",null)
	await _advance(5)
	if not check(scene.ui.page=="casebook" and scene.ui._case_pages().size()==4,"новый лист"):return
	await _snap("case_3")
	scene.ui._action("case_air",-2)
	await _advance(5)
	await _snap("evidence")
	_press("menu")
	await _advance(1500)
	if not check(session.d.chapter.heard.has("complete") and Ch.target(session.d) in [52,65],"пауза и зацепка на узловую"):return
	await _walk(Vector3(.04,.0,-614.2))
	await _walk(location(31))
	if rope and S.weight(session.d.bag)>.0:await takeaway(31,true)
	await _walk(Vector3(4.64,.01,-614.2))
	if not glass:
		_press("worklog")
		await _advance(4)
		scene.ui._action("case_branch",65)
		_press("menu")
		await _advance(3)
		check(Ch.target(session.d)==65,"выбран лесной обход")
	if "both" in args:await uncover(52)
	await uncover(52 if glass else 65)
	if "both" in args:
		check(Ch.Wire.heat(session.d.chapter) and session.d.chapter.bypass,"две ветви работают вместе")
	if failed!="":return
	await _walk(Vector3(4.77,.01,-1974.2))
	await state("at_office")
	if rope and not glass:await uncover(99)
	await visit(99)
	if failed!="":return
	await take_plug()
	if failed!="":return
	await reload_game()
	if not check(session.d.chapter.exchange and Ch.step(session.d)==3 and Ch.limit(session.d)>100 and not Ch.may_start(session.d),"доступен следующий участок, пуск ещё впереди"):return
	await state("completed_100")
	_press("worklog")
	await _advance(6)
	if scene.ui.page!="casebook":scene.ui._action("casebook",null)
	await _advance(5)
	await _snap("case_4")
	for id in ["switch","phone","exchange"]:
		var here:Vector3=player.position
		var copy:Dictionary=session.d.chapter.duplicate(true)
		var prev:=_now()
		var rewards:int=session.d.crystals
		scene.ui._action("case_pick",Ch.CLIPS.find(id))
		await _advance(4)
		scene.ui._action("watch",id)
		if not check(scene.chapter.cinematic,"повтор "+id):return
		await film()
		if not check(scene.ui.page=="casebook" and session.d.chapter==copy and rewards==session.d.crystals and player.position==here,"повтор без выдачи "+id):return
		_check_restored(prev)
	_press("menu")
	await _advance(1200)
	if not check(not scene.chapter.cinematic and session.d.chapter.heard.has("complete"),"итог в эфире"):return
	if not check(session.d.chapter.heard.has("water"),"первое поступление на счёт"):return
	if not check(session.d.chapter.heard.has("wheels"),"открытый вагон нельзя сдвинуть"):return
	await reload_game()
	await state("freedom")
	check(session.d.chapter.radio.is_empty(),"очередь сыграна один раз")

func take_phone():
	var c:=Vector3(0.,0.,-620.)
	check(not session.d.chapter.phone_help and not session.d.chapter.near,"нет указателя до попытки")
	await _aim(c+Phone.NEAR)
	await _advance(14)
	await state("near_line")
	if not check(_tag()=="handset" and player.cross.collider.get_meta("device_id")==0,"местный"):return
	if "exact" not in args:
		_press("interact")
		await _advance(45)
		if not check(session.d.chapter.near and not session.d.chapter.answer,"не та линия"):return
		check(session.d.chapter.phone_hint==0 and scene.ui._line_focus(31,session.d.chapter)<0,"гудок не показывает трубку")
		await reload_game()
	else:check(not session.d.chapter.near,"сверились по печати")
	await _aim(c+Vector3(.0,2.1,-7.))
	await _advance(16)
	await state("dining")
	await _walk(c+Vector3(.01,.94,-5.94))
	if failed!="":return
	await _aim(c+Phone.FAR)
	await _advance(19)
	await state("far_line")
	if not check(_tag()=="handset" and player.cross.collider.get_meta("device_id")==1,"дальний"):return
	_press("interact")
	if not check(scene.chapter.cinematic and scene.chapter.f.id=="phone","начало беседы"):return
	await film()

func _take_lever()->void:
	if not check(scene.chapter.cinematic and scene.chapter.f.id=="switch","сцена у щитка"):return
	var jewels:int=session.d.crystals
	await film()
	manual_panel=true
	check(session.d.crystals==jewels+1 and session.d.lit==1,"первый пуск только один раз")

func ripple(key:int,down:bool):
	var ev:=InputEventKey.new()
	ev.keycode=key as Key
	ev.physical_keycode=key as Key
	ev.pressed=down
	scene._input(ev)

func film()->void:
	var m=scene.chapter
	var id:String=m.f.id
	var before:=_now()
	var lever:=false
	var dialled:=false
	var replay:bool=m.f.replay
	var paused:=false
	var skipped_intro:=false
	var limit:=frames+12500
	while m.cinematic and failed=="":
		if not check(frames<limit,id+" затянулась"):return
		var label:String=m.shot
		if not replay and not seen.has(label):
			print("План ",label,"   ",session.d.elapsed," с")
			seen[label]=frames
		if fast and not skipped_intro:
			_hold_action("jump",true)
			for k in 43:
				if not m.cinematic or m.f.fast or failed!="":break
				await _advance()
			_hold_action("jump",false)
			skipped_intro=true
			if id=="switch" and not replay and not check(m.lever() and not session.d.chapter.panel,"пропуск оставляет рычаг игроку"):return
			continue
		if m.frozen and not dialled:
			await _advance(11)
			var at:float=m.now
			var other_key:Key=KEY_E if interact_key!=KEY_E else KEY_F
			ripple(other_key,true)
			ripple(other_key,false)
			await _advance(24)
			if not check(m.frozen and m.now==at,"клавиша вне назначения не звонит"):return
			await _snap("dial")
			await restore_film()
			if failed!="":return
			ripple(interact_key,true)
			ripple(interact_key,false)
			dialled=true
		if m.lever() and not lever:
			await _advance(19)
			if not check(m.now==m.Cuts.SEIZED_AT,"до команды только захват рукояти"):return
			await _snap("pull_before")
			ripple(interact_key,true)
			await _advance(31)
			ripple(interact_key,false)
			var at:float=m.now
			await _advance(15)
			if not check(at>.1 and m.now==at and not session.d.chapter.panel,"не отпустился и не замкнулся сам"):return
			await _snap("pull_partial")
			await restore_film()
			if failed!="":return
			await _advance(13)
			if not check(m.now==at,"рубильник сохранился на месте"):return
			ripple(interact_key,true)
			lever=true
		if not replay and label in ["other","spool"] and m.now>3.44 and not paused:
			await restore_film()
			paused=true
			if not check(not Ch.may_start(session.d),"до конца нет допуска"):return
		if not replay and not recorder.has(label) and m.now>=m.end_time*.58:
			recorder[label]=true
			await _snap("story_"+label)
		await _advance()
	if lever:ripple(interact_key,false)
	_check_restored(before)
	check(before.elapsed==session.d.elapsed,"остановка часов "+id)
	print("Завершено ",id,"   ",("просмотр" if replay else "действие"),"   ",session.d.elapsed," с")

func restore_film():
	var snap:Dictionary=session.d.chapter.duplicate(true)
	var old:float=scene.chapter.now
	await reload_game()
	if failed!="":return
	if not check(session.d.chapter==snap and scene.chapter.paused and scene.chapter.now==old and not scene.chapter.pulling,"момент восстановлен на паузе"):return
	print("Пауза  ",scene.chapter.shot,"    ",old," с")
	await _snap("restored_"+scene.chapter.shot)
	_press("menu")
	await _advance(3)

func near_hub(i:int)->bool:
	return scene.Unload.resolve(scene).type in ["wire","door","station"]

func takeaway(i:int,force:bool=false):
	if i<6:
		await super.takeaway(i,force)
		return
	if failed!="" or S.weight(session.d.bag)<.0001 or (not force and S.weight(session.d.bag)<session.value("bag")-.002):return
	var offer:Dictionary=scene.Unload.resolve(scene)
	if offer.type=="wire" and rope:
		var action:String=scene.prompt(offer)
		var bar:String=scene.ui.shipping_text(offer,S.weight(session.d.bag),session.value("bag"),action,true)
		var key:String=scene.prefs.label("transfer")+"   "
		if not check(action.begins_with(key) or bar.contains(key),"на рукаве показана доступная сдача, даже перед переводом № %d"%(i+1)):return
		await batch("cable_%d"%i,not drop_logged.has(i))
		drop_logged[i]=true
		return
	if sled and i==31 and not session.d.vehicles.is_empty():
		if scene.Unload.resolve(scene).type!="body":
			await _walk(Vector3(4.12,0.,-614.2))
		if not check(scene.Unload.resolve(scene).type=="body","доступен кузов у двери "+str(player.position)):return
		deposits+=1
		await batch("sled_"+str(deposits),deposits==1)
		if not check(S.weight(session.d.bag)<.00001,"разгрузка в кузов"):return
		await _walk(location(i))
		return
	# Рюкзак мал. Выбираем быстрое перемещение через карту. Перевозка
	# действительно доступна, деньги платят только после плавки.
	detours+=1
	await rail(0)
	await batch("return_"+str(detours),detours==1)
	await rail(i)
	await _walk(location(i))

func _press(name:String)->void:
	if name!="transfer" or not args.has("remap"):
		super._press(name)
		return
	var e:=InputEventKey.new()
	e.physical_keycode=KEY_U
	e.keycode=KEY_U
	e.pressed=true
	scene._input(e)
	e.pressed=false
	scene._input(e)

func rail(i:int):
	if failed!="":return
	if not check(scene.can_travel(i),"доступная точка"):return
	_press("map")
	await _advance(8)
	if not check(scene.ui.page=="map","карта"):return
	scene.ui._action("map_aim",i)
	await _advance(3)
	scene.ui._action("move",i)
	await _advance(10)
	check(scene.ui.page=="" and C.index_at(player.position.z)==i,"переход через карту")


func earn_transport():
	var budget:float=C.VEHICLES[0][1]
	await _walk(Vector3(3.57,.0,6.65))
	for z in [7.05,7.44,6.78,7.81,6.33,6.85]:
		for y in [1.32,1.87,2.52,2.96,.79,.38]:
			if failed!="" or session.d.money>=budget:break
			await _aim(Vector3(1.87,y,z))
			await _advance(6)
			for j in 3:
				if failed!="" or session.d.money>=budget:break
				if _tag()!="ice" and not player.cross.get("collider") is CollisionObject3D:break
				var hits:int=session.d.hits
				await cut()
				if hits==session.d.hits:break
				var weight:=S.weight(session.d.bag)
				var due:float=session.d.money+smelter.bill+S.weight(smelter.stock)
				if weight>=session.value("bag")-.002 or due+weight>=budget:await batch("transport")
				if due+weight>=budget:
					while S.weight(smelter.stock)>EPS and failed=="":await _advance()
					if session.d.money<budget and smelter.bill>.001:await batch("transport_pay")
	if not check(session.d.money>=budget,"на сани не накопили "+str(session.d.money)):return
	await state("transport_earned")
	await reload_game()

func deliver_sled():
	if failed!="":return
	await _walk(Vector3(4.6,.01,-610.2))
	var start:float=session.d.money
	_press("tech")
	await _advance(9)
	if not check(scene.ui.page=="vehicles","раздел техники"):return
	scene.ui._action("call",0)
	await _advance(11)
	if not check(not session.vehicle(0).is_empty() and absf(start-session.d.money-C.VEHICLES[0][1])<.001,"покупка саней"):return
	print("Сани у двери ",session.vehicle(0).pos)
	await _aim(session.vehicle(0).pos+Vector3.UP*.65)
	await state("sled_arrived")
	await reload_game()

func uncover(i:int)->void:
	var at:=Ch.Wire.center(i)
	await _walk(Vector3(4.68,.0,at.z))
	var stand:=Vector3(3.72,.0,at.z)
	await _walk(stand)
	await _aim(at)
	await _advance(12)
	await state("frozen_"+str(i+1))
	for n in 14:
		if failed!="" or session.d.chapter.trace.has(i):break
		await takeaway(i)
		if failed!="":return
		if player.position.distance_to(stand)>.53:await _walk(stand)
		var point:=Ch.Wire.obstacle(i,scene.route.fields[i])
		await _aim(point if n>0 and point!=Vector3.ZERO else at)
		await _advance(9)
		var hits:int=session.d.hits
		await cut()
		if hits==session.d.hits:
			await _walk(stand-Vector3(.34,0,0))
			await _aim(at)
			await cut(true)
	if not check(session.d.chapter.trace.has(i),"вскрытие контакта № %d"%(i+1)):return
	await _aim(at)
	await _advance(33)
	await state("exposed_"+str(i+1))
	var kg:float=session.d.mined
	if rope and i in [20,65] and S.weight(session.d.bag)>.0001:
		await takeaway(i,true)
		await _aim(at)
		await _advance(8)
	if i==6 or (rope and i in [20,65]):
		if not check(_tag()=="wire_bay","доступен контакт %d, вместо него %s"%[i+1,_tag()]):return
		_press("interact")
		await _advance(24)
		if i==6:
			if not check(scene.ui.page=="evidence","открытый конверт"):return
			await _snap("under_glass")
			_press("menu")
		elif i==20:check(session.d.chapter.fork,"рычаг у № 021")
		else:check(session.d.chapter.bypass,"рычаг у № 066")
	if reel:reel.stop()
	check(absf(kg-session.d.mined)<.00001,"состояние само не прибавляет лёд")
	await reload_game()
	if failed!="":return
	check(session.d.chapter.trace.has(i),"клеймо сохранилось")
	if rope and i in [31,99] and S.weight(session.d.bag)>.0:await takeaway(i,true)
	await _walk(Vector3(4.68,.0,at.z))

func take_plug()->void:
	var clue=scene.route.services[99].clue
	var before:float=session.d.money
	await _aim(clue.jack_point(2))
	await _advance(24)
	await state("tape_mark")
	if not check(_tag()=="patch_jack" and player.cross.collider.get_meta("device_id")==2,"клавиша метки"):return
	_press("interact")
	await _advance(25)
	if not check(session.d.chapter.tape_mark==Ch.Wire.CALL_MARK and not scene.chapter.cinematic,"подготовили ленту"):return
	await _aim(clue.jack_point(0))
	await _advance(28)
	await state("jack_left")
	if not check(_tag()=="patch_jack" and player.cross.collider.get_meta("device_id")==0,"есть оба гнезда"):return
	check(not session.d.chapter.contact_help and session.d.chapter.misses==0,"нет ответа до выбора гнезда")
	if "exact" not in args:
		_press("interact")
		await _advance(55)
		check(session.d.money==before and not Ch.may_start(session.d) and session.d.chapter.misses==1,"попытка без траты")
		check(clue.console.fault.visible and not clue.console.plugs[0].visible and not clue.console.plugs[1].visible and clue.console.status.text=="ОТБОЙ","общая лампа отбоя")
		check(session.d.chapter.contact_hint==0 and scene.ui._line_focus(99,session.d.chapter)<0,"отбой не указывает на гнездо")
		await _snap("failed_jack")
		await reload_game()
		if not check(session.d.chapter.receiver==0 and session.d.chapter.misses==1 and session.d.chapter.tape_mark==Ch.Wire.CALL_MARK,"повтор после перерыва"):return
	await _aim(scene.route.services[99].clue.jack_point(1))
	await _advance(17)
	await state("jack_right")
	check(scene.route.services[99].clue.console.fault.visible==("exact" not in args),"индикатор после попытки")
	if not check(_tag()=="patch_jack" and player.cross.collider.get_meta("device_id")==1,"гнездо по оттиску"):return
	if "exact" in args:check(not session.d.chapter.phone_help and not session.d.chapter.contact_help and not session.d.chapter.near and session.d.chapter.misses==0,"оба решения без ошибок и указателей")
	_press("interact")
	if not check(scene.chapter.cinematic and scene.chapter.f.id=="exchange","воспроизведение"):return
	await film()
