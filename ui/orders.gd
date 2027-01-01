extends "res://ui/switchyard.gd"
## Журнал местных работ. Стадии не скрывают друг друга и не требуют
## присутствия в вагоне для просмотра или покупки готового оснащения.
const Jobs=preload("res://core/work_orders.gd")
var work_page:=0
var work_id:=-1

func _open_order(focus:int)->void:
	var pinned:int=run.d.assignment
	work_page=focus if focus>=0 else (pinned if pinned>=0 else C.zone(C.index_at(run.d.player.z)))
	work_page=clampi(work_page,0,7)

func _work_action(act:String,data:Variant)->bool:
	match act:
		"order_pick":
			work_page=clampi(data,0,7)
		"order_page":game.open_menu("orders",data)
		"order_part":
			if page!="docket" or work_id not in Jobs.SITES or not game._in_saloon(work_id):return true
			if Jobs.touch(run,work_id,data):
				game.route.refresh_car(work_id)
			buttons.clear()
		"order_track":
			if Jobs.next(run.d,data)<0:return true
			run.d.assignment=-1 if run.d.assignment==data else data
			if run.d.assignment>=0:
				run.d.chapter.resume_order=-1
				game.route.local.clear_guide()
				game.close_menu()
		"order_install":
			if data==3 and game.fleet.pilot.shift_active():return true
			if Jobs.install(run,data):
				if data==7:game.route.sync_lamps()
		"order_map":
			game.open_menu("map")
			marker=data
			selected_zone=C.zone(marker)
		"stop_frame":
			if page=="map" and run.d.rail_frame.get("base",-1)==data:
				game.route.rails.stop(game.route,false)
		"trial_go":
			if page=="map" and game.fleet.pilot.trial_start():game.close_menu()
		"trial_cancel":
			if page=="map":game.fleet.pilot.trial_stop()
		"shift_pick":
			shift_selection=data
		"shift_go":
			if page=="map" and game.fleet.pilot.shift_start(data[0],data[1]):game.close_menu()
		"shift_cancel":
			if page=="map":game.fleet.pilot.shift_stop("Заказ снят")
		_:return false
	buttons.clear()
	return true

