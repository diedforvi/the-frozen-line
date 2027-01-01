extends "res://ui/records.gd"
## Адреса и записи восьми станций. Из журнала нельзя менять положение
## приборов. Живая схема показывает именно тот двор, где сейчас игрок.
var stop_index:=0
var yard_plan:=preload("res://ui/yard_plan.gd").new()
var stop_people:=false
const STOP_RED:=Color("#963b2b")
const STOP_GREEN:=Color("#166651")
const STOP_EDGE:=Color("#35605068")

func _stops()->void:
	var n:=stop_index
	var y:=by
	var x:=bx
	panel(x,y,347.,622.,DARK,13,LINE)
	txt(x+25.,y+40.,"Остановки",21,PAPER,title)
	right(x+189.,y+39.,133.,"↑   ↓    Выбор",15,SUB,heavy)
	rule(x+20.,y+60.,307.)
	draw_line(Vector2(x+34.,y+97.),Vector2(x+34.,y+566.),LINE,4.)
	for j in 8:
		var s:Dictionary=run.d.halts.get(j,{})
		var mid:=y+102.+j*68.
		var r:=Rect2(x+10.,mid-31.,327.,62.)
		var h:=clickable(r,"stop_index",j)
		var pin:bool=not run.d.halt_pin.is_empty() and run.d.halt_pin[0]==j
		var done:bool=s.get("done",false)
		var visited:bool=s.get("visited",false)
		if j==n or h:slab(r,SELECTED if j==n else PANEL,10,LINE if j==n else Color.TRANSPARENT)
		var color:=LIGHT if done else (AMBER if j==n or visited else DIM)
		var p:=Vector2(x+34.,mid)
		draw_circle(p,10.,DARK,true,-1.,true)
		draw_circle(p,8.,color,false,2.,true)
		if done:icon("ok",p,color)
		elif visited or j==n:draw_circle(p,3.8,color,true,-1.,true)
		txt(x+55.,mid+6.,"№ %03d"%(Stops.SPOTS[j]+1),16,color,heavy)
		txt(x+132.,mid+6.,Stops.NAMES[j],18,PAPER if j==n or h else SILVER,heavy,164.)
		if pin:icon("pin",Vector2(x+316.,mid),BRASS)
		elif j==n:arrow(Vector2(x+315.,mid),.0,AMBER)
	_stop_sheet(x+361.,y,n)
	_stop_list(x+919.,y,n)

