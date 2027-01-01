extends "res://station/consignment.gd"
## Местные задания. Здесь нет ссылок на 3D-узлы. Состояние доступно даже
## при выгруженной станции, а выполненную работу читаем из самой партии.
const SITE=0
const Plan=preload("res://station/plan.gd")
const TAGS=["К-17","Р-42","Т-09"]
const SYMBOLS=["ЁЛКА","ЗВЕЗДА","КОЛЕСО"]
const PLACES=["На тележке у вокзала","В штабеле во дворе за вокзалом","Под навесом на тропе к башне"]
const TITLES=["В окнах горит свет","Медная катушка","Проба сигнала","Квитанция № 001","Огни во дворе"]

func fixed() -> bool:
	return run.d.restored.get(SITE,false)

func lit() -> bool:
	return run.d.cars.get(0,{}).get("powered",false) or run.clear_fraction(0)>=1.

func shipped() -> bool:
	return run.Power.accepted(run.d,0)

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

# Номер на ящике и клеймо производителя — две разные улики.
const FIGURES=["три яруса еловых веток","пять лучей от общего центра","восемь спиц в ободе"]
const POSTS=["Платформа, у тележки","За вокзалом, у двора","Навес на тропе к башне"]
const ROUTES=["Ключевой","Речная","Таёжный"]
const STROKES=["Короткий","Длинный"]
const PATTERN=["001","010","100","101","110","011"]
const ENTRY="«У реле с одной риской обратный первый контакт. С двумя — последний. Короткий меняй на длинный и наоборот. Т.»"
const COPPER=["","На латунной втулке одна глубокая риска. По краям видны следы паяльника.","На латунной втулке две глубокие риски. По краям видны следы паяльника."]
const STRIP="Вызов из зала"
const RULE="Поля журнала · Тимур"
const SLEEVE="Втулка реле"

func setup_notes()->void:
	state.merge({"noted":{},"help":{},"guess":-1,"pointed":false,"crossed":{},"heard":false,"verified":fixed(),
		"input":"","phrase":-1,"returning":{},"life":{},"echo":0,"notes_opened":false},false)
	# Схема вызова не совпадает с номером ящика, её нельзя вычислить
	# из первой загадки. Три контакта остаются теми же после загрузки.
	if state.phrase not in range(PATTERN.size()):state.phrase=randi_range(0,PATTERN.size()-1)
	# Начатую в старой партии пробу заканчивают по прежнему ключу.
	# У новых реле одна или две насечки, без ещё одного броска генератора.
	if not state.has("winding") or state.winding not in [0,1,2]:
		state.winding=0 if state.heard or state.verified or not state.input.is_empty() else 1+posmod(state.phrase+state.seal,2)
	if not state.get("sources") is Dictionary:state.sources={}
	if not state.get("help_for") is Dictionary:state.help_for={}
	if state.log_read:remember("log")
	if state.plate:save_source("plate",watermark())
	if state.coil or state.noted.has("bench"):record_sleeve()
	if state.log_read or state.noted.has("keys"):record_rule()
	if state.heard:save_source("strip",strip_text())
	if fixed():state.verified=true
	if state.part:state.guess=-1
	if state.guide not in ["timur","vera"]:state.guide=""

func save_source(key:String,text:String)->void:
	if text!="" and not state.sources.has(key):state.sources[key]=text

func record_rule()->void:
	if state.winding!=0:save_source("rule",ENTRY)

func record_sleeve()->void:
	if state.winding!=0:save_source("sleeve",COPPER[state.winding])

func watermark()->String:
	return "Вокруг надписи «Обмотка 24 В» проступил оттиск. На меди различимы "+FIGURES[state.seal]+"."

func strip_text()->String:
	return "Порядок вспышек — "+spells(message())+"."

func remember(key:String)->void:
	if not state.noted.has(key):state.noted[key]=true

func status(id:int) -> String:
	match id:
		0:
			if state.grid:return "В зале светло. Ставни открыты."
			if lit():return "В почтовом свет уже есть. Подайте ток в зал ожидания."
			return "Найдите источник питания для вокзала."
		1:
			if state.coil:return "Обмотка на месте. Семафор можно испытать."
			if state.part:return "В руках катушка. Соберите привод в мастерской."
			if state.guess>=0:return "Ваша отметка на ведомости — "+TAGS[state.guess]+". Проверьте ящик."
			if knows():return "Сопоставьте оттиск и ведомость. Какая посылка для «Инея»?"
			return "Найдите катушку для семафора. Проверьте следы на почте или у башни."
		2:
			if fixed():return "Станок доступен. Меняйте профиль инструмента бесплатно."
			if not state.grid or not state.coil:return "Сначала нужны свет в зале и привод в мастерской."
			if state.verified:return "Связь с постом установлена. Проверьте ход крыла."
			return "Ответьте на вызов поста у семафора."
		3:
			if state.signed:return "Квитанция в журнале. Первая отправка принята."
			if not state.grid:return "Для проверки приёма нужен свет в зале."
			if shipped():return "Первый груз учтён. Заверьте квитанцию на посту."
			return "Испытайте почтовый лоток вагона № 001."
		4:
			if state.yard:return "Теперь с крыльца видно обе тропы."
			if not state.grid:return "Дворовая линия обесточена вместе с залом."
			return "Зажгите фонари до дома обходчика."
	return ""

