extends RefCounted
## Действие совершается у соответствующего предмета. Вопрос, ошибочная
## попытка, подсказка и решение — четыре независимых события.
const Speech=preload("res://station/stops/speech.gd")
const H=Speech.H
const RINGS:=["Круг","Треугольник","Квадрат"]
# У этих предметов после первого осмотра ещё есть работа.
const WORK_POINTS:=["chute","bench","plank","foot_a","foot_b","bus","winch","cradle","feed","photos","tripod","vents","lens"]
const PINE_CHECKS:={
	"reverse":["bench","Длинная скамья","Приподнимаю скамью, разворачиваю. Теперь стучит другая ножка. Место на полу то же."],
	"solid":["foot_a","Подкос А","Не шелохнулся. Даже карандашная риска на месте."]}
const LABELS:=["закрыта","половина","открыта"]
var local
var run
var zone:int
var s:Dictionary
var object:=""
var again:=false
var ticket:=0
var page_id:="device"
var parcel:=-1

func _init(course,n:int)->void:
	local=course
	run=course.run
	zone=n
	s=H.state(run.d,n)

func open(id:String)->void:
	if H.quiet(run.d) or not (id in H.ROSTER[zone] or id in H.DEVICES[zone]):return
	again=s.seen.has(id)
	# Первую встречу в окошке помним отдельно. Просмотр материалов
	# после знакомства не должен разыграть его повторно и наоборот.
	if id=="sonya" and not again:s.at_window=not H.introduced(run.d)
	if id=="ship":s.asked=true
	if not _pending_at(id):H.forget(run.d,zone,id)
	object=id
	local.actor=id if id in H.ROSTER[zone] else ""
	local.object=id
	s.seen[id]=true
	s.visited=true
	parcel=-1
	_show()

func _pending_at(id:String)->bool:
	match id:
		"cart":return not s.done or H.envelope(run.d)>0
		"tins":return not s.lunch
		"photos":return not s.aligned and not s.done
		"plank":return not s.plank and not s.done
	return not s.done and id in WORK_POINTS

func _page(title:String,words:String,rows:Array=[],art:String="",offer:bool=false)->void:
	# Нажатие «Ввод» при чтении таблички не должно выдать подсказку.
	var leave:=["Отойти" if local.actor.is_empty() else "До встречи.","leave"]
	var reading:=rows.is_empty()
	if reading:rows.append(leave)
	var tins:=object in ["tins","marat"]
	if offer and not (s.lunch if tins else s.done):
		var asked:int=s.get("lunch_help",0) if tins else s.help
		rows.append(["Нужна наводка" if asked==0 else "Перечитать наводку","tip"])
	if not reading:rows.append(leave)
	var tag:String=H.NAMES[zone]+"   /   "
	tag+=Speech.STAFF[local.actor][1] if local.actor!="" else "№ %03d"%(H.SPOTS[zone]+1)
	if local.actor=="raya" and s.returned:tag=H.NAMES[zone]+"   /   В автобусе у окна"
	if local.actor=="stoker" and s.returned:tag=H.NAMES[zone]+"   /   У тележки"
	page_id="device"
	ticket+=1
	local._view(title,tag,words,rows,art)
	local.card.halt=zone
	local.card.ticket=ticket

func _show(feedback:String="")->void:
	if local.actor!="":
		_talk()
		return
	match zone:
		0:_post()
		1:_pine()
		2:_bus(feedback)
		3:_camera(feedback)
		4:_pit(feedback)
		5:_north(feedback)
		6:_dry(feedback)
		7:_lake(feedback)

func _talk()->void:
	var rows:=[]
	var title:String=Speech.STAFF[object][0]
	var words:=Speech.line(object,s,run.d,again)
	if object=="arkady" and run.d.halts.get(3,{}).get("done",false) and not s.framed:
		rows.append(["Показать снимок с моста","frame"])
	var q:=Speech.question(object,s,run.d)
	if not q.is_empty():rows.append([q[0],"story"])
	var extra:=Speech.neighbours(object,s)
	if not extra.is_empty():rows.append([extra[0],"neighbours"])
	if object=="arkady" and not s.framed and not s.get("family",false):
		var bridge:Dictionary=run.d.halts.get(3,{})
		if bridge.get("seen",{}).has("models"):
			rows.append(["На кораблике у Гриши ваше имя?","brother"])
	if object=="sonya" and not again and not H.introduced(run.d):
		rows.push_front(["Сонька? Я же тебя вот такой помню.","milk"])
	if s.done and not q.is_empty() and zone>0 and not run.d.restored.get(zone,false):
		rows.append(["Что ещё осталось у путей?","access"])
	_page(title,words,rows,"",not q.is_empty())

