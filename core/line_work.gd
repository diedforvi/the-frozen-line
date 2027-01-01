extends RefCounted
## Рабочие операции планшета. Положение реек, выбранные строки и набранный
## позывной сохраняются. Никакой проверки ловкости, звуковые задания имеют
## видимую вторую дорожку. Стоп-кадр не сдвигается по таймеру.
const R=preload("res://core/route_line.gd")
const ORDER={
	3:["meet","clock","picture","tracing","courtyard"],
	4:["bridge","telegraph","unplug","lights"],
	5:["chalk","manifest","feed","receipt","control","fax"],
	6:["second","beam","reverse","knock","echo","exit"],
	7:["lift","desk","jack","join","boots"],
	8:["horn","commission","flip","kitchen","east","tape","phone","kettle","heart","bench"],
	9:["bus","glass","bolts","years","edge","shovel"],
	10:["folder","window","sign","motion","rewind","thanks"]
}
const TRACKS=["clock","tracing","telegraph","manifest","beam","reverse","knock","jack","join","horn","kettle","bolts","edge","rewind"]
const FIXED=["feed","unplug","control","flip","years","folder"]
const TIMED_PAGES:=["notebook","motion","rewind"]
const SIGNAL="01101"
const LEFT=[["Дюжев А.","7","26-18"],["Веденина С.","6","31-47"],["Беляева З.","6","30-04"],["Макаров А.","5","24-01"]]
const RIGHT=[["Макаров А.","6","24-03"],["Белова З.","6","30-04"],["Дюжев П.","7","26-18"],["Веденина С.","6","31-47"]]
const EXTENSIONS=["26-18","30-04","31-47"]
const TIMES=["19:08","19:09","19:09","19:11"]
const SHADE=[false,true,false,true]
const CALL:="0"
const LATE:="1"

static func new_board(n:int,page:=0)->Dictionary:
	var b:={"n":n,"page":page,"x":0,"y":0,"a":-1,"b":-1,"tap":"","flag":false,"rec":0,"heard":false}
	match ORDER[n][page]:
		"window":
			# В старой закладке на этой странице уже шёл разговор.
			b.notebook=true
		"tracing":
			b.x=2
			b.y=-1
		"bolts":
			b.x=-1
			b.y=2
		"beam":b.x=2
		"reverse":b.x=7
		"horn":b.x=-3
		"kettle":b.x=2
		"rewind":b.x=8
	return b

static func good(b:Dictionary)->bool:
	if b.is_empty():return true
	for k in ["n","page","x","y","a","b","rec"]:
		if not b.get(k) is int:return false
	if not ORDER.has(b.n) or b.page<0 or b.page>=ORDER[b.n].size():return false
	if b.has("notebook") and (ORDER[b.n][b.page]!="window" or not b.notebook is bool):return false
	if b.x< -6 or b.x>26 or b.y< -6 or b.y>6 or b.a< -1 or b.a>3 or b.b< -1 or b.b>3:return false
	if not (b.get("flag") is bool and b.get("heard") is bool and b.get("tap") is String):return false
	if b.tap.length()>5 or not b.tap.replace("0","").replace("1","").is_empty():return false
	var k:=part(b)
	if b.has("paused_at"):
		if b.n!=10 or k not in TIMED_PAGES:return false
		if typeof(b.paused_at) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(b.paused_at) or b.paused_at<0. or b.paused_at>9.5:return false
	var x:=range_x(k)
	if b.x<x.x or b.x>x.y or absi(b.y)>(3 if k in ["tracing","bolts"] else 0):return false
	if k=="knock" and b.tap.length()>3:return false
	if k not in ["knock","telegraph"] and b.tap!="":return false
	if k in ["feed","jack","join"] and (b.a>2 or b.b>2):return false
	if b.has("frame") and (k!="thanks" or not b.frame is int or b.frame not in [2,3]):return false
	return true

static func part(b:Dictionary)->String:
	if b.get("notebook",false):return "notebook"
	return ORDER[b.n][b.page] if not b.is_empty() else ""

static func stage(b:Dictionary)->int:
	return 100*b.n+b.page

