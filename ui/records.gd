extends "res://ui/personal.gd"
## Рюкзак, путевая карта и журнал. Вкладки одного уровня остаются на месте.
var selected_zone:=0
var marker:=0
var shift_selection:=-1
var q_shape:=0
var q_kind:=2
const RailComb=preload("res://core/comb.gd")
const Quarry=preload("res://ice/quarry.gd")
const FORM_TEXT=[
	"Почти отвесный склон. Устройте лестницу к вершине или наметьте проход вдоль земли.",
	"Вход со стороны хвоста поезда. Пройдите в пещеру и прорежьте второе окно над входом.",
	"У двух вершин общее основание. Можно соединить их узким мостом или отделить одну от другой.",
	"Длинная волнистая кромка. Попробуйте снять верхушку фрезой и подрезать свесы лопатой.",
	"Кольцо льда вокруг впадины. Пробейте выход из середины или спуститесь с края."
]

func _tabs(entries:Array,index:int,action:String="group",ids:Array=[]) -> void:
	var space:=0.
	var widths:=[]
	for name_text in entries:
		var w:=length(name_text,17,heavy)+(29. if action=="help_page" else 46.)
		widths.append(w)
		space+=w+9.
	var x:=lx+1308.-space
	var y:=ly+86.
	for j in entries.size():
		var w:float=widths[j]
		var r:=Rect2(x,y,w,44.)
		var h:=clickable(r,action,ids[j] if j<ids.size() else j)
		if j==index or h: slab(r,SELECTED if j==index else PANEL,8)
		middle(x+7.,y+28.,w-14.,entries[j],17,BRASS if j==index else (PAPER if h else SUB),heavy)
		x+=w+9.

