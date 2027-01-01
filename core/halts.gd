extends RefCounted
## Местные дела. Номер района, адрес станции и допуск к расчистке
## независимы. В частности, почтовая горка не переключает семафор Инея.
const SPOTS=preload("res://landmarks/restoration.gd").SPOTS
# Куда смотреть при переходе из карточки станции. Привязка к настилу
# и навесу остаётся той же, даже если у вагона стоит машина.
const APPROACH:=[Vector2(14.,-22.),Vector2(19.,-2.8),Vector2(20.,-3.),
	Vector2(21.,-.5),Vector2(21.,.1),Vector2(20.,-4.6),Vector2(22.,-.6),Vector2(22.,-2.)]
const MARKS:=[3,1,4]
const BUS_ROUTES:=["Канатка, вокзал","Вокзал, канатка","Ещё один круг к канатке"]
const NAMES:=["Иней","Сосновая","Ольховая","Высокий мост","Заречье","Северная","Горная","Зеркальная"]
const TITLES:=["Почтовая горка","Где перекос","Последний автобус","Под настилом",
	"Дамка в темноте","Что сдвинулось","Сухая смена","Огни у причала"]
const MACHINE:=["Семафор","Лесопилка","Канатная дорога","Смотровая люлька",
	"Шахтный подъёмник","Метеостанция","Вентилятор","Маяк"]
const ROSTER:=[
	["lida","stoker"],
	["egor","sawyer","cook","stacker1","stacker2","trucker"],
	["sonya","raya","anton","porter","granny","boy","vendor","cleaner"],
	["grisha","welder","trolley"],
	["asya","marat","miner1","miner2","keeper","crane","foreman"],
	["tamara","radio","tech","chef","observer"],
	["zoya","rescue1","rescue2","electric","seamstress","driver"],
	["arkady","helper","boatman","dock1","dock2"]]
# Поимённо отмечаем только тех, к кому можно вернуться с вопросом.
# Остальных встречаем во дворе, к списку заданий они не относятся.
const CONTACTS:=[["vera","timur","lida"],["egor"],["sonya","raya","anton"],
	["grisha"],["asya","marat"],["tamara"],["zoya"],["arkady"]]
const NEARBY:=[
	"У калитки истопник греет замок. Снег под его кружкой протаял до самой доски.",
	"Загляните к раздаче. Во дворе укладчики затеяли спор, водитель лесовоза отводит машину подальше.",
	"У газетного киоска бьются над последним словом кроссворда. А по перрону уже второй раз проехал один и тот же чемодан.",
	"У пролёта сворачивают кабель. На другом берегу у дрезины дожидаются, когда разрешат проезд.",
	"У крана шахтёры отмывают сапоги. В окошке склада видно, как идёт партия в шашки.",
	"Под вышкой разворачивают запасную антенну. На крыльце остывает чай.",
	"Водитель чистит ступеньки автобуса, швея пришивает резинку к рукавицам. Из бокового зала слышен скрип ролика.",
	"На сходнях снимают мокрый канат. С маяка хорошо видно красную шапку лодочника."]
const DEVICES:=[
	["chute","cart"],["bench","plank","foot_a","foot_b"],["timetable","map","bus"],
	["winch","cradle","models"],["feed","tins","board"],["photos","tripod","panorama"],
	["ribbon","ropes","vents","linen"],["ship","lens","buoys"]]
const DEVICE_NAMES:=[
	["Почтовый жёлоб","Тележка Лиды"],
	["Скамья","Проверочная доска","Подкос А","Подкос Б"],
	["Расписание у касс","План площади","Автобус"],
	["Привод люльки","Видоискатель","Кораблики"],
	["Щит освещения","Судки с обедом","Шашечная доска"],
	["Стол со снимками","Штатив","Стойка наблюдений"],
	["Лента у решётки","Трос и ролики","Заслонки","Полка с бельём"],
	["Пароходик","Створные огни","Схема тросов"]]
const PLACES:=[
	"Навес «Грузы 02» у второго вагона","Столовая за лесопилкой","Кассы у поворота канатной дороги",
	"Будка обходчика над рекой","Шахтный двор за клетью","Фотопост у вышки","Боковой зал у тоннеля","Пристань за маяком"]
