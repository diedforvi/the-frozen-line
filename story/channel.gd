extends RefCounted
## Сообщения в игре. Очередь принадлежит маршруту, головы и руки
## игрока не касается. При быстрой поездке вызов остаётся в журнале.
const Ch=preload("res://core/chapter.gd")
const W=Ch.Wire
const TITLE:={
	"water":"Первые деньги","wheels":"Сдвинуть с места","board":"Планшет Тимура",
	"catch":"Уголок бумаги","safe":"Уголок бумаги","far":"Вызов с поста","early":"Тишина в салоне",
	"local":"Местный гудок","line":"Оттиски","approach":"На подходе к ресторану",
	"prefix":"Последний вызов","memo":"Из дела","complete":"После звонка",
	"hold":"У ограждения","legacy":"Участок «Иней»",
	"fault":"Коротит","letter":"Стекло у седьмого","red":"Цвет жилы","closed":"Щелчок реле",
	"found":"Из кабины","load":"Совет Тимура","fork":"Две ветви","green":"Тепловое реле","wood":"В обход",
	"tape":"Обрывок","record":"После прослушивания","open":"На линии обрыв",
	"failed":"Короткий гудок","late":"Пока тихо","lead":"Второй конец"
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
	"far":[[.16,4.97,"Вера   /   Рация","Илья, я соединила оба. На мой вызов откликнется только один.","v46"]],
	"early":[[.09,4.64,"Илья","Сигнала нет. Кабель уходит под пол, в сторону почтового."]],
	"local":[[.1,3.26,"Илья","Это местный. Вера, вы меня слышите?","v43"]],
	"prefix":[
		[.18,5.46,"Илья   /   Дело Корнеева","Павел искал дочь. Оставил мне двадцать семь плёнок. Я посмотрел четыре."],
		[5.7,10.48,"Вера","Его последний звонок прошёл через нас. Видите ленту у ручки?"]],
	"memo":[[.09,5.92,"Илья   /   Дело Корнеева","Последний вызов Павла прошёл через Иней. Высушим ленту, увидим номер."]],
	"line":[
		[.11,4.64,"Вера","У одной лисы хвост вправо, у другой влево. А номер один и тот же."],
		[4.84,7.4,"Вера","Тридцать второй. Ресторан.","v22"]],
	"complete":[
		[.18,5.58,"Илья","Она просила не класть трубку. Вера, а можно послушать самое начало?","v44"],
		[6.1,11.74,"Вера   /   Рация","Вы только не уходите. Я свою трубку на стол положу. Вдруг ещё позовёт.","v48"],
		[12.23,18.19,"Вера   /   Рация","На узловой почте все звонки пишут. Сотый вагон. Если катушка уцелела…","v49"]],
	"fault":[[.17,5.02,"Тимур","От седьмого до двадцать первого жилы в одной оплётке. Где-то коротит.","v52"]],
	"letter":[[.12,5.67,"Илья","Да тут письмо за стеклом. Опять два конверта для седьмого. А дальше расплылось.","v41"]],
	"red":[[.16,4.86,"Илья","На красной жиле лиса. Хвост вправо. Запомню.","v42"]],
	"closed":[[.27,5.5,"Вера   /   Рация","Слышите? Это реле стучит. Провод до ресторана теперь цел.","v47"]],
	"found":[[.19,4.7,"Тимур","Илья, подо льдом коробка. Глянь, я крышку тебе оставил.","v51"]],
	"load":[[.18,6.53,"Тимур","Опять с полным? Сани к вагону подзови. Я в них десять таких рюкзаков высыпаю.","v50"]],
	"fork":[[.21,4.72,"Тимур","Кабель раздвоился. Один конец в теплице, другой у сосен.","v53"]],
	"green":[[.14,6.52,"Оранжерея","Стрелка дрогнула. Подпись на трубке — «№ 100. Обогрев двери». Теперь лёд там поддастся легче."]],
	"wood":[[.12,4.41,"Лесной обход","Ток дошёл до узловой. Рядом с реле переводной рычаг почты."]],
	"tape":[[.2,5.06,"Илья","Вот и второй конец. От пятнадцатого числа осталась одна катушка.","v45"]],
	"record":[[.19,6.17,"Илья   /   Дело Корнеева","Слышно обоих. Вера, оставьте линию. Теперь с карты можно вернуться прямо в машину."]],
	"open":[[.1,4.3,"Вера   /   Рация","Нет тока. Проверьте, где лёд ещё держит провод."]],
	"failed":[[.14,4.92,"Илья","Гудок. Ни слова. А мне нужно самое начало разговора."]],
	"late":[[.15,4.39,"Илья","Катушка цела. Провод уходит обратно, к ресторану."]],
	"lead":[[.18,6.11,"Вера   /   Рация","На узловой почте все звонки пишут. Сотый вагон. Если катушка уцелела…","v49"]],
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
	delay=.03

func at_table(far:bool)->void:
	var d:Dictionary=game.run.d
	var v:Dictionary=d.chapter
	v.visited=true
	if not v.panel:
		reprioritize(d,"early")
		if v.heard.has("early"):game.run.notify("Оба аппарата молчат   ·   Провод ведёт к № 001")
	elif not W.whole(v):
		reprioritize(d,"open")
		if v.heard.has("open"):game.run.notify("Обрыв   ·   "+Ch.objective(d))
	elif not far:
		v.near=true
		Ch.dismiss(v,["far","approach"])
		v.heard.far=true
		reprioritize(d,"local")
		game.run.notify("Местный гудок   ·   Сверьте бирку со слепком из дела")
	sound.emit("catch",.0,-9.)

func location()->void:
	var d:Dictionary=game.run.d
	var v:Dictionary=d.chapter
	if v.exchange:return
	var z:float=game.player.position.z
	if v.answer:
		if W.branch(v) and game._in_saloon(99) and d.riding<0:
			v.console=true
			Ch.offer(d,"tape")
		return
	if v.panel and not v.advice and d.riding<0 and d.vehicles.is_empty() and z< -23. and z> -770.:
		var bag:float=game.run.weight(d.bag)
		if bag>=game.run.value("bag")-.002 and W.at(v,game.player.position)<0 and not game.can_call_furnace():
			v.advice=true
			Ch.offer(d,"load")
	if not d.vehicles.is_empty() and "load" in v.radio:Ch.dismiss(v,["load"])
	if v.panel and not W.whole(v):
		if game._in_saloon(31) and d.riding<0:v.visited=true
		return
	# У механической расчистки нет реплики Ильи у пломбы.
	# Увидев раструб у ресторана, он сверяет слепок из журнала.
	if v.panel and v.trace.get(W.FUSE,false) and absf(z+620.)<34. and d.riding<0:
		Ch.offer(d,"red")
	if v.panel and not v.heard.has("far") and not v.radio.has("far") and absf(z+620.)<35. and (d.riding>=0 or not game._in_saloon(31)):
		Ch.offer(d,"approach")
	if game._in_saloon(31) and d.riding<0:
		v.visited=true
		if v.panel and not v.heard.has("far") and not v.radio.has("far"):
			Ch.dismiss(v,["approach"])
			reprioritize(d,"far")
			sound.emit("cradle",.0,-19.)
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
	if v.reaction>0.:
		v.reaction=maxf(.0,v.reaction-dt)
		return
	if v.radio.is_empty():
		if not current.is_empty():
			current=""
			caption=[]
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
		return
	if name_tag!=current:
		if v.pending.has(name_tag):
			v.cursor=v.pending[name_tag]
			v.pending.erase(name_tag)
		current=name_tag
	if name_tag=="water" and not v.cursor and (game.ui.linked_until>0. or game.ui.goods_life>1.8):return
	# Переключение очереди субтитров не обрывает слышимый контакт
	# с рычагом, гнездом и реле. На середине вызова стук не повторяем.
	if name_tag=="closed" and v.cursor==.0:sound.emit("relay",.0,-8.)
	v.cursor+=dt
	var lines:Array=LINES[name_tag]
	caption=sentence(lines,v.cursor)
	if v.cursor>=lines[-1][1]+.27:
		v.radio.pop_front()
		v.heard[name_tag]=true
		if not name_tag in v.echoes:v.echoes.append(name_tag)
		v.cursor=.0
		caption=[]
		current=""
		delay=.89