func badge_text(id:int)->String:
	match id:
		0:return "Свет в зале" if lit() else "Питание вокзала"
		1:
			if state.part:return "Привод семафора"
			if state.guess>=0:return "Проверить "+TAGS[state.guess]
			return "Сравнить клейма" if knows() else "Медная катушка"
		2:return "Проба сигнала"
		3:return "Квитанция" if shipped() else "Проверить лоток"
		4:return "Свет во дворе"
	return ""

func message()->String:
	return PATTERN[state.phrase]

func answer()->String:
	var input:=message()
	if state.winding==0:return input
	var pos:=0 if state.winding==1 else 2
	return input.left(pos)+str(1-int(input[pos]))+input.substr(pos+1)

func spells(digits:String)->String:
	var bits:=PackedStringArray()
	for digit in digits:bits.append(STROKES[int(digit)].to_lower())
	return " · ".join(bits)

func notes(id:int)->Array:
	var book:=[]
	var seen:Dictionary=state.noted
	match id:
		0:
			if seen.has("vera_feed"):book.append(["Вера","Под окнами почтового проходит сдвоенный провод. На нём ещё держится медная бирка вокзала."])
			if seen.has("feed"):book.append(["Шкаф в зале","Кабель от аккумулятора № 001 приходит на резервный ввод слева от стойки."])
			if lit():book.append(["Вагон № 001","Лампы горят. Значит, на вводе уже есть напряжение."])
			if state.grid:book.append(["Изменилось на станции","Ставни поднялись, освещение зала и местная линия связи работают."])
		1:
			if state.plate:book.append(["Водомер",state.sources.get("plate",watermark())])
			if pouch():book.append(["Копия из сумки № 001","«Иней. Две обмотки на 24 В». На обороте оттиск — "+FIGURES[state.seal]+"."])
			if seen.has("mechanic"):book.append(["Тимур","Семафор и насос брали с одного завода. На сургуче должен быть тот же рисунок, что на водомере."])
			if seen.has("bench"):book.append(["Мастерская","Реле без обмотки. В тисках зажата бирка с пометкой «Чужую почту не вскрывать»."])
			if seen.has("mittens"):book.append(["На башне","Тимур всякий раз меняет отсыревшие рукавицы. Говорит, однажды они понадобятся."])
			if seen.has("vera_freight"):book.append(["Вера","Номера получили уже на перроне. Напротив каждого в ведомости срисовали пломбу."])
			for n in 3:
				if state.misses.has(n):book.append(["Осмотрено · "+TAGS[n],"На внутреннем ярлыке — пост «"+ROUTES[n]+"». Пломба цела."])
				elif state.crossed.has(n) and not state.part:book.append(["Отложено · "+TAGS[n],"Оттиск на копии и рисунок на пломбе не сошлись."])
			if state.part:book.append(["Мастерская пути","Катушка "+TAGS[state.seal]+(" поставлена в реле." if state.coil else " у меня. Под обёрткой осталась сухая медь.")])
		2:
			if state.sources.has("sleeve"):book.append([SLEEVE,state.sources.sleeve])
			if state.sources.has("rule"):book.append([RULE,state.sources.rule])
			if state.heard:book.append([STRIP,state.sources.get("strip",strip_text())])
			if seen.has("log") or seen.has("air"):
				var calls:="Ольховую вызывают каждый вечер в 19:10. Графа ответа пока пуста."
				if run.d.chapter.line.doors:calls="Синим карандашом Вера вписала в графу ответа первое слово с Ольховой — «Слышу»."
				book.append(["Вызовы с поста",calls])
			if seen.has("keys") and state.winding==0:book.append(["На обороте ключа","Для местной пробы надо вернуть три сигнала в том же порядке. Контакты различаются длиной."])
			if state.verified:book.append(["Ответ принят","Реле сработало. Рычаг разблокирован."])
			if fixed():book.append(["Перед мастерской","Крыло поднялось. Тимур открыл доступ к станку для правки кромки."])
		3:
			if seen.has("mail"):book.append(["Почтовый штамп","Вера записывает груз с вагона № 001. Пустая проба не оставляет отметки."])
			if shipped():book.append(["Вагон № 001","Почтовая линия проверена. Запись об отправке доступна на вокзале."])
			if state.signed:book.append(["Квитанция","В журнале вызовов стоит штамп «Принято»."])
		4:
			if seen.has("yard"):book.append(["Записка на щитке","«Вер, оставь лампы по тропе. Из-за ёлок не видно дома»."])
			if state.grid:book.append(["Вокзал","После включения зала под напряжением и линия дома обходчика."])
			if state.yard:book.append(["Двор","Фонари вдоль настила и тропы уже горят."])
	if book.is_empty():book.append(["Пока без записей","Всё, что удастся прочитать, услышать и проверить, останется на этой странице."])
	return book