const FIRST:=[
	"Под навесом у второго вагона Лида спускает почту к путям. На ручках тележки сохнут варежки.",
	"За лесопилкой стоит столовая с верандой. Егор меряет ножки скамьи уже в третий раз.",
	"У поворота канатной дороги видно две кассы. Рая каждый вечер бежит к последнему автобусу.",
	"На мосту пахнет свежей краской. У Гриши на подоконнике сохнет целый флот.",
	"У клети Ася обновляет полосы. Дальше за копром слесарь ищет обед, а у шахтёров прервалась игра.",
	"У щита сверните к фотопосту. Тамара снимает горы в одном ракурсе. Третий день одна вершина ниже.",
	"В боковом зале спасатели натягивают трос. На посту Зои кончаются сухие рукавицы.",
	"На берегу за маяком рабочие натягивают мокрый канат. Смотритель ждёт, когда сойдутся огни."]
const RESULT:=[
	"Почта идёт по жёлобу. На тележке у пути можно забрать найденные в окрестностях Инея посылки.",
	"Теперь скамья стоит ровно. На обратном пути загляните на веранду.",
	"Последний автобус успевает к обеим остановкам. Рая обещала помахать из окна.",
	"Под настилом уцелел рисунок. На снимке хорошо видны обе трубы.",
	"Во дворе снова светло. Любопытно, чем кончилась игра в шашки?",
	"Штатив стоит прочно. Тамара обещала оставить на стойке свежую панораму.",
	"В сушилке тепло. Пар пустили и на озеро. Кожухи у № 423–431 и 456–460 помогают расчистить путь на ходу.",
	"Огни совпали. У № 463–468 и 482–485 теперь видны скобы для парной расчистки двух вагонов за один проход."]
const CLUE:=[
	"Лида спускает мешок по доскам. Проверьте, где ему мешает лёд.",
	"У Егора есть прямая доска. Что покажут её концы, если положить поперёк настила?",
	"Сравните расписание у касс со схемой у канатки. Время в пути уже включает посадку.",
	"У люльки можно сменить высоту. Снимок нужен резкий, а от поручня до опоры несколько метров.",
	"Проследите провода. У одной из трёх ламп всего один рычаг.",
	"Дальний гребень один и тот же. Совместите вершины на просвет и присмотритесь к краю настила.",
	"У решётки видна тяга, у троса есть отметки. Средняя заслонка влияет на оба прибора.",
	"На причале видно, какие два троса идут вместе. У каждой шкалы после четвёртого деления идёт ноль."]
const ANSWER:=[
	"У навеса «Грузы 02» сколите с жёлоба обе глыбы. Смотрите прямо на лёд, как у двери вагона.",
	"Положите доску на опоры. Сколите три куска льда с подкоса Б и осмотрите его ещё раз, чтобы подвести опору.",
	"У автобуса поставьте первым вокзал, затем канатку. Подтвердите рейс. У завода будете в 18:18.",
	"Опустите люльку до I. У видоискателя наведите резкость на балку и сделайте снимок.",
	"На щитке верните все лампы в исходное состояние. Переключите II, затем III.",
	"На столике совместите снимки при повороте −4° и сдвиге +1. Сравните их и закрепите правую доску у штатива.",
	"На пульте выставьте I на половину, II полностью откройте, III закройте. Проверьте поток.",
	"Верните шкалы к нулю. Один раз поверните треугольник и три раза квадрат. Проверьте огни."]
const DEFAULTS:=[
	{"chips":0}, {"chips":0,"plank":false},
	{"route":0}, {"level":2,"focus":0}, {"lights":0,"heft":0,"lunch":false},
	{"turn":0,"slide":0,"aligned":false}, {"air":[0,0,0]},
	{"beams":[0,0,0],"framed":false,"asked":false}]
const RANGES:={"chips":[0,3],"route":[0,2],"level":[0,2],"focus":[0,2],"lights":[0,7],
	"heft":[0,3],"turn":[-3,3],"slide":[-2,2],"help":[0,2],"misses":[0,9999]}

static func fresh(n:int)->Dictionary:
	var s:Dictionary=DEFAULTS[n].duplicate(true)
	s.merge({"done":false,"returned":false,"away":false,"visited":false,"help":0,
		"misses":0,"seen":{},"time":.0,"crew":{}})
	return s

static func state(d:Dictionary,n:int)->Dictionary:
	if not d.halts.has(n):d.halts[n]=fresh(n)
	return d.halts[n]

