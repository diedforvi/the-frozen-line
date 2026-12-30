extends RefCounted
## Местные задания. Здесь нет ссылок на 3D-узлы. Состояние доступно даже
## при выгруженной станции, а выполненную работу читаем из самой партии.
const C=preload("res://core/catalog.gd")
const SITE=0
const Plan=preload("res://station/plan.gd")
const TAGS=["К-17","Р-42","Т-09"]
const SYMBOLS=["ЁЛКА","ЗВЕЗДА","КОЛЕСО"]
const PLACES=["На тележке у вокзала","В штабеле во дворе за вокзалом","Под навесом на тропе к башне"]
const PERSON=["Вера Ланская","Тимур Бекетов"]
const ROLE=["Дежурная по станции","Механик"]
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
const TITLES=["В окнах горит свет","Медная катушка","Проба сигнала","Квитанция № 001","Огни во дворе"]
var run
var state:Dictionary
var card:Dictionary={}
var actor:=""
var object:=""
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

func fixed() -> bool:
	return run.d.restored.get(SITE,false)

func lit() -> bool:
	return run.d.cars.get(0,{}).get("powered",false) or run.clear_fraction(0)>=1.

func shipped() -> bool:
	return run.d.cars.get(0,{}).get("shipped",false) or run.clear_fraction(0)>=1.

func pouch() -> bool:
	return run.d.delivered.has(0)

func knows() -> bool:
	return pouch() or state.plate

func mark() -> String:
	return "«"+SYMBOLS[state.seal].to_lower()+"», "+TAGS[state.seal]

func signed() -> bool:
	return state.signed

func flags() -> Array:
	return [state.grid,state.coil,fixed(),state.signed,state.yard]

func status(id:int) -> String:
	match id:
		0:
			if state.grid:return "В зале работает электричество. Ставни открыты."
			if lit():return "Поднимите рубильник в зале ожидания. Питание от вагона уже есть."
			return "Освободите вход в № 001 и включите щиток справа от двери."
		1:
			if state.coil:return "Тимур получил катушку. Привод готов к испытанию."
			if state.part:return "Зайдите во двор за вокзалом. Положите катушку на верстак у Тимура."
			if knows():return "Ищите ящик с клеймом "+mark()+". "+PLACES[state.seal]+"."
			return "Сравните клейма на ящиках с табличкой башни или накладной из сумки № 001."
		2:
			if fixed():return "Сигнал проверен. Мастерская меняет профиль инструмента бесплатно."
			if not state.grid or not state.coil:return "Восстановите питание и соберите привод в мастерской."
			return "Проверьте сигнал у семафора слева от вокзала."
		3:
			if state.signed:return "В журнале появилась отметка о приёме первого груза."
			if not state.grid:return "Сначала верните свет в зал. Затем проверьте почтовый лоток № 001."
			if shipped():return "Отправка засчитана. Поставьте штамп в журнале у Веры."
			return "Сдайте лёд с порога № 001 через почтовый лоток."
		4:
			if state.yard:return "Лампы горят. В сумерках видно обе дорожки к башне."
			if not state.grid:return "Подайте питание в зал. Дворовая линия начинается у дома обходчика."
			return "Включите фонари на крыльце дома за штабелем посылок."
	return ""

func destination(id:int) -> String:
	match id:
		0:return "board" if lit() else "power"
		1:return "bench" if state.part else ("box%d"%state.seal if knows() else "tower")
		2:
			if not state.grid:return destination(0)
			if not state.coil:return destination(1)
			return "key"
		3:
			if not state.grid:return destination(0)
			return "log" if shipped() else "port"
		4:return "yard" if state.grid else destination(0)
	return ""

func short_goal() -> Array:
	var id:int=state.selected
	if id<0 or id>=TITLES.size() or flags()[id]:return []
	var key:=destination(id)
	var caption:String={"board":"Рубильник в зале","key":"Семафор","power":"Щиток № 001",
		"tower":"Клеймо на башне","log":"Журнал Веры","bench":"Верстак","port":"Лоток № 001","yard":"Крыльцо обходчика"}.get(key,"Ящик "+TAGS[state.seal])
	return [caption,NODES[key]]

func track(id:int) -> void:
	if id>=0 and id<TITLES.size() and not flags()[id]:
		state.selected=id
		state.accepted[id]=true
	else:state.selected=-1

func _advance(id:int) -> void:
	if state.selected!=id and state.selected!=-1:return
	state.selected=-1
	if id==3:return
	for next in [0,1,2,3]:
		if not flags()[next] and (next!=3 or state.accepted.has(3)):
			track(next)
			break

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

func _view(name_text:String,kicker:String,body:String,options:Array,extra:String="") -> void:
	card={"name":name_text,"kicker":kicker,"body":body,"rows":options,"extra":extra}

func _speak(who:int,body:String,options:Array) -> void:
	_view(PERSON[who],ROLE[who],body,options)

func open(id:String) -> void:
	state.visited=true
	object=id
	actor=id if id in ["vera","timur"] else ""
	if actor!="":
		var repeat:bool=state.known.get(id,0)>0
		state.known[id]=state.known.get(id,0)+1
		_talk(id,repeat)
	else:_inspect(id)