func _stop_sheet(x:float,y:float,n:int)->void:
	var i:int=Stops.SPOTS[n]
	var ready:bool=run.d.restored.get(n,false)
	var s:Dictionary=run.d.halts.get(n,{})
	var done:bool=s.get("done",false)
	var w:=544.
	_paper(x,y,w,622.)
	var ink:=STOP_GREEN if done else STOP_RED
	var p:=x+27.
	txt(p,y+41.,"№ %03d   /   "%(i+1)+C.NAMES[n].to_upper(),15,ink,heavy,368.)
	txt(p,y+86.,Stops.NAMES[n],30,INK,title,371.)
	_stop_stamp(Vector2(x+466.,y+68.),n,ink)
	txt(p,y+124.,Stops.PLACES[n],17,INK,heavy,488.)
	rule(p,y+146.,489.,STOP_EDGE)
	txt(p,y+184.,Stops.TITLES[n],20,INK,title,329.)
	var status:="Готово" if done else ("В работе" if s.get("visited",false) else "Не начато")
	right(x+352.,y+184.,164.,status,16,ink,heavy)
	var journal:=Stops.journal(run.d,n)
	var bus_notes:bool=n==2 and journal!=Stops.FIRST[2]
	lines(p,y+218.,journal,485.,18,INK,21. if bus_notes else 25.,heavy)
	var extra:=""
	var photograph:bool=run.d.halts.get(3,{}).get("done",false) and not run.d.halts.get(7,{}).get("framed",false)
	if n==3 and photograph:
		extra="В кармане снимок с моста. Можно показать его Аркадию на Зеркальной."
	elif n==6 and done:
		extra="Под кожухом удерживайте %s и %s. Для толстого льда добавьте %s."%[prefs.label("jump"),prefs.label("secondary"),prefs.label("sprint")]
	elif n==7 and done:
		extra="В «Борее» или «Вихре» нажимайте %s и %s вместе у каждой пары."%[prefs.label("primary"),prefs.label("secondary")]
	elif n==6:
		extra="Если наладить сушилку, пар пойдёт и к озеру. Под кожухами у № 423–431 и 456–460 можно будет снимать лёд на ходу."
	elif n==7:
		extra="Маяк поможет навести скобы у № 463–468 и 482–485. Там можно будет расчищать по два вагона за проход."
	elif n==4 and not s.get("lunch",false) and not s.get("seen",{}).is_empty():
		extra="У верстака Марат ищет свой обед. Крышки на вид совсем одинаковые."
	elif not done:
		extra="Подойдите и нажмите %s. Наводка и решение открываются только по просьбе."%prefs.label("interact")
	elif not s.returned:
		extra="После отъезда загляните сюда ещё раз. Смена продолжает работу."
	if n==7:
		if photograph:extra+="\nУ меня снимок с моста для Аркадия."
		elif s.get("framed",false):extra+="\nУ окна смотрителя теперь рамка со снимком."
	if extra!="" and not bus_notes:lines(p,y+302.,extra,481.,16,STOP_GREEN,22.,heavy)
	rule(p,y+367.,489.,STOP_EDGE)
	txt(p,y+403.,Stops.MACHINE[n],19,INK,title,315.)
	right(x+344.,y+402.,172.,"Работает" if ready else "В ожидании",16,STOP_GREEN if ready else STOP_RED,heavy)
	if n==0:
		lines(p,y+444.,"Семафор обслуживают Вера и Тимур. Дела вокзала и мастерской записаны отдельно на вкладке «Иней».",472.,17,INK,24.,heavy)
		btn(p,y+534.,216.,57.,"Иней   /   Записи","station_tab",1,"",17)
	else:
		var start:=clampi(i-1,0,497)
		var fraction:=Stops.ice_share(run.d,n)
		var info:="Закончите местное дело и снимите у № %03d–%03d столько льда, сколько на одном вагоне. Учитываются все три."%[start+1,start+3]
		if ready:info="У № %03d–%03d снова идут работы. Видно и со стороны поезда."%[start+1,start+3]
		elif fraction>=1.:info="У № %03d–%03d уже снято достаточно льда. Осталось местное дело."%[start+1,start+3]
		elif done:info="Снимите у № %03d–%03d столько льда, сколько на одном вагоне. Учитываются все три."%[start+1,start+3]
		if not ready or fraction>=1.:
			bar(p,y+430.,410.,fraction,STOP_GREEN,8.,STOP_EDGE)
			right(x+435.,y+439.,80.,"%d %%"%floori(fraction*100.),16,INK,heavy)
		lines(p,y+470.,info,485.,16,INK,22.,heavy)
		if n==2 and game.draisine.allowed(game):
			btn(p,y+534.,100.,57.,"Схема","stop_rail",n,"",17)
			btn(p+110.,y+534.,199.,57.,"К кассам на дрезине","draisine",null,"amber",16)
			btn(p+319.,y+534.,171.,57.,"К вагону № 149","move",i,"",17)
			return
		btn(p,y+534.,216.,57.,"На схеме поезда","stop_rail",n,"",17)
	var can:bool=game.can_travel(i)
	var caption:="К вагону № %03d"%(i+1) if can else "Отметить № %03d"%(i+1)
	if can and run.d.riding>=0:caption="Выйти и перейти"
	btn(x+256.,y+534.,261.,57.,caption,"move",i,"amber",18)