func _pack() -> void:
	var listed:=_entries().size()
	_tabs(["Лёд и груз","Вещи"+("  ·  %d"%listed if listed else ""),"Инструменты","Сорта льда","Счёт"],[0,4,1,2,3].find(group),"group",[0,4,1,2,3])
	if group==4:
		_belongings()
		return
	if group==3:
		_statement()
		return
	if group==1:
		for i in range(10):
			var x:=bx+i%5*260.
			var yy:=by+floorf(i/5.)*300.
			var have:bool=i in run.d.tools
			var using_now:bool=run.d.tool==i
			var r:=Rect2(x,yy,247.,285.)
			var over:=clickable(r,"equip" if have else "inspect",i)
			slab(r,OVER if over else PANEL,12,AMBER if using_now else Color.TRANSPARENT,2)
			badge(x+14.,yy+14.,str((i+1)%10),true)
			if have: icon("ok",Vector2(x+216.,yy+28.),LIGHT)
			tile("tools",i,Rect2(x+28.,yy+20.,191.,133.),Color.WHITE if have else Color("#b5cbc5cc"))
			middle(x+10.,yy+192.,227.,C.TOOLS[i][0],18,PAPER,heavy)
			var verb:="В руках" if using_now else ("Взять" if have else "Смотреть  ·  "+C.money(C.TOOLS[i][1]))
			btn(x+14.,yy+218.,219.,49.,verb,"equip" if have else "inspect",i,"muted" if using_now else ("focus" if have else ""),16)
		txt(bx,by+625.,"Колесо мыши и цифры переключают купленные инструменты.",16,SUB)
		if game.route.local.fixed():right(bx+694.,by+625.,578.,"Правка кромки    /    "+game.route.local.JIG[game.route.local.state.jig]+"    ·    Лопатка — Отбойник",17,BRASS,heavy)
		return
	if group==2:
		for k in range(6):
			var x:=bx+k%3*434.
			var y:=by+floorf(k/3.)*315.
			var tone:=Color.hex(C.TINT[k])
			panel(x,y,420.,300.,PANEL,12)
			ice_chip(Vector2(x+63.,y+64.),tone,2.4)
			ice_chip(Vector2(x+90.,y+79.),tone.darkened(.1),1.26)
			txt(x+129.,y+53.,C.ICE[k],23,PAPER,title,269.)
			var amount:float=run.price_per_litre(k)
			txt(x+129.,y+90.,decimal(amount)+" ₽/кг",19,AMBER,heavy)
			rule(x+21.,y+117.,376.)
			lines(x+24.,y+150.,C.FLAVOUR[k],372.,18,SILVER,25.)
			txt(x+24.,y+243.,"Прочность  ×"+decimal(C.HARD[k]),16,SUB,heavy)
			bar(x+24.,y+257.,161.,C.HARD[k]/1.6,tone)
			right(x+189.,y+245.,207.,"Добыто",16,SUB)
			right(x+177.,y+272.,219.,C.mass(run.d.production[k]),18,PAPER,heavy)
		return
	var x:=bx
	var y:=by
	var kg:=S.weight(run.d.bag)
	var cap:float=run.value("bag")
	_paper(x,y,412.,394.)
	txt(x+23.,y+39.,"РАМА ДЕПО    /    %02d" % (run.rank()+1),15,PATINA,heavy)
	hatch(x+327.,y+25.,7,PATINA)
	_pict("bag",Rect2(x+73.,y+54.,266.,228.))
	middle(x+19.,y+329.,374.,decimal(kg,1)+" / "+str(int(cap))+" кг",27,INK,title)
	bar(x+48.,y+351.,316.,kg/cap,FIRE if kg>=cap-.001 else PATINA,9.,Color("#c8b68c"))
	panel(x,y+410.,412.,218.,PANEL,13)
	txt(x+24.,y+454.,"Следующая рама",20,PAPER,title)
	if run.rank()<C.SALES.size()-1:
		var target:float=C.SALES[run.rank()+1]
		txt(x+24.,y+493.,"Продано   %s / %s л" % [C.number(floori(run.d.sold)),C.number(int(target))],17,SILVER,heavy,362.)
		bar(x+24.,y+509.,364.,run.d.sold/target)
		var load_after:float=run.frame_capacity(run.rank()+1,run.d.levels.bag)
		txt(x+24.,y+558.,"Рюкзак до "+C.mass(floorf(load_after)),19,BRASS,heavy)
		txt(x+24.,y+595.,"Депо выдаёт раму бесплатно.",16,SUB)
	else: txt(x+24.,y+520.,"Достигнут максимальный уровень",18,LIGHT,heavy)
	x+=430.
	panel(x,y,415.,628.,PANEL,13)
	txt(x+23.,y+46.,"Содержимое",23,PAPER,title)
	var total:=0.
	for i in range(6):
		var yy:=y+96.+i*62.
		var tone:=Color.hex(C.TINT[i])
		var amount:float=run.d.bag[i]
		rule(x+24.,yy-28.,367.)
		ice_chip(Vector2(x+42.,yy+1.),tone)
		txt(x+76.,yy+8.,C.ICE[i],18,PAPER,heavy,184.)
		right(x+239.,yy+8.,151.,C.mass(amount),18,SILVER if amount>0. else DIM,heavy)
		total+=amount*run.price_per_litre(i)
	rule(x+23.,y+449.,368.)
	txt(x+23.,y+496.,"После плавки",17,SUB)
	right(x+159.,y+497.,232.,C.money(total),24,AMBER,title)
	btn(x+23.,y+546.,368.,54.,"Улучшить рюкзак","tech_jump","bag","",17)
	x+=432.
	panel(x,y,425.,319.,PANEL,13)
	var s:Dictionary=game.logistics.nearest(game.player.position,[0])
	txt(x+24.,y+46.,"Плавильня",23,PAPER,title)
	tile("factory",0,Rect2(x+284.,y+13.,117.,121.))
	if not s.is_empty():
		if run.seconds_to_water(s)>0 and s.water<run.value("tank")-.001:
			txt(x+24.,y+70.,"Плавка на паузе",15,BRASS,heavy,240.)
		var dist:float=s.pos.distance_to(game.player.position)
		txt(x+24.,y+96.,"До станции %d м"%roundi(dist),17,SUB,heavy,247.)
		txt(x+24.,y+124.,"Бункер  "+C.mass(S.weight(s.stock)),17,SUB)
		txt(x+24.,y+163.,"Вода  "+decimal(s.water,1)+" л",17,SILVER,heavy)
		rule(x+24.,y+183.,376.)
		txt(x+24.,y+219.,"К продаже",17,SUB)
		right(x+180.,y+219.,219.,S.Ledger.rub(s.bill,false),21,AMBER,heavy)
		if dist<5. and (kg>.001 or s.bill>.001):
			btn(x+24.,y+242.,376.,52.,("Сдать лёд и забрать "+S.Ledger.rub(s.bill,false) if s.bill>.001 else "Сдать лёд") if kg>.001 else "Продать воду","transfer",s,"focus")
		elif s.id==0 and game.can_call_furnace(false):
			btn(x+24.,y+242.,376.,52.,"Подтянуть пустую плавильню","relocate",0,"focus")
		else: btn(x+24.,y+242.,376.,52.,"Управление плавильней","open_station",s.id)
	else:
		txt(x+24.,y+152.,"Нет работающих плавилен",17,WARN)
		btn(x+24.,y+241.,376.,52.,"Проверить сеть","tab","network","focus")
	panel(x,y+335.,425.,293.,PANEL,13)
	var swift:bool=run.d.mods.has("swift")
	if swift:
		_pict("swift",Rect2(x+265.,y+346.,133.,96.))
		txt(x+24.,y+379.,"Дрон «Стриж»",20,PAPER,title,228.)
		txt(x+24.,y+420.,"Полётов  ·  %d" % run.d.swift.trips,17,SUB)
		txt(x+24.,y+462.,"Доставлено  ·  "+C.mass(run.d.swift.total),17,SUB)
		var job:int=run.d.swift.chosen
		var text:="Ближайший приёмник" if job<0 else "Приёмник № %02d" % job
		txt(x+24.,y+513.,text+"   ·   %d м"%roundi(game.logistics.swarm.range_m()),17,BRASS,heavy)
		btn(x+24.,y+549.,174.,52.,"Пауза" if run.d.swift.active else "Включить","swift_toggle",null,"focus" if not run.d.swift.active else "")
		btn(x+208.,y+549.,192.,52.,"Настроить","drone_menu",null,"focus")
	else:
		txt(x+24.,y+381.,"Сейчас на линии",20,PAPER,title)
		lines(x+24.,y+417.,_pack_line_goal(),376.,18,SILVER,25.)
		rule(x+24.,y+466.,376.)
		txt(x+24.,y+495.,"Личная покупка",17,BRASS,heavy)
		var wish:Dictionary=run.d.wish
		if not wish.is_empty():
			txt(x+24.,y+528.,wish.name+"  ·  "+S.Wish.amount(run),17,PAPER,heavy,376.)
			if wish.page=="orders":
				btn(x+24.,y+550.,376.,52.,"Открыть наряд","order_page",wish.key)
			else:
				btn(x+24.,y+550.,376.,52.,"Посмотреть покупку","tab",wish.page)
		elif session_has_scraper():
			txt(x+24.,y+528.,"«Стриж» доставит лёд за вас.",17,SILVER,heavy)
			btn(x+24.,y+550.,376.,52.,"Посмотреть проект","tech_jump","swift")
		else:
			txt(x+24.,y+528.,C.TOOLS[1][0]+"  ·  "+C.money(C.TOOLS[1][1]),17,SILVER,heavy)
			btn(x+24.,y+550.,376.,52.,"Посмотреть скребок","inspect",1)