func _orders() -> void:
	var x:=bx
	var y:=by+3.
	var d:Dictionary=run.d
	var j:=work_page
	var task:Dictionary=Jobs.TASKS[j]
	var known:=Jobs.known(d,j)
	var finished:bool=d.orders.get(j,{}).get("finished",false)
	var owned:bool=d.orders.get(j,{}).get("owned",false)
	for n in range(8):
		var entry:Dictionary=Jobs.TASKS[n]
		var open:=Jobs.known(d,n)
		var dest:=Rect2(x,y+float(n)*77.,414.,68.)
		var h:=clickable(dest,"order_pick",n)
		slab(dest,SELECTED if j==n else (OVER if h else PANEL),10,BRASS if j==n else LINE,1)
		var p:=dest.position
		var amount:=Jobs.count(d,n)
		txt(p.x+17.,p.y+27.,"%02d"%(n+1),17,AMBER if j==n else DIM,heavy)
		txt(p.x+62.,p.y+27.,entry.name if open else "Закрытый наряд",18,PAPER if open else SUB,heavy,293.)
		txt(p.x+62.,p.y+52.,C.NAMES[n]+"    /    "+("%d из %d"%[amount,entry.at.size()] if open else "от № %03d"%(C.START[n]+1)),15,BRASS if j==n else DIM,heavy,301.)
		if d.orders.get(n,{}).get("finished",false):icon("ok",p+Vector2(385.,34.),LIGHT)
		elif not open:icon("lock",p+Vector2(385.,34.),DIM)
		elif d.assignment==n:icon("pin",p+Vector2(385.,34.),AMBER)
	x+=433.
	_paper(x,y,854.,348.)
	txt(x+28.,y+40.,"НАРЯД    /    %02d    ·    "%(j+1)+C.NAMES[j].to_upper(),15,PATINA,heavy,552.)
	right(x+589.,y+40.,238.,"ПРИНЯТО" if finished else "МЕСТНЫЕ РАБОТЫ",15,STAMP,heavy)
	txt(x+28.,y+85.,task.name if known else "Дальше по линии",27,INK,title,795.)
	lines(x+30.,y+126.,task.body if known else "Доберитесь до участка «%s». На подходе в журнале появится местный наряд. Можно раньше найти и собрать атлас состава."%C.NAMES[j],785.,18,SLATE_INK,25.)
	if known:
		var w:float=789./task.at.size()
		for q in task.at.size():
			var site_id:int=task.at[q]
			var a:float=x+30.+w*q
			var done:=Jobs.has_site(d,site_id)
			var rect:=Rect2(a,y+215.,w-9.,105.)
			var over:=clickable(rect,"order_map",site_id)
			if over and done:
				hint_rect=rect
				hover_note=Jobs.SITES[site_id][5]
			slab(rect,Color("#ffefd3") if over else Color("#f0e2c6ec"),9,Color("#7e755e"),1)
			txt(a+16.,y+247.,"№ %03d"%(site_id+1),20,STAMP,heavy)
			txt(a+16.,y+277.,Jobs.SITES[site_id][0],16,INK,heavy,w-40.)
			txt(a+16.,y+302.,"Выполнено" if done else "Открыть на карте",15,Color("#39563a") if done else PATINA,heavy,w-50.)
			icon("ok" if done else "map",Vector2(a+w-41.,y+244.),Color("#39563a") if done else PATINA)
	else:
		btn(x+30.,y+244.,327.,52.,"Показать участок на карте","order_map",C.START[j],"",17)
	y+=364.
	panel(x,y,854.,243.,PANEL,12,LINE)
	_pict(task.icon,Rect2(x+21.,y+19.,121.,120.),known)
	txt(x+157.,y+44.,task.option if known else "Оснащение участка",23,PAPER,title,511.)
	var tag:="Установлено" if owned and Jobs.active(d,task.id) else ("Выключено" if owned else (C.money(task.price) if task.price>0 else "За работу"))
	right(x+606.,y+44.,221.,tag if known else "Скрыто",18,LIGHT if owned else BRASS,heavy)
	lines(x+158.,y+82.,task.effect if known else "Найдите первое рабочее место на участке, чтобы узнать подробности.",652.,17,SILVER,24.)
	var info:String=Jobs.eligible(run,j)
	if owned:
		var active:=Jobs.active(d,task.id)
		if j==2 and active:
			var closest:=_atlas_lot()
			if closest>=0:btn(x+24.,y+169.,469.,50.,"Не осмотрено    ·    № %03d"%(closest+1),"order_map",closest,"focus",16)
			else:txt(x+24.,y+201.,"Грузы и особые вагоны исследованы",16,LIGHT,heavy)
		elif j==3 and game.fleet.pilot.shift_active():
			btn(x+24.,y+169.,469.,50.,"Открыть карту","order_map",game.fleet.pilot.shift_status().target,"focus",16)
			txt(x+516.,y+200.,"Идёт работа",17,LIGHT,heavy)
			return
		else:txt(x+24.,y+201.,"Работа принята    ·    +%d крист."%(j+1),17,SUB,heavy)
		btn(x+516.,y+169.,311.,50.,"Выключить" if active else "Включить","order_install",j,"" if active else "focus",17)
	elif finished:
		if info=="":txt(x+24.,y+202.,"Допуск получен    ·    +%d крист."%(j+1),17,LIGHT,heavy)
		else:lines(x+24.,y+188.,info,471.,17,AMBER,23.,heavy)
		if info!="":
			var desired:Dictionary=d.wish
			var tracking:bool=desired.get("page")=="orders" and desired.key==j
			btn(x+508.,y+169.,133.,50.,"Снять цель" if tracking else "Копить","wish",["orders",j],"selected" if tracking else "",16)
			btn(x+653.,y+169.,174.,50.,"Установить","order_install",j,"muted",16)
		else:btn(x+516.,y+169.,311.,50.,"Установить","order_install",j,"focus",17)
	elif known:
		var is_pinned:bool=d.assignment==j
		txt(x+24.,y+201.,"Можно выполнить в любом порядке",16,SUB,heavy)
		btn(x+516.,y+169.,311.,50.,"Снять отметку" if is_pinned else "Вести к заданию","order_track",j,"" if is_pinned else "focus",17)

