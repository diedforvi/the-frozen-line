extends "res://tests/halts_run.gd"
## Воспроизведение в отдельных процессах с одним тестовым HOME.
## -- write, затем -- resume [номера слотов]. Без графики используем F5,
## в окне нажимаем кнопку сохранения. Для проверки закрытия окна
## -- close 6 пишет открытый слот 6 в 106, -- resume 106 читает результат.
## -- bounds проверяет расстояния, приоритет сцены и ошибку записи.
const Course=preload("res://station/course.gd")
const Slots=preload("res://core/slots.gd")
const CASES:=[
	"", "vera_first","vera_before","vera_paid","vera_archive","fox_seen","fox_before","fox_after",
	"timur_first","timur_mittens","timur_before","timur_paid",
	"log","log_archive","radio_archive","radio_signal","key_partial","key_ready","log_rule",
	"tower","manifest","box0","box2","box1","taken","bench","board","yard","jig","parcel","send"]
var local
var income:=[]
var items:=[]
var sounds:=[]

func _go()->void:
	var mode:=args[0] if not args.is_empty() else "write"
	var label:="%dx%d"%[root.size.x,root.size.y] if render else "logic"
	profile="user://iney_conversation/"+label+"/"
	folder="res://.cache/iney_conversation/"+label+"/"+mode+"/"
	for path in [folder,profile]:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path))
	print("HOME=",OS.get_environment("HOME")," user=",OS.get_user_data_dir()," profile=",profile)
	game=load("res://main.tscn").instantiate()
	game.test_mode=true
	root.add_child(game)
	run=game.run
	game.prefs.save_path=profile+"prefs.cfg"
	game.prefs.defaults()
	game.prefs.opts.autosave=false
	game.prefs.opts.fullscreen=false
	game.prefs.opts.quality=0
	game.prefs.opts.caption_scale=1.35
	game.configure()
	expect(game.prefs.keys.save==KEY_F5,"Штатная клавиша F5")
	game.slots=Slots.new(profile+"route.sav")
	run.save_path=game.slots.file_for(1)
	run.sound.connect(func(cue:String):sounds.append(cue))
	run.transaction.connect(func(row:Dictionary):income.append(row.kind))
	run.possession.connect(func(id:int,_who:String,_what:String):items.append(id))
	match mode:
		"write":await _write()
		"bounds":await _bounds()
		"resume","close":
			var ids:=range(1,CASES.size())
			if args.size()>1:
				ids=[]
				for name in args.slice(1):ids.append(int(name))
			if mode=="close" and not expect(ids.size()==1,"Для закрытия нужен один номер"):ids=[]
			for id in ids:
				if not expect(id%100 in range(1,CASES.size()),"Номер слота"):break
				var ok:=await _restore(id)
				if not ok:continue
				if mode=="close":
					run.save_path=game.slots.file_for(100+id%100)
					game.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
					expect(game.pause_lock,"Игра приняла запрос закрытия окна")
					_on_disk(100+id%100)
					if failures==0:
						_report(mode)
						return
				else:await _continue(id%100)
		_:expect(false,"Неизвестный режим")
	_report(mode)
	game.queue_free()
	await process_frame
	await process_frame
	quit(1 if failures>0 else 0)

func _report(mode:String)->void:
	print("INEY_CONVERSATION mode=",mode," checks=",checks," failures=",failures)

func _state(d:Dictionary)->Dictionary:
	var s:Dictionary=d.outposts[0]
	var snapshot:={}
	for key in ["money","earned","crystals","records","ledger","personal","bag","relics","restored"]:
		snapshot[key]=d[key]
	for key in ["known","noted","heard","input","verified","calls","ring","terms_known","snow_star",
			"grid","part","coil","misses","guess","jig","yard","plate"]:
		snapshot[key]=s.get(key)
	return snapshot.duplicate(true)