func _post()->void:
	if object=="chute":
		var text:="Натёрто до блеска. Только две ледяные пробки торчат над досками."
		if s.chips==1:text="На спуске ещё одна ледяная ступенька."
		if s.done:text="Пеньковая верёвка чуть подрагивает. Внизу истопник уже готов подхватить мешок."
		_page("Почтовый жёлоб",text,[],"",true)
	else:
		var id:=H.envelope(run.d)
		var rows:=[]
		var note:="Рукавицы висят на ручках. Чтобы положить сюда мешок, надо сперва освободить жёлоб."
		if s.done:
			note="Сюда спускают почту, найденную у вагонов № 001–003. Сейчас для меня ничего нет."
			if id>0:
				note="Между рукавицами виден уголок посылки. На обёртке ещё тают снежинки."
				rows.append(["Взять посылку у пути","mail_%d"%id])
		_page("Тележка Лиды",note,rows)

func _pine()->void:
	if s.done:
		_page("Где перекос","На скамье тесно. Егор всё-таки оставил себе ведро." if s.returned else "Пятка села в паз. Нажимаю на один край скамьи, потом на другой. Стоит ровно.")
		return
	match object:
		"bench":
			_page("Длинная скамья","От лёгкого нажима качается. На всех ножках карандашные риски на одной высоте.",[["Повернуть скамью другим концом","reverse"]],"",true)
		"plank":
			var note:="По кромке этой доски Егор выставлял окна. На двух опорах веранды белеют зарубки."
			var rows:=[]
			if s.plank:note="Доска лежит на опорах. У А зарубка вровень с кромкой. У Б между ними палец проходит."
			else:rows.append(["Положить доску на две опоры","lay"])
			_page("Проверочная доска",note,rows,"",true)
		"foot_a":
			_page("Подкос А","Сухое дерево. Низ плотно сидит в пазу. Даже тонкая щепка не проходит.",[["Попробовать приподнять","solid"]],"",true)
		"foot_b":
			var words:="Под досками наледь. В глубине видна ржавая пятка опоры."
			var rows:=[]
			if s.chips==3:
				words="Лёд сошёл. Подпятник вышел из паза."
				if s.plank:rows.append(["Подвести опору под кромку","wedge"])
				else:words+=" Без прямой доски не разглядеть, на сколько поднимать."
			_page("Подкос Б",words,rows,"",true)

func _bus(note:String)->void:
	match object:
		"timetable":_page("Последний рейс","У обеих остановок ждут люди. Антон не может задержать рейс ни на минуту. На плане у канатки указано время в пути.",[],"timetable",true)
		"map":_page("Привокзальная площадь","Путь от гаража до проходной. Время посадки уже в пути. Расписание у касс.",[],"map",true)
		"bus":
			var words:="Рая ждёт у касс с 18:08, смена у канатки с 18:12. Завод закрывает ворота в 18:19. Стоять на остановках нельзя."
			var rows:=[]
			if s.done:words="В рейсовом листе новая очерёдность. Рая и вся смена будут у проходной в 18:18."
			else:
				rows=[["Сменить маршрут","turn_bus"],["Утвердить рейс","send_bus"]]
				words+="\nСейчас — "+H.BUS_ROUTES[s.route].to_lower()+"."
			_page("Маршрут Антона",words if note=="" else note,rows,"bus",true)

func _camera(note:String)->void:
	if object=="models":
		_page("Корабли из коры","На самом большом две трубы. На корме выведено «Аркадий». В углу той же краской нарисованы три деления.",[],"",true)
		return
	if s.done:
		_page("Снимок под мостом","На обороте отпечатка Гриша вывел адрес маяка. Копия осталась у меня.",[],"photo")
		return
	var rows:=[]
	var words:="Под настилом свежая краска. Что так аккуратно обошла кисть?"
	if object=="winch":
		words="На тросе три метки. Отсюда можно менять высоту. Резкость и спуск затвора — у соседнего видоискателя."
	else:
		var focus:String=["поручень","балка","дальний берег"][s.focus]
		words+="\nВ фокусе — "+focus+"."
		rows.append(["Перевести фокус","focus"])
		rows.append(["Сделать снимок","snap"])
	if s.level>0:rows.append(["Опустить люльку","down"])
	if s.level<2:rows.append(["Поднять люльку","up"])
	_page("Привод люльки" if object=="winch" else "Видоискатель",words if note=="" else note,rows,object,true)

