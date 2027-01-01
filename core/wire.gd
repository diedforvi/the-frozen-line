extends RefCounted
## Места обрыва, две ветви питания и два переводных почтовых рукава.
## След появляется от фактического вскрытия. Обход по карте, лампы салона
## и оплаченные наряды сами по себе не подключают ни одной жилы.
const LETTER:=6
const FUSE:=20
const DINER:=31
const GARDEN:=52
const PINE:=65
const OFFICE:=99
const POINTS:=[LETTER,FUSE,GARDEN,PINE]
const BAYS:=[LETTER,FUSE,DINER,GARDEN,PINE,OFFICE]
const LABELS:={6:"Письмо за стеклом",20:"Красная жила",31:"Ресторан",52:"Оранжерея",65:"Лесной обход",99:"Узловая почта"}
const RADIUS:=2.8
const STAMP:="У красной жилы на печати хвост вправо."
const LETTER_TEXT:="«Опять два конверта для седьмого. Посмотрела на просвет. У одной лисы хвост вправо, у другой влево. Вера, у нас разве две печати?»"
const CALL_MARK:=2
const TAPE_NOTE:="Вызов — две черты. Отбой — одна."
# Контакты 0 и 1 у гнёзд. Отдельные клавиши поиска метки стоят
# у катушек. Количество чёрточек видно на них и читается при наведении.
const TAPE_KEYS:={2:CALL_MARK,3:1}

static func tape_label(mark:int)->String:
	return "Две черты" if mark==CALL_MARK else "Одна черта"

static func center(i:int)->Vector3:
	# Высота привода рассчитана для работы с земли. Сами муфты
	# занимают разные положения относительно двери и соседних окон.
	var z:float={6:3.27,20:7.45,31:7.41,52:2.08,65:7.47,99:7.4}[i]
	return Vector3(1.717,1.67 if i==LETTER else (1.89 if i==GARDEN else 1.48),z-20.*i)

static func obstacle(i:int,ice)->Vector3:
	if ice.is_clear():return Vector3.ZERO
	var p:=center(i)
	var ext:=Vector3(.0,.069,.112)
	if i in [FUSE,PINE]:ext=Vector3(.0,.109,.059)
	if i in [DINER,OFFICE]:ext=Vector3(.0,.074,.164)
	p.x=1.625
	if not ice.intersects_box(AABB(p-ext,ext*2.+Vector3(3.9,.0,.0))):return Vector3.ZERO
	var hit:Vector3=ice.contact_point()
	return hit if hit.is_finite() else p

static func whole(v:Dictionary)->bool:
	return v.trace.has(LETTER) and v.trace.has(FUSE)

static func connected(v:Dictionary)->bool:
	return v.panel and whole(v)

static func branch(v:Dictionary)->bool:
	return v.trace.has(GARDEN) or v.trace.has(PINE)

static func heat(v:Dictionary)->bool:
	return v.answer and v.trace.has(GARDEN)

static func heated_hit(v:Dictionary,i:int,point:Vector3)->bool:
	if i!=OFFICE or not heat(v) or point.x<1.38 or point.x>3.64:return false
	return point.y<=3.28 and absf(point.z+20.*OFFICE-5.8)<=1.11

static func assigned(v:Dictionary,i:int)->bool:
	if not v.panel or not v.trace.has(i):return false
	match i:
		FUSE:return not v.fork
		DINER:return v.fork
		PINE:return not v.bypass
		OFFICE:return v.bypass
	return false

static func at(v:Dictionary,p:Vector3)->int:
	if p.x<1.57 or p.y>1.3:return -1
	var i:=roundi(-p.z/20.)
	if i not in [FUSE,DINER,PINE,OFFICE] or not assigned(v,i):return -1
	var offset:=p-center(i)
	offset.y*=.53
	return i if offset.length_squared()<RADIUS*RADIUS else -1

static func other(i:int)->int:
	return DINER if i==FUSE else OFFICE

static func describe(v:Dictionary,i:int)->String:
	if i==LETTER:return "Прочесть письмо под стеклом"
	if i==GARDEN:return "Реле   ·   Обогрев двери № 100"
	if i in [FUSE,PINE]:
		var station:=other(i)
		var dest:=station if (not v.fork if i==FUSE else not v.bypass) else i
		return "Перевести рукав к № %03d"%(dest+1)
	if not v.panel:return "Резерв   ·   Нужен щиток № 001"
	if not assigned(v,i):return "Резерв   ·   Переведите рычаг у № %03d"%(21 if i==DINER else 66)
	return "Приём льда   ·   Рукав от № %03d"%(21 if i==DINER else 66)

static func flip(d:Dictionary,i:int)->bool:
	var v:Dictionary=d.chapter
	if not v.trace.has(i) or i not in [FUSE,PINE]:return false
	if i==FUSE:v.fork=not v.fork
	else:v.bypass=not v.bypass
	return true

static func before(v:Dictionary)->int:
	if not v.trace.has(LETTER):return LETTER
	if not v.trace.has(FUSE):return FUSE
	return DINER

static func next(d:Dictionary)->int:
	var v:Dictionary=d.chapter
	if v.exchange:return -1
	if not v.panel:return 0
	if not v.answer:return before(v)
	if branch(v):return OFFICE
	if v.get("pick",-1) in [GARDEN,PINE]:return v.pick
	return PINE if d.get("player",Vector3.ZERO).z< -1170. else GARDEN

static func route_hint(d:Dictionary)->String:
	var v:Dictionary=d.chapter
	var i:=next(d)
	if i<0:return "Свет в окнах   ·   Связь проверена"
	if i==0:return "№ 001   ·   Аварийный рубильник" if v.ribbon else "№ 001   ·   Лента в двери"
	if i==DINER:return "№ 032   ·   Сверьте печать" if v.visited else "№ 032   ·   Ресторан"
	if i in [GARDEN,PINE]:return "№ 053   Обогрев   /   066   Рукав"
	if i==OFFICE and v.console:
		if v.receiver==0:return "№ 100   ·   Сверьте обе улики"
		return "№ 100   ·   Выберите метку на ленте" if not v.get("tape_mark",0) else "№ 100   ·   Сверьте печать на гнезде"
	return "№ %03d   ·   %s"%[i+1,LABELS[i]]