static func valid(data:Variant)->bool:
	if not data is Dictionary:return false
	for n in data:
		if not n is int or n<0 or n>=SPOTS.size():return false
		var s=data[n]
		if not s is Dictionary:return false
		var schema:=fresh(n)
		for k in schema:
			if typeof(s.get(k))!=typeof(schema[k]):return false
			if RANGES.has(k) and (s[k]<RANGES[k][0] or s[k]>RANGES[k][1]):return false
		if not is_finite(s.time) or s.time<0.:return false
		if s.returned and not s.done:return false
		if s.has("back") and not s.back is bool:return false
		if s.has("family") and (n!=7 or not s.family is bool):return false
		for flag in ["at_window","bus_first"]:
			if s.has(flag) and (n!=2 or not s[flag] is bool):return false
		if n<=1 and (s.chips>n+2 or (s.done and s.chips!=n+2)):return false
		if n==0 and s.chips==2 and not s.done:return false
		if n==1 and s.done and not s.plank:return false
		if s.has("lunch_help") and (n!=4 or not s.lunch_help is int or s.lunch_help<0 or s.lunch_help>2):return false
		if n==5 and s.done and not s.aligned:return false
		for k in ["air","beams"]:
			if not schema.has(k):continue
			if s[k].size()!=3:return false
			for i in s[k]:
				if not i is int or i<0 or i>(2 if k=="air" else 4):return false
		for key in s.seen:
			if not (key in ROSTER[n] or key in DEVICES[n]) or not s.seen[key] is bool:return false
		if s.has("overheard"):
			if not s.overheard is Dictionary:return false
			for key in s.overheard:
				if key not in ROSTER[n] or key in CONTACTS[n] or not s.overheard[key] is bool:return false
		for id in s.crew:
			if not id in ROSTER[n]:return false
			var a=s.crew[id]
			if not a is Dictionary or not a.get("leg") is int or a.leg<0 or a.leg>127:return false
			for k in ["wait","yaw","distance","stride"]:
				if not a.get(k) is float or not is_finite(a[k]):return false
			if a.distance<.0 or a.distance>100. or a.wait<.0 or a.wait>3600.:return false
	return true

static func completed(d:Dictionary)->int:
	var count:=0
	for s in d.halts.values():
		if s.done:count+=1
	return count

static func valid_pin(pin:Variant)->bool:
	if not pin is Array:return false
	if pin.is_empty():return true
	if pin.size()!=2 or not pin[0] is int or not pin[1] is String:return false
	var n:int=pin[0]
	return n>=0 and n<SPOTS.size() and (pin[1] in DEVICES[n] or pin[1] in roster(n))

static func roster(n:int)->Array:
	return ["vera","timur"]+ROSTER[0] if n==0 else ROSTER[n]

static func introduced(d:Dictionary)->bool:
	var a:Dictionary=d.chapter.line
	return a.done>0 or a.call_done or a.board.get("n",-1)==3 or (a.rescue.get("n",-1)==7 and a.rescue.page>=2)

static func nearby(d:Dictionary,n:int)->String:
	var s:Dictionary=d.halts.get(n,{})
	if s.get("done",false):
		if n==3:return "Проезд по мосту свободен. Сварщица смотала кабель. Машинист напоследок греет ладони над крышкой радиатора."
		if n==6:return "Мимо поста тянется запах мокрой шерсти. В стене крутится ролик. Теперь слышно только, как шуршит лента."
	if s.get("returned",false):
		match n:
			0:return "У горки теперь дежурит истопник. На снегу под тележкой уже три круглых отпечатка кружки."
			1:return "Перед столовой тихо. С веранды доносится стук ложек, а за столом не видно Егора."
			2:return "На втором окошке «Перерыв». У автобуса в окне виден знакомый шарф."
			5:return "На стойке свежий снимок. К чайнику протоптали дорожку прямо через площадку наблюдений."
	if n==4 and s.get("lights",0)&4:return "Над доской зажглась лампа. У обоих игроков нашлись доводы, почему сейчас их ход."
	return NEARBY[n]

static func forget(d:Dictionary,n:int,id:String)->void:
	if d.get("halt_pin",[])==[n,id]:d.halt_pin=[]

# В путевом листе только сделанные наблюдения. Ответы и наводки
# оставлены в разговоре у самого прибора.
static func air_notes(s:Dictionary)->String:
	var notes:=PackedStringArray()
	if s.seen.has("ribbon"):notes.append("На ленте «Подача 3, отток 2».")
	if s.seen.has("ropes"):notes.append("На среднем блоке две засечки.")
	return " ".join(notes)