# Точный ответ запрашивают только для текущего шага. Если игрок уже
# нашёл клеймо, помощь по пути до башни не должна называть нужный ящик.
func _stage(id:int)->String:
	match id:
		0:return "switch" if lit() else "source"
		1:return "fit" if state.part else ("compare" if knows() else "seal")
		2:
			if not state.grid:return _stage(0)
			if not state.coil:return _stage(1)
			return "test" if state.verified else ("relay" if state.heard else "call")
		3:
			if not state.grid:return _stage(0)
			return "sign" if shipped() else "send"
		4:return "lights" if state.grid else _stage(0)
	return ""

func assistance(id:int)->int:
	if state.help_for.has(id) and state.help_for[id]!=_stage(id):return 0
	return clampi(state.help.get(id,0),0,3)

func suggest(id:int)->void:
	if id not in range(TITLES.size()) or flags()[id]:return
	var n:=assistance(id)
	state.help[id]=0 if n==3 else n+1
	state.help_for[id]=_stage(id)
	if n==2:
		clear_guide()
		state.selected=id
		state.accepted[id]=true
		if id==1:state.pointed=false

func suggest_text(id:int)->String:
	var n:=assistance(id)
	if n==0:return "Подсказки открываются по одной. Третья покажет следующий шаг."
	var clues:Array
	match _stage(id):
		"source":clues=["Ночью посту хватило бы и одного аккумулятора.",
			"Куда идёт сдвоенный провод от вокзала? Поищите у него медную бирку.",
			"В почтовом № 001 поднимите рычаг на щитке справа за дверью."]
		"switch":clues=["Свет в вагоне есть, а в зале темно.",
			"Рядом со стойкой есть шкаф. Проверьте, где заканчивается провод от вагона.",
			"Поднимите рубильник на стене слева от стойки в зале ожидания."]
		"fit":clues=["Катушке нужна пара клемм.",
			"В мастерской за вокзалом найдите прибор с недостающей обмоткой.",
			"Поставьте катушку на верстаке у дальней стены мастерской."]
		"seal":clues=["Тимур знает, какое отношение к семафору имеет насос.",
			"Сверьте пломбы с заводским знаком насоса или с накладной из почтового.",
			"Осмотрите водомер на башне. Подойдёт и накладная из сумки в окне № 001."]
		"compare":clues=["Номер на коробке поставили здесь. На заводе оставили другой знак.",
			"Сравните число лучей, спиц или ярусов с тремя рисунками в ведомости.",
			"Нужен ящик "+TAGS[state.seal]+". "+PLACES[state.seal]+"."]
		"call":clues=["У лампы есть местная линия.",
			"Пульт в зале связан с двумя контактами под крылом семафора.",
			"Запросите вызов на ключе семафора у перрона."]
		"relay":
			if state.winding==0:
				clues=["На старом ключе сохранилась табличка.","Сверьте длины на двух лентах слева направо."]
			else:
				clues=["Присмотритесь к метке на корпусе реле.",
					"Сверьте число рисок на втулке с записью Тимура. Меняется длина только одного сигнала."]
			clues.append("На ключе семафора введите "+spells(answer())+". Затем отправьте ответ.")
		"test":clues=["Крыло ещё опущено.","Посмотрите, что освободил замок под крышкой.","Потяните нижний рычаг семафора у перрона."]
		"sign":clues=["У дежурной не хватает одной подписи.","На стойке рядом с журналом лежит штамп.",
			"Откройте журнал перед Верой и поставьте штамп."]
		"send":clues=["Для проверки нужно что-то отправить.","Сопоставьте лоток у двери почтового и запись Веры о приёме груза.",
			"Передайте лёд с трапа № 001 через лоток. Полная расчистка вагона тоже засчитывается."]
		"lights":clues=["Загляните во двор за вокзалом.","Осмотрите крыльцо в конце тропы. Выключатель нужен тому, кто возвращается домой в темноте.",
			"Сверните за штабель посылок и найдите выключатель на крыльце дома."]
		_:return ""
	return clues[n-1]

func compare(n:int)->bool:
	if state.part or state.guess>=0 or n not in range(3) or not knows() or state.crossed.has(n) or state.misses.has(n):return false
	if n!=state.seal:
		state.crossed[n]=true
		return false
	state.guess=n
	state.pointed=false
	state.accepted[1]=true
	return true

func mark_choice()->bool:
	if state.guess not in range(3) or state.part:return false
	state.selected=1
	state.help[1]=0
	state.pointed=not state.pointed
	if state.pointed:clear_guide()
	return true

# Новый указатель выбирает игрок. Автоматический переход к следующему
# делу через track() не должен снимать поставленную на карте метку.
func clear_guide()->void:
	state.guide=""
	state.guide_for=-1
	run.d.halt_pin=[]

func follow(id:int)->void:
	track(id)
	if state.selected>=0:clear_guide()

func track(id:int) -> void:
	if id!=1:state.pointed=false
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

