extends "res://station/voices.gd"
## Состояние дел, переходы и подтверждение операций на станции.
const JIG=["Заводская","Широкая","Глубокая"]
const MOMENT=19.+10./60.
const NODES={
	"yard":Plan.BUTTON,"board":Vector3(14.86,1.52,-4.572),
	"log":Vector3(15.601,1.067,-.548),
	"key":Vector3(12.472,1.183,-9.036),
	"clock":Plan.FRONT,"rear":Plan.BACK,
	"workshop":Plan.NODE_WH,
	"bench":Plan.NODE_RELAY,
	"radio":Vector3(15.657,1.314,1.233),
	"tower":Plan.TOWER,
	"box0":Vector3(13.136,1.34,6.566),
	"box1":Plan.YARD_BOX,
	"box2":Plan.SHADE,
	"power":Vector3(1.136,2.234,6.85),
	"port":Vector3(1.6,1.36,5.8),
}
const ACTIONS={
	"yard":"Осмотреть выключатель двора","board":"Открыть шкаф питания","log":"Полистать журнал вызовов",
	"key":"Проверить семафор","bench":"Осмотреть верстак","tower":"Сверить клеймо водомера",
	"radio":"Включить громкоговоритель","post":"Заверить квитанцию",
	"vera":"Поговорить с Верой","timur":"Поговорить с Тимуром"
}
var revision:=0

func _init(session) -> void:
	run=session
	if not run.d.has("outposts"):run.d.outposts={}
	if not run.d.outposts.has(SITE):run.d.outposts[SITE]={}
	state=run.d.outposts[SITE]
	var done:bool=run.d.restored.get(SITE,false)
	if not state.has("seal"):state.seal=randi_range(0,2)
	state.merge({"visited":false,"greeted":false,"known":{},"guide":"","accepted":{},
		"grid":done,"yard":false,"plate":false,"part":done,"coil":done,"signed":false,
		"door":{},"calls":0,"clock":run.d.clock,"round":0,"patrol":0.0,
		"actors":{},"misses":{},"jig":0,"selected":-1,"log_read":false,"ring":-10.,
		"journal":false,"demo":false,"morning":false},false)
	setup_notes()

func destination(id:int)->String:
	if id<0 or id>=TITLES.size() or flags()[id]:return ""
	if id==1 and state.pointed and state.guess>=0 and not state.part:return "box%d"%state.guess
	return _destination(id) if assistance(id)>=3 else ""

func _destination(id:int) -> String:
	match id:
		0:return "board" if lit() else "power"
		1:return "bench" if state.part else ("box%d"%state.seal if knows() else "tower")
		2:
			if not state.grid:return _destination(0)
			if not state.coil:return _destination(1)
			return "key"
		3:
			if not state.grid:return _destination(0)
			return "log" if shipped() else "port"
		4:return "yard" if state.grid else _destination(0)
	return ""

func short_goal() -> Array:
	var id:int=state.selected
	if id<0 or id>=TITLES.size() or flags()[id]:return []
	var key:=destination(id)
	if key.is_empty():return []
	var caption:String={"board":"Рубильник в зале","key":"Семафор","power":"Щиток № 001",
		"tower":"Клеймо на башне","log":"Журнал Веры","bench":"Верстак","port":"Лоток № 001","yard":"Крыльцо обходчика"}.get(key,"Ящик "+TAGS[state.seal])
	return [caption,NODES[key]]

func tick_clock() -> bool:
	var t:float=run.d.clock
	var before:float=state.clock
	state.clock=t
	if before<MOMENT and t>=MOMENT and t-before<.5:
		state.calls+=1
		state.ring=run.d.elapsed
		return true
	return false