func _pack_line_goal()->String:
	var player=game.player
	var car_index:=C.index_at(player.position.z)
	var step:=S.Power.intro(run,car_index,game.route.ramp_blocked(car_index))
	if player.looking_at_yard() and not S.Halts.quiet(run.d):
		return game.current_goal()
	if run.d.assignment>=0:
		var next_car:=S.Jobs.next(run.d,run.d.assignment)
		if next_car>=0:return "№ %03d   ·   "%(next_car+1)+S.Jobs.SITES[next_car][0]
	if not step.is_empty():
		return _tutorial_action(player,car_index,step)
	if car_index==0 and run.d.hits==0 and run.d.best==0 and not run.d.won and run.d.riding<0:
		if run.d.tutorial=="" and run.clear_fraction(0)<1. and not run.d.cars.get(0,{}).get("open",false):
			return "Сколите лёд у ручки № 001"
	if S.Chapter.visiting(run.d,car_index):
		return S.Chapter.objective(run.d)
	if not session_has_scraper() and not run.d.won:
		return "Свободная расчистка у вагона № %03d"%(car_index+1)
	return game.current_goal()

func session_has_scraper() -> bool:
	return 1 in run.d.tools

func _rail_view() -> void:
	var here:=C.index_at(run.d.player.z)
	var x:=bx
	var y:=by
	var tz:=selected_zone
	var start:int=C.START[tz]
	var count:int=C.START[tz+1]-start
	txt(lx+180.,ly+114.,"№ %03d   ·   %s   ·   %s км" % [here+1,C.NAMES[C.zone(here)],decimal(here*.02)],17,SILVER,heavy,377.)
	panel(x,y,1287.,139.,DARK,13,LINE)
	var base:=Vector2(x+83.,y+73.)
	var step:=160.
	_tracks([base,base+Vector2(step*7,0)],LINE)
	var reach:float=C.zone(run.d.best)
	if reach>0.: _tracks([base,base+Vector2(step*reach,0)],LIGHT,true)
	for j in 8:
		var p:=base+Vector2(j*step,0.)
		var area:=Rect2(p-Vector2(78.,65.),Vector2(156.,128.))
		var over:=clickable(area,"zone",j)
		var visited:bool=run.d.visited.has(j)
		var tone:=AMBER if j==tz else (BRASS if visited else DIM)
		if over: draw_circle(p,24.,Color("#a7f3d928"),true,-1.,true)
		draw_circle(p,16.,DARK,true,-1.,true)
		draw_circle(p,12.,tone,false,2.4,true)
		if run.d.beacons.has(j): emblem(p,8.,AMBER)
		else: draw_circle(p,6. if j==tz else 4.,tone,true,-1.,true)
		middle(p.x-75.,p.y-31.,150.,C.NAMES[j],17,tone if not over else PAPER,heavy)
		middle(p.x-75.,p.y+42.,150.,"%03d – %03d" % [C.START[j]+1,C.START[j+1]],15,SILVER if j==tz else SUB,heavy)
	y+=155.
	panel(x,y,832.,470.,PANEL,12)
	txt(x+23.,y+44.,C.NAMES[tz],23,PAPER,title,415.)
	right(x+533.,y+43.,275.,"%d / %d свободно" % [run.d.zone_clear[tz],count],17,BRASS,heavy)
	if run.d.discoveries.has(489):
		for n in range(4):btn(x+24.+n*196.,y+55.,189.,39.,["Ясное утро","Звёздная ночь","Метель","Туман"][n],"weather",n,"",16)
	else:txt(x+23.,y+79.,C.REGIONS[tz],17,SUB,body,785.)
	var width:=65.5
	var stride:=minf(43.,286./ceilf(count/12.))
	for k in range(count):
		var i:=start+k
		var cell:=Rect2(x+24.+k%12*width,y+107.+floorf(k/12.)*stride,width-5.,stride-4.)
		var over:=clickable(cell,"map_aim",i)
		var part:float=run.d.progress.get(i,0.)
		var bg:=Color("#2e624c") if part>=1. else (Color("#485745") if part>0. else INK)
		slab(cell,OVER if over else bg,5,AMBER if marker==i else (BRASS if i==here else Color.TRANSPARENT),2)
		middle(cell.position.x+2.,cell.get_center().y+5.,cell.size.x-4.,"%03d" % (i+1),15,AMBER if marker==i else (SILVER if i<=run.d.best else SUB),heavy)
		if Cabinet.can_see(run.d,i):emblem(cell.end-Vector2(7.5,8.),4.7,LIGHT if run.d.discoveries.has(i) else BRASS)
		if i in S.Jobs.SITES and S.Jobs.known(run.d,C.zone(i)):
			var pin:=cell.position+Vector2(7.,cell.size.y*.61)
			var tone:=LIGHT if S.Jobs.has_site(run.d,i) else AMBER
			draw_polyline(PackedVector2Array([pin+Vector2.UP*4.,pin+Vector2.RIGHT*3.,pin+Vector2.DOWN*4.,pin+Vector2.LEFT*3.,pin+Vector2.UP*4.]),tone,1.5,true)
		if S.Jobs.active(run.d,"atlas") and S.Waybill.present(run,i):
			var dot:=cell.position+Vector2(cell.size.x-9.,cell.size.y*.65)
			panel(dot.x-3.,dot.y-2.,7.,6.,BRASS,1)
		var band:=RailComb.zone(i)
		if band>=0:
			_teeth(cell.position+Vector2(cell.size.x*.5,4.5),LIGHT if part<1. else Color(LIGHT,.57))
		if i in TrackHead.POSTS:
			var dot:=cell.position+Vector2(cell.size.x-10.,5.)
			draw_line(dot+Vector2(0.,6.),dot,AMBER,2.)
			draw_line(dot,dot+Vector2(7.,.0),AMBER,2.)
			draw_line(dot+Vector2(7.,.0),dot+Vector2(7.,6.),AMBER,2.)
		if S.Power.on(run.d,i): draw_circle(cell.position+Vector2(6.,6.),2.9,Color("#ffd489"),true,-1.,true)
		if part>0. and part<1.: bar(cell.position.x+7.,cell.end.y-5.,cell.size.x-14.,part,BRASS,2.)
		if over:
			hint_rect=cell
			hover_note=Cabinet.name_for(run.d,i)+"   ·   "+C.ICE[C.sort_id(i)]+"   ·   "+decimal(part*100.,1)+"%"
			if i in TrackHead.POSTS:hover_note+="   ·   Путевая рама"
			if band>=0:hover_note+="   ·   Гребёнка"
			if i in S.Jobs.SITES and S.Jobs.known(run.d,C.zone(i)):hover_note+="   ·   "+S.Jobs.SITES[i][0]
			if S.Jobs.active(run.d,"atlas") and S.Waybill.present(run,i):hover_note+="   ·   "+S.Waybill.LOTS[i][0]
	rule(x+23.,y+404.,783.)
	var data:=[["Вы здесь",BRASS],["Выбрано",AMBER],["Свободно",LIGHT],["Свет",Color("#ffd489")],["Наряд",AMBER],["Особый",BRASS],["Рама",AMBER]]
	if tz>=C.zone(175):data.append(["Гребёнка",LIGHT])
	var tx:=x+24.
	for item in data:
		if item[0]=="Свет":draw_circle(Vector2(tx+8.,y+432.),4.,item[1],true,-1.,true)
		elif item[0]=="Наряд":
			var c:=Vector2(tx+8.,y+432.)
			draw_polyline(PackedVector2Array([c+Vector2.UP*6.,c+Vector2.RIGHT*4.,c+Vector2.DOWN*6.,c+Vector2.LEFT*4.,c+Vector2.UP*6.]),item[1],1.7,true)
		elif item[0]=="Гребёнка":_teeth(Vector2(tx+9.,y+429.),LIGHT)
		elif item[0]=="Рама":
			var u:=Vector2(tx+1.,y+436.)
			_path(u,[[0,0],[0,-10],[14,-10],[14,0]],AMBER,2.1)
		elif item[0]=="Особый":emblem(Vector2(tx+8.,y+432.),7.,BRASS)
		else:panel(tx,y+424.,16.,16.,Color.TRANSPARENT,3,item[1])
		txt(tx+25.,y+438.,item[0],15,SUB,heavy)
		tx+=length(item[0],15,heavy)+(33. if data.size()>7 else 40.)
	if tx<x+693.:right(x+641.,y+439.,164.,"Свет %d / 500"%run.d.lit,15,SUB,heavy)
	x+=848.
	panel(x,y,439.,470.,PANEL,13)
	small_icon(Rect2(x+18.,y+18.,45.,42.),"prev","map_aim",maxi(marker-1,0),marker>0,INK)
	small_icon(Rect2(x+375.,y+18.,45.,42.),"next","map_aim",mini(499,marker+1),marker<499,INK)
	middle(x+72.,y+46.,294.,"Вагон № %03d"%(marker+1),22,PAPER,title)
	var kind:=C.sort_id(marker)
	var sample:Dictionary=_trial()
	var lane:=RailComb.zone(marker)
	var ongoing:Dictionary=run.d.rail_frame
	if not ongoing.is_empty() and group!=3 and marker in [here,ongoing.base,ongoing.base+ongoing.dir*ongoing.step,ongoing.base+ongoing.dir*TrackHead.reach(ongoing.base,ongoing.mode)]:
		var last:int=ongoing.base+ongoing.dir*TrackHead.reach(ongoing.base,ongoing.mode)
		txt(x+25.,y+86.,"Путевая рама   ·   № %03d → %03d"%[ongoing.base+1,last+1],18,LIGHT,heavy,391.)
		txt(x+25.,y+113.,TrackHead.STOPS[ongoing.phase]+"   ·   "+C.mass(ongoing.kg),15,SILVER,heavy,391.)
		if marker==ongoing.base:
			btn(x+24.,y+128.,181.,44.,"К концу № %03d"%(last+1),"map_aim",last,"",16)
		else:btn(x+24.,y+128.,181.,44.,"К пульту № %03d"%(ongoing.base+1),"map_aim",ongoing.base,"",16)
		btn(x+217.,y+128.,198.,44.,"Остановить раму","stop_frame",ongoing.base,"danger",16)
	elif sample.get("visible",false) and marker in [52,here,sample.target] and group!=3:
		_trial_card(x,y,sample)
	elif marker in TrackHead.POSTS and group!=3:
		var reach_max:=TrackHead.reach(marker,8)
		txt(x+24.,y+92.,"Путевая рама   ·   %03d — %03d"%[marker+1-reach_max,marker+1+reach_max],20,LIGHT,heavy)
		lines(x+24.,y+120.,"Оставьте «Борей» или «Вихрь» у рычагов. «Эхо» удлинит ход, «Тайфун» ускорит. Оба можно подключить к одному рычагу.",391.,16,SILVER,21.)
	elif lane>=0 and group!=3 and not Cabinet.can_see(run.d,marker) and marker not in S.Jobs.SITES:
		var section:Array=RailComb.LANES[lane]
		txt(x+24.,y+91.,"Гребёнка   ·   № %03d — %03d"%[section[0]+1,section[1]+1],20,LIGHT,heavy)
		lines(x+24.,y+120.,"Ведите «Борей» или «Вихрь» вдоль зубцов. Держите %s и %s. Подруливайте так, чтобы белая метка шла по полосе."%[prefs.label("jump"),prefs.label("secondary")],391.,16,SILVER,21.)
	else:
		ice_chip(Vector2(x+65.,y+122.),Color.hex(C.TINT[kind]),2.04)
		txt(x+117.,y+111.,Cabinet.name_for(run.d,marker),22,PAPER,heavy,295.)
		txt(x+117.,y+147.,C.ICE[kind]+"  ·  "+decimal(marker*.02)+" км",17,SILVER,heavy,292.)
	var pct:float=run.d.progress.get(marker,0.)*100.
	txt(x+24.,y+200.,"Расчищено" if not Cabinet.can_see(run.d,marker) else ("Особый вагон   ·   Готово" if run.d.discoveries.has(marker) else "Особый вагон"),17,LIGHT if run.d.discoveries.has(marker) else BRASS)
	right(x+260.,y+200.,152.,decimal(pct,1)+"%",18,BRASS,heavy)
	bar(x+24.,y+216.,391.,pct*.01)
	if group==3 and S.Jobs.active(run.d,"shift"):
		_shift_control(x,y)
		return
	var can:bool=game.can_travel(marker)
	btn(x+24.,y+248.,151.,50.,"Отметить","mark",null,"",17)
	btn(x+186.,y+248.,229.,50.,("Выйти и перейти" if run.d.riding>=0 else "Перейти") if can else "Нужна разведка","move",marker,("focus" if run.d.riding<0 else "") if can else "muted",17)
	if run.d.riding>=0 and run.enabled("pilot"):
		var Pilot=game.fleet.pilot
		var distance:=absf(run.d.player.z+C.STEP*marker)
		var dist:=("%d м"%roundi(distance) if distance<995. else decimal(distance/1000.,2)+" км")
		txt(x+24.,y+328.,"Проводник   ·   "+dist,17,BRASS,heavy)
		if Pilot.active():
			btn(x+262.,y+308.,153.,32.,"Прервать рейс","pilot_stop",null,"danger",15)
		else:right(x+220.,y+327.,195.,"Из кабины",15,SUB)
		btn(x+24.,y+348.,391.,50.,"Ехать к вагону № %03d"%(marker+1),"pilot_go",[marker,false],"focus",18)
		if run.d.riding>=3:
			var auto:bool=run.enabled("pilot_blade")
			var full:bool=run.intake_space(run.vehicle(run.d.riding))<.001
			var label:String="Расчищать до № %03d"%(marker+1) if auto else "Нужен автозахват"
			if auto and full:label="Сначала разгрузите кузов"
			btn(x+24.,y+408.,235.,43.,label,"pilot_go",[marker,true],"" if auto and not full else "muted",15)
			btn(x+267.,y+408.,148.,43.,"К льду" if run.d.cleared<C.COUNT else "Локомотив","pilot_next",null,"",15)
		else:
			btn(x+24.,y+408.,391.,43.,"Первый во льду" if run.d.cleared<C.COUNT else "Локомотив","pilot_next",null,"",16)
		return
	if marker in S.Jobs.SITES and S.Jobs.known(run.d,C.zone(marker)):
		btn(x+24.,y+307.,391.,38.,"Наряд   ·   "+S.Jobs.TASKS[C.zone(marker)].name,"order_page",C.zone(marker),"",15)
	else:txt(x+24.,y+335.,"Быстрый переход",16,SUB,heavy)
	btn(x+24.,y+355.,183.,43.,"В Иней   ·   № 001","move",0,"",16)
	btn(x+219.,y+355.,196.,43.,"К дальнему","move",run.d.best,"",16)
	var car:Dictionary=game.beacon_vehicle()
	var caption:="Первый во льду" if run.d.cleared<C.COUNT else "К локомотиву"
	if car.is_empty():
		btn(x+24.,y+409.,391.,42.,caption,"next_ice",null,"",16)
	else:
		var number:=C.index_at(car.pos.z)+1
		btn(x+24.,y+409.,183.,42.,caption,"next_ice",null,"",16)
		btn(x+219.,y+409.,196.,42.,("К саням" if car.kind==0 else "В кабину")+"   № %03d"%number,"return_vehicle",null,"focus",16)

