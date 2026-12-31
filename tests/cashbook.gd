extends "res://tests/station_trip.gd"
## Экономическая раскладка с заданным сырьём, старым слотом и нагрузкой
## от водовозов. Отдельно обычный игровой маршрут находится в receipt.gd.
var page_count:=0

func go()->void:
	graphical=DisplayServer.get_name()!="headless"
	profile="cashbook_"+(str(root.size.y) if graphical else "logic")
	folder="res://.cache/"+profile+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	scene=load("res://main.tscn").instantiate()
	scene.test_mode=true
	root.add_child(scene)
	scene.run.save_path="user://"+profile+".sav"
	scene.prefs.defaults()
	scene.prefs.save_path="user://"+profile+".cfg"
	scene.begin(false)
	session=scene.run
	player=scene.player
	smelter=session.d.stations[0]
	started=Time.get_ticks_msec()
	await _advance(20)
	await six()
	if failed=="":await series()
	if failed=="":await migration()
	if failed=="":await post_bag()
	if failed=="":
		print("Счёт ",tests," проверок, ",saved_count," загрузок, ",menu_clicks," действий. Ошибок 0.")
		scene._exit_clean()
	else:
		printerr(failed)
		await _snap("error")
		quit(2)

func capture(id:String)->void:
	await _advance(9)
	if not graphical:return
	await _snap(id)
	for b in scene.ui.buttons:
		expect(Rect2(Vector2.ZERO,scene.ui.size).encloses(b[0]),"кнопка за краем "+str(b[1]))
	page_count+=1

func six()->void:
	var d:Dictionary=session.d
	d.progress[0]=.005
	d.bag[0]=34.
	expect(S.move_stock(d.bag,smelter.stock,34.)==34.,"вся порция передана")
	await _advance(230)
	expect(absf(smelter.bill-34.)<.0001 and absf(smelter.water-34.)<.0001,"вода 34 л")
	session.sell(smelter)
	expect(absf(d.money-34.)<.0001 and d.ledger.back().label=="Продажа воды","34 ₽ попали в выписку")
	await capture("water")
	expect(S.Waybill.first_ramp(session,0),"премия за трап")
	session.find_in_car(0)
	await capture("two")
	session.find_in_car(0,true)
	await capture("found")
	expect(d.ledger.size()==3 and d.personal.fox=="held" and d.relics.get(7,0)==1,"не продано")
	expect(absf(d.money-97.)<.001,"сумма до продажи")
	_press("pack")
	await click("group",4)
	await capture("pocket")
	await click("personal_album",null)
	await capture("archive")
	scene.close_menu()
	var pid:int=d.next_id
	d.next_event=.0
	await _advance(4)
	expect(d.events.size()==1 and d.events[0].cash==90,"старая цена посылки")
	scene._take_event(pid)
	expect(d.money<97.001 and d.personal.cargo.size()==1,"подъём без выплаты")
	await capture("label")
	await reply("leave")
	_press("pack")
	await click("group",4)
	await click("thing",pid)
	await capture("paper")
	await click("personal_note",pid)
	await reply("post_open")
	expect(not S.Post.resolve(session,pid,"open") and d.personal.opened==1,"повторное вскрытие запрещено")
	expect(S.Waybill.collect(session,0),"накладная")
	expect(not S.Waybill.collect(session,0) and not S.Waybill.first_ramp(session,0),"повторный сбор отклонён")
	expect(absf(d.money-219.)<.001,"деньги до договора")
	_local().open("vera")
	scene.open_menu("dialogue")
	await reply("fox")
	await reply("fox_star")
	await reply("fox_terms")
	await reply("fox_sold")
	expect(not _local().reply("fox_sold") and not S.Post.offer_fox(session,"sold"),"нет двойного согласия")
	await reply("leave")
	expect(absf(d.money-371.)<.0001 and d.ledger.size()==6 and d.personal.fox=="sold","371 ₽ за шесть выплат")
	await capture("sale")
	_press("store")
	await click("cashbook",null)
	await capture("six")
	scene.close_menu()
	_press("store")
	await click("equip",1)
	if scene.ui.page!="":_press("store")
	await capture("spent")
	expect(absf(d.money-91.)<.0001 and absf(d.earned-371.)<.0001 and d.tool==1,"скребок за 280")
	session.find_in_car(0,true)
	_press("pack")
	await click("group",3)
	await capture("seven")
	print("Зачислено ",d.earned," остаток ",d.money," операции ",d.ledger)
	for j in 7:expect(absf(d.ledger[j].amount-[34.,25.,38.,90.,32.,152.,-280.][j])<.001,"строка "+str(j))
	_press("pack")
	var old:Array=d.ledger.duplicate(true)
	await reload_game()
	expect(session.d.ledger==old and session.d.personal.fox=="sold","неизменная выписка и статус лисы")
	expect(not S.Post.offer_fox(session,"sold") and not S.Post.resolve(session,pid,"open"),"повтор при загрузке запрещён")
	expect(session.d.relics[7]==1 and absf(session.d.money-91.)<.001,"денежная сверка при загрузке")