func label(id:String,inside:bool=false) -> String:
	if id=="yard" and state.grid:return "Проверить освещение" if state.yard else "Осветить двор"
	if id=="rear":return "Закрыть дверь во двор" if state.door.get(id,false) else ("Выйти во двор" if inside else "Войти в зал ожидания")
	if inside and id in ["clock","workshop"] and not state.door.get(id,false):return "Открыть выход"
	if id in ["clock","workshop"]:return "Закрыть дверь" if state.door.get(id,false) else ("Войти в зал ожидания" if id=="clock" else "Войти в мастерскую")
	if id.begins_with("box"):
		var num:=int(id.right(1))
		return "Осмотреть ящик "+TAGS[num]
	if id=="bench" and fixed():return "Настроить инструмент"
	if id=="board" and state.grid:return "Проверить питание"
	return ACTIONS.get(id,"Осмотреть")

func open(id:String) -> void:
	state.visited=true
	if state.guide==id:state.guide=""
	preload("res://core/halts.gd").forget(run.d,0,id)
	object=id
	actor=id if id in ["vera","timur"] else ""
	if actor!="":
		var repeat:bool=state.known.get(id,0)>0
		state.known[id]=state.known.get(id,0)+1
		_talk(id,repeat)
	else:_inspect(id)

func _inspect(id:String) -> void:
	if id.begins_with("box"):
		var n:=int(id.right(1))
		var note:="Под шнуром сложена вдвое бирка. На лицевой стороне — номер и рисунок на сургуче. Адрес под загибом."
		var rows:=[]
		if not state.part and not state.misses.has(n):
			rows.append(["Отогнуть уголок бирки","take_box"])
			rows.append(["Свериться с ведомостью","papers"])
		elif state.part and n==state.seal: note="Ящик пуст. На дне остался отпечаток медных витков."
		else:note="Эта посылка для соседнего поста. Пломба цела."
		rows.append(["Оставить на месте","leave"])
		_view("Ящик "+TAGS[n],"ПОЧТА   /   "+SYMBOLS[n],note,rows,"box"+str(n))
		return
	match id:
		"yard":
			remember("yard")
			if state.yard:
				_view("Двор освещён","ДОМ ОБХОДЧИКА","Тропа к башне больше не теряется в темноте. На стекле с внутренней стороны проступил отпечаток ладони.",[["Отойти","leave"]])
			elif state.grid:
				_view("Линия двора","ДОМ ОБХОДЧИКА","На счётчике ожил красный глазок. На дверце от руки приписано «Зажги дорожку, а то в метель из-за ёлок не видно дома».",[["Включить дворовые огни","wire"],["Пока оставить","leave"]])
			else:
				_view("Записка на щитке","ДОМ ОБХОДЧИКА","На дверце карандашом выведено «Вера, как будет свет в зале, включи во дворе. А то в метель из-за ёлок не видно дома».",[["Помочь с питанием","accept0"],["Запомнить и вернуться позже","leave"]])
		"board":
			remember("feed")
			if state.grid:
				_view("Рабочий ввод","ЭЛЕКТРОЩИТОВАЯ","Горят лампы зала и подсветка циферблата. На привод семафора подано напряжение.",[["Проверить следующие работы","tasks"],["Закрыть","leave"]])
			elif lit():
				_view("Резерв от № 001","ЭЛЕКТРОЩИТОВАЯ","Зелёный огонёк на входе. Вольтметр показывает 24 В. Контакты уже под напряжением.",[["Поднять рубильник","connect"],["Оставить как есть","leave"]])
			else:
				_view("Вход обесточен","ЭЛЕКТРОЩИТОВАЯ","Подпись на проводе ведёт к почтовому вагону № 001. Щиток внутри справа от входа.",[["Заняться питанием","accept0"],["Закрыть","leave"]])
		"tower":
			state.plate=true
			if not state.part and state.selected<0:track(1)
			var body:=watermark()
			save_source("plate",body)
			var row:=[["Снять оттиск в блокнот","leave"]]
			if not state.part:row.push_front(["Приложить к ведомости","papers"])
			else:body+=" Знакомый знак с упаковки."
			_view("Заводское клеймо","ТАБЛИЧКА НА ВОДОМЕРЕ",body,row,"plate")
		"key":
			remember("keys")
			record_rule()
			if fixed():_view("Проба пройдена","СЕМАФОР  /  01","Контрольная лампа горит ровно. Металлическое крыло встало на упор. Состав остаётся на месте.",[["Отойти","leave"]])
			elif state.grid and state.coil:
				if state.verified:_verified()
				elif not state.input.is_empty():_keyboard()
				else:
					var words:="Под крышкой два контакта. На обороте приклеена копия из журнала ремонта."
					if state.winding==0:words="На старой табличке выбито «Повтори все три вспышки в том же порядке»."
					_view("Ключ семафора","СЕМАФОР  /  01",words,[["Вызвать дежурную","call"],["Прочесть записи","see_notes"],["Вернуться позже","leave"]])
			else:_view("Крыло опущено","СЕМАФОР  /  01","На крышке — рисунок двух контактов. "+status(2),[["Взяться за проверку","accept2"],["Отойти","leave"]])
		"bench":
			remember("bench")
			record_sleeve()
			var sleeve:String=state.sources.get("sleeve","")
			if fixed():_jig()
			elif state.coil:_view("Привод собран","МАСТЕРСКАЯ",sleeve+" "+status(2),[["Отметить работу","accept2"],["Закрыть","leave"]])
			elif state.part:_view("Медная катушка","МАСТЕРСКАЯ","На колодке две свободные клеммы. "+sleeve,[["Поставить катушку в реле","fit"],["Оставить в рюкзаке","leave"]])
			else:_view("На верстаке","МАСТЕРСКАЯ",sleeve+" "+status(1),[["Найти отправление","accept1"],["Закрыть","leave"]])
		"log":
			state.log_read=true
			remember("log")
			record_rule()
			var answered:bool=run.d.chapter.line.doors
			var rows:=[]
			if state.grid and not state.signed:
				rows.append(["Поставить почтовый штамп","sign"] if shipped() else ["Проверить приём льда","mail"])
			rows.append(["Послушать старый вызов" if answered else "Что в графе ответа?","listen"])
			if state.winding!=0:rows.append(["Карандашом на полях","read_rule"])
			if not state.part:rows.append(["Открыть ведомость посылок","papers"])
			rows.append(["Положить журнал","leave"])
			var words:="Вызовы Вера записывает красным. Для ответа у неё синий карандаш. Его даже не точили."
			if answered:words="На сгибе листа синяя стружка. Под шестью вечерними вызовами новая строка. В графе ответа одно слово — «Слышу»."
			_view("Журнал вызовов","ПОСТ  01    /    ИНЕЙ",words,rows,"log")
		"radio":
			var rows:=[["Послушать старую запись" if run.d.chapter.line.doors else "Послушать линию","listen"],["Отойти","leave"]]
			if state.grid and not fixed():rows.insert(1,["Послушать местный вызов","call"])
			_view("Частота поста","СВЯЗЬ   /   ОЛЬХОВАЯ","На шкале две метки. Дальняя подписана «Ольховая». У ближней нацарапано «Наш семафор».",rows)
		_ :card={}

