extends RefCounted
## Закладка на прочитанной строке. Возвращаем именно открытые варианты
## ответа. Повторный запуск логики встречи мог бы заменить приветствие
## или изменить состояние только что переданного отправления.
const H=preload("res://core/halts.gd")
const Speech=preload("res://station/stops/speech.gd")
const Post=preload("res://core/post.gd")
const GUEST:=["story","neighbours","frame","brother","milk","access","tip","solution","back","leave"]
const INEY:=["again","return_question","air","power","parts","tower_story","mittens","waits",
	"tools","test","mail","listen","fox","fox_star","fox_terms","fox_kept","fox_sold",
	"fox_traded","post_show","post_give","leave"]
const PAPERS:=["papers","copy0","copy1","copy2","copy_pin","leave"]
const BOX_ROWS:=["take_box","unseal"]+PAPERS
const DEVICES:={
	"log":["sign","mail","listen","read_rule","from_rule","papers","copy0","copy1","copy2","copy_pin","leave"],
	"radio":["listen","call","leave"],
	"key":["call","accept2","see_notes","notes_key","pulse0","pulse1","confirm_key","clear_key","signal","leave"],
	"bench":["fit","accept1","accept2","jig0","jig1","jig2","leave"],
	"board":["accept0","connect","tasks","leave"],
	"yard":["accept0","wire","leave"],
	"tower":PAPERS,
	"box0":BOX_ROWS,"box1":BOX_ROWS,"box2":BOX_ROWS
}

var initial:=Vector3.ZERO
var card:Dictionary={}
var clock:=.0
var beat:=.0
var last:=.0
var lead:=.0
var pause:=.0
var query:=false
var active:=false

func store(game)->void:
	_store_page(game)
	if game.ui.page=="dialogue" and game.ui.reading_item and game.run.d.has("conversation"):
		game.run.d.conversation.sheet=game.route.local.card.extra
		game.run.d.conversation.scroll=game.ui.reading_scroll

func _store_page(game)->void:
	var d:Dictionary=game.run.d
	d.erase("conversation")
	if H.quiet(d):return
	var stop=game.route.land.halt
	var local=game.route.local
	if game.ui.page=="dialogue" and local.object=="parcel" and local.card.get("extra")=="parcel":
		# У рюкзака нет привязки к станции. Проверяем отправление и
		# доступность лотка заново, сохраняя выбор по смыслу кнопки.
		var i:int=game.ui.choice
		var code:String=local.card.rows[i][1] if i>=0 and i<local.card.rows.size() else ""
		d.conversation={"letter":local.parcel_id,"option":code}
		return
	if d.riding>=0:return
	if game.ui.page=="dialogue":
		if local.card.is_empty():return
		var place:bool=local.card.has("halt")
		if local.actor=="" and place:
			# У прибора доступные действия всегда строятся заново из
			# фактического состояния. Сохраняем ещё видимую наводку
			# или результат последней попытки.
			var i:int=game.ui.choice
			var option:String=local.card.rows[i][1] if i>=0 and i<local.card.rows.size() else ""
			d.conversation={"page":stop.tasks.page_id,"option":option,"yard":stop.zone,"device":local.object,"choice":game.ui.choice,
				"heading":local.card.name,"result":local.card.body,"ticket":stop.tasks.ticket}
			return
		if local.actor=="" and not DEVICES.has(local.object):return
		d.conversation={"actor":local.actor,"target":local.object,"card":local.card,"choice":game.ui.choice,
			"again":stop.tasks.again if place else false,
			"parcel":local.parcel_id,"clock":clock,"beat":beat,"line_time":game.ui.line_time,"line_pos":game.ui.line_pos}
	elif stop:
		var note:Dictionary=stop.conversation.bookmark(stop.zone)
		if not note.is_empty():d.conversation=note

static func _possible(game,n:Dictionary,place:bool)->bool:
	var c:Dictionary=n.card
	for key in ["name","kicker","body","extra"]:
		if not c.get(key) is String or c[key].length()>820:return false
	if not c.get("rows") is Array or c.rows.is_empty() or c.rows.size()>9:return false
	if not c.get("air_archive",false) is bool or not c.get("play",false) is bool:return false
	if not n.get("target") is String or not n.get("line_time") is float or not n.get("line_pos") is int:return false
	if c.extra not in ["","fox","log","photo","line","manifest"]:
		if place or n.actor!="":return false
		if c.extra=="plate":
			if n.target!="tower":return false
		elif c.extra not in ["box0","box1","box2"] or c.extra!=n.target:return false
	if not is_finite(n.line_time):return false
	if not n.get("choice") is int or not n.get("parcel") is int or not n.get("again") is bool:return false
	if not n.get("clock") is float or not n.get("beat") is float:return false
	if not is_finite(n.clock) or not is_finite(n.beat):return false
	var allowed:Array=GUEST if place else INEY
	if place:
		if not c.get("ticket") is int or c.ticket<1 or c.ticket>=1000000000:return false
		if not c.get("halt") is int or c.halt!=game.route.land.halt.zone:return false
		if not game.route.land.halt.state.seen.has(n.actor):return false
	elif n.actor=="" and DEVICES.has(n.target):
		allowed=DEVICES[n.target]
	elif n.actor not in ["vera","timur"]:return false
	for row in c.rows:
		if not row is Array or row.size()!=2 or not row[0] is String or row[0].length()>180:return false
		if not row[1] is String or row[1] not in allowed:return false
		if row[1]=="story" and Speech.question(n.actor,game.route.land.halt.state,game.run.d).is_empty():return false
		if row[1]=="neighbours" and Speech.neighbours(n.actor,game.route.land.halt.state).is_empty():return false
		if row[1]=="post_give" and Post.for_person(game.run.d,n.actor).get("id",-1)!=n.parcel:return false
	return true

