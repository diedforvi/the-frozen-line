extends "res://tests/link_run.gd"
## Два пути с нуля, без правки состояния. Вручную режем лёд обеих дверей
## штатным контроллером, в ресторан идём вдоль пути, с грузом возвращаемся
## через карту только к открытым точкам. Время в кадрах отделено от времени
## работающего мира. Позиции известны заранее, это не замер новичка.
const Phone=preload("res://story/telephone.gd")
const Ch=preload("res://core/chapter.gd")
var args:=OS.get_cmdline_user_args()
var fast:=false
var sled:=false
var deposits:=0
var seen:={}
var detours:=0
var speech:=[]
var recorder:={}
var shot_tick:=0
var manual_panel:=false

func go()->void:
	Engine.max_fps=0
	explore="look" in args
	fast="skip" in args
	sled="sled" in args
	graphical=DisplayServer.get_name()!="headless"
	profile="chapter_play_%s_%s_%d"%["look" if explore else "mine","skip" if fast else "film",root.size.y]
	if sled:profile+="_sled"
	folder="res://.cache/episode/views/"+profile+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	seed(7868)
	scene=load("res://main.tscn").instantiate()
	scene.test_mode=true
	root.add_child(scene)
	scene.run.save_path="user://"+profile+".sav"
	scene.prefs.save_path="user://"+profile+".cfg"
	scene.prefs.defaults()
	scene.prefs.opts.autosave=true
	scene.prefs.assign("interact",KEY_F)
	scene.menu_command("restart")
	session=scene.run
	player=scene.player
	smelter=session.d.stations[0]
	started=Time.get_ticks_msec()
	goal=2
	await normal()
	_release()
	_flush()
	var f=FileAccess.open(folder+"review.json",FileAccess.WRITE)
	f.store_string(JSON.stringify({"version":ProjectSettings.get_setting("application/config/version"),"mode":profile,
		"events":checkpoints,"stages":stage_points,"road":road,"extra":extra,"loads":saved_count,"end":_now(),
		"filmed":seen,"frames":shot_tick,"calls":speech,"checks":checks,"returns":detours,"errors":failed,"mass":session.d.production},"\t"))
	f.close()
	print(profile," · ",checks," проверок, ",detours," возвратов, ",saved_count," загрузок   ",failed)
	print("Сцены ",seen.size(),"   %.2f с в сценах, %.2f с в мире   "%[shot_tick/60.,session.d.elapsed],"  эфир ",speech)
	if not failed.is_empty():
		printerr("НЕУДАЧА ",failed," · ",player.position," ",scene.prompt()," ",player.cross)
		await _snap("error")
		quit(2)
		return
	scene._exit_clean()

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
	if not check(scene.ui.page=="" and session.d.marker==31 and not scene.can_travel(31),"до разведки только отметка"):return
	await reload_game()
	if sled:await earn_transport()
	await _walk(Vector3(4.6,.01,4.7))
	if sled:await deliver_sled()
	await _walk(Vector3(4.6,.01,-614.2))
	if not check(scene.can_travel(31) and C.index_at(player.position.z)==31,"до ресторана дошли"):return
	await state("restaurant")
	await visit(31)
	if failed!="":return
	await take_phone()
	if failed!="":return
	if sled:
		var contents:Array=session.vehicle(0).stock.duplicate()
		if not check(S.weight(contents)>0. and deposits>0 and detours==0,"груз в санях, нет рейсов через карту"):return
		await reload_game()
		if not check(session.vehicle(0).stock==contents,"сохранение груза по сортам"):return
		print("Сани   %d остановок  "%deposits,contents)
	if not check(session.d.chapter.answer and Ch.may_start(session.d) and not Ch.held(session.d),"получен ответ"):return
	await reload_game()
	if not check(session.d.chapter.answer and not session.d.chapter.crew_hold,"сохранение ответа"):return
	await _advance(29)
	await state("completed")
	_press("worklog")
	await _advance(6)
	if scene.ui.page!="casebook":scene.ui._action("casebook",null)
	await _advance(5)
	if not check(scene.ui.page=="casebook" and scene.ui._case_pages().size()==3,"вся глава доступна"):return
	await _snap("case_3")
	for id in ["switch","phone"]:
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
	await _advance(700)
	if not check(not scene.chapter.cinematic and session.d.chapter.heard.has("complete"),"итог в эфире"):return
	if not check(session.d.chapter.heard.has("water"),"первое поступление на счёт"):return
	if not check(session.d.chapter.heard.has("wheels"),"открытый вагон нельзя сдвинуть"):return
	await reload_game()
	await state("freedom")
	check(session.d.chapter.radio.is_empty(),"очередь сыграна один раз")

func take_phone():
	var c:=Vector3(0.,0.,-620.)
	await _aim(c+Phone.NEAR)
	await _advance(14)
	await state("near_line")
	if not check(_tag()=="handset" and player.cross.collider.get_meta("device_id")==0,"местный"):return
	_press("interact")
	await _advance(45)
	if not check(session.d.chapter.near and not session.d.chapter.answer,"не та линия"):return
	await reload_game()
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
			ripple(KEY_E,true)
			ripple(KEY_E,false)
			await _advance(24)
			if not check(m.frozen and m.now==at,"бывшая кнопка не звонит"):return
			await _snap("dial")
			await restore_film()
			if failed!="":return
			ripple(KEY_F,true)
			ripple(KEY_F,false)
			dialled=true
		if m.lever() and not lever:
			await _advance(19)
			if not check(m.now==m.Cuts.SEIZED_AT,"до команды только захват рукояти"):return
			await _snap("pull_before")
			ripple(KEY_F,true)
			await _advance(31)
			ripple(KEY_F,false)
			var at:float=m.now
			await _advance(15)
			if not check(at>.1 and m.now==at and not session.d.chapter.panel,"не отпустился и не замкнулся сам"):return
			await _snap("pull_partial")
			await restore_film()
			if failed!="":return
			await _advance(13)
			if not check(m.now==at,"рубильник сохранился на месте"):return
			ripple(KEY_F,true)
			lever=true
		if not replay and label=="other" and m.now>3.44 and not paused:
			await restore_film()
			paused=true
			if not check(not session.d.chapter.answer,"до конца нет допуска"):return
		if not replay and not recorder.has(label) and m.now>=m.end_time*.58:
			recorder[label]=true
			await _snap("story_"+label)
		await _advance()
	if lever:ripple(KEY_F,false)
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

func takeaway(i:int,force:bool=false):
	if i!=31:
		await super.takeaway(i,force)
		return
	if failed!="" or S.weight(session.d.bag)<.0001 or (not force and S.weight(session.d.bag)<session.value("bag")-.002):return
	if sled:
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
	await rail(31)
	await _walk(location(i))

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
