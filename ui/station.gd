extends "res://ui/stop_book.gd"
## Разговор использует тот же слой, что остальные меню. И время, и
## производственные цепочки останавливаются на весь срок чтения.
const Local=preload("res://station/course.gd")
const VERMILION=Color("#9a4131")
const LEAD=Color("#3f5149")
const STAMP=Color("#71592b")
func _rubber_stamp(at:Vector2,num:int,color:Color) -> void:
	if num==0:
		for i in 3:
			var v:=at+Vector2(0.,-53.+23.*i)
			var q:=30.+i*8.
			draw_colored_polygon(PackedVector2Array([v,v+Vector2(-q,39.),v+Vector2(q,39.)]),color)
		draw_rect(Rect2(at+Vector2(-7.,31.),Vector2(14.,21.)),color)
	elif num==1:
		var poly:=PackedVector2Array()
		for j in 10:poly.append(at+Vector2.UP.rotated(TAU*j/10.)*(54. if j%2==0 else 23.))
		draw_colored_polygon(poly,color)
	else:
		draw_arc(at,45.,0.,TAU,40,color,8.,true)
		for j in 8:draw_line(at,at+Vector2.UP.rotated(j*TAU/8.)*42.,color,6.,true)
		draw_circle(at,12.,color,true,-1.,true)
		draw_circle(at,5.,VERMILION,true,-1.,true)

func _map() -> void:
	var local=game.route.local
	var names:=["Железная дорога","Иней   ·   %d / 5"%local.flags().count(true)]
	if run.d.won:names.append("Ледовый полигон")
	if S.Jobs.active(run.d,"shift"):names.append("Вторая смена")
	var ids:=range(names.size())
	var selected_id:int=ids.back() if group==3 else (2 if group==1 else (1 if group==2 else 0))
	if not Stops.quiet(run.d):
		names.insert(1,"Станции   ·   %d / 8"%Stops.completed(run.d))
		ids.insert(1,8)
		if group==4:selected_id=8
	_tabs(names,ids.find(selected_id),"station_tab",ids)
	if group==4 and not Stops.quiet(run.d):_stops()
	elif group==1 and run.d.won:_quarry()
	elif group==2:_station_page(local)
	else:_rail_view()