static func _bus_notes(s:Dictionary)->String:
	var notes:=PackedStringArray()
	if s.seen.get("timetable",false):
		notes.append("Расписание. Выезд в 18:06. У касс ждут с 18:08, у канатки с 18:12. Ворота до 18:19.")
	if s.seen.get("map",false):
		notes.append("На плане от гаража до вокзала 3 мин, до канатки 4. Между ними 4 мин. От вокзала до завода 4 мин, от канатки 5.")
	if s.seen.get("bus",false):
		var verb:="Утвердил" if s.done else "Пробую"
		notes.append("%s рейс «%s»."%[verb,BUS_ROUTES[s.route]])
	if s.done:
		notes.append("Рая теперь у окна в автобусе." if s.returned else "Рая обещала помахать из окна.")
	if notes.is_empty():return FIRST[2]
	return "\n".join(notes)

static func journal(d:Dictionary,n:int)->String:
	var s:Dictionary=d.halts.get(n,{})
	if s.is_empty() or not s.visited:return FIRST[n]
	if n==2:return _bus_notes(s)
	if s.done:
		match n:
			0:
				if envelope(d)>0:return "У тележки внизу ждёт посылка. Лида придерживает её между варежками."
			1:
				if s.returned:return "За столом на веранде обедает вся смена. Егор принёс себе перевёрнутое ведро."
			3:
				if d.halts.get(7,{}).get("framed",false):return "Аркадий поставил снимок у окна. Братья снова на связи."
			4:
				if s.lunch:return "Игра в шашки продолжается. На верстаке два судка, Марат обедает из нового."
				return "Во дворе снова горят все три лампы. Марат по-прежнему перебирает судки с обедом."
			5:
				if s.returned:return "Тамара оставила на стойке свежую панораму. На ней виден путь к тоннелю."
		return RESULT[n]
	if s.seen.is_empty() and not s.get("chips",0):return FIRST[n]
	match n:
		0:return "Снято ледяных пробок с жёлоба — %d из 2. Тележка пока пуста."%s.chips
		1:
			if s.chips>0 or s.plank:
				return ("Доска лежит на опорах. " if s.plank else "")+("Виден край подпятника." if s.chips==3 else "Снято кусков наледи — %d из 3."%s.chips)
		3:
			if s.seen.has("cradle") or s.seen.has("winch"):return "Люлька на отметке %s. Фокус — %s. Отпечатка пока нет."%[["I","II","III"][s.level],["поручень","балка","дальний берег"][s.focus]]
		4:
			if s.seen.has("feed") or s.lunch:
				var lit:=[bool(s.lights&1),bool(s.lights&2),bool(s.lights&4)].count(true)
				return ("Марат нашёл обед. " if s.lunch else "")+"Лампы во дворе   ·   %d из 3."%lit
		5:
			if s.aligned:return "Гребни совпали. Внизу видна щель, Тамара пошла к штативу."
			if s.seen.has("photos"):return "Снимки остались на столе. Поворот верхнего кадра %d°, сдвиг %d."%[s.turn*2,s.slide]
		6:
			var notes:=air_notes(s)
			if s.seen.has("vents"):
				var current:="На манометрах подача %d, отток %d."%[s.air[0]+s.air[1],s.air[1]+s.air[2]]
				return current+" "+("Рукавицы пока сырые." if notes.is_empty() else notes)
			if not notes.is_empty():return notes
		7:
			if s.seen.has("lens"):return "Деления на шкалах — %d, %d, %d. На берегу ждут сигнала."%s.beams
	return FIRST[n]

static func quiet(d:Dictionary)->bool:
	var line:Dictionary=d.chapter.line
	return (d.won and not line.credits and not line.old_run) or (line.offline and line.screen in ["gates","rescued","last"])

static func ice_share(d:Dictionary,n:int)->float:
	# Фактический эквивалент одного вагона из трёх соседних. У головы
	# достаточно расчистить хвост подхода, не касаясь закрытой сцепки.
	var first:=clampi(SPOTS[n]-1,0,497)
	var sum:=.0
	for i in range(first,first+3):sum+=d.progress.get(i,.0)
	return minf(1.,sum)

static func restore(d:Dictionary,n:int)->bool:
	if n<=0 or d.restored.get(n,false) or not d.halts.get(n,{}).get("done",false):return false
	if ice_share(d,n)<1.:return false
	d.restored[n]=true
	return true

static func at_car(d:Dictionary,i:int)->void:
	for n in range(1,SPOTS.size()):
		if absi(i-SPOTS[n])<=2:
			restore(d,n)
			break

static func envelope(d:Dictionary)->int:
	# Только физически существующие отправления из окрестностей Инея.
	for parcel in d.events:
		if parcel.index<=2:return parcel.id
	return -1

static func levers(mask:int)->Array:
	var second:=bool(mask&4)
	var first:=bool(mask&2)!=second
	return [first,second,bool(mask&1)!=first]