func _bounds()->void:
	# Сравниваем границу для лица и журнала. После перемещения карточку
	# повторно восстанавливаем из неизменённого исходного файла.
	for id in [2,13]:
		var saved:=S.new()
		saved.save_path=game.slots.file_for(id)
		if not expect(saved.load_save() and not saved.from_backup,"Слот для проверки расстояния"):return
		run.save_path=saved.save_path
		if not expect(game.begin(true),"Возврат к собеседнику"):return
		var before:Dictionary=game.route.local.card.duplicate(true)
		var hash_before:=FileAccess.get_sha256(saved.save_path)
		run.save_path=profile+"missing/route.sav"
		_key(KEY_F5)
		expect(game.ui.talk_error_until>game.ui.clock and game.ui.talk_success_until<=game.ui.clock,"Ошибка записи видна в карточке")
		expect(game.route.local.card==before and not run.d.has("conversation"),"Ошибка не прерывает разговор")
		expect(FileAccess.get_sha256(saved.save_path)==hash_before,"Прежний слот не затронут")
		game.close_menu()
		var target:Vector3=game.route.land.station.residents.vera.person.head.global_position if id==2 else Course.NODES.log
		var eyes:Vector3=game.player.camera.global_position-game.player.position
		for distance in [4.85,5.15]:
			game.player.warp(target+Vector3.LEFT*distance-eyes,-PI*.5,.0)
			game.conversation.resume(game,saved.d.conversation.duplicate(true))
			expect((game.ui.page=="dialogue")==(distance<5.),"Дальность %s · %.2f м"%[CASES[id],distance])
			if distance<5.:expect(game.ui.talk_error_until<=game.ui.clock,"Ошибка записи не переносится в новый разговор")
			if game.ui.page!="":game.close_menu()
		# В изолированной копии две закладки. Основная сцена имеет приоритет.
		saved.d.chapter.line.offline=true
		saved.d.chapter.line.screen="gates"
		saved.save_path=game.slots.file_for(200+id)
		run.save_path=saved.save_path
		if not expect(saved.write_save() and game.begin(true),"Проверка двух закладок"):return
		expect(game.ui.page=="line" and not game.conversation.active,"Нет разговора поверх сцены")
		game.menu_command("line_close")
		await step(2)
		expect(game.ui.page=="" and not run.d.has("conversation"),"Нет отложенной реплики после сцены")

func _visit(id:String)->void:
	if failures:return
	var poses:={"vera":Vector3(10.131,.01,7.534),"timur":Course.Plan.at(16.524,.06,-10.217),
		"tower":Vector3(28.21,.01,-29.99),"bench":Vector3(27.47,.05,-9.96),
		"board":Vector3(14.53,.05,-2.68),"yard":Vector3(31.09,.01,8.096),
		"box0":Vector3(11.34,.01,6.64),"box1":Vector3(30.59,.01,2.067),"box2":Vector3(14.25,.01,-22.09),
		"log":Vector3(14.206,.06,-.374),"radio":Vector3(14.029,.06,1.192),"key":Vector3(10.931,.01,-8.818)}
	var p:Vector3=poses[id]
	var residents:Dictionary=game.route.land.station.residents
	var aim:Vector3=residents[id].person.global_position+Vector3.UP*1.438 if residents.has(id) else Course.NODES[id]
	var dir:Vector3=(aim-p-Vector3.UP*1.619).normalized()
	game.player.warp(p,atan2(-dir.x,-dir.z),asin(dir.y))
	await step(5)
	var cross:Dictionary=game.player.cross
	if not expect(cross.has("collider") and cross.collider.get_meta("point","")==id,"Луч к "+id):return
	press("interact")
	await step(3)
	expect(game.ui.page=="dialogue" and local.object==id,"Открыта карточка "+id)

func _select(code:String)->bool:
	for i in local.card.get("rows",[]).size():
		if local.card.rows[i][1]!=code:continue
		for j in 10:
			if game.ui.choice==i:return true
			_key(KEY_DOWN)
	return expect(false,"Нет кнопки "+code+" в "+str(local.card))