func _pit(note:String)->void:
	if object=="board":
		_page("Прерванная игра","Чёрная дамка на в5. Под кружкой нашлась белая." if s.lights&4 else "В сумерках фигурки сливаются с доской. На проводе над ней бирка «3».",[],"",true)
	elif object=="tins":
		var words:="У обеих крышек вмятина ровно посередине. Марат ищет свой обед."
		var rows:=[]
		if s.lunch:words="Марат открывает правый судок.\nМарат — Ась, ты нарочно по новой молотком? Чтобы я её на ощупь?..\nАся — А как же."
		else:
			if not s.heft&1:rows.append(["Приподнять левый","left_tin"])
			if not s.heft&2:rows.append(["Приподнять правый","right_tin"])
			rows.append(["Подать левый судок","old"])
			rows.append(["Подать правый судок","new"])
		_page("Чей обед",words if note=="" else note,rows,"tins",true)
	else:
		var rows:=[]
		if not s.done:rows=[["Переключить I","flip0"],["Переключить II","flip1"],["Переключить III","flip2"],["Отключить всё","dark"]]
		var words:="К некоторым лампам подходят два провода. Рычаг меняет состояние всех ламп на своём проводе. Хватит ли света на весь двор?"
		if s.done:words="Теперь видно и клеть, и кран с водой. Оба игрока сразу наклонились над доской проверять, где стояла дамка."
		_page("Свет во дворе",words,rows,"feed",true)

func _north(note:String)->void:
	if object=="panorama":
		var words:="День, месяц, направление ветра. Зажим для следующего снимка пуст."
		if s.returned:words="На свежей панораме виден подход к тоннелю. Тамара отметила паровой кожух над № 307–318 и вход в боковой зал у № 353."
		elif s.done:words="Штатив выровнен. Тамара оставит снимок к следующему приезду."
		_page("Стойка наблюдений",words,[],"panorama" if s.returned else "")
	elif object=="tripod":
		if s.done:_page("Штатив","Три ножки стоят по старым меткам. Площадка не качается.")
		else:
			var rows:=[]
			if s.aligned:rows=[["Укрепить доску слева","left_leg"],["Укрепить доску справа","right_leg"]]
			_page("Под штативом",note if note!="" else ("Какой край просел, если смотреть из-за камеры?" if s.aligned else "Ножки в меловых кружках. Тамара держит на стекле два снимка, сделанных с этой точки."),rows,"",true)
	else:
		var rows:=[]
		if not s.aligned:
			rows=[["Повернуть влево","ccw"],["Повернуть вправо","cw"],["Сдвинуть влево","minus"],["Сдвинуть вправо","plus"],["Сравнить","align"]]
		var words:="Нижний снимок закреплён. Совместите дальний хребет на обоих кадрах."
		if s.aligned:words="Вершины совпали. Внизу у самого штатива между досками проступила щель."
		_page("Снимки на просвет",words if note=="" else note,rows,"photos",true)

func _dry(note:String)->void:
	match object:
		"ribbon":
			_page("Ветер у решётки","Лента вытянулась вдоль полки. На ткани сохнут первые капли." if s.done else "На ленте чернилами выведено «Подача 3, отток 2». Струя то и дело прижимает её к решётке.",[],"",true)
		"ropes":_page("Трос и ролики","На среднем блоке две засечки. Под ними надпись электрика — «Вторую открывать до упора, иначе заедает».",[],"",true)
		"linen":
			var words:="Сырость. Если включить сушилку, можно вывесить сразу шесть пар."
			if s.done:words="На верхней полке сушится первая пара. Внизу Зоя раскладывает носки."
			if s.returned:words="Носки разложены по размерам. На верхней полке уже сухие рукавицы."
			_page("Полка Зои",words,[],"",true)
		"vents":
			var rows:=[]
			if not s.done:
				for i in 3:rows.append([["I","II","III"][i]+"   ·   "+LABELS[s.air[i]],"vent%d"%i])
				rows.append(["Проверить поток","test"])
			var notes:=H.air_notes(s)
			var words:="По щелчку от нуля до двух и снова к нулю. "
			if notes.is_empty():words+="Проверьте натяжение троса и метки у решётки."
			else:words+=notes
			_page("Сушилка",H.RESULT[6] if s.done else (note if note!="" else words),rows,"vents",true)