func _jig() -> void:
	var rows:=[]
	for j in [1,2,0]:rows.append([JIG[j]+("    ·    установлена" if j==state.jig else ""),"jig%d"%j])
	rows.append(["Оставить как есть","leave"])
	_view("Правка кромки","БЕСПЛАТНО   /   ВЕРСТАК","Широкая насадка снимает полосу на 25% шире, но мельче. Глубокая входит в лёд на 25% дальше, сужая след. Подходит для инструментов от лопатки до отбойника.",rows)

func reply(code:String) -> bool:
	# Ответ принимается только от текущей карточки. Повторный клик на
	# кнопке предыдущего шага и вызов после закрытия ничего не меняют.
	var allowed:=false
	for row in card.get("rows",[]):
		if row[1]==code:allowed=true
	if not allowed:return false
	if code.begins_with("fox") or code.begins_with("post_"):return _deal(code)
	if _conversation(code):return true
	if code=="leave":
		card={}
		return true
	if code.begins_with("accept"):
		track(int(code.right(1)))
		card={}
		return true
	if code.begins_with("jig") and fixed() and object=="bench":
		state.jig=clampi(int(code.right(1)),0,2)
		run.sound.emit("tool")
		run.notify("Правка кромки   ·   "+JIG[state.jig],"good")
		card={}
		return true
	match code:
		"papers":
			if state.part:return false
			_sheet()
		"copy0","copy1","copy2":
			if not knows() or state.part or state.guess>=0:return false
			var n:=int(code.right(1))
			var matched:=compare(n)
			run.sound.emit("switch" if matched else "tool")
			_sheet(n if not matched else -1)
		"copy_pin":
			if not mark_choice():return false
			card={}
		"read_rule":
			if object!="log":return false
			_view("Запись Тимура","ЖУРНАЛ   /   РЕМОНТ",state.sources.rule,[["Перевернуть страницу","from_rule"],["Закрыть журнал","leave"]])
		"from_rule":
			if object!="log":return false
			_inspect("log")
		"see_notes":
			if object!="key":return false
			var paper:String=state.sources.get("sleeve","")+"\n"+state.sources.get("rule","")
			if state.winding==0:paper="Этот ключ принимает прямой повтор вызова."
			_view("Записи о реле","СЕМАФОР   /   БЛОКНОТ",paper,[["Вернуться к ключу","notes_key"],["Закрыть","leave"]],"line" if state.heard else "")
		"notes_key":
			if object!="key":return false
			if state.heard:_keyboard()
			else:_inspect("key")
		"call","pulse0","pulse1","clear_key","confirm_key":
			return _pulse(code)
		"take_box":
			if not object.begins_with("box"):return false
			var n:=int(object.right(1))
			if state.part or state.misses.has(n):return false
			if state.selected<0:track(1)
			if n!=state.seal:
				state.misses[n]=true
				_view("Чужая почта","СОРТИРОВКА","На внутреннем ярлыке — «"+ROUTES[n]+"». Пломба цела. Рисунок с неё можно вычеркнуть из ведомости.",[["Оставить ящик","leave"]],"box%d"%n)
			else:
				_view("Иней. Мастерская","ОБОРОТ БИРКИ","«Получить под расписку. Для привода семафора, 24 В». Пломба совпадает с маленьким оттиском на внутренней стороне.",[["Снять пломбу и взять катушку","unseal"],["Оставить закрытым","leave"]],"box%d"%n)
		"unseal":
			if object!="box%d"%state.seal or state.part or state.coil:return false
			state.part=true
			state.guess=-1
			state.pointed=false
			state.help[1]=0
			run.sound.emit("loot")
			run.possession.emit(-4,"Медная катушка","В рюкзаке  ·  Для реле в мастерской")
			_view("Катушка на месте","СОРТИРОВКА","Под промасленной бумагой — сухая медь. Снаружи ящик уже взялся инеем.",[["Убрать в рюкзак","leave"]])
		"wire":
			if not state.grid or state.yard or object!="yard":return false
			state.yard=true
			if state.selected==4:state.selected=-1
			run.sound.emit("switch")
			run.notify("Горят фонари во дворе и на тропе","good")
			card={}
		"connect":
			if not lit() or state.grid or object!="board":return false
			state.grid=true
			_advance(0)
			run.sound.emit("switch")
			run.notify("В зале зажёгся свет","good")
			card={}
		"fit":
			if state.coil or not state.part or object!="bench":return false
			state.coil=true
			if state.guide=="timur" and state.get("guide_for",-1)<0:state.guide=""
			_advance(1)
			run.sound.emit("place")
			run.notify("Привод семафора собран","good")
			card={}
		"signal":
			if not state.grid or not state.coil or not state.verified or fixed() or object!="key":return false
			run.d.restored[SITE]=true
			state.patrol=1.
			_advance(2)
			run.d.crystals+=2
			run.sound.emit("done")
			run.notify("Сигнал проверен   ·   Верстак доступен   ·   +2 крист.","good")
			card={}
		"sign":
			if not state.grid or not shipped() or state.signed or object!="log":return false
			state.signed=true
			_advance(3)
			run.d.crystals+=1
			run.sound.emit("loot")
			run.notify("Квитанция № 001 заверена   ·   +1 крист.","good")
			card={}
		"tasks":
			track(3 if fixed() else (2 if state.coil else 1))
			card={}
		_:return false
	revision+=1
	return true