func _open_page(game,n:Dictionary)->void:
	game.open_menu("dialogue")
	var art=game.route.local.card.get("extra")
	if art=="" or n.get("sheet")!=art:return
	if not n.get("scroll") is float or not is_finite(n.scroll):return
	game.ui.inspect_item()
	if game.ui.reading_item:game.ui.reading_scroll=clampf(n.scroll,0.,1.)

func resume(game,n:Variant)->void:
	var d:Dictionary=game.run.d
	if not n is Dictionary or n.is_empty() or H.quiet(d):return
	if n.has("letter"):
		if not n.letter is int or not n.get("option") is String:return
		var post=game.route.local
		if not post.open_parcel(n.letter,game.logistics.port_at(game.player.position)):return
		_open_page(game,n)
		game.ui.choice=-1
		for i in post.card.rows.size():
			if post.card.rows[i][1]==n.option:game.ui.choice=i
		return
	if d.riding>=0:return
	var stop=game.route.land.halt
	if n.has("device"):
		if stop:_instrument(game,stop,n)
		return
	if not n.has("actor"):
		if stop:stop.conversation.resume(n,stop,game.player)
		return
	if not n.actor is String or not n.get("card") is Dictionary:return
	var place:bool=n.card.has("halt")
	var district=stop if place else game.route.land.station
	if not district or not _possible(game,n,place):return
	var local=game.route.local
	var eye:Vector3=game.player.camera.global_position
	var person=district.residents.get(n.actor)
	if n.actor=="":
		if place or eye.distance_squared_to(local.NODES[n.target])>25.:return
	elif not person or n.actor!=n.target or person.person.head.global_position.distance_squared_to(eye)>25.:return
	local.object=n.target
	local.actor=n.actor
	local.card=n.card
	if place:
		stop.tasks.object=n.actor
		stop.tasks.ticket=n.card.ticket+1
		stop.tasks.again=n.again
		local.card.ticket=stop.tasks.ticket
		person.face(stop.to_local(game.player.position),eye,stop.state.time,true)
	elif person:
		local.parcel_id=n.parcel
		person.face(game.player.position)
	_open_page(game,n)
	game.ui.choice=clampi(n.choice,-1,local.card.rows.size()-1)
	if not person:
		if local.card.extra=="line":
			game.ui.line_time=clampf(n.line_time,-1.,2.505)
			game.ui.line_pos=clampi(n.line_pos,-1,2)
		return
	clock=clampf(n.clock,.0,2100.)
	_reply(local.card)
	beat=clampf(n.beat,.0,last+1.)
	update(game,.0)

func _instrument(game,stop,n:Dictionary)->void:
	if not n.get("device") is String or not n.get("yard") is int or n.yard!=stop.zone:return
	if not n.get("ticket") is int or n.ticket<1 or n.ticket>=1000000000 or not n.get("choice") is int:return
	if not n.get("heading") is String or not n.get("result") is String or n.result.length()>820:return
	if not stop.yard.props.has(n.device) or not stop.state.seen.has(n.device):return
	var point:Vector3=stop.yard.props[n.device].global_position
	if point.distance_squared_to(game.player.camera.global_position)>36.:return
	var tasks=stop.tasks
	tasks.ticket=n.ticket
	if n.has("option") and not n.option is String:return
	if not tasks.restore_device(n.device,n):return
	var rows:Array=game.route.local.card.rows
	_open_page(game,n)
	if not n.has("option"):
		game.ui.choice=clampi(n.choice,-1,rows.size()-1)
		return
	game.ui.choice=-1
	for i in rows.size():
		if rows[i][1]==n.option:
			game.ui.choice=i
			break

# Микродвижения собеседника в портрете. Положение ног, движение смены
# и время в мире остаются на паузе. Жест у запятой короче, чем у точки.
func start(person,id:String)->void:
	initial=person.head.rotation
	lead=fposmod(id.hash()*.001,3.8)
	clock=.0
	active=true
	card={}

func finish()->void:
	active=false
	card={}

func _reply(next:Dictionary)->void:
	card=next
	beat=.0
	var text:String=card.body
	query=text.ends_with("?")
	last=clampf(text.length()*.057,1.35,7.)
	pause=-1.
	for j in range(8,text.length()-6):
		if text[j] in ",.?!":
			pause=j*.057
			break

func update(game,dt:float)->void:
	if not active:return
	var local=game.route.local
	if local.actor=="" or local.card.is_empty():return
	var place:bool=local.card.has("halt")
	var district=game.route.land.halt if place else game.route.land.station
	if not district or not district.residents.has(local.actor):return
	var person=district.residents[local.actor].person
	var body=person.body if place else person
	if not is_same(card,local.card):_reply(local.card)
	clock+=dt
	beat+=dt
	var t:=clock+lead
	var nod:=exp(-pow((beat-.41)*6.,2.))+.55*exp(-pow((beat-pause)*6.,2.))
	var end:=exp(-pow((beat-last)*4.,2.))
	var motion:=1. if game.prefs.opts.motion else .0
	var shift:=sin(2.07*t)
	var aim:=Vector3(.007*shift-.053*nod+(.043 if query else -.031)*end,
		.018*sin(t*1.52),.013*shift+(.041 if query else -.017)*end)
	body.head.rotation=initial+aim*motion
	var face=body.portrait
	var eye:Vector3=game.player.camera.global_position
	face.look(t,eye,Vector3(.085+.12*end,.038,.102+.075*nod),-1.)
	face.say(.0)