func _street_map(local,guesses:bool=false) -> void:
	var x:=bx
	var y:=by
	_paper(x,y,541.,566.)
	txt(x+29.,y+48.,"Иней",31,INK,title)
	right(x+188.,y+47.,316.,"ПУТЬ  01     /     ВАГОН  № 001",15,STAMP,heavy)
	var c:=Vector2(x+52.,y+396.)
	var scale:=9.21
	var mark:String=local.destination(local.state.selected)
	var places:Dictionary={"power":Vector2(0.,2.8),"board":Vector2(16.24,.0),"bench":Vector2(27.7,-9.3),
		"key":Vector2(12.,-8.51),"yard":Vector2(36.8,9.1),"tower":Vector2(32.,-30.12),"box0":Vector2(13.13,6.56),
		"box1":Vector2(32.4,2.1),"box2":Vector2(16.2,-22.24)}
	# Схема ориентирована одинаково с картой состава, первый вагон внизу.
	var stroke:=Color("#857858")
	for n in 43:
		draw_line(c+Vector2(-16.,103.-n*9.72),c+Vector2(15.,103.-n*9.72),stroke,2.)
	for dx in [-7.,7.]:draw_line(c+Vector2(dx,106.),c+Vector2(dx,-302.),LEAD,2.7,true)
	var roads:=[
		[[1.5,5.8],[8.,6.5],[11.,.8],[16.,.8],[21.,-1.42],[24.,-2.6],[27.7,-9.3]],
		[[11.,.8],[11.3,-7.2],[19.,-7.2],[24.,-2.6],[30.,.5],[32.4,2.1],[33.,7.],[36.8,9.1]],
		[[11.,-7.2],[12.5,-11.],[20.,-14.2],[23.,-21.],[24.,-25.],[29.,-30.],[32.,-30.]],
		[[20.,-14.2],[16.4,-20.3],[16.2,-22.2],[14.,-22.6]],
		[[11.,.8],[13.,6.6],[16.,9.4],[24.,6.2],[24.,-2.6]]]
	for row in roads:
		for j in range(1,row.size()):
			var a:=c+Vector2(row[j-1][0],row[j-1][1])*scale
			var b:=c+Vector2(row[j][0],row[j][1])*scale
			draw_dashed_line(a,b,stroke,3.,5.,true,true)
	for j in range(2):
		var v:=c+Vector2(0.,-20.*scale*j)
		panel(v.x-16.,v.y-75.,32.,153.,LEAD,5)
		for k in 5:panel(v.x-9.,v.y-64.+k*29.,18.,11.,FOG if not S.Power.on(run.d,j) else AMBER,2)
		txt(v.x+26.,v.y-62.,"00"+str(j+1),14,LEAD,heavy)
	for k in places:
		var v:Vector2=c+places[k]*scale
		var active:bool=mark==k or (mark=="log" and k=="board") or (mark=="port" and k=="power")
		if active:
			draw_circle(v,37.,Color("#af3a1929"),true,-1.,true)
			draw_arc(v,35.,.0,TAU,48,VERMILION,2.,true)
		if k=="power":continue
		if k.begins_with("box"):
			panel(v.x-8.,v.y-8.,16.,16.,VERMILION if active else STAMP,2)
			txt(v.x+13.,v.y+5.,Local.TAGS[int(k.right(1))],14,LEAD,heavy,62.)
		elif k=="key":
			draw_circle(v,9.,VERMILION,true,-1.,true)
			draw_circle(v,5.,LIGHT if local.fixed() else AMBER,true,-1.,true)
			panel(v.x-47.,v.y-39.,87.,23.,Color("#e9dfcbee"),4)
			middle(v.x-44.,v.y-22.,81.,"Семафор",15,LEAD,heavy)
		elif k=="tower":
			draw_circle(v,23.,VERMILION,true,-1.,true)
			draw_circle(v,16.,INK,false,3.,true)
			right(v.x-173.,v.y+5.,134.,"Водомер",17,INK,heavy)
		else:
			var shade:=VERMILION if k=="board" else Color("#4c584a")
			var u:=.0 if k=="board" else (1.134 if k=="bench" else -.218)
			var box:=PackedVector2Array()
			for pt in [Vector2(-27.,-26.),Vector2(27.,-26.),Vector2(27.,26.),Vector2(-27.,26.)]:box.append(v+pt.rotated(-u))
			draw_colored_polygon(box,shade)
			draw_line(v+Vector2(-23.,0.).rotated(-u),v+Vector2(23.,0.).rotated(-u),FOG,2.,true)
			if k=="bench":middle(v.x-95.,v.y-45.,190.,"Мастерская",17,INK,heavy)
			if k=="board":
				panel(v.x+33.,v.y-3.,84.,24.,Color("#e9dfcbee"),4)
				middle(v.x+34.,v.y+14.,82.,"Вокзал",16,INK,heavy)
			if k=="yard":middle(v.x-92.,v.y+55.,184.,"Дом обходчика",16,INK,heavy)
	var at:Vector3=run.d.player
	if at.x>=-3.1 and at.x<44. and at.z>=-34.4 and at.z<14.:
		var me:=c+Vector2(at.x,at.z)*scale
		draw_circle(me,10.,INK,true,-1.,true)
		draw_circle(me,7.,Color("#ffb44c"),true,-1.,true)
		arrow(me+Vector2.UP.rotated(-game.player.yaw)*16.,-game.player.yaw-PI*.5,INK)
	txt(x+30.,y+541.,"К  ЛОКОМОТИВУ     ↑",14,STAMP,heavy)
	if guesses:btn(x,y+581.,541.,55.,"К ведомости","notebook_street",null,"",17)
	else:btn(x,y+581.,541.,55.,"К вагону № 001","move",0,"focus")

const PER_PAGE=3

func _station_action(act:String,data:Variant)->bool:
	if page not in ["map","station_book"] or group!=2:return false
	var local=game.route.local
	match act:
		"station_entry":_show_notebook(data)
		"notebook_shift":
			if notebook<0:return false
			var total:int=local.notes(notebook).size()
			paper_page=clampi(paper_page+data,0,floori((total-1)/float(PER_PAGE)))
		"notebook_main":_show_notebook(-1)
		"notebook_street":
			map_visible=not map_visible
			last_stamp=-1
		"station_follow":
			if notebook<0:return false
			local.follow(-1 if local.state.selected==notebook else notebook)
		"station_help":
			if notebook<0:return false
			local.suggest(notebook)
			if local.assistance(notebook)==3:map_visible=true
		"station_stamp":
			if notebook!=1 or map_visible:return false
			last_stamp=data
			var ok:bool=local.compare(data)
			run.sound.emit("switch" if ok else "tool")
		"station_point":
			if notebook!=1 or not local.mark_choice():return false
			map_visible=true
		_:return false
	buttons.clear()
	return true