func _choose(code:String)->void:
	if failures or not _select(code):return
	_key(KEY_ENTER)
	await step(2)

func _on_disk(id:int)->void:
	var saved:=S.new()
	saved.save_path=game.slots.file_for(id)
	var tag:String=CASES[id%100]
	if not expect(saved.load_save() and not saved.from_backup,tag+" основной файл слота"):return
	var note:Dictionary=saved.d.get("conversation",{})
	if not expect(not note.is_empty(),tag+" закладка в файле"):return
	if local.object=="parcel":
		expect(note.get("letter")==local.parcel_id and note.get("option")==local.card.rows[game.ui.choice][1],tag+" номер и действие")
	else:
		expect(note.target==local.object and note.actor==local.actor and note.card==local.card,tag+" карточка на диске")
		expect(note.choice==game.ui.choice,tag+" выбор на диске")
	expect(_state(run.d)==_state(saved.d),tag+" деньги, вещи, задания и встречи на диске")
	expect(not run.d.has("conversation"),tag+" закладка только в файле")

func _save(id:int,focus_code:String)->void:
	if failures or not _select(focus_code):return
	_check_talk_card()
	await step(6)
	var tag:String=CASES[id]
	var old_card:Dictionary=local.card.duplicate(true)
	var old_choice:int=game.ui.choice
	expect(game.ui.talk_success_until<=game.ui.clock,tag+" не показывает сохранение от предыдущей карточки")
	run.save_path=game.slots.file_for(id)
	game.ui.save_flash=.0
	if render:
		await shot(tag)
		var rect:=Rect2()
		for b in game.ui.buttons:
			if b[1]=="talk_save":rect=b[0]
		if not expect(rect.has_area() and Rect2(Vector2.ZERO,game.ui.size).encloses(rect),tag+" кнопка в пределах окна"):return
		for b in game.ui.buttons:
			if b[1]=="answer":expect(not rect.intersects(b[0]),tag+" сохранение не задевает ответ")
		var e:=InputEventMouseButton.new()
		e.position=rect.get_center()
		e.button_index=MOUSE_BUTTON_LEFT
		e.pressed=true
		game._input(e)
		e.pressed=false
		game._input(e)
	else:_key(KEY_F5)
	if not expect(game.ui.save_flash>0. and game.ui.talk_success_until>game.ui.clock and game.ui.talk_error_until==.0,tag+" подтверждение сохранения"):return
	expect(game.ui.page=="dialogue" and local.card==old_card and game.ui.choice==old_choice,tag+" не меняются ответ и фокус")
	_on_disk(id)
	if render and id in [1,6,12,16]:await shot(tag+"_ok")
	print("Слот ",id," ",tag," ",local.object," → ",focus_code," · ",run.d.money," / ",run.d.crystals)

