extends "res://tests/station_trip.gd"
## Стенд диалогов. Комбинации предметов и состояний заданы специально.
## Не подменяет прохождения с нуля в station_trip и receipt.
var nodes:=0
var paths:=0
var cases:=0
var largest:=0.
var viewed:={}
var person_rows:=0
var largest_choices:=0

func go()->void:
	graphical=DisplayServer.get_name()!="headless"
	profile="talk_"+(str(root.size.y) if graphical else "logic")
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
	audit()
	if failed=="":await hint_route()
	if failed=="":await early_item()
	if failed=="":await max_card()
	_release()
	print("Диалоги ",tests," проверок, ",cases," сочетаний, ",nodes," карточек, ",paths," переходов, ",viewed.size()," текстов, выборов максимум ",largest_choices," высота ",largest," из ",scene.ui.size.y,", ",saved_count," загрузок, ",menu_clicks," действий, ",failed)
	if failed!="":
		await _snap("error")
		printerr(failed)
		quit(2)
	else:scene._exit_clean()

func audit()->void:
	for power in range(3):
		for step in range(4):
			for h in range(3):
				for repeat in [false,true]:
					if step==3 and power!=2:continue
					var setup:=S.new()
					var local:=Course.new(setup)
					var d:=setup.d
					local.state.grid=power>=2
					local.state.coil=step>=2
					local.state.part=step>=1
					if power>=1:setup.car_data(0).powered=true
					if h==1:local.state.plate=true
					if h==2:
						d.delivered[0]=true
						d.personal.fox="held"
						d.personal.fox_value=152
						d.relics[7]=1
						for k in [0,1]:d.personal.cargo.append({"id":9+k,"cash":90,"index":0,"to":k})
					if step==3:d.restored[0]=true
					if repeat:
						local.state.known={"timur":2,"vera":2}
						local.state.log_read=true
						local.state.calls=1
						if power==2 and step==3:local.state.signed=true
						if step>=1:local.state.noted.mittens=true
					for id in ["timur","vera"]:
						cases+=1
						traverse(d,id,[])
						if failed!="":return
	for symbol in 3:
		for order in 6:
			var setup:=S.new()
			var local:=Course.new(setup)
			var s:=local.state
			s.seal=symbol
			s.phrase=order
			local.open("tower")
			expect(not local.card.body.contains(Course.TAGS[symbol]) and not local.card.body.contains(Course.PLACES[symbol]),"номер не выдан")
			expect(local.reply("papers"),"ведомость")
			expect(local.reply("copy%d"%symbol),"выбрана отметка")
			expect(s.guess==symbol and not s.pointed and local.short_goal().is_empty(),"конкретное направление не навязано")
			expect(local.reply("copy_pin") and local.destination(1)=="box%d"%symbol,"добровольный указатель")
			local.open("box%d"%symbol)
			expect(local.reply("take_box") and local.reply("unseal"),"проверка по адресу")
			expect(not local.reply("unseal") and not s.pointed,"исключён повтор")
			local.open("bench")
			expect(local.reply("fit"),"монтаж")
			setup.car_data(0).powered=true
			local.open("board")
			expect(local.reply("connect"),"ток")
			local.open("radio")
			expect(local.reply("call") and s.heard,"вызов доступен у стойки")
			local.open("key")
			expect(not local.reply("signal") and local.reply("call"),"замок")
			for i in 3:
				for n in 3:expect(local.reply("pulse"+((str(1-int(local.answer()[n]))) if n==i else local.answer()[n])),"ошибка в сигнале")
				expect(local.reply("confirm_key") and not s.verified and s.input.length()==3,"ошибка не подсказывает позицию")
				expect(local.reply("clear_key"),"сброс")
			for q in local.answer():expect(local.reply("pulse"+q),"контакт")
			expect(local.reply("confirm_key") and local.reply("signal") and setup.d.crystals==2,"сигнал и кристаллы")
			local.open("key")
			expect(not local.reply("signal") and not local.reply("call") and setup.d.crystals==2,"повтор отклонён")

func traverse(data:Dictionary,id:String,steps_in:Array)->void:
	if failed!="":return
	var trial:=S.new()
	trial.d=data.duplicate(true)
	var local:=Course.new(trial)
	local.open(id)
	for action in steps_in:
		if not expect(local.reply(action),"ответ %s для %s"%( [str(action),str(steps_in)] )):return
	if local.card.is_empty():return
	nodes+=1
	var rows:Array=local.card.rows
	var text:String=local.card.body
	largest_choices=maxi(largest_choices,rows.size())
	if not viewed.has(text):
		viewed[text]=true
		var lines_needed:=0
		for paragraph in text.split("\n"):
			var line:=""
			for word in paragraph.split(" "):
				if not line.is_empty() and scene.ui.length(line+" "+word,22)>492.:
					lines_needed+=1
					line=""
				line+=(" " if line!="" else "")+word
			lines_needed+=1
		var height:=230.+31.*lines_needed+54.*rows.size()
		largest=maxf(largest,height)
		expect(height<=scene.ui.size.y-4.,"реплика помещается "+text)
	var choices:={}
	for row in rows:
		var act:String=row[1]
		expect(not choices.has(act),"уникальный ответ")
		choices[act]=true
		expect(scene.ui.length(row[0],14,scene.ui.heavy)<=389.,"шрифт ответа "+row[0])
		paths+=1
		if act=="again":
			expect(local.actor==id,"возвращение к текущему собеседнику")
			continue
		if act=="parts" and data.outposts[0].part:
			expect(not data.outposts[0].coil and not row[0].contains("искать") and not row[0].contains("А что"),"уже найдена катушка")
		if act=="fox_sold":expect(data.personal.fox=="held","нет чужого экземпляра")
		if act=="post_give":expect(not data.personal.cargo.is_empty(),"есть почта")
		if not expect(steps_in.size()<8,"короткая ветка"):return
		traverse(data,id,steps_in+[act])
	if not expect(choices.has("leave"),"всегда есть выход"):return
	expect(not local.reply("unseal") and not local.reply("signal"),"недоступная реплика не меняет мир")