func _station_page(local)->void:
	var x:=bx
	var y:=by
	var guesses:bool=notebook==1 and not local.state.part
	if guesses and not map_visible:
		_manifest(Vector2(x,y),local,true)
		btn(x,y+581.,541.,55.,"К схеме станции","notebook_street",null,"",17)
	else:
		_street_map(local,guesses)
	if notebook>=0:
		_note_card(x+558.,y,local)
		return
	var xx:=x+558.
	var flags:Array=local.flags()
	for j in flags.size():
		var a:=y+j*112.
		var has:bool=flags[j]
		var current:bool=local.state.selected==j
		var col:=LIGHT if has else (AMBER if current else BRASS)
		var r:=Rect2(xx,a,728.,102.)
		var h:=clickable(r,"station_entry",j)
		slab(r,OVER if h else (SELECTED if current else PANEL),11,col if current or h else LINE)
		if has:icon("ok",Vector2(xx+29.,a+31.),LIGHT)
		else:txt(xx+16.,a+37.,"%02d"%(j+1),17,col,title)
		txt(xx+58.,a+36.,Local.TITLES[j],21,PAPER,title,399.)
		if current:icon("pin",Vector2(xx+430.,a+30.),AMBER)
		lines(xx+58.,a+66.,local.status(j),470.,17,SUB,22.)
		if has:btn(xx+536.,a+26.,178.,49.,"Записи","station_entry",j,"",17)
		else:
			btn(xx+536.,a+6.,178.,44.,"Цель" if not current else "Снять цель","station_mark",j,"selected" if current else "",16)
			btn(xx+536.,a+52.,178.,44.,"Записи","station_entry",j,"",16)
	panel(xx,y+565.,728.,71.,DARK,11)
	var note:="В записях есть улики и подсказки. Проверка семафора откроет бесплатную правку кромки."
	if local.fixed():note="На верстаке у Тимура можно сменить профиль. Сейчас — "+Local.JIG[local.state.jig].to_lower()+" кромка."
	elif local.state.grid and not local.state.coil and not local.state.part:note="Сравнить оттиски можно в записях к делу «Медная катушка»."
	lines(xx+22.,y+594.,note,684.,17,BRASS,22.,heavy)

func _note_card(x:float,y:float,local)->void:
	var work:int=notebook
	var complete:bool=local.flags()[work]
	var pinned:bool=local.state.selected==work
	var level:int=local.assistance(work)
	var rows:Array=local.notes(work)
	var count:=ceili(rows.size()/float(PER_PAGE))
	paper_page=clampi(paper_page,0,count-1)
	panel(x,y,728.,635.,PANEL,12)
	btn(x+16.,y+14.,154.,48.,"Все дела","notebook_main",null,"",17)
	txt(x+191.,y+45.,Local.TITLES[work],23,PAPER,title,448.)
	right(x+642.,y+43.,62.,"%02d"%(work+1),16,BRASS,heavy)
	rule(x+21.,y+77.,683.)
	lines(x+25.,y+109.,local.status(work),675.,18,LIGHT if complete else PAPER,24.,heavy)
	var since:=PER_PAGE*paper_page
	for n in mini(PER_PAGE,rows.size()-since):
		var row:Array=rows[since+n]
		var fy:=y+168.+85.*n
		draw_circle(Vector2(x+29.,fy-6.),4.,AMBER,true,-1.,true)
		txt(x+46.,fy,row[0],17,BRASS,heavy,652.)
		lines(x+47.,fy+24.,row[1],647.,17,SILVER,21.)
	if count>1:
		btn(x+21.,y+397.,122.,41.,"Назад","notebook_shift",-1,"muted" if paper_page<=0 else "",16)
		middle(x+146.,y+425.,115.,"%d / %d"%[paper_page+1,count],16,SUB,heavy)
		btn(x+260.,y+397.,128.,41.,"Дальше","notebook_shift",1,"muted" if paper_page>=count-1 else "",16)
	if complete:
		rule(x+24.,y+487.,680.)
		icon("ok",Vector2(x+44.,y+528.),LIGHT)
		txt(x+68.,y+534.,"Работа завершена",19,LIGHT,heavy)
		btn(x+25.,y+560.,678.,53.,"Вернуться к делам станции","notebook_main",null,"",17)
		return
	var done:bool=work==1 and local.state.guess>=0 and not local.state.part
	if done:
		panel(x+17.,y+450.,694.,91.,DARK,8)
		txt(x+38.,y+480.,"ОТТИСК СОВПАЛ    /    "+Local.TAGS[local.state.guess],16,LIGHT,heavy)
		txt(x+38.,y+519.,Local.PLACES[local.state.guess]+".",18,PAPER,heavy,644.)
		btn(x+21.,y+559.,355.,55.,"Снять указатель" if local.state.pointed else "Показать путь к ящику","station_point",null,"selected" if local.state.pointed else "amber",17)
	else:
		panel(x+17.,y+450.,694.,91.,DARK,8)
		var note:String=local.suggest_text(work)
		var c:=BRASS if level else SUB
		if level:
			icon("help" if level<3 else "pin",Vector2(x+43.,y+494.),c)
		lines(x+(72. if level else 34.),y+480.,note,612. if level else 647.,17,c,22.)
		var label:String=["Подсказка","Что сравнить?","Показать следующий шаг","Скрыть помощь"][level]
		if level==3 and not pinned:label="Скрыть помощь"
		btn(x+21.,y+559.,355.,55.,label,"station_help",null,"selected" if level else "",17)
	btn(x+386.,y+559.,320.,55.,"Снять цель" if pinned else "Сделать целью","station_follow",null,"selected" if pinned else "focus",17)