func series()->void:
	var d:Dictionary=session.d
	for i in 1800:
		d.elapsed+=1./60.
		smelter.water=.017
		smelter.bill=.017
		session.sell(smelter,true)
		expect(scene.ui.cash_rows.size()<=2,"не более двух всплывающих строк")
	expect(d.ledger.size()==9 and absf(d.money-121.60)<.00001,"30 секунд, 2 группы автоматических начислений")
	var z:float=d.money
	session.refund(75.,"Возврат · Перегрузочный пункт",1)
	expect(absf(d.money-z-75.)<.001 and d.ledger.back().kind=="refund","возврат отдельно")
	smelter.water=1.
	smelter.bill=1.
	session.sell(smelter,true)
	await capture("group")
	expect(d.ledger.size()==11,"возврат разрывает период")
	_press("pack")
	await click("group",3)
	await capture("serving")
	_press("pack")
	for i in 133:
		session.earn(1.,"Пробная запись %d"%i,"other",i)
	expect(d.ledger.size()==S.Ledger.CAPACITY and d.ledger.back().id==144 and d.ledger.front().id==49,"скользящее окно")
	_press("pack")
	await click("group",3)
	for j in 11:await click("cash_step",8)
	expect(scene.ui.lines_from==88,"самая ранняя страница")
	_press("pack")
	await reload_game()
	expect(session.d.ledger.size()==96 and session.d.ledger.front().id==49 and absf(session.d.ledger.back().balance-session.d.money)<.00001,"загрузка длинной выписки")

func migration()->void:
	var d:Dictionary=session.d
	var balance:float=d.money
	var total:int=d.crystals
	var stamp:int=d.events.size()
	var pid:int=d.next_id
	d.next_id+=1
	d.events.append({"id":pid,"pos":Vector3(4.,0.,6.),"cash":90})
	for key in ["personal","ledger","tutorial"]:d.erase(key)
	if not expect(session.write_save() and scene.begin(true),"старый формат загружается"):return
	session=scene.run
	player=scene.player
	smelter=session.d.stations[0]
	saved_count+=1
	d=session.d
	expect(d.personal.fox=="settled" and d.ledger.is_empty() and d.relics[7]==1,"оплаченная коллекция без выдуманной истории")
	expect(not S.Post.offer_fox(session,"sold") and not S.Post.offer_fox(session,"traded"),"старый экземпляр оплачен")
	session.find_in_car(0,true)
	expect(d.crystals==total and d.money==balance,"сохранены исходные суммы")
	_local().open("vera")
	expect(not _local().reply("fox"),"исчезает возможность повторной продажи")
	_local().reply("leave")
	expect(d.events.size()==stamp+1 and d.events.back().to==0,"миграция старой почты")
	expect(S.Post.take_parcel(session,pid).cash==90,"прежняя стоимость")
	expect(not S.Post.resolve(session,pid,"vera"),"адрес другой")
	expect(S.Post.resolve(session,pid,"timur") and not S.Post.resolve(session,pid,"timur"),"одна доставка")
	await reload_game()
	expect(absf(session.d.money-balance-90.)<.00001 and session.d.crystals-total==2 and session.d.personal.deliveries==[1,0],"разовая оплата после загрузки")