func _lake(note:String)->void:
	match object:
		"ship":
			var words:="На столе пароходик из сосновой коры. Из второй трубы торчит огрызок карандаша. На корме вырезано имя смотрителя."
			if s.framed:words="На модели одна труба короче. На снимке у окна обе целы."
			elif run.d.halts.get(3,{}).get("done",false):words+=" Такой я уже снимал под мостом."
			_page("Две трубы",words,[],"photo" if s.framed else "")
		"buoys":_page("Разводка у сходней","Каждый канат тянет за собой два фонаря. После четвёртой отметки трос снова встаёт на ноль.",[],"buoys",true)
		"lens":
			var rows:=[]
			if not s.done:
				for i in 3:rows.append(["Повернуть   ·   "+RINGS[i],"beam%d"%i])
				rows.append_array([["Проверить огни","shine"],["Вернуть шкалы к нулю","zero"]])
			var words:="Совместите лучи с тремя береговыми метками. На сходнях осталась схема."
			_page("Огни у причала",H.RESULT[7] if s.done else (note if note!="" else words),rows,"lens",true)

func _complete()->void:
	if s.done:return
	s.done=true
	s.away=false
	var pin:Array=run.d.halt_pin
	if pin.size()==2 and pin[0]==zone and pin[1] in WORK_POINTS:
		H.forget(run.d,zone,pin[1])
	H.restore(run.d,zone)
	run.changed.emit()

func chip()->void:
	s.chips+=1
	s.visited=true
	if zone==0 and s.chips==2:_complete()

func _miss(words:String)->void:
	s.misses=mini(9999,s.misses+1)
	_show(words)

func _help_page(answer:bool,tins:bool)->void:
	var rows:=[["Вернуться","back"]]
	if not answer:rows.append(["Показать решение","solution"])
	var words:String=H.ANSWER[zone] if answer else H.CLUE[zone]
	if tins:words="Подайте Марату правый судок. Он тяжелее, в нём обед." if answer else "Крышки одинаковые. Приподнимите каждый судок и сравните их вес."
	_page("Решение" if answer else "Наводка",words,rows)
	page_id="solution" if answer else "tip"

func _pine_result(code:String)->void:
	var result:Array=PINE_CHECKS[code]
	_page(result[1],result[2],[["Вернуться","back"]])
	page_id=code

func restore_device(id:String,bookmark:Dictionary)->bool:
	# Формируем команды из состояния задачи. Повторный вход не считается
	# осмотром, не снимает метку и не запускает действие или его звук.
	object=id
	local.actor=""
	local.object=id
	parcel=-1
	var page=bookmark.get("page","device")
	if not bookmark.has("page"):
		if bookmark.heading=="Наводка":page="tip"
		elif bookmark.heading=="Решение":page="solution"
		else:
			# В первой локальной сборке обе проверки имели заголовок предмета.
			for code in PINE_CHECKS:
				var prior:Array=PINE_CHECKS[code]
				if prior[0]==id and prior[1]==bookmark.heading and prior[2]==bookmark.result:
					page=code
	if page is String and PINE_CHECKS.has(page):
		if PINE_CHECKS[page][0]!=id or s.done:return false
		_pine_result(page)
		return true
	_show()
	if page=="device":
		if local.card.name==bookmark.heading:local.card.body=bookmark.result
		return true
	var tins:=id=="tins"
	var asked:int=s.get("lunch_help",0) if tins else s.help
	if page not in ["tip","solution"] or asked<(2 if page=="solution" else 1):return false
	for row in local.card.rows:
		if row[1]=="tip":
			_help_page(page=="solution",tins)
			return true
	return false