func _stamp_face(at:Vector2,num:int,r:float,gold:bool=false)->void:
	var tint:=Color("#77603c") if gold else VERMILION
	draw_circle(at,r,tint,true,-1.,true)
	draw_arc(at,r-4.,0.,TAU,48,ENAMEL,1.35,true)
	sheet_pose(at,r/72.)
	_rubber_stamp(Vector2.ZERO,num,ENAMEL)
	sheet_pose()

func _manifest(start:Vector2,local,interactive:bool)->void:
	var x:=start.x
	var y:=start.y
	var w:=541.
	_paper(x,y,w,566.,false)
	txt(x+26.,y+43.,"Ведомость",25,INK,title)
	right(x+300.,y+42.,214.,"ИНЕЙ    /    ДВОР",15,STAMP,heavy)
	rule(x+23.,y+63.,w-46.,Color("#93795780"))
	var known:bool=local.knows()
	if known:
		var source:="ОТТИСК  С  ВОДОМЕРА" if local.state.plate else "КОПИЯ  ИЗ  СУМКИ"
		_stamp_face(Vector2(x+73.,y+130.),local.state.seal,46.,true)
		txt(x+144.,y+111.,source,16,STAMP,heavy)
		lines(x+144.,y+140.,"На металле — "+Local.FIGURES[local.state.seal]+"." if local.state.plate else "На листке — "+Local.FIGURES[local.state.seal]+".",365.,17,INK,23.,heavy)
	else:
		hatch(x+33.,y+96.,6,PATINA)
		lines(x+113.,y+109.,"Адреса размыты. На перроне каждой пломбе дали свой номер.",389.,18,INK,25.,heavy)
	rule(x+23.,y+193.,w-46.,Color("#93795780"))
	for i in 3:
		var p:=Vector2(x+22.,y+205.+91.*i)
		var row:=Rect2(p,Vector2(w-44.,85.))
		var crossed:bool=local.state.misses.has(i) or local.state.crossed.has(i)
		var selected:bool=local.state.guess==i
		var h:bool=known and local.state.guess<0 and not crossed and not selected and clickable(row,"station_stamp" if interactive else "answer",i if interactive else "copy%d"%i)
		var bg:=Color("#e4d8c0") if not crossed else Color("#cabea8")
		slab(row,Color("#fdf0ca") if h else (Color("#dce2c4") if selected else bg),7,INK if h else (Color("#547350") if selected else Color("#bea980")),2)
		_stamp_face(p+Vector2(45.,42.),i,32.)
		txt(p.x+91.,p.y+34.,Local.TAGS[i],20,INK,title)
		txt(p.x+185.,p.y+33.,Local.SYMBOLS[i],15,STAMP,heavy,226.)
		txt(p.x+92.,p.y+63.,Local.POSTS[i],17,LEAD,heavy,338.)
		if crossed:
			draw_line(p+Vector2(86.,37.),p+Vector2(352.,24.),VERMILION,2.,true)
			icon("close",p+Vector2(462.,42.),VERMILION)
		elif selected:icon("ok",p+Vector2(462.,42.),Color("#485636"))
		elif known and local.state.guess<0:icon("arrow",p+Vector2(462.,42.),INK)
	if interactive:
		var words:="Оттиска пока нет. О нём можно узнать у Тимура."
		if known:words="Выберите рисунок, который совпадает с оттиском."
		if last_stamp!=-1 and local.state.crossed.has(last_stamp):words="У "+Local.TAGS[last_stamp]+" "+Local.FIGURES[last_stamp]+". Копия выглядит иначе."
		if local.state.guess>=0:words="Рисунки совпали. На обороте бирки проверьте адрес."
		lines(x+28.,y+513.,words,w-56.,17,INK,22.,heavy)
	else:lines(x+28.,y+511.,"Записано на карте    ·    "+prefs.label("map")+"   /   Иней   /   Медная катушка",w-56.,17,INK,23.,heavy)