const SLATE_INK=Color("#453b2f")

func _atlas_lot()->int:
	var current:=C.index_at(run.d.player.z)
	var dist:=C.COUNT
	var dest:=-1
	for list in [Cabinet.LOTS,S.Waybill.LOTS]:
		for i in list:
			if (i in Cabinet.LOTS and not run.d.discoveries.has(i)) or S.Waybill.present(run,i):
				if absi(i-current)>=dist:continue
				dist=absi(i-current)
				dest=i
	return dest

func _docket() -> void:
	if not work_id in Jobs.SITES:return
	var x:=bx
	var y:=by+5.
	var n:=Jobs.order(work_id)
	var task:Dictionary=Jobs.TASKS[n]
	var sheet:Array=Jobs.SITES[work_id]
	var state:Dictionary=run.d.dockets[work_id]
	var has_power:=not Jobs.powered(work_id) or S.Power.on(run.d,work_id)
	_paper(x,y,625.,605.,false)
	txt(x+33.,y+48.,"НАРЯД    /    %02d     ·     "%(n+1)+C.NAMES[n].to_upper(),16,PATINA,heavy,554.)
	txt(x+33.,y+105.,task.name,26,INK,title,555.)
	rule(x+33.,y+131.,553.,Color("#67583d66"))
	lines(x+34.,y+179.,sheet[3],556.,21,SLATE_INK,32.)
	var yy:=y+365.
	for i in task.at:
		if i==work_id or not Jobs.has_site(run.d,i):continue
		txt(x+35.,yy,"№ %03d    /    "%(i+1)+Jobs.SITES[i][1],15,STAMP,heavy)
		yy=lines(x+35.,yy+27.,Jobs.SITES[i][5],553.,17,INK,21.,heavy)+23.
	hatch(x+39.,y+563.,8,PATINA)
	right(x+220.,y+568.,365.,"ПОЛЯРНАЯ СТРЕЛА     /     %03d"%(work_id+1),15,PATINA,heavy)
	x+=644.
	panel(x,y,644.,605.,PANEL,13,LINE)
	txt(x+27.,y+52.,sheet[0],24,PAPER,title,585.)
	rule(x+26.,y+81.,592.)
	var info:String=""
	var cx:=x+322.
	if state.done:
		draw_circle(Vector2(cx,y+194.),61.,Color("#354a39"))
		draw_circle(Vector2(cx,y+194.),54.,LIGHT,false,2.,true)
		draw_polyline(PackedVector2Array([Vector2(cx-24.,y+193.),Vector2(cx-6.,y+212.),Vector2(cx+28.,y+174.)]),LIGHT,6.,true)
		lines(x+44.,y+315.,sheet[5],550.,21,PAPER,29.,heavy)
		var next:=Jobs.next(run.d,n)
		if next<0:
			info="Работа принята    ·    +%d крист."%(n+1)
			btn(x+28.,y+415.,588.,55.,task.option+"    ·    В журнал","order_page",n,"focus",18)
		else:
			info="Осталось    %d из %d"%[task.at.size()-Jobs.count(run.d,n),task.at.size()]
			btn(x+28.,y+415.,588.,55.,"К следующей точке    ·    № %03d"%(next+1),"order_map",next,"focus",18)
	elif not has_power:
		_pict("heat_grid",Rect2(cx-85.,y+124.,170.,150.))
		lines(x+47.,y+353.,"Сперва включите щиток у двери вагона.",535.,19,BRASS,29.,heavy)
		btn(x+28.,y+415.,588.,55.,"Вернуться к щитку","back",null,"focus",18)
	elif sheet[2]=="note":
		# Текущее задание связано с помещением, карточка показывает
		# оснастку, ради которой стоит заглянуть во вторую секцию.
		_pict(task.icon,Rect2(cx-105.,y+112.,210.,180.))
		middle(x+28.,y+340.,588.,task.option,20,BRASS,heavy)
		btn(x+28.,y+415.,588.,55.,sheet[4],"order_part",0,"focus",18)
	else:
		_work_gauge(state,sheet,cx,y+235.)
		for j in sheet[4].size():
			var w:float=599./sheet[4].size()
			btn(x+28.+j*w,y+415.,w-10.,55.,sheet[4][j],"order_part",j,"",17)
		info=state.note
	if info!="":middle(x+21.,y+507.,602.,info,15,BRASS,heavy)
	rule(x+27.,y+527.,588.)
	btn(x+28.,y+541.,267.,45.,"Местные работы","order_page",n,"",16)
	btn(x+312.,y+541.,304.,45.,"Вернуться в вагон","back",null,"focus" if state.done else "",16)