func _teeth(center_at:Vector2,tone:Color)->void:
	draw_line(center_at+Vector2(-9.,.0),center_at+Vector2(9.,.0),tone,1.85)
	for tooth in [-8.,-3.,3.,8.]:
		draw_line(center_at+Vector2(tooth,0.),center_at+Vector2(tooth,4.),tone,1.8)

func _trial_card(x:float,y:float,sample:Dictionary)->void:
	var title_line:="Оранжерея   /   № 054–056"
	if sample.active:title_line="Пробная смена    ·    %d / 3    ·    № %03d"%[sample.count,sample.step+1]
	txt(x+25.,y+86.,title_line,18,LIGHT,heavy,391.)
	txt(x+25.,y+113.,sample.hint,15,SILVER,heavy,391.)
	var style:="danger" if sample.active else ("focus" if sample.ready else "muted")
	btn(x+24.,y+128.,391.,44.,sample.label,"trial_cancel" if sample.active else "trial_go",null,style,17)

func _stats() -> void:
	var t:int=int(run.d.elapsed)
	var data:Array=[
		["Время на линии","%02d ч %02d мин" % [t/3600,t/60%60]],
		["Состав",decimal(run.d.train*.2)+"%"],["Свободные вагоны","%d / 500" % run.d.cleared],
		["Добыто льда",C.mass(run.d.mined)],["Вручную",C.mass(run.d.manual)],
		["Роботы",C.mass(run.d.auto_kg)],["Вода продана","%d л" % floori(run.d.sold)],
		["Весь доход",C.money(run.d.earned)],["Попадания",str(run.d.hits)],["Выгрузки",str(run.d.trips)],
		["Маяки","%d / 8" % run.d.beacons.size()],["Находки","%d / 32" % run.d.relics.size()]]
	var keys:=["clock","train","ok","other","tools","factory","water","coin","tools","pack","pin","crystal"]
	for i in range(data.size()):
		var x:=bx+(i%4)*325.
		var y:=by+floorf(i/4.)*132.
		panel(x,y,312.,117.,PANEL,12)
		icon(keys[i],Vector2(x+32.,y+32.),BRASS)
		txt(x+58.,y+39.,data[i][0],17,SUB,heavy)
		txt(x+20.,y+90.,data[i][1],24,AMBER if i==7 else PAPER,title,278.)
	var x:=bx
	var time:float=run.d.clock
	var y:=by+397.
	_paper(x,y,824.,220.,false)
	txt(x+30.,y+50.,"Сводка с линии",25,INK,title)
	txt(x+30.,y+93.,"%s    •    %02d:%02d    •    %s" % [C.NAMES[C.zone(C.index_at(run.d.player.z))],floori(time),floori(time*60.)%60,WEATHER[run.d.weather]],20,PATINA,heavy)
	var by_driver:float=maxf(.0,run.d.mined-run.d.manual-run.d.auto_kg-run.d.shift_kg-run.d.rail_kg)
	txt(x+30.,y+130.,"Из кабины   ·   "+C.mass(by_driver)+"     /     Вторая смена   ·   "+C.mass(run.d.shift_kg),16,INK,heavy,470.)
	txt(x+30.,y+161.,"Техника %d     •     Установки %d     •     Роботы %d" % [run.d.vehicles.size(),run.d.stations.size(),game.logistics.working_count],16,INK,heavy,470.)
	txt(x+30.,y+192.,"«Стриж»   "+C.mass(run.d.swift.total)+"   /   Рамы   "+C.mass(run.d.rail_kg)+("   /   Зубцы   "+C.mass(run.d.comb_kg) if run.d.comb_kg>.0 else ""),16,INK,heavy,470.)
	_finish_sheet(x+522.,y+17.,272.,INK,PATINA)
	x+=842.
	panel(x,y,445.,220.,PANEL,13)
	txt(x+24.,y+45.,"Дежурный по станции",21,PAPER,heavy)
	btn(x+24.,y+71.,397.,54.,"Сохранить игру","save",null,"focus")
	btn(x+24.,y+140.,397.,54.,"Отдохнуть до утра","rest")