func post_bag()->void:
	# Отдельная нагруженная почта. Доступные кнопки, выбор адресата и
	# проверку однократности проходим уже после переподключения к партии.
	session.save_path="user://"+profile+"_mailbag.sav"
	if not expect(scene.begin(false),"новый почтовый маршрут"):return
	player=scene.player
	smelter=session.d.stations[0]
	await _advance(20)
	for i in 13:
		var job:={"id":session.d.next_id,"cash":90,"pos":Vector3(8.,0.,5.-20.*i)}
		session.d.next_id+=1
		S.Post.address(session.d,job)
		session.d.events.append(job)
		expect(not S.Post.take_parcel(session,job.id).is_empty(),"почтовая бирка "+str(i))
	await reload_game()
	var d:Dictionary=session.d
	expect(d.personal.cargo.size()==13 and d.money==0. and d.next_id==14,"13 отправлений без выплат")
	_press("pack")
	await click("group",4)
	await click("bag_turn",5)
	expect(scene.ui.bag_from==5 and scene.ui.parcel_selected==6,"вторая страница")
	await click("bag_turn",5)
	await capture("page3")
	expect(scene.ui.bag_from==8 and scene.ui.parcel_selected==9,"последняя страница")
	await click("thing",13)
	await click("personal_visit","timur")
	expect(scene.ui.page=="" and _local().state.guide=="timur" and _local().state.guide_for==13,"адресат последнего отправления")
	await reload_game()
	d=session.d
	expect(_local().state.guide=="timur" and _local().state.guide_for==13,"указатель пережил загрузку")
	_press("pack")
	await click("group",4)
	await click("personal_note",1)
	await reply("post_open")
	expect(_local().state.guide=="timur" and d.money==90.,"посылка тому же человеку с другим номером")
	_press("pack")
	await click("group",4)
	await click("bag_turn",5)
	await click("bag_turn",5)
	await click("thing",13)
	await click("personal_note",13)
	await reply("post_open")
	expect(_local().state.guide=="" and d.money==180.,"передумали по дороге")
	await reload_game()
	d=session.d
	expect(d.personal.cargo.size()==11 and not S.Post.resolve(session,13,"timur") and not S.Post.resolve(session,1,"mail"),"вскрыто и сохранено")
	expect(_local().state.guide=="" and d.personal.opened==2,"указатель снят")
	scene.ui.clear_receipts()
	smelter=d.stations[0]
	smelter.water=1.
	smelter.bill=1.
	smelter.network=1.
	d.network_litres=19999.
	session.sell(smelter,true)
	expect(d.network_contracts==1 and d.money==2681. and d.ledger.back().amount==1.,"цистерна с автоматической продажей")
	expect(scene.ui.cash_rows.size()==2 and scene.ui.cash_rows[0].entry.kind=="tank" and scene.ui.cash_rows[1].entry.kind=="auto","обе причины одновременно видимы")
	await capture("bonus")
	var marker:Dictionary=d.ledger.back()
	for j in 35:
		d.elapsed+=.1
		smelter.water=.4
		smelter.bill=.49
		session.sell(smelter,true)
		expect(scene.ui.cash_rows.size()==2 and scene.ui.cash_rows[0].entry.kind=="tank" and scene.ui.cash_rows[1].entry.id==marker.id,"продажа не затирает премию")
	await capture("bonus_group")
	await reload_game()
	expect(session.d.network_contracts==1 and is_equal_approx(session.d.money,2698.15) and scene.ui.cash_rows.is_empty(),"после загрузки нет повторных уведомлений")

