extends RefCounted
## Сообщения в игре. Очередь принадлежит маршруту, головы и руки
## игрока не касается. При быстрой поездке вызов остаётся в журнале.
const Ch=preload("res://core/chapter.gd")
const TITLE:={
	"water":"Первые деньги","wheels":"Сдвинуть с места","board":"Планшет Тимура",
	"catch":"Уголок бумаги","safe":"Уголок бумаги","far":"Вызов с поста","early":"Тишина в салоне",
	"local":"Ближняя линия","line":"Оттиски","approach":"На подходе к ресторану",
	"prefix":"Последний вызов","memo":"Из дела","complete":"После звонка",
	"hold":"У ограждения","legacy":"Участок «Иней»"
}
const LINES:={
	"safe":[[.09,2.4,"Вера","Держу, держу. Целая.","v21"]],
	"catch":[[.1,3.8,"Вера","Ленту я поймала. Вот теперь бы её на свет.","v28"]],
	"water":[
		[.19,2.14,"Илья","Завод за воду платит?","v10"],
		[2.26,7.88,"Тимур","У них водовод под обвалом. Я им за утро две бочки натопил. Почти на бур хватило.","v32"],
		[8.12,9.79,"Илья","А сколько не хватает?","v11"],
		[10.05,12.95,"Тимур","Да вот же он, бур. Сейчас растает.","v33"]],
	"wheels":[
		[.18,1.81,"Илья","Первый готов.","v12"],
		[2.,3.7,"Тимур","Залезь-ка сюда.","v34"],
		[4.16,7.19,"Тимур","Войти можно. А ты его теперь сдвинь.","v35"]],
	"board":[[.28,5.25,"Тимур","Возьми планшет. Где тебе ещё вскрывать, сам отметишь. Мои по рации слышат.","v36"]],
	"far":[[.12,4.19,"Вера   /   Рация","Илья, там два аппарата. Снимите трубку с дальнего.","v24"]],
	"early":[[.09,4.64,"Илья","Сигнала нет. Кабель уходит под пол, в сторону почтового."]],
	"local":[[.16,3.46,"Илья","Это местный. За столиками есть ещё один."]],
	"prefix":[
		[.18,5.46,"Илья   /   Дело Корнеева","Последний вызов Павла прошёл через Иней. Кому он звонил?"],
		[5.7,10.48,"Вера","На ленте будет номер. Вот её край, у ручки."]],
	"memo":[[.09,5.92,"Илья   /   Дело Корнеева","Последний вызов Павла прошёл через Иней. Высушим ленту, увидим номер."]],
	"line":[
		[.11,4.64,"Вера","У одной лисы хвост вправо, у другой влево. А номер один и тот же."],
		[4.84,7.4,"Вера","Тридцать второй. Ресторан.","v22"]],
	"complete":[
		[.21,5.62,"Илья   /   Дело Корнеева","Мне ответили. Вера звала ту же женщину и ничего не слышала."],
		[5.88,10.22,"Провожающие","Глава «Свет в окнах» завершена. Работы на линии продолжаются."]],
	"hold":[[.13,5.11,"Бригада   /   Локомотив","У носа ограждение. Снимаем его, когда закончим проверку связи."]],
	"legacy":[[.19,6.42,"Илья   /   Дело Корнеева","Я здесь из-за последнего звонка Павла. Начну с аварийного света в почтовом."]],
	"approach":[[.1,4.31,"Вера   /   Рация","Илья, на линии что-то есть. Зайдите в ресторан, как сможете."]]
}
var game
var sound
var current:=""
var caption:Array=[]
var delay:=.0

func reset()->void:
	current=""
	delay=.5
	caption=[]

func reprioritize(d:Dictionary,id:String)->void:
	var v:Dictionary=d.chapter
	Ch.offer(d,id)
	if id in v.heard or v.radio.is_empty():return
	if v.radio[0]!=id:
		if v.cursor>.0:v.pending[v.radio[0]]=v.cursor
		v.radio.erase(id)
		v.radio.push_front(id)
		v.cursor=.0
		current=""
		caption=[]
		sound.hush()
	delay=.03

func at_table(far:bool)->void:
	var d:Dictionary=game.run.d
	var v:Dictionary=d.chapter
	v.visited=true
	if not far:v.near=true
	if not v.panel:
		reprioritize(d,"early")
		if v.heard.has("early"):game.run.notify("Оба аппарата молчат   ·   Провод ведёт к № 001")
	elif not far:
		Ch.dismiss(v,["far","approach"])
		v.heard.far=true
		reprioritize(d,"local")
		if v.heard.has("local"):game.run.notify("Местный аппарат   ·   Дальняя линия за столиками")
	sound.emit("jack",.0,-5.)

func location()->void:
	var d:Dictionary=game.run.d
	var v:Dictionary=d.chapter
	if v.answer:return
	var z:float=game.player.position.z
	if v.panel and not v.heard.has("far") and not v.radio.has("far") and absf(z+620.)<35. and (d.riding>=0 or not game._in_saloon(31)):
		Ch.offer(d,"approach")
	if game._in_saloon(31) and d.riding<0:
		v.visited=true
		if v.panel and not v.heard.has("far") and not v.radio.has("far"):
			Ch.dismiss(v,["approach"])
			reprioritize(d,"far")
			sound.emit("bell",.0,-16.)
	if not v.ribbon and game._in_saloon(0) and d.riding<0 and d.cars.get(0,{}).get("open",false):
		Ch.note_edge(d,true)

static func sentence(lines:Array,t:float)->Array:
	for row in lines:
		if row[0]<=t and t<=row[1]:return row
	return []

func tick(dt:float)->void:
	var d:Dictionary=game.run.d
	var v:Dictionary=d.chapter
	location()
	if v.radio.is_empty():
		if not current.is_empty():
			current=""
			caption=[]
			sound.hush()
		v.cursor=.0
		return
	if delay>0.:
		delay-=dt
		return
	var name_tag:String=v.radio[0]
	if not LINES.has(name_tag) or (name_tag=="wheels" and d.progress.get(0,.0)>=1.):
		v.radio.pop_front()
		v.pending.erase(name_tag)
		v.heard[name_tag]=true
		v.cursor=.0
		current=""
		caption=[]
		sound.hush()
		return
	if name_tag!=current:
		sound.hush()
		if v.pending.has(name_tag):
			v.cursor=v.pending[name_tag]
			v.pending.erase(name_tag)
		current=name_tag
	if name_tag=="water" and not v.cursor and game.ui.linked_until>0.:return
	v.cursor+=dt
	var lines:Array=LINES[name_tag]
	sound.frame(name_tag,v.cursor,lines,false)
	caption=sentence(lines,v.cursor)
	if v.cursor>=lines[-1][1]+.27:
		v.radio.pop_front()
		v.heard[name_tag]=true
		if not name_tag in v.echoes:v.echoes.append(name_tag)
		v.cursor=.0
		caption=[]
		current=""
		delay=.89
		sound.hush()