func _finish_sheet(x:float,y:float,w:float,tone:Color,accent:Color)->void:
	txt(x,y+21.,"Кто закончил вагон",17,tone,heavy,w)
	var counts:Dictionary=run.finishers()
	var yy:=y+50.
	for key in S.FINISHERS:
		if counts[key]==0 and key in ["past","line"] and not (key=="line" and counts.past==0):continue
		txt(x,yy,S.FINISHERS[key],16,tone)
		right(x+w-65.,yy,64.,str(counts[key]),16,tone,heavy)
		bar(x,yy+7.,w,counts[key]/maxf(1.,run.d.cleared),accent,3.,Color(tone,.15))
		yy+=26.

func _monolith(shape:int,rect:Rect2,tone:Color) -> void:
	var key:="stone"+str(shape)
	if not tiles.has(key):
		var path:="res://ui/monoliths/%d.png"%shape
		if not ResourceLoader.exists(path):
			ice_chip(rect.get_center(),tone,rect.size.y/46.)
			return
		tiles[key]=load(path)
	var pad:float=rect.size.y*.5*([1.50,1.14,1.52,1.70,1.12][shape]-1.)
	texture_fit(tiles[key],rect.grow_individual(0.,pad,0.,pad),Color.WHITE.lerp(tone,.53),true)