func hint_route()->void:
	var local=_local()
	local.state.seal=1
	local.open("tower")
	local.reply("leave")
	_press("map")
	await _advance(7)
	await click("station_tab",1)
	await click("station_entry",1)
	expect(local.short_goal().is_empty() and not local.status(1).contains("Р-42"),"нулевая помощь")
	await mark("nohelp")
	for n in 3:
		await click("station_help",null)
		expect(local.assistance(1)==n+1,"уровень помощи")
		if n==0:expect(not local.suggest_text(1).contains("Р-42"),"сначала без номера")
		if n==1:expect(not local.suggest_text(1).contains("Р-42"),"сверка фактов без номера")
		if n==2:expect(local.suggest_text(1).contains("Р-42"),"номер по просьбе")
		expect(local.short_goal().is_empty()==(n<2),"путь после третьего нажатия")
		await mark("help"+str(n+1))
	_press("map")
	_press("hint")
	await _advance(8)
	expect(not session.d.objective and local.destination(1)=="box1","общие подсказки скрыты, указатель сохранён")
	await mark("hidden")
	await checkpoint("guided")
	local=_local()
	expect(local.destination(1)=="box1" and local.assistance(1)==3 and not session.d.objective,"явная подсказка сохранена")
	_press("map")
	await click("station_tab",1)
	await click("station_entry",1)
	await click("station_help",null)
	expect(local.short_goal().is_empty(),"убрать отдельную подсказку")
	_press("map")
	_press("hint")
	await _advance(6)

func key(k:int)->void:
	var e:=InputEventKey.new()
	e.physical_keycode=k as Key
	e.keycode=k as Key
	e.pressed=true
	scene._input(e)
	e.pressed=false
	scene._input(e)

func early_item()->void:
	scene.begin(false)
	session=scene.run
	player=scene.player
	smelter=session.d.stations[0]
	var local=_local()
	# Позиция объекта определена по его действительной бирке. Ни с кем не говорили.
	local.open("box%d"%local.state.seal)
	expect(local.reply("take_box") and local.reply("unseal"),"находка без знакомства и без башни")
	local.reply("leave")
	await checkpoint("early")
	local=_local()
	await via([AT_TRACK,[8.747,-4.],[10.849,-7.21],CROSS])
	await to_square()
	await enter_shop()
	if failed!="":return
	await _walk(Plan.at(16.524,.0,-10.217))
	await _advance(60)
	await visit("timur","early_coil")
	key(KEY_DOWN)
	key(KEY_DOWN)
	key(KEY_ENTER)
	await _advance(4)
	expect(local.card.body.contains("Рукавицы"),"выбор стрелками")
	key(KEY_1)
	await _advance(3)
	expect(local.card.body.contains("дойдёт") and not local.reply("parts"),"персонаж помнит находку")
	await mark("after_tower")
	if graphical:
		for b in scene.ui.buttons:
			if b[1]!="answer" or b[2]!="waits":continue
			var e:=InputEventMouseButton.new()
			e.position=b[0].get_center()
			e.pressed=true
			e.button_index=MOUSE_BUTTON_LEFT
			e.double_click=true
			scene._input(e)
			expect(local.card.body.contains("дойдёт"),"дубль не выбирает вторую фразу")
	key(KEY_ESCAPE)
	await _advance(8)
	expect(scene.ui.page=="" and local.actor.is_empty() and player.camera.current,"выход из диалога")
	await visit("timur")
	expect(local.state.known.timur==2,"узнаёт игрока")
	await reply("parts")
	expect(local.card.body.contains("колодку"),"рассказывает о монтаже")
	await reply("leave")

func max_card()->void:
	if failed!="":return
	# Все темы разговора сразу. В зал идём от мастерской по тропе.
	await exit_shop()
	await from_square()
	await via([[10.997,-3.884],FRONT])
	if not _local().state.door.get("clock",false):await visit("clock")
	await via([SPOT,[14.206,-.374]])
	for k in 128:
		if _district().residents.vera.who.job in ["log","check"]:break
		await _advance(12)
	var d:Dictionary=session.d
	var local=_local()
	local.state.grid=true
	local.state.coil=true
	local.state.plate=true
	d.personal.fox="held"
	d.personal.fox_value=152
	d.personal.cargo.append({"to":1,"id":777,"cash":175,"index":1})
	await visit("vera","six_topics")
	expect(local.card.rows.size()==6,"шесть вопросов")
	await reply("post_show")
	await reply("post_give")
	expect(d.personal.deliveries[1]==1 and d.money==175. and d.crystals==2,"адресат Вера")
	await reply("leave")
	await checkpoint("post_vera")
	local=_local()
	await visit("vera")
	expect(not local.reply("post_show"),"не предлагает отдать повторно")
	await reply("leave")
	_press("map")
	await click("station_tab",1)
	await click("station_entry",1)
	await mark("records")
	_press("map")