func _stop_list(x:float,y:float,n:int)->void:
	panel(x,y,369.,622.,PANEL,12,LINE)
	for k in 2:
		var selected_now:=bool(k)==stop_people
		var r:=Rect2(x+12.+k*173.,y+12.,171.,46.)
		var h:=clickable(r,"stop_people",bool(k))
		if selected_now or h:slab(r,SELECTED if selected_now else OVER,9)
		middle(r.position.x,y+42.,171.,["Предметы","Жители"][k],18,AMBER if selected_now else PAPER,heavy)
	var halt=game.route.land.halt
	var live:bool=halt!=null and halt.zone==n and absf(run.d.player.z+Stops.SPOTS[n]*20.)<64.
	var items:Array=Stops.CONTACTS[n] if stop_people else Stops.DEVICES[n]
	var seen:Dictionary=run.d.halts.get(n,{}).get("seen",{})
	for j in items.size():
		var id:String=items[j]
		var line_y:=y+70.+j*61.
		var current:bool=run.d.halt_pin==[n,id]
		var r:=Rect2(x+13.,line_y,343.,55.)
		var h:=clickable(r,"stop_pin",id)
		slab(r,SELECTED if current else (OVER if h else CONTROL),8,AMBER if current else Color.TRANSPARENT)
		var group_name:String=_stop_member(id)[1] if stop_people else ("Осмотрено" if seen.has(id) else "Осмотреть")
		var what:String=_stop_member(id)[0] if stop_people else Stops.DEVICE_NAMES[n][j]
		var pen:=AMBER if current else LIGHT
		middle(x+18.,line_y+34.,35.,str(j+1),17,pen,heavy)
		txt(x+61.,line_y+24.,what,17,PAPER,heavy,218.)
		txt(x+61.,line_y+44.,group_name,14,SUB,heavy,229.)
		if current or h:icon("pin",Vector2(x+323.,line_y+28.),pen)
		elif live:right(x+274.,line_y+33.,66.,"%d м"%roundi(_stop_point(n,id).distance_to(run.d.player)),15,SUB,heavy)
	if stop_people:
		rule(x+25.,y+291.,319.)
		txt(x+27.,y+337.,"По соседству",20,BRASS,title)
		lines(x+27.,y+371.,Stops.nearby(run.d,n),301.,17,SILVER,24.,heavy)
		txt(x+27.,y+536.,"Можно подойти поближе",15,BRASS,heavy)
	else:
		if live:yard_plan.draw(self,Vector2(x+22.,y+325.),halt)
		else:
			var dest:int=Stops.SPOTS[n]
			var a:="Выйдите на сторону дверей у № %03d. Здесь появится план двора с вашей позицией."%(dest+1)
			if n==0:a="От вагона № 001 пройдите вдоль дверей к навесу у второго вагона."
			rule(x+25.,y+337.,319.)
			txt(x+27.,y+384.,"Как добраться",20,BRASS,title)
			lines(x+27.,y+420.,a,296.,17,SILVER,25.,heavy)
			txt(x+27.,y+537.,"По пути   ·   "+decimal(absf(run.d.player.z+dest*20.)/1000.,2)+" км",16,SUB,heavy)
	rule(x+23.,y+565.,323.)
	middle(x+10.,y+598.,349.,"Цифра или щелчок   ·   Поставить метку",15,BRASS,heavy)

func _stop_stamp(c:Vector2,n:int,color:Color)->void:
	# Маленькое маршрутное клеймо из той же типографской краски.
	draw_circle(c,43.,color,false,2.4,true)
	draw_circle(c,38.,color,false,1.,true)
	for k in [-1,1]:draw_circle(c+Vector2(k*33.,.0),2.1,color,true,-1.,true)
	draw_set_transform(c,-.16)
	middle(-32.,7.,64.,"%03d"%(Stops.SPOTS[n]+1),19,color,title)
	for d in [-16.,15.]:
		draw_line(Vector2(-24.,d),Vector2(24.,d),color,2.,true)
	draw_set_transform(Vector2.ZERO)