func _verified()->void:
	_view("Ответ принят","СЕМАФОР  /  01","Все три контакта замкнулись. Из зала отозвался звонок. Под пальцами чуть дрогнула рукоятка.",[["Потянуть рычаг","signal"],["Вернуться позже","leave"]],"line")

func _keyboard(note:String="")->void:
	var rows:=[]
	var text:="На ленте три вспышки. Как ответить через это реле?"
	if state.winding==0:text="Верните три сигнала в том же порядке."
	if state.input.length()<3:
		rows.append(["Короткий контакт","pulse0"])
		rows.append(["Длинный контакт","pulse1"])
	else:
		rows.append(["Передать ответ","confirm_key"])
		text="Проверьте длину трёх отметок перед отправкой."
	if not note.is_empty():text=note
	if not state.input.is_empty():rows.append(["Очистить ответ","clear_key"])
	if state.winding!=0:rows.append(["Сверить записи о реле","see_notes"])
	rows.append(["Повторить вызов","call"])
	rows.append(["Закрыть крышку","leave"])
	_view("Местная линия","Иней   /   Ключ семафора",text,rows,"line")

func _pulse(code:String)->bool:
	if object not in ["key","radio"] or not state.grid or fixed():return false
	if object=="key" and (not state.coil or state.verified):return false
	if code=="call":
		if not state.heard:state.help[2]=0
		state.heard=true
		remember("keys")
		record_rule()
		save_source("strip",strip_text())
		if state.coil:record_sleeve()
		if object=="radio":
			_view("Вызов из зала","СВЯЗЬ   /   СЕМАФОР","В стекле отражаются три вспышки. Ленту с записью можно вынуть. На обороте — пометка Тимура.",[["Повторить","call"],["Записать в блокнот","leave"]],"line")
		else:_keyboard()
		card["play"]=true
		return true
	if object!="key" or not state.heard:return false
	match code:
		"pulse0","pulse1":
			if state.input.length()>=3:return false
			state.input+=code.right(1)
			run.sound.emit("tap"+code.right(1))
			_keyboard()
		"clear_key":
			state.input=""
			_keyboard()
		"confirm_key":
			if state.input.length()!=3:return false
			if state.input==answer():
				state.verified=true
				run.sound.emit("station")
				_verified()
			elif state.winding!=0:
				state.echo+=1
				_keyboard("Реле щёлкнуло, но крыло осталось на месте. Ваш ответ виден на нижней ленте.")
			else:
				var pos:=0
				while message()[pos]==state.input[pos]:pos+=1
				var words:String=["Первая","Вторая","Третья"][pos]
				words+=" вспышка закончилась раньше, чем вы отпустили ключ." if message()[pos]=="0" else " вспышка ещё горела, когда контакт уже разомкнулся."
				state.input=state.input.left(pos)
				state.echo+=1
				_keyboard(words+" Попробуйте с этого места.")
		_:return false
	return true

func _sheet(wrong:int=-1)->void:
	var rows:=[]
	var text:="На листе Веры отпечатаны все три пломбы. У обмотки для «Инея» такой же знак, как на водомере."
	if state.guess>=0:
		text="Оттиски совпали. "+PLACES[state.guess]+" — ящик "+TAGS[state.guess]+". Остаётся проверить адрес под уголком бирки."
		rows.append(["Снять указатель" if state.pointed else "Показать путь к ящику","copy_pin"])
	elif knows():
		text="Приложите оттиск к одной из трёх пломб. Чужой сургуч можно оставить целым."
		if wrong>=0:text="На выбранной пломбе "+FIGURES[wrong]+". Оттиск из блокнота выглядит иначе. Эту посылку оставим соседям."
		for n in 3:
			if n in state.misses or n in state.crossed:continue
			rows.append([TAGS[n]+"    ·    "+SYMBOLS[n].capitalize(),"copy%d"%n])
	else:remember("vera_freight")
	rows.append(["Убрать в блокнот","leave"])
	_view("Три отправления","Почтовый двор   /   Ведомость",text,rows,"manifest")