func _write()->void:
	if not expect(game.begin(false),"Начало новой игры"):return
	local=game.route.local
	await step(6)
	# Готовим только инвентарь и ракурсы. Предмет выдаёт обычный тайник.
	# Две посылки Тимуру проверяют передачу именно выбранного экземпляра.
	run.find_in_car(0,true)
	for cash in [90,175,430]:
		var parcel:={"id":run.d.next_id,"cash":cash,"pos":Vector3(8.,0.,5.)}
		run.d.next_id+=1
		S.Post.address(run.d,parcel)
		run.d.events.append(parcel)
		expect(not S.Post.take_parcel(run,parcel.id).is_empty(),"Получена почта")
	await _visit("vera")
	await _save(1,"post_show")
	await _choose("post_show")
	await _save(2,"post_give")
	await _choose("post_give")
	await _save(3,"again")
	await _choose("again")
	await _choose("air")
	await _choose("listen")
	await _save(4,"again")
	await _choose("again")
	await _choose("fox")
	await _save(5,"fox_star")
	await _choose("fox_star")
	await _choose("fox_terms")
	await _save(6,"fox_traded")
	await _choose("fox_traded")
	await _save(7,"leave")
	await _choose("leave")
	await _visit("timur")
	await _save(8,"tower_story")
	await _choose("tower_story")
	await _choose("mittens")
	await _save(9,"waits")
	await _choose("again")
	await _choose("post_show")
	await _save(10,"post_give")
	await _choose("post_give")
	await _save(11,"again")
	await _choose("leave")
	await _visit("log")
	await _save(12,"read_rule")
	await _choose("read_rule")
	await _save(18,"from_rule")
	await _choose("from_rule")
	await _choose("listen")
	await _save(13,"leave")
	await _choose("leave")
	await _visit("radio")
	await _choose("listen")
	await _save(14,"leave")
	await _choose("leave")
	# Доступ к местной линии подготовлен, импульсы задаёт сама игра.
	local.state.grid=true
	local.state.part=true
	local.state.coil=true
	await _visit("radio")
	await _choose("call")
	await step(56)
	await _save(15,"leave")
	await _choose("leave")
	await _visit("key")
	await _choose("call")
	await _choose("pulse"+local.answer()[0])
	await _save(16,"clear_key")
	for i in [1,2]:await _choose("pulse"+local.answer()[i])
	await _choose("confirm_key")
	await _save(17,"signal")
	await _choose("signal")
	await _visit("bench")
	await _save(28,"jig1")
	await _choose("leave")
	if failures or not expect(game.begin(false),"Начало проверки предметов"):return
	local=game.route.local
	local.state.seal=1
	await step(6)
	await _visit("tower")
	await _save(19,"papers")
	await _choose("papers")
	await _save(20,"copy1")
	await _choose("leave")
	await _visit("box0")
	await _choose("take_box")
	await _save(21,"leave")
	await _choose("leave")
	await _visit("box2")
	await _save(22,"take_box")
	await _choose("leave")
	await _visit("box1")
	await _choose("take_box")
	await _save(23,"unseal")
	await _choose("unseal")
	await _save(24,"leave")
	await _choose("leave")
	await _visit("bench")
	await _save(25,"fit")
	await _choose("fit")
	run.car_data(0).powered=true
	await _visit("board")
	await _save(26,"connect")
	await _choose("connect")
	await _visit("yard")
	await _save(27,"wire")
	await _choose("wire")
	if failures:return
	# Одна нераспечатанная посылка в двух ситуациях. Подготовленный
	# работающий лоток проверяет выбор при изменении числа кнопок.
	var job:={"id":run.d.next_id,"cash":90,"pos":game.player.position}
	run.d.next_id+=1
	S.Post.address(run.d,job)
	run.d.events.append(job)
	game._take_event(job.id)
	await _save(29,"post_open")
	await _choose("leave")
	run.car_data(0).open=true
	game.route.refresh_car(0)
	game.route.check_ramp(0)
	game.player.warp(Vector3(4.88,.01,5.75),1.57,.0)
	await step(6)
	if not expect(game.route.ramp_blocked(0) and game.logistics.port_at(game.player.position)==-1,"Лоток подо льдом"):return
	# Нельзя перенести выбор «Отправить» на вскрытие при исчезновении лотка.
	game.conversation.resume(game,{"letter":job.id,"option":"post_send"})
	expect(game.ui.page=="dialogue" and game.ui.choice==-1 and local.card.rows.size()==2,"Смена лотка сбросила выбор")
	_key(KEY_ENTER)
	if not expect(game.ui.page=="" and not S.Post.letter(run.d,job.id).is_empty(),"Вместо отправки посылка не вскрыта"):return
	var field=game.route.fields[0]
	var original:float=field.remaining_kg()
	var unloaded:=.0
	for i in 32:
		if not game.route.ramp_blocked(0):break
		var point:Vector3=game.route.cars[0].get_ramp_obstacle()
		if point==Vector3.ZERO:break
		if S.weight(run.d.bag)>=run.value("bag")-.002:
			unloaded+=game.logistics.unload(run.d.stations[0],false,false)
		var kg:float=game.route.mine(0,point,Vector3(.65,.62,.65),run.value("bag")-S.weight(run.d.bag),"player")
		run.d.bag[run.ice_kind(0)]+=kg
		if not expect(kg>.0,"Выемка под трапом"):return
		field.flush_mesh()
		game.route.check_ramp(0)
		await step(4)
	await step(34)
	print("Снято у трапа ",original-field.remaining_kg()," кг · в плавильню ",unloaded," · в рюкзаке ",S.weight(run.d.bag))
	expect(is_equal_approx(original-field.remaining_kg(),unloaded+S.weight(run.d.bag)),"Учитываем лёд в рюкзаке и сданный на плавку")
	if not expect(game.logistics.port_at(game.player.position)==0,"После расчистки доступен лоток"):return
	game.open_menu("pack")
	game.ui.group=4
	game.ui._bag_button("personal_note",job.id)
	await _save(30,"post_send")

