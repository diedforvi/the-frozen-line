extends "res://tests/tutorial.gd"
## Два ветвления от настоящих точек сохранения. Ничего не зачисляем вручную.
## Игрок находит лису, подходит к Вере с лопаткой, принимает решение.
## После 240-й секунды ищет почту, а затем проверяет три способа расчёта.
var fork_fox:=""
var fork_mail:=""
var parcel_id:=-1
var fox_funds:=.0
var mail_funds:=.0
var crystal_count:=0
var parcel_value:=0
var handoff:={}
var charges:=[]

func go()->void:
	graphical=DisplayServer.get_name()!="headless"
	profile="receipts_"+(str(root.size.y) if graphical else "logic")
	folder="res://.cache/"+profile+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	scene=load("res://main.tscn").instantiate()
	scene.test_mode=true
	root.add_child(scene)
	root_slot="user://"+profile
	fork_fox=root_slot+"_fox.sav"
	fork_mail=root_slot+"_mail.sav"
	scene.run.save_path=fork_fox
	scene.prefs.defaults()
	scene.prefs.save_path=root_slot+".cfg"
	scene.begin(false)
	scene.run.transaction.connect(func(row):charges.append([row.id,row.label,row.amount,row.balance]))
	_update()
	started=Time.get_ticks_msec()
	await _advance(20)
	goal=2
	if "repeat" not in OS.get_cmdline_user_args():
		await _tour()
		if failed=="":await envelope()
	if failed=="":
		for mode in ["open","mail","timur"]:
			if failed=="":await hand(mode)
	_release()
	var data:={"checks":tests,"loads":saved_count,"clicks":menu_clicks,"steps":full_report,"costs":charges,"results":handoff,"error":failed}
	var log_file:=FileAccess.open(folder+"review.json",FileAccess.WRITE)
	log_file.store_string(JSON.stringify(data,"\t"))
	log_file.close()
	print("Багаж ",tests," проверок, ",saved_count," загрузок, ",menu_clicks," выборов, ",handoff," ",failed)
	if failed!="":
		await _snap("error")
		printerr(failed)
		quit(2)
	else:scene._exit_clean()

func fork(source:String,mode:String)->void:
	if failed!="":return
	session.save_path=source
	if not expect(scene.begin(true),"загружается развилка "+mode):return
	_update()
	saved_count+=1
	session.save_path=root_slot+"_"+mode+".sav"
	await _advance(22)

func at_desk()->void:
	if failed!="":return
	await via([AT_TRACK,[9.814,3.994],FRONT])
	if not _local().state.door.get("clock",false):await visit("clock")
	await via([SPOT,[14.206,-.374]])
	for k in 128:
		if _district().residents.vera.who.job in ["log","check"]:break
		await _advance(12)

func to_track()->void:
	await via([SPOT,FRONT,[9.814,3.994],AT_TRACK,STAND])

func _stage(next:int)->void:
	if not expect(session.d.tools==[0] and session.d.cars[0].get("loot",false),"начальный инструмент и чемодан"):return
	fox_funds=session.d.money
	var initial:int=session.d.crystals
	await via([[.0,5.803],[.0,-4.52]])
	await _use("handle_cache",L.latch(0),"secret","secret")
	await _walk(Vector3(.0,.0,-6.64))
	await _use("box_fox",L.bonus(0),"bonus","bonus")
	if failed!="":return
	expect(session.d.money==fox_funds and session.d.crystals-initial==2,"нет преждевременной выплаты")
	expect(S.Post.has_fox(session.d) and session.d.relics[7]==1,"открытие и экземпляр")
	await mark("found")
	_press("pack")
	await click("group",4)
	expect(not scene.ui.fox_note().contains("компас") and not scene.ui.fox_note().contains("152"),"карточка хранит интригу до сделки")
	await mark("inventory")
	await click("personal_visit","vera")
	expect(scene.ui.page=="" and _local().state.guide=="vera","указатель по запросу")
	await via([[.0,5.827],STAND])
	await mark("to_vera")
	await at_desk()
	if failed!="":return
	expect(session.d.tools==[0] and not _local().state.grid and not _local().state.known.has("vera"),"не покупали скребок, не работали на станции")
	await mark("desk")
	expect(scene.save_game(),"изначальная точка сделки")
	for mode in ["kept","traded","sold"]:
		if failed=="":await contract(mode)
	if failed!="":return
	extra+=152.
	await to_track()
	if failed!="":return
	await super(next)
	await _advance(13)
	await mark("after_purchase")
	_press("pack")
	await click("group",3)
	await mark("account")
	_press("pack")