func _talk(id:String,again:bool) -> void:
	if id=="vera":
		var intro:="С возвращением. " if again else "Я Вера, сегодня дежурю. "
		var text:=""
		var replies:=[]
		if fixed():
			text="Сигнал виден до самого поворота. А вот за поворотом по-прежнему тихо."
			replies.append(["Как прошёл вызов?","air"])
		elif state.grid:
			text="Вчера я читала расписание при свече. Сегодня видно даже мелкий шрифт."
			if state.coil:replies.append(["Проверим семафор вместе.","test"])
			else:replies.append(["Что ещё осталось?","parts"])
		elif lit():
			text="В почтовом свет уже есть. Мы можем запитать от него весь зал. Остался рубильник на стене, слева от стойки."
			replies.append(["Я включу его.","power"])
		else:
			text="Вон тот красный почтовый видите? У него свой аккумулятор. Если включить щиток у двери, мы вернём свет в зал."
			replies.append(["Возьмусь за питание.","power"])
		if not state.signed and state.grid:replies.append(["Что за квитанция?","mail"])
		if not fixed():replies.append(["С кем вы держите связь?","air"])
		else:replies.append(["Узнать про мастерскую.","tools"])
		replies.append(["До встречи." if fixed() else "Зайду позже.","leave"])
		_speak(0,intro+text,replies)
	else:
		var hello:="Снова в гости? " if again else "Тимур. Я здесь за всю механику. "
		var replies:=[]
		var body:=""
		if fixed():
			body="Реле щёлкает как часы. У нас с тобой уговор. Верстак твой, меняй заточку хоть каждый рейс."
			replies.append(["Что даёт заточка?","tools"])
		elif state.coil:
			body="Привод собран. Хочешь увидеть, как взлетит крыло? Подай ток и проверь рычаг на самом семафоре."
			replies.append(["Иду проверять.","test"])
		elif state.part:
			body="Ну и глаз! Ты уже нашёл катушку. Положи на верстак у дальней стены. Я зажму контакты."
			replies.append(["Идём к верстаку.","parts"])
		else:
			body="Без катушки крыло семафора не поднять. Мне прислали три ящика. Вскрывать все нельзя, два опломбированы для соседей."
			replies.append(["Я найду катушку.","parts"])
		replies.append(["А как же водонапорная башня?","tower_story"])
		replies.append(["Загляну позже.","leave"])
		_speak(1,hello+body,replies)