func reply(code:String,revision:int)->bool:
	var card:Dictionary=local.card
	if card.get("halt",-1)!=zone or revision!=ticket or card.get("ticket",-1)!=ticket or H.quiet(run.d):return false
	var allowed:=false
	for row in card.rows:
		if row[1]==code:allowed=true
	if not allowed:return false
	if code=="leave":
		local.card={}
		return true
	if code in ["tip","solution"]:
		var answer:=code=="solution"
		var tins:=object in ["tins","marat"]
		var field:="lunch_help" if tins else "help"
		var stage:int=s.get(field,0)
		if answer and stage<1:return false
		s[field]=maxi(stage,2 if answer else 1)
		_help_page(answer,tins)
		return true
	if code=="back":
		_show()
		return true
	if local.actor!="":
		_conversation(code)
		return true
	if code.begins_with("mail_"):
		var id:=code.trim_prefix("mail_").to_int()
		if not s.done or id<=0 or id!=H.envelope(run.d):return false
		parcel=id
		H.forget(run.d,zone,object)
		local.card={}
		return true
	if code=="wedge" and (not s.plank or s.chips!=3):return false
	if code=="right_leg" and not s.aligned:return false
	# Звучит сам предмет, в том числе при неверной попытке. Дубли
	# нажатий и страницы с подсказками не приводят механизм в движение.
	run.sound.emit("yard_"+code)
	match code:
		"reverse","solid":
			_pine_result(code)
			H.forget(run.d,zone,object)
			return true
		"lay":
			s.plank=true
			H.forget(run.d,zone,object)
		"wedge":_complete()
		"turn_bus":s.route=(s.route+1)%3
		"send_bus":
			if s.route!=1:
				_miss("В 18:10 на площадке ещё никого. Кабина только спускается." if s.route==0 else "Последняя группа села. У проходной уже 18:23, и Антон видит закрытые ворота.")
				return true
			_complete()
		"down":s.level=maxi(0,s.level-1)
		"up":s.level=mini(2,s.level+1)
		"focus":s.focus=(s.focus+1)%3
		"snap":
			if s.level!=0 or s.focus!=1:
				_miss("Балку закрывает настил. В кадре заклёпки и мокрая краска." if s.level!=0 else "На отпечатке различимы две трубы, но мазки на краях расплылись.")
				return true
			_complete()
		"left_tin":s.heft|=1
		"right_tin":s.heft|=2
		"old":
			s.heft|=1
			_miss("Внутри звякнула одна ложка. Марат покачал головой и поставил судок на место.")
			return true
		"new":
			s.lunch=true
			H.forget(run.d,zone,object)
		"flip0","flip1","flip2":
			s.lights^=[3,6,1][code.right(1).to_int()]
			if s.lights==7:_complete()
		"dark":s.lights=0
		"ccw","cw":s.turn=wrapi(s.turn+(-1 if code=="ccw" else 1),-3,4)
		"minus","plus":s.slide=wrapi(s.slide+(-1 if code=="minus" else 1),-2,3)
		"align":
			if s.turn!=-2 or s.slide!=1:
				_miss("Расстояние между гребнями у левого и правого края разное." if s.turn!=-2 else "Уклон одинаковый. Обе вершины всё ещё двоятся.")
				return true
			s.aligned=true
			H.forget(run.d,zone,object)
		"left_leg":
			_miss("Левая доска плотно сидит на поперечине. На краю даже снег не осыпался.")
			return true
		"right_leg":_complete()
		"vent0","vent1","vent2":
			var k:=code.right(1).to_int()
			s.air[k]=(s.air[k]+1)%3
		"test":
			if s.air!=[1,2,0]:
				_miss("Показания в норме, но средний ролик заело. Сверьтесь с засечками на тросе." if s.air==[2,1,1] else "Ленту всё ещё заворачивает. Подача %d, отток %d."%[s.air[0]+s.air[1],s.air[1]+s.air[2]])
				return true
			_complete()
		"beam0","beam1","beam2":
			var k:=code.right(1).to_int()
			for i in [k,(k+1)%3]:s.beams[i]=(s.beams[i]+1)%5
		"zero":s.beams=[0,0,0]
		"shine":
			var count:=0
			for i in 3:
				if s.beams[i]==H.MARKS[i]:count+=1
			if count<3:
				_miss("С берега подали знак. Совпало меток — %d из 3. Одно колесо натягивает сразу два каната."%count)
				return true
			_complete()
		_:return false
	_show()
	return true

func _conversation(code:String)->void:
	var text:=""
	var art:=""
	match code:
		"story":
			text=Speech.question(object,s,run.d)[1]
			if object=="arkady":s.asked=true
		"neighbours":
			var extra:=Speech.neighbours(object,s)
			if extra.is_empty():return
			text=extra[1]
		"milk":
			again=true
			text="Мне через две недели тридцать четыре. Давайте уже на «ты» в обе стороны. А те две энциклопедии я до сих пор храню. Подложить тебе под локоть?"
		"access":
			var first:=clampi(H.SPOTS[zone]-1,0,497)
			text="Остался лёд у № %03d–%03d. Сними с трёх вагонов в сумме столько, сколько на одном. Всё, что снял раньше, тоже считается."%[first+1,first+3]
		"brother":
			s.asked=true
			s.family=true
			text="Моё. Гришка, брат мой старший, теперь целый флот построил. А начинали с одного парохода на двоих."
		"frame":
			if s.framed or not run.d.halts.get(3,{}).get("done",false):return
			s.framed=true
			s.asked=true
			run.sound.emit("yard_frame")
			text="Аркадий — Ну надо же. Опять обвёл.\nИлья — А давно он так?\nАркадий — С тех пор как я туда залез. Мне восемь было. Мать его за мной послала, а он мне ещё краски принёс."
			art="photo"
	_page(Speech.STAFF[object][0],text,[["К началу разговора","back"]],art)