func _work_gauge(state:Dictionary,site:Array,cx:float,cy:float)->void:
	match site[2]:
		"brew":
			var r:=Rect2(cx-57.,cy-112.,114.,225.)
			slab(r,INK,10,BRASS,2)
			var liquid:float=14.*state.gauge
			if liquid>0.:panel(cx-50.,cy+105.-liquid,100.,liquid,AMBER,5)
			for k in range(16):
				var y:=cy+105.-k*14.
				rule(cx+61.,y,31. if k%5==0 or k==11 else 17.,LIGHT if k==11 else SUB)
				if k%5==0 or k==11:txt(cx+100.,y+5.,str(k),15,LIGHT if k==11 else SILVER,heavy)
			middle(cx-277.,cy+10.,196.,str(state.gauge)+" л",34,BRASS,title)
		"switch":
			for j in 3:
				var pos:=Vector2(cx+(j-1)*198.,cy)
				var active:bool=bool(state.gauge&(1<<j))
				draw_circle(pos,55.,INK,true,-1.,true)
				draw_circle(pos,46.,BRASS if active else LINE,true,-1.,true)
				draw_circle(pos,36.,Color("#fff6c4") if active else DARK,true,-1.,true)
				draw_circle(pos-Vector2(10.,11.),9.,PAPER if active else LINE,true,-1.,true)
		"choice":
			for j in 3:
				var pos:=Vector2(cx+(j-1)*198.,cy)
				if work_id==5:
					var hue:Color=Color("#a04d38") if j==0 else Color("#425443")
					slab(Rect2(pos-Vector2(69.,73.),Vector2(138.,146.)),hue,10,BRASS,2)
					panel(pos.x-40.,cy-49.,80.,44.,FOG,6)
					middle(pos.x-40.,cy-18.,80.,"12" if j==1 else "27",23,INK,title)
					draw_circle(pos+Vector2(0.,29.),19.,INK,true,-1.,true)
					draw_circle(pos+Vector2(0.,29.),9.,BRASS,true,-1.,true)
					rule(pos.x,cy+29.,23.,BRASS)
				else:
					var count:=3 if j==2 else 2
					for q in count:
						var p:=pos+Vector2((q-(count-1)*.5)*41.,0.)
						draw_line(p-Vector2(0.,70.),p,BRASS,6.,true)
						draw_arc(p+Vector2(0.,17.),17.,-PI*.5,PI*.95 if j==0 else PI*1.5,26,AMBER,5.,true)
		"key":
			panel(cx-260.,cy-48.,520.,96.,FOG,7)
			for j in range(4):
				var p:=Vector2(cx-184.+j*123.,cy)
				for k in [-1,1]:draw_circle(p+Vector2(0.,k*37.),3.,PATINA,true,-1.,true)
				if j>=state.marks.length():draw_circle(p,6.,Color("#a09684"),false,1.5,true)
				elif state.marks[j]=="0":draw_circle(p,11.,INK,true,-1.,true)
				else:panel(p.x-30.,cy-6.,60.,12.,INK,5)
		"tune":
			for j in range(2):
				var pos:=Vector2(cx+(j-.5)*291.,cy)
				draw_circle(pos,98.,DARK,true,-1.,true)
				draw_circle(pos,90.,FOG,true,-1.,true)
				for step in range(1,6):
					var ray:=Vector2.UP.rotated((step-3)*.755)
					middle(pos.x+ray.x*68.-15.,cy+ray.y*68.+6.,30.,str(step),16,INK,heavy)
				var aim:=Vector2.UP.rotated((state.pair[j]-3)*.755)
				draw_line(pos,pos+aim*55.,STAMP,4.,true)
				draw_circle(pos,10.,INK,true,-1.,true)
