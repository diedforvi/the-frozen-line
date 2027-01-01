extends "res://ui/bench.gd"
## Вкладки рюкзака. Выписка читает только оплаченные операции.
const PAGE_SIZE=8
var lines_from:=0
var parcel_selected:=-1
var bag_from:=0
var exhibit:=0
var notebook:=-1
var paper_page:=0
var map_visible:=false
var last_stamp:=-1

func _show_notebook(id:int)->void:
	notebook=id
	last_stamp=-1
	map_visible=false
	paper_page=0
	buttons.clear()

func _scroll_receipts(step:int)->void:
	lines_from=clampi(lines_from+step,0,maxi(0,run.d.ledger.size()-PAGE_SIZE))

func _statement()->void:
	var x:=bx
	var y:=by
	var rows:Array=run.d.ledger
	var total:=rows.size()
	var width:=1290.
	_scroll_receipts(0)
	panel(x,y,width,629.,PANEL,14)
	txt(x+26.,y+44.,"Участок «Иней»    /    Выписка",24,PAPER,title)
	right(x+737.,y+44.,526.,S.Ledger.rub(run.d.money,false),25,AMBER,title)
	var head:=y+100.
	rule(x+25.,y+65.,width-50.)
	for row in [[26.,"ВРЕМЯ В ПУТИ"],[204.,"ВАГОН"],[317.,"ОПЕРАЦИЯ"]]:
		txt(x+row[0],head,row[1],15,DIM,heavy)
	right(x+751.,head,241.,"СУММА",15,DIM,heavy)
	right(x+1011.,head,249.,"ОСТАТОК",15,DIM,heavy)
	if rows.is_empty():
		icon("coin",Vector2(x+645.,y+242.),BRASS)
		middle(x+61.,y+302.,width-122.,"Здесь будут поступления и расходы",22,PAPER,heavy)
		middle(x+61.,y+348.,width-122.,"Даже когда водовоз продаёт воду без вас.",18,SUB)
	else:
		for j in mini(PAGE_SIZE,rows.size()):
			var idx:int=total-1-lines_from-j
			var op:Dictionary=rows[idx]
			var yy:=y+112.+53.*j
			if j%2==0:panel(x+11.,yy,width-22.,52.,CONTROL,6)
			var dur:float=op.stop-op.time
			var stamp:=S.Ledger.clock(op.time)
			txt(x+26.,yy+33.,stamp,17,SILVER,heavy)
			if dur>=.99:txt(x+111.,yy+33.,"+%d c"%roundi(dur),15,SUB,heavy,72.)
			txt(x+204.,yy+33.,S.Ledger.source(op),18,SILVER,heavy)
			var text:String=op.label
			if op.litres>0.:text+="    ·    "+decimal(op.litres,2)+" л"
			txt(x+317.,yy+33.,text,18,PAPER,heavy,422.)
			right(x+751.,yy+33.,241.,S.Ledger.rub(op.amount),19,LIGHT if op.amount>0 else WARN,heavy)
			right(x+1011.,yy+33.,249.,S.Ledger.rub(op.balance,false),18,SILVER,heavy)
		rule(x+24.,y+553.,1242.)
		var sub:="Последние %d операций"%S.Ledger.CAPACITY if rows[0].id>1 else "С начала учёта"
		txt(x+26.,y+599.,"%d–%d из %d    ·    "%[lines_from+1,mini(total,lines_from+PAGE_SIZE),total]+sub,16,SUB,heavy,371.)
		txt(x+415.,y+599.,"Автопродажи сгруппированы за 20 секунд.",16,SUB,body,480.)
		btn(x+919.,y+569.,157.,46.,"Новее","cash_step",-PAGE_SIZE,"" if lines_from>0 else "muted",16)
		btn(x+1090.,y+569.,170.,46.,"Раньше","cash_step",PAGE_SIZE,"" if lines_from+PAGE_SIZE<total else "muted",16)


const BAG_LIMIT=5
const FOX_TOKEN=-5
const DEVICE_TOKEN=-3
const COIL_TOKEN=-4