static func range_x(kind:String)->Vector2i:
	match kind:
		"clock":return Vector2i(0,3)
		"tracing","bolts":return Vector2i(-3,3)
		"beam","reverse":return Vector2i(0,10)
		"horn","kettle":return Vector2i(-5,5)
		"edge":return Vector2i(0,4)
		"rewind":return Vector2i(0,8)
		"years":return Vector2i(0,26)
	return Vector2i.ZERO

static func move(b:Dictionary,dir:int)->bool:
	var kind:=part(b)
	var w:=range_x(kind)
	var prev:=Vector2i(b.x,b.y)
	if absi(dir)==1 and w.x!=w.y:b.x=clampi(b.x+dir,w.x,w.y)
	if absi(dir)==2 and kind in ["tracing","bolts"]:b.y=clampi(b.y+signi(dir),-3,3)
	return prev!=Vector2i(b.x,b.y)

static func choose(b:Dictionary,k:int)->bool:
	match part(b):
		"clock":
			if k in range(4):b.x=k
			else:return false
		"telegraph","knock":
			if k<0:b.tap=""
			elif (k==0 or k==1) and b.tap.length()<(3 if part(b)=="knock" else SIGNAL.length()):b.tap+=str(k)
			else:return false
		"manifest":
			if k in range(4):b.a=k
			elif k in range(4,8):b.b=k-4
			else:return false
		"feed":
			if k in [0,1,2]:b.a=k
			else:return false
		"jack":
			if k in range(3):b.a=k
			else:return false
		"join":
			if k in range(3):
				if k in [b.a,b.b]:b.a=-1;b.b=-1
				elif b.a<0 or b.b>=0:b.a=k;b.b=-1
				else:b.b=k
			else:return false
		"beam","reverse","edge","years","rewind":
			var limits:=range_x(part(b))
			if k<limits.x or k>limits.y:return false
			b.x=k
		_:return false
	return true

# Условия проверяются повторно и для клавиатуры, и для клика по схеме.
static func judge(b:Dictionary)->String:
	match part(b):
		"clock":
			if TIMES[b.x]!="19:09":return "Минутная стрелка в другом положении. Поищу ещё."
			if SHADE[b.x]:return "Часы совпали. Только здесь ещё опущена штора. В окне никого не видно."
		"tracing":
			if b.x!=0 or b.y!=0:return "У этого дома две стены. Карандашная линия всё ещё не легла на план."
		"telegraph":
			if b.tap!=SIGNAL:return "Наш ключ щёлкает. На приёмной ленте пусто. Сравню паузы и длину знаков."
		"manifest":
			if b.a<0 or b.b<0:return "Нужна строка в каждом листе."
			if LEFT[b.a]!=RIGHT[b.b]:return "Похоже, я свёл разных детей. Проверю и графу «Кто встретит»."
		"feed":
			if b.a<0:return "Сразу две линии не выдержат пусковой ток."
		"beam":
			if b.x!=6:return "На этой дальности только снег. Сверюсь с короткой риской на ленте."
		"reverse":
			if b.x!=2:return "Здесь сплошной камень. На обратной шкале числа идут навстречу."
		"knock":
			if b.tap!="000":return "Тихо. На полях есть приписка другого проходчика."
		"jack":
			if b.a<0:return "Кого вызвать? Есть копия списка встречи."
			if EXTENSIONS[b.a]!=LEFT[1][2]:return "У этого номера в списке другая фамилия."
		"join":
			if not (0 in [b.a,b.b] and 2 in [b.a,b.b]):return "Слышно меня. Девочку в той трубке пока не слышат."
		"horn":
			if b.x!=0:return "Вместо одного гудка два начала. Нужно совместить передние края."
		"kettle":
			if b.x!=0:return "Крышка упала дважды. Послушаю ещё раз с самого свистка."
		"bolts":
			if b.x!=0 or b.y!=0:return "Очертания букв двоятся. Что на знаке осталось неподвижным?"
		"edge":
			if b.x!=4:return "В стекле что-то рыжее. Я всё ещё вижу не весь кадр."
		"rewind":
			if b.x>3:return "Лена    Ещё раньше. Где он стоит."
			if b.x<2:return "Лена    Вперёд чуть-чуть. Он уже вышел из машины."
	return ""

static func skip_to(b:Dictionary)->int:
	var i:int=b.page
	var stages:Array=ORDER[b.n]
	while i+1<stages.size() and stages[i] not in TRACKS and stages[i] not in FIXED:
		i+=1
	return i