func contract(mode:String)->void:
	await fork(fork_fox,mode)
	if failed!="":return
	await visit("vera","intro_"+mode)
	expect(_local().state.guide=="","метка снимается при разговоре")
	await reply("fox")
	await mark("recognition")
	await reply("fox_star")
	await mark("memory")
	await reply("fox_terms")
	expect(scene.ui.fox_note().contains("компас") and scene.ui.fox_note().contains("152"),"условия сделки в рюкзаке после разговора")
	await mark("offer")
	expect(absf(session.d.money-fox_funds)<EPS and session.d.tools==[0],"Вера сделала предложение до первой покупки")
	if mode=="sold":
		await reply("leave")
		await checkpoint("pending")
		expect(scene.ui.fox_note().contains("компас") and scene.ui.fox_note().contains("152"),"условия сохранены после загрузки")
		expect(S.Post.has_fox(session.d) and absf(fox_funds-session.d.money)<EPS,"думаем без оплаты")
		await visit("vera")
		await reply("fox")
	await reply("fox_"+mode)
	await mark(mode)
	expect(not _local().reply("fox_"+mode),"повторный клик")
	await reply("leave")
	if failed!="":return
	var gain:=152. if mode=="sold" else 0.
	expect(absf(session.d.money-fox_funds-gain)<EPS and session.d.personal.fox==mode,"итог договора "+mode)
	await mark("result_"+mode)
	await checkpoint("loaded_"+mode)
	expect(session.d.relics.get(7,0)==1 and S.Post.has_fox(session.d)==(mode=="kept"),"память о находке отдельно от владения")
	expect(absf(session.d.money-fox_funds-gain)<EPS and session.d.personal.fox==mode,"разовая выплата")
	await visit("vera")
	if mode=="kept":
		await reply("fox")
		expect(not _local().reply("fox_kept"),"прежнее решение неизменно")
	else:expect(not _local().reply("fox"),"только на руках")
	await reply("leave")
	if mode=="traded":
		expect(S.Post.for_route(scene).is_empty(),"компас отключён")
		_press("light")
		await _advance(8)
		expect(not S.Post.for_route(scene).is_empty(),"компас со светом")
		_press("pack")
		await click("group",4)
		await mark("compass")
		await click("compass",2)
		_press("pack")
		await checkpoint("compass_mail")
		expect(session.d.personal.compass==2 and session.d.lantern and S.Post.for_route(scene).is_empty(),"режим до появления почты")
	if mode=="sold":
		await via([[13.853,-1.264],[13.987,-2.262]])
		await _aim(Vector3(12.81,1.31,-2.323))
		await mark("window")
		await _walk(Vector3(14.206,.0,-.374))
	handoff[mode]={"income":session.d.money-fox_funds,"money":session.d.money,"stamp":session.d.elapsed,"fox":session.d.personal.fox,
		"memento":_district().mementos.shown}
	expect((_district().mementos.shown&1)==(0 if mode=="kept" else 1),"фигурка на подоконнике")