func _quarry() -> void:
	var q:Dictionary=run.d.quarry
	if q.active:
		q_kind=q.kind
		q_shape=q.shape
	var x:=bx
	var y:=by
	var tone:=Color.hex(C.TINT[q_kind])
	panel(x,y,687.,458.,DARK,16,LINE)
	draw_texture_rect(big_glow,Rect2(x,y,687.,458.),false)
	for j in 17:
		for k in 10: draw_circle(Vector2(x+24.+40.*j,y+38.+40.*k),.95,Color("#a7f3d937"))
	txt(x+23.,y+39.,"СТАНЦИЯ  ИНЕЙ    /    ПОЛИГОН",15,BRASS,heavy)
	right(x+342.,y+39.,320.,"ПОСТАВКА  %03d"% (q.count+1),15,PAPER,heavy)
	_monolith(q_shape,Rect2(x+37.,y+47.,613.,352.),tone)
	txt(x+24.,y+428.,Quarry.FORMS[q_shape],26,PAPER,title,317.)
	right(x+361.,y+427.,298.,C.ICE[q_kind]+" лёд",18,tone,heavy)
	for k in 5:
		var r:=Rect2(x+k*139.,y+474.,131.,145.)
		var h:bool=not q.active and clickable(r,"q_shape",k)
		slab(r,OVER if h or q_shape==k else PANEL,10,AMBER if q_shape==k else LINE,2)
		_monolith(k,Rect2(r.position+Vector2(7.,10.),Vector2(117.,92.)),tone)
		middle(r.position.x+5.,r.end.y-18.,121.,Quarry.FORMS[k],16,AMBER if k==q_shape else SUB,heavy)
	x+=711.
	panel(x,y,576.,619.,PANEL,12)
	x+=24.
	txt(x,y+47.,"Ледовый полигон",26,PAPER,title)
	right(x+340.,y+46.,185.,"%d / 30 проб" % q.medals.size(),17,BRASS,heavy)
	bar(x,y+72.,528.,float(q.medals.size())/30.,LIGHT)
	lines(x,y+113.,FORM_TEXT[q_shape],519.,18,SILVER,25.)
	txt(x,y+198.,"Сорт льда",18,PAPER,heavy)
	right(x+159.,y+198.,369.,"Добыто на полигоне   "+C.mass(q.kg),16,BRASS,heavy)
	for k in 6:
		var r:=Rect2(x+(k%3)*179.,y+214.+floorf(k/3.)*57.,170.,48.)
		var h:bool=not q.active and clickable(r,"q_ice",k)
		slab(r,OVER if q_kind==k or h else INK,8,AMBER if q_kind==k else LINE,1)
		ice_chip(r.position+Vector2(22.,24.),Color.hex(C.TINT[k]),.70)
		txt(r.position.x+42.,r.position.y+30.,C.ICE[k],16,AMBER if k==q_kind else PAPER,heavy,105.)
		if q.medals.has(q_shape*6+k): icon("ok",r.position+Vector2(149.,24.),LIGHT)
	rule(x,y+343.,527.)
	if q.active:
		txt(x,y+388.,"Поставка на площадке",19,PAPER,heavy)
		right(x+312.,y+388.,213.,decimal(q.progress*100.,1)+"%",18,LIGHT,heavy)
		bar(x,y+411.,528.,q.progress,LIGHT)
		lines(x,y+456.,"Освободите площадку для новой поставки. Можно использовать инструменты, технику и роботов.",520.,18,SILVER,26.)
	else:
		var record:bool=q.medals.has(q_shape*6+q_kind)
		txt(x,y+386.,"За полную расчистку",18,PAPER,heavy)
		right(x+292.,y+386.,235.,"1 кристалл" if record else "3 кристалла",18,BRASS,heavy)
		lines(x,y+431.,"Новая глыба появится за первым вагоном. Добытый лёд можно продать. Расчистка поезда останется на 100%.",524.,18,SILVER,26.)
	btn(x,y+535.,528.,58.,"Вернуться на полигон" if q.active else "Заказать бесплатно и перейти","q_order",null,"focus")