func _restore(id:int)->bool:
	var tag:String=CASES[id%100]
	var saved:=S.new()
	saved.save_path=game.slots.file_for(id)
	if not expect(saved.load_save() and not saved.from_backup,tag+" читается"):return false
	var note:Dictionary=saved.d.get("conversation",{})
	if not expect(not note.is_empty(),tag+" закладка в слоте"):return false
	income.clear()
	items.clear()
	sounds.clear()
	if not game.playing:game.menu_command("load_route",id)
	else:
		run.save_path=saved.save_path
		if not expect(game.begin(true),tag+" загрузка"):return false
	local=game.route.local
	if not expect(game.ui.page=="dialogue" and not run.from_backup,tag+" восстановление разговора"):return false
	if note.has("letter"):
		expect(local.object=="parcel" and local.parcel_id==note.letter and local.card.extra=="parcel",tag+" нужная посылка")
		expect(game.ui.choice>=0 and local.card.rows[game.ui.choice][1]==note.option,tag+" нужное действие")
	else:
		expect(local.actor==note.actor and local.object==note.target and local.card==note.card,tag+" текст и варианты")
		expect(game.ui.choice==note.choice and note.choice>=0,tag+" выбранная строка")
	if local.actor!="":
		expect(game.conversation.active and game.view.current,tag+" портрет собеседника")
		expect(local.parcel_id==note.parcel,tag+" номер посылки")
		expect(is_equal_approx(game.conversation.clock,note.clock) and is_equal_approx(game.conversation.beat,note.beat),tag+" положение реплики")
	else:expect(not game.conversation.active and game.player.camera.current,tag+" камера предмета")
	if local.card.extra=="line":
		expect(game.ui.line_pos==note.line_pos and is_equal_approx(game.ui.line_time,note.line_time),tag+" фаза импульса")
	await step(4)
	expect(run.d.elapsed==saved.d.elapsed and _state(run.d)==_state(saved.d),tag+" пауза, встречи и награды")
	expect(income.is_empty() and items.is_empty() and not sounds.has("radio"),tag+" без повторного начисления и эфира")
	if render:await shot(tag)
	print("Возвращён ",id," ",tag," · ",run.d.money," / ",run.d.crystals)
	return true