func envelope()->void:
	await _walk(Vector3(4.047,.0,5.966))
	await _aim(Vector3(5.1,.3,8.35))
	await _advance(10)
	var wait:=floori((239.75-session.d.elapsed)*60.)
	if not expect(wait>15,"до появления первой почты"):return
	await _advance(wait)
	expect(session.d.events.is_empty(),"до 240 с нет посылок")
	_press("pack")
	var snapshot:Dictionary=session.d.duplicate(true)
	await _advance(126)
	expect(session.d==snapshot,"пауза перед порывом")
	_press("pack")
	await _advance(26)
	if not expect(session.d.events.size()==1,"первое отправление в 240 с"):return
	var job:Dictionary=session.d.events.front()
	expect(absf(job.issued-240.)<.036 and job.cash==90+session.rank()*session.rank()*85,"срок и вознаграждение")
	var here:Vector3=job.pos
	await _aim(here+Vector3.UP*.358)
	await mark("uncover")
	await _advance(214)
	if here.z<4.:await _walk(Vector3(4.992,0.,here.z+1.66))
	else:await _walk(Vector3(5.025,0.,here.z-1.66))
	await _aim(here+Vector3.UP*.277)
	await _advance(9)
	await mark("mailer")
	if not expect(_tag()=="event","попадание в свёрток"):return
	parcel_id=job.id
	var previous:float=session.d.money
	var cached:Dictionary=player.cross
	_press("interact")
	expect(player.cross.is_empty() and player.probe.is_empty(),"лучи сброшены в момент подбора")
	await _advance(12)
	expect(not is_instance_id_valid(cached.collider_id),"отправления больше нет в мире")
	# Отдельная страховка для любого другого исчезающего объекта, в том числе
	# при выгрузке секторов в том же кадре. Проверяем устаревшие попадания.
	player.cross=cached
	player.probe=cached
	expect(player.cross.is_empty() and player.probe.is_empty(),"удалённое тело не доступно интерфейсу")
	expect(not "Поднять потерянную почту" in scene.prompt(),"действие не повторяется в диалоге")
	await mark("letter")
	expect(session.d.money==previous and session.d.personal.cargo.size()==1 and session.d.events.is_empty(),"никакой выплаты за подбор")
	await reply("leave")
	await checkpoint("pocket_loaded")
	expect(not S.Post.letter(session.d,parcel_id).is_empty() and not scene.events.has(parcel_id),"отправление убрано из мира")
	_press("pack")
	await click("group",4)
	await mark("post")
	_press("pack")
	await _walk(Vector3(4.95,0.,5.73))
	await _walk(STAND)
	expect(scene.logistics.port_at(player.position)==0,"лоток работает")
	session.save_path=fork_mail
	expect(scene.save_game(),"доставка на выбор")

func hand(mode:String)->void:
	await fork(fork_mail,"post_"+mode)
	if failed!="":return
	if not expect(session.d.personal.cargo.size()==1,"письмо осталось в рюкзаке"):return
	parcel_id=session.d.personal.cargo[0].id
	parcel_value=session.d.personal.cargo[0].cash
	mail_funds=session.d.money
	crystal_count=session.d.crystals
	var before:=all_mass()
	_press("pack")
	await click("group",4)
	if mode=="timur":
		await click("personal_visit","timur")
		await via([AT_TRACK,[8.747,-4.],[10.849,-7.21],CROSS])
		await to_square()
		await enter_shop()
		if failed!="":return
		await _walk(Plan.at(16.524,.0,-10.217))
		await _advance(46)
		await visit("timur","recipient")
		await reply("post_show")
		await mark("ready_to_give")
		await reply("post_give")
		await mark("delivered")
		expect(not _local().reply("post_give"),"двойное подтверждение")
		await reply("leave")
		await visit("timur")
		expect(not _local().reply("post_show"),"посылка передана")
		await reply("leave")
	else:
		await click("personal_note",parcel_id)
		await mark("before_"+mode)
		await reply("post_send" if mode=="mail" else "post_open")
	if failed!="":return
	await mark(mode+"_paid")
	await checkpoint("reloaded_"+mode)
	expect(session.d.personal.cargo.is_empty() and session.d.events.is_empty(),"письмо отсутствует")
	check_mass(before)
	expect(absf(session.d.money-mail_funds-parcel_value)<EPS and session.d.crystals-crystal_count==2,"прежняя стоимость")
	expect(not S.Post.resolve(session,parcel_id,mode) and not S.Post.resolve(session,parcel_id,"open"),"повтор не оплачен")
	expect(session.d.personal.deliveries[0]==(0 if mode=="open" else 1),"счётчик адресата")
	handoff[mode]={"income":session.d.money-mail_funds,"money":session.d.money,"stamp":session.d.elapsed,"memento":_district().mementos.shown,"ledger":session.d.ledger.back()}