func _entries()->Array:
	var rows:=[]
	var p:Dictionary=run.d.personal
	if S.Post.has_fox(run.d):
		rows.append([FOX_TOKEN,7,"Фарфоровая лиса","В коллекции" if p.fox=="kept" else "Тайник № 001"])
	if p.fox=="traded":rows.append([DEVICE_TOKEN,-3,"Путевой компас",S.Post.COMPASS[p.compass]])
	var state:Dictionary=game.route.local.state
	if state.part and not state.coil:rows.append([COIL_TOKEN,-4,"Медная катушка","Привод семафора"])
	for job in p.cargo:
		rows.append([job.id,-2,"Почта  ·  № %04d"%job.id,S.Post.NAMES[job.to]])
	return rows

func _bag_turn(step:int)->void:
	var rows:=_entries()
	if rows.is_empty():return
	var n:=0
	for j in rows.size():
		if rows[j][0]==parcel_selected:n=j
	if absi(step)>=BAG_LIMIT:
		var old:=bag_from
		bag_from=clampi(bag_from+step,0,maxi(rows.size()-BAG_LIMIT,0))
		n=clampi(n+bag_from-old,bag_from,mini(rows.size()-1,bag_from+BAG_LIMIT-1))
	else:
		n=clampi(n+step,0,rows.size()-1)
		bag_from=clampi(bag_from,n-(BAG_LIMIT-1),n)
	parcel_selected=rows[n][0]

func _bag_button(act:String,data:Variant)->bool:
	if page!="pack" or group!=4:return false
	match act:
		"thing":parcel_selected=data
		"bag_turn":_bag_turn(data)
		"personal_note":
			if not S.Post.letter(run.d,data).is_empty() and game.route.local.open_parcel(data,game.logistics.port_at(game.player.position)):
				game.open_menu("dialogue")
		"personal_visit":
			var local=game.route.local
			local.state.guide="" if local.state.guide==data else data
			local.state.guide_for=parcel_selected if local.state.guide!="" else -1
			if local.state.guide!="":
				run.d.halt_pin=[]
				game.close_menu()
		"compass":
			if run.d.personal.fox=="traded" and data in [0,1,2]:run.d.personal.compass=data
		"personal_album":
			game.open_menu("archive")
			exhibit=7
		"personal_work":
			game.open_menu("map")
			group=2
			_show_notebook(1)
		_:return false
	buttons.clear()
	return true

func _people_button(x:float,y:float,w:float,id:String)->void:
	var label:="Указать путь к Вере" if id=="vera" else "Указать путь к Тимуру"
	if game.route.local.state.guide==id:label="Снять указатель"
	btn(x,y,w,55.,label,"personal_visit",id,"",17)