func _continue(k:int)->void:
	var before:=_state(run.d)
	var tag:String=CASES[k]
	var target:String=local.actor
	var parcel:=S.Post.letter(run.d,local.parcel_id)
	if k==15:
		expect(game.ui.line_pos==1,"Загрузка на второй вспышке")
		await step(110)
		var taps:=sounds.filter(func(sound):return sound.begins_with("tap"))
		expect(game.ui.line_time<0. and taps==["tap"+local.message()[2]],"После загрузки звучит только третий импульс")
	_key(KEY_ENTER)
	await step(2)
	match k:
		1:expect(local.card.rows[0][1]=="post_give" and local.parcel_id>0,tag+" открылась передача")
		2,10:
			if not expect(not parcel.is_empty(),tag+" есть посылка"):return
			expect(run.d.money==before.money+parcel.cash and run.d.earned==before.earned+parcel.cash,tag+" точная сумма")
			expect(run.d.crystals==before.crystals+2 and run.d.records==before.records+1,tag+" награда один раз")
			expect(income==["delivery"] and items==[-2],tag+" одна операция")
			before.personal.cargo.erase(parcel)
			before.personal.deliveries[parcel.to]+=1
			expect(run.d.personal==before.personal,tag+" снят один экземпляр у нужного адресата")
			expect(not local.reply("post_give"),tag+" повтор передачи отклонён")
		3,11:
			expect(local.actor==target and not local.reply("post_give"),tag+" после передачи нет повторной выдачи")
			expect(before==_state(run.d) and items.is_empty() and income.is_empty(),tag+" сохранение расчёта")
		4:expect(local.actor=="vera" and not local.card.has("air_archive"),tag+" из архива к разговору")
		5:expect(local.state.snow_star and S.Post.has_fox(run.d),tag+" переход к условиям")
		6:
			expect(run.d.personal.fox=="traded" and run.d.personal.compass==1,tag+" обмен")
			expect(items==[-3] and income.is_empty() and run.d.money==before.money,tag+" выдан один компас")
			expect(not local.reply("fox_traded") and not local.reply("fox_sold"),tag+" нельзя обменять дважды")
		7:
			expect(before==_state(run.d) and run.d.personal.compass==1 and not S.Post.has_fox(run.d),tag+" обмен сохранился")
		8:expect(local.card.rows[0][1]=="mittens",tag+" дальнейший вопрос")
		9:expect(local.card.rows[0][1]=="leave",tag+" ответ на вопрос о рукавицах")
		12:expect(local.card.name=="Запись Тимура",tag+" можно читать поля")
		13,14,15:expect(game.ui.page=="",tag+" закрытие приёмника")
		16:expect(local.state.input.is_empty(),tag+" можно очистить частичный ответ")
		17:expect(local.fixed() and run.d.crystals==before.crystals+2 and not local.reply("signal"),tag+" рычаг срабатывает один раз")
		18:expect(local.card.extra=="log",tag+" назад в журнал")
		19:expect(local.card.extra=="manifest",tag+" открылась ведомость")
		20:expect(local.state.guess==1 and not local.state.part,tag+" оттиск без выдачи")
		21:expect(not local.state.part and local.state.misses.has(0),tag+" ящик остаётся закрытым")
		22:expect(not local.state.part and local.state.misses.has(2),tag+" чужой ящик")
		23:expect(local.state.part and items==[-4] and not local.reply("unseal"),tag+" катушка получена один раз")
		24:expect(local.state.part and items.is_empty(),tag+" катушка уже выдана")
		25:expect(local.state.coil and not local.reply("fit"),tag+" монтаж не повторяется")
		26:expect(local.state.grid and not local.reply("connect"),tag+" питание подключено")
		27:expect(local.state.yard and not local.reply("wire"),tag+" свет включён")
		28:expect(local.state.jig==1,tag+" изменена насадка")
		29,30:
			expect(run.d.crystals==before.crystals+2 and run.d.money==before.money+90,tag+" точный расчёт")
			expect(items==[-2] and income==["parcel" if k==29 else "delivery"],tag+" одна операция")
			expect(not local.reply("post_send") and not local.reply("post_open"),tag+" нет второго платежа")
	if game.ui.page=="dialogue":press("menu")
	expect(game.ui.page=="" and game.player.camera.current and not game.conversation.active,tag+" возврат в мир")