func _inspect(id:String) -> void:
	if id.begins_with("box"):
		var n:=int(id.right(1))
		var note:String="В накладной из сумки значится "+mark()+"." if pouch() else ("На водомере то же клеймо, что на нужной катушке. Ищем "+mark()+"." if state.plate else "На сургуче метка мастерской. Проверьте накладную в сумке № 001 или табличку на башне.")
		var rows:=[]
		if not state.part and not state.misses.has(n):
			rows.append(["Сверить пломбу и взять катушку","take_box"])
		elif state.part and n==state.seal: note="Эту катушку вы уже забрали."
		else:note="Эта посылка для соседнего поста. Пломба цела."
		rows.append(["Оставить на месте","leave"])
		_view("Ящик "+TAGS[n],"ПОЧТА   /   "+SYMBOLS[n],note,rows,"box"+str(n))
		return
	match id:
		"yard":
			if state.yard:
				_view("Двор освещён","ДОМ ОБХОДЧИКА","Тропа к башне больше не теряется в темноте. На стекле с внутренней стороны проступил отпечаток ладони.",[["Отойти","leave"]])
			elif state.grid:
				_view("Линия двора","ДОМ ОБХОДЧИКА","На счётчике ожил красный глазок. На дверце от руки приписано «Зажги дорожку, а то в метель из-за ёлок не видно дома».",[["Включить дворовые огни","wire"],["Пока оставить","leave"]])
			else:
				_view("Записка на щитке","ДОМ ОБХОДЧИКА","На дверце карандашом выведено «Вера, как будет свет в зале, включи во дворе. А то в метель из-за ёлок не видно дома».",[["Помочь с питанием","accept0"],["Запомнить и вернуться позже","leave"]])
		"board":
			if state.grid:
				_view("Рабочий ввод","ЭЛЕКТРОЩИТОВАЯ","Горят лампы зала и подсветка циферблата. На привод семафора подано напряжение.",[["Проверить следующие работы","tasks"],["Закрыть","leave"]])
			elif lit():
				_view("Резерв от № 001","ЭЛЕКТРОЩИТОВАЯ","Зелёный огонёк на входе. Вольтметр показывает 24 В. Контакты уже под напряжением.",[["Поднять рубильник","connect"],["Оставить как есть","leave"]])
			else:
				_view("Вход обесточен","ЭЛЕКТРОЩИТОВАЯ","Подпись на проводе ведёт к почтовому вагону № 001. Щиток внутри справа от входа.",[["Отметить щиток на поезде","accept0"],["Закрыть","leave"]])
		"tower":
			state.plate=true
			if not state.part:track(1)
			_view("Мастерская пути","ТАБЛИЧКА НА ВОДОМЕРЕ","У насоса и семафора одинаковая обмотка. На табличке выбито "+mark()+".\n"+PLACES[state.seal]+" есть ящик с таким клеймом.",[["Запомнить маркировку","leave"]],"box%d"%state.seal)
		"key":
			if fixed():_view("Проба пройдена","СЕМАФОР  /  01","Контрольная лампа горит ровно. Металлическое крыло встало на упор. Состав остаётся на месте.",[["Закрыть","leave"]])
			elif state.grid and state.coil:
				_view("Оба контакта готовы","СЕМАФОР  /  01","Вера следит за сигналом. Рычаг проверяет только местную линию. За стеклом заметно дрожит стрелка.",[["Потянуть рычаг","signal"],["Проверю позже","leave"]])
			else:_view("Крыло опущено","СЕМАФОР  /  01",status(2),[["Отметить следующую работу","accept2"],["Закрыть","leave"]])
		"bench":
			if fixed():_jig()
			elif state.coil:_view("Привод собран","МАСТЕРСКАЯ",status(2),[["Отметить работу","accept2"],["Закрыть","leave"]])
			elif state.part:_view("Медная катушка","МАСТЕРСКАЯ","На колодке две свободные клеммы. По маркировке подходит катушка "+TAGS[state.seal]+".",[["Поставить катушку в реле","fit"],["Сохранить до встречи с Тимуром","leave"]])
			else:_view("На верстаке","МАСТЕРСКАЯ",status(1),[["Найти отправление","accept1"],["Закрыть","leave"]])
		"log":
			state.log_read=true
			var rows:=[]
			if state.grid and not state.signed:
				rows.append(["Поставить почтовый штамп","sign"] if shipped() else ["Проверить приём льда","mail"])
			rows.append(["Что в графе ответа?","listen"])
			rows.append(["Положить журнал","leave"])
			_view("Журнал вызовов","ПОСТ  01    /    ИНЕЙ","Вера аккуратно меняет карандаш на красный перед каждым вызовом. Для ответа у неё синий. Его даже не точили.",rows,"log")
		"radio":_view("Частота поста","СВЯЗЬ   /   ОЛЬХОВАЯ","Слышно, как ветер трётся о крышу тамбура. За шумом приёмника уже давно не разобрать голосов.",[["Послушать линию","listen"],["Отойти","leave"]])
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
		"again":_talk(actor,true)
		"air":
			_speak(0,"С Ольховой. Каждый вечер в 19:10 зову их. Журнал на стойке. Даже пустую строку надо заверить подписью.",[["А что на линии?","listen"],["Вернуться к делу.","again"],["Уйду пока.","leave"]])
		"power":
			track(0)
			_speak(0,status(0),[["Хорошо.","leave"],["Ещё вопрос.","again"]])
		"parts":
			track(1)
			_speak(1 if actor=="timur" else 0,status(1)+(" Сумка уже у вас." if pouch() and not state.part else ""),[["Пойду посмотрю.","leave"],["Ещё вопрос.","again"]])
		"tower_story":
			_speak(1,"Когда связь пропала, я оставил в башне записку и две пары сухих рукавиц. Каждую неделю проверяю. Всё там.",[["А где искать катушку?","parts"] if not state.coil else ["Вернуться к делу.","again"],["До встречи.","leave"]])
		"tools":_speak(0 if actor=="vera" else 1,"Верстак у дальней стены мастерской. Там можно менять ширину и глубину следа. Вернёшься с другой задачей — поставим другую насадку.",[["Спасибо.","leave"]])
		"test":
			track(2)
			_speak(0 if actor=="vera" else 1,status(2),[["Договорились.","leave"]])
		"mail":
			track(3)
			_view("Первое отправление","ПОЧТА   /   ПРОВЕРКА",status(3)+" Вера хранит все квитанции до восстановления связи.",[["Проверю.","leave"]])
		"listen":
			state.ring=run.d.elapsed
			run.sound.emit("radio")
			_view("Ольховая, приём","ЖУРНАЛ   /   19:10","В графе ответа ставят только время. Вся колонка чистая. Под обложкой лежат шесть готовых к отправке конвертов без штемпеля.",[["Закрыть","leave"]],"log")
		"take_box":
			var n:=int(object.right(1))
			if state.part:return false
			track(1)
			if n!=state.seal:
				state.misses[n]=true
				_view("Чужая пломба","СОРТИРОВКА","Получатель на обороте бирки другой. "+status(1),[["Оставить ящик","leave"]])
			else:
				state.part=true
				run.sound.emit("loot")
				_view("Катушка на месте","СОРТИРОВКА","Под промасленной бумагой лежит катушка 24 В. В мастерской во дворе её ждёт Тимур.",[["Отнести в мастерскую","leave"]])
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
			_advance(1)
			run.sound.emit("place")
			run.notify("Привод семафора собран","good")
			card={}
		"signal":
			if not state.grid or not state.coil or fixed() or object!="key":return false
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