func _belongings()->void:
	var rows:=_entries()
	var p:Dictionary=run.d.personal
	var x:=bx
	var y:=by
	var inner:=443.
	var local=game.route.local
	var top:=489.
	if rows.is_empty():
		_paper(x,y,1288.,629.,false)
		_object_icon(-2,Rect2(x+565.,y+111.,161.,161.))
		middle(x+26.,y+358.,1236.,"Здесь будут ваши вещи",30,INK,title)
		middle(x+26.,y+417.,1236.,"Загляните в тайник почтового вагона или поищите в снегу почтовую бирку.",19,PATINA,heavy)
		middle(x+26.,y+475.,1236.,"Вскрыто %d   ·   Доставлено %d"%[p.opened,p.deliveries[0]+p.deliveries[1]],17,PATINA,heavy)
		return
	var current:Array=rows[0]
	for row in rows:
		if row[0]==parcel_selected:current=row
	parcel_selected=current[0]
	bag_from=clampi(bag_from,0,maxi(0,rows.size()-BAG_LIMIT))
	panel(x,y,inner,629.,PANEL,12)
	txt(x+27.,y+47.,"Личные вещи",23,PAPER,title)
	right(x+222.,y+45.,193.,str(rows.size())+"   /   вне груза",16,SUB,heavy)
	for k in mini(BAG_LIMIT,rows.size()):
		var row:Array=rows[k+bag_from]
		var r:=Rect2(x+12.,y+70.+k*97.,inner-24.,89.)
		var h:=clickable(r,"thing",row[0])
		var pick:bool=row[0]==parcel_selected
		slab(r,SELECTED if pick else (OVER if h else DARK),9,AMBER if pick else LINE)
		var tile_pos:=Rect2(r.position+Vector2(12.,11.),Vector2(67.,67.))
		slab(tile_pos,Color("#d6c9ac"),7)
		_object_icon(row[1],tile_pos.grow(-6.))
		txt(x+115.,r.position.y+36.,row[2],19,PAPER,heavy,295.)
		txt(x+115.,r.position.y+65.,row[3],17,BRASS if pick else SUB,body,294.)
	if rows.size()>BAG_LIMIT:
		btn(x+15.,y+567.,121.,46.,"Назад","bag_turn",-BAG_LIMIT,"" if bag_from>0 else "muted",16)
		middle(x+148.,y+597.,149.,"%d–%d / %d"%[bag_from+1,bag_from+BAG_LIMIT,rows.size()],15,PAPER,heavy)
		btn(x+308.,y+567.,121.,46.,"Дальше","bag_turn",BAG_LIMIT,"" if bag_from+BAG_LIMIT<rows.size() else "muted",16)
	else:txt(x+24.,y+596.,"Почта    /    Вскрыто %d   ·   Доставлено %d"%[p.opened,p.deliveries[0]+p.deliveries[1]],16,SUB,heavy,406.)
	x+=inner+18.
	_paper(x,y,827.,298.,false)
	hatch(x+25.,y+27.,6,PATINA)
	var tag:String="ИНЕЙ    /    "+current[3].to_upper()
	right(x+98.,y+42.,699.,tag,16,PATINA,heavy)
	_object_icon(current[1],Rect2(x+77.,y+38.,670.,242.))
	panel(x,y+311.,827.,318.,PANEL,12)
	txt(x+31.,y+364.,current[2],26,PAPER,title,758.)
	if parcel_selected==FOX_TOKEN:
		lines(x+32.,y+406.,S.Collection.HISTORY[7],759.,19,SILVER,27.)
		lines(x+32.,y+top,fox_note(),755.,17,BRASS,24.)
		_people_button(x+31.,y+550.,376.,"vera")
		btn(x+419.,y+550.,376.,55.,"В коллекцию","personal_album",null,"",17)
	elif parcel_selected==DEVICE_TOKEN:
		lines(x+32.,y+410.,"Включите фонарь («"+prefs.label("light")+"»). Стрелка укажет на ближайшую работающую плавильню со свободным местом или на потерянную почту.",759.,19,SILVER,28.)
		var state:="Фонарь включён" if run.d.lantern else "Фонарь выключен"
		if p.compass==2 and run.d.events.is_empty():state+="    ·    Открытых ветром посылок пока нет"
		txt(x+32.,y+510.,state,17,BRASS,heavy,759.)
		for j in 3:btn(x+30.+j*260.,y+550.,246.,55.,S.Post.COMPASS[j],"compass",j,"selected" if p.compass==j else "",17)
	elif parcel_selected==COIL_TOKEN:
		lines(x+32.,y+410.,"На обёртке — оттиск и номер "+local.TAGS[local.state.seal]+". На медной жиле капля припоя. Как раз для реле в мастерской за вокзалом.",753.,19,SILVER,28.)
		_people_button(x+31.,y+550.,376.,"timur")
		btn(x+419.,y+550.,376.,55.,"К записям","personal_work",null,"",17)
	else:
		var job:=S.Post.letter(run.d,parcel_selected)
		if job.is_empty():return
		lines(x+32.,y+411.,"На бирке — "+S.Post.NAMES[job.to]+", станция «Иней», "+S.Post.LOCATIONS[job.to]+". Найдено у вагона № %03d."%(job.index+1),760.,19,SILVER,27.)
		lines(x+32.,y+top,"Внутри "+C.money(job.cash)+" и 2 кристалла. За доставку столько же. Целую посылку можно отправить через работающий лоток.",759.,17,BRASS,24.)
		_people_button(x+31.,y+550.,376.,S.Post.RECEIVERS[job.to])
		btn(x+419.,y+550.,376.,55.,"Рассмотреть","personal_note",job.id,"amber",17)


func fox_note()->String:
	if game.route.local.state.get("terms_known",false):
		return "Вера предложила "+C.money(run.d.personal.fox_value)+" или путевой компас. Можно оставить фигурку себе. Запись в альбоме сохранится."
	return "На шее звёздочка, у основания стёртая надпись. Может, Вера на станции «Иней» узнает, откуда эта лиса?"
