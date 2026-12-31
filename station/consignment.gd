extends RefCounted
## Отправления и предметы. Здесь только реплики и контекст разговора.
## Экземпляр пропадает и награда поступает в одной операции в core/post.
const C=preload("res://core/catalog.gd")
const Post=preload("res://core/post.gd")
const PERSON=["Вера Ланская","Тимур Бекетов"]
const ROLE=["Дежурная по станции","Механик"]
var run
var state:Dictionary
var card:Dictionary={}
var actor:=""
var object:=""
var parcel_id:=-1
var source_port:=-1

func _view(name_text:String,kicker:String,body:String,options:Array,extra:String="") -> void:
	card={"name":name_text,"kicker":kicker,"body":body,"rows":options,"extra":extra}

func _speak(who:int,body:String,options:Array) -> void:
	_view(PERSON[who],ROLE[who],body,options)

func open_parcel(id:int,at_port:int=-1)->bool:
	var job:=Post.letter(run.d,id)
	if job.is_empty():return false
	actor=""
	object="parcel"
	parcel_id=id
	source_port=at_port
	var award:=C.money(job.cash)+" и 2 кристалла"
	var rows:=[["Убрать в рюкзак","leave"]]
	if at_port>=0:rows.append(["Отправить с лотка № %03d"%(at_port+1),"post_send"])
	rows.append(["Вскрыть и забрать содержимое","post_open"])
	var description:String="Иней, "+Post.LOCATIONS[job.to]+". Пломба цела.\nВнутри "+award+". Почта выплатит столько же за доставку адресату."
	if at_port<0:description+=" Можно передать лично или через работающий лоток."
	_view(Post.NAMES[job.to],"Потерянная почта    /    № %04d"%job.id,description,rows,"parcel")
	return true

func _offers(id:String,rows:Array)->void:
	var other:=Post.for_person(run.d,id)
	if not other.is_empty():rows.append(["У меня почта на ваше имя." if id=="vera" else "Тимур, тебе посылка.","post_show"])
	if id=="vera" and Post.has_fox(run.d):
		rows.append(["Вернёмся к нашей лисе?" if state.get("snow_star",false) else "Узнаёте эту лису?","fox"])

func _terms()->void:
	state.terms_known=true
	var rows:=[["Продать Вере за "+C.money(run.d.personal.fox_value),"fox_sold"],["Обменять на путевой компас","fox_traded"]]
	if run.d.personal.fox!="kept":rows.append(["Оставлю её в своей коллекции.","fox_kept"])
	rows.append(["Мне надо подумать.","leave"])
	_speak(0,"Могу заплатить. Или отдам путевой компас. При свете фонаря одна стрелка ведёт туда, где примут лёд. Другая ищет почту.",rows)
	card.extra="fox"

func _deal(code:String)->bool:
	var p:Dictionary=run.d.personal
	if code=="fox" or code.begins_with("fox_"):
		if actor!="vera" or not Post.has_fox(run.d):return false
		if code=="fox":
			if state.get("snow_star",false):
				_terms()
			else:
				_speak(0,"Постойте… Хвост белый. А звёздочка на шее цела? Дайте поближе.",[["Цела. Белая, на синем фоне.","fox_star"],["В другой раз.","leave"]])
				card.extra="fox"
		elif code=="fox_star":
			state.snow_star=true
			_speak(0,"У мамы такая на окне стояла. Я из школы поезда считала. Уходил последний, и мама поворачивала лису мордочкой в дом.\nПродадите?",[["Что вы за неё дадите?","fox_terms"],["Хочу пока оставить её у себя.","fox_kept"],["Я подумаю.","leave"]])
			card.extra="fox"
		elif code=="fox_terms":_terms()
		else:
			if not Post.offer_fox(run,code.trim_prefix("fox_")):return false
			if code=="fox_kept":
				_speak(0,"Берегите уши. Они первыми откалываются. Если надумаете, я здесь.",[["Спасибо, Вера.","leave"]])
			else:
				var text:="Деньги здесь. И мелочь, пересчитайте." if code=="fox_sold" else "Корпус потемнел, а стрелки ещё верные."
				_speak(0,text+("\nВот сюда, на окно. Пусть смотрит на пути." if state.grid else "\nПока ставни закрыты, посиди-ка лицом в зал."),[["До встречи.","leave"]])
				card.extra="fox"
		return true
	if code=="post_open" or code=="post_send":
		if object!="parcel":return false
		if code=="post_send" and (source_port<0 or run.Power.port(run.d,run.d.player)!=source_port):return false
		if not Post.resolve(run,parcel_id,"mail" if code=="post_send" else "open"):return false
		# Владелец мог передумать уже по дороге к получателю.
		if state.get("guide_for",-1)==parcel_id or (not state.has("guide_for") and not state.guide.is_empty() and Post.for_person(run.d,state.guide).is_empty()):
			state.guide=""
			state.guide_for=-1
		card={}
		return true
	if actor not in ["timur","vera"]:return false
	if code=="post_show":
		var job:=Post.for_person(run.d,actor)
		if job.is_empty():return false
		parcel_id=job.id
		var text:="Видишь, на узле две петли? Так брат вяжет. Дай-ка сюда." if job.to==0 else "Это мне? Почерк узнала. Она и на конвертах всегда ставит дату под адресом."
		if p.deliveries[job.to]>0:
			text="Снова две петли. Дай погляжу, какой штемпель." if job.to==0 else "И этот мешок уцелел! Вы только посмотрите на дату."
		_speak(1-job.to,text,[["Передать   ·   "+C.money(job.cash)+"   +2 кристалла","post_give"],["Я зайду ещё.","leave"]])
	if code=="post_give":
		if not Post.resolve(run,parcel_id,actor):return false
		var text:="Писем нет. Зато вложил шерстяную нитку от своих рукавиц. Теперь есть чем заштопать." if actor=="timur" else "Внутри записка. «Держи окно чистым. Будем махать». Это у нас с сестрой с детства."
		if p.deliveries[Post.RECEIVERS.find(actor)]>1:
			text="Опять старая дата. Видать, из одной тележки. Спасибо, что донёс." if actor=="timur" else "Ещё до метели отправлена. Положу к остальным, по порядку."
		_speak(1 if actor=="timur" else 0,text,[["До встречи.","leave"],["Ещё вопрос.","again"]])
	return code in ["post_show","post_give"]