func _shift_control(x:float,y:float)->void:
	var pilot=game.fleet.pilot
	if pilot.shift_active():
		var state:Dictionary=pilot.shift_status()
		var i:int=state.kind
		txt(x+24.,y+262.,C.VEHICLES[i][0]+"    ·    № %03d"%(state.current+1),19,PAPER,heavy,387.)
		txt(x+24.,y+297.,"До № %03d    ·    "%(state.target+1)+str(state.phase),17,BRASS,heavy,384.)
		txt(x+24.,y+333.,"В кузове    "+C.mass(state.cargo)+"  /  "+C.mass(state.capacity),16,SUB,heavy)
		lines(x+24.,y+361.,state.hint,390.,15,SILVER,19.)
		btn(x+24.,y+406.,196.,43.,"Где машина","map_aim",state.current,"",16)
		btn(x+230.,y+406.,185.,43.,"Отменить заказ","shift_cancel",null,"danger",15)
		return
	var vehicles:Array=pilot.shift_choices()
	if vehicles.is_empty():
		lines(x+24.,y+268.,"Оставьте свободную «Рысь», «Борей» или «Вихрь» у начала работы и выберите здесь последний вагон.",379.,18,PAPER,26.)
		btn(x+24.,y+399.,391.,48.,"К машинам","tab","vehicles","",16)
		return
	if shift_selection not in vehicles:shift_selection=vehicles[0]
	var v:Dictionary=run.vehicle(shift_selection)
	var from:int=C.index_at(v.pos.z)
	for k in range(3,6):
		var name_text:String=["Рысь","Борей","Вихрь"][k-3]
		btn(x+24.+(k-3)*134.,y+241.,124.,39.,name_text,"shift_pick",k,"muted" if k not in vehicles else ("selected" if k==shift_selection else ""),16)
	var text:="С № %03d по № %03d"%[from+1,marker+1]
	txt(x+24.,y+310.,text,18,BRASS,heavy)
	right(x+247.,y+310.,166.,C.mass(run.room(v))+" места",15,SILVER,heavy)
	lines(x+24.,y+342.,"Машина работает самостоятельно. Сядьте в кабину, чтобы перехватить управление.",383.,16,SUB,23.)
	var ready:bool=run.enabled("pilot_blade") and run.room(v)>.001
	var act:="Назначить на расчистку" if ready else ("Включите автозахват" if not run.enabled("pilot_blade") else "Освободите кузов")
	btn(x+24.,y+399.,391.,48.,act,"shift_go",[shift_selection,marker],"focus" if ready else "muted",17)
